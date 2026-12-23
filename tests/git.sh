#!/bin/bash
# Checks the git state of the projects, the GitHub repositories and cloning.
# Remotes are folders on this machine and `gh` is a stub: no network is used.
#
#   tests/git.sh
set -uo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cli=$repo/bin/oma-project
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

export HOME=$tmp/home XDG_CONFIG_HOME=$tmp/home/.config XDG_CACHE_HOME=$tmp/home/.cache
export XDG_STATE_HOME=$tmp/home/.local/state PROJECTS_ROOT=$tmp/projects LANG=en_US.UTF-8 SHELL=/bin/bash
export GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
unset LC_ALL LC_MESSAGES
mkdir -p "$HOME" "$XDG_CONFIG_HOME/oma-project" "$PROJECTS_ROOT" "$tmp/bin"
git config --global init.defaultBranch main

for stub in setsid omarchy-launch-editor notify-send; do
  printf '#!/bin/bash\necho "%s $*"\n' "$stub" >"$tmp/bin/$stub"
done
printf '#!/bin/bash\necho nvim\n' >"$tmp/bin/omarchy-default-editor"
printf '#!/bin/bash\n' >"$tmp/bin/omarchy-default-agent"
# Keeps the payload the launcher would get.
printf '#!/bin/bash\nprintf "%%s" "$4" >%s/payload\n' "$tmp" >"$tmp/bin/omarchy-shell"
mkdir -p "$XDG_CONFIG_HOME/omarchy"
echo '{ "plugins": [{ "id": "aldo.oma-project" }] }' >"$XDG_CONFIG_HOME/omarchy/shell.json"
# gh: STUB_GH is what it does: ok, auth (signed out), expired or offline.
cat >"$tmp/bin/gh" <<'GH'
#!/bin/bash
case "$1 $2" in
"auth token") [[ ${STUB_GH:-ok} != auth ]] && echo "${STUB_TOKEN:-token}" ;;
"auth git-credential") exit 1 ;;
"api --hostname")
  case ${STUB_GH:-ok} in
  expired) echo "gh: Bad credentials (HTTP 401)" >&2; exit 1 ;;
  offline) echo "error connecting to api.github.com" >&2; exit 1 ;;
  esac
  case $* in
  *user/repos*) cat "$STUB_REPOS" ;;
  *user/orgs*) printf 'org\nEmpty\n' ;;
  *) echo Me ;;
  esac
  ;;
"repo clone") [[ $3 == me/broken ]] && exit 1; echo "gh $*"; mkdir -p "$4" ;;
esac
GH
chmod +x "$tmp"/bin/*
export PATH=$tmp/bin:$PATH STUB_REPOS=$tmp/repos

failures=0
check() { # check <description> <expected> <actual>
  if [[ $2 == "$3" ]]; then
    echo "ok    $1"
  else
    echo "FAIL  $1"
    echo "        expected: $2"
    echo "        actual:   $3"
    failures=$((failures + 1))
  fi
}
config() { printf '%s\n' "$1" >"$XDG_CONFIG_HOME/oma-project/config.jsonc"; }
new=$PROJECTS_ROOT
commit() { git -C "$1" commit -q --allow-empty -m "${2:-c}"; }
# clone_of <name>: a project with its own remote, in step with it.
clone_of() {
  git init -q --bare "$tmp/remotes/$1.git"
  git clone -q "$tmp/remotes/$1.git" "$new/$1" 2>/dev/null
  commit "$new/$1"
  git -C "$new/$1" push -q
}
# elsewhere <name>: someone else pushes a commit to the project's remote.
elsewhere() {
  git clone -q "$tmp/remotes/$1.git" "$tmp/other-$1"
  commit "$tmp/other-$1"
  git -C "$tmp/other-$1" push -q
}
# state <mode> <name>: "ahead behind dirty", as printed by `_git <mode>`.
state() { "$cli" _git "$1" | awk -F'\t' -v p="$new/$2" '$4 == p { print $1, $2, $3 }'; }

for name in clean dirty untracked ahead behind "with space" detached gone; do clone_of "$name"; done
echo x >"$new/dirty/f"; git -C "$new/dirty" add f
echo x >"$new/untracked/f"
commit "$new/ahead"; commit "$new/ahead"
elsewhere behind
echo x >"$new/with space/a b"
git -C "$new/detached" checkout -q --detach
git -C "$new/gone" checkout -q -b feature && commit "$new/gone"
git init -q "$new/local"; commit "$new/local"
git init -q "$new/unborn"
mkdir -p "$new/plain" "$new/fake/.git"
git init -q "$tmp" # a repo above the projects must not lend them its state

check "in step with its remote" "0 0 0" "$(state status clean)"
check "staged change" "0 0 1" "$(state status dirty)"
check "untracked file" "0 0 1" "$(state status untracked)"
check "commits to push" "2 0 0" "$(state status ahead)"
check "a folder name with a space" "0 0 1" "$(state status "with space")"
check "detached head" "0 0 0" "$(state status detached)"
check "a branch never pushed counts its commits" "1 0 0" "$(state status gone)"
check "without a remote there is nothing to push" "0 0 0" "$(state status local)"
check "a repo with no commits yet" "0 0 0" "$(state status unborn)"
check "a plain folder has no state" "" "$(state status plain)"
check "nor does one with a .git that is not a repo" "" "$(state status fake)"
check "status alone does not know what is on the remote" "0 0 0" "$(state status behind)"

before=$(git -C "$new/behind" rev-parse HEAD)
check "fetch finds the commits to pull" "0 1 0" "$(state fetch behind)"
check "and does not touch the project" "$before" "$(git -C "$new/behind" rev-parse HEAD)"
check "status then knows them" "0 1 0" "$(state status behind)"
check "a project fetched a moment ago is left alone" "" "$(state fetch behind)"
touch -d '10 minutes ago' "$new/behind/.git/FETCH_HEAD"
check "and is fetched again later" "0 1 0" "$(state fetch behind)"
touch -d '10 minutes ago' "$new/behind/.git/FETCH_HEAD"
config '{ "git": { "fetchEvery": 60 } }'
check "how often can be set" "" "$(state fetch behind)"
rm "$new/clean/.git/FETCH_HEAD"; git -C "$new/clean" remote set-url origin "$tmp/nowhere"
check "a remote that cannot be reached is skipped" "" "$(state fetch clean)"
git -C "$new/clean" config core.fsmonitor "touch $tmp/ran"
"$cli" _git status >/dev/null
check "a project's own hooks are not run" "no" "$([[ -e $tmp/ran ]] && echo yes || echo no)"

"$cli" >/dev/null 2>&1
check "the launcher opens with the last known state" '{"ahead":0,"behind":1,"dirty":false}' \
  "$(jq -c --arg p "$new/behind" '.git.projects[$p]' "$tmp/payload")"
config '{ "git": { "fetch": false } }'
rm -f "$new/ahead/.git/FETCH_HEAD"
check "fetch can be turned off" "" "$("$cli" _git fetch)"
config '{ "git": { "status": false } }'
check "the state can be turned off" "" "$("$cli" _git status; "$cli" _git fetch)"
"$cli" >/dev/null 2>&1
check "and then nothing is shown" '{"status":false,"fetch":false,"projects":{}}' "$(jq -c '.git' "$tmp/payload")"
rm -f "$XDG_CONFIG_HOME/oma-project/config.jsonc"

# --- GitHub ---
row() { printf '{"full_name":"%s","private":%s,"pushed_at":%s}\n' "$1" "$2" "$3"; }
{ row me/old false '"2020-01-01T00:00:00Z"'; row Me/App true '"2026-01-01T00:00:00Z"'; row org/tool false '"2025-01-01T00:00:00Z"'; row me/evil false null; } >"$STUB_REPOS"
remote() { git -C "$new/local" remote remove origin 2>/dev/null; git -C "$new/local" remote add origin "$1"; }
path_of() { "$cli" _github | tail -1 | jq -r --arg r "$1" '.repos[] | select(.repo == $r).path'; }

out=$("$cli" _github)
check "the first time there is one answer" "1" "$(wc -l <<<"$out")"
check "newest first, whoever owns them" "Me/App org/tool me/old me/evil" "$(jq -r '[.repos[].repo] | join(" ")' <<<"$out")"
check "with the account and its organizations" "Me Empty org" "$(jq -r '[.login] + .orgs | join(" ")' <<<"$out")"
check "private ones are marked" "true" "$(jq -r '.repos[0].private' <<<"$out")"
out=$("$cli" _github)
check "later the saved list comes first, then the fresh one" "true false" "$(jq -r '.cached' <<<"$out" | tr '\n' ' ' | sed 's/ $//')"
for url in https://github.com/me/app https://github.com/me/app.git/ git@github.com:Me/App.git \
  ssh://git@github.com/me/app.git ssh://git@ssh.github.com:443/me/app.git git@github.com-work:me/app https://tok@github.com/me/app; do
  remote "$url"
  check "recognised as cloned: $url" "$new/local" "$(path_of Me/App)"
done
for url in https://gitlab.com/me/app https://notgithub.com/me/app https://github.com.evil.com/me/app; do
  remote "$url"
  check "not taken for GitHub: $url" "" "$(path_of Me/App)"
done
check "offline keeps the saved list and says so" "4 failed" \
  "$(STUB_GH=offline "$cli" _github | jq -rs '"\(.[0].repos | length) \(.[1].error)"')"
check "another account does not see the saved list" "1" "$(STUB_TOKEN=other STUB_GH=offline "$cli" _github | wc -l)"
check "signed out shows no saved list" '{"error":"auth"}' "$(STUB_GH=auth "$cli" _github | jq -c .)"
check "an expired session" "auth" "$(STUB_GH=expired "$cli" _github | tail -1 | jq -r .error)"

out=$("$cli" clone me/newone)
check "cloning runs in a terminal in the projects folder" "yes" \
  "$([[ $out == *"xdg-terminal-exec --dir=$new --app-id=org.omarchy.oma-project -e env PATH="*"OMA_NEW_TTL= "*"OMA_CLONE_REPO=me/newone $cli _scaffold" ]] && echo yes || echo "no: $out")"
# What that terminal runs.
scaffold() {
  env OMA_NEW_NAME="${1#*/}" OMA_NEW_PATH="$new/${1#*/}" OMA_NEW_DIR="$new" OMA_NEW_THEN=editor OMA_NEW_GIT=false \
    OMA_NEW_TERMINAL=true OMA_NEW_FAILED=failed OMA_CLONE_REPO="$1" \
    OMA_NEW_COMMAND="$(sed -n "s/^clone_command='\(.*\)'$/\1/p" "$cli")" "$cli" _scaffold </dev/null
}
check "it clones, then opens the editor" "gh repo clone me/newone $new/newone / omarchy-launch-editor $new/newone" \
  "$(scaffold me/newone | paste -sd/ | sed 's:/omarchy: / omarchy:')"
check "a failed clone says so and opens nothing" "failed" "$(scaffold me/broken | tr -d '\n')"
check "a folder with that name is not touched" "notify-send Projects plain already exists" "$("$cli" clone other/plain)"
what() { "$cli" clone "$@" 2>/dev/null | grep -o 'OMA_NEW_NAME=[^ ]*\|OMA_CLONE_[A-Z]*=[^ ]*' | cut -d= -f2- | paste -sd' '; }
for url in https://github.com/Octo/hello.git github.com/Octo/hello git@github.com:Octo/hello.git 'https://github.com/Octo/hello/tree/main?tab=x#y'; do
  check "a GitHub address: $url" "hello  Octo/hello" "$(what "$url")"
done
check "signed out it is cloned by its address" "hello https://github.com/Octo/hello.git " "$(STUB_GH=auth what https://github.com/Octo/hello)"
check "another host" "cool https://gitlab.com/g/s/cool " "$(what https://gitlab.com/g/s/cool/-/tree/main)"
check "another host, by ssh" "cool git@codeberg.org:me/cool.git " "$(what git@codeberg.org:me/cool.git)"
check "as a temporary project" "yes" "$([[ $("$cli" clone me/another --ttl=2h) == *"OMA_NEW_TTL=7200 "* ]] && echo yes)"
git init -q "$tmp/src/cool"; commit "$tmp/src/cool" elsewhere
OMA_NEW_NAME=cool OMA_NEW_PATH=$new/cool OMA_NEW_DIR=$new OMA_NEW_THEN=editor OMA_NEW_GIT=false OMA_NEW_TERMINAL=true \
  OMA_CLONE_REPO='' OMA_CLONE_URL=$tmp/src/cool OMA_NEW_COMMAND="$(sed -n "s/^clone_command='\(.*\)'$/\1/p" "$cli")" \
  "$cli" _scaffold </dev/null >/dev/null 2>&1
check "a clone from elsewhere runs git" "elsewhere" "$(git -C "$new/cool" log -1 --format=%s)"
for bad in app ../x me/.. 'me/a;b' me/a/b -x/y 'ext::sh -c x' --upload-pack=x file:///etc https://github.com/me 'https://x.com/a b' /etc; do
  check "refused: $bad" "" "$("$cli" clone "$bad" 2>/dev/null)"
done

rm "$tmp/bin/gh"
# A PATH where gh does not exist, whatever this machine has.
mkdir "$tmp/nogh"
ln -s /usr/bin/* "$tmp/nogh/"; rm -f "$tmp/nogh/gh"
printf '#!/bin/bash\nPATH=%s:%s exec bash "$@"\n' "$tmp/bin" "$tmp/nogh" >"$tmp/bin/fake-shell"; chmod +x "$tmp/bin/fake-shell"
rm -f "$XDG_CACHE_HOME/oma-project/path"
check "without gh" '{"error":"missing"}' "$(SHELL=$tmp/bin/fake-shell PATH=$tmp/bin:$tmp/nogh "$cli" _github | jq -c .)"

echo
if ((failures)); then echo "$failures failed"; exit 1; fi
echo "all passed"

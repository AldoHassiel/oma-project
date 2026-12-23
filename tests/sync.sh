#!/bin/bash
# Checks pulling and pushing from the launcher, making a project temporary and
# switching GitHub accounts. Remotes are folders on this machine and `gh` is a
# stub: no network is used.
#
#   tests/sync.sh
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

for stub in setsid notify-send systemd-run; do
  printf '#!/bin/bash\necho "%s $*"\n' "$stub" >"$tmp/bin/$stub"
done
printf '#!/bin/bash\necho nvim\n' >"$tmp/bin/omarchy-default-editor"
printf '#!/bin/bash\n' >"$tmp/bin/omarchy-default-agent"
mkdir -p "$XDG_CONFIG_HOME/omarchy"
echo '{ "plugins": [{ "id": "aldo.oma-project" }] }' >"$XDG_CONFIG_HOME/omarchy/shell.json"
# gh with two accounts; $tmp/active holds the active one.
cat >"$tmp/bin/gh" <<'GH'
#!/bin/bash
active=$(<"$STUB/active")
case "$1 $2" in
"auth git-credential") exit 1 ;;
"auth status")
  [[ -e $STUB/oldgh && $* == *--json* ]] && exit 1
  if [[ $* == *--json* ]]; then
    jq -n --arg a "$active" '{hosts:{"github.com":["Me","Work"] | map({login: ., active: (. == $a)})}}'
  else
    for a in Me Work; do echo "  ok Logged in to github.com account $a (keyring)"; echo "  - Active account: $([[ $a == "$active" ]] && echo true || echo false)"; done
  fi ;;
"auth token") [[ $* == *"--user "* ]] && echo "token-${@: -1}" || echo "token-$active" ;;
"auth switch") echo "${@: -1}" >"$STUB/active" ;;
"api --hostname") [[ -e $STUB/offline ]] && exit 1; [[ $GH_TOKEN == token-Work ]] && printf '42\tWork Person\n' || printf '1\tMe\n' ;;
esac
GH
chmod +x "$tmp"/bin/*; echo Me >"$tmp/active"
export PATH=$tmp/bin:$PATH STUB=$tmp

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
# how <pull|push> <name>: how it went, then "ahead behind dirty".
how() { "$cli" _sync "$1" "$new/$2" | awk -F'\t' '/^=/ { h = substr($0, 2); next } { s = $1 " " $2 " " $3 } END { print h, s }'; }
tip() { git -C "$1" rev-parse "${2:-HEAD}"; }
# both <name> <file>: a commit on each side.
both() {
  clone_of "$1"; git clone -q "$tmp/remotes/$1.git" "$tmp/other-$1"
  echo theirs >"$tmp/other-$1/$2"; git -C "$tmp/other-$1" add .; commit "$tmp/other-$1" theirs; git -C "$tmp/other-$1" push -q
  echo mine >"$new/$1/mine"; git -C "$new/$1" add .; commit "$new/$1" mine
}

clone_of a
check "nothing to pull" "upToDate 0 0 0" "$(how pull a)"
check "nothing to push" "nothing 0 0 0" "$(how push a)"
elsewhere a
check "pull brings the commits" "pulled 0 0 0" "$(how pull a)"
check "and they are there" "$(tip "$tmp/remotes/a.git" main)" "$(tip "$new/a")"
echo x >"$new/a/f"
check "with changes but no commit there is nothing to push" "uncommitted 0 0 1" "$(how push a)"
commit "$new/a"
check "push sends the commits and leaves the changes" "pushed 0 0 1" "$(how push a)"
check "the remote has them" "$(tip "$new/a")" "$(tip "$tmp/remotes/a.git" main)"
check "the state is kept for the next time" "0 0 1" "$(awk -F'\t' -v p="$new/a" '$4 == p { print $1, $2, $3 }' "$XDG_CACHE_HOME/oma-project/git.tsv")"
git -C "$new/a" checkout -q -b topic; commit "$new/a"
check "a branch that follows none cannot be pulled" "noUpstream 1 0 1" "$(how pull a)"
check "a new branch is created on the remote" "pushed 0 0 1" "$(how push a)"
check "and followed from then on" "origin/topic" "$(git -C "$new/a" rev-parse --abbrev-ref '@{u}')"

both b theirs
check "push does not run over the remote" "behind 1 1 0" "$(how push b)"
before=$(tip "$new/b")
check "without a way to join both sides nothing is done" "diverged 1 1 0 $before" "$(how pull b) $(tip "$new/b")"
git config --global pull.rebase true
echo y >>"$new/b/mine"
check "nor with changes in the way" "dirty 1 1 1 $before" "$(how pull b) $(tip "$new/b")"
git -C "$new/b" checkout -q mine
check "rebase, if that is how the user pulls" "pulled 1 0 0 mine theirs" "$(how pull b) $(git -C "$new/b" log -2 --format=%s | paste -sd' ')"
git config --global pull.rebase false
both m theirs
check "merge, if that is how the user pulls" "pulled 2 0 0" "$(how pull m)"
for mode in true false; do
  git config --global pull.rebase $mode
  both "conflict-$mode" mine; before=$(tip "$new/conflict-$mode")
  check "a conflict leaves the project as it was (rebase $mode)" "conflict 1 1 0 $before mine" \
    "$(how pull "conflict-$mode") $(tip "$new/conflict-$mode") $(cat "$new/conflict-$mode/mine")"
done
clone_of over; git clone -q "$tmp/remotes/over.git" "$tmp/other-over"
echo t >"$tmp/other-over/f"; git -C "$tmp/other-over" add .; commit "$tmp/other-over"; git -C "$tmp/other-over" push -q
echo precious >"$new/over/f"
check "a file of mine is never written over" "dirty 0 1 1 precious" "$(how pull over) $(cat "$new/over/f")"

git init -q "$new/local"; commit "$new/local"; mkdir "$new/plain"
check "no remote" "noRemote 0 0 0" "$(how push local)"
check "not a repository" "noRepo " "$(how pull plain)"
git -C "$new/local" remote add origin "$tmp/nowhere"
check "a remote that is not there" "failed 1 0 0" "$(how push local)"
touch "$new/a/.git/MERGE_HEAD"
check "a merge under way is left alone" "busy" "$(how pull a | cut -d' ' -f1)"; rm "$new/a/.git/MERGE_HEAD"
git init -q --bare "$tmp/remotes/void.git"; git clone -q "$tmp/remotes/void.git" "$new/void" 2>/dev/null
check "a repository with no commits" "uncommitted 0 0 0" "$(how push void)"
check "from a terminal it says how it went" "already up to date 0" "$("$cli" pull "$new/b") $?"
check "and fails when it did not work" "it has no remote 1" "$(git -C "$new/local" remote remove origin; out=$("$cli" push "$new/local"); echo "$out $?")"

# --- Temporary ---
temps=$XDG_STATE_HOME/oma-project/temps
"$cli" temp "$new/a" 2h
check "a project can be made temporary" "yes" "$(awk -F'\t' -v p="$new/a" -v now="$(date +%s)" '$2 == p && $1 > now + 7190 && $1 < now + 7210 { print "yes" }' "$temps")"
"$cli" temp "$new/a"
check "again only changes its time" "1" "$(grep -c . "$temps")"
mkdir "$tmp/outside"; "$cli" temp "$tmp/outside" 2>/dev/null; "$cli" temp "$new/b" soon 2>/dev/null
check "not a folder outside, nor for a time that is not one" "1" "$(grep -c . "$temps")"
"$cli" keep "$new/a"
check "and be kept after all" "0" "$(grep -c . "$temps")"

# --- Accounts ---
git config --global user.name "My Name"; git config --global user.email me@mail
authors=$XDG_CONFIG_HOME/oma-project/authors.conf
who() { echo "$(<"$tmp/active") $(git config --global user.name) <$(git config --global user.email)>"; }
shown() { jq -r '[.accounts[] | "\(.active) \(.login) \(.author)"] | join("; ")'; }
check "the accounts and their authors" "true Me My Name <me@mail>; false Work " "$("$cli" _accounts | shown)"
touch "$tmp/offline"
check "an account whose author is not known is not switched to" '{"error":"switch"} Me My Name <me@mail>' "$("$cli" _accounts Work) $(who)"
rm "$tmp/offline"
check "switching changes the account and the author" "false Me My Name <me@mail>; true Work Work Person <42+Work@users.noreply.github.com>" "$("$cli" _accounts Work | shown)"
check "in gh and in git" "Work Work Person <42+Work@users.noreply.github.com>" "$(who)"
"$cli" _accounts Me >/dev/null
check "and back, with the author it had" "Me My Name <me@mail>" "$(who)"
check "each author is kept once" "3 600" "$(grep -c . "$authors") $(stat -c %a "$authors")"
sed -i 's/^Work|.*/Work|Boss|boss@work/' "$authors"
"$cli" account work >/dev/null 2>&1; "$cli" account Work >/dev/null
check "the file can be edited" "Work Boss <boss@work>" "$(who)"
touch "$tmp/oldgh"
check "with an older gh" "false Me My Name <me@mail>; true Work Boss <boss@work>" "$("$cli" _accounts | shown)"; rm "$tmp/oldgh"
config '{ "github": { "switchAuthor": false } }'
"$cli" _accounts Me >/dev/null
check "the author can be left alone" "Me Boss <boss@work>" "$(who)"
check "an account that is not signed in" '{"error":"switch"}' "$("$cli" _accounts nobody)"

echo
if ((failures)); then echo "$failures failed"; exit 1; fi
echo "all passed"

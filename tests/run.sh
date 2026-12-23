#!/bin/bash
# Checks technology detection, config merging and the commands each action
# launches. Nothing is opened: the launch helpers are replaced by stubs that
# print what they were asked to run.
#
#   tests/run.sh
set -uo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cli=$repo/bin/oma-project
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

export HOME=$tmp/home XDG_CONFIG_HOME=$tmp/home/.config XDG_CACHE_HOME=$tmp/home/.cache
export PROJECTS_ROOT=$tmp/projects LANG=en_US.UTF-8 SHELL=$tmp/bin/fake-shell
unset LC_ALL LC_MESSAGES
mkdir -p "$HOME" "$XDG_CONFIG_HOME/oma-project" "$PROJECTS_ROOT" "$tmp/bin"

for stub in setsid omarchy-launch-editor omarchy-launch-tui omarchy-agent notify-send systemd-run; do
  printf '#!/bin/bash\necho "%s $*"\n' "$stub" >"$tmp/bin/$stub"
done
printf '#!/bin/bash\necho "${STUB_AGENT:-}"\n' >"$tmp/bin/omarchy-default-agent"
printf '#!/bin/bash\necho nvim\n' >"$tmp/bin/omarchy-default-editor"
# Stands in for the user's shell: its startup adds a folder to PATH.
mkdir -p "$tmp/rc-bin"
printf '#!/bin/bash\necho banner\nPATH=%s:$PATH exec bash "$@"\n' "$tmp/rc-bin" >"$tmp/bin/fake-shell"
printf '#!/bin/bash\n' >"$tmp/bin/lazygit"
chmod +x "$tmp"/bin/*
export PATH=$tmp/bin:$PATH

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

nopath() { sed 's/ PATH=[^ ]*//'; }
project() { mkdir -p "$PROJECTS_ROOT/$1"; }
file() { mkdir -p "$(dirname "$PROJECTS_ROOT/$1")"; printf '%s' "${2:-}" >"$PROJECTS_ROOT/$1"; }
tech() { "$cli" list | awk -F'\t' -v name="$1" '$1 == name { print $3 }'; }
config() { printf '%s\n' "$1" >"$XDG_CONFIG_HOME/oma-project/config.jsonc"; }

file next/package.json '{"dependencies":{"next":"1","react":"1"}}'
file react/package.json '{"dependencies":{"react":"1"}}'
file ts/package.json '{}'
file ts/tsconfig.json '{}'
file node/package.json '{}'
file rust/Cargo.toml
file fastapi/requirements.txt 'FastAPI==1'
file python/main.py
file laravel/composer.json
file laravel/artisan
file cpp/Makefile
file cpp/src/main.cpp
file c/Makefile
file godot/project.godot
file mono/front-end/package.json '{"dependencies":{"react":"1"}}'
file mono/back-end/go.mod
file scripts/bin/tool
file loose/run.sh
project repo/.git
project empty
project "with space"
file "with space/go.mod"

file bunapp/package.json '{"dependencies":{"react":"1"}}'
file bunapp/bun.lock
file bunonly/package.json '{}'
file bunonly/bun.lock
file symfony/composer.json '{"require":{"symfony/framework-bundle":"7"}}'
file phoenix/mix.exs '{:phoenix, "~> 1.7"}'
file elixir/mix.exs 'defmodule X do end'
file zig/build.zig
file ocaml/dune-project
file clojure/deps.edn
file scala/build.sbt
file fsharp/app.fsproj
check "a framework still wins in a Bun project" "React" "$(tech bunapp)"
check "Bun" "Bun" "$(tech bunonly)"
check "Symfony" "Symfony" "$(tech symfony)"
check "Phoenix" "Phoenix" "$(tech phoenix)"
check "Elixir" "Elixir" "$(tech elixir)"
check "Zig" "Zig" "$(tech zig)"
check "OCaml" "OCaml" "$(tech ocaml)"
check "Clojure" "Clojure" "$(tech clojure)"
check "Scala" "Scala" "$(tech scala)"
check "F#" "F#" "$(tech fsharp)"
check "Next.js wins over React" "Next.js" "$(tech next)"
check "React" "React" "$(tech react)"
check "TypeScript by tsconfig" "TypeScript" "$(tech ts)"
check "Node.js fallback" "Node.js" "$(tech node)"
check "Rust" "Rust" "$(tech rust)"
check "FastAPI, case-insensitive" "FastAPI" "$(tech fastapi)"
check "Python from a .py file" "Python" "$(tech python)"
check "Laravel needs both files" "Laravel" "$(tech laravel)"
check "C++ needs a build file and sources" "C++" "$(tech cpp)"
check "C" "C" "$(tech c)"
check "monorepo lists two technologies" "Go + React" "$(tech mono)"
check "bin/ means a script repo" "Shell" "$(tech scripts)"
check "loose .sh files" "Shell" "$(tech loose)"
check "bare git repo" "Git" "$(tech repo)"
check "plain folder, in English" "Folder" "$(tech empty)"
check "folder name with a space" "Go" "$(tech "with space")"
check "cached run gives the same list" "$("$cli" list)" "$("$cli" list)"

LANG=es_MX.UTF-8 check "language follows the locale" "Carpeta" "$(LANG=es_MX.UTF-8 tech empty)"
LANG=fr_FR.UTF-8 check "unknown language falls back to English" "Folder" "$(LANG=fr_FR.UTF-8 tech empty)"

config '// a comment
{
  "language": "es",
  "ignore": ["emp*"],
  "technologies": [{ "name": "Mine", "icon": "e6a9", "files": ["Cargo.toml"] }],
  "icons": { "Go": "U+E626" },
  "strings": { "action.files": "explorador" },
  "actions": {
    "files": { "key": "f" },
    "ide": { "enabled": false },
    "docker": { "key": "d", "command": "lazydocker", "terminal": true },
  },
}'
check "user technology comes first" "Mine" "$(tech rust)"
check "ignored folders are left out" "" "$(tech empty)"
check "icon override, as a code point" $'' "$("$cli" list | awk -F'\t' '$1 == "with space" { print $2 }')"
check "changed key, disabled and added actions" \
  '["editor:Return","terminal:t","files:f","agent:a","agents:A","lazygit:g","new:n","temp:N","github:G","accounts:u","pull:L","push:P","pin:p","keep:K","delete:d","root-terminal:r","root-files:R","config:c","help:?","docker:d"]' \
  "$("$cli" config show | jq -c '[.actions[] | "\(.id):\(.keys[0])"]')"
check "config language wins" "es" "$("$cli" config show | jq -r .language)"

config '{ "actions": '
check "a broken config falls back to defaults" "Rust" "$(tech rust 2>/dev/null)"
rm -f "$XDG_CONFIG_HOME/oma-project/config.jsonc"

p=$PROJECTS_ROOT/rust
check "editor" "omarchy-launch-editor $p" "$("$cli" run editor "$p" Rust)"
check "terminal opens in the project and enters it" \
  "setsid uwsm-app -- xdg-terminal-exec --dir=$p -e bash -c cd -- \"\$1\" && exec \"\${SHELL:-bash}\" oma-project $p" \
  "$("$cli" run terminal "$p")"
check "lazygit runs in a terminal in the project" \
  "setsid uwsm-app -- xdg-terminal-exec --dir=$p --app-id=org.omarchy.lazygit -e env OMA_PROJECT_PATH=$p OMA_PROJECT_NAME=rust bash -c lazygit" \
  "$("$cli" run lazygit "$p" | nopath)"
check "agent opens the default agent in the project" \
  "setsid uwsm-app -- xdg-terminal-exec --dir=$p --app-id=org.omarchy.agent -e bash -c cd -- \"\$1\" && exec omarchy-agent --inline oma-project $p" \
  "$(STUB_AGENT=claude "$cli" run agent "$p")"
check "agent offers the picker when none is set" "omarchy-agent --pick" "$("$cli" run agent "$p")"
printf '#!/bin/bash\n' >"$tmp/bin/nvim" && chmod +x "$tmp/bin/nvim"
check "terminal IDEs open in a terminal" "omarchy-launch-tui nvim -- $p" "$("$cli" run ide "$p" nvim)"
printf '#!/bin/bash\n' >"$tmp/bin/godot" && chmod +x "$tmp/bin/godot"
check "Godot projects open in Godot" \
  "setsid uwsm-app -- env OMA_PROJECT_PATH=$PROJECTS_ROOT/godot OMA_PROJECT_NAME=godot bash -c godot --editor --path \"\$OMA_PROJECT_PATH\"" \
  "$("$cli" run editor "$PROJECTS_ROOT/godot" Godot | nopath)"
config '{ "technologies": [{ "name": "Mine", "files": ["Cargo.toml"], "open": "no-such-program ." }] }'
check "a missing opener falls back to the editor" "omarchy-launch-editor $p" "$("$cli" run editor "$p" Mine)"
check "missing program is reported, not run" "notify-send Projects nope is not installed" \
  "$(config '{ "actions": { "x": { "key": "x", "command": "nope --flag" } } }'; "$cli" run x "$p")"

# --- New projects ---
rm -f "$XDG_CONFIG_HOME/oma-project/config.jsonc"
printf '#!/bin/bash\necho "cargo $*"; mkdir -p "${@: -1}"\n' >"$tmp/bin/cargo" && chmod +x "$tmp/bin/cargo"
new=$PROJECTS_ROOT
has() { [[ $2 == *"$1"* ]] && echo yes || echo "no: $2"; }

check "empty template opens the editor in the new folder" \
  "omarchy-launch-editor $new/blank" "$("$cli" create empty blank)"
check "empty template does not start a git repo" "no" "$([[ -e $new/blank/.git ]] && echo yes || echo no)"

check "skeleton template opens the editor" "omarchy-launch-editor $new/site" "$("$cli" create vanilla site)"
check "skeleton files are copied" "index.html script.js styles.css" "$(ls "$new/site" | tr '\n' ' ' | sed 's/ $//')"
check "{{name}} is filled in" "<title>site</title>" "$(grep -o '<title>.*</title>' "$new/site/index.html")"
check "new projects start a git repo" "yes" "$([[ -d $new/site/.git ]] && echo yes || echo no)"

check "answers reach the command" "cargo new --lib crate1" "$("$cli" create rust crate1 kind=--lib | head -1)"
check "an answer that is not an option is dropped" "cargo new crate2" \
  "$("$cli" create rust crate2 'kind=; touch /tmp/x' | head -1)"
check "a question the template does not ask is dropped" "cargo new crate3" \
  "$("$cli" create rust crate3 PATH=/nope | head -1)"

# Omarchy's development environments, with their tools stubbed.
for tool in go mix dune zig; do
  printf '#!/bin/bash\necho "%s $*"\n' "$tool" >"$tmp/bin/$tool"
done
chmod +x "$tmp"/bin/*
check "Go: skeleton and module" "go mod init gopher / package main" \
  "$("$cli" create go gopher | head -1) / $(head -1 "$new/gopher/main.go")"
check "Elixir: a dashed name gets a valid app name" "mix new my-app.v2 --app my_app_v2" "$("$cli" create elixir my-app.v2 | head -1)"
check "OCaml: a dashed name gets a valid project name" "dune init proj my_lib my-lib" "$("$cli" create ocaml my-lib | head -1)"
check "Zig: runs inside the new folder" "zig init" "$("$cli" create zig zigzag | head -1)"
check "every template has a command or a skeleton that exists" "" \
  "$("$cli" config show | jq -r '.templates[] | select(.skeleton != "") | .skeleton' | while read -r s; do [[ -d $repo/skeletons/$s ]] || echo "missing $s"; done)"

printf '#!/bin/bash\n' >"$tmp/bin/pnpm" && chmod +x "$tmp/bin/pnpm"
out=$("$cli" create react-vite app language=react-ts 'pm=pnpm create vite')
check "terminal templates run in a terminal in the projects folder" "yes" \
  "$(has "xdg-terminal-exec --dir=$new --app-id=org.omarchy.oma-project -e env PATH=" "$out")"
check "terminal templates carry name, answers and command" "yes" \
  "$(has "OMA_NEW_NAME=app" "$out" | grep -q yes && has "language=react-ts pm=pnpm create vite $cli _scaffold" "$out")"
check "the scaffolder's command" '$pm "$OMA_NEW_NAME" --template $language' \
  "$("$cli" config show | jq -r '.templates[] | select(.id == "react-vite").command')"

check "an existing folder is not overwritten" "notify-send Projects site already exists" "$("$cli" create vanilla site)"
check "bad names are refused" "notify-send Projects “../x” is not a valid project name" "$("$cli" create vanilla ../x)"
check "unknown template" "" "$("$cli" create nope x 2>/dev/null)"

mkdir -p "$XDG_CONFIG_HOME/oma-project/skeletons/mine/src"
echo 'hello {{name}}' >"$XDG_CONFIG_HOME/oma-project/skeletons/mine/src/a.txt"
config '{
  "newProject": { "git": false },
  "templates": {
    "godot": null,
    "mine": { "name": "Mine", "skeleton": "mine", "ask": [{ "id": "who", "options": ["a", "b"] }], "command": "echo $who > \"$OMA_NEW_NAME/who.txt\"" }
  }
}'
"$cli" create mine own who=b >/dev/null
check "user skeleton and command" "hello own / b" "$(cat "$new/own/src/a.txt") / $(cat "$new/own/who.txt")"
check "git can be turned off" "no" "$([[ -e $new/own/.git ]] && echo yes || echo no)"
check "templates can be removed and added" "false true" \
  "$("$cli" config show | jq -r '[.templates[].id] | "\(index("godot") != null) \(index("mine") != null)"')"

printf '#!/bin/bash\nexit 3\n' >"$tmp/bin/cargo"
check "a failed command is reported" "notify-send Projects Could not create bad" "$("$cli" create rust bad kind=--bin)"

# --- Pins, delete and the projects folder ---
rm -f "$XDG_CONFIG_HOME/oma-project/config.jsonc"
export XDG_STATE_HOME=$tmp/home/.local/state
pins=$XDG_STATE_HOME/oma-project/pins
"$cli" pin "$new/rust"; "$cli" pin "$new/c"
check "pin adds projects" "$new/rust $new/c" "$(tr '\n' ' ' <"$pins" | sed 's/ $//')"
"$cli" pin "$new/rust"
check "pin again unpins" "$new/c" "$(cat "$pins")"

check "projects folder in a terminal" "yes" \
  "$(has "xdg-terminal-exec --dir=$new -e bash -c cd -- " "$("$cli" run root-terminal "$new")")"
check "projects folder in the file manager" "yes" "$(has "$new" "$("$cli" run root-files "$new")")"

printf '#!/bin/bash\n[[ $1 == trash ]] && mkdir -p %s/trash && mv -- "$3" %s/trash/\n' "$tmp" "$tmp" >"$tmp/bin/gio" && chmod +x "$tmp/bin/gio"
check "delete needs the typed name to match" "kept" "$("$cli" run delete "$new/c" wrong 2>/dev/null; [[ -d $new/c ]] && echo kept)"
check "delete refuses folders outside the projects folder" "kept" \
  "$(mkdir -p "$tmp/elsewhere/x"; "$cli" run delete "$tmp/elsewhere/x" x 2>/dev/null; [[ -d $tmp/elsewhere/x ]] && echo kept)"
check "delete moves the project to the trash" "notify-send Projects c was moved to the trash" "$("$cli" run delete "$new/c" c)"
check "the project is gone and recoverable" "yes yes" \
  "$([[ ! -e $new/c ]] && echo yes) $([[ -d $tmp/trash/c ]] && echo yes)"
check "a deleted project is unpinned" "" "$(cat "$pins")"
printf '#!/bin/bash\nexit 1\n' >"$tmp/bin/gio"
check "a failed trash does not delete for good" "notify-send Projects Could not delete node / kept" \
  "$("$cli" run delete "$new/node" node) / $([[ -d $new/node ]] && echo kept)"
config '{ "trash": false }'
check "trash off deletes for good" "notify-send Projects node was deleted / gone" \
  "$("$cli" run delete "$new/node" node) / $([[ ! -e $new/node ]] && echo gone)"

# --- Temporary projects ---
rm -f "$XDG_CONFIG_HOME/oma-project/config.jsonc"
printf '#!/bin/bash\n[[ $1 == trash ]] && mkdir -p %s/trash && mv -- "$3" %s/trash/\n' "$tmp" "$tmp" >"$tmp/bin/gio"
temps=$XDG_STATE_HOME/oma-project/temps
now=$(date +%s)
due() { awk -F'\t' -v p="$1" '$2 == p { print $1 }' "$temps"; }
near() { (($1 >= $2 - 5 && $1 <= $2 + 5)) && echo yes || echo "no: $1 vs $2"; }

printf '#!/bin/bash\necho "$*" >>%s/timers\n' "$tmp" >"$tmp/bin/systemd-run"
out=$("$cli" create vanilla scratch --ttl=2h)
check "a temporary project is created like any other" "yes" "$(has "omarchy-launch-editor $new/scratch" "$out")"
check "it expires after the time given" "yes" "$(near "$(due "$new/scratch")" $((now + 7200)))"
check "a timer is set to remove it on time" "yes" "$(has "--user --quiet --collect --on-active=7205s --timer-property=AccuracySec=1min -- $cli purge" "$(cat "$tmp/timers")")"
"$cli" create vanilla scratch2 --ttl >/dev/null
check "without a time it lasts the default 24 hours" "yes" "$(near "$(due "$new/scratch2")" $((now + 86400)))"
config '{ "tempProject": { "ttl": "3d" } }'
"$cli" create vanilla scratch3 --ttl=nonsense >/dev/null
check "a bad time falls back to the config's" "yes" "$(near "$(due "$new/scratch3")" $((now + 259200)))"
check "the config's times reach the launcher" '{"ttl":"3d","options":["1h","6h","24h","3d","7d"],"ask":true}' \
  "$("$cli" config show | jq -c .temp)"
"$cli" create vanilla lasting >/dev/null
check "an ordinary project does not expire" "" "$(due "$new/lasting")"

"$cli" purge
check "nothing is removed before its time" "yes yes yes" \
  "$([[ -d $new/scratch ]] && echo yes) $([[ -d $new/scratch2 ]] && echo yes) $([[ -d $new/scratch3 ]] && echo yes)"
"$cli" keep "$new/scratch2"
check "keep makes a temporary project permanent" "" "$(due "$new/scratch2")"

# Time is up for scratch, for a folder outside the projects folder, and for one already gone.
mkdir -p "$tmp/elsewhere/y"
"$cli" pin "$new/scratch"
printf '%s\t%s\n' 1 "$new/scratch" 1 "$tmp/elsewhere/y" 1 "$new/gone" "$((now + 999))" "$new/scratch3" >"$temps"
check "an expired project goes to the trash" "notify-send Projects scratch expired and was moved to the trash" "$("$cli" purge)"
check "it is gone, recoverable and unpinned" "yes yes yes" \
  "$([[ ! -e $new/scratch ]] && echo yes) $([[ -d $tmp/trash/scratch ]] && echo yes) $(grep -qF "$new/scratch" "$pins" || echo yes)"
check "a folder outside the projects folder is never removed" "kept" "$([[ -d $tmp/elsewhere/y ]] && echo kept)"
check "the others keep their time" "yes" "$(near "$(due "$new/scratch3")" $((now + 999)))"
check "one that is already gone is forgotten" "" "$(due "$new/gone")"
"$cli" run delete "$new/scratch3" scratch3 >/dev/null
check "deleting a temporary project forgets it" "" "$(due "$new/scratch3")"
printf '#!/bin/bash\nexit 1\n' >"$tmp/bin/gio"
printf '%s\t%s\n' 1 "$new/lasting" >"$temps"
check "a failed trash keeps the project and tries again later" "kept 1" \
  "$("$cli" purge; [[ -d $new/lasting ]] && echo kept) $(due "$new/lasting")"

# --- Agents ---
rm -f "$XDG_CONFIG_HOME/oma-project/config.jsonc"
printf '#!/bin/bash\n' >"$tmp/bin/codex" && chmod +x "$tmp/bin/codex"
check "another agent runs in a terminal in the project" "yes" \
  "$(has "--dir=$p --app-id=org.omarchy.agent -e env PATH=" "$("$cli" run agents "$p" codex)" | grep -q yes && has 'bash -c cd -- "$1" && exec codex oma-project' "$("$cli" run agents "$p" codex)")"
check "the default agent keeps Omarchy's way of starting it" "yes" \
  "$(has "exec omarchy-agent --inline" "$(STUB_AGENT=codex "$cli" run agents "$p" codex)")"
config '{ "agents": { "codex": { "command": "codex --full-auto" } } }'
check "an agent's command can be set" "yes" "$(has "&& codex --full-auto oma-project" "$("$cli" run agents "$p" codex)")"
check "an agent that is not installed is reported" "notify-send Projects nope-agent is not installed" "$("$cli" run agents "$p" nope-agent)"
check "Omarchy's agents are known" "24" "$("$cli" config show | jq '.agents | length')"

# --- Start mode ---
rm -f "$XDG_CONFIG_HOME/oma-project/config.jsonc"
check "search is the default start mode" "search" "$("$cli" config show | jq -r .startMode)"
"$cli" start-mode shortcuts
check "start-mode creates the config and sets it" "shortcuts" "$("$cli" config show | jq -r .startMode)"
"$cli" start-mode search
check "start-mode changes it in place" "search / 1" \
  "$("$cli" config show | jq -r .startMode) / $(grep -c '^ *"startMode"' "$XDG_CONFIG_HOME/oma-project/config.jsonc")"
config '// mine
{
  "ignore": ["x"],
  "startMode": "search",
}'
"$cli" start-mode shortcuts
check "the rest of the config is kept" '// mine / ["x"] / shortcuts' \
  "$(head -1 "$XDG_CONFIG_HOME/oma-project/config.jsonc") / $(sed '1d' "$XDG_CONFIG_HOME/oma-project/config.jsonc" | sed -zE 's/,([[:space:]]*[]}])/\1/g' | jq -c .ignore) / $("$cli" config show | jq -r .startMode)"
config '{ "actions": '
"$cli" start-mode search 2>/dev/null
check "a broken config is left as it was" '{ "actions": ' "$(cat "$XDG_CONFIG_HOME/oma-project/config.jsonc")"

# --- PATH of the user's shell ---
rm -f "$XDG_CONFIG_HOME/oma-project/config.jsonc"
printf '#!/bin/bash\necho "rc-tool $*"\n' >"$tmp/rc-bin/rc-tool" && chmod +x "$tmp/rc-bin/rc-tool"
config '{ "actions": { "rc": { "key": "r", "command": "rc-tool hi" } } }'
check "programs added by the shell startup files are found" "yes" \
  "$(has "bash -c rc-tool hi" "$("$cli" run rc "$p")")"
check "and their folder is handed to the command" "yes" "$(has "PATH=$tmp/rc-bin:" "$("$cli" run rc "$p")")"

# --- Keeping the saved PATH fresh ---
rm -f "$XDG_CONFIG_HOME/oma-project/config.jsonc"
saved=$XDG_CACHE_HOME/oma-project/path
config '{ "actions": { "rc": { "key": "r", "command": "rc-tool hi" } } }'
sleep 1.2 # let earlier background refreshes finish

echo "/nowhere" >"$saved"; sleep 0.1; touch "$HOME/.bashrc"
check "a startup file newer than the saved PATH refreshes it first" "yes" \
  "$(has "bash -c rc-tool hi" "$("$cli" run rc "$p")")"

sleep 1.2; echo "/nowhere" >"$saved"
check "otherwise the saved PATH is used as it is" "notify-send Projects rc-tool is not installed" "$("$cli" run rc "$p")"
sleep 1.2
check "and it is refreshed in the background for the next time" "yes" "$(has "$tmp/rc-bin" "$(cat "$saved")")"

# Opening the launcher with a saved PATH that turns out to be old sends the
# fresh lists to the launcher once it is open.
mkdir -p "$XDG_CONFIG_HOME/omarchy"
echo '{ "plugins": [{ "id": "aldo.oma-project" }] }' >"$XDG_CONFIG_HOME/omarchy/shell.json"
printf '#!/bin/bash\n[[ $4 == *\\"update\\":true* ]] && kind=update || kind=open\necho "$2 $kind" >>%s/shell.log\necho ok\n' "$tmp" >"$tmp/bin/omarchy-shell" && chmod +x "$tmp/bin/omarchy-shell"
sleep 1.2; echo "/nowhere" >"$saved"; : >"$tmp/shell.log"
"$cli" >/dev/null 2>&1
sleep 2
check "the launcher opens, then gets the fresh lists" "toggle open / summon update" \
  "$(sed -n '1p' "$tmp/shell.log") / $(sed -n '2p' "$tmp/shell.log")"
: >"$tmp/shell.log"; sleep 1.2
"$cli" >/dev/null 2>&1; sleep 2
check "nothing is sent again when the PATH did not change" "0" "$(grep -c update "$tmp/shell.log")"

echo
if ((failures)); then echo "$failures failed"; exit 1; fi
echo "all passed"

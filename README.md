# oma-project

A keyboard-driven project launcher for [Omarchy](https://omarchy.org). Press a key, pick a project, and open it in your editor, a terminal, the file manager, another IDE, your default coding agent or lazygit. It also creates new projects from templates.

_[Leer en español](README.es.md)_

![oma-project listing projects with their technology icons](preview.png)

- Lists the folders in `~/Projects` (or wherever you say) with an icon for the technology each one uses.
- Follows your Omarchy theme and your machine's language.
- Every key, colour, size, action, editor and technology can be changed from one settings file that updates never touch.

## Install

```bash
omarchy plugin add https://github.com/AldoHassiel/oma-project.git --enable
~/.config/omarchy/plugins/aldo.oma-project/bin/oma-project install   # puts `oma-project` on your PATH
oma-project setup                                                    # binds SUPER + ALT + P
```

Needs `jq`, which Omarchy ships. `lazygit` is only needed for its shortcut, and `gh` (signed in with `gh auth login`) for your GitHub repositories.

From a checkout instead: `bin/oma-project install && oma-project setup`.

## Keys

| Key                             | What it does                                                       |
| ------------------------------- | ------------------------------------------------------------------ |
| `↵`                             | Open in the default editor (Godot projects open in Godot)          |
| `t`                             | Terminal in the project                                            |
| `e`                             | File manager                                                       |
| `i`                             | Pick another IDE                                                   |
| `a`                             | Default agent (`omarchy default agent`) in the project             |
| `A`                             | Pick another installed agent                                       |
| `g`                             | lazygit in the project                                             |
| `n`                             | New project from a template                                        |
| `N`                             | Temporary project: like `n`, but it removes itself (after 24 h by default) |
| `K`                             | Keep a temporary project for good, or make any project temporary   |
| `G`                             | GitHub repositories: clone one of yours, or any by its URL         |
| `L` / `P`                       | Pull / push the project's commits, with the launcher open          |
| `u`                             | Switch or add a GitHub account                                     |
| `p`                             | Pin or unpin the project; pinned ones come first                   |
| `d`                             | Delete the project (to the trash), after typing its name           |
| `r` / `R`                       | Projects folder in a terminal / in the file manager                |
| `c`                             | Open the launcher's settings in the editor                         |
| `?`                             | List of every shortcut                                             |
| Typing                          | Search by name or technology                                       |
| `↑` `↓` `Tab` `Ctrl+p` `Ctrl+n` | Move                                                               |
| `Esc`                           | From the search to the shortcuts, and from the shortcuts to closed |

The footer shows only the essential shortcuts; `?` opens the full list, and `Enter` there runs the one you pick. Type in it to search by what a shortcut does or something related ("trash" finds the one that deletes).

No search needs the exact words: accents, spaces and small mistakes do not matter.

Lists go round: past the last row comes the first, and the other way about.

The launcher opens in search mode: what you type filters the list and `Enter` opens the project. One-letter shortcuts are used after pressing `Esc`, or straight away with `Alt` (`Alt+t`, `Alt+n`). If you would rather it opened with the shortcuts live, set `"startMode": "shortcuts"` or switch it from the `?` list. The launch key also closes it.

## Git and GitHub

Each project shows on the right what is pending, and nothing when it is up to date:

| Mark | Meaning |
| ---- | ------- |
| `●`  | Changes without a commit |
| `↓3` | 3 commits to pull |
| `↑2` | 2 commits to push |

The launcher opens at once with the last known state and refreshes it while it is open. Asking the remotes is a `git fetch` in the background: it never changes your branch or your files.

`L` pulls and `P` pushes without opening the project, and the outcome shows under its name. Neither forces anything: with conflicts, or changes in the way, the project is left as it was and it says why. Committing is done in the project.

`G` lists the repositories your `gh` account can see, yours and those of your organizations and collaborations; `←` `→` show one owner at a time. `Enter` clones the selected one into your projects folder and opens it in the editor, and `Alt+Enter` clones it as a temporary project. To clone any other repository, paste its URL there, or right over the list of projects.

`u` switches between GitHub accounts or signs in to another one. It changes the account used to pull and push and, with it, the author of your commits. See [CONFIG.md](CONFIG.md#github).

## Settings

```bash
oma-project config            # create and open ~/.config/oma-project/config.jsonc
oma-project config defaults   # every setting and its default
oma-project config show       # what is in effect right now
oma-project doctor            # check your config and the install
```

The full reference for every setting is in [CONFIG.md](CONFIG.md).

The file holds only what you want different; the rest keeps its default. It lives outside the plugin folder, so `omarchy plugin update` never conflicts with it. Changes apply the next time you open the launcher. Comments go on their own line and trailing commas are fine. If the file has an error, the launcher still opens with the defaults and tells you.

```jsonc
{
  "launchKey": "SUPER + SHIFT + O",
  "projectDirs": ["~/Projects", "~/Work"],
  "ignore": ["archive", "tmp-*"],

  "appearance": {
    "width": 760,
    "maxRows": 10,
    "detail": "both",
    "colors": { "selectedText": "#a6e3a1" },
  },

  "keys": { "up": ["Up", "k"], "down": ["Down", "j"] },

  "actions": {
    "files": { "key": "f" },
    "ide": { "enabled": false },
    "docker": {
      "key": "d",
      "label": "lazydocker",
      "command": "lazydocker",
      "terminal": true,
    },
  },
}
```

| Setting                   | Meaning                                                                                                                                                                                                                                                                       |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `launchKey`               | Hyprland key that opens the launcher. Applied by `oma-project setup`, and kept in step afterwards.                                                                                                                                                                            |
| `projectDirs`             | Folders whose subfolders are your projects.                                                                                                                                                                                                                                   |
| `ignore`                  | Folder names to leave out; `*` matches anything.                                                                                                                                                                                                                              |
| `language`                | `auto` (the default) or a code such as `en` or `es`.                                                                                                                                                                                                                          |
| `startMode`               | `search` (the default) opens typing; `shortcuts` opens with the shortcuts live.                                                                                                                                                                                               |
| `shortcutModifier`        | Modifier for using a one-key shortcut while searching (`Alt` by default).                                                                                                                                                                                                     |
| `appearance`              | `width`, `maxRows`, `rowHeight`, `fontFamily`, `fontScale`, `cornerRadius` (`-1` follows the theme), `detail` (`tech`, `path`, `both` or `none`), `showIcons`, `showCounter`, `showFooter`, `footer` (columns, rows, order and hidden shortcuts of the footer), and `colors`. |
| `appearance.colors`       | `background`, `text`, `border`, `scrim`, `selectedBackground`, `selectedText`, `selectedBorder`. Empty follows the theme.                                                                                                                                                     |
| `keys`                    | `up`, `down`, `pageUp`, `pageDown`, `search`, `clearSearch`, `close`, `back`. Each is a key or a list of keys.                                                                                                                                                                |
| `actions`                 | What you can do with a project; see below.                                                                                                                                                                                                                                    |
| `ides`                    | Editors offered by "other IDE"; see below.                                                                                                                                                                                                                                    |
| `agents`                  | Agents offered by "other agent"; ships Omarchy's 24. See [CONFIG.md](CONFIG.md#agents).                                                                                                                                                                                       |
| `trash`                   | `true` (the default) sends deleted projects to the trash; `false` deletes them for good.                                                                                                                                                                                      |
| `tempProject`             | How long temporary projects (`N`) last: `{ "ttl": "24h" }`. See [CONFIG.md](CONFIG.md#tempproject). |
| `git`                     | Marks for what each project has to pull, push or commit: `{ "status": true, "fetch": true, "fetchEvery": 5 }`. See [CONFIG.md](CONFIG.md#git). |
| `templates`, `newProject` | Templates for new projects; see below.                                                                                                                                                                                                                                        |
| `technologies`, `icons`   | Technology detection; see below.                                                                                                                                                                                                                                              |
| `strings`                 | Replace any text of the launcher, by its key in [`i18n/en.json`](i18n/en.json).                                                                                                                                                                                               |

Keys are written as `t`, `Return`, `Escape`, `Tab`, `Space`, `F2`, `Ctrl+p`, `Alt+Return`, `Shift+Tab`. A single character is case-sensitive, so `T` is Shift+t.

### Actions

The built-in actions are `editor`, `terminal`, `files`, `ide`, `agent`, `agents`, `lazygit`, `new`, `temp`, `github`, `accounts`, `pull`, `push`, `pin`, `keep`, `delete`, `root-terminal`, `root-files`, `config` and `help`. For any of them you can set `key` (one or a list), `label`, `footer: false` to hide its hint, or `enabled: false` to turn it off.

Give an action a `command` to make it run that instead, and add new actions the same way. The command runs through `bash` in the project folder, with `OMA_PROJECT_PATH` and `OMA_PROJECT_NAME` set. With `"terminal": true` it runs inside a terminal.

```jsonc
"actions": {
  "files": { "command": "thunar ." },
  "agent": { "command": "codex", "terminal": true },
  "github": { "key": "b", "command": "gh browse" }
}
```

### New projects

`n` asks for the template, the name and whatever the template needs (package manager, language…), creates the project in your projects folder and opens it. It ships frontend templates (React + Vite, Vite, Angular, Next.js, Astro, HTML + CSS + JS), backend ones (Express, FastAPI, ASP.NET Core Web API), full-stack ones (Rails, Laravel, Symfony, Phoenix) and minimal ones for every development environment Omarchy installs (Python, JavaScript, Node.js, Bun, Deno, Rust, Go, Zig, .NET, Java, PHP, Elixir, OCaml, Clojure, Scala, empty folder), plus Godot. Only the ones you can use with what is installed are shown.

Templates are data: a command, a skeleton folder to copy, or both. Add your own or change the built-in ones under `templates`:

```jsonc
"templates": {
  "my-stack": {
    "name": "My React stack", "icon": "f0708", "group": "Frontend",
    "command": "git clone --depth 1 https://github.com/<you>/react-starter \"$OMA_NEW_NAME\" && cd \"$OMA_NEW_NAME\" && rm -rf .git && pnpm install",
    "terminal": true, "then": "editor"
  }
}
```

Every property, the questions and the skeleton folders are in [CONFIG.md](CONFIG.md#templates).

### Editors

`ides` lists the programs "other IDE" offers; only installed ones are shown. Add one by its command, or remove one with `null`. `"tui": true` opens it in a terminal.

```jsonc
"ides": {
  "kate": { "name": "Kate", "icon": "f0219" },
  "windsurf": null
}
```

### Technologies and icons

Your `technologies` are checked before the built-in ones in [`techs.json`](techs.json), so they can also override them. The first rule that matches wins.

```jsonc
"technologies": [
  { "name": "Zig", "icon": "e6a9", "files": ["build.zig"] },
  { "name": "Tauri", "icon": "f1617", "files": ["package.json"], "contains": "\"@tauri-apps/api\"" },
  { "name": "Unity", "icon": "e721", "files": ["Assets", "ProjectSettings"], "open": "unityhub" }
],
"icons": { "Python": "e73c" }
```

| Field      | Meaning                                                                                            |
| ---------- | -------------------------------------------------------------------------------------------------- |
| `name`     | Shown under the project, and searchable.                                                           |
| `icon`     | A [Nerd Font](https://www.nerdfonts.com/cheat-sheet) glyph or its code point (`f0708`, `U+F0708`). |
| `files`    | Paths or globs that must all exist in the project. `a\|b` means either one.                        |
| `contains` | A regex (case-insensitive) that must appear in those files.                                        |
| `in`       | Search `contains` in these files instead.                                                          |
| `open`     | A command that opens the project on Enter instead of the editor, if it is installed.               |

`icons` swaps the icon of any technology by name, built-in ones included.

### Languages

The launcher uses the language Omarchy is set to, or the machine's locale (`LANG`) when none was picked, and falls back to English. It ships English and Spanish. To add one, copy [`i18n/en.json`](i18n/en.json) to `~/.config/oma-project/i18n/<code>.json` (`fr.json`, `pt-BR.json`) and translate the values; missing keys fall back to English. A pull request adding it to `i18n/` is welcome.

## How it works

`bin/oma-project` merges your config over [`defaults.json`](defaults.json) ([`lib/resolve.jq`](lib/resolve.jq)), detects each project's technology (cached by folder modification time) and hands the list to the overlay in [`Launcher.qml`](Launcher.qml), which runs inside the Omarchy shell. The overlay sends each action back to `oma-project run`.

`oma-project setup` writes `~/.config/hypr/oma-project.lua` and adds one `require("hypr.oma-project")` line to `~/.config/hypr/hyprland.lua`. It never edits Omarchy's own files.

The overlay stays loaded in the shell so it opens instantly. If an update changes how it looks and you do not see it, run `omarchy restart shell`.

Run the tests with `tests/run.sh`, `tests/git.sh`, `tests/sync.sh` and `tests/search.sh`; they do not depend on each other.

## Uninstall

```bash
oma-project uninstall                      # removes the key binding and the command
omarchy plugin remove aldo.oma-project
```

Your settings stay in `~/.config/oma-project` until you delete them.

## License

MIT

# Configuration reference

Everything `~/.config/oma-project/config.jsonc` accepts, with the possible values and what each one changes. For an introduction, see the [README](README.md).

*[Leer en español](CONFIG.es.md)*

## The file

| | |
|---|---|
| Path | `~/.config/oma-project/config.jsonc` (or `config.json` if the first does not exist). Follows `XDG_CONFIG_HOME`. |
| Format | JSON, with two comforts: lines that are only a `//` comment, and trailing commas. A comment at the end of a line that has content is not allowed. |
| When it applies | The next time you open the launcher. Nothing needs restarting. |
| Create and open | `oma-project config` |
| See what is in effect | `oma-project config show` |
| See the defaults | `oma-project config defaults` |
| Check it | `oma-project doctor` |

### How it combines with the defaults

Your file is laid over [`defaults.json`](defaults.json):

- **Objects** (`appearance`, `colors`, `keys`, `actions`, `agents`, `ides`, `templates`, `newProject`, `tempProject`, `git`, `github`, `icons`, `strings`) merge key by key. You write only the keys that change.
- **Lists** (`projectDirs`, `ignore`, each list of keys, `technologies`): yours replaces the default one whole.
- **`null`** deletes the default value. Use it to remove an action or an editor.
- **Unknown keys** at the top level are ignored; `oma-project doctor` points them out.

### If there is an error

If the file is not valid JSON, or a setting has the wrong shape (say `"actions": "x"`), the launcher opens with every default and shows a notification. `oma-project doctor` says where the error is.

## Summary

| Setting | Type | Default |
|---|---|---|
| [`language`](#language) | string | `"auto"` |
| [`projectDirs`](#projectdirs) | string or list | `["~/Projects"]` |
| [`ignore`](#ignore) | string or list | `[]` |
| [`launchKey`](#launchkey) | string | `"SUPER + ALT + P"` |
| [`startMode`](#startmode-and-shortcutmodifier) | `"search"` / `"shortcuts"` | `"search"` |
| [`shortcutModifier`](#startmode-and-shortcutmodifier) | string | `"Alt"` |
| [`appearance`](#appearance) | object | see below |
| [`keys`](#keys) | object | see below |
| [`actions`](#actions) | object | see below |
| [`agents`](#agents) | object | see [`defaults.json`](defaults.json) |
| [`ides`](#ides) | object | see [`defaults.json`](defaults.json) |
| [`trash`](#trash) | `true` / `false` | `true` |
| [`newProject`](#newproject) | object | `{ "dir": "", "git": true }` |
| [`tempProject`](#tempproject) | object | `{ "ttl": "24h", "options": [...], "ask": true }` |
| [`git`](#git) | object | `{ "status": true, "fetch": true, "fetchEvery": 5 }` |
| [`github`](#github) | object | `{ "switchAuthor": true, "authorsFile": "~/.config/oma-project/authors.conf" }` |
| [`templates`](#templates) | object | see [`templates.json`](templates.json) |
| [`technologies`](#technologies) | list | `[]` |
| [`icons`](#icons) | object | `{}` |
| [`strings`](#strings) | object | `{}` |

## `language`

Language of the launcher's text and notifications.

| Value | Effect |
|---|---|
| `"auto"` | Uses the language picked in Omarchy (`~/.config/omarchy/language`). If there is none, the machine's: `LC_ALL`, then `LC_MESSAGES`, then `LANG`. |
| A code: `"es"`, `"en"`, `"pt-BR"`… | Forces that language. |

For `es_MX.UTF-8` the `es-MX` catalog is looked up first, then `es`, then `en`. Keys missing from a catalog come out in English. The catalogs are those in [`i18n/`](i18n) plus yours in `~/.config/oma-project/i18n/<code>.json`; when the same code exists in both places, your keys win.

## `projectDirs`

Folders whose direct subfolders are the projects. One path or a list.

- A leading `~` expands to your home folder.
- Hidden folders (starting with `.`) are not listed.
- Projects appear in the order of the folders given and, within each, alphabetically.
- With no projects at all, the launcher does not open and says so in a notification.
- The `PROJECTS_ROOT` environment variable, when set, replaces this setting.

## `ignore`

Folder names that are not listed. One pattern or a list. They are matched against the folder name (not the path) and take shell wildcards: `*` (any text), `?` (one character), `[abc]`.

```jsonc
"ignore": ["archive", "tmp-*", "*.bak"]
```

## `launchKey`

Hyprland key that opens the launcher, in Omarchy's syntax: modifiers and key joined by ` + `. Only letters, digits, `_`, spaces and `+` are accepted.

- It is not applied on its own the first time: run `oma-project setup`, which writes `~/.config/hypr/oma-project.lua`.
- After that, when you change the value, the file is rewritten the next time you open the launcher (with the old key) or run `oma-project setup`.
- If the key already did something else, `setup` takes it over.

## `startMode` and `shortcutModifier`

`startMode` decides which mode the launcher opens in.

| Value | On opening | To change mode |
|---|---|---|
| `"search"` | What you type filters the list, with no risk of a project's name setting off a shortcut. `Enter` opens the project. | `Esc` goes to the shortcuts, keeping the filter; another `Esc` closes. |
| `"shortcuts"` | Every key is a shortcut; any character that is not one starts a search. | `/` searches; `Esc` clears the filter and then closes. |

It can also be changed from the `?` list: the last entry, "Open the launcher on", switches between the two with `Enter` and rewrites `startMode` in this file (creating it if missing).

`shortcutModifier` is the modifier a one-key shortcut works with while you are typing a search: with `"Alt"`, `t` is also `Alt+t`, `R` is `Alt+Shift+r` and `?` is `Alt+?`. It takes `"Alt"`, `"Ctrl"`, `"Super"`, or `""` to turn it off. With `"Ctrl"`, `Ctrl+p`, `Ctrl+n` and `Ctrl+u` remain the movement keys of [`keys`](#keys), which come first.

In both modes, the launch key closes the launcher if it is already open.

## `appearance`

Sizes are in Omarchy's scaled pixels (they follow the interface scale). A number that is invalid, zero or negative is replaced by the default.

| Key | Values | Default | What it changes |
|---|---|---|---|
| `width` | number > 0 | `650` | Width of the card. Never wider than the screen minus its margins. |
| `maxRows` | integer ≥ 1 | `8` | Rows shown before scrolling. Also the jump of `pageUp` and `pageDown`. |
| `rowHeight` | number > 0 | `52` | Minimum height of each row. It grows on its own if the text does not fit. |
| `fontFamily` | font name or `""` | `""` | Font of the whole launcher. Empty uses Omarchy's menu font. It must be a Nerd Font for the icons to show. |
| `fontScale` | number > 0 | `1` | Multiplies every text and icon size (`1.2` is 20% larger). |
| `cornerRadius` | number ≥ 0, or `-1` | `-1` | Corner radius of the card and the selected row. `-1` follows the theme; `0` makes them square. |
| `detail` | `"tech"`, `"path"`, `"both"`, `"none"` | `"tech"` | Second line of each project: technology, path (with `~`), both, or nothing. Searching by technology works in every case. |
| `showIcons` | `true` / `false` | `true` | Technology icon on the left. |
| `showCounter` | `true` / `false` | `true` | The `shown/total` counter at the top right. |
| `showFooter` | `true` / `false` | `true` | Footer with the shortcuts. Hiding it shortens the card. |
| `footer` | object | see below | Layout of the footer. |
| `colors` | object | all empty | See below. |

### `appearance.colors`

Each colour is a string: `"#rrggbb"`, `"#aarrggbb"` (with transparency) or a name such as `"white"`. Empty (`""`) follows the current Omarchy theme, and changes with it.

| Key | What it paints |
|---|---|
| `background` | Background of the card. |
| `text` | Project names and, at lower opacity, the detail line, the counter, the empty message and the footer labels. |
| `border` | Border of the card. |
| `scrim` | Veil over the rest of the screen. Use `#aarrggbb` to set how much it darkens; `"#00000000"` removes it. |
| `selectedBackground` | Background of the selected row. |
| `selectedText` | Name and icon of the selected row, and the keys in the footer. |
| `selectedBorder` | Border of the selected row. Its width comes from the theme, so it does not show in themes that define none. |

### `appearance.footer`

The footer is a grid filled row by row, left to right. Each column is as wide as its longest shortcut.

| Key | Values | Default | What it changes |
|---|---|---|---|
| `columns` | integer ≥ 0 | `0` | Number of columns. `0` works it out: as many columns as fit in the card and, for that number of rows, the fewest that keep the rows even. Ask for more than fit and the footer shrinks rather than spill. |
| `rows` | integer ≥ 0 | `0` | Number of rows; the columns follow from it. Only used when `columns` is `0`. |
| `order` | list of ids | `[]` | Shortcuts that go first, in that order. The rest follow in their usual order. |
| `hide` | list of ids | `["close"]` | Shortcuts that are not shown. They keep working. |

Out of the box the footer is minimal: open (`↵`), new project (`n`), the shortcut list (`?`) and search (`/`). The rest is looked up with `?`. To add one to the footer, set `"footer": true` on its action; to remove the footer altogether, `"showFooter": false`.

The ids are those of the [actions](#actions) (`editor`, `terminal`, `new`, `docker`…) plus `search` and `close`. These settings apply to the footer of the project list; the other steps (search, IDE picker, new project) have few shortcuts and lay themselves out.

```jsonc
"appearance": {
  "footer": { "columns": 3, "order": ["help"], "hide": ["search", "close"] }
},
"actions": {
  "terminal": { "footer": true },
  "agent": { "footer": true }
}
```

## `keys`

Keys for moving around the launcher. Each value is one key or a list of keys; a list replaces the default one whole.

| Key | Default | What it does |
|---|---|---|
| `up` | `["Up", "Ctrl+p"]` | Up one row; from the first, to the last. |
| `down` | `["Down", "Ctrl+n", "Tab"]` | Down one row; from the last, to the first. |
| `pageUp` | `["PageUp"]` | Up `maxRows` rows. |
| `pageDown` | `["PageDown"]` | Down `maxRows` rows. |
| `search` | `["/"]` | Enters search mode. |
| `clearSearch` | `["Ctrl+u"]` | Empties the search. |
| `close` | `["Escape"]` | While searching: goes to the shortcuts. In the shortcuts: closes the launcher (with `"startMode": "shortcuts"`, it first clears the search text if there is any). In the other lists: goes back. |
| `back` | `["Escape", "Backspace", "Left"]` | In the IDE picker, returns to the project list. |

Fixed, not configurable: `Backspace` deletes a character of the search; in the IDE picker, `Enter` opens and `1`–`9` choose by number.

### How to write a key

| Form | Examples | Notes |
|---|---|---|
| One character | `"t"`, `"/"`, `"T"`, `"?"` | Exactly as typed; case-sensitive (`"T"` is Shift+t). |
| Named key | `"Return"`, `"Escape"`, `"Tab"`, `"Space"`, `"Backspace"`, `"Delete"`, `"Up"`, `"Down"`, `"Left"`, `"Right"`, `"PageUp"`, `"PageDown"`, `"Home"`, `"End"`, `"F1"`–`"F12"` | Case-insensitive. Aliases: `Enter`, `Esc`, `Del`, `PgUp`, `PgDn`. |
| With modifiers | `"Ctrl+p"`, `"Alt+Return"`, `"Shift+Tab"`, `"Ctrl+Shift+g"` | Modifiers: `Ctrl`, `Alt`, `Shift`, `Super`. Spaces are ignored. |

### Modes and precedence

- **Shortcut mode** (on opening with `"startMode": "shortcuts"`, or after `Esc` from the search): every key works. Any character that is not a shortcut starts a search.
- **Search mode** (on opening, by default): single characters are typed into the search, even if they are a shortcut. Named keys, keys with `Ctrl`, `Alt` or `Super`, and any one-key shortcut with the [`shortcutModifier`](#startmode-and-shortcutmodifier) (`Alt+t`) keep working.
- **New project**: while picking a template and typing the name, single characters are text too. In option lists `up`, `down`, `Enter` and `1`–`9` work. `close` goes back one step.
- When a key is in `keys` and in an action, `keys` wins. Between actions, the one listed first wins.

## `actions`

What can be done with the selected project. It is an object: the key is the action's id and the value its properties. Actions appear in the footer in the default order, followed by yours in file order.

| Property | Values | Default | What it changes |
|---|---|---|---|
| `key` | key or list ([syntax](#how-to-write-a-key)) | none | Shortcut. Without a key the action cannot be run and is not in the footer. The footer shows the first of the list. |
| `label` | string | see below | Text in the footer. |
| `command` | string | `""` | Command run instead of the built-in behaviour. Required for new actions. |
| `terminal` | `true` / `false` | `false` | With `command`: runs it inside a terminal opened in the project. |
| `footer` | `true` / `false` | depends on the action | Whether the action is in the footer. Out of the box only `editor`, `new` and `help` are; set `true` to add another. The shortcut works either way and is always in the `?` list. |
| `target` | `"project"` / `"root"` | `"project"` | What it acts on: the selected project, or `"root"`, the folder projects are looked for in. If `projectDirs` has several, the launcher asks which; with one, it is used directly. With `"root"` no project needs to be selected. |
| `enabled` | `true` / `false` | `true` | `false` removes the action. Setting the action to `null` does the same. |

Default label: `editor` shows the program it will open (`nvim`, `godot`…); `agent`, the name of your default agent; `pin`, "pin" or "unpin" depending on the selected project; the rest, the `action.<id>` text from [`strings`](#strings) or, failing that, the id.

### Built-in actions

| Id | Key | What it does without `command` |
|---|---|---|
| `editor` | `Return` | Opens the project with its technology's program if that has an `open` and is installed (Godot); otherwise with Omarchy's default editor. Clicking a row does the same. |
| `terminal` | `t` | Default terminal in the project folder. |
| `files` | `e` | Nautilus in a new window; if it is not installed, the system file manager. |
| `ide` | `i` | Shows the picker with the editors in [`ides`](#ides). |
| `agent` | `a` | Omarchy's default agent in a terminal in the project. With none chosen, opens Omarchy's picker. |
| `agents` | `A` (Shift+a) | Shows the installed [`agents`](#agents) to open the project with another one. |
| `lazygit` | `g` | Defined as `"command": "lazygit", "terminal": true`. |
| `pin` | `p` | Pins the project, or unpins it. Pinned ones are listed first, with a mark, and the launcher stays open. They are kept in `~/.local/state/oma-project/pins`. |
| `delete` | `d` | Deletes the project once its full name is typed and `Enter` pressed; `Esc` cancels. See [`trash`](#trash). |
| `root-terminal` | `r` | Terminal in the projects folder (asks which if there are several). Defined with `"target": "root"`. |
| `root-files` | `R` (Shift+r) | File manager in the projects folder. Defined with `"target": "root"`. |
| `config` | `c` | Opens this settings file in the default editor; creates it with examples if missing. |
| `help` | `?` | Shows the list of every shortcut. Typing searches it by description, related words or key. `Enter` runs the selected one on the project that was selected; `Esc` or `?` go back. |
| `new` | `n` | Opens the new-project flow with the [`templates`](#templates). Needs no selected project. |
| `temp` | `N` (Shift+n) | The same flow for a temporary project, which removes itself when its time is up. See [`tempProject`](#tempproject). |
| `keep` | `K` (Shift+k) | Makes the selected temporary project an ordinary one, and any other one temporary, after asking for how long. |
| `github` | `G` (Shift+g) | Lists the repositories of your `gh` account, newest first; typing filters and `←` `→` go through you, your organizations and what others share with you. `Enter` clones into the folder of [`newProject`](#newproject) in a terminal and opens the project in the editor, or just opens it if one of your projects already has that repository as `origin`; `Alt+Enter` clones it as a temporary project. A URL pasted or typed there, of GitHub or any other host, is cloned as well. Also `oma-project clone <url \| owner/name> [--ttl=24h]`. |
| `accounts` | `u` | Switches or adds a GitHub account. See [`github`](#github). |
| `pull` | `L` (Shift+l) | Pulls the project: fast-forward, or joining both sides the way `pull.rebase` says. Anything that cannot be joined is undone. Also `oma-project pull <path>`. |
| `push` | `P` (Shift+p) | Pushes the commits of the current branch, creating it on the remote if it is new. Never forces. Also `oma-project push <path>`. |

Giving a built-in action a `command` replaces its behaviour entirely: `editor` stops looking at the technology, `ide` stops showing the picker, `new` stops opening the templates, `pin` stops pinning, `delete` stops asking for confirmation, `config` stops opening the file and `help` stops showing the list.

### Commands

- They run through `bash -c`, so pipes, `&&` and variables work.
- They receive `OMA_PROJECT_PATH` (full path) and `OMA_PROJECT_NAME` (folder name). With `"target": "root"` these are the projects folder's.
- With `"terminal": true`, the terminal opens in the project folder and closes when the command ends. Without a terminal, use `"$OMA_PROJECT_PATH"` in the command rather than relying on the current folder.
- If the first word is a program that is not installed, nothing runs and a notification says so. It is looked up with your terminal's `PATH`, as for [templates](#the-command).

```jsonc
"actions": {
  "files": { "key": "f" },
  "ide": { "enabled": false },
  "agent": { "key": ["a", "Ctrl+a"] },
  "lazygit": { "footer": false },
  "docker": { "key": "d", "label": "lazydocker", "command": "lazydocker", "terminal": true },
  "github": { "key": "b", "command": "cd \"$OMA_PROJECT_PATH\" && gh browse" }
}
```

## `agents`

Coding agents offered by the `agents` action (the `A` key, Shift+a). It is an object: the key is the command and the value its properties. Only installed ones are shown; Omarchy's default one is marked. Out of the box it holds the 24 that Omarchy knows how to install (Claude, Codex, OpenCode, Pi, Copilot, Cursor CLI, Grok, Kimi, Qwen Code…), with their icons.

| Property | Values | Default | What it changes |
|---|---|---|---|
| `name` | string | the command | Name shown. |
| `icon` | glyph or code ([format](#icon-format)) | no icon | Icon of the row. |
| `font` | font name | the launcher's | Font of the icon. Omarchy's own icons use `"omarchy"`. |
| `command` | string | the command itself | Command run in a terminal inside the project. |

The default agent opens the way Omarchy's own key opens it, with its options for not stopping to ask. The others are started with their plain command, so they ask for permissions as usual; put what you want instead in `command`. Setting an agent to `null` removes it from the list.

```jsonc
"agents": {
  "codex": { "command": "codex --full-auto" },
  "aider": { "name": "Aider", "icon": "f1719" },
  "grok": null
}
```

## `ides`

Editors offered by the `ide` action. It is an object: the key is the command to run and the value its properties. Only installed ones are shown, in the default order followed by yours; the first nine are chosen with `1`–`9`. The one matching Omarchy's default editor is marked as such.

| Property | Values | Default | What it changes |
|---|---|---|---|
| `name` | string | the command | Name shown. |
| `icon` | glyph or code ([format](#icon-format)) | no icon | Icon of the row. |
| `tui` | `true` / `false` | `false` | `true` opens it inside a terminal. `nvim`, `vim`, `nano`, `micro`, `hx`, `helix` and `fresh` always open that way. |

Setting an editor to `null` removes it from the list. The defaults are in [`defaults.json`](defaults.json).

```jsonc
"ides": {
  "kate": { "name": "Kate", "icon": "f0219" },
  "lvim": { "name": "LunarVim", "icon": "e6ae", "tui": true },
  "windsurf": null
}
```

## `trash`

What the `delete` action does with the project.

| Value | Effect |
|---|---|
| `true` | Moves it to the trash (with `gio trash`), where it can be recovered. If it cannot be moved, nothing is deleted and a notification says so. |
| `false` | Deletes it for good. |

Either way, only a folder directly inside one of your `projectDirs` is deleted, and only if the typed name matches exactly.

## `newProject`

Where and how new projects are created.

| Key | Values | Default | What it changes |
|---|---|---|---|
| `dir` | path or `""` | `""` | Folder they are created in. Empty uses the first of `projectDirs`. Created if missing. |
| `git` | `true` / `false` | `true` | Starts a git repository in the new project, unless the tool already did or the folder sits inside another repository. A template can decide otherwise with its own `git`. |

## `tempProject`

A temporary project is for trying something out: it is created like any other (`N` asks for the template, the name and the template's questions) and then removes itself when its time is up.

| Key | Values | Default | What it changes |
|---|---|---|---|
| `ttl` | a duration | `"24h"` | How long a temporary project lasts, and the option that comes selected. |
| `options` | list of durations | `["1h", "6h", "24h", "3d", "7d"]` | The times offered as the last question. `ttl` is added if it is not among them. |
| `ask` | `true` / `false` | `true` | `false` skips the question and always uses `ttl`. |

A duration is a number and a unit: `m` minutes, `h` hours, `d` days, `w` weeks (`"90m"`, `"12h"`, `"3d"`, `"2w"`). One that is not written that way is ignored.

How it works:

- A temporary project lives with the others and shows how long it has left under its name ("expires in 5 h"). Every action works on it.
- When the time is up it goes to the trash, or is deleted for good if [`trash`](#trash) is `false`, and a notification says so. Only a folder directly inside one of your `projectDirs` is ever removed.
- It is removed on time by a timer of your session. If the machine was off or you had signed out, it is removed the next time the launcher opens.
- `K` (the `keep` action) makes the selected temporary project an ordinary one, and turns any other project into a temporary one. Deleting it with `d` works as usual.
- Templates that make no folder of their own (those with `"askName": false`) are not offered.
- From a terminal: `oma-project create <template> <name> --ttl=6h`, `oma-project temp <path> 6h`, `oma-project keep <path>`, and `oma-project purge` to remove the expired ones now. The list is kept in `~/.local/state/oma-project/temps`.

```jsonc
"tempProject": { "ttl": "6h", "options": ["1h", "6h", "2d"] },
```

## `git`

The marks on the right of each project: `●` changes without a commit, `↓3` commits to pull, `↑2` commits to push. A project that is up to date shows none.

| Key | Values | Default | What it changes |
|---|---|---|---|
| `status` | `true` / `false` | `true` | `false` shows no marks and runs no git at all. |
| `fetch` | `true` / `false` | `true` | `false` never asks the remotes: `↓` then counts what your last fetch or pull brought. |
| `fetchEvery` | minutes | `5` | How long a project is left alone after a fetch, by the launcher or by you. |

- The fetch runs in the background when the launcher opens and never asks for a password: a remote it cannot reach keeps its last known state and is tried again the next time.
- On a branch that follows none, `↑` counts the commits no remote has.

```jsonc
"git": { "fetchEvery": 30 },
```

## `github`

| Key | Values | Default | What it changes |
|---|---|---|---|
| `switchAuthor` | `true` / `false` | `true` | Whether switching accounts (`u`) also changes the author of your commits, git's global `user.name` and `user.email`. |
| `authorsFile` | path | `"~/.config/oma-project/authors.conf"` | Where the author of each account is kept, one per line: `account\|name\|email`. |

- The account in use is noted with the author git has at the time. A new one gets its name on GitHub and its private `noreply` address; edit the file to change it.
- The change is for the whole system, as with `gh auth switch`. A repository with an author of its own keeps it.
- From a terminal: `oma-project account`, `oma-project account <login>` and `oma-project login`.

```jsonc
"github": { "authorsFile": "~/.config/lazygit/autores.conf" },
```

## `templates`

Templates offered by the `new` action (the `n` key, or `oma-project new` from a terminal). It is an object: the key is the id and the value its properties. Yours merge with the built-in ones in [`templates.json`](templates.json): change one property of a built-in, remove it with `null`, or add your own, which appear last.

The flow is: pick a template (type to filter, by name or group), type the name, answer the template's questions, and create. `Esc` goes back one step.

| Property | Values | Default | What it changes |
|---|---|---|---|
| `name` | string | the id | Name in the list. |
| `icon` | glyph or code ([format](#icon-format)) | no icon | Icon in the list. |
| `group` | string | `""` | Second line in the list; also used to filter. |
| `askName` | `true` / `false` | `true` | `false` asks for no name (for programs that create the project themselves, like Godot). |
| `requires` | program or list | none | If any is missing, the template is not shown. |
| `skeleton` | folder name | none | Skeleton folder copied as the new project before `command` runs. See below. |
| `ask` | list of questions | none | Questions besides the name. See below. |
| `command` | string | `""` | Command that creates or finishes setting up the project. Required when there is no `skeleton`. |
| `terminal` | `true` / `false` | `false` | Runs `command` in a terminal. Needed if the tool asks things. |
| `then` | an action's id, or `""` | `""` | Action run on the project once it succeeds: `editor`, `terminal`, `agent`, or any of [`actions`](#actions). |
| `git` | `true` / `false` | `newProject.git` | Whether this template starts a git repository. |
| `enabled` | `true` / `false` | `true` | `false` hides the template. |

`name`, `group`, and the `label` of questions and options can be plain text or a key of [`strings`](#strings) (such as `ask.packageManager`), which is translated.

### The project's name

Only letters, digits, `.`, `_` and `-` are accepted, and it must start with a letter or digit; a space becomes `-`. If a folder with that name already exists, the launcher says so and does not go on.

### Questions (`ask`)

Each question is a list of options. The answer reaches `command` as a variable named after the `id`.

| Property | Values | Meaning |
|---|---|---|
| `id` | text starting with a lowercase letter, with letters, digits and `_` | Name of the variable (`pm` → `$pm`). |
| `label` | string | Title of the question. Defaults to the `id`. |
| `options` | list | Each option is a string, or an object with `label` (what is shown), `value` (what the command receives; may be `""`) and `requires` (programs it needs). |

An option whose program is missing is not shown. A question left with a single option answers itself; left with none, the whole template is hidden.

### The command

- It runs through `bash -c` in the projects folder (`newProject.dir`), not inside the project. Tools that create their own folder create it there; with `skeleton`, start with `cd "$OMA_NEW_NAME" &&`.
- Variables available: `OMA_NEW_NAME` (name), `OMA_NEW_PATH` (the project's full path), `OMA_NEW_DIR` (projects folder) and one per question.
- If it ends with an error: in a terminal, the message stays up until you press a key; without one, a notification appears. `then` does not run. Whatever was half created is left as it is.
- Programs are looked up with your terminal's `PATH`: the launcher asks your shell (`$SHELL`) for it, so whatever your startup files add (pnpm, bun, version managers) counts too. It is saved in `~/.cache/oma-project/path`. If one of your startup files (`.bashrc`, `.profile`, `.zshrc`, fish's config or mise's) is newer than that copy, it is asked for again before opening; otherwise the copy is used and checked in the background, and if it turns out to have changed, the launcher that is already open receives the new lists. So what you just installed shows up without reopening.

### Skeleton folders (`skeleton`)

A skeleton folder is copied whole as the new project, and `{{name}}` in its files is replaced by the project's name. It is looked up first in `~/.config/oma-project/skeletons/<name>` and then in the plugin's [`skeletons/`](skeletons), so you can keep your own or replace a built-in one.

```jsonc
"newProject": { "dir": "~/Work" },
"templates": {
  "godot": null,
  "react-vite": { "then": "agent" },
  "my-stack": {
    "name": "My React stack", "icon": "f0708", "group": "Frontend",
    "requires": ["git", "pnpm"],
    "command": "git clone --depth 1 https://github.com/<you>/react-starter \"$OMA_NEW_NAME\" && cd \"$OMA_NEW_NAME\" && rm -rf .git && pnpm install",
    "terminal": true, "then": "editor"
  },
  "script": {
    "name": "Bash script", "icon": "e795", "group": "Minimal",
    "skeleton": "bash-script",
    "ask": [{ "id": "license", "label": "License", "options": ["MIT", { "label": "None", "value": "" }] }],
    "command": "cd \"$OMA_NEW_NAME\" && chmod +x run.sh && [ -z \"$license\" ] || echo \"$license\" > LICENSE",
    "then": "editor"
  }
}
```

### Built-in templates

| Id | Group | What it does |
|---|---|---|
| `react-vite` | Frontend | Asks language (TypeScript or JavaScript) and package manager; creates with `create-vite` and the React template. |
| `vite` | Frontend | Asks package manager; Vite asks for the framework in the terminal. |
| `angular` | Frontend | Asks package manager; `ng new` asks the rest. |
| `next` | Frontend | Asks package manager; `create-next-app` asks the rest. |
| `astro` | Frontend | Asks package manager; `create astro` asks the rest. |
| `vanilla` | Frontend | Copies `index.html`, `styles.css` and `script.js`. |
| `express` | Backend | Copies a minimal API (`src/index.js`, `package.json`) and installs Express. |
| `fastapi` | Backend | Copies `main.py`; asks environment (uv, or venv + pip) and installs `fastapi[standard]`. |
| `aspnet-api` | Backend | Asks style (Controllers or Minimal API); `dotnet new webapi`. Needs the .NET SDK. |
| `rails` | Full stack | Asks database (SQLite, PostgreSQL, MySQL); `rails new`. |
| `laravel` | Full stack | `laravel new`, which asks the rest. |
| `symfony` | Full stack | Asks kind (web application, or API/microservice); `symfony new`. |
| `phoenix` | Full stack | `mix phx.new`. |
| `python` | Minimal | Copies `main.py`; asks environment (uv, venv or files only). |
| `javascript` | Minimal | Just an `index.js`. |
| `node` | Minimal | `package.json` and `index.js`, no dependencies. |
| `bun` | Minimal | `bun init`. |
| `deno` | Minimal | `deno init`. |
| `rust` | Minimal | Asks kind (program or library); `cargo new`. |
| `go` | Minimal | Copies `main.go` and runs `go mod init`. |
| `zig` | Minimal | `zig init`. |
| `dotnet` | Minimal | Asks language (C# or F#); `dotnet new console`. |
| `java` | Minimal | Copies `src/Main.java`. |
| `php` | Minimal | Copies `index.php`. |
| `elixir` | Minimal | `mix new`. |
| `ocaml` | Minimal | `dune init proj`. |
| `clojure` | Minimal | Copies `deps.edn` and `src/core.clj`. |
| `scala` | Minimal | Copies a `scala-cli` project. |
| `empty` | Minimal | Creates the folder, without git, and opens it in the editor. |
| `godot` | Games | Opens Godot's project manager; asks for no name. |

The package managers offered are pnpm, npm, bun and yarn, each only if installed.

There is a template for every environment under **Install > Development** in Omarchy's menu, and each shows up as soon as its tool is installed. For Elixir, Phoenix and OCaml, which do not accept dashes in a project name, the folder keeps the name you type and the internal name uses `_`.

## `technologies`

Rules for recognising a project's technology. It is a list; yours are checked before the built-in ones in [`techs.json`](techs.json) and the first match wins, so a rule of yours with the same `name` in practice replaces the built-in one (write it out in full: they do not merge).

| Property | Values | Required | Meaning |
|---|---|---|---|
| `name` | string | yes | Name shown, and searchable. |
| `icon` | glyph or code ([format](#icon-format)) | no | Icon of the project. |
| `files` | path, glob or list | yes, unless there is `contains` and `in` | Every entry must exist at the project root. An entry takes wildcards (`*.csproj`), subpaths (`src/*.cpp`) and alternatives with `\|` (`pom.xml\|build.gradle`). |
| `contains` | regular expression | no | Must appear in one of the files. `grep -E` syntax, case-insensitive. |
| `in` | path, glob or list | no | Files to search `contains` in. Without `in`, those of `files` are searched. |
| `open` | command | no | Program that opens the project on the `editor` action instead of the editor. Used only if it is installed; it does not run in a terminal. Same rules as [commands](#commands). |

```jsonc
"technologies": [
  { "name": "Zig", "icon": "e6a9", "files": ["build.zig"] },
  { "name": "Tauri", "icon": "f1617", "files": ["package.json"], "contains": "\"@tauri-apps/api\"" },
  { "name": "Unity", "icon": "e721", "files": ["Assets", "ProjectSettings"], "open": "unityhub" }
]
```

### When no rule matches at the root

1. With a `bin/` or `install/` folder, it is **Shell**.
2. Otherwise technologies are looked for in subfolders up to two levels deep (skipping `node_modules`). Up to two distinct ones are shown, as `React + Go`, with the first one's icon. Such a project uses neither one's `open`.
3. Otherwise **Shell** if there are `.sh` files, **Git** if there is a `.git`, and failing that **Folder**.

### Cache

Each project's technology is kept in `~/.cache/oma-project/tech.tsv` and recomputed when its root folder's modification time changes (files created or deleted in it) or when you change the rules, the icons or the language. Editing a file's contents, such as adding a dependency to `package.json`, does not invalidate it; delete that cache file to force it.

## `icons`

Swaps a technology's icon by name, without rewriting its rule. It works for the built-in ones, for yours, and for **Shell**, **Git** and the generic folder (under its name in your language: `Folder` in English, `Carpeta` in Spanish).

```jsonc
"icons": { "Python": "e73c", "Folder": "f07b" }
```

### Icon format

An icon is a [Nerd Font](https://www.nerdfonts.com/cheat-sheet) glyph pasted in directly, or its hexadecimal code of 4 to 6 digits: `"f0708"`, `"U+F0708"` or `"0xf0708"`.

## `strings`

Replaces any text of the launcher. The key is the catalog's ([`i18n/en.json`](i18n/en.json)) and the value the new text; it wins over every language. `%1` is a slot the launcher fills in.

| Key | Where it appears |
|---|---|
| `placeholder` | Header when there is no search. |
| `empty` | Empty list; `%1` is what was searched. |
| `ide.title` | Header of the IDE picker; `%1` is the project. |
| `ide.default` | Detail of the default editor in the picker. |
| `ide.none` | Picker with no editors installed. |
| `agents.title`, `agents.default`, `agents.none` | Agent picker: header (`%1` is the project), mark of the default one, and empty list. |
| `action.<id>` | Label of an action in the footer (`action.terminal`, `action.files`, `action.ide`, `action.agent`, `action.lazygit`, `action.editor`, or one of your own actions). |
| `hint.search`, `hint.close` | Footer in shortcut mode. |
| `hint.move`, `hint.shortcuts` | Footer in search mode (`hint.shortcuts` is the label of `Esc`). |
| `hint.open`, `hint.choose`, `hint.back` | Footer of the IDE picker and of the new-project flow. |
| `hint.continue`, `hint.create` | Footer while typing a new project's name. |
| `root.title` | Header while choosing between several projects folders. |
| `help.title` | Header of the shortcut list when there is no search. |
| `find.<id>` | Related words that also find a shortcut in that list (`find.delete`, `find.up`…), split by spaces. They work for your own actions too. |
| `help.startMode`, `help.startSearch`, `help.startShortcuts` | Entry of the shortcut list that changes the start mode, and its two values. |
| `help.<id>` | Description of an action in the shortcut list (`help.terminal`, `help.pin`…); without it the label is used. |
| `help.search`, `help.clearSearch`, `help.up`, `help.down`, `help.pageUp`, `help.pageDown`, `help.close` | Movement keys in the shortcut list. |
| `hint.run` | Footer of the shortcut list. |
| `delete.title` | Header while confirming a deletion; `%1` is the project. |
| `delete.hint`, `delete.hintTrash` | Confirmation instruction (for good, or trash); `%1` is the project. |
| `delete.mismatch` | The typed name does not match. |
| `hint.delete`, `hint.cancel` | Footer while confirming a deletion. |
| `new.title` | Header while picking a template. |
| `new.nameHint` | Hint before the name is typed. |
| `new.exists` | The name is taken; `%1` is the name. |
| `new.none` | No templates available. |
| `new.failed` | Message in the terminal when creation fails. |
| `group.*`, `ask.*`, `opt.*`, `template.empty` | Groups, questions and options of the built-in templates. |
| `tech.folder` | Technology name of an unrecognised folder. |
| `bind.description` | Description of the key binding in Hyprland. |
| `notify.title` | Title of the notifications. |
| `notify.noProjects` | No projects; `%1` is the folders. |
| `notify.missingPath` | The project no longer exists; `%1` is the path. |
| `notify.notInstalled` | A program is missing; `%1` is its name. |
| `notify.pluginInactive` | The plugin is not enabled; `%1` is its id. |
| `notify.configError` | The config has an error. |
| `notify.trashed`, `notify.deleted`, `notify.deleteFailed` | Outcome of a deletion; `%1` is the project. |
| `notify.badName` | Invalid project name; `%1` is the name. |
| `notify.noSkeleton` | A skeleton folder is missing; `%1` is its name. |
| `notify.newFailed` | Creation failed; `%1` is the project. |
| `sync.*` | Outcome of a pull or a push, under the project. |
| `accounts.*`, `hint.account`, `hint.owner`, `hint.temp`, `hint.switch` | GitHub accounts, and footer of the repositories. |
| `github.*`, `hint.clone`, `ago.*` | List of GitHub repositories: header, messages, marks, footer and how long ago each one changed (`%1` is the number). |

## Environment variables

| Variable | Effect |
|---|---|
| `PROJECTS_ROOT` | A single projects folder, instead of `projectDirs`. |
| `XDG_CONFIG_HOME` | Base of the configuration (default `~/.config`). |
| `XDG_CACHE_HOME` | Base of the cache (default `~/.cache`). |

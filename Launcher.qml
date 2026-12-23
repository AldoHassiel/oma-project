// The launcher overlay. `oma-project` summons it with
// `omarchy-shell shell summon aldo.oma-project '<json>'`. The JSON carries the
// projects, the installed IDEs, and the user's settings already merged over
// the defaults and translated (see lib/resolve.jq), so this file only draws
// and dispatches keys. Each action is handed back to `oma-project run ...`.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "lib/search.js" as Search

Item {
  id: root

  property var shell: null
  property var manifest: null

  property bool opened: false
  property var payload: ({})
  // Pinned projects come first; the rest keep the order they were listed in.
  property var pinned: ({})
  readonly property var projects: {
    var all = payload.projects || []
    var first = [], rest = []
    for (var i = 0; i < all.length; i++) (pinned[all[i].path] ? first : rest).push(all[i])
    return first.concat(rest)
  }
  // What is installed can be sent again while the launcher is open (a program
  // was installed a moment ago); those lists then replace the payload's.
  property var live: ({})
  readonly property var ides: live.ides || payload.ides || []
  readonly property var actions: payload.actions || []
  readonly property var keys: payload.keys || ({})
  readonly property var strings: payload.strings || ({})
  readonly property var look: payload.appearance || ({})
  readonly property var lookColors: look.colors || ({})
  readonly property string editor: payload.editor || "editor"
  // What Enter opens: the technology's own program (Godot) or the default editor.
  readonly property string enterLabel: {
    var p = filtered[projectIndex]
    return p && p.opener ? p.opener : editor
  }

  // "nav": shortcuts are live; "search": keys type into the filter; "ide": pick an IDE.
  // A new project goes through "new" (pick a template), "new-name" (type its
  // name) and "new-ask" (one list per question of the template). A temporary
  // project goes through the same, then "new-ttl" (how long until it is removed).
  property string mode: "nav"
  property string filterText: ""
  property int projectIndex: 0
  property int ideIndex: 0
  property var ideProject: null

  readonly property var templates: live.templates || payload.templates || []
  property string templateFilter: ""
  property var newTemplate: null
  property string newName: ""
  property string newError: ""
  property var newAnswers: ({})
  property int askIndex: 0
  property int pickIndex: 0
  readonly property bool creating: mode === "new" || mode === "new-name" || mode === "new-ask" || mode === "new-ttl"
  readonly property var filteredTemplates: filterTemplates(templateFilter)

  // A temporary project is a new one that is removed when its time is up.
  property bool newTemp: false
  property string newTtl: ""
  readonly property var temp: payload.temp || ({})
  readonly property string defaultTtl: String(temp.ttl || "24h")
  readonly property var ttlOptions: {
    var list = (temp.options || []).map(String)
    return list.indexOf(defaultTtl) < 0 ? [defaultTtl].concat(list) : list
  }
  readonly property bool askTtl: temp.ask !== false && ttlOptions.length > 1
  // Only a template that makes a folder of its own can be removed later.
  readonly property var offered: newTemp ? templates.filter(function(t) { return t.askName }) : templates
  // Projects made temporary, or kept, while the launcher is open: when each one
  // expires now, by path.
  property var expiries: ({})
  // "ttl": how long a project that exists, or one to be cloned, is to last.
  property var ttlFor: null
  readonly property var question: mode === "new-ask" && newTemplate ? newTemplate.ask[askIndex] : null
  readonly property string newPath: String(payload.newDir || "") + "/" + newName

  // What each project has to pull, push and commit, by path: the last known
  // state, then what `_git` finds while the launcher is open. Kept apart from
  // the projects so that an answer redraws a mark and not the whole list.
  property var gitState: ({})

  // "github": pick a repository of the user's GitHub account to clone.
  property var githubRepos: []
  property bool githubLoaded: false
  property string githubError: ""
  property string githubFilter: ""
  readonly property var githubRows: filterRepos(githubFilter)
  property string githubLogin: ""
  property var githubOrgs: []
  property var githubCloned: ({})
  // Whose repositories are shown: "" for all, a login, or "*" for those of
  // people other than the user and its organizations.
  property string githubOwner: ""
  readonly property var githubOwners: {
    if (!githubLogin) return [""]
    var list = ["", githubLogin].concat(githubOrgs)
    var others = githubRepos.some(function(r) { return list.indexOf(r.repo.split("/")[0]) < 0 })
    return others ? list.concat(["*"]) : list
  }

  // "account": pick the GitHub account to use, or add one.
  property var accounts: []
  property bool accountsLoaded: false
  property string accountsError: ""
  property string accountsFrom: "nav"
  property string switchingTo: ""

  // Projects being pulled or pushed, and how it went, by path.
  property var syncing: ({})
  property var syncNotes: ({})

  // How the launcher opens: typing searches ("search"), or keys are shortcuts
  // ("shortcuts"). The "?" list can switch it, which also rewrites the config.
  property string startMode: "search"
  readonly property string openMode: startMode === "shortcuts" ? "nav" : "search"

  // "root": pick which projects folder an action is for, when there are several.
  readonly property var roots: payload.roots || []
  property string rootAction: ""

  readonly property var filtered: filterProjects(filterText)
  // "agent": pick which installed coding agent opens the project.
  readonly property var agents: live.agents || payload.agents || []
  property var agentProject: null

  readonly property var rows: {
    if (mode === "ide") return ides
    if (mode === "agent") return agents.map(function(a) {
      return { name: a.name, glyph: a.glyph, glyphFont: a.glyphFont, cmd: a.cmd,
               detail: a.isDefault ? tr("agents.default") : a.cmd }
    })
    if (mode === "help") return helpFound
    if (mode === "root") return roots.map(function(path) {
      return { name: shortPath(path), glyph: String.fromCodePoint(0xF024B), path: path }
    })
    if (mode === "new") return filteredTemplates
    if (mode === "github") return githubRows
    if (mode === "account") return accountRows
    if (mode === "new-name" || mode === "delete") return []
    if (mode === "new-ask") return question ? question.options.map(function(o) { return { name: o.label } }) : []
    if (mode === "new-ttl" || mode === "ttl") return ttlOptions.map(function(o) {
      return { name: ttlLabel(o), detail: o === defaultTtl ? tr("temp.default") : "" }
    })
    return filtered
  }
  // Lists that are not the projects or the IDEs share one cursor.
  readonly property bool picking: creating || mode === "root" || mode === "help" || mode === "agent" || mode === "github" || mode === "account" || mode === "ttl"
  readonly property int currentIndex: mode === "ide" ? ideIndex : (picking ? pickIndex : projectIndex)
  // Lists chosen by number as well as with the cursor.
  readonly property bool numbered: mode === "ide" || mode === "new-ask" || mode === "new-ttl" || mode === "root" || mode === "agent" || mode === "ttl"

  // Omarchy's menu tokens unless the config names a colour, so the launcher
  // follows any theme by default.
  property color background: tint("background", Commons.Color.menu.background)
  property color foreground: tint("text", Commons.Color.menu.text)
  property color border: tint("border", Commons.Color.menu.border)
  property var borderSpec: recolor(Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2))), lookColors.border)
  property color scrim: tint("scrim", Commons.Color.menu.scrim)
  property color selectedBackground: tint("selectedBackground", Commons.Color.menu.selectedBackground)
  property color selectedText: tint("selectedText", Commons.Color.menu.selectedText)
  property color selectedBorder: tint("selectedBorder", Commons.Color.menu.selectedBorder)
  property var selectedBorderSpec: recolor(Border.surfaceSpec("menu", "selected-border", selectedBorder, 0), lookColors.selectedBorder)
  readonly property int cornerRadius: Number(look.cornerRadius) >= 0 ? Style.space(Number(look.cornerRadius)) : Style.cornerRadius
  property string fontFamily: look.fontFamily ? String(look.fontFamily) : Style.font.menuFamily
  readonly property real fontScale: size("fontScale", 1)
  readonly property bool showFooter: look.showFooter !== false
  // Answers to a template's question have no icons to line up.
  readonly property bool showIcons: look.showIcons !== false && mode !== "new-ask" && mode !== "new-ttl" && mode !== "ttl" && mode !== "help"
  readonly property string detailMode: look.detail ? String(look.detail) : "tech"
  property int contentMargin: Style.spacing.panelPadding
  property int contentSpacing: Style.spacing.md
  property int headerHeight: Math.max(Style.space(34), px(Style.font.title) + Style.spacing.controlPaddingY * 2)
  property int rowHeight: Math.max(Style.space(size("rowHeight", 52)), px(Style.font.heading) + px(Style.font.bodySmall) + Style.spacing.rowPaddingX * 2)
  property int rowSpacing: Style.spacing.xs
  property int footerRowHeight: Style.space(26)
  readonly property int footerHeight: footerRows * footerRowHeight
  property int maxRows: Math.max(1, Math.round(size("maxRows", 8)))
  property int cardWidth: Math.min(Style.space(size("width", 650)), panel.width - Style.gapsOut * 2)
  readonly property int listHeight: Math.max(1, Math.min(rows.length, maxRows)) * (rowHeight + rowSpacing) - rowSpacing
  readonly property int footerBlock: showFooter ? footerHeight + contentSpacing * 2 + Style.spacing.hairline : 0
  readonly property int cardHeight: contentMargin * 2 + headerHeight + listHeight + contentSpacing + footerBlock

  // Names for the keys a shortcut can be written with, as in "Ctrl+Return".
  readonly property var keyNames: {
    var names = {}
    names[Qt.Key_Return] = "return"
    names[Qt.Key_Enter] = "return"
    names[Qt.Key_Escape] = "escape"
    names[Qt.Key_Tab] = "tab"
    names[Qt.Key_Backtab] = "tab"
    names[Qt.Key_Backspace] = "backspace"
    names[Qt.Key_Delete] = "delete"
    names[Qt.Key_Insert] = "insert"
    names[Qt.Key_Space] = "space"
    names[Qt.Key_Up] = "up"
    names[Qt.Key_Down] = "down"
    names[Qt.Key_Left] = "left"
    names[Qt.Key_Right] = "right"
    names[Qt.Key_PageUp] = "pageup"
    names[Qt.Key_PageDown] = "pagedown"
    names[Qt.Key_Home] = "home"
    names[Qt.Key_End] = "end"
    for (var i = 1; i <= 12; i++) names[Qt.Key_F1 + i - 1] = "f" + i
    return names
  }
  readonly property var keyAliases: ({
    "enter": "return", "esc": "escape", "pgup": "pageup", "pgdn": "pagedown", "pgdown": "pagedown",
    "del": "delete", "control": "ctrl", "meta": "super", "win": "super", "cmd": "super"
  })
  readonly property var modifierOrder: ["ctrl", "alt", "shift", "super"]

  function tr(key, arg) {
    var s = strings[key]
    if (s === undefined || s === null) s = key
    return arg === undefined ? String(s) : String(s).replace("%1", arg)
  }

  function tint(name, fallback) {
    var value = lookColors[name]
    return value ? value : fallback
  }

  // A theme's own border token beats the fallback colour handed to
  // Border.surfaceSpec, so a colour from the config is put on the spec itself.
  function recolor(spec, value) {
    if (!value) return spec
    return { color: value, widths: spec.widths, gradient: Border.none().gradient }
  }

  function size(name, fallback) {
    var value = Number(look[name])
    return isFinite(value) && value > 0 ? value : fallback
  }

  function px(value) {
    return Math.round(value * fontScale)
  }

  function open(payloadJson) {
    var data = {}
    try {
      data = JSON.parse(payloadJson || "{}")
    } catch (e) {
      console.warn("oma-project: invalid payload", e)
    }
    // An update only refreshes lists, and only for a launcher still on screen.
    if (data.update) {
      if (root.opened) root.live = data
      return
    }
    root.live = ({})
    root.payload = data
    root.startMode = root.payload.startMode === "shortcuts" ? "shortcuts" : "search"
    root.mode = root.openMode
    root.filterText = ""
    root.projectIndex = 0
    root.ideIndex = 0
    root.ideProject = null
    root.deleteProject = null
    var pins = {}
    var listed = root.payload.projects || []
    for (var i = 0; i < listed.length; i++)
      if (listed[i].pinned) pins[listed[i].path] = true
    root.pinned = pins
    root.expiries = ({})
    root.syncNotes = ({})
    root.gitState = root.payload.git ? root.payload.git.projects || ({}) : ({})
    root.refreshGit()
    root.pointerX = -1
    root.pointerY = -1
    root.pointerArmed = false
    pointerArm.restart()
    if (root.payload.start === "new") root.startNew(false)
    root.opened = true
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "aldo.oma-project")
  }

  // Small mistakes, accents and spaces do not matter: see lib/search.js.
  function filterProjects(query) {
    return Search.rank(query, projects, function(p) { return { name: p.name, extra: p.detail } }, true)
  }

  function filterTemplates(query) {
    return Search.rank(query, offered, function(t) { return { name: t.name, extra: t.detail } }, true)
  }

  function shortPath(path) {
    var home = String(payload.home || "")
    return home && path.indexOf(home + "/") === 0 ? "~" + path.slice(home.length) : path
  }

  function projectDetail(p) {
    if (syncing[p.path]) return tr("sync." + syncing[p.path])
    if (syncNotes[p.path]) return tr("sync." + syncNotes[p.path])
    var text = p.detail
    if (detailMode === "none") text = ""
    else if (detailMode === "path") text = shortPath(p.path)
    else if (detailMode === "both") text = p.detail + "  ·  " + shortPath(p.path)
    // A temporary project always says how long it has left.
    var left = timeLeft(p)
    return left ? (text ? text + "  ·  " + left : left) : text
  }

  // --- Git ---------------------------------------------------------------------

  // The state on disk is read again every time; the remotes are asked in a run
  // of its own, left to finish if the launcher is closed meanwhile.
  property bool gitAgain: false
  function refreshGit() {
    var git = payload.git || ({})
    if (!git.status) return
    if (gitStatus.running) root.gitAgain = true
    else gitStatus.running = true
    if (git.fetch) gitFetch.running = true
  }

  // "ahead <tab> behind <tab> dirty <tab> path"
  function readGit(line) {
    var parts = String(line).split("\t")
    if (parts.length !== 4 || !(payload.git && payload.git.status)) return
    var all = Object.assign({}, gitState)
    all[parts[3]] = { ahead: Number(parts[0]), behind: Number(parts[1]), dirty: parts[2] === "1" }
    root.gitState = all
  }

  // Nothing at all for a project that is up to date.
  function gitMarks(path) {
    var state = gitState[path]
    if (!state) return ""
    var marks = []
    if (state.dirty) marks.push("●")
    if (state.behind) marks.push("↓" + state.behind)
    if (state.ahead) marks.push("↑" + state.ahead)
    return marks.join(" ")
  }

  Process {
    id: gitStatus
    command: [String(root.payload.self || "true"), "_git", "status"]
    stdout: SplitParser { onRead: function(line) { root.readGit(line) } }
    onExited: {
      if (!root.gitAgain) return
      root.gitAgain = false
      Qt.callLater(function() { gitStatus.running = true })
    }
  }

  Process {
    id: gitFetch
    command: [String(root.payload.self || "true"), "_git", "fetch"]
    stdout: SplitParser { onRead: function(line) { root.readGit(line) } }
  }

  // Pulls or pushes with the launcher open. Each project goes on its own, so
  // several can be under way.
  function sync(what, p) {
    if (syncing[p.path]) return
    root.setSyncing(p.path, what === "pull" ? "pulling" : "pushing")
    syncProcess.createObject(root, { what: what, path: p.path, name: p.name }).running = true
  }

  function setSyncing(path, value, note) {
    var all = Object.assign({}, syncing)
    if (value) all[path] = value
    else delete all[path]
    var notes = Object.assign({}, syncNotes)
    if (note) notes[path] = note
    else delete notes[path]
    root.syncing = all
    root.syncNotes = notes
  }

  Component {
    id: syncProcess
    Process {
      id: task
      property string what
      property string path
      property string name
      property string how: "failed"
      command: [String(root.payload.self || "true"), "_sync", what, path]
      stdout: SplitParser {
        onRead: function(line) {
          if (String(line)[0] === "=") task.how = String(line).slice(1)
          else root.readGit(line)
        }
      }
      onExited: {
        root.setSyncing(path, "", how)
        // The launcher was closed meanwhile: say it some other way.
        if (!root.opened) Quickshell.execDetached(["notify-send", name, root.tr("sync." + how)])
        task.destroy()
      }
    }
  }

  // --- GitHub --------------------------------------------------------------------

  function startGithub() {
    root.githubRepos = []
    root.githubLogin = ""
    root.githubOrgs = []
    root.githubOwner = ""
    root.githubLoaded = false
    root.githubError = ""
    root.githubFilter = ""
    root.pickIndex = 0
    root.mode = "github"
    // One still under way may be of the account used before.
    if (githubList.running) {
      root.githubAgain = true
      githubList.running = false
    } else {
      githubList.running = true
    }
  }
  property bool githubAgain: false

  // The saved list arrives first and the fresh one after it. The cursor stays on
  // the repository it was on, and an unchanged list is not drawn again.
  function readGithub(line) {
    if (githubAgain) return
    var data = {}
    try {
      data = JSON.parse(line)
    } catch (e) {
      return
    }
    if (data.error) {
      if (data.error === "auth") root.githubRepos = []
      root.githubError = data.error
      root.githubLoaded = true
      return
    }
    root.githubLogin = data.login || ""
    root.githubOrgs = data.orgs || []
    root.githubCloned = data.cloned || ({})
    if (JSON.stringify(data.repos) !== JSON.stringify(githubRepos)) {
      var current = mode === "github" && pickIndex > 0 ? githubRows[pickIndex] : null
      root.quietPointer()
      root.githubRepos = data.repos
      if (mode === "github") {
        var at = 0
        for (var i = 0; current && i < githubRows.length; i++)
          if (githubRows[i].repo === current.repo) at = i
        root.pickIndex = at
        Qt.callLater(function() { resultList.positionViewAtIndex(root.pickIndex, ListView.Contain) })
      }
    }
    if (!data.cached || data.repos.length) root.githubLoaded = true
  }

  Process {
    id: githubList
    command: [String(root.payload.self || "true"), "_github"]
    stdout: SplitParser { onRead: function(line) { root.readGithub(line) } }
    onExited: {
      if (root.githubAgain) {
        root.githubAgain = false
        Qt.callLater(function() { githubList.running = true })
        return
      }
      if (root.githubLoaded) return
      root.githubError = "failed"
      root.githubLoaded = true
    }
  }

  function filterRepos(query) {
    var known = ["", githubLogin].concat(githubOrgs)
    var address = Search.repository(query)
    var rows = Search.rank(address && address.url ? address.repo || address.name : query,
      githubRepos.filter(function(r) {
        var owner = r.repo.split("/")[0]
        return githubOwner === "" || (githubOwner === "*" ? known.indexOf(owner) < 0 : owner === githubOwner)
      }),
      function(r) { return { name: r.repo.split("/")[1], extra: r.repo.split("/")[0] } }, true)
    if (address && address.url) rows = rows.filter(function(r) { return r.repo.toLowerCase() === address.repo.toLowerCase() })
    rows = rows.map(function(r) {
      var parts = r.repo.split("/"), when = ago(r.pushed)
      return {
        name: parts[1], source: r.repo, repo: r.repo, path: r.path, glyph: String.fromCodePoint(0xF02A4),
        detail: when ? parts[0] + "  ·  " + when : parts[0],
        mark: r.path ? tr("github.local") : (r.private ? tr("github.private") : "")
      }
    })
    // An address, or an owner/name, of a repository that is not on the list.
    if (address && !rows.some(function(r) { return r.repo.toLowerCase() === address.repo.toLowerCase() })) {
      var path = githubCloned[address.repo.toLowerCase()] || ""
      rows.splice(address.url ? 0 : rows.length, 0, {
        name: address.name, source: String(query).trim(), repo: address.repo, path: path,
        glyph: String.fromCodePoint(address.repo ? 0xF02A4 : 0xF02A2),
        detail: tr("github.pick"), mark: path ? tr("github.local") : ""
      })
    }
    return rows
  }

  function moveOwner(delta) {
    var count = githubOwners.length
    if (count < 2) return
    root.githubOwner = githubOwners[(githubOwners.indexOf(githubOwner) + delta + count) % count]
    root.pickIndex = 0
  }

  function ownerLabel(owner) {
    return owner === "" ? tr("github.all") : owner === "*" ? tr("github.others") : owner
  }

  function ago(date) {
    var then = new Date(date)
    if (!date || isNaN(then.getTime())) return ""
    var now = new Date()
    // Calendar days, so that last night is "yesterday".
    var days = Math.round((new Date(now.getFullYear(), now.getMonth(), now.getDate())
      - new Date(then.getFullYear(), then.getMonth(), then.getDate())) / 86400000)
    if (days <= 0) return tr("ago.today")
    if (days === 1) return tr("ago.yesterday")
    if (days < 30) return tr("ago.days", days)
    var months = Math.floor(days / 30.44)
    if (months < 2) return tr("ago.month")
    if (months < 12) return tr("ago.months", months)
    var years = Math.floor(days / 365.25)
    return years < 2 ? tr("ago.year") : tr("ago.years", years)
  }

  // Clones it, or opens it if it already is on this computer.
  function chooseRepo(index, temporary) {
    var r = githubRows[index]
    if (!r) return
    if (!r.path) {
      if (temporary) return root.askLasting({ clone: r.source })
      root.dismiss()
      Quickshell.execDetached([root.payload.self, "clone", r.source])
      return
    }
    var tech = ""
    for (var i = 0; i < projects.length; i++)
      if (projects[i].path === r.path) tech = projects[i].detail
    root.run("editor", r.path, tech)
  }

  function setGithubFilter(text) {
    root.githubFilter = text
    root.pickIndex = 0
  }

  function handleGithubKey(press) {
    var specs = press.specs
    var action = press.typed ? null : actionFor(specs)
    if (press.typed) root.setGithubFilter(githubFilter + press.text)
    else if (specs.indexOf("backspace") >= 0) root.setGithubFilter(githubFilter.slice(0, -1))
    else if (pressed("clearSearch", specs)) root.setGithubFilter("")
    else if (pressed("up", specs)) root.move(-1)
    else if (pressed("down", specs)) root.move(1)
    else if (pressed("pageUp", specs)) root.move(-root.maxRows)
    else if (pressed("pageDown", specs)) root.move(root.maxRows)
    else if (specs.indexOf("return") >= 0) root.chooseRepo(root.pickIndex, false)
    else if (specs.indexOf("alt+return") >= 0) root.chooseRepo(root.pickIndex, true)
    else if (specs.indexOf("left") >= 0) root.moveOwner(-1)
    else if (specs.indexOf("right") >= 0) root.moveOwner(1)
    else if (action && action.id === "accounts") root.act("accounts")
    else if (pressed("close", specs)) {
      if (githubFilter) root.setGithubFilter("")
      else root.mode = "nav"
    }
  }

  // What was copied goes where typing would. A repository's address pasted over
  // the projects can only be meant to be cloned.
  function paste(text) {
    text = String(text || "").trim().split("\n")[0].trim()
    if (!text) return
    if (mode === "github") return setGithubFilter(githubFilter + text)
    if (mode === "help") return setHelpFilter(helpFilter + text)
    if (mode !== "nav" && mode !== "search") return
    var address = Search.repository(text), action = actionById("github")
    if (address && address.url && action && !action.command) {
      root.startGithub()
      root.setGithubFilter(text)
    } else {
      root.mode = "search"
      root.setFilter(filterText + text)
    }
  }

  // --- GitHub accounts -------------------------------------------------------------

  readonly property var accountRows: {
    if (!accountsLoaded || accountsError === "missing") return []
    var list = accounts.map(function(a) {
      return {
        name: a.login, login: a.login, active: a.active, detail: a.author, glyph: String.fromCodePoint(0xF0004),
        mark: switchingTo === a.login ? tr("accounts.switching") : a.active && !switchingTo ? tr("accounts.active") : ""
      }
    })
    return list.concat([{ name: tr("accounts.add"), login: "", detail: tr("accounts.addDetail"), mark: "", glyph: String.fromCodePoint(0xF0014) }])
  }

  function startAccounts() {
    root.accountsFrom = mode === "github" ? "github" : "nav"
    root.accountsLoaded = false
    root.accountsError = ""
    root.switchingTo = ""
    root.pickIndex = 0
    root.mode = "account"
    root.runAccounts("")
  }

  function runAccounts(login) {
    if (accountTask.running) return
    accountTask.login = login
    root.accountsError = ""
    root.switchingTo = login
    accountTask.running = true
  }

  function chooseAccount(index) {
    var a = accountRows[index]
    if (!a || switchingTo) return
    if (!a.login) {
      root.dismiss()
      Quickshell.execDetached([root.payload.self, "login"])
    } else if (a.active) {
      root.leaveAccounts()
    } else {
      root.runAccounts(a.login)
    }
  }

  function leaveAccounts() {
    if (accountsFrom === "github") root.startGithub()
    else root.mode = "nav"
  }

  // Switching stays on the list, where the change is seen, unless the user came
  // from the repositories: then it goes back to those of the new account.
  Process {
    id: accountTask
    property string login: ""
    property var answer: null
    command: [String(root.payload.self || "true"), "_accounts"].concat(login ? [login] : [])
    stdout: SplitParser {
      onRead: function(line) {
        try {
          accountTask.answer = JSON.parse(line)
        } catch (e) {
          accountTask.answer = null
        }
      }
    }
    onExited: {
      var data = answer || { error: "switch" }
      answer = null
      root.accountsLoaded = true
      root.switchingTo = ""
      if (data.error) {
        root.accountsError = data.error
        return
      }
      root.accounts = data.accounts
      if (root.mode !== "account") return
      if (login && root.accountsFrom === "github") return root.startGithub()
      for (var i = 0; i < data.accounts.length; i++)
        if (data.accounts[i].active) root.pickIndex = i
    }
  }

  // --- Temporary projects ------------------------------------------------------

  // When a project expires, in seconds since 1970, or 0 when it does not.
  function expiry(p) {
    if (!p) return 0
    return Number(expiries[p.path] === undefined ? p.expires : expiries[p.path]) || 0
  }

  function timeLeft(p) {
    var due = expiry(p)
    if (!due) return ""
    var seconds = due - Date.now() / 1000
    return seconds <= 0 ? tr("temp.due") : tr("temp.left", span(seconds))
  }

  function span(seconds) {
    var minutes = Math.ceil(seconds / 60)
    if (minutes < 60) return tr("ttl.m", minutes)
    var hours = Math.round(minutes / 60)
    return hours < 48 ? tr("ttl.h", hours) : tr("ttl.d", Math.round(hours / 24))
  }

  // "24h" as "24 h", in the user's language.
  function ttlLabel(spec) {
    var parts = /^(\d+)([mhdw])$/.exec(String(spec))
    return parts ? tr("ttl." + parts[2], Number(parts[1])) : String(spec)
  }

  function setExpiry(p, due) {
    var all = Object.assign({}, expiries)
    all[p.path] = due
    root.expiries = all
    // How long is left shows where the outcome of a pull or a push was.
    if (syncNotes[p.path]) root.setSyncing(p.path, syncing[p.path] || "")
  }

  function ttlSeconds(spec) {
    var parts = /^(\d+)([mhdw])$/.exec(String(spec))
    return parts ? Number(parts[1]) * { m: 60, h: 3600, d: 86400, w: 604800 }[parts[2]] : 86400
  }

  // A temporary project stays after all; any other one becomes temporary.
  function keep(p) {
    if (expiry(p)) {
      root.setExpiry(p, 0)
      Quickshell.execDetached([root.payload.self, "keep", p.path])
    } else {
      root.askLasting({ project: p })
    }
  }

  // what: { project } or { clone: address }.
  function askLasting(what) {
    root.ttlFor = what
    if (!askTtl) return root.setLasting(defaultTtl)
    root.pickIndex = Math.max(0, ttlOptions.indexOf(defaultTtl))
    root.mode = "ttl"
  }

  function setLasting(ttl) {
    if (!ttl || !ttlFor) return
    if (ttlFor.clone) {
      root.dismiss()
      Quickshell.execDetached([root.payload.self, "clone", ttlFor.clone, "--ttl=" + ttl])
      return
    }
    root.setExpiry(ttlFor.project, Date.now() / 1000 + ttlSeconds(ttl))
    Quickshell.execDetached([root.payload.self, "temp", ttlFor.project.path, ttl])
    root.mode = "nav"
  }

  // --- Shortcuts -------------------------------------------------------------

  // "Ctrl+P" and "ctrl + p" both become "ctrl+p". A lone character stays as
  // typed, so "T" means the capital letter.
  function normalizeKey(spec) {
    var s = String(spec)
    if (s === " ") return "space"
    if (s.length === 1) return s
    var parts = s.toLowerCase().replace(/\s+/g, "").split("+")
    var key = parts.pop()
    if (key === "" && parts.length && parts[parts.length - 1] === "") {
      parts.pop()
      key = "+"
    }
    key = keyAliases[key] || key
    var held = parts.map(function(m) { return keyAliases[m] || m })
    var mods = modifierOrder.filter(function(m) { return held.indexOf(m) >= 0 })
    return mods.concat([key]).join("+")
  }

  function keyList(value) {
    if (value === undefined || value === null) return []
    var list = Array.isArray(value) ? value : [value]
    return list.map(normalizeKey)
  }

  // Every way a key press can be written, plus whether it is plain typing.
  function describe(event) {
    var m = event.modifiers
    var held = []
    if (m & Qt.ControlModifier) held.push("ctrl")
    if (m & Qt.AltModifier) held.push("alt")
    if ((m & Qt.ShiftModifier) || event.key === Qt.Key_Backtab) held.push("shift")
    if (m & Qt.MetaModifier) held.push("super")

    var text = event.text
    var typed = text.length === 1 && text.charCodeAt(0) >= 32 && text.charCodeAt(0) !== 127
      && !(m & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))

    var specs = []
    var name = keyNames[event.key]
    if (name) {
      specs.push(held.concat([name]).join("+"))
    } else if (typed) {
      // A typed character is what it says, whatever key and Shift or Caps Lock
      // produced it: "A" is never also "a". A capital can be written "Shift+a".
      specs.push(text)
      if (text !== text.toLowerCase()) specs.push("shift+" + text.toLowerCase())
    } else if (event.key >= 0x21 && event.key <= 0x7e) {
      specs.push(held.concat([String.fromCharCode(event.key).toLowerCase()]).join("+"))
    }
    return { specs: specs, typed: typed, text: text }
  }

  function pressed(name, specs) {
    var bound = keyList(keys[name])
    for (var i = 0; i < specs.length; i++)
      if (bound.indexOf(specs[i]) >= 0) return true
    return false
  }

  // A one-character shortcut also answers with the modifier from the config
  // held ("t" as Alt+t), which is how it is reached while typing a search.
  function actionKeys(action) {
    var list = keyList(action.keys)
    var modifier = String(payload.shortcutModifier || "")
    if (!modifier) return list
    var extra = []
    for (var i = 0; i < list.length; i++) {
      var key = list[i]
      if (key.length !== 1) continue
      var lower = key.toLowerCase()
      if (key !== lower) {
        extra.push(normalizeKey(modifier + "+shift+" + lower))
      } else {
        extra.push(normalizeKey(modifier + "+" + key))
        if (!/[a-z0-9]/.test(key)) extra.push(normalizeKey(modifier + "+shift+" + key))
      }
    }
    return list.concat(extra)
  }

  function actionFor(specs) {
    for (var i = 0; i < actions.length; i++) {
      var bound = actionKeys(actions[i])
      for (var j = 0; j < specs.length; j++)
        if (bound.indexOf(specs[j]) >= 0) return actions[i]
    }
    return null
  }

  function actionById(id) {
    for (var i = 0; i < actions.length; i++)
      if (actions[i].id === id) return actions[i]
    return null
  }

  function keyLabel(spec) {
    var key = normalizeKey(spec)
    if (key === "return") return "↵"
    if (key === "escape") return "esc"
    if (key === "up") return "↑"
    if (key === "down") return "↓"
    if (key === "left") return "←"
    if (key === "right") return "→"
    return key
  }

  function firstKey(name, fallback) {
    var value = keys[name]
    var list = value === undefined || value === null ? [] : (Array.isArray(value) ? value : [value])
    return list.length ? keyLabel(list[0]) : fallback
  }

  function actionLabel(action) {
    if (action.label) return action.label
    if (!action.command) {
      if (action.id === "editor") return enterLabel
      if (action.id === "agent" && payload.agent) return payload.agent
      if (action.id === "pin") {
        var current = filtered[projectIndex]
        return tr(current && pinned[current.path] ? "action.unpin" : "action.pin")
      }
      if (action.id === "keep") return tr(expiry(filtered[projectIndex]) ? "action.keep" : "action.makeTemp")
    }
    var known = strings["action." + action.id]
    return known ? String(known) : action.id
  }

  // Every shortcut, for the "?" list: the actions first, then moving around.
  readonly property var helpRows: {
    var list = []
    for (var i = 0; i < actions.length; i++) {
      var a = actions[i]
      if (a.keys.length) list.push({ name: helpLabel(a), keys: a.keys.map(keyLabel).join("   "), id: a.id,
        words: [a.id, actionLabel(a), a.command, strings["find." + a.id]].join(" ") })
    }
    var moves = [
      ["search", "help.search"], ["clearSearch", "help.clearSearch"], ["up", "help.up"], ["down", "help.down"],
      ["pageUp", "help.pageUp"], ["pageDown", "help.pageDown"], ["close", "help.close"]
    ]
    for (var j = 0; j < moves.length; j++) {
      var bound = keys[moves[j][0]]
      var all = bound === undefined || bound === null ? [] : (Array.isArray(bound) ? bound : [bound])
      if (all.length) list.push({ name: tr(moves[j][1]), keys: all.map(keyLabel).join("   "), id: "",
        words: String(strings["find." + moves[j][0]] || "") })
    }
    list.push({
      name: tr("help.startMode"),
      keys: tr(startMode === "shortcuts" ? "help.startShortcuts" : "help.startSearch"),
      id: "start-mode",
      words: String(strings["find.startMode"] || "")
    })
    return list
  }

  // The "?" list is searched by what a shortcut does, by related words (the
  // "find.*" texts) or by its key.
  property string helpFilter: ""
  readonly property var helpFound: {
    var typed = helpFilter.trim()
    var found = Search.rank(typed, helpRows, function(h) { return { name: h.name, extra: h.words } }, false)
    var byKey = helpRows.filter(function(h) { return typed !== "" && h.keys.split("   ").indexOf(typed) >= 0 })
    return byKey.concat(found.filter(function(h) { return byKey.indexOf(h) < 0 }))
  }

  function setHelpFilter(text) {
    root.helpFilter = text
    root.pickIndex = 0
  }

  // In the list a label can afford to say what the footer only hints at.
  function helpLabel(action) {
    var known = strings["help." + action.id]
    if (action.label || action.command || !known) return actionLabel(action)
    return String(known)
  }

  readonly property var footerConfig: look.footer || ({})

  function footerList(name) {
    var value = footerConfig[name]
    if (value === undefined || value === null) return []
    return (Array.isArray(value) ? value : [value]).map(String)
  }

  // The footer is a grid whose columns are each as wide as their widest hint.
  // Unless the config fixes the columns or the rows, it takes as many columns
  // as fit in the card, then the fewest that still give that number of rows, so
  // the rows come out as even as the hints allow.
  FontMetrics {
    id: hintMetrics
    font.family: root.fontFamily
    font.pixelSize: root.px(Style.font.bodySmall)
    font.weight: Font.Bold
  }
  readonly property int hintGap: Style.space(16)
  readonly property var hintWidths: footerHints.map(function(h) {
    var key = Math.max(Style.space(20), hintMetrics.advanceWidth(h[0]) + Style.space(10))
    return Math.ceil(key + Style.space(6) + hintMetrics.advanceWidth(h[1]))
  })

  function footerFits(columns) {
    var total = hintGap * (columns - 1)
    for (var c = 0; c < columns; c++) {
      var widest = 0
      for (var i = c; i < hintWidths.length; i += columns) widest = Math.max(widest, hintWidths[i])
      total += widest
    }
    return total <= cardWidth - contentMargin * 2 - Style.space(4)
  }

  readonly property int footerColumns: {
    var n = footerHints.length
    if (n < 1) return 1
    var fixedColumns = Math.round(Number(footerConfig.columns) || 0)
    var fixedRows = Math.round(Number(footerConfig.rows) || 0)
    if (mode === "nav" && fixedColumns > 0) return Math.min(n, fixedColumns)
    if (mode === "nav" && fixedRows > 0) return Math.ceil(n / fixedRows)
    var most = n
    while (most > 1 && !footerFits(most)) most--
    var rows = Math.ceil(n / most)
    for (var columns = Math.ceil(n / rows); columns < most; columns++)
      if (footerFits(columns)) return columns
    return most
  }
  readonly property int footerRows: Math.max(1, Math.ceil(footerHints.length / footerColumns))

  readonly property var footerHints: {
    var backKey = firstKey("close", "esc")
    if (mode === "new") return [
      ["↵", tr("hint.choose")], ["↑↓", tr("hint.move")], [backKey, tr("hint.back")]
    ]
    if (mode === "github") {
      var picked = githubRows[pickIndex]
      var cloning = [["↵", tr(picked && picked.path ? "hint.open" : "hint.clone")]]
      if (picked && !picked.path) cloning.push(["alt+↵", tr("hint.temp")])
      if (githubOwners.length > 1) cloning.push(["←→", tr("hint.owner")])
      var accountsAction = actionById("accounts"), held = String(payload.shortcutModifier || "").toLowerCase()
      if (held && accountsAction && accountsAction.keys.length && accountsAction.keys[0].length === 1)
        cloning.push([held + "+" + accountsAction.keys[0], tr("hint.account")])
      return cloning.concat([[backKey, tr("hint.back")]])
    }
    if (mode === "account") return [
      ["↵", tr("hint.switch")], ["↑↓", tr("hint.move")], [backKey, tr("hint.back")]
    ]
    if (mode === "new-name") return [
      ["↵", tr(newTemplate && remainingQuestions(0) < 0 && !(newTemp && askTtl) ? "hint.create" : "hint.continue")],
      [backKey, tr("hint.back")]
    ]
    if (mode === "new-ask" || mode === "new-ttl" || mode === "ttl") return [
      ["↵", tr("hint.choose")], ["1-9", tr("hint.choose")], [backKey, tr("hint.back")]
    ]
    if (mode === "delete") return [
      ["↵", tr("hint.delete")], [backKey, tr("hint.cancel")]
    ]
    if (mode === "root" || mode === "agent") return [
      ["↵", tr("hint.open")], ["1-9", tr("hint.choose")], [backKey, tr("hint.back")]
    ]
    if (mode === "help") return [
      ["↵", tr("hint.run")], ["↑↓", tr("hint.move")], [backKey, tr("hint.back")]
    ]
    if (mode === "ide") return [
      ["↵", tr("hint.open")], ["1-9", tr("hint.choose")], [firstKey("back", "esc"), tr("hint.back")]
    ]
    var enter = actionById("editor")
    var enterKey = enter && enter.keys.length ? keyLabel(enter.keys[0]) : "↵"
    if (mode === "search") {
      var searching = [[enterKey, enterLabel], ["↑↓", tr("hint.move")], [firstKey("close", "esc"), tr("hint.shortcuts")]]
      var modifier = String(payload.shortcutModifier || "").toLowerCase()
      var help = actionById("help")
      if (modifier && help && help.keys.length === 1 && help.keys[0].length === 1)
        searching.push([modifier + "+" + help.keys[0], actionLabel(help)])
      return searching
    }
    var hints = []
    for (var i = 0; i < actions.length; i++) {
      var a = actions[i]
      if (a.footer && a.keys.length) hints.push([keyLabel(a.keys[0]), actionLabel(a), a.id])
    }
    hints.push([firstKey("search", "/"), tr("hint.search"), "search"])
    hints.push([firstKey("close", "esc"), tr("hint.close"), "close"])

    // The config can hide hints and put some of them first, by id.
    var hide = footerList("hide")
    var order = footerList("order")
    hints = hints.filter(function(h) { return hide.indexOf(h[2]) < 0 })
    var rank = function(h) {
      var at = order.indexOf(h[2])
      return at < 0 ? order.length : at
    }
    return hints.map(function(h, i) { return { hint: h, at: i } })
      .sort(function(a, b) { return rank(a.hint) - rank(b.hint) || a.at - b.at })
      .map(function(entry) { return entry.hint })
  }

  // --- Actions ---------------------------------------------------------------

  function run(action, path, arg) {
    var args = [root.payload.self, "run", action, path]
    if (arg) args.push(arg)
    root.dismiss()
    Quickshell.execDetached(args)
  }

  // --- New project -------------------------------------------------------------

  function startNew(temporary) {
    root.newTemp = temporary === true
    root.newTtl = ""
    root.templateFilter = ""
    root.newTemplate = null
    root.newName = ""
    root.newError = ""
    root.newAnswers = ({})
    root.pickIndex = 0
    root.mode = "new"
  }

  // The first question from `from` on that has a real choice, or -1. A question
  // with a single option left is answered on its own.
  function remainingQuestions(from) {
    var ask = newTemplate ? newTemplate.ask : []
    for (var i = from; i < ask.length; i++)
      if (ask[i].options.length > 1) return i
    return -1
  }

  function chooseTemplate(index) {
    var t = filteredTemplates[index]
    if (!t) return
    root.newTemplate = t
    root.newAnswers = ({})
    root.newName = ""
    root.newError = ""
    if (t.askName) root.mode = "new-name"
    else root.askFrom(0)
  }

  function nameTaken() {
    for (var i = 0; i < projects.length; i++)
      if (projects[i].path === newPath) return true
    return false
  }

  function submitName() {
    if (!newName) return
    if (nameTaken()) {
      root.newError = tr("new.exists", newName)
      return
    }
    root.askFrom(0)
  }

  function askFrom(from) {
    var ask = newTemplate.ask
    var answers = Object.assign({}, newAnswers)
    for (var i = from; i < ask.length; i++) {
      if (ask[i].options.length > 1) {
        root.newAnswers = answers
        root.askIndex = i
        root.pickIndex = 0
        root.mode = "new-ask"
        return
      }
      answers[ask[i].id] = ask[i].options[0].value
    }
    root.newAnswers = answers
    // A temporary project has one more question: how long it lasts.
    if (newTemp && askTtl) {
      root.pickIndex = Math.max(0, ttlOptions.indexOf(defaultTtl))
      root.mode = "new-ttl"
    } else {
      root.create()
    }
  }

  function chooseOption(index) {
    if (mode === "new-ttl") {
      if (index < 0 || index >= ttlOptions.length) return
      root.newTtl = ttlOptions[index]
      root.create()
      return
    }
    if (!question || index < 0 || index >= question.options.length) return
    var answers = Object.assign({}, newAnswers)
    answers[question.id] = question.options[index].value
    root.newAnswers = answers
    root.askFrom(askIndex + 1)
  }

  function newBack() {
    if (mode === "new-ask" || mode === "new-ttl") {
      var from = mode === "new-ttl" ? newTemplate.ask.length : askIndex
      for (var i = from - 1; i >= 0; i--) {
        if (newTemplate.ask[i].options.length > 1) {
          root.askIndex = i
          root.pickIndex = 0
          root.mode = "new-ask"
          return
        }
      }
      if (newTemplate.askName) root.mode = "new-name"
      else root.mode = "new"
    } else if (mode === "new-name") {
      root.pickIndex = Math.max(0, filteredTemplates.indexOf(newTemplate))
      root.mode = "new"
    } else if (templateFilter) {
      root.templateFilter = ""
      root.pickIndex = 0
    } else {
      root.mode = "nav"
    }
  }

  function create() {
    var args = [root.payload.self, "create", newTemplate.id, newName]
    for (var id in newAnswers) args.push(id + "=" + newAnswers[id])
    if (newTemp) args.push("--ttl=" + (newTtl || defaultTtl))
    root.dismiss()
    Quickshell.execDetached(args)
  }

  // Names are kept to what every scaffolder accepts; a space becomes a dash.
  function typeName(text) {
    var ch = text === " " ? "-" : text
    if (!/^[A-Za-z0-9._-]$/.test(ch)) return
    if (!newName && !/^[A-Za-z0-9]$/.test(ch)) return
    root.newName += ch
    root.newError = ""
  }

  function handleNewKey(press) {
    var specs = press.specs
    var enter = specs.indexOf("return") >= 0
    var backspace = specs.indexOf("backspace") >= 0

    if (root.mode === "new-name") {
      if (press.typed) root.typeName(press.text)
      else if (backspace) {
        root.newName = root.newName.slice(0, -1)
        root.newError = ""
      } else if (enter) root.submitName()
      else if (pressed("close", specs)) root.newBack()
      return
    }

    if (root.mode === "new") {
      if (press.typed) {
        root.templateFilter += press.text
        root.pickIndex = 0
      } else if (backspace) {
        root.templateFilter = root.templateFilter.slice(0, -1)
        root.pickIndex = 0
      } else if (pressed("up", specs)) root.move(-1)
      else if (pressed("down", specs)) root.move(1)
      else if (pressed("pageUp", specs)) root.move(-root.maxRows)
      else if (pressed("pageDown", specs)) root.move(root.maxRows)
      else if (enter) root.chooseTemplate(root.pickIndex)
      else if (pressed("close", specs)) root.newBack()
      return
    }

    if (pressed("up", specs)) root.move(-1)
    else if (pressed("down", specs)) root.move(1)
    else if (enter) root.chooseOption(root.pickIndex)
    else if (press.text >= "1" && press.text <= "9") root.chooseOption(Number(press.text) - 1)
    else if (pressed("back", specs) || pressed("close", specs)) root.newBack()
  }

  function act(id) {
    var action = actionById(id)
    var builtin = !(action && action.command)
    if (id === "new" && builtin) return root.startNew(false)
    if (id === "temp" && builtin) return root.startNew(true)
    if (id === "github" && builtin) return root.startGithub()
    if (id === "accounts" && builtin) return root.startAccounts()
    if (id === "help" && builtin) {
      root.setHelpFilter("")
      root.mode = "help"
      return
    }
    if (id === "config" && builtin) {
      root.dismiss()
      Quickshell.execDetached([root.payload.self, "config"])
      return
    }
    var p = filtered[projectIndex]
    // Some actions work on a projects folder, not on a project. With several
    // projects folders, ask which one.
    if (action && action.target === "root") {
      if (roots.length > 1) {
        root.rootAction = id
        root.pickIndex = 0
        root.mode = "root"
      } else {
        var folder = roots.length ? roots[0] : String(payload.newDir || "")
        if (folder) root.run(id, folder, "")
      }
      return
    }
    if (!p) return
    if (id === "agents" && builtin) {
      root.agentProject = p
      root.pickIndex = 0
      root.mode = "agent"
      return
    }
    if (id === "pin" && builtin) return root.togglePin(p)
    if (id === "keep" && builtin) return root.keep(p)
    if ((id === "pull" || id === "push") && builtin) return root.sync(id, p)
    if (id === "delete" && builtin) return root.startDelete(p)
    if (id === "ide" && !(action && action.command)) {
      root.ideProject = p
      root.ideIndex = 0
      root.mode = "ide"
    } else {
      // The technology tells `run editor` which program opens the project.
      root.run(id, p.path, id === "editor" ? p.detail : "")
    }
  }

  // Enter on a shortcut of the "?" list runs it on the project that was selected.
  function handleHelpKey(press) {
    var specs = press.specs
    var action = actionFor(specs)
    // The key that opened the list closes it, unless a search is under way.
    if (!helpFilter && action && action.id === "help") root.mode = "nav"
    else if (press.typed) root.setHelpFilter(helpFilter + press.text)
    else if (helpFilter && specs.indexOf("backspace") >= 0) root.setHelpFilter(helpFilter.slice(0, -1))
    else if (helpFilter && (pressed("clearSearch", specs) || pressed("close", specs))) root.setHelpFilter("")
    else if (pressed("up", specs)) root.move(-1)
    else if (pressed("down", specs)) root.move(1)
    else if (pressed("pageUp", specs)) root.move(-root.maxRows)
    else if (pressed("pageDown", specs)) root.move(root.maxRows)
    else if (specs.indexOf("home") >= 0) root.setIndex(0)
    else if (specs.indexOf("end") >= 0) root.setIndex(helpFound.length - 1)
    else if (specs.indexOf("return") >= 0) root.runHelp(root.pickIndex)
    else if (pressed("back", specs) || pressed("close", specs)) root.mode = "nav"
  }

  function runHelp(index) {
    var entry = helpFound[index]
    if (!entry) return
    if (entry.id === "start-mode") {
      // Stays on the list, so the new value is seen.
      root.startMode = root.startMode === "shortcuts" ? "search" : "shortcuts"
      Quickshell.execDetached([root.payload.self, "start-mode", root.startMode])
      // The list is rebuilt with the new value; bring the entry back into view.
      Qt.callLater(function() { resultList.positionViewAtIndex(root.pickIndex, ListView.Contain) })
      return
    }
    root.mode = "nav"
    if (entry.id && entry.id !== "help") root.act(entry.id)
  }

  function openAgent(index) {
    if (root.agentProject && index >= 0 && index < agents.length)
      root.run("agents", root.agentProject.path, agents[index].cmd)
  }

  // The lists picked from with Enter or a number: projects folders and agents.
  function handlePickKey(press, open) {
    var specs = press.specs
    if (pressed("up", specs)) root.move(-1)
    else if (pressed("down", specs)) root.move(1)
    else if (specs.indexOf("return") >= 0) open(root.pickIndex)
    else if (press.text >= "1" && press.text <= "9") open(Number(press.text) - 1)
    else if (pressed("back", specs) || pressed("close", specs)) root.mode = "nav"
  }

  function openRoot(index) {
    if (index >= 0 && index < roots.length) root.run(root.rootAction, roots[index], "")
  }

  // The launcher stays open: the project just moves to or from the top.
  function togglePin(p) {
    var pins = Object.assign({}, pinned)
    if (pins[p.path]) delete pins[p.path]
    else pins[p.path] = true
    root.pinned = pins
    Quickshell.execDetached([root.payload.self, "pin", p.path])
    root.setIndex(Math.max(0, filtered.indexOf(p)))
  }

  // Deleting asks for the project's name to be typed out.
  property var deleteProject: null
  property string deleteText: ""
  property string deleteError: ""

  function startDelete(p) {
    root.deleteProject = p
    root.deleteText = ""
    root.deleteError = ""
    root.mode = "delete"
  }

  function handleDeleteKey(press) {
    var specs = press.specs
    if (press.typed) {
      root.deleteText += press.text
      root.deleteError = ""
    } else if (specs.indexOf("backspace") >= 0) {
      root.deleteText = root.deleteText.slice(0, -1)
      root.deleteError = ""
    } else if (specs.indexOf("return") >= 0) {
      if (root.deleteText === root.deleteProject.name)
        root.run("delete", root.deleteProject.path, root.deleteText)
      else root.deleteError = tr("delete.mismatch")
    } else if (pressed("close", specs)) {
      root.mode = "nav"
    }
  }

  function openIde(index) {
    if (root.ideProject && index >= 0 && index < ides.length)
      root.run("ide", root.ideProject.path, ides[index].cmd)
  }

  function activate(index) {
    if (root.mode === "ide") {
      root.openIde(index)
    } else if (root.mode === "new") {
      root.chooseTemplate(index)
    } else if (root.mode === "new-ask" || root.mode === "new-ttl") {
      root.chooseOption(index)
    } else if (root.mode === "root") {
      root.openRoot(index)
    } else if (root.mode === "agent") {
      root.openAgent(index)
    } else if (root.mode === "github") {
      root.chooseRepo(index, false)
    } else if (root.mode === "account") {
      root.chooseAccount(index)
    } else if (root.mode === "ttl") {
      root.setLasting(ttlOptions[index])
    } else if (root.mode === "help") {
      root.runHelp(index)
    } else {
      root.projectIndex = index
      root.act("editor")
    }
  }

  function setCursor(index) {
    if (root.mode === "ide") root.ideIndex = index
    else if (root.picking) root.pickIndex = index
    else root.projectIndex = index
  }

  // Rows created under a resting pointer report a position too. Only a real
  // move may take the cursor, or a list would open on whatever row happens to
  // sit under the mouse.
  // The same goes for rows that slide under it while a list is laid out, so
  // the pointer is ignored for a moment after the launcher opens or changes list.
  property real pointerX: -1
  property real pointerY: -1
  property bool pointerArmed: false
  Timer {
    id: pointerArm
    interval: 300
    onTriggered: root.pointerArmed = true
  }
  onModeChanged: root.quietPointer()
  onFilterTextChanged: root.quietPointer()
  onTemplateFilterChanged: root.quietPointer()
  onGithubFilterChanged: root.quietPointer()
  onHelpFilterChanged: root.quietPointer()
  onPinnedChanged: root.quietPointer()
  onStartModeChanged: root.quietPointer()
  // Called whenever a list is about to be rebuilt in place (filtering, pinning):
  // its new rows land under the pointer just as a new list's do.
  function quietPointer() {
    root.pointerArmed = false
    pointerArm.restart()
  }

  function pointerMoved(item, mouse, index) {
    var at = item.mapToItem(null, mouse.x, mouse.y)
    if (at.x === pointerX && at.y === pointerY) return
    var known = pointerX >= 0
    pointerX = at.x
    pointerY = at.y
    if (known && pointerArmed) root.setCursor(index)
  }

  function setIndex(index) {
    root.setCursor(index)
    resultList.positionViewAtIndex(index, ListView.Contain)
  }

  // One step past either end goes on from the other one; a page stops there.
  function move(delta) {
    var count = rows.length
    if (!count) return
    var to = currentIndex + delta
    root.setIndex(Math.abs(delta) === 1 ? (to + count) % count : Math.max(0, Math.min(count - 1, to)))
  }

  function setFilter(text) {
    root.filterText = text
    root.projectIndex = 0
  }

  function handleKey(event) {
    var press = describe(event)
    var specs = press.specs

    if (["ctrl+v", "ctrl+shift+v", "shift+insert"].some(function(k) { return specs.indexOf(k) >= 0 }) && !actionFor(specs))
      return root.paste(Quickshell.clipboardText)
    if (root.creating) return root.handleNewKey(press)
    if (root.mode === "delete") return root.handleDeleteKey(press)
    if (root.mode === "root") return root.handlePickKey(press, root.openRoot)
    if (root.mode === "agent") return root.handlePickKey(press, root.openAgent)
    if (root.mode === "help") return root.handleHelpKey(press)
    if (root.mode === "github") return root.handleGithubKey(press)
    if (root.mode === "ttl") {
      if (pressed("back", specs) || pressed("close", specs)) {
        root.pickIndex = 0
        root.mode = root.ttlFor.clone ? "github" : "nav"
        return
      }
      return root.handlePickKey(press, function(index) { root.setLasting(root.ttlOptions[index]) })
    }
    if (root.mode === "account") {
      if (pressed("back", specs) || pressed("close", specs)) return root.leaveAccounts()
      return root.handlePickKey(press, root.chooseAccount)
    }

    // While searching, plain characters are text, whatever they are bound to.
    if (root.mode === "search" && press.typed) return root.setFilter(root.filterText + press.text)

    if (pressed("up", specs)) return root.move(-1)
    if (pressed("down", specs)) return root.move(1)
    if (pressed("pageUp", specs)) return root.move(-root.maxRows)
    if (pressed("pageDown", specs)) return root.move(root.maxRows)

    var action = actionFor(specs)
    var backspace = specs.indexOf("backspace") >= 0

    if (root.mode === "ide") {
      if (pressed("back", specs) || pressed("close", specs)) root.mode = "nav"
      else if (specs.indexOf("return") >= 0 || (action && action.id === "editor")) root.openIde(root.ideIndex)
      else if (press.text >= "1" && press.text <= "9") root.openIde(Number(press.text) - 1)
      return
    }

    if (root.mode === "search") {
      if (pressed("close", specs)) root.mode = "nav"
      else if (backspace) root.setFilter(root.filterText.slice(0, -1))
      else if (pressed("clearSearch", specs)) root.setFilter("")
      else if (action) root.act(action.id)
      return
    }

    // Shortcut mode.
    if (pressed("close", specs)) {
      // Opened on the search, the way back out is short: search, shortcuts, closed.
      if (root.filterText && root.startMode === "shortcuts") root.setFilter("")
      else root.dismiss()
    } else if (backspace) {
      if (root.filterText) {
        root.mode = "search"
        root.setFilter(root.filterText.slice(0, -1))
      }
    } else if (pressed("search", specs)) root.mode = "search"
    else if (pressed("clearSearch", specs)) root.setFilter("")
    else if (action) root.act(action.id)
    else if (press.typed && press.text !== " ") {
      // Any other key starts a search straight away.
      root.mode = "search"
      root.setFilter(root.filterText + press.text)
    }
  }

  PanelWindow {
    id: panel
    visible: root.opened
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "oma-project"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: Math.min(root.cardHeight, panel.height - Style.gapsOut * 2)
      radius: root.cornerRadius
      anchors.centerIn: parent
      color: root.background
      borderSpec: root.borderSpec
      padding: root.contentMargin

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          root.handleKey(event)
          event.accepted = true
        }
      }

      Column {
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        spacing: root.contentSpacing

        // Header: title or filter, and the counter.
        Item {
          width: parent.width
          height: root.headerHeight

          Text {
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.right: counter.left
            anchors.rightMargin: Style.space(8)
            anchors.verticalCenter: parent.verticalCenter
            text: {
              if (root.mode === "ide") return root.tr("ide.title", root.ideProject ? root.ideProject.name : "")
              if (root.mode === "search") return root.filterText ? root.filterText + "▏" : "▏" + root.tr("placeholder")
              if (root.mode === "new") return root.templateFilter ? root.templateFilter + "▏" : root.tr(root.newTemp ? "new.tempTitle" : "new.title")
              if (root.mode === "new-name") return root.newTemplate.name + "  ›  " + root.newName + "▏"
              if (root.mode === "new-ask") return root.question ? root.question.label : ""
              if (root.mode === "new-ttl") return root.tr("temp.title")
              if (root.mode === "delete") return root.tr("delete.title", root.deleteProject.name) + "  ›  " + root.deleteText + "▏"
              if (root.mode === "root") return root.tr("root.title")
              if (root.mode === "agent") return root.tr("agents.title", root.agentProject ? root.agentProject.name : "")
              if (root.mode === "help") return root.helpFilter ? root.helpFilter + "▏" : "▏" + root.tr("help.title")
              if (root.mode === "github") return root.githubFilter ? root.githubFilter + "▏" : "▏" + root.tr("github.title")
              if (root.mode === "ttl") return root.tr("temp.title")
              if (root.mode === "account") return root.tr(root.accountsError && root.accountsError !== "missing" ? "accounts.failed" : "accounts.title")
              return root.filterText || root.tr("placeholder")
            }
            color: root.foreground
            opacity: ((root.mode === "nav" || root.mode === "search") && !root.filterText) || (root.mode === "new" && !root.templateFilter) || (root.mode === "github" && !root.githubFilter) || (root.mode === "help" && !root.helpFilter) ? 0.58 : 1
            font.family: root.fontFamily
            font.pixelSize: root.px(Style.font.heading)
            elide: Text.ElideLeft
          }

          Text {
            id: counter
            textFormat: Text.PlainText
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: (root.mode === "nav" || root.mode === "search" || (root.mode === "github" && root.githubLoaded && root.githubLogin !== "")) && root.look.showCounter !== false
            text: {
              if (root.mode !== "github") return root.filtered.length + "/" + root.projects.length
              var count = root.githubRows.length + "/" + root.githubRepos.length
              if (root.githubOwners.length > 1) count = "‹ " + root.ownerLabel(root.githubOwner) + " ›  " + count
              return root.githubError ? root.tr("github.offline") + "  ·  " + count : count
            }
            color: root.foreground
            opacity: 0.45
            font.family: root.fontFamily
            font.pixelSize: root.px(Style.font.body)
          }
        }

        Item {
          width: parent.width
          height: root.listHeight

          ListView {
            id: resultList
            anchors.fill: parent
            model: root.rows
            clip: true
            spacing: root.rowSpacing
            boundsBehavior: Flickable.StopAtBounds

            delegate: BorderSurface {
              id: row
              required property int index
              required property var modelData

              readonly property bool hasCursor: row.index === root.currentIndex
              readonly property string detail: {
                if (root.mode === "ide") return row.modelData.isDefault ? root.tr("ide.default") : row.modelData.cmd
                if (root.picking) return row.modelData.detail || ""
                return root.projectDetail(row.modelData)
              }

              width: ListView.view.width
              height: root.rowHeight
              radius: root.cornerRadius
              color: row.hasCursor ? root.selectedBackground : "transparent"
              borderSpec: row.hasCursor ? root.selectedBorderSpec : Border.none()

              Text {
                id: iconText
                textFormat: Text.PlainText
                visible: root.showIcons
                text: row.modelData.glyph || ""
                color: row.hasCursor ? root.selectedText : root.foreground
                font.family: row.modelData.glyphFont || root.fontFamily
                font.pixelSize: root.px(Style.font.display)
                width: root.showIcons ? Style.space(40) : 0
                horizontalAlignment: Text.AlignHCenter
                anchors.left: parent.left
                anchors.leftMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
              }

              Column {
                anchors.left: iconText.right
                anchors.leftMargin: Style.space(8)
                anchors.right: trail.left
                anchors.rightMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(3)

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  text: row.modelData.name
                  color: row.hasCursor ? root.selectedText : root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: root.px(Style.font.heading)
                  font.weight: Font.Medium
                  elide: Text.ElideRight
                }

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  visible: text !== ""
                  text: row.detail
                  color: root.foreground
                  opacity: 0.52
                  font.family: root.fontFamily
                  font.pixelSize: root.px(Style.font.bodySmall)
                  elide: Text.ElideRight
                }
              }

              Text {
                id: trail
                textFormat: Text.PlainText
                anchors.right: parent.right
                anchors.rightMargin: Style.space(12)
                anchors.verticalCenter: parent.verticalCenter
                text: {
                  if (root.mode === "help") return row.modelData.keys || ""
                  if (root.numbered) return row.index < 9 ? String(row.index + 1) : ""
                  if (root.mode === "github" || root.mode === "account") return row.modelData.mark || ""
                  if (root.picking) return ""
                  var marks = root.gitMarks(row.modelData.path)
                  if (!root.pinned[row.modelData.path]) return marks
                  return (marks ? marks + "  " : "") + String.fromCodePoint(0xF0403)
                }
                color: root.foreground
                opacity: root.mode === "help" ? 0.85 : 0.45
                font.family: root.fontFamily
                font.pixelSize: root.px(Style.font.body)
              }

              MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: function(mouse) { root.pointerMoved(row, mouse, row.index) }
                onClicked: root.activate(row.index)
              }
            }
          }

          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            visible: root.rows.length === 0
            text: {
              if (root.mode === "ide") return root.tr("ide.none")
              if (root.mode === "agent") return root.tr("agents.none")
              if (root.mode === "delete") {
                if (root.deleteError) return root.deleteError
                return root.tr(root.payload.trash === false ? "delete.hint" : "delete.hintTrash", root.deleteProject.name)
              }
              if (root.mode === "new-name") {
                if (root.newError) return root.newError
                return root.newName ? root.shortPath(root.newPath) : root.tr("new.nameHint")
              }
              if (root.mode === "new") return root.templates.length ? root.tr("empty", root.templateFilter) : root.tr("new.none")
              if (root.mode === "help") return root.tr("empty", root.helpFilter)
              if (root.mode === "account") {
                if (root.accountsError === "missing") return root.tr("github.missing")
                return root.tr(root.accountsLoaded ? "accounts.none" : "accounts.loading")
              }
              if (root.mode === "github") {
                if (root.githubRepos.length && root.githubFilter) return root.tr("empty", root.githubFilter)
                if (root.githubRepos.length) return root.tr("github.none")
                if (root.githubError) return root.tr("github." + root.githubError)
                return root.tr(root.githubLoaded ? "github.none" : "github.loading")
              }
              return root.tr("empty", root.filterText)
            }
            color: root.foreground
            opacity: (root.mode === "new-name" && root.newError) || (root.mode === "delete" && root.deleteError) ? 1 : 0.7
            font.family: root.fontFamily
            font.pixelSize: root.px(Style.font.title)
          }
        }

        Rectangle {
          visible: root.showFooter
          width: parent.width
          height: Style.spacing.hairline
          color: Util.alpha(root.foreground, 0.2)
        }

        // Footer with the shortcuts available in the current mode.
        Item {
          id: footer
          visible: root.showFooter
          width: parent.width
          height: root.footerHeight

          Grid {
            id: hintGrid
            anchors.centerIn: parent
            columns: root.footerColumns
            columnSpacing: root.hintGap
            // A config that asks for more columns than fit shrinks, never spills.
            scale: Math.min(1, footer.width / Math.max(1, implicitWidth))

            Repeater {
              model: root.footerHints

              delegate: Item {
                id: hint
                required property var modelData
                width: hintContent.implicitWidth
                height: root.footerRowHeight

                Row {
                  id: hintContent
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(6)

                  Rectangle {
                    width: Math.max(Style.space(20), keyText.implicitWidth + Style.space(10))
                    height: Style.space(20)
                    radius: Math.min(root.cornerRadius, Style.space(4))
                    color: Util.alpha(root.foreground, 0.1)
                    border.color: Util.alpha(root.foreground, 0.22)
                    border.width: Style.spacing.hairline
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                      id: keyText
                      textFormat: Text.PlainText
                      anchors.centerIn: parent
                      text: hint.modelData[0]
                      color: root.selectedText
                      font.family: root.fontFamily
                      font.pixelSize: root.px(Style.font.bodySmall)
                      font.weight: Font.Bold
                    }
                  }

                  Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: hint.modelData[1]
                    color: root.foreground
                    opacity: 0.62
                    font.family: root.fontFamily
                    font.pixelSize: root.px(Style.font.bodySmall)
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}

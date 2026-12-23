# Turns the shipped defaults, the user's config and the language catalogs into
# what the launcher runs on. Called by bin/oma-project as:
#
#   jq -n -r --slurpfile d defaults.json --slurpfile t techs.json --slurpfile tpl templates.json \
#     --argjson user '<config>' --arg envlang es_MX.UTF-8 -f resolve.jq i18n/*.json
#
# The first output line is the resolved config as JSON. The lines after it are
# the same data flattened for bash, one record per line, fields split by U+001F.

def hex: ascii_downcase | explode
  | reduce .[] as $c (0; . * 16 + (if $c >= 97 then $c - 87 else $c - 48 end));

# An icon is a glyph or its Nerd Font code point: "f0708", "U+F0708", "0xf0708".
def glyph:
  if type != "string" then ""
  elif test("^(u\\+|0x)?[0-9a-f]{4,6}$"; "i") then [sub("^(u\\+|0x)"; ""; "i") | hex] | implode
  else . end;

def arr: if . == null then [] elif type == "array" then . else [.] end;
def clean: tostring | gsub("[\n\r\u001e\u001f]"; " ");
def list: map(clean) | join("\u001e");
def row: join("\u001f");
# How long a temporary project lasts: "90m", "24h", "3d", "1w".
def ttl_ok: type == "string" and test("^[0-9]{1,6}[mhdw]$") and (test("^0+[mhdw]$") | not);

(reduce inputs as $c ({};
  (input_filename | split("/") | last | rtrimstr(".json")) as $code
  | .[$code] = ((.[$code] // {}) + $c))) as $catalogs
| ($d[0] * $user) as $cfg

| (if ($cfg.language // "auto") == "auto" then $envlang else $cfg.language end
   | tostring | split(".")[0] | split("@")[0] | gsub("_"; "-")) as $full
| ($full | split("-")[0] | ascii_downcase) as $base
| (if $catalogs[$full] then $full elif $catalogs[$base] then $base else "en" end) as $lang
| (($catalogs.en // {}) + ($catalogs[$base] // {}) + ($catalogs[$full] // {}) + ($cfg.strings // {})) as $strings

| ($cfg.icons // {}) as $icons
| [ (($cfg.technologies | arr) + $t[0].rules)[]
    | select(type == "object" and (.name | type) == "string")
    | { name,
        icon: (($icons[.name] // .icon) | glyph),
        files: (.files | arr | map(tostring)),
        contains: (.contains // "" | tostring),
        in: (.in | arr | map(tostring)),
        open: (.open // "" | tostring) }
    | select((.files | length) > 0 or (.contains != "" and (.in | length) > 0)) ] as $rules
| ($t[0].fallbacks | with_entries(
    (if .value.nameKey then $strings[.value.nameKey] // .value.name else .value.name end) as $name
    | .value = { name: $name, icon: (($icons[$name] // .value.icon) | glyph) })) as $fallbacks
| [ $cfg.ides | to_entries[] | select(.value | type == "object")
    | { cmd: .key, name: (.value.name // .key), icon: (.value.icon | glyph), tui: (.value.tui == true) } ] as $ides
| [ $cfg.agents | to_entries[] | select(.value | type == "object")
    | { cmd: .key, name: (.value.name // .key), icon: (.value.icon | glyph),
        font: (.value.font // "" | tostring), command: (.value.command // "" | tostring) } ] as $agents
| [ $cfg.actions | to_entries[] | select((.value | type) == "object" and .value.enabled != false)
    | { id: .key,
        keys: (.value.key | arr | map(tostring)),
        label: (.value.label // "" | tostring),
        command: (.value.command // "" | tostring),
        terminal: (.value.terminal == true),
        target: (if .value.target == "root" then "root" else "project" end),
        footer: (.value.footer != false) } ] as $actions

# Text in a template may be a catalog key ("ask.packageManager") or plain text.
| def loc: tostring | ($strings[.] // .);
  def option:
    if type == "object" then
      { label: (.label // .value // "" | loc), value: (.value // .label // "" | tostring), requires: (.requires | arr | map(tostring)) }
    else { label: loc, value: tostring, requires: [] } end;
  [ (($tpl[0].templates // {}) * ($cfg.templates // {})) | to_entries[]
    | select((.value | type) == "object" and .value.enabled != false)
    | select((.value.command // "") != "" or (.value.skeleton // "") != "")
    | { id: .key,
        name: (.value.name // .key | loc),
        icon: (.value.icon | glyph),
        group: (.value.group // "" | loc),
        askName: (.value.askName != false),
        requires: (.value.requires | arr | map(tostring)),
        skeleton: (.value.skeleton // "" | tostring),
        command: (.value.command // "" | tostring),
        terminal: (.value.terminal == true),
        then: (.value.then // "" | tostring),
        git: (if .value.git == null then $cfg.newProject.git != false else .value.git == true end),
        # An answer reaches the command as a variable named after its id, so
        # ids are lowercase-first: they cannot shadow PATH, HOME or OMA_*.
        ask: [ .value.ask | arr | .[]
               | select(type == "object" and (.id | type) == "string" and (.id | test("^[a-z][A-Za-z0-9_]*$")))
               | { id, label: (.label // .id | loc), options: [.options | arr | .[] | option] } ] } ] as $templates

| { lang: $lang,
    strings: $strings,
    appearance: $cfg.appearance,
    keys: $cfg.keys,
    actions: $actions,
    ides: $ides,
    agents: $agents,
    openers: ($rules | map(select(.open != "") | { key: .name, value: .open }) | from_entries),
    templates: $templates,
    projectDirs: ($cfg.projectDirs | arr),
    newDir: ($cfg.newProject.dir // "" | tostring),
    trash: ($cfg.trash != false),
    temp: { ttl: (if ($cfg.tempProject.ttl | ttl_ok) then $cfg.tempProject.ttl else "24h" end),
            options: [$cfg.tempProject.options | arr | .[] | select(ttl_ok)],
            ask: ($cfg.tempProject.ask != false) },
    git: { status: ($cfg.git.status != false),
           fetch: ($cfg.git.status != false and $cfg.git.fetch != false),
           fetchEvery: ($cfg.git.fetchEvery | if type == "number" and . >= 0 then floor else 5 end) },
    github: { switchAuthor: ($cfg.github.switchAuthor != false),
              authorsFile: ($cfg.github.authorsFile | if type == "string" and . != "" then . else "~/.config/oma-project/authors.conf" end) },
    startMode: (if $cfg.startMode == "shortcuts" then "shortcuts" else "search" end),
    shortcutModifier: ($cfg.shortcutModifier // "" | tostring),
    launchKey: ($cfg.launchKey // "" | tostring) } as $resolved

| ($resolved | tojson),
  ($resolved.projectDirs[] | ["D", clean] | row),
  ($cfg.ignore | arr | .[] | ["X", clean] | row),
  ($rules[] | ["R", (.icon | clean), (.name | clean), (.files | list), (.contains | clean), (.in | list)] | row),
  ($fallbacks | to_entries[] | ["F", .key, (.value.icon | clean), (.value.name | clean)] | row),
  ($ides[] | ["I", (.cmd | clean), (.name | clean), (.icon | clean)] | row),
  ($agents[] | ["G", (.cmd | clean), (.name | clean), (.icon | clean), (.font | clean)] | row),
  (["K", ($resolved.launchKey | clean)] | row),
  (["N", ($resolved.newDir | clean)] | row),
  (["T", $resolved.temp.ttl] | row),
  (["Q", ([$templates[] | .requires[], .ask[].options[].requires[]] | unique | list)] | row)

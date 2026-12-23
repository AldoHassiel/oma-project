#!/bin/bash
# Checks the search of the lists and the recognition of repository addresses
# (lib/search.js), with the real shortcut texts. Needs node.
#
#   tests/search.sh
command -v node >/dev/null || { echo "skipped: node is not installed"; exit 0; }
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
node - <<'JS'
const fs = require("fs"), vm = require("vm")
const S = vm.createContext({})
vm.runInContext(fs.readFileSync("lib/search.js", "utf8"), S)
let failures = 0
function check(name, expected, actual) {
  const ok = JSON.stringify(expected) === JSON.stringify(actual)
  console.log((ok ? "ok    " : "FAIL  ") + name)
  if (!ok) { failures++; console.log("        expected: " + JSON.stringify(expected) + "\n        actual:   " + JSON.stringify(actual)) }
}
const projects = ["blog", "chat-server", "Dashboard", "data-pipeline", "mi-api", "Gestión de tareas", "oma-project"]
const find = q => S.rank(q, projects, p => ({ name: p, extra: p === "blog" ? "Astro" : "Python" }), true)
check("nothing typed is the whole list", projects, find(" "))
check("spaces for dashes", ["mi-api"], find("mi api"))
check("no separator at all", ["mi-api"], find("miapi"))
check("accents are optional", ["Gestión de tareas"], find("gestion"))
check("accents too many", ["Dashboard"], find("dáshboard"))
check("a letter missing", ["Dashboard"], find("dashbord"))
check("two letters swapped", ["chat-server"], find("chta"))
check("words in any order", ["chat-server"], find("server chat"))
check("split where it should not be", ["Dashboard"], find("dash board"))
check("letters in order", ["Dashboard"], find("dshb"))
check("by technology", ["blog"], find("astro"))
check("prefixes come first", "data-pipeline", find("da").filter(p => p !== "Dashboard")[0])
check("nonsense finds nothing", [], find("zzzz"))

for (const lang of ["es", "en"]) {
  const T = JSON.parse(fs.readFileSync(`i18n/${lang}.json`))
  const ids = Object.keys(T).filter(k => k.startsWith("find.")).map(k => k.slice(5))
  const help = q => S.rank(q, ids, id => ({ name: T["help." + id], extra: id + " " + T["find." + id] }), false)
  const first = lang === "es"
    ? { papelera: "delete", "elimnar": "delete", "borrando un proyecto": "delete", "quiero eliminar esto": "delete", configurar: "config",
        "bajar cambios": "pull", "traer cambios": "pull", "subir cambios": "push", pushear: "push", organizacion: "github", "cambiar de cuenta": "accounts", terminl: "terminal" }
    : { trash: "delete", delte: "delete", "bring changes": "pull", upload: "push", "switch account": "accounts", setings: "config" }
  for (const q in first) check(`${lang}: "${q}"`, first[q], help(q)[0])
  check(`${lang}: every shortcut has its description`, [], ids.filter(id => !T["help." + id]))
}
check("short words only match where a word starts", 0, S.score("ia", "Editar los ajustes", "preferencias", false))

const repo = t => { const r = S.repository(t); return r && [r.name, r.repo, r.url] }
for (const u of ["https://github.com/Octo/hello", "https://github.com/Octo/hello.git", "github.com/Octo/hello/", "git@github.com:Octo/hello.git",
  "https://www.github.com/Octo/hello/tree/main/src?tab=readme#top", " ssh://git@github.com/Octo/hello.git "])
  check("GitHub address: " + u, ["hello", "Octo/hello", true], repo(u))
check("owner/name", ["hello", "Octo/hello", false], repo("Octo/hello"))
check("another host", ["cool", "", true], repo("https://gitlab.com/group/sub/cool/-/tree/main"))
check("another host by ssh", ["cool", "", true], repo("git@codeberg.org:me/cool.git"))
for (const u of ["hello", "a b/c", "https://github.com/Octo", "ext::sh -c x", "--upload-pack=x", "https://x.com/", "file:///etc", "a/.."])
  check("not a repository: " + u, null, repo(u))
console.log(failures ? `\n${failures} failed` : "\nall passed")
process.exit(failures ? 1 : 0)
JS

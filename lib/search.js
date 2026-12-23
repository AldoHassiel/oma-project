// How the launcher's lists are searched, and how the address of a repository is
// recognised. Plain functions, so that tests/search.sh can run them in node.

// Lowercase and without accents, so "min" finds "Mínimo".
function fold(text) {
  return String(text || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
}

// Only letters and digits: "mi api", "mi-api" and "miapi" are the same.
function squash(text) {
  return fold(text).replace(/[^\p{L}\p{N}]+/gu, "")
}

function wordsOf(text) {
  return fold(text).split(/[^\p{L}\p{N}]+/u).filter(function(w) { return w !== "" })
}

// Words that say nothing about what is searched, in the languages shipped.
var fillers = ["a", "al", "an", "con", "de", "del", "el", "en", "la", "las", "lo", "los", "mi", "mis",
  "my", "of", "para", "por", "the", "to", "un", "una", "with", "y"]

// Typing mistakes between a word and the start of another: letters missing,
// extra, changed, or two swapped.
function distanceToPrefix(word, other) {
  var before = null, row = [], i, j
  for (j = 0; j <= other.length; j++) row.push(j)
  for (i = 1; i <= word.length; i++) {
    var next = [i]
    for (j = 1; j <= other.length; j++) {
      var cost = word[i - 1] === other[j - 1] ? 0 : 1
      var best = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + cost)
      if (before && j > 1 && word[i - 1] === other[j - 2] && word[i - 2] === other[j - 1])
        best = Math.min(best, before[j - 2] + 1)
      next.push(best)
    }
    before = row
    row = next
  }
  return Math.min.apply(null, row)
}

// 2: the word is there; 1: a misspelling or another form of it is; 0: neither.
function wordMatch(word, others) {
  var near = 0
  var allowed = word.length >= 8 ? 2 : word.length >= 4 ? 1 : 0
  for (var i = 0; i < others.length; i++) {
    var other = others[i]
    if (other.startsWith(word) || (word.length >= 4 && other.indexOf(word) >= 0)) return 2
    if (near || !allowed || other.length < 3) continue
    // "borrando" and "borrar": most of the word is the same start.
    var same = 0
    while (same < word.length && same < other.length && word[same] === other[same]) same++
    if (word.length >= 5 && same >= Math.max(4, Math.ceil(word.length * 0.6))) near = 1
    // The first letter is rarely the wrong one; asking for it keeps noise out.
    else if ((word[0] === other[0] || word[0] === other[1]) && distanceToPrefix(word, other) <= allowed) near = 1
  }
  return near
}

function isSubsequence(query, text) {
  var i = 0
  for (var j = 0; j < text.length && i < query.length; j++)
    if (text[j] === query[i]) i++
  return i === query.length
}

// How well a query fits something with a name and other text: 0 is not at all.
// "loose" also takes the name's letters in order ("dsh" for "dashboard") and
// any part of it, which suits names but not whole sentences.
function score(query, name, extra, loose) {
  var q = squash(query)
  if (!q) return 0
  var n = squash(name)
  if (n === q) return 7
  if (n.startsWith(q)) return 6
  if ((loose || q.length >= 4) && n.indexOf(q) >= 0) return 5

  var words = wordsOf(query)
  var telling = words.filter(function(w) { return fillers.indexOf(w) < 0 })
  if (telling.length) words = telling
  var nameWords = wordsOf(name)
  var allWords = nameWords.concat(wordsOf(extra))
  var inName = 2, inAll = 2
  for (var i = 0; i < words.length; i++) {
    inName = Math.min(inName, wordMatch(words[i], nameWords))
    inAll = Math.min(inAll, wordMatch(words[i], allWords))
  }
  if (inName === 2) return 4
  if (inAll === 2) return 3
  if (inAll === 1) return 2
  // Words split or joined where they should not be ("dash bord").
  if (q.length >= 5 && wordMatch(q, [n])) return 2
  return loose && isSubsequence(q, n) ? 1 : 0
}

// Between sentences that fit the same, the one that says more of the query in
// its own words, and then the shorter one, is the likelier. Always under 1.
function closeness(query, name) {
  var words = wordsOf(query), nameWords = wordsOf(name)
  var hits = words.filter(function(w) { return wordMatch(w, nameWords) }).length
  return 0.6 * hits / words.length + 0.3 / (nameWords.length + 1)
}

// rank(query, items, text, loose): the items that fit, best first, in their own
// order when they fit the same. text(item) is { name, extra }.
function rank(query, items, text, loose) {
  if (!squash(query)) return String(query || "").trim() ? [] : items
  var found = []
  items.forEach(function(item, order) {
    var t = text(item)
    var s = score(query, t.name, t.extra, loose)
    if (s && !loose) s += closeness(query, t.name)
    if (s) found.push({ item: item, score: s, order: order })
  })
  // A sentence with a word that fits nothing: go by the ones that do.
  if (!found.length && !loose) {
    var words = wordsOf(query).filter(function(w) { return w.length > 2 && fillers.indexOf(w) < 0 })
    if (words.length > 1) items.forEach(function(item, order) {
      var t = text(item)
      var all = wordsOf(t.name).concat(wordsOf(t.extra))
      var hits = words.reduce(function(sum, w) { return sum + (wordMatch(w, all) ? w.length : 0) }, 0)
      if (hits) found.push({ item: item, score: hits, order: order })
    })
    var most = found.reduce(function(m, f) { return Math.max(m, f.score) }, 0)
    found = found.filter(function(f) { return f.score === most })
  }
  // Near misses only count when nothing fits as typed.
  var best = found.reduce(function(m, f) { return Math.max(m, f.score) }, 0)
  if (best >= 3) found = found.filter(function(f) { return f.score >= 3 || (loose && f.score === 1) })
  found.sort(function(a, b) { return b.score - a.score || a.order - b.order })
  return found.map(function(f) { return f.item })
}

// The repository a text points to, or null: { name, repo, url }. "repo" is its
// owner/name when it is on GitHub, and "url" says whether an address was given
// and not just "owner/name". `clone_source` in bin/oma-project reads the same.
function repository(text) {
  var t = String(text || "").trim()
  var m = /^([A-Za-z0-9][A-Za-z0-9_-]*)\/([A-Za-z0-9._-]+)$/.exec(t)
  var url = !m
  if (!m) m = /^(?:(?:https?|ssh|git):\/\/)?(?:[^\/@\s]+@)?(?:www\.)?github\.com[:\/]+([A-Za-z0-9][A-Za-z0-9_-]*)\/([A-Za-z0-9._-]+)(?:[\/?#]\S*)?$/.exec(t)
  var name, repo = ""
  if (m) {
    name = m[2].replace(/\.git$/, "")
    repo = m[1] + "/" + name
  } else {
    var plain = t.replace(/[?#].*$/, "").replace(/\/-\/.*$/, "").replace(/\/+$/, "")
    if (/(^|[\/@.])github\.com[:\/]/i.test(plain)) return null
    if (!/^(https?|ssh|git):\/\/[^\/\s]+\/\S+$/.test(plain) && !/^[A-Za-z0-9_][A-Za-z0-9._-]*@[A-Za-z0-9.-]+:\S+$/.test(plain)) return null
    name = plain.split(/[\/:]/).pop().replace(/\.git$/, "")
  }
  if (!/^[A-Za-z0-9_.][A-Za-z0-9._-]*$/.test(name) || name === "." || name === "..") return null
  return { name: name, repo: repo, url: url }
}

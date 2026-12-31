#!/usr/bin/env bash
# ============================================================================
# check-doc-paths — a path a document names is a path the repository holds
# ----------------------------------------------------------------------------
# fse-core's VALIDATE gate has said since its first session that "all internal
# links and file paths in the changed documents resolve". For as long as that
# was a sentence, a session read it and reported on it. This is the check.
#
# It exists because the sentence was not holding. When this guard was written
# the changelog's five newest version headings pointed at nothing, and nothing
# had said so — that particular defect is read by check-version-event.sh, which
# knows what a changelog is; the general one is read here.
#
# Two rules, over every Markdown document git tracks:
#
#   LINKS   A link, an image, or a link definition whose target is a path —
#           not a URL, not a bare #fragment — resolves to a tracked file or to
#           a directory that holds one. Checked in every document. A link is
#           followed by a reader whatever the age of the page it sits on.
#
#   PATHS   A path written in a code span that begins at one of the
#           repository's own top-level directories resolves the same way, or
#           names a path the repository deliberately ignores. Checked in every
#           document that describes this tree as it stands.
#
# Three kinds of text do not describe this tree as it stands, and the PATHS rule
# is not applied to them. The LINKS rule is: a link is followed wherever it is.
#
#   a record         says what was true when it was written: a changelog, a
#                    session history, a filed notification. Passed as --record.
#   a carried        was written somewhere else and brought in whole: the guards'
#   document         own documentation, in a project that adopted them. It
#                    describes the tree it came from. Passed as --carried.
#   the methodology  describes a project in general, and is the same text in
#   block            every project. A project that follows its conventions would
#                    otherwise fail on the block's own examples, in text it may
#                    not edit. Recognised by its opening and closing markers.
#
# Which documents are records or carried is not decided here — each is passed on
# the gate roster, where it is reviewed with the roster.
#
# Fails when:
#   - a link's target is not a tracked path, or climbs out of the repository
#   - a link has no target at all
#   - a code-span path under a top-level directory is neither tracked nor ignored
#   - a code fence is opened and never closed — nothing after it was read
#   - a methodology block is opened and never closed — no path after it was read
#   - a --record or a --carried names nothing the repository tracks
#
# Blind spot (USO 14 clause 4). This guard reads two spellings of a path:
#   - [B1] a path written as running text, in a table cell without a code span,
#     or in a tree diagram. Only links and code spans are read.
#   - [B2] a code-span path holding a pattern or a placeholder — a `*`, a `<`, a
#     `{`, a `$`, an ellipsis. It names a family of paths or a slot to fill, and
#     is not resolved.
#   - [B3] a code-span path that does not begin at a top-level directory: a bare
#     file name, or a path written relative to somewhere else. The top-level
#     directory is how a path is told from any other word with a slash in it.
#   - [B4] the fragment. `file.md#heading` is checked for the file and not for
#     the heading, and a bare `#heading` is not checked at all.
#   - [B5] a URL. Nothing is fetched; a link to a host that does not exist
#     passes.
#   - [B6] anything inside a code fence. A fenced block is an example, and is
#     skipped whole.
#   - [B7] a code-span path in a document passed as --record.
#   - [B8] a document that is not named *.md. A broken link in a text file is
#     not read.
#   - [B9] a link written as HTML — an href or a src attribute.
#   - [B10] what the target is. A link that resolves to the wrong file resolves.
#   - [B11] a code-span path in a document passed as --carried.
#   - [B12] a code-span path inside the methodology block, in any document.
#
# Usage:  check-doc-paths.sh [--root DIR] [--record PATH]... [--carried PATH]...
#         --record PATH    a tracked file, or a directory given with a trailing
#                          slash; its code-span paths are not read
#         --carried PATH   the same, for documents brought in from elsewhere
# Exit:   0 every path resolves | 1 finding(s) | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ROOT=""; RECORDS=""; CARRIED=""
REC_RE='^[A-Za-z0-9._/-]+$'
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)   ROOT="${2:-}"; shift 2 ;;
    --record) r="${2:-}"
              [[ "$r" =~ $REC_RE ]] || { echo "doc-paths: --record takes a repository path, not '$r'" >&2; exit 2; }
              RECORDS="$RECORDS${RECORDS:+:}$r"; shift 2 ;;
    --carried) r="${2:-}"
              [[ "$r" =~ $REC_RE ]] || { echo "doc-paths: --carried takes a repository path, not '$r'" >&2; exit 2; }
              CARRIED="$CARRIED${CARRIED:+:}$r"; shift 2 ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "doc-paths: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "doc-paths: not inside a git repository" >&2; exit 2; }
fi
cd "$ROOT" 2>/dev/null || { echo "doc-paths: cannot enter $ROOT" >&2; exit 2; }
git rev-parse --git-dir >/dev/null 2>&1 || { echo "doc-paths: $ROOT is not a git repository — nothing to enumerate" >&2; exit 2; }

LIST="$(git -c core.quotepath=false ls-files 2>/dev/null)" || { echo "doc-paths: git could not list the tracked files" >&2; exit 2; }
[[ -n "$LIST" ]] || { echo "doc-paths: nothing is tracked — refusing to report green" >&2; exit 2; }

OUT="$(printf '%s\n' "$LIST" | awk -v records="$RECORDS" -v carried="$CARRIED" '
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function runlen(s, ch,    n) { n = 0; while (substr(s, n + 1, 1) == ch) n++; return n }

# a/b/../c  ->  a/c ; "\001" when the path climbs out of the root
function norm(p,    n, i, seg, out, depth, parts) {
  n = split(p, parts, "/"); depth = 0
  for (i = 1; i <= n; i++) {
    seg = parts[i]
    if (seg == "" || seg == ".") continue
    if (seg == "..") { if (depth == 0) return "\001"; depth--; continue }
    stack[++depth] = seg
  }
  out = ""
  for (i = 1; i <= depth; i++) out = out (i > 1 ? "/" : "") stack[i]
  return out
}
function exists(p) { return p == "" || (p in tracked) || (p in dirs) }

function isrecord(file,    i, r) {
  for (i = 1; i <= nrec; i++) {
    r = rec[i]
    if (substr(r, length(r), 1) == "/") { if (index(file, r) == 1) return 1 }
    else if (file == r) return 1
  }
  return 0
}
function iscarried(file,    i, r) {
  for (i = 1; i <= ncar; i++) {
    r = car[i]
    if (substr(r, length(r), 1) == "/") { if (index(file, r) == 1) return 1 }
    else if (file == r) return 1
  }
  return 0
}

function haspattern(p,    i, chars) {
  chars = "*?[]{}<>$|\\"
  for (i = 1; i <= length(chars); i++) if (index(p, substr(chars, i, 1))) return 1
  return (index(p, "...") > 0 || index(p, "…") > 0)
}

function link(file, dir, ln, target,    t, h, q, r) {
  nlinks++
  t = trim(target)
  if (substr(t, 1, 1) == "<" && substr(t, length(t), 1) == ">") t = substr(t, 2, length(t) - 2)
  if (t == "") { print "F\t" file ":" ln "\ta link with no target"; return }
  if (substr(t, 1, 1) == "#") { nfrag++; return }
  if (t ~ /^[A-Za-z][A-Za-z0-9+.-]*:/ || substr(t, 1, 2) == "//") { nurl++; return }
  h = index(t, "#"); if (h) t = substr(t, 1, h - 1)
  q = index(t, "?"); if (q) t = substr(t, 1, q - 1)
  gsub(/%20/, " ", t)
  if (substr(t, 1, 1) == "/") r = norm(substr(t, 2))
  else r = norm((dir == "" ? "" : dir "/") t)
  if (r == "\001") { print "F\t" file ":" ln "\tlinks to " target ", which climbs out of the repository"; return }
  if (!exists(r)) print "F\t" file ":" ln "\tlinks to " target " — " r " is not a tracked path"
}

function links(file, dir, ln, text,    t, e, rest, p, c, i, depth, target) {
  t = text; sub(/^ ? ? ?/, "", t)
  if (substr(t, 1, 1) == "[" && substr(t, 2, 1) != "^") {          # [label]: target
    e = index(t, "]:")
    if (e > 2 && index(substr(t, 2, e - 2), "[") == 0) {
      rest = trim(substr(t, e + 2))
      if (rest != "") { split(rest, p, /[ \t]+/); link(file, dir, ln, p[1]) }
    }
  }
  rest = text
  while ((i = index(rest, "](")) > 0) {
    rest = substr(rest, i + 2)
    target = ""; depth = 0
    if (substr(rest, 1, 1) == "<") {
      e = index(rest, ">")
      if (e) { target = substr(rest, 1, e); rest = substr(rest, e + 1) }
    } else {
      for (i = 1; i <= length(rest); i++) {
        c = substr(rest, i, 1)
        if (c == "(") depth++
        else if (c == ")") { if (depth == 0) break; depth-- }
        else if (c == " " || c == "\t") break
      }
      target = substr(rest, 1, i - 1); rest = substr(rest, i)
    }
    link(file, dir, ln, target)
  }
}

function spanpaths(file, ln, span,    n, k, tok, p, s1, first, r) {
  n = split(span, tok, /[ \t]+/)
  for (k = 1; k <= n; k++) {
    p = tok[k]
    sub(/^["\047(]+/, "", p); sub(/["\047),.;:]+$/, "", p)
    sub(/^\.\//, "", p)
    sub(/#.*$/, "", p)
    sub(/:[0-9]+$/, "", p); sub(/:[0-9]+-[0-9]+$/, "", p)
    sub(/\/+$/, "", p)
    s1 = index(p, "/")
    first = (s1 > 1) ? substr(p, 1, s1 - 1) : p
    if (!(first in top)) continue
    if (haspattern(p)) { npattern++; continue }
    npaths++
    r = norm(p)
    if (r == "\001") { print "F\t" file ":" ln "\tnames " p ", which climbs out of the repository"; continue }
    if (!exists(r)) print "C\t" file ":" ln "\t" r
  }
}

function scanline(file, dir, ln, line, isrec,    text, i, L, c, run, j, r2, close_at) {
  text = ""; i = 1; L = length(line)
  while (i <= L) {
    c = substr(line, i, 1)
    if (c != "`") { j = index(substr(line, i), "`"); if (!j) { text = text substr(line, i); break }
                    text = text substr(line, i, j - 1); i += j - 1; continue }
    run = runlen(substr(line, i), "`")
    j = i + run; close_at = 0
    while (j <= L) {
      if (substr(line, j, 1) == "`") {
        r2 = runlen(substr(line, j), "`")
        if (r2 == run) { close_at = j; break }
        j += r2
      } else j++
    }
    if (!close_at) { text = text substr(line, i, run); i += run; continue }
    if (!isrec) spanpaths(file, ln, substr(line, i + run, close_at - i - run))
    text = text " "
    i = close_at + run
  }
  links(file, dir, ln, text)
}

function scan(file,    line, ln, infence, fch, flen, fline, t, nopaths, dir, got, n, inblock, bline) {
  nopaths = 0
  if (isrecord(file)) { nrecdocs++; nopaths = 1 }
  if (iscarried(file)) { ncardocs++; nopaths = 1 }
  dir = file; if (!sub(/\/[^\/]*$/, "", dir)) dir = ""
  ln = 0; infence = 0; inblock = 0
  while ((got = (getline line < file)) > 0) {
    ln++
    sub(/\r$/, "", line)
    t = line; sub(/^ ? ? ?/, "", t)
    if (!infence) {
      if (substr(t, 1, 3) == "```" || substr(t, 1, 3) == "~~~") {
        fch = substr(t, 1, 1); flen = runlen(t, fch); infence = 1; fline = ln; continue
      }
      # The methodology block: the same text in every project, describing none.
      if (substr(t, 1, 14) == "<!-- FSE START") { inblock = 1; bline = ln; nblocks++ }
      else if (substr(t, 1, 12) == "<!-- FSE END") inblock = 0
    } else {
      n = runlen(t, fch)
      if (n >= flen && trim(substr(t, n + 1)) == "") infence = 0
      continue
    }
    scanline(file, dir, ln, line, (nopaths || inblock))
  }
  close(file)
  if (got < 0) { print "U\t" file; return }
  if (infence) print "F\t" file ":" fline "\ta code fence opened here is never closed — nothing after it was read"
  if (inblock) print "F\t" file ":" bline "\ta methodology block opened here is never closed — no code-span path after it was read"
  ndocs++
}

BEGIN {
  nrec = split(records, rec, ":"); if (records == "") nrec = 0
  ncar = split(carried, car, ":"); if (carried == "") ncar = 0
}
{
  path = $0
  if (path == "") next
  if (substr(path, 1, 1) == "\"") { nquoted++; if (path ~ /\.[mM][dD]"$/) print "U\t" path; next }
  tracked[path] = 1
  n = split(path, seg, "/"); pre = ""
  for (i = 1; i < n; i++) { pre = pre (i > 1 ? "/" : "") seg[i]; dirs[pre] = 1 }
  if (n > 1) top[seg[1]] = 1
  if (path ~ /\.[mM][dD]$/) doc[++nd] = path
}
END {
  for (i = 1; i <= nrec; i++) {
    r = rec[i]; ok = 0
    if (substr(r, length(r), 1) == "/") { if (substr(r, 1, length(r) - 1) in dirs) ok = 1 }
    else if (r in tracked) ok = 1
    if (!ok) print "F\t--record " r "\tnames nothing the repository tracks — a record that is gone is an exclusion nobody is using"
  }
  for (i = 1; i <= ncar; i++) {
    r = car[i]; ok = 0
    if (substr(r, length(r), 1) == "/") { if (substr(r, 1, length(r) - 1) in dirs) ok = 1 }
    else if (r in tracked) ok = 1
    if (!ok) print "F\t--carried " r "\tnames nothing the repository tracks — an exclusion for documents that are not here is one nobody is using"
  }
  for (d = 1; d <= nd; d++) scan(doc[d])
  print "S\t" ndocs + 0 "\t" nlinks + 0 "\t" npaths + 0 "\t" nurl + 0 "\t" nfrag + 0 "\t" npattern + 0 "\t" nrecdocs + 0 "\t" ncardocs + 0 "\t" nblocks + 0
}')"
rc=$?
(( rc == 0 )) || { echo "doc-paths: the reader failed (awk exit $rc) — refusing to report green" >&2; exit 2; }

findings=(); unreadable=(); stats=""; ignored=0
while IFS=$'\t' read -r kind a b; do
  case "$kind" in
    F) findings+=("$a: $b") ;;
    U) unreadable+=("$a") ;;
    C) if git check-ignore -q -- "$b" 2>/dev/null; then ignored=$((ignored+1))
       else findings+=("$a: names \`$b\`, which is neither tracked nor ignored"); fi ;;
    S) stats="$a"$'\t'"$b" ;;
  esac
done <<< "$OUT"

if ((${#unreadable[@]})); then
  echo "doc-paths: ${#unreadable[@]} tracked document(s) could not be read — refusing to report green" >&2
  for u in "${unreadable[@]}"; do echo "  $u" >&2; done
  exit 2
fi
[[ -n "$stats" ]] || { echo "doc-paths: the reader produced no summary — refusing to report green" >&2; exit 2; }
IFS=$'\t' read -r ndocs nlinks npaths nurl nfrag npattern nrecdocs ncardocs nblocks <<< "$stats"
(( ndocs > 0 )) || { echo "doc-paths: no tracked Markdown document — nothing was checked, refusing to report green" >&2; exit 2; }

if ((${#findings[@]})); then
  echo "doc-paths: ${#findings[@]} path(s) that do not resolve" >&2
  for f in "${findings[@]}"; do echo "  FAIL: $f" >&2; done
  echo "" >&2
  echo "A document that names a path the repository does not hold sends its reader nowhere." >&2
  echo "Fix the path, restore the file, or — for a slot the reader fills — write it as a placeholder." >&2
  exit 1
fi

echo "doc-paths: $ndocs document(s) read — $((nlinks - nurl - nfrag)) link(s) and $npaths code-span path(s) resolve ($ignored to a path the repository ignores)"
echo "doc-paths: not read — $nurl URL(s), $nfrag fragment-only link(s), $npattern pattern or placeholder path(s), code-span paths in $nrecdocs record(s), $ncardocs carried document(s) and $nblocks methodology block(s)"
exit 0

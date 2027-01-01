#!/usr/bin/env bash
# ============================================================================
# check-workspace-boundary — nothing in the repository reaches outside it
# ----------------------------------------------------------------------------
# Enforces Universal Standing Order 19. The order sets the default to refusal:
# a session acts inside one declared root, and reaches beyond it only where the
# plan said it would, naming the path and what it is for.
#
# USO 19 is explicit that confinement itself cannot be the evidence — a session
# asserting it stayed inside its root has produced a sentence that reads
# identically whether or not it is true. So this check never asks for such a
# statement and never accepts one. It asks two answerable questions instead:
#
#   REACH      - does anything tracked in this repository name or resolve to a
#                path outside it?
#   EXCEPTIONS - where a reach is declared, does the declaration say what it is
#                for? An exception without a purpose is not an exception; it is
#                a path somebody wanted and a reason nobody wrote down.
#
# Declared exceptions live in two lists, one per line, as:
#     <repo-relative-path><TAB or spaces><purpose>
# Lines starting with # are comments.
#
#   tooling/workspace-boundary/EXCEPTIONS   shipped with the guards. It declares
#                                           the guards' own files and nothing
#                                           else: an entry naming a path outside
#                                           tooling/ is a finding.
#   .fse-boundary  (at the root)            the project's own. A project that
#                                           carries these guards declares here,
#                                           and leaves the shipped list as it
#                                           was published.
#
# The division exists so that a project never has to edit a file it carries in
# order to pass its own gate. An exception counts only if it names a file the
# repository tracks: one naming a path that holds nothing is leave granted in
# advance to whatever later appears there, and is refused.
#
# Blind spot (USO 14). Two of these were found missing AFTER this guard shipped,
# and missing from this list as well: relative traversal and untracked files, both
# demonstrated in SESSION_25. A blind form that goes undeclared is the one nobody
# compensates for, which is the whole point of clause 4. Recorded here rather than
# quietly corrected:
#   - [B1 unprovable: a session that wrote outside the root and committed nothing
#     leaves no artifact for a fixture to contain] THE SESSION ITSELF. This reads the repository, not the process. A session
#     that writes to a path outside the root and commits nothing leaves no trace
#     here and this check reports green. That is the largest gap in it, it is
#     not closeable from inside a repository, and it is the reason the order's
#     evidence is the declared exception rather than this check alone;
#   - [B2] prose. Files are read by name, on a fixed list of scripts,
#     configuration and source code. A path written in a markdown file is not
#     matched, on the reasoning that a document mentioning a path does not
#     reach it. A human who then follows the path is outside what any of this
#     sees;
#   - [B3] a path assembled at runtime. `$HOME/.ssh` is matched; a path built from a
#     variable set elsewhere, or concatenated piecewise, or read from input, is
#     not. The matcher reads source text, not program behaviour;
#   - [B4] RELATIVE TRAVERSAL that escapes the root. This matcher keys on absolute
#     forms, so `cp ../../sibling/.env .` is not matched: a traversal lands here
#     only when its destination happens to be one of the absolute forms, and
#     `../../../etc/passwd` is caught for the wrong reason — the `/etc/` matched,
#     not the `..`. Covered at VALIDATE by tooling/path-sanitizer, which resolves
#     the traversal instead of matching it;
#   - [B5] UNTRACKED FILES. git ls-files enumerates the index, so a script that reaches
#     outside the root and is never added is invisible here. Also covered by
#     path-sanitizer, which reads the working tree;
#   - [B6] history, siblings, and anything outside --root;
#   - [B7] WHAT AN EXCEPTED FILE GOES ON TO HOLD. An exception is for a file, not
#     for a line. Once declared, every out-of-root literal in that file passes,
#     including one added a year after the purpose was written. The purpose is
#     read by a person at the review that admits it and by nothing afterwards;
#   - [B8] A FILE NAMED OTHERWISE. The list of names is fixed, and a language or
#     a tool that is not on it is not read: a reach in a `.java` or a `.tf`
#     file, in a `Jenkinsfile`, in SQL. The list is the same one path-sanitizer
#     reads, so such a file is read by neither. The closing line says how many
#     files were read; it cannot say which were not;
#   - [B9] AN ABSOLUTE PATH UNDER A ROOT THIS DOES NOT LIST. The forms are a set,
#     and a set has an outside. Not matched: program locations (`/usr/`,
#     `/bin/`, `/dev/`, `/sys/`), because nearly every script names one, so
#     `cp /usr/share/x .` is not seen either; `/media/`, which is also the
#     commonest address prefix in web code; a root with nothing after it
#     (`tar cf x.tar /etc`); a network share; an environment variable the set
#     does not hold.
# A tracked symlink escaping the root, and an undeclared out-of-root literal in
# a script, are NOT blind spots: they are the findings, and they exit 1.
#
# How a file is read: as bytes. The C locale is set below, so a byte outside
# the locale's encoding is a byte like any other, on every system and however
# the shell that started this was set up; under a UTF-8 locale one such byte on
# a line has grep answer with a notice in place of the line. And the NUL bytes
# are taken out before the forms are looked for, so a file is not passed over
# for holding one, and text saved as UTF-16 or UTF-32, which some Windows
# editors write, is read: with the NUL bytes out it is the bytes of its text.
# Nothing is decoded. A character outside ASCII in such a file is left as
# whatever bytes it was, and those can spell a form the text does not hold.
#
# A symlink is resolved as text, from the index, and the verdict is the same on
# every machine. Two consequences. A link that stays inside the root passes
# whether or not what it points at exists. A link whose target passes through
# another tracked symlink and then climbs is a finding wherever it would land,
# because that cannot be read without following it.
#
# Known loud directions, NOT blind spots. The matcher reads text, not behaviour,
# so it reports lines that reach nowhere: a path inside a container in a volume
# mapping (`-v data:/var/lib/x`), a path on another host (`host:/etc/x`), a
# single letter before `:/` that is not a drive (`sed 's:/a:/b:'`), a variable
# whose name begins with one the set knows. Each costs a declared exception.
#
# Not checked, because git prevents it: a tracked path containing a `..` segment.
# git refuses such a path at index time ("Invalid path"), by --cacheinfo as well as
# by add, so the condition is unreachable rather than merely unobserved. A branch
# guarding it could never fire and could never be proven, and an unprovable control
# reads in the output exactly like a proven one. Each blind form above is planted and run by
# tooling/blind-spot-proofs/prove.sh.
#
# A repository in which this guard finds no file to read, and none excepted,
# is exit 2: nothing read is not nothing found.
#
# Usage:  check-workspace-boundary.sh [--root PATH]
# Exit:   0 nothing reaches outside | 1 finding | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ROOT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "workspace-boundary: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "workspace-boundary: not inside a git repository" >&2; exit 2; }
fi
[[ -d "$ROOT" ]] || { echo "workspace-boundary: root is not a directory: $ROOT" >&2; exit 2; }
( cd "$ROOT" && git rev-parse --git-dir >/dev/null 2>&1 ) || {
  echo "workspace-boundary: $ROOT is not a git repository — nothing to enumerate" >&2; exit 2; }

# --- what both path guards read, and what they read for ----------------------
# The two assignments below are written identically in check-workspace-boundary.sh
# and check-path-sanitizer.sh, and tooling/blind-spot-proofs/prove.sh fails when
# they differ. Through 1.13.1 each guard kept its own list of file names: the
# boundary guard read scripts and configuration; the sanitizer read source code
# as well, and left an absolute path in a tracked file to the boundary guard. A
# tracked source file naming a home directory was read by neither, and each
# guard's text said the other read it.
#
# SCANNABLE is a list of file names, matched against the last component of the
# path. OUT_RE is the set of forms that name a place outside any project: a
# home directory however it is spelled, the system's configuration, data and
# temporary directories, a drive letter, a file URL. The forms these guards
# shipped with match anywhere in a line, as they always have. The forms added
# in 1.14.0 match only where a path starts, so that `$work/tmp/x` and
# `https://host/var/x` are not findings.
SCANNABLE='*.sh|*.bash|*.ps1|*.bat|*.cmd|*.json|*.yml|*.yaml|*.toml|*.ini|*.config|*.env.example|*.py|*.js|*.ts|*.mjs|*.cjs|*.cs|*.rb|*.go|*.rs|*.php|*.pl|*.lua|*.mk|Makefile|Dockerfile'
OUT_RE='(C:[\\/]+(Users|Windows)|/home/|/Users/|/etc/|/root/|\$HOME|%APPDATA%|%LOCALAPPDATA%|%USERPROFILE%|(^|[^A-Za-z0-9_])~/|\$\{HOME\}|\$\{?(USERPROFILE|APPDATA|LOCALAPPDATA|TMPDIR|XDG_[A-Z_]+)\}?|\$[Ee]nv:(USERPROFILE|APPDATA|LOCALAPPDATA|HOMEPATH|TEMP|TMP|ProgramData)|%(HOMEPATH|TEMP|TMP|ProgramData)%|file:///|(^|[^A-Za-z0-9_.}/-])(/(var|opt|mnt|srv|tmp|proc|Volumes|Library)/|/run/secrets/|/private/(var|tmp|etc)/|[A-Za-z]:[\\/]))'

# The list is split here, once, by `read -a`, which splits and does nothing
# else. Walking the unquoted variable in a `for` loop also has the shell expand
# each pattern against the directory the guard was started in: from a project
# root holding `run.sh`, `*.sh` became `run.sh`, and no other script was read.
# path-sanitizer did that from 1.13.0 through 1.13.1.
IFS='|' read -r -a SCAN_PATS <<< "$SCANNABLE"

scannable() {                        # $1 = repo-relative path
  local b="${1##*/}" pat
  for pat in "${SCAN_PATS[@]}"; do
    # shellcheck disable=SC2053
    [[ "$b" == $pat ]] && return 0
  done
  return 1
}

SHIPPED="tooling/workspace-boundary/EXCEPTIONS"     # the guards' own files
PROJECT=".fse-boundary"                             # this project's
# Names are taken from git NUL-terminated, here and in every loop below. In its
# default form git prints a name holding a character outside ASCII quoted and
# escaped; a guard that looks for a file under the quoted form finds none and
# moves on, and through 1.13.1 that is what these guards did.
TRACKED="$( cd "$ROOT" && git ls-files -z 2>/dev/null | tr '\0' '\n' )"
tracked() { [[ -n "$TRACKED" ]] && grep -qxF -- "$1" <<<"$TRACKED"; }

declared=0; n_shipped=0; n_project=0; bad_exc=()
EXC_PATHS=""
read_list() {                      # $1 = list, relative to the root   $2 = shipped|project
  local list="$1" kind="$2" line path purpose
  [[ -f "$ROOT/$list" ]] || return 0
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    [[ "$line" != *[![:blank:]]* ]] && continue
    [[ "$line" == \#* ]] && continue
    path="${line%%[$' \t']*}"
    purpose="${line#"$path"}"; purpose="${purpose#"${purpose%%[![:space:]]*}"}"
    if [[ -z "$purpose" ]]; then
      bad_exc+=("$list: $path is declared with no stated purpose")
    elif [[ "$kind" == shipped && "$path" != tooling/* ]]; then
      bad_exc+=("$list: $path is outside tooling/ — the list shipped with the guards declares their own files only; a project's exception goes in $PROJECT")
    elif ! tracked "$path"; then
      bad_exc+=("$list: $path is declared and the repository tracks no such file — leave granted in advance is refused")
    else
      EXC_PATHS="$EXC_PATHS$path"$'\n'
      declared=$((declared+1))
      if [[ "$kind" == shipped ]]; then n_shipped=$((n_shipped+1)); else n_project=$((n_project+1)); fi
    fi
  done < "$ROOT/$list"
}
read_list "$SHIPPED" shipped
read_list "$PROJECT" project

excepted() {                       # $1 = repo-relative path
  local p="$1" e
  while IFS= read -r e; do
    [[ -z "$e" ]] && continue
    [[ "$p" == "$e" ]] && return 0
  done <<< "$EXC_PATHS"
  return 1
}

findings=()

# Tracked symlinks, by name. A target that passes through one of these cannot
# be resolved as text beyond that point. A record of `git ls-files -s` is
# `mode SP object SP stage TAB name`; the tab is held in a variable so that no
# quoting is nested inside an expansion, which bash 3.2 and later read differently.
TAB="$(printf '\t')"
LINKS=""
while IFS= read -r -d '' rec; do
  [[ "$rec" == 120000\ * ]] && LINKS="$LINKS${rec#*$TAB}"$'\n'
done < <( cd "$ROOT" && git ls-files -s -z 2>/dev/null )
is_link() { [[ -n "$LINKS" ]] && grep -qxF -- "$1" <<<"$LINKS"; }

# Where a link leads is decided from the index alone: the link's own directory
# and its target, resolved as text, with either separator. Through 1.13.1 this
# changed directory along the target in the working tree and compared where it
# arrived with the root as text, so the verdict depended on what stood beside
# the checkout: a link to `../repo-secrets/key` passed wherever a directory of
# that name stood beside a root named `repo`.
#
# Returns 0, with WHY set, when the target leaves the root or cannot be shown
# to stay inside it.
link_leaves() {                      # $1 = repo-relative name of the link   $2 = its target
  local rel="$1" tgt seg joined via=0
  local -a cur parts
  cur=(); parts=()
  WHY=""
  tgt="$( printf '%s' "$2" | tr '\\' '/' )"       # either separator
  case "$tgt" in
    /*|[A-Za-z]:*) WHY="to an absolute path outside the root"; return 0 ;;
  esac
  [[ "$rel" == */* ]] && IFS='/' read -r -a cur <<< "${rel%/*}"
  IFS='/' read -r -a parts <<< "$tgt"
  for seg in ${parts[@]+"${parts[@]}"}; do
    case "$seg" in
      ''|.) ;;
      ..)
        if (( via )); then
          WHY="that climbs out of another tracked symlink, so where it lands cannot be read from the index"
          return 0
        fi
        if ((${#cur[@]})); then
          unset "cur[$(( ${#cur[@]} - 1 ))]"
        else
          WHY="escaping the root"; return 0
        fi ;;
      *)
        cur[${#cur[@]}]="$seg"
        joined="$( IFS=/; printf '%s' "${cur[*]}" )"
        is_link "$joined" && via=1 ;;
    esac
  done
  return 1
}

# One pass over the index. A record is `mode SP object SP stage TAB name`.
#   1. a tracked symlink whose target leaves the root
#   2. an out-of-root path literal in a tracked script, configuration or source
#      file. The copy read is the working tree's; where the working tree holds
#      none, the index's, so that a file removed and not staged is still read.
read_n=0; held_n=0; index_n=0; nul_n=0; empty_n=0; links_n=0
prev=""
while IFS= read -r -d '' rec; do
  meta="${rec%%$TAB*}"; rel="${rec#*$TAB}"
  mode="${meta%% *}"; obj="${meta#* }"; obj="${obj%% *}"
  [[ "$rel" == "$prev" ]] && continue          # an unmerged path is listed once for each stage
  prev="$rel"

  if [[ "$mode" == 120000 ]]; then
    tgt="$( cd "$ROOT" && git cat-file blob "$obj" 2>/dev/null )" || {
      echo "workspace-boundary: cannot read the target of the tracked symlink $rel" >&2
      echo "               a link that was not read is not a link that stays inside — refusing to report green" >&2
      exit 2; }
    links_n=$((links_n+1))
    link_leaves "$rel" "$tgt" && findings+=("$rel is a tracked symlink $WHY: $tgt")
    continue
  fi

  scannable "$rel" || continue
  if excepted "$rel"; then held_n=$((held_n+1)); continue; fi
  # grep's own test for a binary file is asked for one purpose: so that the
  # closing line can say how many such files there were. Whatever it answers,
  # the file is read, with its NUL bytes taken out. A file in which no line
  # holds a character once they are out is nothing to read.
  if [[ -f "$ROOT/$rel" ]]; then
    if ! grep -qI . "$ROOT/$rel" 2>/dev/null; then
      if ! tr -d '\000' < "$ROOT/$rel" 2>/dev/null | grep -qa .; then empty_n=$((empty_n+1)); continue; fi
      nul_n=$((nul_n+1))
    fi
    hit="$( tr -d '\000' < "$ROOT/$rel" 2>/dev/null | grep -anE "$OUT_RE" | head -1 | cut -c1-90 )"
  else
    if ! ( cd "$ROOT" && git cat-file blob "$obj" 2>/dev/null | grep -qI . ); then
      if ! ( cd "$ROOT" && git cat-file blob "$obj" 2>/dev/null | tr -d '\000' | grep -qa . ); then empty_n=$((empty_n+1)); continue; fi
      nul_n=$((nul_n+1))
    fi
    hit="$( cd "$ROOT" && git cat-file blob "$obj" 2>/dev/null | tr -d '\000' | grep -anE "$OUT_RE" | head -1 | cut -c1-90 )"
    index_n=$((index_n+1))
  fi
  read_n=$((read_n+1))
  [[ -n "$hit" ]] && findings+=("$rel names a path outside the root, undeclared: $hit")
done < <( cd "$ROOT" && git ls-files -s -z 2>/dev/null )

rc=0
if ((${#findings[@]})); then
  echo "workspace-boundary: ${#findings[@]} reach(es) beyond the root" >&2
  for f in "${findings[@]}"; do echo "  FAIL reach: $f" >&2; done
  rc=1
fi
if ((${#bad_exc[@]})); then
  echo "workspace-boundary: ${#bad_exc[@]} exception(s) that do not stand" >&2
  for b in "${bad_exc[@]}"; do echo "  FAIL exception: $b" >&2; done
  rc=1
fi
if [[ $rc -ne 0 ]]; then
  echo "" >&2
  echo "Universal Standing Order 19: the default is refusal. A path outside the root is" >&2
  echo "declared with what it is for — a project's in $PROJECT, the guards' own in" >&2
  echo "$SHIPPED — or it is not reached." >&2
  exit 1
fi

if (( read_n == 0 && held_n == 0 )); then
  if (( empty_n )); then
    echo "workspace-boundary: $empty_n tracked file(s) under $ROOT have a name this guard reads, and there is nothing in any of them" >&2
  else
    echo "workspace-boundary: no tracked file under $ROOT has a name this guard reads" >&2
  fi
  echo "               nothing read is not nothing found — refusing to report green" >&2
  exit 2
fi

extra=""
(( index_n ))   && extra="$extra; $index_n of them read from the index, being absent from the working tree"
(( nul_n ))     && extra="$extra; $nul_n of them a file grep takes for binary, read with its NUL bytes taken out"
(( empty_n ))   && extra="$extra; $empty_n more with nothing in them"
(( links_n ))   && extra="$extra; $links_n tracked symlink(s) resolved and none leaves the root"
echo "workspace-boundary: $read_n tracked file(s) read by name — scripts, configuration, source — and none names a path outside the root$extra; $declared declared exception(s), each naming a tracked file and what it is for ($n_shipped the guards' own, $n_project this project's)"
exit 0

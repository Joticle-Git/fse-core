#!/usr/bin/env bash
# ============================================================================
# check-adoption — a project built from what is published here passes its own gate
# ----------------------------------------------------------------------------
# The templates say what a project holds, and the guards say what a project must
# pass. Until SESSION_26 nobody had put the two together. When it was done by
# hand — the templates as published, the guards beside them, the roster run —
# eight of fifteen gates did not pass, and none of the eight was the adopter's
# doing: the state-file template had no session log for three guards to read,
# two guards defaulted to this repository's own history, no read-surface file
# was published at all, and the boundary guard fired on the permission template
# installed where the template said to install it.
#
# Each of those had been true for releases. Each was invisible from here,
# because every check this repository ran, it ran on itself.
#
# So this does the adoption, every time the roster runs:
#
#   1. a new repository, holding one commit of a project that has never heard
#      of the methodology, and one release of it: a tag on that commit. Most
#      projects that adopt have releases already;
#   2. the guards carried in whole, and the templates installed where the
#      onboarding prompt says they go;
#   3. the slots filled that onboarding fills — the enforcement definition, the
#      commit the project adopted at, the pin, the first session's row — and
#      the one boundary exception an adopter declares for the permission floor;
#      then a check of the project's own, made the way the roster's text says
#      to make one: a directory of its own under tooling/, a script that
#      declares one form it cannot see, its proofs in a prove.sh beside it, and
#      both on the roster;
#   4. committed, then CLONED with line-ending conversion turned on, which is
#      what a colleague on a default Windows installation receives;
#   5. in that clone, the hook mounted and the roster run on both sides: the
#      session's, and the enforcement point's.
#
# It reads the working tree's copy of every tracked file under templates/ and
# tooling/. A file that exists here and was never added is not carried, exactly
# as a release would not carry it.
#
# Fails when:
#   - the rehearsed project's roster does not pass, on either side
#   - the hook cannot be mounted in the clone
#   - the ratchet passes there without saying that it holds nothing. The
#     project's one release was cut before it held a proof or a roster, the
#     published line says --until-first-release, and a pass that did not say
#     so would read as a release held
#   - a carried script arrives in the clone with converted line endings. The
#     shell that ships with Git for Windows forgives a carriage return at the end
#     of a line, and ran such a script when tried in SESSION_26; a POSIX shell
#     reads it as part of the line. So the script works at the desk that
#     converted it and fails under WSL, or in a container handed the same
#     checkout. That is found here by reading the bytes, not by waiting for it
#     to fail somewhere this is not run.
#
# Refuses (exit 2) when it cannot rehearse: no templates to adopt from, a
# tracked file that cannot be read, a fixture step that fails, or a clone that
# was not converted — in which case the line-ending half never ran, and a green
# result would claim it had.
#
# Blind spot (USO 14 clause 4):
#   - [B1] the values it fills. Each slot gets one value: the published workflow
#     as the enforcement definition, for one. A project whose own value a guard
#     cannot digest — another platform's file, a path with a space in it — is
#     not rehearsed.
#   - [B2 unprovable: a guard that fails only under another shell or operating
#     system cannot be made to fail on this one] the machine it runs on. The
#     enforcement point runs it on three; a fourth is not rehearsed anywhere.
#   - [B3 unprovable: the rehearsal builds its project itself, so no fixture can
#     hand it one that holds something else] the project it builds, which is
#     one source file, one readme and one check of its own. What a real project
#     holds beyond that — its build, its own documents, a dozen checks written
#     by different hands — is not there to trip a guard. Until the check was
#     added, in SESSION_26, a project's own check had nowhere to keep its
#     proofs and nothing here could show it.
#   - [B4] a template it does not install. The Tier 2 templates are added by a
#     project when it needs them; a guard that fires on one of those is seen by
#     the project that adds it and not here.
#   - [B5] the onboarding prompt. The steps above are the prompt as this script's
#     author read it. The prompt is prose, nothing binds the two, and a step
#     changed in one and not the other is not seen.
#   - [B6 unprovable: no build platform exists inside a fixture] the enforcement
#     point itself. Both sides of the roster are run here, by this script.
#     Whether a platform runs the published definition, and whether a rule
#     requires its result, is not rehearsed.
#
# Usage:  check-adoption.sh [--root DIR] [--keep]
#         --keep   leave the rehearsed project and its clone on disk, and say where
# Exit:   0 the rehearsed project passes | 1 it does not | 2 cannot rehearse
# ============================================================================
set -u
export LC_ALL=C

ROOT=""; KEEP=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    --keep) KEEP=1; shift ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "adoption: unknown arg: $1" >&2; exit 2 ;;
  esac
done
command -v git >/dev/null || { echo "adoption: git unavailable" >&2; exit 2; }
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "adoption: not inside a git repository" >&2; exit 2; }
fi
ROOT="$( cd "$ROOT" 2>/dev/null && pwd )" || { echo "adoption: cannot enter the root" >&2; exit 2; }
( cd "$ROOT" && git rev-parse --git-dir >/dev/null 2>&1 ) || {
  echo "adoption: $ROOT is not a git repository — nothing to enumerate" >&2; exit 2; }

# A git hook exports these, and every git below works in a different repository.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE 2>/dev/null || true

TRACKED="$( cd "$ROOT" && git -c core.quotepath=false ls-files -- templates tooling 2>/dev/null )"
has() { grep -qxF -- "$1" <<<"$TRACKED"; }
for need in templates/FSE.md templates/FSE_STATE.md tooling/gates/run-gates.sh tooling/gates/check-gates.sh; do
  has "$need" || {
    echo "adoption: $need is not tracked here — this tree publishes nothing to adopt from" >&2
    echo "          In a project that carries the guards, this check is switched off on the roster." >&2
    exit 2; }
done

WORK="$(mktemp -d 2>/dev/null)" || { echo "adoption: cannot create a working directory" >&2; exit 2; }
finish() { if (( KEEP )); then echo "adoption: kept at $WORK" >&2; else rm -rf "$WORK"; fi; }
trap finish EXIT
cannot() { echo "adoption: could not rehearse — $1" >&2; exit 2; }

# The rehearsal must not inherit this machine's git configuration, for the reason
# the proof harness gives: a signing requirement, a hooks path or a default
# branch name would each change what is rehearsed, by machine. One config file,
# written here. Line-ending conversion is off in it; the clone turns it on for
# itself, which is the point of the clone.
CFG="$WORK/gitcfg"
mkdir -p "$CFG" || cannot "no directory for the fixture's git configuration"
cat > "$CFG/.gitconfig" <<EOF
[user]
	name = rehearsal
	email = rehearsal@fixture.invalid
[init]
	defaultBranch = main
[core]
	autocrlf = false
[commit]
	gpgsign = false
[tag]
	gpgsign = false
[advice]
	detachedHead = false
EOF
export HOME="$CFG" XDG_CONFIG_HOME="$CFG/.config"
export GIT_CONFIG_GLOBAL="$CFG/.gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0

P="$WORK/project"; C="$WORK/colleague"
TODAY="$(date -u +%Y-%m-%d)" || cannot "the clock could not be read"
TAB="$(printf '\t')"

# -- 1. a project that has never heard of the methodology ---------------------
mkdir -p "$P/src" || cannot "the project directory"
( cd "$P" && git init -q . && git symbolic-ref HEAD refs/heads/main ) || cannot "git init"
printf '%s\n' '# Rehearsal project' '' 'A project as it stood before it adopted the methodology.' > "$P/README.md"
printf '%s\n' 'one source file' > "$P/src/app.txt"
( cd "$P" && git add -A >/dev/null 2>&1 && git commit -q -m "the project before FSE" >/dev/null 2>&1 ) || cannot "the first commit"
PRE="$( cd "$P" && git rev-parse HEAD )" || cannot "the first commit's id"
# A release, cut before the project held any proof or roster. An existing
# project has these, and the ratchet meets one on the project's first day.
( cd "$P" && git tag -a v0.1.0 -m "a release cut before FSE" >/dev/null 2>&1 ) || cannot "the release tag"

# -- 2. the guards carried in whole, the templates installed ------------------
place() {                      # $1 = path under ROOT   $2 = path in the project
  mkdir -p "$(dirname "$P/$2")" && cp "$ROOT/$1" "$P/$2"
}
carried=0
while IFS= read -r f; do
  [[ -n "$f" ]] || continue
  case "$f" in tooling/*) ;; *) continue ;; esac
  place "$f" "$f" || cannot "a tracked file could not be read: $f"
  carried=$((carried+1))
done <<<"$TRACKED"

installed=0
install() {                    # $1 = template, relative to templates/   $2 = where it goes
  has "templates/$1" || return 0
  place "templates/$1" "$2" || cannot "a tracked template could not be read: templates/$1"
  installed=$((installed+1))
}
install FSE.md                 FSE.md
install FSE_STATE.md           FSE_STATE.md
install FSE_DISCOVERY.md       FSE_DISCOVERY.md
install FSE_CONFORMANCE.md     FSE_CONFORMANCE.md
install .claudeignore          .claudeignore
install .claude/settings.json  .claude/settings.json
install ci/fse-gates.yml       .github/workflows/fse-gates.yml

# The bridge file the onboarding prompt writes for the agent that reads it.
mkdir -p "$P/.claude" || cannot "the bridge file's directory"
printf '%s\n' 'Read FSE.md, FSE_STATE.md, and FSE_DISCOVERY.md at the start of every session.' \
  'Follow the FSE protocol defined in FSE.md without exception.' > "$P/.claude/instructions.md"

# -- 3. the slots onboarding fills --------------------------------------------
fill() {                       # $1 = file in the project   $2... = sed expressions
  local f="$P/$1"; shift
  [[ -f "$f" ]] || return 0
  local args=() e
  for e in "$@"; do args+=(-e "$e"); done
  sed "${args[@]}" "$f" > "$f.fill" && mv "$f.fill" "$f" || cannot "a slot could not be filled in $f"
}
fill FSE.md \
  's|^enforced-by  *\[.*\] *$|enforced-by  .github/workflows/fse-gates.yml|' \
  "s|--history  *\\[.*\\] *\$|--history $PRE|"
VERSION=""
[[ -r "$ROOT/VERSION" ]] && VERSION="$(tr -d ' \t\r\n' < "$ROOT/VERSION")"
if [[ -n "$VERSION" ]]; then
  fill FSE_CONFORMANCE.md "s|^\\(fse_core_pin: *\\)vX\\.Y\\.Z|\\1v$VERSION|"
fi
fill FSE_CONFORMANCE.md \
  "s|^\\(last_rebase: *\\)YYYY-MM-DD|\\1$TODAY|" \
  "s|^\\(last_doctor: *\\)YYYY-MM-DD|\\1$TODAY|"
fill FSE_STATE.md \
  "s/^| SESSION_01 | \\[YYYY-MM-DD\\] |/| SESSION_01 | $TODAY |/" \
  '/^| SESSION_01 /s/| in progress |/| success |/' \
  "s/^\\(### SESSION_01 .*\\)\\[YYYY-MM-DD\\]/\\1$TODAY/" \
  's/^\*\*Run:\*\* .*$/**Run:** model `rehearsal` - mode `none` - substitution: none observed/'

# The one exception an adopter declares: the permission floor, installed where
# its template says, names the home-directory paths it denies.
if [[ -f "$P/.claude/settings.json" ]]; then
  printf '%s\n' "# This project's declared reaches beyond the workspace root." \
    ".claude/settings.json${TAB}The agent permission floor, installed from the published template. The paths in it are the shapes it denies; the file reaches nothing." \
    > "$P/.fse-boundary"
fi

# -- 3b. a check of the project's own ------------------------------------------
# The published roster's text tells a project to add a gate line for each check
# it relies on, in a directory of its own under tooling/. This is that: one
# check, the form it cannot see declared in its header, and its proofs beside
# it, where tooling/declaration-coverage reads them — the harness is a file a
# project carries and does not edit. Both scripts go on the roster, after the
# last gate line the template holds. These two files are also the shortest
# working example of a project's own check that this repository has.
OWN="tooling/project-check"
mkdir -p "$P/$OWN" || cannot "the directory for the project's own check"
cat > "$P/$OWN/check-readme.sh" <<'OWNCHECK' || cannot "the project's own check"
#!/usr/bin/env bash
# ============================================================================
# check-readme — this project's own check: its readme opens with a heading
# ----------------------------------------------------------------------------
# Fails when README.md at the root has no first-level heading.
#
# Blind spot (USO 14 clause 4):
#   - [B1] a heading that says nothing. This reads that a heading is there,
#     never what it says.
#
# Usage:  check-readme.sh [--root DIR]
# Exit:   0 the heading is there | 1 it is not | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ROOT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    *) echo "check-readme: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "check-readme: not inside a git repository" >&2; exit 2; }
fi
[[ -r "$ROOT/README.md" ]] || {
  echo "check-readme: no README.md under $ROOT — nothing read is not nothing found" >&2; exit 2; }

if grep -q '^# ' "$ROOT/README.md"; then
  echo "check-readme: README.md opens with a first-level heading"
  exit 0
fi
echo "check-readme: README.md has no first-level heading" >&2
exit 1
OWNCHECK
cat > "$P/$OWN/prove.sh" <<'OWNPROOFS' || cannot "the proofs for the project's own check"
#!/usr/bin/env bash
# ============================================================================
# prove — this project's proofs for its own check
# ----------------------------------------------------------------------------
# One declaration for each form check-readme.sh says it cannot see, and a
# control that makes the check fire. tooling/declaration-coverage reads the
# tags here, beside the check they belong to.
#
# Usage:  prove.sh
# Exit:   0 every declaration matches what was observed | 1 one does not |
#         2 cannot run
# ============================================================================
set -u
export LC_ALL=C

HERE="$(cd "$(dirname "$0")" && pwd)" || exit 2
WORK="$(mktemp -d 2>/dev/null)" || { echo "prove: cannot create a working directory" >&2; exit 2; }
tidy() {
  rm -f "$WORK/said/README.md" "$WORK/silent/README.md"
  rmdir "$WORK/said" "$WORK/silent" "$WORK" 2>/dev/null
}
trap tidy EXIT

pass=0; failed=0
verdict() { case "$1" in 0) echo silent ;; 1) echo fired ;; *) echo "could-not-run($1)" ;; esac; }
blind() {
  if [[ "$3" == "silent" ]]; then pass=$((pass+1)); echo "  ok    $1 blind: $2"
  else failed=$((failed+1)); echo "  FAIL  $1 declared blind but fired: $2" >&2; fi
}
catch() {
  if [[ "$3" == "fired" ]]; then pass=$((pass+1)); echo "  ok    $1 control: $2"
  else failed=$((failed+1)); echo "  FAIL  $1 control did not fire: $2" >&2; fi
}
readme() { "$BASH" "$HERE/check-readme.sh" --root "$1" >/dev/null 2>&1; verdict $?; }

mkdir -p "$WORK/said" "$WORK/silent" || { echo "prove: cannot build the fixtures" >&2; exit 2; }
printf '%s\n' '# x' > "$WORK/said/README.md"
printf '%s\n' 'A readme with no heading in it.' > "$WORK/silent/README.md"

blind readme "[B1] a heading that says nothing"  "$(readme "$WORK/said")"
catch readme "a readme with no heading at all"   "$(readme "$WORK/silent")"

if (( failed )); then
  echo "prove: $failed declaration(s) contradicted by observation, $pass confirmed" >&2
  exit 1
fi
echo "prove: $pass declaration(s) confirmed by observation"
exit 0
OWNPROOFS
last="$(awk '/^```gates[[:space:]]*$/ { g = 1; next } g && /^```/ { g = 0 } g && /^gate[[:space:]]/ { n = NR } END { print n + 0 }' "$P/FSE.md")"
(( last > 0 )) || cannot "the published roster holds no gate line to put the project's own check after"
awk -v at="$last" -v a="gate all     $OWN/check-readme.sh" -v b="gate all     $OWN/prove.sh" \
    '{ print } NR == at { print a; print b }' "$P/FSE.md" > "$P/FSE.md.own" \
  && mv "$P/FSE.md.own" "$P/FSE.md" || cannot "the project's own check could not be put on its roster"

( cd "$P" && git add -A >/dev/null 2>&1 && git commit -q -m "adopt FSE" >/dev/null 2>&1 ) || cannot "the adoption commit"

# -- 4. a colleague's clone, with line-ending conversion on -------------------
git clone -q -c core.autocrlf=true "$P" "$C" >/dev/null 2>&1 || cannot "the clone"
# Whether a file holds a carriage return is asked of tr and wc, not of grep:
# grep on Windows reads a text file with its carriage returns already removed,
# and reports none in a file that is full of them. The bytes are counted with
# the carriage returns and without, so that both readers read to the end: a
# reader that stops at the first difference leaves tr writing to nobody, and
# where the system does not end tr for that, tr reports a failure that is none.
has_cr() { [[ -f "$1" ]] && (( $(tr -d '\r' < "$1" | wc -c) != $(wc -c < "$1") )); }
has_cr "$C/FSE.md" || cannot "the clone was not converted, so the line-ending half of this did not run"

# Every script under tooling/ is read: the carried ones, and the project's own
# two. The attributes file that travels with the guards is written to cover
# the whole directory, and a project's own check lives in it.
findings=()
while IFS= read -r f; do
  [[ -n "$f" ]] || continue
  case "$f" in tooling/*.sh) ;; *) continue ;; esac
  if has_cr "$C/$f"; then
    findings+=("$f arrives in a colleague's clone with CRLF line endings — Git for Windows' shell forgives that, and WSL or a container reading the same checkout does not")
  fi
done <<<"$TRACKED
$OWN/check-readme.sh
$OWN/prove.sh"

# -- 5. in that clone: the hook, then the roster on both sides ----------------
side() {                       # $1 = session|ci ; leaves its output in $WORK/$1.out
  ( cd "$C" && "$BASH" tooling/gates/run-gates.sh --where "$1" </dev/null ) > "$WORK/$1.out" 2>&1
}
count() { grep -c "^  $1 " "$WORK/$2.out" 2>/dev/null || true; }
show() {                       # the run's own words, without the harness's line per proof
  echo "  ---- the $1 side of the rehearsed project's roster ----" >&2
  grep -v '^  ok  ' "$WORK/$1.out" | sed 's/^/  | /' >&2
}

if ((${#findings[@]} == 0)); then
  if has tooling/gates/install-hooks.sh; then
    ( cd "$C" && "$BASH" tooling/gates/install-hooks.sh ) > "$WORK/mount.out" 2>&1 || {
      findings+=("the pre-push hook could not be mounted in a colleague's clone")
      sed 's/^/  | /' "$WORK/mount.out" >&2; }
  fi
  side session; rs=$?
  side ci;      rc=$?
  if (( rs != 0 )); then findings+=("the session side of the rehearsed project's roster exits $rs"); show session; fi
  if (( rc != 0 )); then findings+=("the enforcement side of the rehearsed project's roster exits $rc"); show ci; fi
  # The ratchet, where the published roster carries it. Nothing this project
  # has released holds a proof or a roster, so there is nothing to hold a
  # change to, and the gate has to say that in so many words.
  if (( rc == 0 )) && grep -q 'control-ratchet/check-control-ratchet[.]sh' "$C/FSE.md" 2>/dev/null \
     && ! grep -q 'nothing is held against this change' "$WORK/ci.out"; then
    findings+=("the ratchet passed in a project whose one release predates its proofs, and did not say that it holds nothing")
    show ci
  fi
fi

if ((${#findings[@]})); then
  echo "adoption: a project built from what is published here does not pass its own gate" >&2
  for f in "${findings[@]}"; do echo "  FAIL: $f" >&2; done
  echo "" >&2
  echo "Nothing in that project was written by an adopter. Whatever failed, failed on what" >&2
  echo "this repository publishes: fix the template or the guard, here. --keep leaves the" >&2
  echo "rehearsed project on disk to read." >&2
  exit 1
fi

echo "adoption: a project built from $installed template(s) and $carried carried file(s), given one check of its own with its proofs, committed, and cloned with line-ending conversion on"
echo "adoption: its roster passes in the clone — session side $(count pass session) gate(s) run and $(count off session) switched off, enforcement side $(count pass ci) run and $(count off ci) switched off"
exit 0

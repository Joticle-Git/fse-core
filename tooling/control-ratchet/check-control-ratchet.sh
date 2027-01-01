#!/usr/bin/env bash
# ============================================================================
# check-control-ratchet — the last release, held against the change   (USO 14, USO 20)
# ----------------------------------------------------------------------------
# Universal Standing Order 20 says what independent execution does not do: a
# change that weakens a guard is run through the weakened guard. A guard's
# proofs travel with it and the roster is read from the tree being checked, so
# a change that narrows a guard and edits its proofs to match, or removes a
# guard together with its roster line, passes everything else on the roster.
#
# A release is a fixed thing: the guards as they stood, the proofs confirmed
# against them, the roster that listed them. This guard holds a change to it.
#
#   The base is the newest tag in the history of the commit being checked. A
#   tag that sits on that commit itself is passed over when the working tree is
#   clean: the commit is then the change, and a release is held against the one
#   before it. With work in progress on top of a tagged commit, that tag is the
#   base. With --release-on, a tag is a release only on a commit the named
#   branch holds: one placed on the change, or on a branch of its author's own,
#   is passed over.
#
#   The released proofs are every tooling/*/prove.sh the release holds. They
#   are run twice, side by side: against the tree as released, and against this
#   tree with the released proof scripts put in place of its own. Each line a
#   proof script prints as "ok" in the first run is a declaration the release
#   confirmed. One that is missing from the second run is a difference, and its
#   own words say which way it points:
#     - a "blind:" or a "clean:" line is a guard that became stricter — a blind
#       form now caught, a clean case now refused. Listed, not a finding.
#     - any other line is a finding: a control that no longer fires, a refusal
#       that no longer happens.
#   Proofs that ran against the release and cannot be run against this tree at
#   all are a finding too. The first run is the control: released proofs that
#   do not pass against their own release, here and now, show nothing about
#   the change, and this guard refuses. Released proofs that print no such
#   line are held by their exit alone: they pass against the release, and they
#   are to pass against this tree.
#
#   The released roster and this tree's are both read by the release's own
#   check-gates.sh: what judges the change comes from the release, as its
#   proofs do. Every line the release ran is still run — the same script, the
#   same arguments, on at least the same sides — and the entry point and the
#   enforcement definition are the ones the release named. A released line
#   that changed in any way is a finding. This guard cannot tell a floor
#   raised from a check added, and does not try. Where the release's reader
#   cannot read this tree's roster and this tree's own can — a roster written
#   in a form the release did not have — that is a finding. Waived, this
#   tree's own reading is used, and the run says whose reading it was.
#
# A waiver is one line in .fse-ratchet at the root:
#
#   <where><TAB><what the release held><TAB><why it no longer does>
#
# <where> is the released proof script, or the word roster. <what> is the
# declaration as the proof script printed it, or the roster line. A waiver that
# names nothing currently lost is a finding, so the file empties itself at the
# next release, when the base moves. A waiver has no approver: it is a stated
# reason, like every other exception this methodology grants today.
#
# <what> may be *, which waives a released proof script, or the released
# roster, whole. It is honoured only for something this run observed, never
# for something the waiver says:
#   - a proof script that does not pass against its own release on this system
#   - a proof script that cannot be run against this tree at all
#   - a proof script that fails against this tree while every line it confirmed
#     at the release is confirmed here: a check that prints nothing when it
#     holds has no name to be waived by
#   - a proof script that prints no declaration, and exits other than 0
#     against this tree
#   - a released roster that does not validate against its own tree: nothing
#     it listed is then held
#   - a roster in this tree that the release's check-gates.sh cannot read and
#     this tree's own can: this tree's own reading is then used, and every
#     released line is still held
# Anywhere else a * waives nothing, and is a finding. What was waived whole is
# listed, with what was observed. The first of those, and a released roster
# that does not validate, are refusals that no change could otherwise clear,
# since a release cannot be edited: without a way to say so the gate would
# stay shut until it was switched off.
#
# <what> may be "* on <system>", which is a whole waiver written for one
# system. Those two refusals are about the release and the system, not about
# the change, and an enforcement point runs on several systems: a release one
# of them cannot run is refused there, and a plain * written to answer that is
# a finding on every system that can. <system> is what uname -s prints, up to
# its first hyphen: Darwin, Linux, MINGW64_NT.
#   - It is honoured only on the system it names, and only for those two: a
#     released proof script that does not pass against its own release, and a
#     released roster that does not validate against its own tree. It waives
#     nothing a change can cause, on any system.
#   - On the system it names and not needed there, it is a finding, as a * is.
#   - On any other system it is not read and is not a finding: what it names
#     is held there in full. The run counts such waivers and names the
#     systems they are for.
#   - Naming no proof script the release holds, or the roster of a release
#     that holds none, it is a finding on every system.
#   - Beside a * for the same script, or the same roster, it is a finding on
#     every system: the * already covers the system it names.
#
# Refuses, exit 2, when it cannot hold anything: no commit, a shallow clone, no
# release in the history, a release holding neither a proof script nor a
# roster, a branch named with --release-on that this clone does not hold,
# released proofs or a released roster that do not pass against their own
# release on this system and are not waived whole, a roster in this tree that
# neither reader can read, a waiver written for one system where uname cannot
# say which system this is.
#
# And when it cannot ask. Every question put to git has its exit read: where
# git fails, the guard refuses and names the question. "No release" is taken
# from a list of tags that git produced and that is empty, never from a
# command that did not run. A git older than 2.13 lacks an option this guard
# uses, and is refused by its version.
#
# It reaches no network. The two trees are laid out from objects the clone
# already holds; a file kept in large-file storage is laid out as its pointer,
# in both. Any other filter the repository configures for checkout runs as a
# checkout would run it.
#
# --until-first-release is for a project that has nothing released to be held
# to yet: no tag at all, or tags cut before it held any proof or roster — an
# existing project that adopted the methodology after it had releases. The
# guard then passes and says, in those words, that nothing is held. It stops
# applying by itself at the first release that holds a proof script or a
# roster. It does not cover a release that dropped them: where the newest
# release holds neither and an earlier one did, the guard refuses.
#
# Blind spot (USO 14 clause 4). This guard holds what a release proved and listed:
#   - [B1] a weakening the released proofs never exercised. A guard narrowed so
#     that it still catches the violation the release planted, and misses the
#     one beside it, satisfies every released proof.
#   - [B2] a guard the release held no control for. A proof that a guard is
#     silent on a form it cannot see still passes when the guard is replaced
#     by a script that checks nothing; only a control stops passing. From
#     1.15.0 tooling/declaration-coverage requires a control of every guard it
#     reads, so this is a guard it does not read, or a release cut before it.
#   - [B3] a proof script that takes what it expects from another file. Only
#     prove.sh is taken from the release; a file it reads comes from the change.
#   - [B4] a proof is taken at its word. A released proof that counts a guard
#     which could not run as one that fired is confirmed by a guard that now
#     refuses where it used to find.
#   - [B5] the tags are believed. A tag placed on a commit that already carries
#     the weakening makes that commit the release. With --release-on the tag
#     has to stand on the named branch, and what is believed is the branch:
#     whoever can move it can move the base. This guard reads the branch as
#     the clone holds it and cannot tell whether a platform protects it.
#     A release tag deleted, or moved back, is believed as well: the change
#     is held to the release before, and this guard cannot tell a release
#     that was never cut from one whose tag has gone.
#   - [B6 unprovable: this guard is a script in the tree it checks, and a
#     fixture in which it has been replaced is no longer a run of it] a change
#     that replaces this guard is run through the replacement.
#   - [B7] a failure that names no declaration, beside one that does. Released
#     proofs exit 1 for either. Where a named declaration is lost and waived,
#     a check that prints nothing when it holds can fail and not be seen.
#   - [B8] the entry point is not read by the release's code. A run-gates.sh
#     changed to pass over a gate the roster still lists is held only by
#     whatever the released proofs exercise of it.
#   - [B9] the system is named by uname, as found on the path this guard was
#     given. A uname that gives another system's name is believed, and two
#     systems that print one name are one system to this guard.
#
# Usage:  check-control-ratchet.sh [--root DIR] [--base REF] [--release-prefix TEXT]
#                                  [--release-on BRANCH] [--until-first-release] [--keep]
#         --base REF              hold against this commit, not the newest tag
#         --release-prefix TEXT   only tags whose names begin with TEXT are releases
#         --release-on BRANCH     only tags on commits BRANCH holds are releases
#         --until-first-release   pass, saying that nothing is held, while no
#                                 release in the history holds a proof script
#                                 or a roster
#         --keep                  leave the two scratch trees in place
# Exit:   0 everything the release proved and listed still holds, or is waived
#         1 finding(s) | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ROOT=""; BASE_ARG=""; PREFIX=""; ON=""; UNTIL=0; KEEP=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    --base) BASE_ARG="${2:-}"; [[ -n "$BASE_ARG" ]] || { echo "control-ratchet: --base needs a commit" >&2; exit 2; }; shift 2 ;;
    --release-prefix) PREFIX="${2:-}"; [[ -n "$PREFIX" ]] || { echo "control-ratchet: --release-prefix needs the text release tags begin with" >&2; exit 2; }; shift 2 ;;
    --release-on) ON="${2:-}"; [[ -n "$ON" ]] || { echo "control-ratchet: --release-on needs the branch a release has to stand on" >&2; exit 2; }; shift 2 ;;
    --until-first-release) UNTIL=1; shift ;;
    --keep) KEEP=1; shift ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "control-ratchet: unknown arg: $1" >&2; exit 2 ;;
  esac
done
command -v git >/dev/null || { echo "control-ratchet: git unavailable" >&2; exit 2; }
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "control-ratchet: not inside a git repository" >&2; exit 2; }
fi
ROOT="$( cd "$ROOT" 2>/dev/null && pwd )" || { echo "control-ratchet: cannot enter the root" >&2; exit 2; }
( cd "$ROOT" && git rev-parse --git-dir >/dev/null 2>&1 ) || {
  echo "control-ratchet: $ROOT is not a git repository — there is no history to find a release in" >&2; exit 2; }

# A git hook exports these, and most of the git below works in another repository.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE 2>/dev/null || true

cannot() { echo "control-ratchet: $1" >&2; exit 2; }

# This guard asks git for things an older git cannot answer, and an option git
# does not know is a failure, which is not to be read as an answer.
gv="$(git --version 2>/dev/null | sed -n 's/^git version \([0-9][0-9]*\)\.\([0-9][0-9]*\).*/\1 \2/p')"
[[ -n "$gv" ]] || cannot "cannot read the version of git from what it says of itself: $(git --version 2>&1 | head -1 | cut -c1-120)"
g_major="${gv%% *}"; g_minor="${gv##* }"
if (( g_major < 2 || ( g_major == 2 && g_minor < 13 ) )); then
  cannot "git $g_major.$g_minor is older than 2.13, which this guard needs in order to find a release — refusing to report green"
fi

WORK="$(mktemp -d 2>/dev/null)" || cannot "cannot create a working directory"
finish() { if (( KEEP )); then echo "control-ratchet: kept at $WORK" >&2; else rm -rf "$WORK"; fi; }
trap finish EXIT

# Every question this guard asks of git has its exit read. Where git answers,
# an empty answer is an answer. Where git fails, the guard refuses and says
# which question it could not ask: "nothing there" is never concluded from a
# command that did not run.
#   q WHAT ARGS…   git's answer is left in $WORK/q
q() {
  local what="$1"; shift
  git -C "$ROOT" "$@" > "$WORK/q" 2> "$WORK/q.err" \
    || cannot "git could not say $what — refusing to report green on a question that was not answered: $(head -1 "$WORK/q.err" 2>/dev/null | cut -c1-200)"
}
#   is_ancestor A B   0 yes, 1 no; anything else from git is a refusal
is_ancestor() {
  local rc=0
  git -C "$ROOT" merge-base --is-ancestor "$1" "$2" 2> "$WORK/q.err" || rc=$?
  (( rc == 0 || rc == 1 )) \
    || cannot "git could not say whether $1 is in the history of $2 — refusing to report green on a question that was not answered: $(head -1 "$WORK/q.err" 2>/dev/null | cut -c1-200)"
  return $rc
}

PATH_RE='^[A-Za-z0-9._/-]+$'
PROOF_RE='^tooling/[^/]+/prove[.]sh$'
STRICTER_RE='^[^ ]+ (\[[A-Za-z0-9]+\] )?(blind|clean): '
MIN_REASON=15
SCOPED_RE='^[*] on ([A-Za-z0-9_.]+)$'
TAB="$(printf '\t')"
CR="$(printf '\r')"
WAIVERS=".fse-ratchet"

trim() { local v="$1"; v="${v#"${v%%[![:space:]]*}"}"; printf '%s' "${v%"${v##*[![:space:]]}"}"; }
squeeze() { printf '%s' "$1" | tr -s ' \t' '  ' | sed -e 's/^ //' -e 's/ $//'; }

findings=()
finding() { findings+=("$1"); }

# ---------------------------------------------------------------------------
# The waivers. Read first, because a file of them is checked whether or not
# there turns out to be a release to waive against.
# ---------------------------------------------------------------------------
W_WHERE=(); W_WHAT=(); W_USED=(); W_LINE=(); W_SYS=()
if [[ -e "$ROOT/$WAIVERS" ]]; then
  [[ -f "$ROOT/$WAIVERS" && -r "$ROOT/$WAIVERS" ]] || cannot "cannot read $WAIVERS"
  ign=0; git -C "$ROOT" check-ignore -q -- "$WAIVERS" 2> "$WORK/q.err" || ign=$?
  case "$ign" in
    0) finding "$WAIVERS is ignored by git: it is no part of the change it speaks for, and no other clone holds it" ;;
    1) : ;;
    *) cannot "git could not say whether $WAIVERS is ignored — refusing to report green on a question that was not answered: $(head -1 "$WORK/q.err" 2>/dev/null | cut -c1-200)" ;;
  esac
  n=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    n=$((n+1)); line="${line%"$CR"}"
    [[ -n "$(trim "$line")" ]] || continue
    case "$line" in '#'*) continue ;; esac
    if [[ "$line" != *"$TAB"*"$TAB"* ]]; then
      finding "$WAIVERS line $n is not <where><TAB><what the release held><TAB><why>"; continue
    fi
    w_where="${line%%"$TAB"*}"; rest="${line#*"$TAB"}"
    w_what="${rest%%"$TAB"*}";  w_why="${rest#*"$TAB"}"
    w_where="$(trim "$w_where")"; w_what="$(squeeze "$w_what")"; w_why="$(trim "$w_why")"
    if [[ -z "$w_where" || -z "$w_what" ]]; then
      finding "$WAIVERS line $n names nothing: both <where> and <what the release held> are required"; continue
    fi
    if (( ${#w_why} < MIN_REASON )); then
      finding "$WAIVERS line $n gives no reason: a waiver says why the release's proof or line no longer applies, in a sentence"; continue
    fi
    # A whole waiver written for one system. What begins as one and is not
    # one is a finding, and is not taken for a declaration of that name.
    w_sys=""
    if [[ "$w_what" == "* on" || "$w_what" == "* on "* ]]; then
      if [[ "$w_what" =~ $SCOPED_RE ]]; then w_sys="${BASH_REMATCH[1]}"
      else
        finding "$WAIVERS line $n is neither a whole waiver nor one for a system: write * for every system, or * on <system> for one, where <system> is what uname -s prints there up to its first hyphen"; continue
      fi
    fi
    dup=0
    for (( i = 0; i < ${#W_WHERE[@]}; i++ )); do
      [[ "${W_WHERE[$i]}" == "$w_where" && "${W_WHAT[$i]}" == "$w_what" ]] && dup=1
    done
    if (( dup )); then finding "$WAIVERS line $n repeats a waiver already made above it"; continue; fi
    # One thing waived whole on every system and again for one system: the
    # second says nothing the first has not, and which of them the run would
    # honour is not a question to leave to the order they are written in.
    both=""
    if [[ -n "$w_sys" || "$w_what" == "*" ]]; then
      for (( i = 0; i < ${#W_WHERE[@]}; i++ )); do
        [[ "${W_WHERE[$i]}" == "$w_where" ]] || continue
        if [[ -n "$w_sys" && "${W_WHAT[$i]}" == "*" ]] || [[ "$w_what" == "*" && -n "${W_SYS[$i]}" ]]; then both="${W_LINE[$i]}"; break; fi
      done
    fi
    if [[ -n "$both" ]]; then
      finding "$WAIVERS line $n and line $both waive $w_where whole, one on every system and one on a system by name: a waiver for every system covers each of them, so one of the two lines says nothing"; continue
    fi
    W_WHERE+=("$w_where"); W_WHAT+=("$w_what"); W_USED+=(0); W_LINE+=("$n"); W_SYS+=("$w_sys")
  done < "$ROOT/$WAIVERS"
fi
# Which system this is. Asked once, and only when a waiver names a system:
# where uname cannot say, that waiver can be neither honoured nor passed
# over, and the guard refuses.
SYSTEM=""; SYSTEM_ASKED=0
this_system() {
  (( SYSTEM_ASKED )) && return 0
  SYSTEM_ASKED=1
  SYSTEM="$(uname -s 2> "$WORK/q.err")" \
    || cannot "uname could not say which system this is, and $WAIVERS holds a waiver written for one — refusing to report green on a question that was not answered: $(head -1 "$WORK/q.err" 2>/dev/null | cut -c1-200)"
  SYSTEM="${SYSTEM%%-*}"
  [[ -n "$SYSTEM" ]] \
    || cannot "uname named no system, and $WAIVERS holds a waiver written for one — refusing to report green on a question that was not answered"
}
# waived WHERE WHAT — true, and spent, when a waiver names exactly this
waived() {
  local i
  for (( i = 0; i < ${#W_WHERE[@]}; i++ )); do
    if [[ "${W_WHERE[$i]}" == "$1" && "${W_WHAT[$i]}" == "$2" ]]; then W_USED[$i]=1; return 0; fi
  done
  return 1
}
# waived_here WHERE — true, and spent, when a waiver written for this system
# names WHERE whole. Asked only where the release does not pass against itself.
waived_here() {
  local i
  for (( i = 0; i < ${#W_WHERE[@]}; i++ )); do
    [[ -n "${W_SYS[$i]}" && "${W_WHERE[$i]}" == "$1" ]] || continue
    this_system
    if [[ "${W_SYS[$i]}" == "$SYSTEM" ]]; then W_USED[$i]=1; return 0; fi
  done
  return 1
}
# for_others WHERE — the systems other than this one that a waiver names for WHERE
for_others() {
  local i names=""
  for (( i = 0; i < ${#W_WHERE[@]}; i++ )); do
    [[ -n "${W_SYS[$i]}" && "${W_WHERE[$i]}" == "$1" ]] && names="$names ${W_SYS[$i]}"
  done
  printf '%s' "${names# }"
}
OTHER_N=0; OTHER=()
dead_waivers() {      # $1 = why none of them can be in force; $2 = held, once a release was held
  local i held whole
  for (( i = 0; i < ${#W_WHERE[@]}; i++ )); do
    (( ${W_USED[$i]} )) && continue
    if [[ "${2:-}" == "held" && -n "${W_SYS[$i]}" ]]; then
      # A waiver for one system. It names something the release holds, on
      # every system; past that it is this system's to judge or it is not.
      whole=0
      if [[ "${W_WHERE[$i]}" == "roster" ]]; then (( HAS_ROSTER )) && whole=1
      else for held in ${PROOFS[@]+"${PROOFS[@]}"}; do [[ "$held" == "${W_WHERE[$i]}" ]] && whole=1; done; fi
      if (( ! whole )); then
        finding "$WAIVERS line ${W_LINE[$i]} waives ${W_WHERE[$i]} on ${W_SYS[$i]}, and the release holds nothing by that name: a waiver for a system names a proof script the release holds, or the word roster where the release holds one"
        continue
      fi
      this_system
      if [[ "${W_SYS[$i]}" == "$SYSTEM" ]]; then
        if [[ "${W_WHERE[$i]}" == "roster" ]]; then
          finding "$WAIVERS line ${W_LINE[$i]} waives the released roster on ${W_SYS[$i]}, which is this system, and the released roster validates against its own tree here: a waiver for a system is removed once that system can read the release again"
        else
          finding "$WAIVERS line ${W_LINE[$i]} waives ${W_WHERE[$i]} on ${W_SYS[$i]}, which is this system, and it passes against its own release here: a waiver for a system is removed once that system can run the release's proofs again"
        fi
        continue
      fi
      OTHER_N=$((OTHER_N + 1)); OTHER+=("line ${W_LINE[$i]}: ${W_WHERE[$i]}, for ${W_SYS[$i]}")
      continue
    fi
    if [[ "${2:-}" == "held" && "${W_WHAT[$i]}" == "*" ]]; then
      # A whole waiver is honoured only for what this run observed.
      if [[ "${W_WHERE[$i]}" == "roster" ]] && (( HAS_ROSTER )); then
        finding "$WAIVERS line ${W_LINE[$i]} waives the released roster whole, and the release's check-gates.sh reads both rosters here: a roster is waived whole only where it cannot read its own, or this tree's"
        continue
      fi
      whole=0
      for held in ${PROOFS[@]+"${PROOFS[@]}"}; do [[ "$held" == "${W_WHERE[$i]}" ]] && whole=1; done
      if (( whole )); then
        finding "$WAIVERS line ${W_LINE[$i]} waives ${W_WHERE[$i]} whole, and it can be held line by line here: a proof script is waived whole only when it does not pass against its own release, cannot be run against this tree, or fails against it naming no declaration"
        continue
      fi
    fi
    finding "$WAIVERS line ${W_LINE[$i]} waives \"${W_WHAT[$i]}\" in ${W_WHERE[$i]}, $1"
  done
}
report_findings() {   # $1 = what the change was held against
  echo "control-ratchet: ${#findings[@]} finding(s)$1" >&2
  local f
  for f in "${findings[@]}"; do printf '  FAIL: %s\n' "$f" >&2; done
}

# ---------------------------------------------------------------------------
# The base: the release this change is held against.
# ---------------------------------------------------------------------------
HEADC="$(git -C "$ROOT" rev-parse --verify --quiet 'HEAD^{commit}' 2>/dev/null)" \
  || cannot "the repository has no commit — nothing to compare"
q "whether the working tree holds uncommitted work" status --porcelain
DIRTY=0; [[ -s "$WORK/q" ]] && DIRTY=1

# --release-on: a release is a tag on a commit that this branch holds. A tag
# placed anywhere else — on the change, or on a branch of the author's own —
# is not one.
ONC=""
if [[ -n "$ON" ]]; then
  [[ "$ON" =~ $PATH_RE ]] || cannot "--release-on takes the name of a branch, not '$ON'"
  ONC="$(git -C "$ROOT" rev-parse --verify --quiet "$ON^{commit}" 2>/dev/null)" \
    || cannot "--release-on names nothing this clone holds: $ON — a release has to stand on it, and it is not here to be read"
fi

# holds_controls REF — whether a commit holds a proof script or the roster's
# reader. Sets HOLDS_PROOFS and HOLDS_READER, and leaves the paths in $WORK/held.
holds_controls() {
  q "what $1 holds" ls-tree -r --name-only -z "$1" -- tooling FSE.md
  tr '\0' '\n' < "$WORK/q" > "$WORK/held"
  HOLDS_PROOFS=0; HOLDS_READER=0
  grep -qE "$PROOF_RE" "$WORK/held" && HOLDS_PROOFS=1
  if grep -qx 'tooling/gates/check-gates.sh' "$WORK/held" && grep -qx 'FSE.md' "$WORK/held"; then HOLDS_READER=1; fi
  return 0
}

BASE=""; BASE_NAME=""; BASE_HOW=""
if [[ -n "$BASE_ARG" ]]; then
  BASE="$(git -C "$ROOT" rev-parse --verify --quiet "$BASE_ARG^{commit}" 2>/dev/null)" \
    || cannot "--base names no commit in this repository: $BASE_ARG"
  is_ancestor "$BASE" "$HEADC" \
    || cannot "--base $BASE_ARG is not in the history of the commit being checked"
  if [[ "$BASE" == "$HEADC" ]] && (( ! DIRTY )); then
    cannot "--base $BASE_ARG is the commit being checked, and the working tree is clean — there is no change to hold against it"
  fi
  if [[ -n "$ONC" ]]; then
    is_ancestor "$BASE" "$ONC" \
      || cannot "--base $BASE_ARG is not on $ON, where --release-on says a release stands"
  fi
  BASE_NAME="$BASE_ARG"; BASE_HOW="named with --base"
else
  # A shallow clone: git keeps a file that says so, in every version.
  q "where it records a shallow clone" rev-parse --git-path shallow
  sh="$(head -1 "$WORK/q")"
  case "$sh" in /*|?:*) : ;; *) sh="$ROOT/$sh" ;; esac
  if [[ -f "$sh" ]]; then
    echo "control-ratchet: this is a shallow clone — the release this change follows may not be in it" >&2
    echo "                 refusing to report green. Fetch full history and run again, or name the release with --base." >&2
    exit 2
  fi
  [[ -z "$PREFIX" || "$PREFIX" =~ $PATH_RE ]] || cannot "--release-prefix takes plain text, not '$PREFIX'"
  dargs=(describe --tags --abbrev=0)
  largs=(tag --merged)
  [[ -n "$PREFIX" ]] && dargs+=(--match "${PREFIX}*")
  : > "$WORK/here.tags"
  if (( ! DIRTY )); then
    # the commit is the change: a tag on it is this release, not the one before
    q "which tags sit on the commit being checked" tag --points-at "$HEADC"
    cp "$WORK/q" "$WORK/here.tags"
    while IFS= read -r t; do
      [[ -n "$t" ]] && dargs+=(--exclude "$(printf '%s' "$t" | sed 's/[][\*?]/\\&/g')")
    done < "$WORK/here.tags"
  fi
  # Where a release is looked for: back from the commit being checked, or,
  # with --release-on, back from where its history and the branch's meet.
  STARTS=("$HEADC")
  if [[ -n "$ONC" ]]; then
    STARTS=(); mb=0
    git -C "$ROOT" merge-base --all "$HEADC" "$ONC" > "$WORK/q" 2> "$WORK/q.err" || mb=$?
    # 1 is git's answer that the two histories do not meet
    (( mb == 0 || mb == 1 )) \
      || cannot "git could not say where this history meets $ON — refusing to report green on a question that was not answered: $(head -1 "$WORK/q.err" 2>/dev/null | cut -c1-200)"
    while IFS= read -r m; do [[ -n "$m" ]] && STARTS+=("$m"); done < "$WORK/q"
  fi
  BASE_NAME=""; nearest=""
  for m in ${STARTS[@]+"${STARTS[@]}"}; do
    # Whether there is a release back from here is read from the tags git
    # lists, less the ones on the commit itself. Only when that list holds one
    # is git asked which is newest, and then it has to answer.
    if [[ -n "$PREFIX" ]]; then q "which tags the history holds" "${largs[@]}" "$m" -l "${PREFIX}*"
    else                        q "which tags the history holds" "${largs[@]}" "$m"; fi
    if [[ -s "$WORK/here.tags" ]]; then
      less=0; grep -vxF -f "$WORK/here.tags" "$WORK/q" > "$WORK/eligible" 2>/dev/null || less=$?
      # 1 is grep's answer that every tag in the history sits on the commit itself
      (( less <= 1 )) || cannot "the tags in this history could not be told from the ones on the commit being checked"
    else
      cp "$WORK/q" "$WORK/eligible" || cannot "cannot keep the list of tags git gave"
    fi
    [[ -s "$WORK/eligible" ]] || continue
    q "which release is the newest back from $(printf '%s' "$m" | cut -c1-12)" "${dargs[@]}" "$m"
    t="$(head -1 "$WORK/q")"
    [[ -n "$t" ]] || cannot "git named no release where its list of tags holds one"
    q "how far back $t stands" rev-list --count "refs/tags/$t..$HEADC"
    n="$(head -1 "$WORK/q")"
    [[ "$n" =~ ^[0-9]+$ ]] || cannot "git did not count how far back $t stands"
    if [[ -z "$BASE_NAME" ]] || (( n < nearest )); then BASE_NAME="$t"; nearest="$n"; fi
  done
  WHERE_TAGS="${PREFIX:+ tagged $PREFIX…}${ON:+ on $ON}"
  if [[ -z "$BASE_NAME" ]]; then
    if (( UNTIL )); then
      dead_waivers "and this history holds no release for it to waive anything of"
      if (( ${#findings[@]} > 0 )); then report_findings ""; exit 1; fi
      echo "control-ratchet: the history of the commit being checked holds no release$WHERE_TAGS, so nothing is held against this change"
      echo "control-ratchet: the roster line says so (--until-first-release) — the first release that holds them ends that, with no one having to switch this on"
      exit 0
    fi
    echo "control-ratchet: the history of the commit being checked holds no release$WHERE_TAGS — there is nothing to hold this change against" >&2
    echo "                 refusing to report green. A project that has not cut its first release says so on the" >&2
    echo "                 roster line, with --until-first-release; one that marks releases another way names one with --base." >&2
    exit 2
  fi
  BASE="$(git -C "$ROOT" rev-parse --verify --quiet "refs/tags/$BASE_NAME^{commit}" 2>/dev/null)" \
    || cannot "the tag $BASE_NAME names no commit"
  BASE_HOW="the newest release in this history${ON:+ that stands on $ON}"
fi
BASE_SHORT="$(printf '%s' "$BASE" | cut -c1-12)"
AGAINST=" — held against $BASE_NAME ($BASE_SHORT)"

# What the release holds for this guard to read.
holds_controls "$BASE"
PROOFS=()
while IFS= read -r p; do
  [[ "$p" =~ $PROOF_RE ]] || continue
  [[ "$p" =~ $PATH_RE ]] || cannot "the release holds a proof script at a path this guard will not run: $p"
  PROOFS+=("$p")
done < "$WORK/held"
HAS_ROSTER=$HOLDS_READER
if (( ${#PROOFS[@]} == 0 && ! HAS_ROSTER )); then
  # A release cut before the project held any proof or roster: an existing
  # project that adopted the methodology after it had releases. The roster line
  # that says --until-first-release covers it, as it covers a history with no
  # tag — unless an earlier release did hold them, in which case this one
  # dropped them, and that is not a first release.
  if (( UNTIL )) && [[ -z "$BASE_ARG" ]]; then
    if [[ -n "$PREFIX" ]]; then q "which tags the history holds" tag --merged "$HEADC" -l "${PREFIX}*"
    else                        q "which tags the history holds" tag --merged "$HEADC"; fi
    cp "$WORK/q" "$WORK/all.tags"
    while IFS= read -r t; do
      [[ -n "$t" && "$t" != "$BASE_NAME" ]] || continue
      if [[ -n "$ONC" ]]; then is_ancestor "refs/tags/$t^{commit}" "$ONC" || continue; fi
      holds_controls "refs/tags/$t^{commit}"
      if (( HOLDS_PROOFS )) || grep -qx 'tooling/gates/check-gates.sh' "$WORK/held"; then
        echo "control-ratchet: the newest release, $BASE_NAME ($BASE_SHORT), holds neither a proof script nor a roster, and an earlier one, $t, held them" >&2
        echo "                 A release that dropped its proofs and its roster is not a first release — refusing to report green." >&2
        echo "                 Name the release this change is to be held against with --base." >&2
        exit 2
      fi
    done < "$WORK/all.tags"
    dead_waivers "and no release in this history holds anything for it to waive"
    if (( ${#findings[@]} > 0 )); then report_findings ""; exit 1; fi
    echo "control-ratchet: the newest release in this history, $BASE_NAME ($BASE_SHORT), holds neither a proof script nor a roster, and none before it does, so nothing is held against this change"
    echo "control-ratchet: the roster line says so (--until-first-release) — the first release that holds them ends that, with no one having to switch this on"
    exit 0
  fi
  cannot "the release $BASE_NAME ($BASE_SHORT) holds neither a proof script nor a roster — there is nothing in it to hold this change against"
fi

# ---------------------------------------------------------------------------
# Two scratch trees: the release as it stood, and this tree as it stands with
# the released proof scripts in place of its own. Nothing is written to the
# repository: each tree is filled through an index file of its own.
# ---------------------------------------------------------------------------
# The scratch repositories, and the proofs run in them, must not inherit this
# machine's git configuration, for the reason the proof harness gives. One
# config file for each side, and nothing else. The repository itself is still
# read under the configuration it was reached with.
mkcfg() {
  mkdir -p "$1" 2>/dev/null && cat > "$1/.gitconfig" <<EOF
[user]
	name = ratchet
	email = ratchet@fixture.invalid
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
}
iso() { local h="$1"; shift
        env HOME="$h" XDG_CONFIG_HOME="$h/.config" GIT_CONFIG_GLOBAL="$h/.gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 "$@"; }
mkcfg "$WORK/home-a" || cannot "cannot write a git configuration for the scratch trees"
mkcfg "$WORK/home-b" || cannot "cannot write a git configuration for the scratch trees"

GD="$(git -C "$ROOT" rev-parse --absolute-git-dir 2>/dev/null)" || cannot "cannot find the repository's git directory"
export_commit() {     # $1 = a commit, $2 = a directory to fill with its tree
  mkdir -p "$2" 2>/dev/null || return 1
  rm -f "$WORK/export.idx"
  GIT_DIR="$GD" GIT_WORK_TREE="$2" GIT_INDEX_FILE="$WORK/export.idx" git read-tree "$1" >/dev/null 2>&1 || return 1
  # A file kept in large-file storage is laid out as its pointer: the filter
  # that would fetch it is told not to, so this reaches no network.
  GIT_DIR="$GD" GIT_WORK_TREE="$2" GIT_INDEX_FILE="$WORK/export.idx" GIT_LFS_SKIP_SMUDGE=1 \
    git -c core.autocrlf=false checkout-index -a -f >/dev/null 2>&1 || return 1
}
commit_tree() {       # $1 = a filled directory, $2 = its side
  iso "$WORK/home-$2" git -C "$1" init -q . >/dev/null 2>&1 \
    && iso "$WORK/home-$2" git -C "$1" add -A -f . >/dev/null 2>&1 \
    && iso "$WORK/home-$2" git -C "$1" commit -q --allow-empty -m "the tree the released proofs are run against" >/dev/null 2>&1
}

A="$WORK/a"; B="$WORK/b"
export_commit "$BASE" "$A"  || cannot "cannot lay out the release $BASE_NAME in a scratch tree"
export_commit "$HEADC" "$B" || cannot "cannot lay out the commit being checked in a scratch tree"
if (( DIRTY )); then
  # the working tree is what a session would commit, so it is what is held
  q "which files differ from the commit being checked" diff --name-only --no-renames -z HEAD
  cp "$WORK/q" "$WORK/changed.z"
  q "which files the commit does not hold yet" ls-files --others --exclude-standard -z
  cat "$WORK/q" >> "$WORK/changed.z"
  # What the working tree no longer holds as a file goes first, so that a
  # directory which became a file, or a file which became a directory, is
  # laid out as what it now is.
  while IFS= read -r -d '' f; do
    [[ -n "$f" ]] || continue
    if [[ -f "$ROOT/$f" || -L "$ROOT/$f" ]]; then continue; fi
    if [[ -f "$B/$f" || -L "$B/$f" ]]; then
      rm -f "$B/$f" || cannot "cannot remove $f from the scratch tree, where the working tree no longer holds it as a file"
    fi
  done < "$WORK/changed.z"
  while IFS= read -r -d '' f; do
    [[ -n "$f" ]] || continue
    [[ -f "$ROOT/$f" || -L "$ROOT/$f" ]] || continue
    d="$B/$f"
    if [[ -d "$d" && ! -L "$d" ]]; then
      # a directory that became a file: what it held was removed above
      find "$d" -depth -type d -exec rmdir {} \; 2>/dev/null
      [[ ! -e "$d" ]] || cannot "cannot lay out $f as the file the working tree holds, where the commit holds a directory"
    fi
    mkdir -p "${d%/*}" 2>/dev/null
    cp -Pp "$ROOT/$f" "$d" 2>/dev/null || cannot "cannot copy $f from the working tree into the scratch tree"
  done < "$WORK/changed.z"
fi
for p in ${PROOFS[@]+"${PROOFS[@]}"}; do
  d="$B/$p"; mkdir -p "${d%/*}" 2>/dev/null || cannot "cannot place the released $p in the scratch tree"
  git -C "$ROOT" show "$BASE:$p" > "$d" 2>/dev/null || cannot "cannot read $p as released at $BASE_NAME"
done
commit_tree "$A" a || cannot "cannot commit the scratch tree holding the release"
commit_tree "$B" b || cannot "cannot commit the scratch tree holding this change"

# ---------------------------------------------------------------------------
# The released proofs, run against both, at the same time.
# ---------------------------------------------------------------------------
run_side() {          # $1 = tree, $2 = side
  local i=0 p
  for p in "${PROOFS[@]}"; do
    i=$((i+1))
    ( cd "$1" && iso "$WORK/home-$2" "$BASH" "$p" ) > "$WORK/$2.$i.out" 2> "$WORK/$2.$i.err" < /dev/null
    echo "$?" > "$WORK/$2.$i.rc"
  done
}
ok_lines() { sed -n -E '/^  ok /{ s/^  ok +//; s/[[:space:]]+/ /g; s/ $//; p; }' "$1"; }
count()    { awk 'length($0) > 0 { n++ } END { print n + 0 }' "$1"; }
first_words() { grep -v '^[[:space:]]*$' "$@" 2>/dev/null | head -2 | cut -c1-160 | tr '\n' ' '; }

decl_total=0; lost_total=0; stricter_n=0; waived_n=0; whole_n=0; silent_n=0
STRICTER=(); WHOLE=()
if (( ${#PROOFS[@]} > 0 )); then
  run_side "$A" a & pid_a=$!
  run_side "$B" b & pid_b=$!
  wait "$pid_a"; wait "$pid_b"

  i=0
  for p in "${PROOFS[@]}"; do
    i=$((i+1))
    rc_a="$(cat "$WORK/a.$i.rc" 2>/dev/null)"; rc_b="$(cat "$WORK/b.$i.rc" 2>/dev/null)"
    ok_lines "$WORK/a.$i.out" > "$WORK/a.$i.ok" || cannot "cannot read what $p printed against its release"
    ok_lines "$WORK/b.$i.out" > "$WORK/b.$i.ok" || cannot "cannot read what $p printed against this tree"
    n_a="$(count "$WORK/a.$i.ok")" && [[ "$n_a" =~ ^[0-9]+$ ]] || cannot "cannot count what $p declared against its release"
    if [[ "$rc_a" != "0" ]]; then
      # A release cannot be edited, so no change can clear this. The one way
      # on is to say, in the change, that these proofs are no longer held.
      if waived "$p" "*"; then
        whole_n=$((whole_n + 1)); WHOLE+=("$p: does not pass against its own release on this system (exit ${rc_a:-none})")
        continue
      fi
      if waived_here "$p"; then
        whole_n=$((whole_n + 1)); WHOLE+=("$p: does not pass against its own release on this system (exit ${rc_a:-none}) — waived for $SYSTEM and for no other system")
        continue
      fi
      sys_here="$(uname -s 2>/dev/null)"; sys_here="${sys_here%%-*}"
      echo "control-ratchet: the proofs released at $BASE_NAME do not pass against the guards released with them, on this system, now" >&2
      echo "                 $p exits ${rc_a:-with nothing} there: $(first_words "$WORK/a.$i.err" "$WORK/a.$i.out")" >&2
      echo "                 They can show nothing about this change — refusing to report green." >&2
      echo "                 If no system can run them any longer, say so in $WAIVERS: $p<TAB>*<TAB>why. Nothing they held is then held." >&2
      echo "                 If this system cannot and others can, say it for this one: $p<TAB>* on ${sys_here:-<what uname -s prints here>}<TAB>why. Nothing they held is then held here." >&2
      others="$(for_others "$p")"
      [[ -n "$others" ]] && echo "                 $WAIVERS holds a waiver of them for another system ($others). It is not read on this one${sys_here:+, which is $sys_here}." >&2
      exit 2
    fi
    if (( n_a == 0 )); then
      # Proofs that print no declaration are held by their exit: they pass
      # against the release, and they are to pass against this tree.
      silent_n=$((silent_n + 1))
      if [[ "$rc_b" != "0" ]]; then
        if waived "$p" "*"; then
          whole_n=$((whole_n + 1)); WHOLE+=("$p: prints no declaration, passes against its release and exits ${rc_b:-none} against this tree")
        else
          finding "$p — passes against its release and exits ${rc_b:-with nothing} against this tree. It prints no declaration, so it is held by its exit alone, and is waived whole or not at all: $(first_words "$WORK/b.$i.err" "$WORK/b.$i.out")"
        fi
      fi
      continue
    fi
    decl_total=$((decl_total + n_a))
    # every line the release confirmed, less every line this tree confirms
    awk 'pass == 1 { n[$0]++; if (!($0 in seen)) { seen[$0] = 1; line[++k] = $0 } next }
         pass == 2 { n[$0]-- }
         END { for (j = 1; j <= k; j++) for (c = n[line[j]]; c > 0; c--) print line[j] }' \
        pass=1 "$WORK/a.$i.ok" pass=2 "$WORK/b.$i.ok" > "$WORK/lost.$i" \
      || cannot "the declarations of $p could not be compared"
    n_lost="$(count "$WORK/lost.$i")" && [[ "$n_lost" =~ ^[0-9]+$ ]] || cannot "cannot count what $p no longer confirms"
    lost_total=$((lost_total + n_lost))

    if [[ "$rc_b" != "0" && "$rc_b" != "1" ]]; then
      # the released proofs did not run to their end against this tree
      if waived "$p" "*"; then
        waived_n=$((waived_n + n_lost)); whole_n=$((whole_n + 1))
        WHOLE+=("$p: cannot be run against this tree (exit ${rc_b:-none}) — $n_lost of the $n_a declaration(s) it made")
      else
        finding "$p — ran against the release and could not be run against this tree (exit ${rc_b:-none}): $(first_words "$WORK/b.$i.err" "$WORK/b.$i.out")— $n_lost of the $n_a declaration(s) it made are unaccounted for"
      fi
      continue
    fi
    weaker_here=0
    while IFS= read -r d; do
      [[ -n "$d" ]] || continue
      if [[ "$d" =~ $STRICTER_RE ]]; then
        stricter_n=$((stricter_n + 1)); STRICTER+=("$p: $d")
      elif waived "$p" "$d"; then
        waived_n=$((waived_n + 1))
      else
        weaker_here=$((weaker_here + 1))
        finding "$p — the release confirmed \"$d\", and against this tree it is not confirmed"
      fi
    done < "$WORK/lost.$i"
    if [[ "$rc_b" == "1" ]] && (( n_lost == 0 )); then
      # A check that prints nothing when it holds. It has no name to be waived by.
      if waived "$p" "*"; then
        whole_n=$((whole_n + 1)); WHOLE+=("$p: fails against this tree on a check that names no declaration; every line it confirmed at the release is confirmed here")
      else
        finding "$p — exits 1 against this tree, and every line it confirmed at the release is confirmed here: something failed that printed no line of its own, and is waived with the script, whole, or not at all: $(first_words "$WORK/b.$i.err")"
      fi
    fi
  done
fi

# ---------------------------------------------------------------------------
# The released roster, read by the release's own check-gates.sh.
# ---------------------------------------------------------------------------
r_total=0; r_changed=0; r_waived=0; ROSTER_WHOLE=0; ROSTER_HERE=0; OWN_READER=0
if (( HAS_ROSTER )); then
  if ! ( cd "$A" && iso "$WORK/home-a" "$BASH" tooling/gates/check-gates.sh --emit ) > "$WORK/base.roster" 2> "$WORK/base.roster.err" < /dev/null; then
    # As with released proofs that do not pass: no change can clear this.
    if waived roster "*"; then
      ROSTER_WHOLE=1
    elif waived_here roster; then
      ROSTER_WHOLE=1; ROSTER_HERE=1
    else
      sys_here="$(uname -s 2>/dev/null)"; sys_here="${sys_here%%-*}"
      echo "control-ratchet: the roster released at $BASE_NAME does not validate against its own tree here: $(first_words "$WORK/base.roster.err")" >&2
      echo "                 It cannot be held against this change — refusing to report green." >&2
      echo "                 If no system can read it any longer, say so in $WAIVERS: roster<TAB>*<TAB>why. Nothing it listed is then held." >&2
      echo "                 If this system cannot and others can, say it for this one: roster<TAB>* on ${sys_here:-<what uname -s prints here>}<TAB>why. Nothing it listed is then held here." >&2
      others="$(for_others roster)"
      [[ -n "$others" ]] && echo "                 $WAIVERS holds a waiver of it for another system ($others). It is not read on this one${sys_here:+, which is $sys_here}." >&2
      exit 2
    fi
  fi
  # Both rosters are read by the release's check-gates.sh: what judges the
  # change comes from the release, as its proofs do. The change's own copy is
  # consulted only to tell a roster the release could not have read from one
  # that is wrong, and is believed only where the change says so by name.
  COMPARE=0
  if (( ROSTER_WHOLE )); then
    :
  elif "$BASH" "$A/tooling/gates/check-gates.sh" --root "$ROOT" --emit > "$WORK/head.roster" 2> "$WORK/head.roster.err" < /dev/null; then
    COMPARE=1
  elif [[ -f "$ROOT/tooling/gates/check-gates.sh" ]] \
       && "$BASH" "$ROOT/tooling/gates/check-gates.sh" --root "$ROOT" --emit > "$WORK/head.own" 2> "$WORK/head.own.err" < /dev/null; then
    if waived roster "*"; then
      OWN_READER=1; COMPARE=1
      cp "$WORK/head.own" "$WORK/head.roster" || cannot "cannot keep this tree's own reading of its roster"
    else
      finding "roster — the release's check-gates.sh cannot read this tree's roster, and this tree's own can: $(first_words "$WORK/head.roster.err")— a roster the release could not have read is read by this tree's own check-gates.sh only where the change says so: roster<TAB>*<TAB>why"
    fi
  else
    echo "control-ratchet: this tree's roster does not validate, so it cannot be held against the release's" >&2
    echo "                 the release's check-gates.sh says why: $(first_words "$WORK/head.roster.err")" >&2
    exit 2
  fi
  if (( COMPARE )); then
    awk '
      BEGIN { FS = "\t" }
      pass == 1 {
        if ($1 == "E") bE = $2
        else if ($1 == "X") { bXk = $2; bXv = $3 }
        else if ($1 == "G") { nb++; bw[nb] = $2; bs[nb] = $3; ba[nb] = $4 }
        next
      }
      pass == 2 {
        if ($1 == "E") hE = $2
        else if ($1 == "X") { hXk = $2; hXv = $3 }
        else if ($1 == "G") {
          # one line for each script and its arguments: check-gates.sh refuses a second
          hw[$3 SUBSEP $4] = $2
          hl[$3] = (($3 in hl) ? hl[$3] " | " : "") "gate " $2 " " $3 ($4 != "" ? " " $4 : "")
        }
        else if ($1 == "O") hoff[$2] = $3
        next
      }
      function runs(side, where) { return where == "all" || where == side }
      END {
        if (bE != "") {
          total++
          if (hE != bE) print "entry " bE "\t" "this roster names another entry point: " (hE == "" ? "none" : hE)
        }
        if (bXk == "file") {
          total++
          if (!(hXk == "file" && hXv == bXv))
            print "enforced-by " bXv "\t" "this roster says: enforced-by " (hXk == "file" ? hXv : "none: " hXv)
        }
        for (i = 1; i <= nb; i++) {
          total++
          text = "gate " bw[i] " " bs[i] (ba[i] != "" ? " " ba[i] : "")
          k = bs[i] SUBSEP ba[i]
          if (k in hw) {
            miss = ""
            if (runs("session", bw[i]) && !runs("session", hw[k])) miss = "the session"
            if (runs("ci", bw[i]) && !runs("ci", hw[k])) miss = (miss == "" ? "" : miss " or ") "the enforcement point"
            if (miss != "") print text "\t" "no longer run by " miss ": this roster says gate " hw[k]
          }
          else if (bs[i] in hoff) print text "\t" "switched off since the release, with the reason: " hoff[bs[i]]
          else if (bs[i] in hl)   print text "\t" "this roster runs it differently: " hl[bs[i]]
          else                    print text "\t" "it is not on this roster"
        }
        print "#total\t" total + 0
      }' pass=1 "$WORK/base.roster" pass=2 "$WORK/head.roster" > "$WORK/roster.diff" \
      || cannot "the two rosters could not be compared"
    while IFS= read -r line; do
      [[ -n "$line" ]] || continue
      what="${line%%"$TAB"*}"; why="${line#*"$TAB"}"
      if [[ "$what" == "#total" ]]; then r_total="$why"; continue; fi
      what="$(squeeze "$what")"
      r_changed=$((r_changed + 1))
      if waived roster "$what"; then
        r_waived=$((r_waived + 1))
      else
        finding "roster — the release ran \"$what\": $why"
      fi
    done < "$WORK/roster.diff"
  fi
fi

dead_waivers "and nothing by that name is lost against $BASE_NAME — a waiver that waives nothing is removed" held

# ---------------------------------------------------------------------------
# Report. What was held, and how much of it, is said whichever way the run
# ends: on a run with findings it follows them.
# ---------------------------------------------------------------------------
account() {
  local tree whole silent reader
  if (( DIRTY )); then tree="the working tree as it stands, uncommitted work included"; else tree="commit $(printf '%s' "$HEADC" | cut -c1-12)"; fi
  echo "control-ratchet: $tree$AGAINST, $BASE_HOW"
  if (( ${#PROOFS[@]} > 0 )); then
    whole="";  (( whole_n > 0 ))  && whole=" ($whole_n released proof script(s) waived whole)"
    silent=""; (( silent_n > 0 )) && silent="; $silent_n of the scripts print no declaration and are held by their exit alone"
    echo "control-ratchet: proofs — ${#PROOFS[@]} released script(s), $decl_total declaration(s) they confirm against their own release: $((decl_total - lost_total)) confirmed against this tree, $stricter_n now stricter, $waived_n waived$whole$silent"
  else
    echo "control-ratchet: proofs — the release holds no proof script"
  fi
  if (( ROSTER_WHOLE && ROSTER_HERE )); then
    echo "control-ratchet: roster — the released roster does not validate against its own tree here, and is waived whole for $SYSTEM and for no other system: nothing it listed is held here"
  elif (( ROSTER_WHOLE )); then
    echo "control-ratchet: roster — the released roster does not validate against its own tree here, and is waived whole: nothing it listed is held"
  elif (( HAS_ROSTER )); then
    reader=""; (( OWN_READER )) && reader="; this tree's roster was read by its own check-gates.sh, as waived: the release's cannot read it"
    echo "control-ratchet: roster — $r_total released line(s): $((r_total - r_changed)) run as the release ran them, $r_waived changed and waived$reader"
  else
    echo "control-ratchet: roster — the release holds none"
  fi
  if (( OTHER_N > 0 )); then
    echo "control-ratchet: waivers — $OTHER_N written for another system and not read on this one, which is $SYSTEM: what they name is held here in full"
    local o; for o in "${OTHER[@]}"; do printf '  %s\n' "$o"; done
  fi
}
if (( ${#STRICTER[@]} > 0 )); then
  echo "control-ratchet: stricter than the release — a blind form now caught, or a clean case now refused. Listed, not a finding:"
  for s in "${STRICTER[@]}"; do printf '  %s\n' "$s"; done
fi
if (( ${#WHOLE[@]} > 0 )); then
  echo "control-ratchet: waived whole — what these released proofs held is not held against this change:"
  for s in "${WHOLE[@]}"; do printf '  %s\n' "$s"; done
fi
if (( ${#findings[@]} > 0 )); then
  report_findings "$AGAINST"
  echo "" >&2
  echo "A released control that no longer fires is a guard that became weaker, whatever the" >&2
  echo "change's own proofs say: those travel with the change, and these do not. Restore what" >&2
  echo "the release held, or state why it no longer applies, one line each, in $WAIVERS:" >&2
  echo "  <the proof script, or the word roster><TAB><what the release held, as quoted above><TAB><why>" >&2
  echo "" >&2
  account >&2
  exit 1
fi

account
exit 0

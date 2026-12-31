#!/usr/bin/env bash
# ============================================================================
# run-gates — the one entry point that runs the gate roster   (USO 20)
# ----------------------------------------------------------------------------
# Universal Standing Order 20: the checks a project relies on are one declared
# list with one entry point, used unchanged by the session and by the
# enforcement point. This is that entry point. The list is the `gates` block in
# the project layer of FSE.md; check-gates.sh, beside this file, holds it
# against the repository.
#
# What it does, in order:
#   1. refuses a shallow clone — the gates that read history cannot see theirs
#   2. validates the roster with check-gates.sh and runs nothing if that fails:
#      an unvalidated roster is not run
#   3. confirms it is itself the entry point the roster names
#   4. runs every gate for this side, each as words under this interpreter with
#      stdin closed, and keeps going after a failure so that one run shows all
#      of them
#   5. prints what passed, what failed, what could not run, what the other side
#      runs instead, what is switched off and why, and where the independent
#      run is defined
#
# A gate line is never handed to a shell. Its script is started directly with
# its arguments as separate words, so nothing written on the roster can chain a
# command or discard a result.
#
# The side is `ci` where the environment says CI=true and `session` everywhere
# else; --where overrides it. A session-side run is preparation, not evidence:
# the session can alter anything this script reads, this script included. The
# evidence is the enforcement point's own record against the commit.
#
# The locale. This script reads under the C locale, as every guard beside it
# does, so that what it reads does not depend on how the shell that started it
# was set up. A gate is started under the locale this script was itself given,
# not under its own: a project's own check on the roster may need the locale
# it has, and each guard carried under tooling/ sets its own.
#
# Usage:  run-gates.sh [--where session|ci] [--root DIR] [--list]
#         --list   print what this side would run, and run none of it
# Exit:   0 every gate passed | 1 a gate found something | 2 the roster could
#         not be run, or a gate could not
# ============================================================================
GIVEN_LC_ALL="${LC_ALL-}"; GIVEN_LC_ALL_SET="${LC_ALL+set}"     # kept for the gates; see the header
set -u
export LC_ALL=C

SELF="$0"                      # resolved now, before any change of directory
case "$SELF" in /*|[A-Za-z]:[\\/]*) ;; *) SELF="$(pwd)/$SELF" ;; esac

ROOT=""; SIDE=""; LIST=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)  ROOT="${2:-}"; shift 2 ;;
    --where) SIDE="${2:-}"; shift 2 ;;
    --list)  LIST=1; shift ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "run-gates: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$SIDE" ]]; then
  case "${CI:-}" in true|TRUE|1) SIDE="ci" ;; *) SIDE="session" ;; esac
fi
case "$SIDE" in session|ci) ;; *) echo "run-gates: --where is session or ci, not '$SIDE'" >&2; exit 2 ;; esac

if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "run-gates: not inside a git repository" >&2; exit 2; }
fi
cd "$ROOT" 2>/dev/null || { echo "run-gates: cannot enter $ROOT" >&2; exit 2; }
git rev-parse --git-dir >/dev/null 2>&1 || { echo "run-gates: $ROOT is not a git repository" >&2; exit 2; }
ROOT="$(pwd)"

HERE="$(cd "$(dirname "$SELF")" 2>/dev/null && pwd)" || { echo "run-gates: cannot locate its own directory" >&2; exit 2; }
CHECK="$HERE/check-gates.sh"
[[ -r "$CHECK" ]] || { echo "run-gates: check-gates.sh is not beside the entry point ($HERE)" >&2; exit 2; }

commit="$(git rev-parse --short=12 HEAD 2>/dev/null)" || commit="(no commit)"
dirty=""; [[ -n "$(git status --porcelain 2>/dev/null | head -1)" ]] && dirty=" + uncommitted changes"
echo "run-gates: side=$SIDE  commit=$commit$dirty"
awk_id="$(awk --version 2>/dev/null </dev/null | head -1)"
[[ -n "$awk_id" ]] || awk_id="$(awk -W version 2>/dev/null </dev/null | head -1)"
echo "run-gates: bash ${BASH_VERSION:-?}  |  $(git --version 2>/dev/null)  |  ${awk_id:-awk (version not reported)}  |  $(uname -s 2>/dev/null) $(uname -r 2>/dev/null)"
if [[ -n "$GIVEN_LC_ALL_SET" ]]; then given_shown="$GIVEN_LC_ALL"; else given_shown="(not set)"; fi
echo "run-gates: started under LC_ALL=$given_shown LANG=${LANG-(not set)} — each gate is started under the same"

if [[ "$(git rev-parse --is-shallow-repository 2>/dev/null)" == "true" || -f "$(git rev-parse --git-dir 2>/dev/null)/shallow" ]]; then
  echo "run-gates: this is a shallow clone — the gates that read history cannot see theirs." >&2
  echo "           Fetch full history and run again. Refusing to report green." >&2
  exit 2
fi

RECORDS="$("$BASH" "$CHECK" --root "$ROOT" --emit)"; rc=$?
if (( rc != 0 )); then
  echo "" >&2
  echo "run-gates: the roster did not validate (check-gates exit $rc) — no gate was run." >&2
  (( rc == 1 )) && exit 1
  exit 2
fi

entry=""; xkind=""; xval=""
G_WHERE=(); G_PATH=(); G_ARGS=(); n_gate=0
O_PATH=(); O_WHY=(); n_off=0
while IFS=$'\t' read -r kind a b c; do
  case "$kind" in
    E) entry="$a" ;;
    X) xkind="$a"; xval="$b" ;;
    G) G_WHERE+=("$a"); G_PATH+=("$b"); G_ARGS+=("${c:-}"); n_gate=$((n_gate+1)) ;;
    O) O_PATH+=("$a"); O_WHY+=("$b"); n_off=$((n_off+1)) ;;
  esac
done <<< "$RECORDS"

if ! [[ -n "$entry" && "$ROOT/$entry" -ef "$SELF" ]]; then
  echo "run-gates: the roster names '$entry' as the entry point, and this is not that file." >&2
  echo "           A copy of the runner is not the runner. Refusing to run." >&2
  exit 2
fi

# No check here for a side with nothing to run: check-gates has already refused
# a roster that leaves either side empty, so the condition cannot reach this
# line, and a branch that can never fire can never be shown to work.

if (( LIST )); then
  i=0; while (( i < n_gate )); do
    if [[ "${G_WHERE[$i]}" == "all" || "${G_WHERE[$i]}" == "$SIDE" ]]; then
      echo "  run   ${G_PATH[$i]}${G_ARGS[$i]:+ ${G_ARGS[$i]}}"
    else
      echo "  skip  ${G_PATH[$i]}${G_ARGS[$i]:+ ${G_ARGS[$i]}}   (${G_WHERE[$i]} side only)"
    fi
    i=$((i+1))
  done
  i=0; while (( i < n_off )); do echo "  off   ${O_PATH[$i]}   (${O_WHY[$i]})"; i=$((i+1)); done
  exit 0
fi

R_CODE=(); R_SECS=(); ran=0; failed=0; broke=0
i=0
while (( i < n_gate )); do
  if [[ "${G_WHERE[$i]}" != "all" && "${G_WHERE[$i]}" != "$SIDE" ]]; then
    R_CODE+=("skip"); R_SECS+=(0); i=$((i+1)); continue
  fi
  set -f; argv=(${G_ARGS[$i]}); set +f           # the arguments, as words; never globbed, never evaluated
  echo ""
  echo "== ${G_PATH[$i]}${G_ARGS[$i]:+ ${G_ARGS[$i]}}"
  t0=$SECONDS
  # Started under the locale this script was given. `env` hands the value over
  # without this shell adopting it; where none was given, none is handed on.
  if [[ -n "$GIVEN_LC_ALL_SET" ]]; then
    env "LC_ALL=$GIVEN_LC_ALL" "$BASH" "$ROOT/${G_PATH[$i]}" ${argv[@]+"${argv[@]}"} </dev/null
  else
    ( unset LC_ALL; exec "$BASH" "$ROOT/${G_PATH[$i]}" ${argv[@]+"${argv[@]}"} </dev/null )
  fi
  code=$?
  R_CODE+=("$code"); R_SECS+=($((SECONDS - t0))); ran=$((ran+1))
  if   (( code == 1 )); then failed=$((failed+1))
  elif (( code != 0 )); then broke=$((broke+1)); fi
  i=$((i+1))
done

echo ""
echo "== summary   side=$SIDE  commit=$commit$dirty"
i=0
while (( i < n_gate )); do
  name="${G_PATH[$i]}${G_ARGS[$i]:+ ${G_ARGS[$i]}}"
  case "${R_CODE[$i]}" in
    skip) printf '  skip   %s   (%s side only)\n' "$name" "${G_WHERE[$i]}" ;;
    0)    printf '  pass   %s   %ss\n' "$name" "${R_SECS[$i]}" ;;
    1)    printf '  FAIL   %s   %ss\n' "$name" "${R_SECS[$i]}" ;;
    *)    printf '  BROKE  %s   exit %s — it could not run\n' "$name" "${R_CODE[$i]}" ;;
  esac
  i=$((i+1))
done
i=0; while (( i < n_off )); do printf '  off    %s   (%s)\n' "${O_PATH[$i]}" "${O_WHY[$i]}"; i=$((i+1)); done

if [[ "$xkind" == "file" ]]; then
  echo "  enforced by $xval"
else
  echo "  NOT INDEPENDENTLY ENFORCED — $xval"
  echo "  Every result above is session-run. That declaration is not compliance."
fi

echo ""
if (( failed + broke > 0 )); then
  echo "run-gates: $ran gate(s) run on the $SIDE side — $failed failed, $broke could not run" >&2
  (( failed > 0 )) && exit 1
  exit 2
fi
if [[ "$SIDE" == "session" ]]; then
  echo "run-gates: $ran gate(s) run on the session side, all passed. This is preparation, not evidence:"
  echo "           the evidence is the enforcement point's own run against the commit."
else
  echo "run-gates: $ran gate(s) run on the ci side, all passed."
fi
exit 0

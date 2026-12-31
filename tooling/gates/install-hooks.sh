#!/usr/bin/env bash
# ============================================================================
# install-hooks — mount the pre-push hook, or say whether it is mounted
# ----------------------------------------------------------------------------
# A hook that is described as mounted and is not is a control nobody has. This
# repository shipped a secret-scanning hook in fourteen releases, v1.3.0 through
# v1.13.1, and when this script was written the clone those releases were cut
# from had none mounted. So mounting is one command, and whether it is mounted
# is a check on the gate roster's session side.
#
# The hook it writes is a few fixed lines that call scripts the repository
# tracks: the secret scan over what the push would publish, then the session
# side of the gate roster. Because the hook itself holds no logic, an update to
# either script reaches every clone without reinstalling.
#
# It is preparation, not evidence. A hook lives in the clone: `git push
# --no-verify` skips it and anyone with the clone can remove it. What binds is
# the run on the enforcement point (Universal Standing Order 20).
#
# Without --check it mounts the hook. It replaces a hook this script wrote and
# refuses to touch one it did not: someone else's hook is theirs to chain.
#
# --check fails when:
#   - no pre-push hook is mounted where this clone's git looks for hooks
#   - one is mounted that this script did not write, or that has been edited
#     since — the file is compared byte for byte
#   - it is not executable
#   - a script it calls is missing
#
# What --check cannot see is declared with the roster guard, in
# check-gates.sh beside this file, form [B8].
#
# Usage:  install-hooks.sh [--check] [--root DIR]
# Exit:   0 mounted | 1 not mounted as shipped, or a foreign hook is in the way
#         | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ROOT=""; CHECK=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)  ROOT="${2:-}"; shift 2 ;;
    --check) CHECK=1; shift ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "install-hooks: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "install-hooks: not inside a git work tree" >&2; exit 2; }
fi
cd "$ROOT" 2>/dev/null || { echo "install-hooks: cannot enter $ROOT" >&2; exit 2; }
git rev-parse --git-dir >/dev/null 2>&1 || { echo "install-hooks: $ROOT is not a git repository" >&2; exit 2; }

# Where this clone's git looks for hooks: core.hooksPath where it is set, the
# repository's own hooks directory where it is not.
HOOKS="$(git rev-parse --git-path hooks 2>/dev/null)" || { echo "install-hooks: cannot locate the hooks directory" >&2; exit 2; }
HOOK="$HOOKS/pre-push"
MARK='# fse-hook 1'
SCAN="tooling/secret-scan/pre-push.sh"
RUN="tooling/gates/run-gates.sh"

shim() {
  cat <<'HOOK_EOF'
#!/bin/sh
# fse-hook 1 — written by tooling/gates/install-hooks.sh. Reinstall it; do not edit it.
# Runs before a push leaves this clone: the secret scan over what the push would
# publish, then the session side of the gate roster. It is preparation, not
# evidence — a hook lives in the clone and binds nobody who can remove it.
root="$(git rev-parse --show-toplevel)" || exit 2
bash "$root/tooling/secret-scan/pre-push.sh" "$@" || exit 1
exec bash "$root/tooling/gates/run-gates.sh" --where session </dev/null
HOOK_EOF
}

if (( CHECK )); then
  problems=()
  if [[ ! -e "$HOOK" ]]; then
    problems+=("no pre-push hook is mounted at $HOOK")
  elif ! grep -qF "$MARK" "$HOOK" 2>/dev/null; then
    problems+=("the pre-push hook at $HOOK is not the one this repository ships")
  else
    [[ "$(cat "$HOOK")" == "$(shim)" ]] || problems+=("the pre-push hook at $HOOK has been edited since it was mounted, or is an older one")
    [[ -x "$HOOK" ]] || problems+=("the pre-push hook at $HOOK is not executable, so git will not run it")
  fi
  for s in "$SCAN" "$RUN"; do
    [[ -f "$ROOT/$s" ]] || problems+=("the hook calls $s, which is not in this repository")
  done
  if ((${#problems[@]})); then
    echo "install-hooks: the pre-push hook is not mounted as shipped" >&2
    for p in "${problems[@]}"; do echo "  FAIL: $p" >&2; done
    echo "" >&2
    echo "Mount it with:  bash tooling/gates/install-hooks.sh" >&2
    exit 1
  fi
  echo "install-hooks: pre-push hook mounted at $HOOK, unmodified — it is preparation, not evidence"
  exit 0
fi

for s in "$SCAN" "$RUN"; do
  [[ -f "$ROOT/$s" ]] || { echo "install-hooks: $s is not in this repository — nothing for the hook to call" >&2; exit 2; }
done
if [[ -e "$HOOK" ]] && ! grep -qF "$MARK" "$HOOK" 2>/dev/null; then
  echo "install-hooks: a pre-push hook this script did not write is already at $HOOK" >&2
  echo "               It is left untouched. To run both, call these from yours, in this order:" >&2
  echo "                 bash \"\$(git rev-parse --show-toplevel)/$SCAN\" \"\$@\" || exit 1" >&2
  echo "                 bash \"\$(git rev-parse --show-toplevel)/$RUN\" --where session </dev/null || exit 1" >&2
  echo "               --check will go on reporting it as not the shipped hook, which is true." >&2
  exit 1
fi
mkdir -p "$HOOKS" 2>/dev/null || { echo "install-hooks: cannot create $HOOKS" >&2; exit 2; }
shim > "$HOOK" || { echo "install-hooks: cannot write $HOOK" >&2; exit 2; }
chmod +x "$HOOK" 2>/dev/null || true
echo "install-hooks: pre-push hook mounted at $HOOK"
echo "               It runs the secret scan over each push, then the session side of the gate roster."
exit 0

#!/usr/bin/env bash
# ============================================================================
# check-mcp-audit — connector registry enforcement (USO 18 / FSE_MCP.md)
# ----------------------------------------------------------------------------
# A connector runs beside the agent with the agent's own reach, and its output
# enters the session as content. Under USO 18 that output is untrusted input;
# under FSE_MCP.md the connector itself is a registered, pinned dependency.
# This check compares the project's AI-client configuration against the
# registry and fails when they disagree.
#
# Fails (exit 1) when a server is enabled in configuration and either absent
# from FSE_MCP.md or registered without a pin. A floating ref - latest, a branch
# name, a bare tag like stable - is not a pin: what was approved is not what
# will run.
#
# Fails loudly (exit 2) rather than skipping: not a repo, no configuration
# surface to read at all, or a registry that declares servers but cannot be
# parsed. A gate that cannot see its subject must not report green. Finding
# configuration files that declare zero servers is NOT that case - it is a
# clean result, and it says so with the count it checked.
#
# Project-local configuration is read by default. A client configuration living
# outside the project - claude_desktop_config.json under the user profile, for
# instance - is read only when named explicitly with --client-config, so the
# audit never goes looking through a user profile on its own.
#
# Blind spot (USO 14):
#   - [B1] JSON is matched by pattern, not parsed. A server key that appears inside
#     a string value, or a configuration written on one line, can be read
#     wrongly in either direction;
#   - [B2] only project-local configuration is read unless --client-config names
#     another file, so an unnamed client config is invisible;
#   - [B3 unprovable: a running process is not a file a fixture can plant] it reads configuration, never what is actually running. A connector
#     started outside configuration does not appear;
#   - [B4 unprovable: confirming a pin resolves to the content it claims requires
#     the upstream registry, which a fixture cannot stand in for] it checks that a pin is present and not floating, never that the pin
#     matches what is installed. The registry can name 1.4.2 while 1.5.0 runs;
#   - [B5] anything but the working tree.
# A configured server missing from the registry is not a blind spot: it is the
# finding, and it exits 1. Each blind form above is planted and run by
# tooling/blind-spot-proofs/prove.sh.
#
# Usage:  check-mcp-audit.sh [--client-config PATH] [--registry PATH] [--root PATH]
# Exit:   0 configuration matches the registry | 1 disagreement | 2 cannot run
# ============================================================================
set -u

ROOT=""; REGISTRY=""; EXTRA=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)          ROOT="${2:-}"; shift 2 ;;
    --registry)      REGISTRY="${2:-}"; shift 2 ;;
    --client-config) EXTRA+=("${2:-}"); shift 2 ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "mcp-audit: unknown arg: $1" >&2; exit 2 ;;
  esac
done

if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "mcp-audit: not inside a git repository" >&2; exit 2; }
fi
[[ -d "$ROOT" ]] || { echo "mcp-audit: root is not a directory: $ROOT" >&2; exit 2; }
[[ -z "$REGISTRY" ]] && REGISTRY="$ROOT/FSE_MCP.md"

# -- configuration surface ---------------------------------------------------
CONFIGS=()
for rel in .mcp.json .claude/settings.json .claude/settings.local.json .cursor/mcp.json .vscode/mcp.json; do
  [[ -f "$ROOT/$rel" ]] && CONFIGS+=("$ROOT/$rel")
done
for e in "${EXTRA[@]:-}"; do
  [[ -z "$e" ]] && continue
  [[ -r "$e" ]] || { echo "mcp-audit: --client-config not readable: $e" >&2; exit 2; }
  CONFIGS+=("$e")
done
if [[ ${#CONFIGS[@]} -eq 0 ]]; then
  echo "mcp-audit: no AI-client configuration found under $ROOT" >&2
  echo "           nothing to read — refusing to report green. Name one with --client-config." >&2
  exit 2
fi

# server keys declared one level inside an "mcpServers" object
declared() {
  awk '
    /"mcpServers"[[:space:]]*:/ { inblk=1; depth=0 }
    inblk {
      line=$0
      n=gsub(/\{/,"{",line); m=gsub(/\}/,"}",line)
      if (depth==1) {
        # only the FIRST quoted key on a depth-1 line is a server name;
        # anything after it on the same line is nested inside that server.
        if (match($0, /"[^"]+"[[:space:]]*:/)) {
          k=substr($0, RSTART+1, RLENGTH-1)
          sub(/"[[:space:]]*:$/, "", k); sub(/"$/, "", k)
          if (k != "mcpServers") print k
        }
      }
      depth += n - m
      if (depth<=0 && n+m>0) inblk=0
    }
  ' "$1" 2>/dev/null
}

CONFIGURED=""
for c in "${CONFIGS[@]}"; do
  while IFS= read -r k; do
    [[ -z "$k" ]] && continue
    CONFIGURED+="$k"$'\n'
  done < <(declared "$c")
done
CONFIGURED="$(printf '%s' "$CONFIGURED" | sed '/^$/d' | sort -u)"

# grep -c, not wc -l: command substitution strips the trailing newline, so a
# single entry has zero newlines and wc -l would report it as none.
count_cfg=$(printf '%s\n' "$CONFIGURED" | grep -c . || true)
if [[ "$count_cfg" -eq 0 ]]; then
  echo "mcp-audit: ${#CONFIGS[@]} configuration file(s) read, 0 connectors declared — nothing enabled"
  exit 0
fi

# -- registry ----------------------------------------------------------------
if [[ ! -r "$REGISTRY" ]]; then
  echo "mcp-audit: $count_cfg connector(s) are enabled but no registry at $REGISTRY" >&2
  printf '  FAIL: %s is enabled and unregistered\n' $CONFIGURED >&2
  echo "" >&2
  echo "USO 18 / FSE_MCP.md: a connector is registered and pinned, or it is not approved." >&2
  exit 1
fi

BLOCK="$(awk '/^```yaml/{f=1;next} /^```/{if(f){exit}} f' "$REGISTRY")"
if [[ -z "${BLOCK//[[:space:]]/}" ]]; then
  echo "mcp-audit: no fenced yaml block in $REGISTRY" >&2
  echo "           the registry cannot be read — refusing to report green" >&2
  exit 2
fi

fails=()
for name in $CONFIGURED; do
  entry="$(awk -v n="$name" '
    $0 ~ "^[[:space:]]*-[[:space:]]*name:[[:space:]]*"n"[[:space:]]*$" {f=1; print; next}
    f && /^[[:space:]]*-[[:space:]]*name:/ {f=0}
    f {print}
  ' <<<"$BLOCK")"
  if [[ -z "${entry//[[:space:]]/}" ]]; then
    fails+=("$name is enabled but absent from the registry"); continue
  fi
  pin="$(sed -nE 's/^[[:space:]]*pin:[[:space:]]*"?([^"#]*)"?.*$/\1/p' <<<"$entry" | head -1 | sed 's/[[:space:]]*$//')"
  if [[ -z "$pin" ]]; then
    fails+=("$name is registered without a pin"); continue
  fi
  case "$pin" in
    latest|LATEST|main|master|stable|head|HEAD|'*')
      fails+=("$name is pinned to '$pin', which is a floating ref, not a pin") ;;
  esac
done

if ((${#fails[@]})); then
  echo "mcp-audit: $count_cfg connector(s) enabled, ${#fails[@]} finding(s)" >&2
  for f in "${fails[@]}"; do echo "  FAIL: $f" >&2; done
  echo "" >&2
  echo "USO 18 / FSE_MCP.md: a connector is registered and pinned, or it is not approved." >&2
  echo "Register it with a transport, an exact pin, a scope and a data line — or disable it." >&2
  exit 1
fi

echo "mcp-audit: $count_cfg connector(s) enabled, each registered and pinned in $(basename "$REGISTRY")"
exit 0

#!/usr/bin/env bash
# ============================================================================
# prove — blind-spot proofs for every guard fse-core ships (USO 14 clause 4)
# ----------------------------------------------------------------------------
# Clause 4 requires that a guard keying on a name, a spelling, or source text
# state the form it cannot see, and ship with a known violation written in that
# form. This script is that shipment. For every blind form declared in
# tooling/*/README.md (and in the header of check-block-parity.sh) it plants a
# real violation written in that form, runs the guard, and asserts the observed
# result matches the declaration:
#
#   blind  — the guard must stay silent. If it fires, the declaration overclaims
#            the blind spot and must be narrowed.
#   catch  — a paired control in the form the guard DOES key on. If it stays
#            silent, the guard is broken.
#
# Every blind form is paired with a control, so a guard that has silently
# stopped running scores as a failure rather than as twenty confirmed blind
# spots. That pairing is what stops this script from being the vacuous pass
# clause 2 forbids.
#
# Fixtures are generated at runtime under a temp dir and use the *.fse-test
# extension, which .gitignore excludes by construction, so planted secrets can
# never enter a commit.
#
# Usage:  tooling/blind-spot-proofs/prove.sh
# Exit:   0 every declaration matches observation | 1 a declaration is
#         contradicted | 2 cannot run
# ============================================================================
set -u

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "prove: not inside a git repository" >&2; exit 2; }

DOCTOR="$ROOT/tooling/fse-doctor/fse-doctor.sh"
HOOK="$ROOT/tooling/secret-scan/pre-push.sh"
PARITY="$ROOT/tooling/block-parity/check-block-parity.sh"
STALE="$ROOT/tooling/stale-claim/check-stale-claim.sh"
RUNPROV="$ROOT/tooling/run-provenance/check-run-provenance.sh"
MCPAUDIT="$ROOT/tooling/mcp-audit/check-mcp-audit.sh"
FENCE="$ROOT/tooling/context-fence/check-context-fence.sh"
BOUND="$ROOT/tooling/workspace-boundary/check-workspace-boundary.sh"
CPOINT="$ROOT/tooling/counter-point/check-counter-point.sh"
NGATE="$ROOT/tooling/notification-gate/check-notification-gate.sh"
PSAN="$ROOT/tooling/path-sanitizer/check-path-sanitizer.sh"
DOCCOV="$ROOT/tooling/declaration-coverage/check-declaration-coverage.sh"
for g in "$DOCTOR" "$HOOK" "$PARITY" "$STALE" "$RUNPROV" "$MCPAUDIT" "$FENCE" "$BOUND" "$CPOINT" "$NGATE" "$PSAN" "$DOCCOV"; do
  [[ -r "$g" ]] || { echo "prove: cannot read guard $g" >&2; exit 2; }
done
command -v git >/dev/null || { echo "prove: git unavailable" >&2; exit 2; }

WORK="$(mktemp -d 2>/dev/null)" || { echo "prove: cannot create temp dir" >&2; exit 2; }
trap 'rm -rf "$WORK"' EXIT

pass=0; failed=0
ok()   { pass=$((pass+1));   printf '  ok    %-6s %s\n' "$1" "$2"; }
bad()  { failed=$((failed+1)); printf '  FAIL  %-6s %s\n' "$1" "$2" >&2; }
blind(){ if [[ "$3" == "silent" ]]; then ok "$1" "blind: $2"; else bad "$1" "DECLARED BLIND BUT FIRED — narrow the declaration: $2"; fi; }
catch(){ if [[ "$3" == "fired"  ]]; then ok "$1" "control: $2"; else bad "$1" "CONTROL DID NOT FIRE — the guard is not running: $2"; fi; }
# A guard proven only on violations can fire for the wrong reason. mcp-audit did:
# a parser bug invented a phantom connector and a counting bug hid a real one, and
# each masked the other until a known-good input was run through. clean() asserts
# that correct input passes, which is the case that separates the two.
clean(){ if [[ "$3" == "silent" ]]; then ok "$1" "clean: $2"; else bad "$1" "CORRECT INPUT REJECTED — the guard fires on a valid case: $2"; fi; }

# ---------------------------------------------------------------------------
# fse-doctor
# ---------------------------------------------------------------------------
echo "fse-doctor"
H="$WORK/holding"; mkdir -p "$H"
( cd "$H" && git init -q . && git config user.email p@p && git config user.name p ) || {
  echo "prove: cannot init fixture holding" >&2; exit 2; }

cat > "$H/FSE_CONFORMANCE.md" <<'EOF'
```yaml
conformance_schema: 1
holding: ProofHolding
fse_core_pin: v1.4.1
last_rebase: 2026-01-01
last_doctor: 2026-01-01
bindings:
  sql_layout: A
  css_prefix: "--px-"
  cross_module: raw-sql
  reference_seed_home: src/Seeds/
  tier2_present: [FSE_POLICE.md]
deviations: []
```
EOF

mkdir -p "$H"/{src/app,src/fse-doctor-ui,src/secret-scanner,src/scripts,src/Seeds,db/Mod,db/a/b/c,wwwroot/css}
: > "$H/FSE_POLICE.md"                                                    # exists but empty

printf 'class A { // HACK: unfinished\n}\n'                        > "$H/src/app/b01_hack.cs"
printf 'class A { // XXX: broken\n}\n'                             > "$H/src/app/b02_xxx.cs"
printf 'class A { int f(){ throw new NotSupportedException(); } }\n' > "$H/src/app/b03_othertype.cs"
printf 'class A { int f(){ } string g(){ return null; } }\n'       > "$H/src/app/b04_emptybody.cs"
printf 'TODO: unfinished\n'                                        > "$H/src/app/b05_marker.md"
printf 'TODO: unfinished\n'                                        > "$H/src/app/b06_marker.txt"
printf 'class A { // TODO: real stub\n}\n'                         > "$H/src/fse-doctor-ui/b07_path.cs"
printf 'class A { // TODO: real stub\n}\n'                         > "$H/src/secret-scanner/b08_path.cs"
printf 'const s = { color: "#ff8800", pad: "12px" };\n'            > "$H/src/app/b09_style.js"
printf 'export const S = () => <div style={{color:"#ff8800"}}/>;\n' > "$H/src/app/b10_style.tsx"
printf ':root {\n  --px-brand: #123456;\n}\n.hero { color: #ff8800; }\n' > "$H/wwwroot/css/b11_exempted.css"
printf 'DROP TABLE users;\n'                                       > "$H/src/scripts/b12_outside.sql"
printf 'DROP DATABASE production;\n'                               > "$H/db/Mod/013_create_thing.sql"
printf 'DROP TABLE users;\n'                                       > "$H/db/a/b/c/n01_deep.sql"
printf 'class A { // TODO: untracked\n}\n'                         > "$H/src/app/b15_untracked.cs"
printf 'class A { // TODO: control\n}\n'                           > "$H/src/app/c01_marker.cs"
printf '.hero { color: #ff8800; }\n'                               > "$H/wwwroot/css/c02_literal.css"
printf 'SELECT 1;\n'                                               > "$H/db/Mod/c03_badname.sql"

( cd "$H" && git add -A ':!src/app/b15_untracked.cs' >/dev/null 2>&1 && git commit -qm fixture >/dev/null 2>&1 ) || {
  echo "prove: cannot commit fixture holding" >&2; exit 2; }

DOUT="$(bash "$DOCTOR" --root "$H" --file "$H/FSE_CONFORMANCE.md" --no-net --quiet 2>&1)"
[[ -n "$DOUT" ]] || { echo "prove: fse-doctor produced no output at all" >&2; exit 2; }
seen() { grep -qF "$1" <<<"$DOUT" && echo fired || echo silent; }

blind USO-01 "marker spelling outside TODO/FIXME/NotImplementedException (HACK)" "$(seen b01_hack.cs)"
blind USO-01 "marker spelling outside the three (XXX)"                           "$(seen b02_xxx.cs)"
blind USO-01 "a different not-implemented exception type"                        "$(seen b03_othertype.cs)"
blind USO-01 "a stub carrying no marker — empty body, bare return null"          "$(seen b04_emptybody.cs)"
blind USO-01 "marker in a .md file (skipped wholesale)"                          "$(seen b05_marker.md)"
blind USO-01 "marker in a .txt file (skipped wholesale)"                         "$(seen b06_marker.txt)"
blind USO-01 "marker under a path containing 'fse-doctor'"                       "$(seen b07_path.cs)"
blind USO-01 "marker under a path containing 'secret-scan'"                      "$(seen b08_path.cs)"
blind USO-08 "visual literal in .js"                                             "$(seen b09_style.js)"
blind USO-08 "visual literal in .tsx"                                            "$(seen b10_style.tsx)"
blind USO-08 "every literal in an in-scope file that declares one token"         "$(seen b11_exempted.css)"
blind USO-13 "SQL held outside db/"                                              "$(seen b12_outside.sql)"
blind USO-13 "file contents — a correctly named script may do anything"          "$(seen 013_create_thing.sql)"
blind doctor "a tier2_present file that exists but is empty"                     "$(seen tier2_present)"
blind doctor "an untracked file"                                                "$(seen b15_untracked.cs)"
catch USO-01 "marker in a tracked .cs file"                                      "$(seen c01_marker.cs)"
catch USO-08 "visual literal in a .css file declaring no token"                  "$(seen c02_literal.css)"
catch USO-13 "a misnamed script under db/"                                       "$(seen c03_badname.sql)"
catch USO-13 "a misnamed script nested deeper than db/{Module}/"                 "$(seen n01_deep.sql)"

# ---------------------------------------------------------------------------
# secret-scan
# ---------------------------------------------------------------------------
echo "secret-scan"
S="$WORK/secrets"; mkdir -p "$S"
( cd "$S" && git init -q . && git config user.email p@p && git config user.name p ) || exit 2
printf 'RETIRED-KEY-ALPHA\n' > "$S/.fse-secrets-patterns"

printf '%s\n' 'sendgrid = "SG.aBcDeFgHiJkL.mNoPqRsTuVwXyZ01"' > "$S/s1.fse-test"   # fse-allow: planted fixture, provider outside the B1/B4/B5 list
printf '%s\n' 'conn = "Rw9xKmQ2vLpT4nHsB7yUe3Zc"'             > "$S/s2.fse-test"   # fse-allow: planted fixture, non-keyword identifier
printf '%s\n' '9f2b7c4e1a8d5063f9e2b7c4a1d8506397f2b4ce1a8d5063f9e2b7c4a1d85063' > "$S/s3.fse-test"
printf '%s\n' 'legacy = "RETIRED_KEY_ALPHA"'                  > "$S/s4.fse-test"   # fse-allow: planted fixture, rotated form of an enumerated literal
printf '%s\n' 'salt = "Tr0ub4dor"'                            > "$S/s5.fse-test"   # fse-allow: planted fixture, short value on a non-keyword identifier
printf '%s\n' 'password = "changeme"'                         > "$S/s6.fse-test"   # fse-allow: planted fixture, unrotated default credential behind a carve-out
printf '%s\n' 'password = "S3cr3tP@ssw0rdLongEnough"'         > "$S/s7.fse-test"   # fse-allow: planted fixture, control for the B2 detector

hook() { ( cd "$S" && bash "$HOOK" --scan-file "$1" >/dev/null 2>&1 ); [[ $? -eq 0 ]] && echo silent || echo fired; }

blind scan "[S1] a credential from a provider outside the prefix list"     "$(hook s1.fse-test)"
blind scan "[S2] a secret assigned to an identifier outside the keyword list" "$(hook s2.fse-test)"
blind scan "[S3] the same shape as a bare token, not in value position"    "$(hook s3.fse-test)"
blind scan "[S4] a rotated form of an enumerated local literal"            "$(hook s4.fse-test)"
blind scan "[S5] a short low-entropy secret on a non-keyword identifier"   "$(hook s5.fse-test)"
blind scan "[S6] an unrotated default credential that looks like a placeholder" "$(hook s6.fse-test)"
catch scan "a keyword identifier assigned a literal value"           "$(hook s7.fse-test)"

# ---------------------------------------------------------------------------
# block-parity
# ---------------------------------------------------------------------------
echo "block-parity"
P="$WORK/parity"; mkdir -p "$P/templates" "$P/docs"
( cd "$P" && git init -q . && git config user.email p@p && git config user.name p ) || exit 2

blk() { printf '# T\n\n<!-- FSE START -->\n## Universal Standing Orders\n1. %s\n<!-- FSE END -->\n\n%s\n' "$1" "$2"; }
parity() { ( cd "$P" && bash "$PARITY" >/dev/null 2>&1 ); [[ $? -eq 0 ]] && echo silent || echo fired; }

blk "Never commit a broken build." "root text"     > "$P/FSE.md"
blk "Never commit a broken build." "template text" > "$P/templates/FSE.md"
blk "A COMPLETELY DIFFERENT RULE." "third copy"    > "$P/docs/FSE-mirror.md"
blind parity "[B1] a third divergent copy of the block elsewhere in the tree" "$(parity)"
blind parity "[B2] divergent project text below FSE END"                     "$(parity)"

blk "Always commit a broken build." "root text"     > "$P/FSE.md"
blk "Always commit a broken build." "template text" > "$P/templates/FSE.md"
blind parity "[B3] identical but wrong rule text in both files"              "$(parity)"

( cd "$P" && git add -A >/dev/null 2>&1 && git commit -qm base >/dev/null 2>&1 )
blk "DIVERGENT IN THE COMMIT." "template text" > "$P/templates/FSE.md"
( cd "$P" && git add -A >/dev/null 2>&1 && git commit -qm divergent >/dev/null 2>&1 )
blk "Always commit a broken build." "template text" > "$P/templates/FSE.md"
if ( cd "$P" && git show HEAD:templates/FSE.md 2>/dev/null | grep -q 'DIVERGENT IN THE COMMIT' ); then
  blind parity "[B4] a divergence present in the committed state, not the working tree" "$(parity)"
else
  echo "prove: could not stage the committed-divergence fixture" >&2; exit 2
fi

blk "Never commit a broken build." "root text" > "$P/FSE.md"
catch parity "a genuine divergence in the working tree"                 "$(parity)"

# ---------------------------------------------------------------------------
# stale-claim
# ---------------------------------------------------------------------------
echo "stale-claim"
T="$WORK/claims"; mkdir -p "$T"
OLDDAY="2026-09-01"

printf '| SESSION_15 | 2026-09-07 | x | success | inline |

### Session 16 claimed %s — in progress, record held.
' "$OLDDAY" > "$T/prose.md"
printf '| SESSION_99 | %s | unfinished really | success | inline |
' "$OLDDAY" > "$T/lying.md"
printf '| SESSION_99 | %s | x | in progress | inline |
' "$OLDDAY" > "$T/control.md"

claim() { bash "$STALE" --file "$1" >/dev/null 2>&1; [[ $? -eq 0 ]] && echo silent || echo fired; }

blind claim "[B1] a claim that never became a row — prose, or simply unlogged" "$(claim "$T/prose.md")"
blind claim "[B2] an outcome cell reading closed while the work is unfinished"      "$(claim "$T/lying.md")"

R="$WORK/claimrepo"; mkdir -p "$R"
( cd "$R" && git init -q . && git config user.email p@p && git config user.name p ) || exit 2
printf '| SESSION_99 | %s | x | in progress | inline |
' "$OLDDAY" > "$R/FSE_STATE.md"
( cd "$R" && git add -A >/dev/null 2>&1 && git commit -qm committed >/dev/null 2>&1 )
printf '| SESSION_99 | %s | x | success | inline |
' "$OLDDAY" > "$R/FSE_STATE.md"
if ( cd "$R" && git show HEAD:FSE_STATE.md 2>/dev/null | grep -q 'in progress' ); then
  committed_state="$( cd "$R" && bash "$STALE" >/dev/null 2>&1; [[ $? -eq 0 ]] && echo silent || echo fired )"
  blind claim "[B3] a claim open only in the committed state, not the working tree" "$committed_state"
else
  echo "prove: could not stage the committed-claim fixture" >&2; exit 2
fi

catch claim "a claim held past the threshold" "$(claim "$T/control.md")"

# ---------------------------------------------------------------------------
# run-provenance
# ---------------------------------------------------------------------------
echo "run-provenance"
V="$WORK/runprov"; mkdir -p "$V"
rp() { bash "$RUNPROV" --file "$1" >/dev/null 2>&1; [[ $? -eq 0 ]] && echo silent || echo fired; }

printf '### SESSION_20 \u2014 x\n**Run:** model substitution:\n'                       > "$V/empty.md"
printf '### SESSION_20 \u2014 x\n**Run:** model `a` substitution: none\n### Session 2A \u2014 y\nno run line\n' > "$V/mixed.md"
printf '### SESSION_20 \u2014 x\n**Run:** model `a` substitution: none\n**Run:** model `b` substitution: fell back\n' > "$V/second.md"
printf '### SESSION_20 \u2014 x\nran on model opus and nothing reported a substitution\n' > "$V/prose.md"
printf '### SESSION_20 \u2014 x\nbody with no run line\n'                              > "$V/none.md"

blind runprov "[B2] a run line whose markers are present but empty"                "$(rp "$V/empty.md")"
blind runprov "[B3] a hierarchical entry sitting alongside SESSION_NN entries"     "$(rp "$V/mixed.md")"
blind runprov "[B4] a second, contradictory run line in the same entry"            "$(rp "$V/second.md")"
catch runprov "provenance written in prose without the marker"                "$(rp "$V/prose.md")"
catch runprov "an entry in scope with no run line at all"                     "$(rp "$V/none.md")"

RS="$WORK/rp5"; mkdir -p "$RS"
( cd "$RS" && git init -q . >/dev/null 2>&1 && git config user.email t@t && git config user.name t )
printf '%s\n' '## Session Log' '' '| Session | Date | Focus | Status | Report |' '|---|---|---|---|---|' \
  '| SESSION_30 | 2026-12-30 | x | success | (none) |' '' '## Session History' '' \
  '### SESSION_30 — 2026-12-30 — x' 'No run line here.' > "$RS/FSE_STATE.md"
( cd "$RS" && git add -A >/dev/null 2>&1 && git commit -qm bad >/dev/null 2>&1 )
printf '%s\n' '## Session Log' '' '| Session | Date | Focus | Status | Report |' '|---|---|---|---|---|' \
  '| SESSION_30 | 2026-12-30 | x | success | (none) |' '' '## Session History' '' \
  '### SESSION_30 — 2026-12-30 — x' '**Run:** model `m` · mode `x` · substitution: none observed' > "$RS/FSE_STATE.md"
bash "$RUNPROV" --file "$RS/FSE_STATE.md" --since 30 >/dev/null 2>&1 \
  && ok runprov "[B5] blind: a violation present only in the committed state" \
  || bad runprov "DECLARED BLIND BUT FIRED — narrow the declaration: [B5] a violation present only in the committed state"

# ---------------------------------------------------------------------------
# mcp-audit
# ---------------------------------------------------------------------------
echo "mcp-audit"
M="$WORK/mcp"
mkcfg() { mkdir -p "$M/$1"; printf '%s\n' '{' '  "mcpServers": {' '    "example-fs": { "command": "node" }' '  }' '}' > "$M/$1/.mcp.json"; }
mkreg() { printf '%s\n' '```yaml' 'mcp_schema: 1' 'servers:' "  - name: $2" '    transport: stdio' > "$M/$1/FSE_MCP.md"
          [[ -n "$3" ]] && printf '%s\n' "    pin: \"$3\"" >> "$M/$1/FSE_MCP.md"
          printf '%s\n' '```' >> "$M/$1/FSE_MCP.md"; }
mcp() { bash "$MCPAUDIT" --root "$M/$1" >/dev/null 2>&1; [[ $? -eq 0 ]] && echo silent || echo fired; }

mkdir -p "$M/b1"
printf '%s\n' '{"mcpServers":{"ghost":{"command":"x"}}}' > "$M/b1/.mcp.json"
mkreg b1 "something-else" "2.0.0"
blind mcp "[B1] a connector declared in single-line JSON"            "$(mcp b1)"

mkdir -p "$M/b2"
printf '%s\n' '{' '  "mcpServers": {}' '}' > "$M/b2/.mcp.json"
printf '%s\n' '{' '  "mcpServers": {' '    "offsite": { "command": "z" }' '  }' '}' > "$M/b2/external-client.json"
mkreg b2 "something-else" "2.0.0"
blind mcp "[B2] a client config outside the default set, unnamed"    "$(mcp b2)"

mkcfg c2; mkreg c2 "something-else" "2.0.0"
catch mcp "a connector enabled and absent from the registry"    "$(mcp c2)"
mkcfg c3; mkreg c3 "example-fs" ""
catch mcp "a connector registered without a pin"                "$(mcp c3)"
mkcfg c4; mkreg c4 "example-fs" "latest"
catch mcp "a connector pinned to a floating ref"                "$(mcp c4)"

mkcfg ok; mkreg ok "example-fs" "1.4.2"
clean mcp "a connector registered and pinned"                   "$(mcp ok)"
# The violation is committed, then the working tree is made clean. An earlier
# draft deleted the config outright, which made the guard refuse to report green
# — a different outcome from being blind, and the harness said so.
mkcfg h1; mkreg h1 "something-else" "2.0.0"
( cd "$M/h1" && git init -q . >/dev/null 2>&1 && git config user.email t@t && git config user.name t \
  && git add -A >/dev/null 2>&1 && git commit -qm violation >/dev/null 2>&1 )
printf '%s\n' '{' '  "mcpServers": {}' '}' > "$M/h1/.mcp.json"
blind mcp "[B5] a violation present only in the committed state" "$(mcp h1)"

# ---------------------------------------------------------------------------
# context-fence
# ---------------------------------------------------------------------------
echo "context-fence"
F="$WORK/fence"
FULL=$'.env\n*.pem\n*.key\n*.p12\n*.pfx\nid_rsa\n*.keystore'
mkfr() { mkdir -p "$F/$1"; ( cd "$F/$1" && git init -q . && git config user.email t@t && git config user.name t ); }
fence() { bash "$FENCE" --root "$F/$1" >/dev/null 2>&1; [[ $? -eq 0 ]] && echo silent || echo fired; }

# controls
mkfr d1; printf '%s\n' "$FULL" | grep -v '^\.env$' > "$F/d1/.claudeignore"; echo "x=1" > "$F/d1/.env"
catch fence "a required pattern declared by no ignore file"     "$(fence d1)"

mkfr d2; printf '%s\n' "$FULL" > "$F/d2/.claudeignore"; echo "not-a-key" > "$F/d2/host.pem"
( cd "$F/d2" && git add -f host.pem .claudeignore && git commit -qm x >/dev/null 2>&1 )
catch fence "a secret-shaped file already tracked by git"       "$(fence d2)"

mkfr d3; printf '%s\n' "$FULL" | grep -v '^\*\.key$' > "$F/d3/.claudeignore"
mkdir -p "$F/d3/sub"; echo k > "$F/d3/sub/private.key"
catch fence "a secret-shaped file excluded by nothing"          "$(fence d3)"

mkfr d4
catch fence "no ignore file at all — refuses to report green"   "$(fence d4)"

# clean inputs. A fence proven only on violations can pass without ever deciding
# whether a secret that IS protected reads as protected: the first green run in
# this repository found zero secret-shaped files and so never ran that branch.
mkfr e1; printf '%s\n' "$FULL" > "$F/e1/.claudeignore"; echo "x=1" > "$F/e1/.env"; echo k > "$F/e1/tls.pem"
clean fence "secret-shaped files present and covered"           "$(fence e1)"

mkfr e2; printf '%s\n' "$FULL" > "$F/e2/.gitignore"; mkdir -p "$F/e2/a/b"; echo k > "$F/e2/a/b/tls.key"
clean fence "covered by .gitignore alone, nested"               "$(fence e2)"

mkfr e3; printf '%s\n' "$FULL" > "$F/e3/.claudeignore"; echo hi > "$F/e3/README.md"
clean fence "patterns declared, no secret-shaped files present" "$(fence e3)"

# blind
mkfr b3; printf '%s\n' "$FULL" > "$F/b3/.claudeignore"
echo 'password = "NOT-A-REAL-VALUE"' > "$F/b3/notes.md"
blind fence "[B3] a credential in a file not shaped like one"        "$(fence b3)"
mkfr2() { mkdir -p "$F/$1"; ( cd "$F/$1" && git init -q . && git config user.email t@t && git config user.name t ); }
# An over-broad pattern plus a negation the matcher does not implement: git says
# .env is re-included and therefore readable, the matcher sees `*` and calls it
# covered. The file is on the read surface and this reports green.
mkfr2 b4; printf '%s\n' "$FULL" > "$F/b4/.claudeignore"; printf '%s\n' '*' '!.env' > "$F/b4/.gitignore"
echo "x=1" > "$F/b4/.env"
blind fence "[B1] an over-broad pattern masking a client negation" "$(fence b4)"

mkfr2 b5; printf '%s\n' "$FULL" > "$F/b5/.claudeignore"; echo "x=1" > "$F/b5/.env"
( cd "$F/b5" && git add -f .env .claudeignore >/dev/null 2>&1 && git commit -qm x >/dev/null 2>&1 \
  && git rm --cached -q .env >/dev/null 2>&1 && rm -f .env && git commit -qm drop >/dev/null 2>&1 )
blind fence "[B4] a violation present only in the committed state" "$(fence b5)"

# ---------------------------------------------------------------------------
# workspace-boundary
# ---------------------------------------------------------------------------
echo "workspace-boundary"
W="$WORK/bound"
mkwr() { mkdir -p "$W/$1"; ( cd "$W/$1" && git init -q . && git config user.email t@t && git config user.name t ); }
mkexc() { mkdir -p "$W/$1/tooling/workspace-boundary"; printf '%s\n' "$2" > "$W/$1/tooling/workspace-boundary/EXCEPTIONS"; }
wadd() { ( cd "$W/$1" && git add -A >/dev/null 2>&1 && git commit -qm x >/dev/null 2>&1 ); }
bound() { bash "$BOUND" --root "$W/$1" >/dev/null 2>&1; [[ $? -eq 0 ]] && echo silent || echo fired; }

# controls
mkwr g1; printf '%s\n' '#!/bin/sh' 'cp secrets $HOME/.ssh/stash' > "$W/g1/deploy.sh"; wadd g1
catch bound "an out-of-root literal in a tracked script"        "$(bound g1)"

mkwr g2; printf '%s\n' '{ "store": "C:\\Users\\someone\\creds.json" }' > "$W/g2/app.json"; wadd g2
catch bound "an out-of-root literal in tracked configuration"   "$(bound g2)"

mkwr g3; printf '%s\n' '#!/bin/sh' 'echo hi' > "$W/g3/ok.sh"
mkexc g3 "scripts/thing.sh"; wadd g3
catch bound "an exception declared with no stated purpose"      "$(bound g3)"

# A symlink is planted through the index, not the filesystem: Windows refuses
# ln -s without privilege, and a control that silently skips there is a control
# nobody has run. git stores the target as the blob of a mode-120000 entry, which
# is the form the check actually reads.
mkwr g4
( cd "$W/g4" && printf '/etc/passwd' > .t \
  && git update-index --add --cacheinfo "120000,$(git hash-object -w .t),link.conf" >/dev/null 2>&1 \
  && rm -f .t && git commit -qm x >/dev/null 2>&1 )
catch bound "a tracked symlink to an absolute out-of-root path"  "$(bound g4)"

mkwr g5
( cd "$W/g5" && printf '../../outside/x' > .t \
  && git update-index --add --cacheinfo "120000,$(git hash-object -w .t),esc.conf" >/dev/null 2>&1 \
  && rm -f .t && git commit -qm x >/dev/null 2>&1 )
catch bound "a tracked symlink escaping the root by traversal"   "$(bound g5)"

# clean inputs. This guard passes on fse-core from its first run, which is the
# condition under which a gate is most likely to be vacuous: nothing it was ever
# run against made it fire. These assert it does not reject correct input.
mkwr h1; printf '%s\n' '#!/bin/sh' 'cp secrets $HOME/.ssh/stash' > "$W/h1/deploy.sh"
mkexc h1 "$(printf 'deploy.sh\tCopies to the operator home directory by design; declared for this session.')"; wadd h1
clean bound "the same reach, declared with a purpose"           "$(bound h1)"

mkwr h2; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/h2/build.sh"; wadd h2
clean bound "a repository that reaches nowhere"                 "$(bound h2)"

mkwr h3; printf '%s\n' '#!/bin/sh' 'cd "$root" && cp x "$dest"/k' > "$W/h3/run.sh"; wadd h3
clean bound "paths held in variables, none of them literal"     "$(bound h3)"

# blind
mkwr i1; printf '%s\n' 'Put the key in $HOME/.ssh/id_rsa and run it.' > "$W/i1/GUIDE.md"; wadd i1
blind bound "[B2] an out-of-root path written in prose"              "$(bound i1)"

mkwr i2; printf '%s\n' '#!/bin/sh' 'h=$(printf %s /ho; printf %s me/me)' 'cp x "$h/stash"' > "$W/i2/sneak.sh"; wadd i2
blind bound "[B3] a path assembled piecewise at runtime"             "$(bound i2)"
mkwr i3; printf '%s\n' '#!/bin/sh' 'cp ../../sibling-checkout/.env ./grabbed' > "$W/i3/esc.sh"; wadd i3
blind bound "[B4] relative traversal to a destination outside the pattern set" "$(bound i3)"

mkwr i4; printf '%s\n' '#!/bin/sh' 'cp x $HOME/stash' > "$W/i4/loose.sh"
blind bound "[B5] an untracked file naming an out-of-root path" "$(bound i4)"

mkwr i5; printf '%s\n' '#!/bin/sh' 'cp x $HOME/stash' > "$W/i5/gone.sh"; wadd i5
( cd "$W/i5" && git rm --cached -q gone.sh >/dev/null 2>&1 && rm -f gone.sh && git commit -qm drop >/dev/null 2>&1 )
blind bound "[B6] a reach present only in history" "$(bound i5)"

# ---------------------------------------------------------------------------
# counter-point
# ---------------------------------------------------------------------------
echo "counter-point"
C="$WORK/cpoint"; mkdir -p "$C"
# $1 file, $2 status, $3 entry body ("-" for no entry at all)
mkst() {
  { printf '%s\n' '## Session Log' '' '| Session | Date | Focus | Status | Report |' '|---|---|---|---|---|'
    printf '| SESSION_30 | 2026-12-30 | thing | %s | (no separate report) |\n' "$2"
    printf '%s\n' '' '## Session History' ''
    [[ "$3" != "-" ]] && { printf '### SESSION_30 — 2026-12-30 — thing\n'; printf '%s\n' "$3"; }
  } > "$C/$1"
}
cp_() { bash "$CPOINT" --state "$C/$1" --from 30 >/dev/null 2>&1; [[ $? -eq 0 ]] && echo silent || echo fired; }

# controls
mkst j1 "partial" "**Run:** model x"
catch cpoint "a non-clean close with no Diverged line"          "$(cp_ j1)"
mkst j2 "reverted" "**Diverged:**"
catch cpoint "a Diverged line with nothing after it"            "$(cp_ j2)"
mkst j3 "partial" "-"
catch cpoint "a non-clean close with no history entry at all"   "$(cp_ j3)"
mkst j4 "finished" "**Diverged:** approved A, did B, operator ruled"
catch cpoint "a row carrying no recognised status word"         "$(cp_ j4)"
printf '%s\n' '# nothing here' > "$C/j5"
catch cpoint "a state file with no session rows — refuses green" "$(cp_ j5)"

# clean
mkst k1 "partial" "**Diverged:** approved the full roll edit; wrote two of three and reverted the third; operator ruled to defer."
clean cpoint "a non-clean close naming its divergence"          "$(cp_ k1)"
mkst k2 "success" "**Run:** model x"
clean cpoint "a session that closed clean"                      "$(cp_ k2)"
mkst k3 "partial" "**Diverged:** approved A, did B, operator ruled"
bash "$CPOINT" --state "$C/k3" --from 31 >/dev/null 2>&1 && ok cpoint "[B4] clean: a non-clean close below the threshold" \
  || bad cpoint "CORRECT INPUT REJECTED — the grandfather threshold does not hold"

# blind. The first of these is the gap that matters: the record is written by the
# session that diverged, so a session willing to substitute silently is willing to
# close itself success. No check reading this file can see that.
mkst l1 "success" "Did something other than what was approved and said nothing about it."
blind cpoint "[B1] a divergence closed as success"                   "$(cp_ l1)"
mkst l2 "partial" "**Diverged:** nothing of consequence, everything went fine"
blind cpoint "[B2] a Diverged line well-formed and untrue"           "$(cp_ l2)"

# ---------------------------------------------------------------------------
# notification-gate
# ---------------------------------------------------------------------------
echo "notification-gate"
N="$WORK/ngate"
# A planted repository with a methodology block, a baseline commit, and whatever
# the case needs on top. The gate takes no --root, so each case runs inside one.
mkng() {
  local d="$N/$1"; mkdir -p "$d/docs/methodology/thing"
  ( cd "$d" && git init -q . && git config user.email t@t && git config user.name t
    printf '%s\n' '# Doc' '<!-- FSE START -->' '1. A rule.' '<!-- FSE END -->' 'project text' > FSE.md
    git add -A >/dev/null 2>&1 && git commit -qm baseline >/dev/null 2>&1
    # The gate bounds an arc by the previous version tag and refuses to report
    # green without one. The first draft of these fixtures had no tag, so B1 and
    # B3 fired for that reason and not for the declared one — a fixture failing
    # for the wrong reason is the same defect as a guard passing for the wrong
    # one, and the harness caught it as a contradicted declaration.
    git tag -a v1.0.0 -m base >/dev/null 2>&1 )
}
ng() { ( cd "$N/$1" && bash "$NGATE" >/dev/null 2>&1 ); [[ $? -eq 0 ]] && echo silent || echo fired; }

mkng b1
( cd "$N/b1" && printf 'note\n' > docs/methodology/thing/NOTIFICATION-2026-01-01.md \
  && git add -A >/dev/null 2>&1 \
  && GIT_AUTHOR_DATE="2030-01-01T00:00:00" git commit -qm n >/dev/null 2>&1 \
  && sed -i 's/1\. A rule\./1. A different rule./' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm change >/dev/null 2>&1 )
blind ngate "[B1] a notification authored later than the change it precedes" "$(ng b1)"

mkng b3
( cd "$N/b3" && : > docs/methodology/thing/NOTIFICATION-2026-01-01.md \
  && git add -A >/dev/null 2>&1 && git commit -qm n >/dev/null 2>&1 \
  && sed -i 's/1\. A rule\./1. A different rule./' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm change >/dev/null 2>&1 )
blind ngate "[B3] an empty notification — existence and path are read, content is not" "$(ng b3)"

mkng b4
( cd "$N/b4" && sed -i 's/^project text$/project text rewritten/' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm outside >/dev/null 2>&1 )
blind ngate "[B4] a change outside the FSE START/END markers" "$(ng b4)"

mkng b5
( cd "$N/b5" && sed -i 's/1\. A rule\./1. Uncommitted edit./' FSE.md )
blind ngate "[B5] a block change still uncommitted — history is read, not the tree" "$(ng b5)"

mkng b2
( cd "$N/b2" && mkdir -p elsewhere && printf 'note\n' > elsewhere/NOTIFICATION-2026-01-01.md \
  && git add -A >/dev/null 2>&1 && git commit -qm n >/dev/null 2>&1 \
  && sed -i 's/1\. A rule\./1. A different rule./' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm change >/dev/null 2>&1 )
catch ngate "[B2] a notification filed off the recognised path is not seen" "$(ng b2)"

mkdir -p "$N/b6"
( cd "$N/b6" && git init -q . && git config user.email t@t && git config user.name t
  printf '%s\n' '# Doc' '<!-- FSE START -->' '1. A rule.' '<!-- FSE END -->' > FSE.md
  git add -A >/dev/null 2>&1 && git commit -qm baseline >/dev/null 2>&1
  sed -i 's/1\. A rule\./1. Changed./' FSE.md
  git add -A >/dev/null 2>&1 && git commit -qm change >/dev/null 2>&1 )
catch ngate "a block change with no earlier tag — refuses to report green" "$(ng b6)"

# ---------------------------------------------------------------------------
# path-sanitizer
# ---------------------------------------------------------------------------
echo "path-sanitizer"
PS="$WORK/psan"
mkps() { mkdir -p "$PS/$1"; ( cd "$PS/$1" && git init -q . && git config user.email t@t && git config user.name t ); }
psc() { bash "$PSAN" --root "$PS/$1" >/dev/null 2>&1; [[ $? -eq 0 ]] && echo silent || echo fired; }

mkps p1; printf '%s\n' '#!/bin/sh' 'cp ../../sibling/.env .' > "$PS/p1/esc.sh"
( cd "$PS/p1" && git add -A >/dev/null 2>&1 && git commit -qm x >/dev/null 2>&1 )
catch psan "[C1] relative traversal that escapes the root, resolved not matched" "$(psc p1)"

mkps p2; printf '%s\n' '#!/bin/sh' 'echo $HOME/.ssh/id_rsa' > "$PS/p2/loose.sh"
catch psan "[C2] an untracked file naming an out-of-root path" "$(psc p2)"

mkps p3; mkdir -p "$PS/p3/src"; printf '%s\n' '#!/bin/sh' 'cat src/../lib/ok.txt' > "$PS/p3/in.sh"
( cd "$PS/p3" && git add -A >/dev/null 2>&1 && git commit -qm x >/dev/null 2>&1 )
clean psan "[C3] a traversal that resolves back inside the root" "$(psc p3)"

mkps b2; printf '%s\n' '#!/bin/sh' 'h=$(printf %s /ho; printf %s me/me)' 'cp x "$h/s"' > "$PS/b2/asm.sh"
( cd "$PS/b2" && git add -A >/dev/null 2>&1 && git commit -qm x >/dev/null 2>&1 )
blind psan "[B2] a traversal or path assembled at runtime" "$(psc b2)"

mkps b3; printf '%s\n' '#!/bin/sh' 'cp x $HOME/stash' > "$PS/b3/tracked.sh"
( cd "$PS/b3" && git add -A >/dev/null 2>&1 && git commit -qm x >/dev/null 2>&1 )
blind psan "[B3] an absolute out-of-root form in a TRACKED file, left to its companion" "$(psc b3)"

mkps b4; printf '%s' 'x' > "$PS/b4/big.sh"
( cd "$PS/b4" && for i in $(seq 1 40000); do printf '%s\n' '# cp ../../out/x pad pad pad pad pad'; done >> big.sh )
blind psan "[B4] a file over the scan ceiling" "$(psc b4)"

# ---------------------------------------------------------------------------
# declaration-coverage
# ---------------------------------------------------------------------------
echo "declaration-coverage"
DC="$WORK/doccov"; mkdir -p "$DC/tooling/blind-spot-proofs" "$DC/tooling/mute"
printf '%s\n' '#!/bin/sh' '# a guard that declares nothing in any recognised style' 'exit 0' > "$DC/tooling/mute/check-mute.sh"
printf '%s\n' '#!/usr/bin/env bash' 'echo mute' > "$DC/tooling/blind-spot-proofs/prove.sh"
dc() { bash "$DOCCOV" --root "$DC" --guard mute >/dev/null 2>&1; [[ $? -eq 0 ]] && echo silent || echo fired; }
catch doccov "[B4] a guard whose header declares nothing in any recognised style" "$(dc)"

# ---------------------------------------------------------------------------
echo ""
if (( failed )); then
  printf 'prove: %d declaration(s) contradicted by observation, %d confirmed.\n' "$failed" "$pass" >&2
  printf 'Fix the guard, or narrow the declaration to what it actually catches.\n' >&2
  exit 1
fi
printf 'prove: %d declarations confirmed by observation (blind forms silent, controls firing).\n' "$pass"
exit 0

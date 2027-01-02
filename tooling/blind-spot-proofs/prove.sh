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
export LC_ALL=C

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
GCHECK="$ROOT/tooling/gates/check-gates.sh"
GRUN="$ROOT/tooling/gates/run-gates.sh"
GHOOKS="$ROOT/tooling/gates/install-hooks.sh"
DOCPATHS="$ROOT/tooling/doc-paths/check-doc-paths.sh"
VEREVENT="$ROOT/tooling/version-event/check-version-event.sh"
ADOPT="$ROOT/tooling/adoption-rehearsal/check-adoption.sh"
RATCHET="$ROOT/tooling/control-ratchet/check-control-ratchet.sh"
SELF="$ROOT/tooling/blind-spot-proofs/prove.sh"
GUARDS=( "$DOCTOR" "$HOOK" "$PARITY" "$STALE" "$RUNPROV" "$MCPAUDIT" "$FENCE" "$BOUND" "$CPOINT" "$NGATE" "$PSAN" "$DOCCOV" \
         "$GCHECK" "$GRUN" "$GHOOKS" "$DOCPATHS" "$VEREVENT" "$ADOPT" "$RATCHET" )
for g in "${GUARDS[@]}" "$SELF" "$ROOT/tooling/.gitattributes"; do
  [[ -r "$g" ]] || { echo "prove: cannot read guard $g" >&2; exit 2; }
done
command -v git >/dev/null || { echo "prove: git unavailable" >&2; exit 2; }

WORK="$(mktemp -d 2>/dev/null)" || { echo "prove: cannot create temp dir" >&2; exit 2; }
trap 'rm -rf "$WORK"' EXIT

# Fixture repositories must not inherit this machine's git configuration. A
# signing requirement, a hooks path, a line-ending conversion or a default
# branch name would each change what a fixture commit is, and the proofs would
# then pass or fail by machine. Every git below reads one config file, written
# here, and nothing else. The real root is named safe in it because git already
# trusted it to get this far.
mkdir -p "$WORK/home" || { echo "prove: cannot create fixture home" >&2; exit 2; }
cat > "$WORK/home/.gitconfig" <<EOF
[user]
	name = proof
	email = proof@fixture.invalid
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
[safe]
	directory = $ROOT
EOF
export HOME="$WORK/home" XDG_CONFIG_HOME="$WORK/home/.config"
export GIT_CONFIG_GLOBAL="$WORK/home/.gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE 2>/dev/null || true

# In-place edit without `sed -i`, whose argument differs between GNU and BSD sed.
sedi() { local expr="$1" file="$2"; sed "$expr" "$file" > "$file.sedi" && mv "$file.sedi" "$file"; }

pass=0; failed=0
# A guard exits 0 (nothing found), 1 (finding) or 2 (could not run). Only 1 is
# "fired". A guard that crashes must not satisfy a control: before this mapping
# any non-zero exit read as "fired", so a guard broken outright passed every
# `catch` written against it.
verdict() { case "$1" in 0) echo silent ;; 1) echo fired ;; *) echo "could-not-run($1)" ;; esac; }
ok()   { pass=$((pass+1));   printf '  ok    %-6s %s\n' "$1" "$2"; }
bad()  { failed=$((failed+1)); printf '  FAIL  %-6s %s\n' "$1" "$2" >&2; }
blind(){ if [[ "$3" == "silent" ]]; then ok "$1" "blind: $2"; else bad "$1" "DECLARED BLIND BUT FIRED — narrow the declaration: $2"; fi; }
catch(){ if [[ "$3" == "fired"  ]]; then ok "$1" "control: $2"; else bad "$1" "CONTROL DID NOT FIRE — the guard is not running: $2"; fi; }
# A guard proven only on violations can fire for the wrong reason. mcp-audit did:
# a parser bug invented a phantom connector and a counting bug hid a real one, and
# each masked the other until a known-good input was run through. clean() asserts
# that correct input passes, which is the case that separates the two.
clean(){ if [[ "$3" == "silent" ]]; then ok "$1" "clean: $2"; else bad "$1" "CORRECT INPUT REJECTED — the guard fires on a valid case: $2"; fi; }
# refuses() asserts the third outcome: the guard could not see its subject and
# said so with exit 2, rather than reporting green on nothing.
refuses(){ if [[ "$3" == "could-not-run(2)" ]]; then ok "$1" "refuses: $2"; else bad "$1" "DID NOT REFUSE (observed: $3) — the guard reported on a subject it could not see: $2"; fi; }

# Fixture builders shared by the sections below. Each stops the whole run with
# exit 2 when a fixture cannot be built: a proof run against a fixture that is
# not what it was meant to be proves nothing, whichever way it comes out.
mk()  { mkdir -p "$1" && ( cd "$1" && git init -q . && git symbolic-ref HEAD refs/heads/main ) || {
        echo "prove: cannot init fixture $1" >&2; exit 2; }; }
ci()  { ( cd "$1" && git add -A >/dev/null 2>&1 && git commit -q --allow-empty -m "$2" >/dev/null 2>&1 ) || {
        echo "prove: fixture commit failed in $1 ($2)" >&2; exit 2; }; }
at()  { ( cd "$1" && git rev-parse "${2:-HEAD}" ) || { echo "prove: cannot resolve ${2:-HEAD} in $1" >&2; exit 2; }; }
fx()  { echo "prove: could not build the fixture: $1" >&2; exit 2; }

# Bytes that are not text. What a guard reads must not depend on the locale it
# is started in, so every guard sets the C locale for itself, and so does this
# harness. A proof that holds a guard to it starts the guard under a UTF-8
# locale by name. Two names are tried first, then whatever the system lists.
# Which of them take effect is a fact about the system, found by asking it:
# under a UTF-8 locale a character of two bytes counts as one. Two are enough.
UTF8=()
for loc in en_US.UTF-8 C.UTF-8 $(locale -a 2>/dev/null | grep -iE '\.utf-?8$' | head -4); do
  (( ${#UTF8[@]} >= 2 )) && break
  case " ${UTF8[*]-} " in *" $loc "*) continue ;; esac
  n="$(printf '\303\251' | LC_ALL="$loc" wc -m 2>/dev/null | tr -d '[:space:]')"
  [[ "$n" == "1" ]] && UTF8+=("$loc")
done
# On a system where none takes effect, every proof below that names a locale
# would run under C alone and pass without having tested what it states. That
# is a subject this harness cannot see, and it says so.
if (( ${#UTF8[@]} == 0 )); then
  echo "prove: no UTF-8 locale takes effect on this system (tried en_US.UTF-8, C.UTF-8 and what locale -a lists)" >&2
  echo "       the proofs that hold a guard to one answer under any locale cannot be run — refusing to report them confirmed" >&2
  exit 2
fi
echo "prove: UTF-8 locale(s) in effect on this system: ${UTF8[*]} — a proof that names a locale is run under each, and under C"
# under LOCALE DIR COMMAND... — a guard's output and exit, started in DIR under LOCALE
under() { local loc="$1" dir="$2"; shift 2; ( cd "$dir" && LC_ALL="$loc" "$BASH" "$@" 2>&1 </dev/null ); }
# holds TAG "what" EXIT "text the output must hold" DIR COMMAND...
# One declaration: with no locale in force, and under every UTF-8 locale this
# system has, the guard exits as stated and its output holds the stated text.
# The text matters as much as the exit. A guard that stops on its own error
# exits 1 as a finding does, and one that quotes a notice from grep where the
# line should be has reported something it did not read.
holds() {
  local tag="$1" what="$2" want_rc="$3" want_text="$4" dir="$5"; shift 5
  local loc out rc wrong=""
  for loc in C ${UTF8[@]+"${UTF8[@]}"}; do
    out="$(under "$loc" "$dir" "$@")"; rc=$?
    if [[ "$rc" != "$want_rc" ]] || ! grep -qF -- "$want_text" <<< "$out"; then
      wrong="$wrong [under $loc: exit $rc, $(printf '%s' "$out" | grep -v '^$' | head -1 | cut -c1-70)]"
    fi
  done
  if [[ -z "$wrong" ]]; then ok "$tag" "$what"
  else bad "$tag" "THE ANSWER CHANGED WITH THE LOCALE, OR WAS NOT THE ONE STATED — $what:$wrong"; fi
}
# Text as UTF-16 with its byte-order mark: every character followed by a zero byte.
utf16() { local s="$1" i; printf '\377\376'; for (( i = 0; i < ${#s}; i++ )); do printf '%s\0' "${s:i:1}"; done; }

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
last_rebase: 2026-08-01
last_doctor: 2026-08-02
bindings:
  sql_layout: A
  css_prefix: "--px-"
  cross_module: raw-sql
  reference_seed_home: src/Seeds/
  tier2_present: [FSE_POLICE.md]
deviations: []
```
EOF

# The stub marker the structural pass looks for is assembled here, not written
# out. A project that carries this harness runs that pass over it, and written
# literally the fixtures below were seven findings in every such project — found
# in SESSION_26 by rehearsing an adoption. What is planted is unchanged: each
# fixture file holds the marker whole.
MARK="TO""DO"
mkdir -p "$H"/{src/app,src/fse-doctor-ui,src/secret-scanner,src/scripts,src/Seeds,db/Mod,db/a/b/c,wwwroot/css}
: > "$H/FSE_POLICE.md"                                                    # exists but empty

printf 'class A { // HACK: unfinished\n}\n'                        > "$H/src/app/b01_hack.cs"
printf 'class A { // XXX: broken\n}\n'                             > "$H/src/app/b02_xxx.cs"
printf 'class A { int f(){ throw new NotSupportedException(); } }\n' > "$H/src/app/b03_othertype.cs"
printf 'class A { int f(){ } string g(){ return null; } }\n'       > "$H/src/app/b04_emptybody.cs"
printf '%s: unfinished\n' "$MARK"                                 > "$H/src/app/b05_marker.md"
printf '%s: unfinished\n' "$MARK"                                 > "$H/src/app/b06_marker.txt"
printf 'class A { // %s: real stub\n}\n' "$MARK"                  > "$H/src/fse-doctor-ui/b07_path.cs"
printf 'class A { // %s: real stub\n}\n' "$MARK"                  > "$H/src/secret-scanner/b08_path.cs"
printf 'const s = { color: "#ff8800", pad: "12px" };\n'            > "$H/src/app/b09_style.js"
printf 'export const S = () => <div style={{color:"#ff8800"}}/>;\n' > "$H/src/app/b10_style.tsx"
printf ':root {\n  --px-brand: #123456;\n}\n.hero { color: #ff8800; }\n' > "$H/wwwroot/css/b11_exempted.css"
printf 'DROP TABLE users;\n'                                       > "$H/src/scripts/b12_outside.sql"
printf 'DROP DATABASE production;\n'                               > "$H/db/Mod/013_create_thing.sql"
printf 'DROP TABLE users;\n'                                       > "$H/db/a/b/c/n01_deep.sql"
printf 'class A { // %s: untracked\n}\n' "$MARK"                  > "$H/src/app/b15_untracked.cs"
printf 'class A { // %s: control\n}\n' "$MARK"                    > "$H/src/app/c01_marker.cs"
printf '.hero { color: #ff8800; }\n'                               > "$H/wwwroot/css/c02_literal.css"
printf 'SELECT 1;\n'                                               > "$H/db/Mod/c03_badname.sql"
# A name outside ASCII, written as bytes so that this file stays ASCII. git
# prints such a name quoted and escaped unless asked not to, and through 1.13.1
# the doctor looked for the file under the quoted form and did not find it.
ACCENTED_CS="$(printf 'c04_marqu\303\251.cs')"
printf 'class A { // %s: control\n}\n' "$MARK"                    > "$H/src/app/$ACCENTED_CS"
# Bytes that are not text: one byte outside UTF-8 on the marker's own line; a
# NUL byte on the line above a marker; and a source file saved as UTF-16.
printf 'class A {\n// %s: caf\351\n}\n' "$MARK"                    > "$H/src/app/c05_octet.cs"
printf 'class A {\n// pad \000 pad\n// %s: control\n}\n' "$MARK"  > "$H/src/app/c06_nul.cs"
utf16 "$(printf 'class A {\n// %s: control\n}' "$MARK")"           > "$H/src/app/c07_wide.cs"

( cd "$H" && git add -A ':!src/app/b15_untracked.cs' >/dev/null 2>&1 && git commit -qm fixture >/dev/null 2>&1 ) || {
  echo "prove: cannot commit fixture holding" >&2; exit 2; }

DOUT="$("$BASH" "$DOCTOR" --root "$H" --file "$H/FSE_CONFORMANCE.md" --no-net --quiet 2>&1)"
[[ -n "$DOUT" ]] || { echo "prove: fse-doctor produced no output at all" >&2; exit 2; }
seen() { grep -qF "$1" <<<"$DOUT" && echo fired || echo silent; }

blind USO-01 "marker spelling outside the three the pass reads (HACK)"         "$(seen b01_hack.cs)"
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
catch USO-01 "marker in a tracked .cs file whose name is outside ASCII"          "$(seen "$ACCENTED_CS")"
catch USO-08 "visual literal in a .css file declaring no token"                  "$(seen c02_literal.css)"
catch USO-13 "a misnamed script under db/"                                       "$(seen c03_badname.sql)"
catch USO-13 "a misnamed script nested deeper than db/{Module}/"                 "$(seen n01_deep.sql)"
# Read as bytes, with the NUL bytes taken out. Through 1.13.1 the first of these
# was reported at no line, under a notice from grep, and the second not at all.
catch USO-01 "marker in a file that holds a NUL byte, reported at its line"      "$(seen c06_nul.cs:3)"
catch USO-01 "marker in a source file saved as UTF-16, reported at its line"     "$(seen c07_wide.cs:2)"
holds USO-01 "control: marker on a line holding a byte outside UTF-8, at its line, under any locale" \
  1 "c05_octet.cs:2" "$H" "$DOCTOR" --root "$H" --file "$H/FSE_CONFORMANCE.md" --no-net --quiet

# What the conformance file itself states. Asked of a second holding with
# nothing in it to find, so that each verdict is the doctor's answer to the
# one value a case changes. Through 1.15.0 the doctor reported the template of
# every release from 1.3.0 to 1.13.0 clean as it shipped: each value in it is
# valid by its form, and nothing asked whether anybody had set it.
H2="$WORK/holding2"; D2="$WORK/conformance"
mk "$H2"; mkdir -p "$H2/src/Seeds" "$H2/wwwroot/css" "$H2/docs" "$D2" || fx "doctor/holding2"
printf 'class A { }\n' > "$H2/src/app.cs"
printf 'a standing seed\n' > "$H2/src/Seeds/001.txt"
# One module reading another's tables with a statement of its own, which is
# what the cross-module binding is a choice about.
mkdir -p "$H2/src/Billing" "$H2/dist" || fx "doctor/holding2"
printf 'class Report { string q = "SELECT total FROM Orders.Invoices"; }\n' > "$H2/src/Billing/Report.cs"
# Build output, tracked: the structural pass leaves it out, and says how much.
printf 'bundle\n' > "$H2/dist/bundle.js"
# One stylesheet: a token declared under the holding's prefix, and a literal
# beside it. Declaring the token exempts the file whole, a form planted above.
printf ':root {\n  --px-brand: #123456;\n}\n.hero { color: #ff8800; }\n' > "$H2/wwwroot/css/site.css"
ci "$H2" "a holding with nothing to find"
d2_good() { cat <<'CONF'
```yaml
conformance_schema: 1
holding: ProofHolding
fse_core_pin: v1.4.1
last_rebase: 2026-08-01
last_doctor: 2026-08-02
bindings:
  sql_layout: A
  css_prefix: "--px-"
  cross_module: raw-sql
  reference_seed_home: src/Seeds/
  tier2_present: []
deviations: []
```
CONF
}
# d2_write NAME EXPRESSION... — the file above with the edits given, as NAME
d2_write() {
  local name="$1" args=() e; shift
  for e in "$@"; do args+=(-e "$e"); done
  d2_good | sed "${args[@]}" > "$D2/$name.md" || fx "doctor/$name"
  d2_good | cmp -s - "$D2/$name.md" && fx "doctor/$name: the edit changed nothing"
}
# d2_entry NAME SUMMARY REASON [DATE] — the file above with one entry in its ledger
d2_entry() {
  d2_good | sed '/^deviations: \[\]$/,$d' > "$D2/$1.md" || fx "doctor/$1"
  printf '%s\n' 'deviations:' '  - id: DEV-001' '    rule: USO-06' "    summary: $2" "    reason: $3" \
    '    status: accepted' '    scope: "src/**/Example/*.cshtml"' "    date: ${4:-2026-08-01}" '```' >> "$D2/$1.md" || fx "doctor/$1"
}
# dx_ask ROOT NAME [TEXT...] — the doctor's verdict on NAME, at ROOT.
# With TEXT, "fired" means it exited 1 and its findings hold every TEXT. A
# control satisfied by some other finding has shown nothing about its own.
dx_ask() {
  local root="$1" name="$2" out rc t; shift 2
  out="$("$BASH" "$DOCTOR" --root "$root" --file "$D2/$name.md" --no-net --quiet 2>&1 </dev/null)"; rc=$?
  if (( rc == 1 )); then
    for t in "$@"; do
      grep '^FAIL:' <<<"$out" | grep -qF -- "$t" || { echo "fired-without-saying: $t"; return 0; }
    done
  fi
  verdict "$rc"
}
# d2_ask NAME [TEXT...] — the same, in the second holding
d2_ask() { dx_ask "$H2" "$@"; }
# dy_ask ROOT NAME [+TEXT | -TEXT | =TEXT | /TEXT]... — the doctor's verdict on
# NAME, at ROOT. A finding that holds +TEXT has to be there, one that holds -TEXT
# has to be absent, =TEXT has to be held by one finding and no more, and /TEXT
# has to be in no line the doctor prints, a warning included, or the verdict says
# which was not so: an exit read alone cannot tell a scope that was applied from
# one that was applied to the wrong entry.
dy_ask() {
  local root="$1" name="$2" out rc t; shift 2
  out="$("$BASH" "$DOCTOR" --root "$root" --file "$D2/$name.md" --no-net --quiet 2>&1 </dev/null)"; rc=$?
  for t in "$@"; do
    case "$t" in
      +*) grep '^FAIL:' <<<"$out" | grep -qF -- "${t#+}" || { echo "without-saying: ${t#+}"; return 0; } ;;
      -*) grep '^FAIL:' <<<"$out" | grep -qF -- "${t#-}" && { echo "while-saying: ${t#-}"; return 0; } ;;
      =*) [[ "$(grep '^FAIL:' <<<"$out" | grep -cF -- "${t#=}")" == 1 ]] || { echo "not-said-once: ${t#=}"; return 0; } ;;
      /*) grep -qF -- "${t#/}" <<<"$out" && { echo "while-printing: ${t#/}"; return 0; } ;;
      *)  fx "doctor/$name: dy_ask was given a text with no sign" ;;
    esac
  done
  verdict "$rc"
}
# d2_prefix NAME PREFIX — the file above with its token prefix written as given, character for character
d2_prefix() {
  d2_good | while IFS= read -r line; do
    case "$line" in '  css_prefix: '*) printf '  css_prefix: "%s"\n' "$2" ;; *) printf '%s\n' "$line" ;; esac
  done > "$D2/$1.md" || fx "doctor/$1"
  grep -qF -- "css_prefix: \"$2\"" "$D2/$1.md" || fx "doctor/$1: the prefix was not written"
}
d2_state() { printf '%s\n' '# State' '' '## Identity' '' "$@" > "$H2/FSE_STATE.md" || fx "doctor/state"; }

d2_good > "$D2/good.md" || fx "doctor/good"
clean doctor "a conformance file that is filled in, in a holding with nothing to find" "$(d2_ask good)"
# A clean run says what it read: four tracked files, and one left out.
clean doctor "a clean run says how many tracked files it read and how many it left out" \
  "$(out="$("$BASH" "$DOCTOR" --root "$H2" --file "$D2/good.md" --no-net 2>&1 </dev/null)"; rc=$?
     if (( rc == 0 )) && ! grep -qF -- 'clean — 4 tracked file(s) in the structural pass, 1 under build or vendor paths left out' <<<"$out"; then
       echo "clean-without-saying-what-it-read"; else verdict "$rc"; fi)"

# The file as 1.13.0 shipped it, and as every release from 1.3.0 had.
cat > "$D2/shipped.md" <<'SHIPPED' || fx "doctor/shipped"
```yaml
# fse-doctor parses this block. Human reads it directly. Universal rules are not duplicated here.
conformance_schema: 1              # format version of THIS file; lets fse-doctor parse safely as the schema evolves
holding: ExampleHolding            # holding identifier (local, never a public value)
fse_core_pin: v1.0.0               # exact fse-core tag fetched during VERIFY
last_rebase: 2026-01-01            # UTC date this holding last adopted a core version
last_doctor: 2026-01-01            # UTC date fse-doctor last ran a structural pass

bindings:
  sql_layout: A                   # A = per-module db/{Module}/ | B = flat db/migrations/ applied ledger
  css_prefix: "--ex-"             # project CSS custom-property token prefix
  cross_module: raw-sql           # raw-sql | contracts | both
  reference_seed_home: src/Database/Seeds/
  tier2_present: []               # list of Tier 2 files present, e.g. [FSE_POLICE.md, FSE_SCHEMA.md]

deviations:
  - id: DEV-001
    rule: USO-06                  # USO id or named core rule this deviation is measured against
    summary: one-line description of the deviation
    reason: why the deviation exists and cannot be removed now
    status: accepted              # accepted | remediation-planned
    remediate_by:                 # optional UTC date; only meaningful when status is remediation-planned
    scope: "src/**/Example/*.cshtml"   # optional glob; if present, fse-doctor suppresses matches here
    date: 2026-01-01
```
SHIPPED
catch doctor "the conformance file as 1.13.0 shipped it, never opened: the holding, the pin, both dates and the example deviation, each named" \
  "$(d2_ask shipped 'schema | holding is ExampleHolding' 'schema | fse_core_pin is v1.0.0' 'schema | last_rebase is 2026-01-01' 'schema | last_doctor is 2026-01-01' 'summary is the template' 'reason is the template')"

d2_write c-holding 's/^holding: .*/holding: ExampleHolding/'
catch doctor "a holding left at the example name the template carried through 1.15.0" "$(d2_ask c-holding 'schema | holding is ExampleHolding')"
d2_write c-holding-slot 's/^holding: .*/holding: "[holding identifier]"/'
catch doctor "a holding left as the template's slot"                             "$(d2_ask c-holding-slot 'schema | holding is still')"

d2_write c-pin 's/^fse_core_pin: .*/fse_core_pin: v1.0.0/'
catch doctor "a pin on a release that holds no doctor, the template's default through 1.13.0" "$(d2_ask c-pin 'schema | fse_core_pin is v1.0.0')"
d2_write c-pin-last 's/^fse_core_pin: .*/fse_core_pin: v1.2.1/'
catch doctor "a pin on the last release before the first that holds a doctor"    "$(d2_ask c-pin-last 'schema | fse_core_pin is v1.2.1')"
d2_write k-pin 's/^fse_core_pin: .*/fse_core_pin: v1.3.0/'
clean doctor "a pin on the first release that holds a doctor"                    "$(d2_ask k-pin)"
d2_write k-pin-major 's/^fse_core_pin: .*/fse_core_pin: v2.0.0/'
clean doctor "a pin in a later major, whose minor number is below the floor's"   "$(d2_ask k-pin-major)"

d2_write c-rebase 's/^last_rebase: .*/last_rebase: 2026-01-01/'
catch doctor "a rebase date earlier than the first release that carried this file" "$(d2_ask c-rebase 'schema | last_rebase is 2026-01-01')"
d2_write c-doctor 's/^last_doctor: .*/last_doctor: 2026-07-25/'
catch doctor "a doctor date one day earlier than the first release that carried a doctor" "$(d2_ask c-doctor 'schema | last_doctor is 2026-07-25')"
d2_write k-dates 's/^last_rebase: .*/last_rebase: 2026-07-26/' 's/^last_doctor: .*/last_doctor: 2026-07-26/'
clean doctor "both dates on the day that release was cut"                        "$(d2_ask k-dates)"

d2_entry c-summary 'one-line description of the deviation' 'the vendor bundle cannot be rethemed yet'
catch doctor "a deviation whose summary is the template's example text"          "$(d2_ask c-summary 'summary is the template')"
d2_entry c-reason 'legacy styles predate the tokens' 'why the deviation exists and cannot be removed now'
catch doctor "a deviation whose reason is the template's example text"           "$(d2_ask c-reason 'reason is the template')"
d2_entry k-entry 'legacy styles predate the tokens' 'the vendor bundle cannot be rethemed yet'
clean doctor "the same entry with a summary and a reason of its own"             "$(d2_ask k-entry)"

d2_write c-layout 's/^  sql_layout: .*/  sql_layout: "[A or B]"/'
catch doctor "a layout left as the template's slot"                              "$(d2_ask c-layout 'schema | bindings.sql_layout is still')"
d2_write c-prefix 's/^  css_prefix: .*/  css_prefix: "[--prefix-]"/'
catch doctor "a token prefix left as the template's slot"                        "$(d2_ask c-prefix 'schema | bindings.css_prefix is still')"
d2_write c-cross 's/^  cross_module: .*/  cross_module: "[raw-sql, contracts or both]"/'
catch doctor "a cross-module choice left as the template's slot"                 "$(d2_ask c-cross 'schema | bindings.cross_module is still')"
d2_write c-seeds 's/^  reference_seed_home: .*/  reference_seed_home: "[directory of the standing seeds]"/'
# A slot names no directory. It is refused for what it is, once, and the doctor
# does not go on to warn that a directory of that name is missing.
catch doctor "a seed home left as the template's slot: refused, and not also reported as a directory that does not exist" \
  "$(dy_ask "$H2" c-seeds '+schema | bindings.reference_seed_home is still' '/does not exist')"

# The prefix is text. Written as a pattern that matches every line, it used to
# exempt every stylesheet from the token rule, under a warning and exit 0.
d2_write c-pattern 's/^  css_prefix: .*/  css_prefix: ".*"/'
catch doctor "a token prefix written as a pattern that matches every line, over a stylesheet holding a hard-coded colour" "$(d2_ask c-pattern 'USO-08 | wwwroot/css/site.css')"
# A dot would match the letter that stands where it is, and a bar would offer
# the real prefix as its other side. Read as text, neither names the token file.
d2_prefix c-dot '--p.-'
catch doctor "a token prefix holding a dot, over a token file the dot would match if it were read as a pattern" "$(d2_ask c-dot 'USO-08 | wwwroot/css/site.css')"
d2_prefix c-bar 'zz|--px-'
catch doctor "a token prefix holding a bar, over a token file one side of it would match if it were read as a pattern" "$(d2_ask c-bar 'USO-08 | wwwroot/css/site.css')"
# And every character the pattern language reads, in one prefix. A stylesheet
# that declares a token under exactly those characters is the token file. Read
# under any other prefix, the same stylesheet is two findings.
ODD='--a.b*c+d?e(f)g[h]i{2}j|k^l$m\n-'
H4="$WORK/holding4"; mk "$H4"; mkdir -p "$H4/src/Seeds" "$H4/wwwroot/css" || fx "doctor/holding4"
printf 'class A { }\n' > "$H4/src/app.cs"; printf 'a standing seed\n' > "$H4/src/Seeds/001.txt"
printf '%s\n' ':root {' "  ${ODD}brand: #123456;" '}' '.hero { color: #ff8800; }' > "$H4/wwwroot/css/site.css"
grep -qF -- "${ODD}brand" "$H4/wwwroot/css/site.css" || fx "doctor/holding4: the token was not written as given"
ci "$H4" "a holding whose token prefix is made of the characters a pattern reads"
d2_prefix k-odd "$ODD"
clean doctor "a token file declared under a prefix made of every character the pattern language reads" "$(dx_ask "$H4" k-odd)"
catch doctor "the same stylesheet, read under a prefix it does not declare"      "$(dx_ask "$H4" good 'USO-08 | wwwroot/css/site.css')"

# The state file states the version a second time. One field is read.
d2_state '- **Project:** proof' '- **FSE Version:** 1.0.0'
catch doctor "a state file whose version field names a release other than the pin" "$(d2_ask good 'claim | FSE_STATE.md states FSE version 1.0.0')"
d2_state '- **Project:** proof' '- **FSE Version:** 1.4.1'
clean doctor "a state file whose version field names the pinned release"         "$(d2_ask good)"
d2_state '- **FSE Version:** v1.4.1 (the tag pinned in FSE_CONFORMANCE.md)'
clean doctor "the same field written with the tag's own letter and a note after it" "$(d2_ask good)"
# The field is the line that is one, and not the first line that holds a number.
d2_state 'Adopted at release 1.0.0, and moved since.' '' '- **FSE Version:** 1.4.1'
clean doctor "a state file that names an older release in its prose, above a version field that names the pinned one" "$(d2_ask good)"
d2_state '- **FSE Version:** [the fse-core version this project follows]'
blind doctor "a state file whose version field is still a slot and holds no number" "$(d2_ask good)"
d2_state '- **FSE Version:** 1.4.1' '' 'This project follows FSE 1.0.0.'
blind doctor "a stale version in the state file, written anywhere but its version field" "$(d2_ask good)"
d2_state '- **FSE Version:** 1.0.0, moving to 1.4.1'
blind doctor "a stale version beside the pinned one, in the same field"          "$(d2_ask good)"
d2_state '- **FSE Version:** 1.4.1' '- **FSE Version:** 1.0.0'
blind doctor "a second version field below the first, naming another release"    "$(d2_ask good)"
d2_state '- **FSE Version:** 1.0.0'; mv "$H2/FSE_STATE.md" "$H2/docs/FSE_STATE.md" || fx "doctor/state elsewhere"
blind doctor "a state file that is not at the root, naming another release"      "$(d2_ask good)"

# Values that were typed, or might have been. Each is valid, and none can be
# told from a decision.
d2_write b-pin 's/^fse_core_pin: .*/fse_core_pin: v9.9.9/'
blind doctor "a pin on a release that does not exist, when the network is not asked" "$(d2_ask b-pin)"
d2_write b-date 's/^last_doctor: .*/last_doctor: 2099-01-01/'
blind doctor "a date on or after the floor that is not the day it happened, one that has not come included" "$(d2_ask b-date)"
d2_write b-holding 's/^holding: .*/holding: exampleholding/'
blind doctor "the example holding name in another spelling"                      "$(d2_ask b-holding)"
d2_entry b-entry 'One-line description of the deviation.' 'Why the deviation exists and cannot be removed now.'
blind doctor "the example deviation with each of its two instructions changed by a letter" "$(d2_ask b-entry)"
d2_entry b-entry-date 'legacy styles predate the tokens' 'the vendor bundle cannot be rethemed yet' 2026-01-01
blind doctor "an entry with a summary and a reason of its own, under the date the example carried" "$(d2_ask b-entry-date)"
d2_write b-binding 's|^  reference_seed_home: .*|  reference_seed_home: src/Database/Seeds/|'
blind doctor "a binding left at an example an earlier release shipped, here the seed home, in a project with no such directory" "$(d2_ask b-binding)"
# The token prefix left at the example. Where the project's token file declares
# another prefix, that file is no longer taken for the token file and its own
# literals are found: a wrong prefix is loud. Where there is no stylesheet,
# nothing reads the prefix and nothing is said.
d2_write b-prefix 's|^  css_prefix: .*|  css_prefix: "--ex-"|'
catch doctor "the token prefix left at the example an earlier release shipped, in a project whose token file declares another" "$(d2_ask b-prefix 'USO-08 | wwwroot/css/site.css')"
H3="$WORK/holding3"; mk "$H3"; mkdir -p "$H3/src/Seeds" || fx "doctor/holding3"
printf 'class A { }\n' > "$H3/src/app.cs"; printf 'a standing seed\n' > "$H3/src/Seeds/001.txt"
ci "$H3" "a holding with no stylesheet"
blind doctor "the same prefix in a project with no stylesheet for it to be wrong about" "$(dx_ask "$H3" b-prefix)"
# A binding held to its form and to nothing else. The tree reads another
# module's tables with a statement of its own, and says it does not.
d2_write b-cross 's|^  cross_module: .*|  cross_module: contracts|'
blind doctor "a tree that reads another module's tables with raw SQL, under a binding that says contracts" "$(d2_ask b-cross)"

# A subject the structural pass did not read. Each of these holds a file with
# a marker in it, and through 1.15.0 each was reported clean.
# d_at ROOT TEXT — the doctor's verdict at ROOT. A refusal counts when it says
# TEXT: the doctor also refuses a file it cannot find, and that is not this.
d_at() {
  local out rc
  out="$("$BASH" "$DOCTOR" --root "$1" --file "$1/FSE_CONFORMANCE.md" --no-net --quiet 2>&1 </dev/null)"; rc=$?
  if (( rc == 2 )) && ! grep -qF -- "$2" <<<"$out"; then echo "refused-without-saying: $2"; return 0; fi
  verdict "$rc"
}
d_plant() { mkdir -p "$1" && d2_good > "$1/FSE_CONFORMANCE.md" && printf 'class A { // %s: never read\n}\n' "$MARK" > "$1/unread.cs" || fx "doctor/$1"; }
# Wherever this system keeps its temporary files, nothing above the fixture is
# to be taken for its repository: git is told to look no higher, and asked.
d_plant "$WORK/norepo-holding"
( export GIT_CEILING_DIRECTORIES="$WORK"; cd "$WORK/norepo-holding" && git rev-parse --is-inside-work-tree >/dev/null 2>&1 ) \
  && fx "doctor/norepo-holding: git finds a repository there"
refuses doctor "a root that is not inside a git repository"                      "$(export GIT_CEILING_DIRECTORIES="$WORK"; d_at "$WORK/norepo-holding" 'is not inside a git repository')"
mk "$WORK/untracked-holding"; d_plant "$WORK/untracked-holding"
refuses doctor "a repository that tracks nothing"                                "$(d_at "$WORK/untracked-holding" 'git tracks no file')"
mk "$WORK/vendored-holding"; d_plant "$WORK/vendored-holding/dist"
( cd "$WORK/vendored-holding" && git add dist/unread.cs >/dev/null 2>&1 && git commit -q -m "a build directory, tracked" >/dev/null 2>&1 ) || fx "doctor/vendored-holding"
cp "$WORK/vendored-holding/dist/FSE_CONFORMANCE.md" "$WORK/vendored-holding/FSE_CONFORMANCE.md" || fx "doctor/vendored-holding"
refuses doctor "a repository whose every tracked file is under a build or vendor path" "$(d_at "$WORK/vendored-holding" 'is under a build or vendor path')"

# The ledger, and how an entry of it is read. A fifth holding: two stylesheets,
# each holding a hard-coded colour and declaring no token, so each is a finding
# of the token rule until an entry scopes it.
H5="$WORK/holding5"; mk "$H5"; mkdir -p "$H5/src/Seeds" "$H5/src/ui" "$H5/wwwroot/css/legacy" || fx "doctor/holding5"
printf 'class A { }\n' > "$H5/src/app.cs"; printf 'a standing seed\n' > "$H5/src/Seeds/001.txt"
printf '.hero { color: #ff8800; }\n' > "$H5/src/ui/site.css"
printf '.old { color: #112233; }\n' > "$H5/wwwroot/css/legacy/old.css"
ci "$H5" "a holding with two stylesheets, each a finding"
# d5_ledger NAME LINE... — the filled-in file with the lines given in place of its empty ledger
d5_ledger() {
  local name="$1"; shift
  d2_good | sed '/^deviations: \[\]$/,$d' > "$D2/$name.md" || fx "doctor/$name"
  printf '%s\n' "$@" '```' >> "$D2/$name.md" || fx "doctor/$name"
  grep -q '^deviations' "$D2/$name.md" || fx "doctor/$name: no ledger was written"
}
d5_ask() { dy_ask "$H5" "$@"; }
IN_SRC='USO-08 | src/ui/site.css'; IN_LEGACY='USO-08 | wwwroot/css/legacy/old.css'
# One entry, as the template shows one: it accepts the legacy folder against the token rule.
LEGACY=( '  - id: DEV-001' '    rule: USO-08' '    summary: the legacy stylesheet is kept until the redesign'
         '    reason: the redesign replaces it' '    status: accepted' '    scope: "wwwroot/css/legacy/**"' '    date: 2026-08-14' )

d5_ledger l-none 'deviations: []'
catch doctor "two stylesheets that hold a hard-coded colour, and no deviation recorded: each is a finding" \
  "$(d5_ask l-none "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-one 'deviations:' "${LEGACY[@]}"
catch doctor "one entry that accepts one folder: the stylesheet outside it is a finding, and the one inside it is not" \
  "$(d5_ask l-one "+$IN_SRC" "-$IN_LEGACY")"

# Through 1.15.0 an entry opened only at a line beginning with a list mark and
# the word id, and every field line went to whichever entry was open. A second
# entry written with its rule first was never opened: its scope replaced the
# first entry's, the finding nobody had accepted was suppressed, and the one
# that had been accepted was reported.
d5_ledger l-second 'deviations:' "${LEGACY[@]}" \
  '  - rule: USO-01' '    id: DEV-002' '    summary: stubs in the importer' '    reason: the importer is being replaced' \
  '    status: accepted' '    scope: "src/**"' '    date: 2026-08-15'
catch doctor "a second entry written with its rule first, scoped to the source tree for another rule: its scope is not given to the entry before it" \
  "$(d5_ask l-second "+$IN_SRC" "-$IN_LEGACY" '-ledger |')"
d5_ledger l-only 'deviations:' '  - rule: USO-08' '    id: DEV-001' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
clean doctor "an only entry written with its rule first and its id beneath: it is read, and it scopes what it names" "$(d5_ask l-only)"
d5_ledger l-lone 'deviations:' '  -' '    id: DEV-001' '    rule: USO-08' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
clean doctor "an entry opened by a list mark alone on its line, its fields beneath" "$(d5_ask l-lone)"
d5_ledger l-margin 'deviations:' '- id: DEV-001' '  rule: USO-08' '  summary: the legacy stylesheet is kept until the redesign' \
  '  reason: the redesign replaces it' '  status: accepted' '  scope: "wwwroot/css/legacy/**"' '  date: 2026-08-14' \
  '- id: DEV-002' '  rule: USO-08' '  summary: the product page is restyled with it' '  reason: one redesign covers both' \
  '  status: accepted' '  scope: "src/ui/**"' '  date: 2026-08-15'
clean doctor "two entries whose list marks stand at the margin of the block, each scoping one stylesheet" "$(d5_ask l-margin)"

d5_ledger l-noid 'deviations:' '  - rule: USO-08' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
catch doctor "an entry that states no id: it is a finding, and its scope covers nothing" \
  "$(d5_ask l-noid '+ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-emptyid 'deviations:' '  - id:' '    rule: USO-08' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
catch doctor "an entry whose id key has nothing after it" \
  "$(d5_ask l-emptyid '+ledger | an entry of the ledger states no id' "+$IN_SRC")"
# Nothing of an entry that was not read is carried into the one after it.
d5_ledger l-noid-then 'deviations:' '  - rule: USO-08' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-14' "${LEGACY[@]}"
catch doctor "an entry that states no id and is scoped to every path, then an entry with one: the second is read as it is written" \
  "$(d5_ask l-noid-then '=ledger | an entry of the ledger states no id' "+$IN_SRC" "-$IN_LEGACY" '-is written twice')"
d5_ledger l-nomark 'deviations:' '  id: DEV-001' '  rule: USO-08' '  summary: every stylesheet is kept until the redesign' \
  '  reason: the redesign replaces them' '  status: accepted' '  scope: "**"' '  date: 2026-08-14'
catch doctor "the fields of an entry written with no list mark before them: said once, for the first of them, and nothing is suppressed" \
  "$(d5_ask l-nomark '=is written in the ledger with no entry open' '+ledger | id is written in the ledger' "+$IN_SRC" "+$IN_LEGACY")"
# What was written before an entry opened is not carried into the entry that
# opens after it.
d5_ledger l-stray 'deviations:' '  rule: USO-08' '  scope: "**"' '  - id: DEV-001' '    rule: USO-08' \
  '    summary: the legacy stylesheet is kept until the redesign' '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14'
catch doctor "a rule and a scope of every path written before the first list mark, then an entry that states no scope: the entry does not take them" \
  "$(d5_ask l-stray '=is written in the ledger with no entry open' "+$IN_SRC" "+$IN_LEGACY" '-is written twice')"
d5_ledger l-inline 'deviations: [{id: DEV-001, rule: USO-08, scope: "**"}]'
catch doctor "a ledger written on the deviations line itself, in brackets" \
  "$(d5_ask l-inline '+ledger | deviations is given on its own line' "+$IN_SRC")"

# What is inside a field of an entry is not that entry's field. Through 1.15.0
# a list inside an entry, whose item carried a scope of every path, widened the
# entry to every path, and the run ended clean.
d5_ledger l-nested 'deviations:' "${LEGACY[@]}" '    history:' '      - status: proposed' '        scope: "**"' '        date: 2026-08-01'
catch doctor "a list inside an entry whose item carries a scope of every path: the entry keeps its own scope" \
  "$(d5_ask l-nested "+$IN_SRC" "-$IN_LEGACY" '-ledger |')"
# The same list in an entry that states no scope of its own. Nothing inside a
# field is the entry's, so the entry scopes nothing.
d5_ledger l-nested-only 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: the legacy stylesheet is kept until the redesign' \
  '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14' \
  '    history:' '      - status: proposed' '        scope: "**"' '        date: 2026-08-01'
catch doctor "the same list in an entry with no scope of its own: the item's scope is not the entry's, and nothing is suppressed" \
  "$(d5_ask l-nested-only "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
# Not a list this time: a field of the entry that holds fields of its own, one
# of them named scope. Through 1.15.0 it was the entry's scope, and the run
# ended clean.
d5_ledger l-nested-map 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: the legacy stylesheet is kept until the redesign' \
  '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14' '    review:' '      scope: "**"'
catch doctor "a field of an entry that holds a scope of every path among fields of its own: it is not the entry's scope" \
  "$(d5_ask l-nested-map "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
# A comment is not content. One standing deeper than the fields, before the
# first of them, does not move the column the entry's fields are read at.
d5_ledger l-comment 'deviations:' '  -' '        # accepted at the design review' '    id: DEV-001' '    rule: USO-08' \
  '    summary: the legacy stylesheet is kept until the redesign' '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14' \
  '    review:' '      scope: "**"'
catch doctor "the same entry opened by a list mark alone, with a comment standing deeper than its fields before the first of them" \
  "$(d5_ask l-comment "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
# The fields of an entry stand at one column. Written deeper than the id they
# are not fields of the entry, and each is reported missing.
d5_ledger l-deeper 'deviations:' '  - id: DEV-001' '      rule: USO-08' '      summary: every stylesheet is kept until the redesign' \
  '      reason: the redesign replaces them' '      status: accepted' '      scope: "**"' '      date: 2026-08-14'
catch doctor "the fields of an entry written deeper than its id: none is read, and the entry is reported without them" \
  "$(d5_ask l-deeper '+deviation DEV-001 | rule is missing' "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-globs 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope:' '      - "wwwroot/css/legacy/**"' '      - "src/ui/**"' '    date: 2026-08-14'
catch doctor "a scope written as a list of globs scopes nothing: both findings it was meant to cover are reported" \
  "$(d5_ask l-globs "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"

# A field written twice. One of the two is read, and through 1.15.0 nothing was
# said: in an entry the last was read, so a second scope line widened the first.
d5_ledger l-scopes 'deviations:' "${LEGACY[@]}" '    scope: "**"'
catch doctor "a scope written twice in one entry, the second naming every path: it is a finding, and the first is the one applied" \
  "$(d5_ask l-scopes '+scope is written twice in one entry' "+$IN_SRC" "-$IN_LEGACY")"
d2_good | sed 's/^fse_core_pin: v1\.4\.1$/&\
fse_core_pin: v1.0.0/' > "$D2/c-twice.md" || fx "doctor/c-twice"
[[ "$(grep -c '^fse_core_pin:' "$D2/c-twice.md")" == 2 ]] || fx "doctor/c-twice: the second pin was not written"
catch doctor "a key written twice at the margin of the block, here the pin, the second on a release that holds no doctor: it is a finding, and the first is the one read" \
  "$(dy_ask "$H2" c-twice '+schema | the block states fse_core_pin twice' '-schema | fse_core_pin is v1.0.0')"
d2_good | sed 's/^  css_prefix: .*$/&\
  css_prefix: ".*"/' > "$D2/c-twice-binding.md" || fx "doctor/c-twice-binding"
[[ "$(grep -c '^  css_prefix:' "$D2/c-twice-binding.md")" == 2 ]] || fx "doctor/c-twice-binding: the second prefix was not written"
catch doctor "a binding written twice, the second a pattern that matches every line: it is a finding, and the first is the one read" \
  "$(dy_ask "$H2" c-twice-binding '+schema | the bindings state css_prefix twice' '-USO-08 | wwwroot/css/site.css')"

# No deviation recorded, each way a file may say so.
d2_write k-ledger-bare 's/^deviations: \[\]$/deviations:/'
clean doctor "a deviations key with nothing after it and nothing beneath it"   "$(d2_ask k-ledger-bare)"
d2_write k-ledger-null 's/^deviations: \[\]$/deviations: null/'
clean doctor "a deviations key that says null"                                 "$(d2_ask k-ledger-null)"
d2_write k-ledger-tilde 's/^deviations: \[\]$/deviations: ~/'
clean doctor "a deviations key that says nothing with a tilde"                 "$(d2_ask k-ledger-tilde)"
d2_write k-ledger-null-cap 's/^deviations: \[\]$/deviations: Null/'
clean doctor "a deviations key that says null with a capital"                  "$(d2_ask k-ledger-null-cap)"
d2_write k-ledger-null-caps 's/^deviations: \[\]$/deviations: NULL/'
clean doctor "a deviations key that says null in capitals"                     "$(d2_ask k-ledger-null-caps)"
d2_write k-ledger-spaced 's/^deviations: \[\]$/deviations: [ ]/'
clean doctor "an empty ledger written with a space inside its brackets"        "$(d2_ask k-ledger-spaced)"
d2_write k-ledger-tabbed "s/^deviations: \\[\\]\$/deviations: [$(printf '\t')]/"
grep -q "^deviations: \\[$(printf '\t')\\]\$" "$D2/k-ledger-tabbed.md" || fx "doctor/k-ledger-tabbed: the tab was not written"
clean doctor "an empty ledger written with a tab inside its brackets"          "$(d2_ask k-ledger-tabbed)"
# A word that means nothing in some other notation is not one of those.
d2_write c-ledger-word 's/^deviations: \[\]$/deviations: none/'
catch doctor "a deviations key followed by a word YAML does not read as no value" \
  "$(d2_ask c-ledger-word 'ledger | deviations is given on its own line')"
d2_write c-ledger-braces 's/^deviations: \[\]$/deviations: {}/'
catch doctor "a deviations key followed by an empty pair of braces, which is not a list" \
  "$(d2_ask c-ledger-braces 'ledger | deviations is given on its own line')"
# Saved with a carriage return at the end of every line, as an editor on one
# system leaves a file: the list mark alone on its line is still a list mark.
d5_ledger l-returns 'deviations:' '  -' '    id: DEV-001' '    rule: USO-08' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
awk '{ printf "%s\r\n", $0 }' "$D2/l-returns.md" > "$D2/l-returns.tmp" && mv "$D2/l-returns.tmp" "$D2/l-returns.md" || fx "doctor/l-returns"
[[ "$(tr -cd '\r' < "$D2/l-returns.md" | wc -c | tr -d ' ')" == "$(wc -l < "$D2/l-returns.md" | tr -d ' ')" ]] || fx "doctor/l-returns: the carriage returns were not written"
clean doctor "a conformance file saved with a carriage return on every line, its one entry opened by a list mark alone" "$(d5_ask l-returns)"
# awk, sed and grep as Git for Windows ships them take the carriage return off
# a line they read. On that system the reader never sees one, and the proof
# above passes whether or not the reader removes it. Here each of the three is
# made to leave it, as each does on Linux and on macOS, where this changes
# nothing. A tool that cannot be made to is a proof that cannot be run.
CRBIN="$WORK/crbin"; mkdir -p "$CRBIN" || fx "doctor/crbin"
cr_kept() { [[ "$(printf 'a\r\n' | "$@" | od -An -c | tr -d ' \n')" == 'a\r\n' ]]; }
cr_shim() {   # TOOL OPTION USE... — USE prints its input; OPTION makes TOOL leave a carriage return where it is
  local tool="$1" opt="$2"; shift 2
  cr_kept "$@" && return 0
  printf '%s\n' '#!/usr/bin/env bash' "exec \"$(command -v "$tool")\" $opt \"\$@\"" > "$CRBIN/$tool" && chmod +x "$CRBIN/$tool" || fx "doctor/crbin"
  ( PATH="$CRBIN:$PATH"; cr_kept "$@" ) || fx "doctor/crbin: $tool could not be made to leave a carriage return in place"
}
cr_shim awk '-v BINMODE=3' awk '{ print }'
cr_shim sed '-b' sed -n p
cr_shim grep '-U' grep a
clean doctor "the same file read where awk, sed and grep leave the carriage returns in place, as they do on Linux and on macOS" "$(PATH="$CRBIN:$PATH" d5_ask l-returns)"
d2_good | sed "s/^deviations: \\[\\]\$/deviations: []   # we haven't any/" > "$D2/k-ledger-note.md" || fx "doctor/k-ledger-note"
grep -qF -- "# we haven't any" "$D2/k-ledger-note.md" || fx "doctor/k-ledger-note: the comment was not written"
clean doctor "an empty ledger followed by a comment that holds an apostrophe"  "$(d2_ask k-ledger-note)"

# The fields of an entry stand at one column, and a line that stands short of
# them is nobody's. As first built in this release it was read as the entry's.
# An entry whose id is written further right than its other fields then has
# every other line short of its first, and so is a line written inside one of
# them: a scope of every path, inside a field the doctor does not know, was
# taken for the entry's own and the run ended clean. The doctor of 1.15.0
# reports both findings on that file, because it never opened the entry.
NOSCOPE=( '  - id: DEV-001' '    rule: USO-08' '    summary: the legacy stylesheet is kept until the redesign'
          '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14' )
SRC2=( '  - id: DEV-002' '    rule: USO-08' '    summary: the product page is restyled with it' '    reason: one redesign covers both'
       '    status: accepted' '    scope: "src/ui/**"' '    date: 2026-08-15' )
SHORT="a line stands short of the column this entry's fields are written at"
TABBED='a line of the ledger is indented with a tab'
STRAY='is written in the ledger with no entry open'
d5_ledger l-wide 'deviations:' '  -       id: DEV-001' "${NOSCOPE[@]:1}" '    owner:' '      scope: "**"'
catch doctor "an entry whose id stands further right than its other fields, with a scope of every path inside one of them: the entry ends at the first line short of its id, and nothing is suppressed" \
  "$(d5_ask l-wide "=ledger | deviation DEV-001 | $SHORT" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-short 'deviations:' "${NOSCOPE[@]}" '   scope: "**"'
catch doctor "a scope written one column short of its entry's fields: it is a finding, said once and as nothing else, and it scopes nothing" \
  "$(d5_ask l-short "=$SHORT" "-$STRAY" "+$IN_SRC" "+$IN_LEGACY")"
# The line ends the entry. What stands beneath it, back at the column of the
# fields, is not read into the entry it was written under.
d5_ledger l-short-then 'deviations:' "${NOSCOPE[@]}" '  owner: design-systems' '    scope: "**"'
catch doctor "a line short of an entry's fields, and beneath it a scope of every path at their column: the entry had ended, and the scope is nobody's" \
  "$(d5_ask l-short-then "=$SHORT" "=ledger | scope $STRAY" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-short-next 'deviations:' "${NOSCOPE[@]}" '   scope: "**"' "${SRC2[@]}"
catch doctor "the entry after one that a short line ended: it is read as it is written, and its scope applies" \
  "$(d5_ask l-short-next "=$SHORT" "-$STRAY" "-$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-short-each 'deviations:' "${NOSCOPE[@]}" '   scope: "**"' "${SRC2[@]}" '   remediate_by: 2027-01-31'
catch doctor "a short line in each of two entries: each is said, under its own entry" \
  "$(d5_ask l-short-each "=deviation DEV-001 | $SHORT" "=deviation DEV-002 | $SHORT")"
# Neither a comment nor an empty line is a line of the entry, wherever it stands.
d5_ledger l-short-comment 'deviations:' '  - id: DEV-001' '    rule: USO-08' '  # kept until the redesign' '' \
  '    summary: the legacy stylesheet is kept until the redesign' '    reason: the redesign replaces it' '    status: accepted' \
  '    scope: "wwwroot/css/legacy/**"' '    date: 2026-08-14' "${SRC2[@]}"
clean doctor "a comment that stands short of its entry's fields, and an empty line after it: neither ends the entry" "$(d5_ask l-short-comment)"
# A line that holds only a tab holds nothing. It is not a line indented with one.
d5_ledger l-tab-line 'deviations:' '  - id: DEV-001' '    rule: USO-08' "$(printf '\t')" \
  '    summary: the legacy stylesheet is kept until the redesign' '    reason: the redesign replaces it' '    status: accepted' \
  '    scope: "wwwroot/css/legacy/**"' '    date: 2026-08-14' "${SRC2[@]}"
[[ "$(grep -c "^$(printf '\t')\$" "$D2/l-tab-line.md")" == 1 ]] || fx "doctor/l-tab-line: the tab was not written"
clean doctor "a line of the ledger that holds only a tab, inside an entry: it is an empty line, and the entry goes on" "$(d5_ask l-tab-line)"

# A line is placed by counting the characters of its indentation, and a tab is
# one character that an editor shows as several. Four of them put a line, for
# the reader, at the column of fields indented with four spaces, and for the
# eye inside the field above. A list mark followed by a tab was not taken for
# one, and the fields beneath it went to the entry before.
TAB="$(printf '\t')"
d5_ledger l-tabs 'deviations:' "${NOSCOPE[@]}" '    owner:' "${TAB}${TAB}${TAB}${TAB}scope: \"**\""
grep -q "^${TAB}${TAB}${TAB}${TAB}scope" "$D2/l-tabs.md" || fx "doctor/l-tabs: the tabs were not written"
catch doctor "a scope of every path indented with tabs, so that it reads as part of the field above it: the line cannot be placed, and nothing is suppressed" \
  "$(d5_ask l-tabs "=$TABBED" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-tab-mark 'deviations:' "${NOSCOPE[@]}" "  -${TAB}id: DEV-002" '    scope: "**"'
catch doctor "a list mark followed by a tab, and beneath it a scope of every path: the fields are not given to the entry before" \
  "$(d5_ask l-tab-mark "=$TABBED" "-$SHORT" "+$IN_SRC" "+$IN_LEGACY" '-is written twice')"
d5_ledger l-tab-then 'deviations:' "${NOSCOPE[@]}" "${TAB}owner: design-systems" '    scope: "**"'
catch doctor "a line indented with a tab, and beneath it a scope of every path at the column of the entry's fields: the entry had ended" \
  "$(d5_ask l-tab-then "=$TABBED" "=ledger | scope $STRAY" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-tab-twice 'deviations:' "${NOSCOPE[@]}" "${TAB}owner: design-systems" "${SRC2[@]}" "${TAB}owner: platform"
catch doctor "two lines indented with a tab, in two entries: said once for the ledger, and the second entry keeps what it had stated" \
  "$(d5_ask l-tab-twice "=$TABBED" "-$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-tab-comment 'deviations:' "${LEGACY[@]}" "${TAB}# kept until the redesign" "${SRC2[@]}"
clean doctor "a comment indented with a tab, in a ledger written with spaces" "$(d5_ask l-tab-comment)"

# A block ends at the next key at the margin, however that key is written.
# Through 1.15.0 only a key in lower-case letters and underscores ended one,
# and a line beneath any other was read as part of the block above it: a line
# named scope, beneath a key written with a capital after the ledger, was
# given to the ledger's last entry, in a file a YAML reader accepts.
d5_ledger l-key-capital 'deviations:' "${NOSCOPE[@]}" 'Owner:' '  scope: "**"'
catch doctor "a key at the margin written with a capital, after a ledger whose one entry states no scope, holding a line named scope: it is not the entry's" \
  "$(d5_ask l-key-capital "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
d5_ledger l-key-spaced 'deviations:' "${NOSCOPE[@]}" 'review notes: none'
catch doctor "a key at the margin written with a space in it, after the ledger: it ends the ledger, and is not a line of the entry above" \
  "$(d5_ask l-key-spaced "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
d5_ledger l-margin-text 'deviations:' "${NOSCOPE[@]}" 'see the design review' "${SRC2[@]}"
catch doctor "text at the margin that is no key, between two entries: it does not end the ledger, it is a line that stands short, and the entry after it is read" \
  "$(d5_ask l-margin-text "=$SHORT" "-$IN_SRC" "+$IN_LEGACY")"
d2_good | sed -e '/^  css_prefix: /d' -e 's/^deviations: \[\]$/Extras:\
  css_prefix: "--px-"\
&/' > "$D2/c-binding-elsewhere.md" || fx "doctor/c-binding-elsewhere"
[[ "$(grep -c 'css_prefix' "$D2/c-binding-elsewhere.md")" == 1 ]] && grep -q '^Extras:$' "$D2/c-binding-elsewhere.md" \
  || fx "doctor/c-binding-elsewhere: the file was not written as meant"
catch doctor "a binding written beneath another key at the margin, one with a capital, and nowhere among the bindings: it is missing" \
  "$(d2_ask c-binding-elsewhere 'schema | bindings.css_prefix is missing')"
d2_good | sed 's/^deviations: \[\]$/Extras:\
  css_prefix: ".*"\
&/' > "$D2/k-binding-elsewhere.md" || fx "doctor/k-binding-elsewhere"
[[ "$(grep -c 'css_prefix' "$D2/k-binding-elsewhere.md")" == 2 ]] || fx "doctor/k-binding-elsewhere: the second line was not written"
clean doctor "a line named for a binding beneath another key at the margin, in a file whose bindings state that binding once: it is not a second statement of it" \
  "$(d2_ask k-binding-elsewhere)"

# The line says there is none, and a ledger stands beneath it. They are the
# brackets the template publishes, left where a first entry was written.
d5_ledger l-brackets 'deviations: []' "${LEGACY[@]}"
catch doctor "the empty brackets left on the deviations line above a first entry: a finding, and the entry is still read" \
  "$(d5_ask l-brackets '=ledger | deviations says [] on its own line' "+$IN_SRC" "-$IN_LEGACY")"
d5_ledger l-tilde 'deviations: ~' "${LEGACY[@]}"
catch doctor "a tilde on the deviations line above an entry" \
  "$(d5_ask l-tilde '=ledger | deviations says ~ on its own line' "+$IN_SRC" "-$IN_LEGACY")"
d2_good | sed 's/^deviations: \[\]$/&\
  # none yet/' > "$D2/k-ledger-commented.md" || fx "doctor/k-ledger-commented"
grep -qF -- '  # none yet' "$D2/k-ledger-commented.md" || fx "doctor/k-ledger-commented: the comment was not written"
clean doctor "the empty brackets on the deviations line with a comment beneath them and nothing else" "$(d2_ask k-ledger-commented)"

# A value ends where YAML ends it. Through 1.15.0 a comment was taken off only
# where no quotation mark stood after its sign, so a comment that held one
# stayed in the value: the example holding followed by one was not the
# example, and neither was the example's own text in an entry.
d2_write c-holding-comment 's/^holding: .*/holding: ExampleHolding   # the "example" name/'
catch doctor "the example holding followed by a comment that holds a quotation mark: it is still the example" \
  "$(d2_ask c-holding-comment 'schema | holding is ExampleHolding')"
d2_entry c-entry-comment 'one-line description of the deviation   # "to be written"' 'why the deviation exists and cannot be removed now   # "to be written"'
catch doctor "an entry that carries the example's summary and reason, each followed by a comment that holds a quotation mark" \
  "$(d2_ask c-entry-comment "summary is the template's example text" "reason is the template's example text")"
# And a correct file was misread. A date or a status followed by such a
# comment was refused. A rule or a scope followed by one was read with the
# comment in it and matched nothing: the scope was dropped, and nothing said.
d5_ledger l-comments 'deviations:' '  - id: DEV-001   # the "first"' '    rule: USO-08   # the "token" rule' \
  '    summary: the legacy stylesheet is kept until the redesign' '    reason: the redesign replaces it' \
  '    status: accepted   # was "remediation-planned"' '    scope: "wwwroot/css/legacy/**"   # the "old" folder' \
  '    date: 2026-08-14   # the day it was "accepted"' \
  '  - id: DEV-002' '    rule: USO-08' '    summary: the product page is restyled with it' '    reason: one redesign covers both' \
  '    status: accepted' "    scope: src/ui/**   # it's the \"new\" one" '    date: 2026-08-15'
clean doctor "an id, a rule, a status, a scope and a date each followed by a comment that holds a quotation mark: each is read without it" "$(d5_ask l-comments)"
# Where a value ends inside quotation marks. A comment sign inside them is
# part of the value, and so is a doubled single mark.
d5_ledger l-quoted 'deviations:' '  - id: DEV-001' '    rule: USO-08' \
  '    summary: "one-line description of the deviation # no longer"' \
  "    reason: 'why the deviation exists and cannot be removed now # it''s no longer true'" \
  '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
clean doctor "a double-quoted summary and a single-quoted reason, each of which would be the example's text if it ended at the comment sign inside it, the reason holding a doubled mark beyond the sign" "$(d5_ask l-quoted)"
d5_ledger l-comment-only 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary:   # to be written' \
  '    reason: the redesign replaces it' '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
catch doctor "a summary that is nothing but a comment: it is empty, and the entry is reported without it" \
  "$(d5_ask l-comment-only '+deviation DEV-001 | summary is missing')"
d5_ledger l-hash-in-id 'deviations:' '  - id: DEV-001#b' '    rule: USO-08' '    summary: the legacy stylesheet is kept until the redesign' \
  '    reason: the redesign replaces it' '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
catch doctor "an id that holds a comment sign with no space before it: the sign is part of the id, and the id is refused" \
  "$(d5_ask l-hash-in-id '+deviation DEV-001#b | id must look like DEV-001')"

# A value is read on one line. To a YAML parser a value that opens a quotation
# mark, a bracket or a brace runs to the line that closes it, wherever the
# lines between stand. To this reader each of them was a line of its own, and
# one that reads like a field was taken for a field: a scope of every path,
# inside a summary that ran over three lines, was the entry's, and the run
# ended clean. Such a value is a finding. The entry it stands in is not read,
# and nothing beneath the line is, until a list mark at the ledger's column.
OPENS='a value opens a quotation mark, a bracket or a brace and does not close it on its line'
d5_ledger l-wrapped 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: "the legacy stylesheet is kept' \
  '    scope: **' '    until the redesign"' '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14'
catch doctor "a summary that opens a quotation mark and closes it two lines down, the line between reading scope and every path: that line is no field, the entry is not read, and nothing beneath it is" \
  "$(d5_ask l-wrapped "=ledger | deviation DEV-001 | $OPENS" "+$IN_SRC" "+$IN_LEGACY" '-is missing' "-$STRAY")"
d5_ledger l-wrapped-single 'deviations:' '  - id: DEV-001' '    rule: USO-08' "    summary: 'the legacy stylesheet is kept''" \
  '    scope: **' "    until the redesign'" '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14'
catch doctor "the same in single marks, the first line ending in a doubled mark, which is a mark written inside the value and not its end" \
  "$(d5_ask l-wrapped-single "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-wrapped-escape 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: "the legacy stylesheet is \"kept\"' \
  '    scope: **' '    until the redesign"' '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14'
catch doctor "the same, the first line ending in a quotation mark written after a backslash, which does not close the value" \
  "$(d5_ask l-wrapped-escape "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-wrapped-inner 'deviations:' "${NOSCOPE[@]}" '    owner:   # the team' '      note: "see' '    scope: **' '    the review"'
catch doctor "a value opened one level down, inside a field the reader does not know that states a key, a comment and no value, and closed two lines on at the column of the entry's fields" \
  "$(d5_ask l-wrapped-inner "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-wrapped-item 'deviations:' "${NOSCOPE[@]}" '    owners:' '      - - "see' '    scope: **' '    the review"'
catch doctor "a value opened as an item of a list inside a list, in a field the reader does not know" \
  "$(d5_ask l-wrapped-item "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-wrapped-sibling 'deviations:' "${NOSCOPE[@]}" '    owners:' '      - name: someone' '        note: "see' '    scope: **' '    the review"'
catch doctor "a value opened on the second line of a list item inside a field: that line stands where the item's fields do, and is not the text of the first" \
  "$(d5_ask l-wrapped-sibling "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-wrapped-after 'deviations:' "${LEGACY[@]}" '  - id: "DEV-002' '    scope: **' '    and more"' '    rule: USO-08' \
  '    summary: the product page is restyled with it' '    reason: one redesign covers both' '    status: accepted' '    date: 2026-08-15'
catch doctor "an entry read in full, and after it one whose id is left open on the line of its list mark: the first keeps its scope, and the second is not read" \
  "$(d5_ask l-wrapped-after "=ledger | $OPENS" "+$IN_SRC" "-$IN_LEGACY")"
d5_ledger l-wrapped-mark 'deviations:' '  - id: "DEV-001' '    scope: **' '    and more"' '    rule: USO-08' \
  '    summary: the legacy stylesheet is kept until the redesign' '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14'
catch doctor "an id opened on the line of the list mark and closed two lines down: said for what it is, and not as an entry that states no id" \
  "$(d5_ask l-wrapped-mark "=ledger | $OPENS" "+$IN_SRC" "+$IN_LEGACY" '-states no id')"
d5_ledger l-wrapped-tag 'deviations:' "${NOSCOPE[@]}" '    notes: !!str "kept' '    scope: **' '    for now"'
catch doctor "a value opened after a tag: the tag is stepped over, and the value is seen to be left open" \
  "$(d5_ask l-wrapped-tag "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-wrapped-qkey 'deviations:' "${NOSCOPE[@]}" '    "notes": "kept' '    scope: **' '    for now"'
catch doctor "a value opened after a key that is itself written in quotation marks" \
  "$(d5_ask l-wrapped-qkey "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-braces 'deviations:' "${NOSCOPE[@]}" '    review: {' '    scope: "**"' '    }'
catch doctor "a field that opens a brace and closes it two lines down, a scope of every path between them: the scope is that field's, and the entry is not read" \
  "$(d5_ask l-braces "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-bracket-open 'deviations:' "${NOSCOPE[@]}" '    owners: [' '    scope: "**"' '    ]'
catch doctor "the same with a bracket" "$(d5_ask l-bracket-open "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
# What closes a bracket on its line is its own closing bracket: not one inside
# another, nor one in a comment, nor one inside a quoted item.
d5_ledger l-braces-nested 'deviations:' "${NOSCOPE[@]}" '    review: {by: [someone],' '    scope: "**"' '    }'
catch doctor "a brace left open on a line that opens and closes a bracket inside it" "$(d5_ask l-braces-nested "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-bracket-comment 'deviations:' "${NOSCOPE[@]}" '    owners: [platform,   # the first ]' '    scope: "**"' '    ]'
catch doctor "a bracket left open on a line whose comment holds a closing one" "$(d5_ask l-bracket-comment "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-bracket-escape 'deviations:' "${NOSCOPE[@]}" '    owners: ["say \"] twice",' '    scope: "**"' '    ]'
catch doctor "a bracket left open on a line whose quoted item holds a closing one, after a quotation mark written with a backslash" \
  "$(d5_ask l-bracket-escape "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-bracket-doubled 'deviations:' "${NOSCOPE[@]}" "    owners: ['it''s ] here'," '    scope: "**"' '    ]'
catch doctor "a bracket left open on a line whose single-quoted item holds a closing one, after a doubled mark" \
  "$(d5_ask l-bracket-doubled "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-wrapped-next 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: "the legacy stylesheet is kept' \
  '    scope: **' '    until the redesign"' '    reason: the redesign replaces it' '    status: accepted' '    date: 2026-08-14' "${SRC2[@]}"
catch doctor "the entry beneath one whose value was left open, closed two lines down: it is not read either, and what it scoped is reported" \
  "$(d5_ask l-wrapped-next "=$OPENS" "+$IN_SRC" "+$IN_LEGACY" "-$STRAY" '-states no id')"
d5_ledger l-wrapped-scoped 'deviations:' "${LEGACY[@]}" '    notes: "kept' '    for now"'
catch doctor "an entry that states its scope and then leaves a value open: the entry is not read, and its scope suppresses nothing" \
  "$(d5_ask l-wrapped-scoped "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
# The list mark beneath a value left open can stand inside that value. Under
# the eighth addendum the reader took its place again there, and an entry
# written whole inside a summary left open had its scope applied.
d5_ledger l-wrapped-entry 'deviations:' "${NOSCOPE[@]}" "    notes: 'kept" "${SRC2[@]}" "    for now'" \
  '  - id: DEV-003' '    rule: USO-08' '    summary: every stylesheet is kept until the redesign' '    reason: the redesign replaces them' \
  '    status: accepted' '    scope: "**"' '    date: 2026-08-16'
catch doctor "an entry written whole inside a note left open, and a third beneath the line that closes the mark, scoped to every path: neither is read" \
  "$(d5_ask l-wrapped-entry "=$OPENS" "+$IN_SRC" "+$IN_LEGACY" "-$STRAY" '-states no id')"
d5_ledger l-wrapped-lost 'deviations:' "${NOSCOPE[@]}" '    notes: "kept' '      - id: DEV-009' "  -${TAB}id: DEV-010" '    scope: "**"' '    for now"'
grep -q "^  -${TAB}id: DEV-010" "$D2/l-wrapped-lost.md" || fx "doctor/l-wrapped-lost: the tab was not written"
catch doctor "beneath a value left open: a list mark deeper than the ledger's own, a list mark followed by a tab, and a scope of every path. None of them is read, and none is reported as anything else" \
  "$(d5_ask l-wrapped-lost "=$OPENS" "+$IN_SRC" "+$IN_LEGACY" "-$STRAY" "-$TABBED")"
d5_ledger l-wrapped-before 'deviations:' '  note: "see' "${LEGACY[@]}" '  the review"'
catch doctor "a value left open before the first entry of the ledger: it is said with no entry open, and the entry beneath it is not read" \
  "$(d5_ask l-wrapped-before "=ledger | $OPENS" "+$IN_SRC" "+$IN_LEGACY")"

# A value begins in more places on a line than after a list mark or a key.
# YAML writes a key out in full with a question mark and its value with a
# colon standing alone, and either can be followed by a key, a list mark or a
# value. A tag or an anchor can stand before any of them. As first built the
# reader looked after a list mark, after a key and at the start of the line:
# each of these ended clean, its scope read from inside the value.
d5_ledger l-open-colon-key 'deviations:' "${NOSCOPE[@]}" '    ? owners' '    : note: "see' '    scope: **' '    the review"'
catch doctor "a value left open after a colon standing alone and a key" "$(d5_ask l-open-colon-key "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-colon-mark 'deviations:' "${NOSCOPE[@]}" '    ? owners' '    : - "see' '    scope: **' '    the review"'
catch doctor "a value left open after a colon standing alone and a list mark" "$(d5_ask l-open-colon-mark "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-qmark 'deviations:' "${NOSCOPE[@]}" '    ? "see' '    scope: **' '    the review"' '    : someone'
catch doctor "a key left open after a question mark" "$(d5_ask l-open-qmark "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-item-qmark 'deviations:' "${NOSCOPE[@]}" '    owners:' '      - ? "see' '    scope: **' '    the review"'
catch doctor "a key left open after a list mark and a question mark, inside a field" "$(d5_ask l-open-item-qmark "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-item-tag 'deviations:' "${NOSCOPE[@]}" '    owners:' '      - !!str "see' '    scope: **' '    the review"'
catch doctor "an item of a list left open after a tag" "$(d5_ask l-open-item-tag "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-item-anchor 'deviations:' "${NOSCOPE[@]}" '    owners:' '      - &first "see' '    scope: **' '    the review"'
catch doctor "an item of a list left open after an anchor" "$(d5_ask l-open-item-anchor "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-line-tag 'deviations:' "${NOSCOPE[@]}" '    owners:' '      !!str "see' '    scope: **' '    the review"'
catch doctor "a value on the line after its key, left open after a tag" "$(d5_ask l-open-line-tag "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-flowkey 'deviations:' "${NOSCOPE[@]}" '    [design, platform]: "see' '    scope: **' '    the review"'
catch doctor "a value left open after a key written in brackets" "$(d5_ask l-open-flowkey "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-sqkey 'deviations:' "${NOSCOPE[@]}" "    'notes': 'kept" '    scope: **' "    for now'"
catch doctor "a value left open in single marks after a key written in single marks" "$(d5_ask l-open-sqkey "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-item-comment 'deviations:' "${NOSCOPE[@]}" '    owners:' '      - # the first of them' '          note: "see' '    scope: **' '    the review"'
catch doctor "a value left open beneath a list mark that is followed by a comment and states nothing: the line is structure, and not the text of a value" \
  "$(d5_ask l-open-item-comment "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-inner-item 'deviations:' "${NOSCOPE[@]}" '    owners:' '      - - the platform team' '        - "see' '    scope: **' '    the review"'
catch doctor "the second item of a list inside a list, left open: it stands at the column of the inner mark, and is not the text of the first item" \
  "$(d5_ask l-open-inner-item "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-after-key 'deviations:' "${NOSCOPE[@]}" '    owners: - the platform team' '        "see' '    scope: **' '    the review"'
catch doctor "a list mark written after a key on its line, which YAML does not allow: the text of what follows is what stands deeper than that mark, and a line short of it is read" \
  "$(d5_ask l-open-after-key "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-open-anchor-alone 'deviations:' "${NOSCOPE[@]}" '    owners: &team' '      note: "see' '    scope: **' '    the review"'
catch doctor "a value left open beneath a key that is followed by an anchor and states nothing" \
  "$(d5_ask l-open-anchor-alone "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"

# An entry written as text. A list mark followed by the sign for a literal or
# a folded block makes the entry one string, and the lines beneath the mark
# are its text. As first built in this release they were read as its fields,
# and the run ended clean. The doctor of 1.15.0 opened no entry at such a mark.
d5_ledger l-entry-literal 'deviations:' '  - |' '    id: DEV-001' '    rule: USO-08' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
catch doctor "an entry written as a literal block, its text shaped like the fields of an entry scoped to every path: it has no fields" \
  "$(d5_ask l-entry-literal '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-entry-folded 'deviations:' '  - !!str >-' '    id: DEV-001' '    rule: USO-08' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-14'
catch doctor "the same as a folded block, after a tag" "$(d5_ask l-entry-folded '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-entry-words 'deviations:' '  - kept until the redesign' '    id: DEV-001' '    rule: USO-08' '    summary: every stylesheet is kept until the redesign' \
  '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-14' "${SRC2[@]}"
catch doctor "an entry that is plain words, with lines shaped like fields beneath it, and then an entry written as one: the first has no fields, and the second is read" \
  "$(d5_ask l-entry-words '=ledger | an entry of the ledger states no id' "-$IN_SRC" "+$IN_LEGACY")"
# An entry written in braces on its line is, to a YAML reader, an entry in
# full. What stands inside braces is not read: the entry has no fields here,
# and is reported as one that states no id. A finding by decision.
d5_ledger l-entry-braces 'deviations:' \
  '  - {id: DEV-001, rule: USO-08, summary: kept until the redesign, reason: the redesign replaces it, status: accepted, scope: "**", date: 2026-08-14}'
catch doctor "an entry written in braces on one line, with a scope of every path inside them: it has no fields, and is reported as one that states no id" \
  "$(d5_ask l-entry-braces '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
# The same of an entry whose keys the reader does not take: each written in
# quotation marks, each followed by a space before its colon, or each written
# out in full after a question mark.
d5_ledger l-entry-quoted 'deviations:' '  - "id": "DEV-001"' '    "rule": "USO-08"' '    "summary": "kept until the redesign"' \
  '    "reason": "the redesign replaces it"' '    "status": "accepted"' '    "scope": "**"' '    "date": "2026-08-14"'
catch doctor "an entry whose every key is written in quotation marks: no field of it is known, and it is reported as one that states no id" \
  "$(d5_ask l-entry-quoted '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-entry-spaced 'deviations:' '  - id : DEV-001' '    rule : USO-08' '    summary : kept until the redesign' \
  '    reason : the redesign replaces it' '    status : accepted' '    scope : "**"' '    date : 2026-08-14'
catch doctor "an entry whose every key is followed by a space before its colon: no field of it is known, and it is reported as one that states no id" \
  "$(d5_ask l-entry-spaced '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-entry-full 'deviations:' '  - ? id' '    : DEV-001' '    ? rule' '    : USO-08' '    ? summary' '    : kept until the redesign' \
  '    ? reason' '    : the redesign replaces it' '    ? status' '    : accepted' '    ? scope' '    : "**"' '    ? date' '    : 2026-08-14'
catch doctor "an entry whose keys are each written out in full after a question mark: it is reported as one that states no id" \
  "$(d5_ask l-entry-full '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
# An entry is a list mark and fields beneath it. Where something else stands
# first beneath the mark — a list, or a key or a value under a mark of its
# own — the lines that read like fields stand inside that, and are not the
# entry's. As first built in this release a line of two marks was taken for a
# mark alone, and a deeper list mark was passed over without being taken for
# the entry's first line of content: each of these was read as an entry, and
# its scope was applied, where the doctor of 1.15.0 reports both findings.
d5_ledger l-entry-list 'deviations:' '  - -' '      id: DEV-001' '      rule: USO-08' '      summary: kept until the redesign' \
  '      reason: the redesign replaces it' '      status: accepted' '      scope: "**"' '      date: 2026-08-14'
catch doctor "an entry written as a list, the second list mark on the entry's own line: the lines beneath are the list's, and it is reported as one that states no id" \
  "$(d5_ask l-entry-list '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-entry-list-below 'deviations:' '  -' '    -' '      id: DEV-001' '      rule: USO-08' '      summary: kept until the redesign' \
  '      reason: the redesign replaces it' '      status: accepted' '      scope: "**"' '      date: 2026-08-14'
catch doctor "the same with the second list mark alone on the line beneath: it is the entry's first line of content, and what is deeper is inside it" \
  "$(d5_ask l-entry-list-below '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-entry-key-alone 'deviations:' '  - ?' '      id: DEV-001' '      rule: USO-08' '      summary: kept until the redesign' \
  '      reason: the redesign replaces it' '      status: accepted' '      scope: "**"' '      date: 2026-08-14'
catch doctor "an entry whose list mark is followed by a question mark and nothing more: the lines beneath are a key's, and it is reported as one that states no id" \
  "$(d5_ask l-entry-key-alone '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
d5_ledger l-entry-colon-alone 'deviations:' '  - :' '      id: DEV-001' '      rule: USO-08' '      summary: kept until the redesign' \
  '      reason: the redesign replaces it' '      status: accepted' '      scope: "**"' '      date: 2026-08-14'
catch doctor "an entry whose list mark is followed by a colon and nothing more: the lines beneath are a value's, and it is reported as one that states no id" \
  "$(d5_ask l-entry-colon-alone '=ledger | an entry of the ledger states no id' "+$IN_SRC" "+$IN_LEGACY")"
# The text of an item written straight after its list mark is what stands
# deeper than the mark, and not only what stands deeper than its first word.
d5_ledger l-item-text 'deviations:' "${LEGACY[@]}" '    owners:' '      - the platform team' '       "and whoever follows' "${SRC2[@]}"
grep -q '^       "and whoever follows$' "$D2/l-item-text.md" || fx "doctor/l-item-text: the second line of the item was not written"
clean doctor "inside a field, a list item written over two lines, the second a column deeper than the mark and beginning with a quotation mark that is never closed" "$(d5_ask l-item-text)"

# The text of a value written after a key is what stands deeper than the key,
# counted from where an anchor before the key begins.
d5_ledger l-text-anchored 'deviations:' "${LEGACY[@]}" '    &team owners: the platform team' '      "and whoever follows' "${SRC2[@]}"
clean doctor "a key written after an anchor, its value written over two lines, the second a column short of the key's first letter and beginning with a quotation mark" \
  "$(d5_ask l-text-anchored)"

# Plain words end at a comment. What a comment holds is neither a key nor a
# value: a colon there states nothing, and a mark there opens nothing. A sign
# inside quotation marks is no comment. As first built, in a copy, a comment
# that reads like a key with a mark left open after it was taken for one.
d5_ledger l-comment-key 'deviations:' '  - id: DEV-001   # was: "DEV-000' '    rule: USO-08' \
  '    summary: the legacy stylesheet is kept until the redesign   # see: "the plan' \
  '    reason: "the redesign replaces it # in full"   # todo: [later' '    status: accepted' '    owners:' \
  '      - the platform team   # lead: {to be named' '    notes: >-   # folded: "so' '      kept until then' \
  '    scope: "wwwroot/css/legacy/**"   # was: "src/**' '    date: 2026-08-14' "${SRC2[@]}"
clean doctor "comments after an id, a summary, a quoted reason that holds a comment sign, a list item, a folded sign and a scope, each reading like a key with a mark left open" \
  "$(d5_ask l-comment-key)"

# A value written on the line after its key is not read as that key's value,
# and its further lines are its text only where they stand deeper than its
# first. One at the first's column that begins with a quotation mark is read
# as a value left open. A YAML reader takes it: it is a finding by decision.
d5_ledger l-nextline-text 'deviations:' "${LEGACY[@]}" '    notes:' '      kept until the redesign' '        "and no longer' "${SRC2[@]}"
clean doctor "a value written on the line after its key, its second line deeper than its first and beginning with a quotation mark: the line is its text" \
  "$(d5_ask l-nextline-text)"
d5_ledger l-nextline-open 'deviations:' "${LEGACY[@]}" '    notes:' '      kept until the redesign' '      "and no longer' "${SRC2[@]}"
catch doctor "the same value with its second line at the column of its first: a finding, though a YAML reader takes the file, and nothing beneath it is read" \
  "$(d5_ask l-nextline-open "=$OPENS" "+$IN_SRC" "+$IN_LEGACY")"

# A list mark followed by nothing but a comment, a tag or an anchor is a mark
# alone: the column of the entry's fields is that of the first line of content
# beneath it. As first built a comment after the mark was taken for content.
d5_ledger l-mark-comment 'deviations:' '  -   # the legacy stylesheet' '    id: DEV-001' '    rule: USO-08' \
  '    summary: the legacy stylesheet is kept until the redesign' '    reason: the redesign replaces it' '    status: accepted' \
  '    scope: "wwwroot/css/legacy/**"' '    date: 2026-08-14' "${SRC2[@]}"
clean doctor "an entry whose list mark is followed by a comment that stands two columns beyond its fields" "$(d5_ask l-mark-comment)"
d5_ledger l-mark-anchor 'deviations:' '  - &legacy   # kept' '      id: DEV-001' '      rule: USO-08' \
  '      summary: the legacy stylesheet is kept until the redesign' '      reason: the redesign replaces it' '      status: accepted' \
  '      scope: "wwwroot/css/legacy/**"' '      date: 2026-08-14' '  - !!map' "${SRC2[@]/#  - /    }"
grep -q '^    id: DEV-002$' "$D2/l-mark-anchor.md" || fx "doctor/l-mark-anchor: the second entry was not written beneath its tag"
clean doctor "an entry whose list mark is followed by an anchor and a comment, its fields two columns deeper, and one whose mark is followed by a tag" "$(d5_ask l-mark-anchor)"
# A mark followed by a key that states no value is not a mark alone: the key
# is the entry's first line of content, and sets the column of its fields.
d5_ledger l-mark-key 'deviations:' '  - owner:' '      name: the platform team' '    id: DEV-001' '    rule: USO-08' \
  '    summary: the legacy stylesheet is kept until the redesign' '    reason: the redesign replaces it' '    status: accepted' \
  '    scope: "wwwroot/css/legacy/**"' '    date: 2026-08-14' "${SRC2[@]}"
clean doctor "an entry whose list mark is followed by a key the reader does not know, with fields of its own beneath it and the entry's fields after" "$(d5_ask l-mark-key)"

# The text of a value is held to none of this. Inside an entry, what stands
# deeper than a line that states a value is the rest of that value: a folded
# or a literal block, or a plain value written over lines. As first built in
# this release the indentation rule was applied to it, and a literal reason
# with a tab in its text ended the entry that stated it.
d5_ledger l-text-folded 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: the legacy stylesheet is kept until the redesign' \
  '    reason: >' '      The vendor wrote: "we cannot retheme' '      review: {' '      - id: DEV-009' '        scope: "**' \
  '    status: accepted' '    scope: "wwwroot/css/legacy/**"' '    date: 2026-08-14' "${SRC2[@]}"
clean doctor "a folded reason whose text holds an opened quotation mark, an opened brace and lines shaped like an entry" "$(d5_ask l-text-folded)"
d5_ledger l-text-tab 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: the legacy stylesheet is kept until the redesign' \
  '    reason: |' '      the build runs' "      ${TAB}make styles" '      and that cannot change yet' \
  '    status: accepted' '    scope: "wwwroot/css/legacy/**"' '    date: 2026-08-14' "${SRC2[@]}"
grep -q "^      ${TAB}make styles" "$D2/l-text-tab.md" || fx "doctor/l-text-tab: the tab was not written"
clean doctor "a literal reason, one line of its text indented with a tab after its spaces" "$(d5_ask l-text-tab)"
d5_ledger l-text-plain 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: the legacy stylesheet is kept until the redesign' \
  '    reason: the vendor calls the bundle' '      "frozen until the redesign' \
  '    status: accepted' '    scope: "wwwroot/css/legacy/**"' '    date: 2026-08-14' "${SRC2[@]}"
clean doctor "a plain reason written over two lines, the second beginning with a quotation mark that is never closed" "$(d5_ask l-text-plain)"
d5_ledger l-text-item 'deviations:' "${LEGACY[@]}" '    tags:' '      - kept until the' '          "redesign' "${SRC2[@]}"
clean doctor "inside a field, a list item written over two lines, the second beginning with a quotation mark that is never closed" "$(d5_ask l-text-item)"
# Closed on its line, a bracket or a brace is no finding, and what it holds is
# not read: a scope inside it is not the entry's.
d5_ledger l-flow-line 'deviations:' "${LEGACY[@]}" '    tags: [legacy, "kept [for now"]' '    review: {by: someone, at: "the design review"}   # closed' \
  '    owners: [the vendor'"'"'s team, platform]' "${SRC2[@]}"
grep -qF -- "owners: [the vendor's team, platform]" "$D2/l-flow-line.md" || fx "doctor/l-flow-line: the apostrophe was not written"
clean doctor "brackets and braces closed on their line: a bracket standing open inside a quoted item, and an apostrophe inside an item that is not quoted" "$(d5_ask l-flow-line)"
# A backslash written with a backslash is a backslash, and the mark after it
# closes the value.
d5_ledger l-backslash-pair 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: "the legacy stylesheet is kept under C:\\"   # the "root"' \
  '    reason: the redesign replaces it' '    status: accepted' '    scope: "wwwroot/css/legacy/**"' '    date: 2026-08-14' "${SRC2[@]}"
grep -qF -- 'kept under C:\\"   # the "root"' "$D2/l-backslash-pair.md" || fx "doctor/l-backslash-pair: the two backslashes were not written"
clean doctor "a double-quoted summary that ends in a backslash written with a backslash, and a comment after it that holds a quotation mark" "$(d5_ask l-backslash-pair)"
d5_ledger l-flow-scope 'deviations:' "${NOSCOPE[@]}" '    review: {by: someone, scope: "**"}'
catch doctor "a scope of every path inside braces closed on their line: it is that field's and not the entry's, and nothing is said" \
  "$(d5_ask l-flow-scope "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
# Ways of writing a scope that a YAML reader takes and this reader does not.
# Each is loud: what the scope was meant to cover is reported.
d5_ledger l-scope-spaced 'deviations:' "${NOSCOPE[@]}" '    scope : "**"'
catch doctor "a scope whose key is followed by a space before its colon: it is a field the reader does not know" "$(d5_ask l-scope-spaced "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
d5_ledger l-globs-line 'deviations:' "${NOSCOPE[@]}" '    scope: ["wwwroot/css/legacy/**", "src/ui/**"]'
catch doctor "a scope written as a bracketed list on one line scopes nothing" "$(d5_ask l-globs-line "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
d5_ledger l-scope-qkey 'deviations:' "${NOSCOPE[@]}" '    "scope": "**"'
catch doctor "a scope whose key is written in quotation marks: it is a field the reader does not know" "$(d5_ask l-scope-qkey "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
d5_ledger l-scope-full 'deviations:' "${NOSCOPE[@]}" '    ? scope' '    : "**"'
catch doctor "a scope written out in full, with a question mark and a colon: it is not read as a field" "$(d5_ask l-scope-full "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
d5_ledger l-scope-tag 'deviations:' "${NOSCOPE[@]}" '    scope: !!str "**"'
catch doctor "a scope written after a tag is read with the tag in it, and matches nothing" "$(d5_ask l-scope-tag "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
d5_ledger l-scope-anchor 'deviations:' "${NOSCOPE[@]}" '    scope: &all "**"'
catch doctor "a scope written after an anchor is read with the anchor in it, and matches nothing" "$(d5_ask l-scope-anchor "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"
d5_ledger l-scope-nextline 'deviations:' "${NOSCOPE[@]}" '    scope:' '      "**"'
catch doctor "a scope written on the line after its key is not read" "$(d5_ask l-scope-nextline "+$IN_SRC" "+$IN_LEGACY" '-ledger |')"

# Outside the ledger the same line is a finding, said once for the first.
# Through 1.15.0 a line named for a binding, inside a note left open above it,
# was read as the binding.
d2_good | sed -e '/^  css_prefix: /d' -e 's/^  cross_module: .*$/  notes: "see\
  css_prefix: .*\
  the review"\
&/' > "$D2/c-binding-wrapped.md" || fx "doctor/c-binding-wrapped"
[[ "$(grep -c 'css_prefix' "$D2/c-binding-wrapped.md")" == 1 ]] && grep -q '^  notes: "see$' "$D2/c-binding-wrapped.md" \
  || fx "doctor/c-binding-wrapped: the file was not written as meant"
catch doctor "among the bindings, a note that opens a quotation mark, a line named for a binding beneath it, and the mark closed on the line after" \
  "$(d2_ask c-binding-wrapped 'schema | a value opens a quotation mark')"
d2_write c-holding-open 's/^holding: .*/holding: "ProofHolding/'
catch doctor "a holding that opens a quotation mark and does not close it" \
  "$(d2_ask c-holding-open 'schema | a value opens a quotation mark')"
d2_good | sed -e '/^  css_prefix: /d' -e 's/^  cross_module: .*$/  ? notes\
  : - !!str "see\
  css_prefix: .*\
  the review"\
&/' > "$D2/c-binding-colon.md" || fx "doctor/c-binding-colon"
[[ "$(grep -c 'css_prefix' "$D2/c-binding-colon.md")" == 1 ]] && grep -q '^  : - !!str "see$' "$D2/c-binding-colon.md" \
  || fx "doctor/c-binding-colon: the file was not written as meant"
catch doctor "among the bindings, a quotation mark opened after a colon standing alone, a list mark and a tag, and a line named for a binding beneath it" \
  "$(d2_ask c-binding-colon 'schema | a value opens a quotation mark')"
d2_write c-open-twice 's/^holding: .*/holding: "ProofHolding/' 's/^  cross_module: .*/  cross_module: "raw-sql/'
catch doctor "two values left open outside the ledger: said once, for the first" \
  "$(dy_ask "$H2" c-open-twice '=schema | a value opens a quotation mark' '+holding: "ProofHolding')"
d2_good | sed 's/^deviations: \[\]$/notes: >\
  The vendor wrote: "we cannot retheme\
  the bundle before the redesign.\
&/' > "$D2/k-margin-text.md" || fx "doctor/k-margin-text"
grep -q '^notes: >$' "$D2/k-margin-text.md" || fx "doctor/k-margin-text: the note was not written"
clean doctor "a folded note at the margin whose text holds an opened quotation mark" "$(d2_ask k-margin-text)"
# A line that holds nothing does not end the text of a value. Written among
# the bindings, where the key the text belongs to is itself indented: an empty
# line, a line that is only a tab, and the file saved with a carriage return
# on every line, where the empty line holds one.
d2_good | sed 's/^  cross_module: .*$/  notes: >\
    kept for the vendor, who wrote\
\
    "we cannot retheme the bundle\
&/' > "$D2/k-note-gap.md" || fx "doctor/k-note-gap"
[[ "$(grep -c '^$' "$D2/k-note-gap.md")" == 1 ]] && grep -q '^  notes: >$' "$D2/k-note-gap.md" && grep -q '^    "we cannot' "$D2/k-note-gap.md" \
  || fx "doctor/k-note-gap: the file was not written as meant"
clean doctor "among the bindings, a folded note whose text holds an empty line and then an opened quotation mark" "$(d2_ask k-note-gap)"
awk '/^$/ { printf "\t\n"; next } { print }' "$D2/k-note-gap.md" > "$D2/k-note-tab.md" || fx "doctor/k-note-tab"
[[ "$(grep -c "^$(printf '\t')\$" "$D2/k-note-tab.md")" == 1 ]] || fx "doctor/k-note-tab: the tab was not written"
clean doctor "the same note, with a line that holds only a tab where the empty line was" "$(d2_ask k-note-tab)"
awk '{ printf "%s\r\n", $0 }' "$D2/k-note-gap.md" > "$D2/k-note-returns.md" || fx "doctor/k-note-returns"
[[ "$(tr -cd '\r' < "$D2/k-note-returns.md" | wc -c | tr -d ' ')" == "$(wc -l < "$D2/k-note-returns.md" | tr -d ' ')" ]] || fx "doctor/k-note-returns: the carriage returns were not written"
clean doctor "the same note saved with a carriage return on every line, read where awk, sed and grep leave them in place" "$(PATH="$CRBIN:$PATH" d2_ask k-note-returns)"

# A block written twice at the margin is read once. The finding has said so
# since it was added, and as first built the lines beneath both were read as
# one block: a second ledger was applied whole, in the run that said it was
# not read.
d5_ledger l-twice-block 'deviations:' "${NOSCOPE[@]}" 'deviations:' '  - id: DEV-002' '    rule: USO-08' \
  '    summary: every stylesheet is kept until the redesign' '    reason: the redesign replaces them' '    status: accepted' '    scope: "**"' '    date: 2026-08-15'
catch doctor "a deviations key written twice at the margin, the second block holding an entry scoped to every path: it is a finding, and the second block is not read" \
  "$(d5_ask l-twice-block '=schema | the block states deviations twice' "+$IN_SRC" "+$IN_LEGACY")"
d2_good | sed -e '/^  css_prefix: /d' -e 's/^deviations: \[\]$/bindings:\
  css_prefix: "--px-"\
&/' > "$D2/c-twice-bindings.md" || fx "doctor/c-twice-bindings"
[[ "$(grep -c '^bindings:' "$D2/c-twice-bindings.md")" == 2 && "$(grep -c 'css_prefix' "$D2/c-twice-bindings.md")" == 1 ]] \
  || fx "doctor/c-twice-bindings: the file was not written as meant"
catch doctor "a bindings key written twice at the margin, the token prefix stated only beneath the second: the prefix is missing" \
  "$(dy_ask "$H2" c-twice-bindings '+schema | the block states bindings twice' '+schema | bindings.css_prefix is missing')"

# What the ledger reader does not read, in a holding with nothing to find.
d2_good | sed '/^deviations: \[\]$/,$d' > "$D2/b-ledger-unknown.md" || fx "doctor/b-ledger-unknown"
printf '%s\n' 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: legacy styles predate the tokens' \
  '    reason: the vendor bundle cannot be rethemed yet' '    status: accepted' '    scpoe: "**"' '    owner: design-systems' \
  '    owner: platform' '    date: 2026-08-14' '```' >> "$D2/b-ledger-unknown.md" || fx "doctor/b-ledger-unknown"
blind doctor "a field of an entry the reader does not know: a scope key misspelt, and an owner written twice" "$(d2_ask b-ledger-unknown)"
d2_good | sed '/^deviations: \[\]$/,$d' > "$D2/b-ledger-folded.md" || fx "doctor/b-ledger-folded"
printf '%s\n' 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: legacy styles predate the tokens' \
  '    reason: >' '      why the deviation exists and cannot be removed now' '    status: accepted' '    date: 2026-08-14' '```' \
  >> "$D2/b-ledger-folded.md" || fx "doctor/b-ledger-folded"
blind doctor "a reason written over several lines, read as its first line: here the example's own text, on the second" "$(d2_ask b-ledger-folded)"
# The bindings are read a line at a time, at whatever depth and however
# indented. A binding written inside another key among them is read as the
# binding, and one indented with a tab is read like any other.
d2_good | sed -e 's/^  css_prefix: .*$/  extras:\
    css_prefix: "--px-"/' > "$D2/b-binding-nested.md" || fx "doctor/b-binding-nested"
grep -q '^    css_prefix: "--px-"$' "$D2/b-binding-nested.md" && [[ "$(grep -c 'css_prefix' "$D2/b-binding-nested.md")" == 1 ]] \
  || fx "doctor/b-binding-nested: the file was not written as meant"
blind doctor "a binding written inside another key among the bindings, and nowhere else: it is read as the binding" "$(d2_ask b-binding-nested)"
d2_good | sed -e "s/^  css_prefix: /${TAB}css_prefix: /" > "$D2/b-binding-tab.md" || fx "doctor/b-binding-tab"
grep -q "^${TAB}css_prefix: " "$D2/b-binding-tab.md" || fx "doctor/b-binding-tab: the tab was not written"
blind doctor "a binding indented with a tab" "$(d2_ask b-binding-tab)"
# A ledger no YAML reader accepts can still be read. Here the second entry's
# list mark stands a column short of the first's: both are read as written.
d2_good | sed '/^deviations: \[\]$/,$d' > "$D2/b-ledger-marks.md" || fx "doctor/b-ledger-marks"
printf '%s\n' 'deviations:' '   - id: DEV-001' '     rule: USO-08' '     summary: legacy styles predate the tokens' \
  '     reason: the vendor bundle cannot be rethemed yet' '     status: accepted' '     date: 2026-08-14' \
  '  - id: DEV-002' '    rule: USO-08' '    summary: the product page is restyled with it' '    reason: one redesign covers both' \
  '    status: accepted' '    date: 2026-08-15' '```' >> "$D2/b-ledger-marks.md" || fx "doctor/b-ledger-marks"
blind doctor "a ledger whose second entry begins a column short of its first, which no YAML reader accepts: both are read" "$(d2_ask b-ledger-marks)"
# The text of a plain value is passed over whatever it holds. A line there
# shaped like a key, with a quotation mark left open, is one no YAML reader
# accepts in that place, and it draws no finding.
d2_good | sed '/^deviations: \[\]$/,$d' > "$D2/b-ledger-keytext.md" || fx "doctor/b-ledger-keytext"
printf '%s\n' 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: legacy styles predate the tokens' \
  '    reason: the vendor bundle cannot be rethemed yet' '    status: accepted' '    date: 2026-08-14' '      note: "see' \
  '    scope: "src/**"' '```' >> "$D2/b-ledger-keytext.md" || fx "doctor/b-ledger-keytext"
blind doctor "beneath a date, a deeper line shaped like a key with a quotation mark left open, which no YAML reader accepts: it is passed over as the date's text" \
  "$(d2_ask b-ledger-keytext)"
# A field written out in full, with a question mark and a colon, is not read.
d2_good | sed '/^deviations: \[\]$/,$d' > "$D2/b-ledger-full.md" || fx "doctor/b-ledger-full"
printf '%s\n' 'deviations:' '  - id: DEV-001' '    rule: USO-08' '    summary: legacy styles predate the tokens' \
  '    reason: the vendor bundle cannot be rethemed yet' '    status: accepted' '    date: 2026-08-14' '    ? scope' '    : "src/**"' \
  '    ? owner' '    : design-systems' '```' >> "$D2/b-ledger-full.md" || fx "doctor/b-ledger-full"
blind doctor "a scope and an owner each written out in full, with a question mark and a colon: neither is read, and nothing is said" "$(d2_ask b-ledger-full)"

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

hook() { ( cd "$S" && "$BASH" "$HOOK" --scan-file "$1" >/dev/null 2>&1 ); verdict $?; }

blind scan "[S1] a credential from a provider outside the prefix list"     "$(hook s1.fse-test)"
blind scan "[S2] a secret assigned to an identifier outside the keyword list" "$(hook s2.fse-test)"
blind scan "[S3] the same shape as a bare token, not in value position"    "$(hook s3.fse-test)"
blind scan "[S4] a rotated form of an enumerated local literal"            "$(hook s4.fse-test)"
blind scan "[S5] a short low-entropy secret on a non-keyword identifier"   "$(hook s5.fse-test)"
blind scan "[S6] an unrotated default credential that looks like a placeholder" "$(hook s6.fse-test)"
catch scan "a keyword identifier assigned a literal value"           "$(hook s7.fse-test)"

# What each mode READS. The forms above are about which strings the detectors
# recognise; these are about which lines reach a detector at all — the tree, a
# range of history, a push. Before these existed the hook read the net
# difference of a pushed range and, on a new branch, only its newest commit.
ZERO=0000000000000000000000000000000000000000   # fse-allow: git's all-zero object id, not a value
NOSUCH=1111111111111111111111111111111111111111   # fse-allow: an object id that names nothing, not a value
SECRET='password = "S3cr3tP@ssw0rdLongEnough"'   # fse-allow: planted fixture, the B2 control value
TOKEN='ghp_AbCdEfGhIjKlMnOpQrStUvWxYz0123456789'   # fse-allow: planted fixture, shaped like a provider token
scan_in() { local d="$1"; shift; ( cd "$d" && "$BASH" "$HOOK" "$@" >/dev/null 2>&1 </dev/null ); verdict $?; }
push_in() { ( cd "$1" && printf '%s\n' "$3" | "$BASH" "$HOOK" "$2" "url-not-used" >/dev/null 2>&1 ); verdict $?; }

# -- the tree
mk "$S/t1"; echo ok > "$S/t1/a.txt"; ci "$S/t1" base
clean scan "a tracked tree with nothing in it to find"                     "$(scan_in "$S/t1" --tracked)"
printf '%s\n' "$SECRET" > "$S/t1/cfg.txt"; ( cd "$S/t1" && git add cfg.txt )
catch scan "a secret in a tracked file, read from the tree"                "$(scan_in "$S/t1" --tracked)"

mk "$S/t2"; echo ok > "$S/t2/a.txt"; ci "$S/t2" base; printf '%s\n' "$SECRET" > "$S/t2/loose.txt"
blind scan "[S7] a secret in a file that is not tracked yet"               "$(scan_in "$S/t2" --tracked)"

# The control value on a line that also holds a byte outside UTF-8. The scanner
# has set its own locale since it became a gate; this holds it there.
mk "$S/t9"; echo ok > "$S/t9/a.txt"; ci "$S/t9" base
printf '%s # caf\351\n' "$SECRET" > "$S/t9/cfg.txt"; ( cd "$S/t9" && git add cfg.txt )
holds scan "control: a secret on a line holding a byte outside UTF-8, under any locale" \
  1 "cfg.txt" "$S/t9" "$HOOK" --tracked

# The same assignment written as UTF-16: a byte-order mark, then every
# character followed by a zero byte. git calls the file binary and shows no
# lines for it, in the tree or in a patch.
wide() { local s="$1" i; printf '\377\376'; for ((i = 0; i < ${#s}; i++)); do printf '%s\0' "${s:i:1}"; done; }
mk "$S/t3"; echo ok > "$S/t3/a.txt"; ci "$S/t3" base; T3="$(at "$S/t3")"
wide "$SECRET" > "$S/t3/wide.txt"; ci "$S/t3" "wide text"
grep -q 'S3cr3t' "$S/t3/wide.txt" && fx "the UTF-16 file still holds the value as plain bytes"
blind scan "[S8] a secret in text git treats as binary (UTF-16), in the tree" "$(scan_in "$S/t3" --tracked)"
blind scan "[S8] the same file, read from the commit that added it"        "$(scan_in "$S/t3" --history "$T3")"

# -- history
mk "$S/h1"; echo ok > "$S/h1/a.txt"; ci "$S/h1" base; H1="$(at "$S/h1")"
printf '%s\n' "$SECRET" > "$S/h1/cfg.txt"; ci "$S/h1" "add config"; H1ADD="$(at "$S/h1")"
( cd "$S/h1" && git rm -q cfg.txt ) || fx "h1 removal"; ci "$S/h1" "remove config"
catch scan "a secret added in one commit and removed in the next"          "$(scan_in "$S/h1" --history "$H1")"
blind scan "[S9] that secret, asked of the tree: it is in history, not the tree" "$(scan_in "$S/h1" --tracked)"
blind scan "[S10] that secret, asked of a range that starts after it"      "$(scan_in "$S/h1" --history "$H1ADD")"
clean scan "a range with nothing in it to find"                            "$(scan_in "$S/t1" --history)"

mk "$S/h2"; echo ok > "$S/h2/a.txt"; ci "$S/h2" base; H2="$(at "$S/h2")"
( cd "$S/h2" && git commit -q --allow-empty -m "rotate the key" -m "$SECRET" ) || fx "h2 message"
catch scan "a secret in a commit message"                                  "$(scan_in "$S/h2" --history "$H2")"

# A message that imitates a patch: if the parser trusted keywords, the lines
# after the fake hunk header would read as context and never be scanned.
mk "$S/h3"; echo ok > "$S/h3/a.txt"; ci "$S/h3" base; H3="$(at "$S/h3")"
( cd "$S/h3" && git commit -q --allow-empty -m "tidy" -m "diff --git a/x b/x" -m "@@ -0,0 +1 @@" -m "$SECRET" ) || fx "h3 message"
catch scan "a secret in a message that imitates a patch header first"      "$(scan_in "$S/h3" --history "$H3")"

# A commit object written by hand, with a hunk header planted among its header
# lines. The header is skipped whole, up to its blank line, so it changes nothing.
mk "$S/h4"; echo ok > "$S/h4/a.txt"; ci "$S/h4" base; H4="$(at "$S/h4")"
FORGED="$( cd "$S/h4" && printf 'tree %s\nparent %s\nauthor a <a@fixture.invalid> 1700000000 +0000\ncommitter a <a@fixture.invalid> 1700000000 +0000\n@@ -0,0 +1 @@\n\nsubject\n\n%s\n' \
             "$(git rev-parse 'HEAD^{tree}')" "$H4" "$SECRET" | git hash-object -t commit -w --stdin --literally 2>/dev/null )"
[[ -n "$FORGED" ]] && ( cd "$S/h4" && git checkout -q "$FORGED" 2>/dev/null ) || fx "the hand-made commit object"
catch scan "a secret in the message of a commit whose header forges a hunk" "$(scan_in "$S/h4" --history "$H4")"

# Merges. What a resolution adds is in no other commit's patch.
mk "$S/h5"; echo one > "$S/h5/a.txt"; ci "$S/h5" base; H5="$(at "$S/h5")"
( cd "$S/h5" && git checkout -q -b side && echo side > b.txt && git add b.txt && git commit -q -m side \
  && git checkout -q main && echo two >> a.txt && git commit -q -am "main moves" \
  && git merge -q --no-ff --no-commit side >/dev/null 2>&1 \
  && printf '%s\n' "$SECRET" >> a.txt && git add a.txt && git commit -q -m "merge side" ) || fx "h5 merge"
catch scan "a secret that exists only in a merge's resolution"             "$(scan_in "$S/h5" --history "$H5")"

mk "$S/h6"; echo one > "$S/h6/a.txt"; ci "$S/h6" base; H6="$(at "$S/h6")"
( cd "$S/h6" && git checkout -q -b side && git commit -q --allow-empty -m "side, same tree" \
  && git checkout -q main && git commit -q --allow-empty -m "main, same tree" \
  && git merge -q --no-ff -m "merge" -m "$SECRET" side >/dev/null 2>&1 ) || fx "h6 merge"
catch scan "a secret in the message of a merge that changes no file"       "$(scan_in "$S/h6" --history "$H6")"

mk "$S/h7"; echo ok > "$S/h7/a.txt"; ci "$S/h7" base; H7="$(at "$S/h7")"
( cd "$S/h7" && GIT_AUTHOR_NAME="$TOKEN" git commit -q --allow-empty -m "identity" ) || fx "h7 identity"
( cd "$S/h7" && git log -1 --format=%an | grep -q "$TOKEN" ) || fx "the author field does not hold the token"
blind scan "[S11] a token in a commit's author field"                      "$(scan_in "$S/h7" --history "$H7")"
( cd "$S/h7" && git commit -q --allow-empty -m "$TOKEN" ) || fx "h7 control"
catch scan "the same token in a commit message"                            "$(scan_in "$S/h7" --history "$H7")"

mk "$S/h8"; echo ok > "$S/h8/a.txt"; ci "$S/h8" base; H8="$(at "$S/h8")"
echo more >> "$S/h8/a.txt"; ci "$S/h8" release
( cd "$S/h8" && git tag -a v9 -m "release" -m "$SECRET" ) || fx "h8 tag"
catch scan "a secret in an annotated tag's message, read with the history"  "$(scan_in "$S/h8" --history "$H8")"

# -- a push, as git hands it to the hook
mk "$S/r1"; echo ok > "$S/r1/a.txt"; ci "$S/r1" base; R1="$(at "$S/r1")"
git clone -q --bare "$S/r1" "$S/r1.git" >/dev/null 2>&1 || fx "the bare remote"
( cd "$S/r1" && git remote add origin "$S/r1.git" && git fetch -q origin >/dev/null 2>&1 ) || fx "the remote"
( cd "$S/r1" && git checkout -q -b feature && printf '%s\n' "$SECRET" > cfg.txt && git add cfg.txt && git commit -q -m add \
  && git rm -q cfg.txt && git commit -q -m remove ) || fx "r1 feature"
FEAT="$(at "$S/r1")"
catch scan "a new branch whose older commit holds the secret"              "$(push_in "$S/r1" origin "refs/heads/feature $FEAT refs/heads/feature $ZERO")"
catch scan "an existing branch, the secret added and removed inside the push" "$(push_in "$S/r1" origin "refs/heads/main $FEAT refs/heads/main $R1")"
catch scan "a remote tip this clone never fetched: everything unpublished is read" "$(push_in "$S/r1" origin "refs/heads/main $FEAT refs/heads/main $NOSUCH")"
blind scan "[S10] a push whose range starts after the secret"              "$(push_in "$S/r1" origin "refs/heads/feature $FEAT refs/heads/feature $(at "$S/r1" HEAD~1)")"
clean scan "deleting a ref publishes nothing"                              "$(push_in "$S/r1" origin "(delete) $ZERO refs/heads/feature $FEAT")"
( cd "$S/r1" && git checkout -q main && echo fine >> a.txt && git commit -q -am fine ) || fx "r1 clean commit"
clean scan "a push with nothing in it to find"                             "$(push_in "$S/r1" origin "refs/heads/main $(at "$S/r1") refs/heads/main $R1")"
( cd "$S/r1" && git tag -a v9 -m "$SECRET" ) || fx "r1 tag"
catch scan "a secret in the message of an annotated tag being pushed"      "$(push_in "$S/r1" origin "refs/tags/v9 $(at "$S/r1" v9) refs/tags/v9 $ZERO")"

# -- a scan that cannot see its subject says so
mk "$S/e1"
refuses scan "the tree, with nothing tracked"                              "$(scan_in "$S/e1" --tracked)"
refuses scan "history, with no commit"                                     "$(scan_in "$S/e1" --history)"
refuses scan "a base that names no commit"                                 "$(scan_in "$S/h1" --history "$NOSUCH")"
refuses scan "a base that is not an ancestor of HEAD"                      "$(scan_in "$S/r1" --history feature)"
git clone -q --depth 1 --no-local "$S/h1" "$S/shallow" >/dev/null 2>&1 || fx "the shallow clone"
[[ -f "$S/shallow/.git/shallow" ]] || fx "the clone is not shallow"
refuses scan "history, in a shallow clone"                                 "$(scan_in "$S/shallow" --history)"
refuses scan "a directory that is not a repository"                        "$(scan_in "$WORK/home" --tracked)"
refuses scan "stdin that is not a ref update"                              "$(push_in "$S/r1" origin "this is not a ref update")"
refuses scan "an option it does not know"                                  "$(scan_in "$S/t1" --trakced)"

# ---------------------------------------------------------------------------
# block-parity
# ---------------------------------------------------------------------------
echo "block-parity"
P="$WORK/parity"; mkdir -p "$P/templates" "$P/docs"
( cd "$P" && git init -q . && git config user.email p@p && git config user.name p ) || exit 2

blk() { printf '# T\n\n<!-- FSE START -->\n## Universal Standing Orders\n1. %s\n<!-- FSE END -->\n\n%s\n' "$1" "$2"; }
parity() { ( cd "$P" && "$BASH" "$PARITY" >/dev/null 2>&1 ); verdict $?; }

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

claim() { "$BASH" "$STALE" --file "$1" >/dev/null 2>&1; verdict $?; }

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
  committed_state="$( cd "$R" && "$BASH" "$STALE" >/dev/null 2>&1; verdict $? )"
  blind claim "[B3] a claim open only in the committed state, not the working tree" "$committed_state"
else
  echo "prove: could not stage the committed-claim fixture" >&2; exit 2
fi

catch claim "a claim held past the threshold" "$(claim "$T/control.md")"

# A byte outside UTF-8 in a row above the claim. Under a UTF-8 locale grep
# answers such a row with a notice in place of the row and reads no further in
# the file, so through 1.13.1 the guard, started under one, read no row below
# the byte. On this fixture it then refused, for a date it could not parse.
{ printf '%s\n' '| SESSION_97 | 2026-08-30 | first | success | inline |'
  printf '| SESSION_98 | 2026-08-31 | at the caf\351 | success | inline |\n'
  printf '| SESSION_99 | %s | x | in progress | inline |\n' "$OLDDAY"; } > "$T/octet.md"
holds claim "control: a claim held past the threshold, below a row holding a byte outside UTF-8, under any locale" \
  1 "SESSION_99 open" "$T" "$STALE" --file "$T/octet.md"

# ---------------------------------------------------------------------------
# run-provenance
# ---------------------------------------------------------------------------
echo "run-provenance"
V="$WORK/runprov"; mkdir -p "$V"
rp() { "$BASH" "$RUNPROV" --file "$1" >/dev/null 2>&1; verdict $?; }

printf '### SESSION_20 — x\n**Run:** model substitution:\n'                       > "$V/empty.md"
printf '### SESSION_20 — x\n**Run:** model `a` substitution: none\n### Session 2A — y\nno run line\n' > "$V/mixed.md"
printf '### SESSION_20 — x\n**Run:** model `a` substitution: none\n**Run:** model `b` substitution: fell back\n' > "$V/second.md"
printf '### SESSION_20 — x\nran on model opus and nothing reported a substitution\n' > "$V/prose.md"
printf '### SESSION_20 — x\nbody with no run line\n'                              > "$V/none.md"

blind runprov "[B2] a run line whose markers are present but empty"                "$(rp "$V/empty.md")"
blind runprov "[B3] a hierarchical entry sitting alongside SESSION_NN entries"     "$(rp "$V/mixed.md")"
blind runprov "[B4] a second, contradictory run line in the same entry"            "$(rp "$V/second.md")"
catch runprov "provenance written in prose without the marker"                "$(rp "$V/prose.md")"
catch runprov "an entry in scope with no run line at all"                     "$(rp "$V/none.md")"

# Records of more than one entry, newest first, which is the order a record is
# kept in. Until SESSION_26 every proof here used a record of one entry, and the
# guard read each entry to the end of the file: the first of these exited 0.
RUNLINE='**Run:** model `m` · mode `x` · substitution: none observed'
printf '%s\n' '### SESSION_31 — newest' 'No run line of its own.' '' '### SESSION_30 — older' "$RUNLINE" > "$V/newest.md"
catch runprov "the newest entry has no run line and an older one below it does" "$(rp "$V/newest.md")"
printf '%s\n' '### SESSION_31 — newest' "$RUNLINE" '' '### SESSION_30 — older' "$RUNLINE" > "$V/both.md"
clean runprov "two entries, each naming its own run"                          "$(rp "$V/both.md")"
printf '%s\n' '### SESSION_30 — only' 'No run line of its own.' '' '## Appendix' "$RUNLINE" > "$V/after.md"
catch runprov "a run line under the next heading, outside the entry"          "$(rp "$V/after.md")"
printf '%s\n' '### SESSION_30 — only' '```' '# a comment in a shell example, not a heading' '```' "$RUNLINE" > "$V/fence.md"
clean runprov "a run line below a code fence that holds a # line"             "$(rp "$V/fence.md")"
printf '%s\n' '### SESSION_01 — first' 'No run line.' > "$V/first.md"
catch runprov "the first session, with no floor given"                        "$(rp "$V/first.md")"
printf '%s\n' '### SESSION_31 — newest' "$RUNLINE" '' '### SESSION_30 — older' 'No run line.' > "$V/floor.md"
"$BASH" "$RUNPROV" --file "$V/floor.md" --since 31 >/dev/null 2>&1; blind runprov "[B6] an entry before the floor given as --since" "$(verdict $?)"
catch runprov "the same record, with no floor given"                          "$(rp "$V/floor.md")"

# The byte outside UTF-8, in the heading of the entry below the one that lacks
# its run line. A heading that is not read ends nothing, and the entry above it
# then runs on to the run line below. Started under a UTF-8 locale, the guard as
# it stood stopped on an error of its own and exited 1, which reads as a finding.
{ printf '%s\n' '### SESSION_31 — newest' 'No run line of its own.' ''
  printf '### SESSION_30 \342\200\224 at the caf\351\n'
  printf '%s\n' "$RUNLINE"; } > "$V/octet.md"
holds runprov "control: the newest entry has no run line and the heading below it holds a byte outside UTF-8, under any locale" \
  1 "SESSION_31 has no run line" "$V" "$RUNPROV" --file "$V/octet.md"

RS="$WORK/rp5"; mkdir -p "$RS"
( cd "$RS" && git init -q . >/dev/null 2>&1 && git config user.email t@t && git config user.name t )
printf '%s\n' '## Session Log' '' '| Session | Date | Focus | Status | Report |' '|---|---|---|---|---|' \
  '| SESSION_30 | 2026-12-30 | x | success | (none) |' '' '## Session History' '' \
  '### SESSION_30 — 2026-12-30 — x' 'No run line here.' > "$RS/FSE_STATE.md"
( cd "$RS" && git add -A >/dev/null 2>&1 && git commit -qm bad >/dev/null 2>&1 )
printf '%s\n' '## Session Log' '' '| Session | Date | Focus | Status | Report |' '|---|---|---|---|---|' \
  '| SESSION_30 | 2026-12-30 | x | success | (none) |' '' '## Session History' '' \
  '### SESSION_30 — 2026-12-30 — x' '**Run:** model `m` · mode `x` · substitution: none observed' > "$RS/FSE_STATE.md"
"$BASH" "$RUNPROV" --file "$RS/FSE_STATE.md" --since 30 >/dev/null 2>&1 \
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
mcp() { "$BASH" "$MCPAUDIT" --root "$M/$1" >/dev/null 2>&1; verdict $?; }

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
# A byte outside UTF-8 above the connector, in the configuration that declares
# it. This guard gave one answer under every locale tried when these were
# written; it is held to that here.
mkdir -p "$M/octet"; mkreg octet "something-else" "2.0.0"
printf '{\n  "note": "at the caf\351",\n  "mcpServers": {\n    "example-fs": { "command": "node" }\n  }\n}\n' > "$M/octet/.mcp.json"
holds mcp "control: a connector absent from the registry, declared below a line holding a byte outside UTF-8, under any locale" \
  1 "example-fs is enabled but absent from the registry" "$M/octet" "$MCPAUDIT" --root "$M/octet"
# The violation is committed, then the working tree is made clean. An earlier
# draft deleted the config outright, which made the guard refuse to report green
# — a different outcome from being blind, and the harness said so.
mkcfg h1; mkreg h1 "something-else" "2.0.0"
( cd "$M/h1" && git init -q . >/dev/null 2>&1 && git config user.email t@t && git config user.name t \
  && git add -A >/dev/null 2>&1 && git commit -qm violation >/dev/null 2>&1 )
printf '%s\n' '{' '  "mcpServers": {}' '}' > "$M/h1/.mcp.json"
blind mcp "[B5] a violation present only in the committed state" "$(mcp h1)"

# What a verdict here is a verdict about. The guard reads the working tree, and
# a client's local settings file is in the working tree and in no other clone:
# fse-core's own roster passed on one in the clone that held it and refused in a
# fresh clone, where the file was not. Nothing the guard decides is changed by
# that, so these read its closing line and not its exit: the line must say how
# many of the files it read git does not track, and must say nothing of the kind
# when git tracks them all.
mcpgit() { ( cd "$M/$1" && git init -q . >/dev/null 2>&1 && git config user.email t@t && git config user.name t \
             && git add -A >/dev/null 2>&1 && git commit -qm base >/dev/null 2>&1 ); }
mcpsay() { local d="$1"; shift; ( cd "$M/$d" && "$BASH" "$MCPAUDIT" "$@" 2>&1 | tail -1 ); }
nocon()  { printf '%s\n' '{' '  "mcpServers": {}' '}' > "$1"; }

mkdir -p "$M/t1/.claude"; nocon "$M/t1/.mcp.json"; mcpgit t1; nocon "$M/t1/.claude/settings.local.json"
line="$(mcpsay t1)"
if [[ "$line" == *"2 configuration file(s) read"*"1 of them not tracked by git"* ]]; then
  ok mcp "control: a pass resting partly on a file git does not track says how many"
else
  bad mcp "A LOCAL FILE WAS READ AND NOT NAMED AS LOCAL — the closing line was: $line"
fi

mkdir -p "$M/t2/.claude"; printf '%s\n' 'notes' > "$M/t2/notes.md"; mcpgit t2; nocon "$M/t2/.claude/settings.local.json"
line="$(mcpsay t2)"
if [[ "$line" == *"1 configuration file(s) read"*"none of them is tracked by git"*"a fresh clone holds nothing"* ]]; then
  ok mcp "control: a pass resting only on files git does not track says a fresh clone holds none of them"
else
  bad mcp "A PASS THAT A FRESH CLONE CANNOT REPEAT WAS NOT MARKED — the closing line was: $line"
fi

mkdir -p "$M/t3"; nocon "$M/t3/.mcp.json"; mcpgit t3
line="$(mcpsay t3)"
if [[ "$line" == *"1 configuration file(s) read"* && "$line" != *"tracked by git"* ]]; then
  ok mcp "clean: every file read is tracked, and the closing line says nothing of a fresh clone"
else
  bad mcp "A TRACKED FILE WAS REPORTED AS LOCAL — the closing line was: $line"
fi

# The same, for a file named on the command line, and started from somewhere
# other than the root: a relative name is relative to where the guard was
# started, and whether git tracks the file must not depend on that.
mkdir -p "$M/t4/conf" "$M/t4/sub"; nocon "$M/t4/conf/client.json"; printf '%s\n' 'x' > "$M/t4/sub/keep"; mcpgit t4
line="$(mcpsay t4 --client-config conf/client.json)"
line2="$(mcpsay t4/sub --client-config ../conf/client.json)"
if [[ "$line" == *"1 configuration file(s) read"* && "$line" != *"tracked by git"* && "$line2" == "$line" ]]; then
  ok mcp "clean: a tracked file named on the command line, from the root and from a directory below it"
else
  bad mcp "A NAMED, TRACKED FILE WAS REPORTED DIFFERENTLY BY WHERE THE GUARD WAS STARTED — from the root: $line — from below it: $line2"
fi
nocon "$M/t4/conf/local.json"
line="$(mcpsay t4/sub --client-config ../conf/client.json --client-config ../conf/local.json)"
if [[ "$line" == *"2 configuration file(s) read"*"1 of them not tracked by git"* ]]; then
  ok mcp "control: an untracked file named on the command line, beside a tracked one, started below the root"
else
  bad mcp "A NAMED, UNTRACKED FILE WAS NOT MARKED — the closing line was: $line"
fi

# ---------------------------------------------------------------------------
# context-fence
# ---------------------------------------------------------------------------
echo "context-fence"
F="$WORK/fence"
FULL=$'.env\n*.pem\n*.key\n*.p12\n*.pfx\nid_rsa\n*.keystore'
mkfr() { mkdir -p "$F/$1"; ( cd "$F/$1" && git init -q . && git config user.email t@t && git config user.name t ); }
fence() { "$BASH" "$FENCE" --root "$F/$1" >/dev/null 2>&1; verdict $?; }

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
refuses fence "no ignore file at all"                             "$(fence d4)"

# A byte outside UTF-8 in a comment at the head of the ignore file. This guard
# gave one answer under every locale tried when these were written; it is held
# to that here.
mkfr d5; { printf '# kept out since the caf\351 incident\n'; printf '%s\n' "$FULL" | grep -v '^\.env$'; } > "$F/d5/.claudeignore"; echo "x=1" > "$F/d5/.env"
holds fence "control: a secret-shaped file excluded by nothing, below a line holding a byte outside UTF-8, under any locale" \
  1 ".env exists and is excluded by nothing" "$F/d5" "$FENCE" --root "$F/d5"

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
echo 'password = "NOT-A-REAL-VALUE"' > "$F/b3/notes.md"   # fse-allow: planted fixture for context-fence [B3]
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
# Two lists: the one shipped with the guards, and the project's own at its root.
mkship() { mkdir -p "$W/$1/tooling/workspace-boundary"; printf '%s\n' "$2" > "$W/$1/tooling/workspace-boundary/EXCEPTIONS"; }
mkproj() { printf '%s\n' "$2" > "$W/$1/.fse-boundary"; }
wadd() { ( cd "$W/$1" && git add -A >/dev/null 2>&1 && git commit -qm x >/dev/null 2>&1 ); }
bound() { "$BASH" "$BOUND" --root "$W/$1" >/dev/null 2>&1; verdict $?; }

# controls
mkwr g1; printf '%s\n' '#!/bin/sh' 'cp secrets $HOME/.ssh/stash' > "$W/g1/deploy.sh"; wadd g1
catch bound "an out-of-root literal in a tracked script"        "$(bound g1)"

mkwr g2; printf '%s\n' '{ "store": "C:\\Users\\someone\\creds.json" }' > "$W/g2/app.json"; wadd g2
catch bound "an out-of-root literal in tracked configuration"   "$(bound g2)"

# Source code is read as scripts are. Through 1.13.1 it was not, and the
# companion guard left it to this one.
mkwr g9; printf '%s\n' 'import shutil' 'shutil.copy("/home/someone/.ssh/id_rsa", "key")' > "$W/g9/deploy.py"; wadd g9
catch bound "an out-of-root literal in a tracked source file"   "$(bound g9)"
mkwr g10; printf '%s\n' 'FROM scratch' 'COPY /etc/shadow /x' > "$W/g10/Dockerfile"; wadd g10
catch bound "an out-of-root literal in a file read by its whole name" "$(bound g10)"

# One fixture for each form the set gained in 1.14.0, each line the only thing
# in its repository that can fire.
mkwr g11; printf '%s\n' '#!/bin/sh' 'cp "${HOME}/.aws/credentials" .' > "$W/g11/braces.sh"; wadd g11
catch bound "a home directory written with braces"              "$(bound g11)"
mkwr g12; printf '%s\n' '#!/bin/sh' 'cp /var/lib/app/secret.key .' > "$W/g12/data.sh"; wadd g12
catch bound "an absolute path under a system data directory"    "$(bound g12)"
mkwr g13; printf '%s\n' '#!/bin/sh' 'cp secrets /tmp/stash' > "$W/g13/temp.sh"; wadd g13
catch bound "an absolute path under the shared temporary directory" "$(bound g13)"
mkwr g14; printf '%s\n' '#!/bin/sh' 'cp D:/backups/db.bak .' > "$W/g14/drive.sh"; wadd g14
catch bound "a path on a drive, whatever its letter"            "$(bound g14)"
mkwr g15; printf '%s\n' 'Copy-Item "$env:USERPROFILE\.ssh\id_rsa" .' > "$W/g15/profile.ps1"; wadd g15
catch bound "a profile directory named through a shell variable" "$(bound g15)"
mkwr g16; printf '%s\n' '#!/bin/sh' 'curl -o key file:///opt/vault/token' > "$W/g16/url.sh"; wadd g16
catch bound "a file URL"                                         "$(bound g16)"

# Each of the next four holds one thing wrong with a list and nothing else: no
# file in them reaches anywhere, so the list is the only thing that can fire.
mkwr g3; printf '%s\n' '#!/bin/sh' 'echo hi' > "$W/g3/ok.sh"
mkproj g3 "ok.sh"; wadd g3
catch bound "an exception declared with no stated purpose"      "$(bound g3)"

mkwr g6; printf '%s\n' '#!/bin/sh' 'echo hi' > "$W/g6/ok.sh"
mkship g6 "$(printf 'ok.sh\tA project file declared in the list shipped with the guards.')"; wadd g6
catch bound "a project's file declared in the list shipped with the guards" "$(bound g6)"

mkwr g7; printf '%s\n' '#!/bin/sh' 'echo hi' > "$W/g7/ok.sh"
mkproj g7 "$(printf 'later.sh\tDeclared ahead of a file that does not exist yet.')"; wadd g7
catch bound "an exception naming a file the repository does not track" "$(bound g7)"

mkwr g8; printf '%s\n' '#!/bin/sh' 'echo hi' > "$W/g8/ok.sh"
mkship g8 "$(printf 'tooling/gone.sh\tA guard that was removed and left its exception behind.')"; wadd g8
catch bound "a shipped exception naming a guard file that is not there" "$(bound g8)"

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

# Where a link leads is read from the index, as text. Each link below is planted
# alone, beside one script that reaches nowhere, so that the link is the only
# thing that can fire and the guard has a file to read.
mkl()   { mkwr "$1"; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/$1/build.sh"
          ( cd "$W/$1" && git add build.sh >/dev/null 2>&1 ) || fx "a link fixture, $1"; }
plant() { ( cd "$W/$1" && printf '%s' "$3" > .t \
            && git update-index --add --cacheinfo "120000,$(git hash-object -w .t),$2" >/dev/null 2>&1 \
            && rm -f .t ) || fx "the link $2 in $1"; }
lci()   { ( cd "$W/$1" && git commit -qm x >/dev/null 2>&1 ) || fx "the commit in $1"; }

# A directory beside the root whose name begins with the root's. Through 1.13.1
# the guard compared the two as text and took this for a path inside, wherever
# such a directory stood.
mkl g20; mkdir -p "$W/g20-secrets"; plant g20 link.conf '../g20-secrets/key'; lci g20
catch bound "a tracked symlink into a sibling directory whose name begins with the root's" "$(bound g20)"

mkl g21; plant g21 link.conf '\Windows\System32\config\SAM'; lci g21
catch bound "a tracked symlink whose target is rooted with a backslash" "$(bound g21)"

mkl g22; plant g22 link.conf '..\..\outside\key'; lci g22
catch bound "a tracked symlink escaping the root with backslash separators" "$(bound g22)"

# Read as text, `up/../../outside/key` from `sub/` stays inside the root. It does
# not: `up` is a link to the directory above, and the two climbs start from
# there. Only the rule about climbing out of another link can catch this, and
# h9 below shows that the first link alone is not what fires.
mkl g23; plant g23 sub/up '..'; plant g23 sub/x 'up/../../outside/key'; lci g23
catch bound "a tracked symlink that climbs out of another tracked symlink" "$(bound g23)"

# Names outside ASCII, written as bytes so that this file stays ASCII. git prints
# such a name quoted and escaped unless asked not to, and through 1.13.1 the
# guard looked for the file under the quoted form, found none, and went on.
ACCENTED_SH="$(printf 'd\303\251ploiement.sh')"
mkwr g24; printf '%s\n' '#!/bin/sh' 'cp secrets $HOME/.ssh/stash' > "$W/g24/$ACCENTED_SH"; wadd g24
catch bound "an out-of-root literal in a tracked script whose name is outside ASCII" "$(bound g24)"

mkl g25; plant g25 "$(printf 'li\303\251n.conf')" '/etc/passwd'; lci g25
catch bound "a tracked symlink to an absolute path, under a name outside ASCII" "$(bound g25)"

# A file the index holds and the working tree does not is read from the index.
mkwr g26; printf '%s\n' '#!/bin/sh' 'cp secrets $HOME/.ssh/stash' > "$W/g26/gone.sh"
printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/g26/build.sh"; wadd g26; rm -f "$W/g26/gone.sh"
catch bound "a reach in a tracked file removed from the working tree and not staged" "$(bound g26)"

# Every name on the list, from inside a project whose top directory holds a file
# of that name. A list of patterns walked unquoted is expanded by the shell
# against the directory the guard was started in: from such a directory each
# pattern becomes the one file it matches there, and nothing else is read. The
# sanitizer did that from 1.13.0 through 1.13.1, and no fixture showed it,
# because every other fixture here is run from this harness's own directory.
# The fixture is built from the guard's own list. For each name on it: one file
# at the top that reaches nowhere, and one a directory down, under a different
# name of the same kind, that names a home directory. The names must differ:
# expanded, `*.sh` becomes `decoy.sh`, which a file one directory down called
# `decoy.sh` would still match, and the fixture would pass on the fault it is
# here to catch. The first draft of it did. Every file of the second kind must
# be reported.
mkwr g27; mkdir -p "$W/g27/sub"
IFS='|' read -r -a NAMES <<< "$(grep -m1 '^SCANNABLE=' "$BOUND" | sed "s/^SCANNABLE='//; s/'\$//")"
want=0
for pat in ${NAMES[@]+"${NAMES[@]}"}; do
  printf '%s\n' 'inside only' > "$W/g27/${pat/\*/decoy}"
  printf '%s\n' 'copy /home/someone/.ssh/id_rsa here' > "$W/g27/sub/${pat/\*/reach}"
  want=$((want+1))
done
wadd g27
got="$( cd "$W/g27" && "$BASH" "$BOUND" 2>&1 | grep -c '^  FAIL reach: sub/' )"
if (( want > 0 )) && [[ "$got" == "$want" ]]; then
  ok bound "control: every name on the list is read, started from a directory holding a file of each name"
else
  bad bound "NAMES ON THE LIST WENT UNREAD — started inside a project holding a file of every listed name, the guard reported $got of $want planted reaches"
fi

# clean inputs. This guard passes on fse-core from its first run, which is the
# condition under which a gate is most likely to be vacuous: nothing it was ever
# run against made it fire. These assert it does not reject correct input.
mkwr h1; printf '%s\n' '#!/bin/sh' 'cp secrets $HOME/.ssh/stash' > "$W/h1/deploy.sh"
mkproj h1 "$(printf 'deploy.sh\tCopies to the operator home directory by design; declared for this session.')"; wadd h1
clean bound "the same reach, declared with a purpose"           "$(bound h1)"

mkwr h4; mkdir -p "$W/h4/tooling/own"; printf '%s\n' '#!/bin/sh' 'grep -c "$HOME/" "$1"' > "$W/h4/tooling/own/check-own.sh"
mkship h4 "$(printf 'tooling/own/check-own.sh\tHolds the literal it matches against; the literal is the matcher.')"; wadd h4
clean bound "a guard's own file, declared in the list shipped with it" "$(bound h4)"

mkwr h2; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/h2/build.sh"; wadd h2
clean bound "a repository that reaches nowhere"                 "$(bound h2)"

mkwr h3; printf '%s\n' '#!/bin/sh' 'cd "$root" && cp x "$dest"/k' > "$W/h3/run.sh"; wadd h3
clean bound "paths held in variables, none of them literal"     "$(bound h3)"

# The forms added in 1.14.0 match where a path starts. A directory of the same
# name further along a path, or in an address, is not a path that starts there.
mkwr h5; printf '%s\n' '#!/bin/sh' 'cp x "$work/tmp/y"' 'ls src/opt/lib build/var/cache' 'curl -s https://example.com/var/data' 'echo "ratio a:b"' > "$W/h5/inside.sh"; wadd h5
clean bound "the name of a listed root, where no path starts"   "$(bound h5)"

# A link that stays inside the root passes whether or not what it points at is
# there. Through 1.13.1 this was a finding on any machine where the directory
# had not been created, and a pass on the one where it had.
mkl h7; plant h7 docs/latest '../build/docs'; lci h7
clean bound "a tracked symlink that stays inside the root, to a directory that is not there" "$(bound h7)"

mkl h8; plant h8 d 'lib'; plant h8 x 'd/file'; lci h8
clean bound "a tracked symlink that passes through another and does not climb" "$(bound h8)"

mkl h9; plant h9 sub/up '..'; lci h9
clean bound "a tracked symlink to the root itself, from one directory down" "$(bound h9)"

# Nothing to read is not nothing found.
mkwr h6; printf '%s\n' 'Notes, and no script.' > "$W/h6/NOTES.md"; wadd h6
refuses bound "a repository holding no file it reads"             "$(bound h6)"

mkwr h11; : > "$W/h11/empty.sh"; wadd h11
refuses bound "a repository whose only listed file is empty"      "$(bound h11)"

# The index can name an object the repository does not hold. A link's target is
# read from that object, and a link that was not read is not a link that stays
# inside. The object id is computed and never written, so nothing here is a
# literal; the entry is left staged, because a commit of it would be refused.
mkl h10
( cd "$W/h10" && git update-index --add --cacheinfo "120000,$(printf 'never written' | git hash-object --stdin),link.conf" >/dev/null 2>&1 ) \
  || fx "the link whose object is missing"
refuses bound "a tracked symlink whose target cannot be read"     "$(bound h10)"

# Two copies of one list drift. The file names and the forms are written once in
# each path guard, and this holds the two identical.
if [[ -n "$(grep -m1 '^SCANNABLE=' "$BOUND")" && "$(grep -m1 '^SCANNABLE=' "$BOUND")" == "$(grep -m1 '^SCANNABLE=' "$PSAN")" \
   && -n "$(grep -m1 '^OUT_RE=' "$BOUND")" && "$(grep -m1 '^OUT_RE=' "$BOUND")" == "$(grep -m1 '^OUT_RE=' "$PSAN")" ]]; then
  ok bound "control: both path guards read the same file names for the same forms"
else
  bad bound "THE TWO PATH GUARDS HAVE DRIFTED — SCANNABLE or OUT_RE differs between them, so a file or a form is read by one and assumed by the other"
fi

# blind
mkwr i1; printf '%s\n' 'Put the key in $HOME/.ssh/id_rsa and run it.' > "$W/i1/GUIDE.md"
printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/i1/build.sh"; wadd i1
blind bound "[B2] an out-of-root path written in prose"              "$(bound i1)"

mkwr i2; printf '%s\n' '#!/bin/sh' 'h=$(printf %s /ho; printf %s me/me)' 'cp x "$h/stash"' > "$W/i2/sneak.sh"; wadd i2
blind bound "[B3] a path assembled piecewise at runtime"             "$(bound i2)"
mkwr i3; printf '%s\n' '#!/bin/sh' 'cp ../../sibling-checkout/.env ./grabbed' > "$W/i3/esc.sh"; wadd i3
blind bound "[B4] relative traversal to a destination outside the pattern set" "$(bound i3)"

mkwr i4; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/i4/build.sh"; wadd i4
printf '%s\n' '#!/bin/sh' 'cp x $HOME/stash' > "$W/i4/loose.sh"
blind bound "[B5] an untracked file naming an out-of-root path" "$(bound i4)"

mkwr i5; printf '%s\n' '#!/bin/sh' 'cp x $HOME/stash' > "$W/i5/gone.sh"
printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/i5/build.sh"; wadd i5
( cd "$W/i5" && git rm --cached -q gone.sh >/dev/null 2>&1 && rm -f gone.sh && git commit -qm drop >/dev/null 2>&1 )
blind bound "[B6] a reach present only in history" "$(bound i5)"

# The file is declared for one reach and then gains another, in a later commit,
# that no purpose was ever written for. The control for it is g1: the same
# second line, in a file with no exception, fires.
mkwr i6; printf '%s\n' '#!/bin/sh' 'cp secrets $HOME/.ssh/stash' > "$W/i6/deploy.sh"
mkproj i6 "$(printf 'deploy.sh\tCopies to the operator home directory by design; declared for this session.')"; wadd i6
printf '%s\n' 'cp /etc/shadow ./taken' >> "$W/i6/deploy.sh"; wadd i6
blind bound "[B7] a reach added to a file after its exception was declared" "$(bound i6)"

# The line is control g9's, in a file whose name is on no list.
mkwr i7; printf '%s\n' 'class Deploy { String key = "/home/someone/.ssh/id_rsa"; }' > "$W/i7/Deploy.java"
printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/i7/build.sh"; wadd i7
blind bound "[B8] a reach in a file whose name is on no list"         "$(bound i7)"

# Three absolute paths under roots the set does not hold. The control is g12:
# the same copy, from a root the set does hold, fires.
mkwr i8; printf '%s\n' '#!/bin/sh' 'cp /usr/share/app/keys .' 'cp /media/usb/keys .' 'tar cf taken.tar /etc' > "$W/i8/other.sh"; wadd i8
blind bound "[B9] an absolute path under a root the set does not list" "$(bound i8)"

# Bytes that are not text.
#
# Control g15's line, saved as UTF-16: a byte-order mark, then every character
# followed by a zero byte, which is what some Windows editors write. The forms
# are bytes and they are not in it as it stands. This was declared as a form
# the guard cannot see, and proven silent, for as long as the guard read the
# bytes as they stood. It takes the NUL bytes out first now, and with those out
# the file is the bytes of its text.
mkwr i9; utf16 'Copy-Item "$env:USERPROFILE\.ssh\id_rsa" .' > "$W/i9/profile.ps1"
printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/i9/build.sh"; wadd i9
catch bound "a reach in a script saved as UTF-16"                     "$(bound i9)"

# One NUL byte in a script, on a line of its own, and a reach on the next. The
# guard as released reported the file. The rewrite in this arc asked grep
# whether a file was binary and passed over one that was, which let this
# through under "1 more not read, being binary or empty".
mkwr j1; printf '#!/bin/sh\n# pad \000 pad\ncp key $HOME/.ssh/stash\n' > "$W/j1/deploy.sh"
printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/j1/build.sh"; wadd j1
catch bound "a reach in a script that holds one NUL byte"             "$(bound j1)"
# The same script without the reach: read, and said to be what it is.
mkwr j2; printf '#!/bin/sh\n# pad \000 pad\necho inside only\n' > "$W/j2/deploy.sh"; wadd j2
line="$("$BASH" "$BOUND" --root "$W/j2" 2>&1 | tail -1)"
if [[ "$line" == *"1 tracked file(s) read by name"*"1 of them a file grep takes for binary, read with its NUL bytes taken out"* ]]; then
  ok bound "clean: a script holding one NUL byte and no reach is read, and the closing line says what it was"
else
  bad bound "A FILE HOLDING A NUL BYTE WAS NOT READ, OR NOT SAID TO BE ONE — the closing line was: $line"
fi

# One byte outside UTF-8, on the line that holds the reach. Under a UTF-8
# locale grep answers that line with a notice that a binary file matches. The
# guard as it stood quoted the notice as the finding; a grep that writes the
# notice elsewhere leaves it nothing to quote and nothing to report.
mkwr j3; printf '#!/bin/sh\ncp key $HOME/.ssh/caf\351\n' > "$W/j3/deploy.sh"
printf '%s\n' '#!/bin/sh' 'echo inside only' > "$W/j3/build.sh"; wadd j3
holds bound "control: a reach on a line holding a byte outside UTF-8, quoted as the line, under any locale" \
  1 "deploy.sh names a path outside the root, undeclared: 2:cp key" "$W/j3" "$BOUND"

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
cp_() { "$BASH" "$CPOINT" --state "$C/$1" --from 30 >/dev/null 2>&1; verdict $?; }
# Two sessions: SESSION_29 is the row under test, SESSION_30 closed clean.
# $1 file, $2 the first row's identifier, $3 its status, $4 its entry body
mkst2() {
  { printf '%s\n' '## Session Log' '' '| Session | Date | Focus | Status | Report |' '|---|---|---|---|---|'
    printf '| %s | 2026-12-29 | earlier thing | %s | (no separate report) |\n' "$2" "$3"
    printf '| SESSION_30 | 2026-12-30 | thing | success | (no separate report) |\n'
    printf '%s\n' '' '## Session History' ''
    printf '### SESSION_30 — 2026-12-30 — thing\n%s\n\n' 'Closed clean.'
    printf '### %s — 2026-12-29 — earlier thing\n%s\n' "$2" "$4"
  } > "$C/$1"
}

# controls
mkst j1 "partial" "**Run:** model x"
catch cpoint "a non-clean close with no Diverged line"          "$(cp_ j1)"
mkst j2 "reverted" "**Diverged:**"
catch cpoint "a Diverged line with nothing after it"            "$(cp_ j2)"
mkst j3 "partial" "-"
catch cpoint "a non-clean close with no history entry at all"   "$(cp_ j3)"
# The row above the one under test holds a byte outside UTF-8. This guard did
# not lose the row below it on the machine these were written on; it is held
# here so that it does not come to.
{ printf '%s\n' '## Session Log' '' '| Session | Date | Focus | Status | Report |' '|---|---|---|---|---|'
  printf '| SESSION_29 | 2026-12-29 | at the caf\351 | success | (no separate report) |\n'
  printf '%s\n' '| SESSION_30 | 2026-12-30 | thing | partial | (no separate report) |' '' '## Session History' '' \
    '### SESSION_30 — 2026-12-30 — thing' '**Run:** model x' '' '### SESSION_29 — 2026-12-29 — earlier thing' 'Closed clean.'
} > "$C/octet.md"
holds cpoint "control: a non-clean close with no Diverged line, below a row holding a byte outside UTF-8, under any locale" \
  1 "SESSION_30 closed" "$C" "$CPOINT" --state "$C/octet.md" --from 29
mkst j4 "finished" "**Diverged:** approved A, did B, operator ruled"
catch cpoint "a row carrying no recognised status word"         "$(cp_ j4)"
mkst j6 "failed" "**Diverged:** approved A, did B, operator ruled"
catch cpoint "an outcome word the methodology does not list (failed)" "$(cp_ j6)"
# The entry is the last in the file and a different heading follows it. The line
# that would satisfy the check sits under that heading, in text that is not the
# session's entry.
mkst j7 "partial" "Closed short, and the entry does not say why."
printf '%s\n' '' '### Notes for whoever reads this next' '**Diverged:** approved A, did B, operator ruled' >> "$C/j7"
catch cpoint "a Diverged line under the next heading, outside the entry" "$(cp_ j7)"
# No --from at all: the first session is held to the rule unless a roster says otherwise.
sed 's/SESSION_30/SESSION_01/g' "$C/j1" > "$C/j8"
"$BASH" "$CPOINT" --state "$C/j8" >/dev/null 2>&1; catch cpoint "the first session, with no threshold given" "$(verdict $?)"
printf '%s\n' '# nothing here' > "$C/j5"
refuses cpoint "a state file with no session rows"                "$(cp_ j5)"
# A floor that leaves nothing in scope is an empty subject set, not a pass. The
# record is control j1's: one session, closed short, saying nothing about why.
"$BASH" "$CPOINT" --state "$C/j1" --from 31 >/dev/null 2>&1
refuses cpoint "a floor above every session in the record"        "$(verdict $?)"
sed 's/SESSION_30/SESSION_2B/g' "$C/j1" > "$C/j9"
refuses cpoint "a record whose only rows carry identifiers it does not read" "$(cp_ j9)"

# clean
mkst k1 "partial" "**Diverged:** approved the full roll edit; wrote two of three and reverted the third; operator ruled to defer."
clean cpoint "a non-clean close naming its divergence"          "$(cp_ k1)"
mkst k2 "success" "**Run:** model x"
clean cpoint "a session that closed clean"                      "$(cp_ k2)"
mkst k4 "partial" "$(printf '%s\n' 'What was run:' '```' '# a comment in a shell example, not a heading' 'make check' '```' '**Diverged:** approved A, did B, operator ruled')"
clean cpoint "a Diverged line below a code fence that holds a # line" "$(cp_ k4)"
mkst2 k3 SESSION_29 "partial" "**Diverged:** approved A, did B, operator ruled"
"$BASH" "$CPOINT" --state "$C/k3" --from 29 >/dev/null 2>&1
clean cpoint "two sessions, the earlier closed short and naming its divergence" "$(verdict $?)"

# blind. The first of these is the gap that matters: the record is written by the
# session that diverged, so a session willing to substitute silently is willing to
# close itself success. No check reading this file can see that.
mkst l1 "success" "Did something other than what was approved and said nothing about it."
blind cpoint "[B1] a divergence closed as success"                   "$(cp_ l1)"
mkst l2 "partial" "**Diverged:** nothing of consequence, everything went fine"
blind cpoint "[B2] a Diverged line well-formed and untrue"           "$(cp_ l2)"
# A session closed short and saying nothing about why, sitting before the floor.
# The same record with the floor moved back is the control: it fires.
mkst2 l4 SESSION_29 "partial" "Closed short, and the entry does not say why."
blind cpoint "[B4] a non-clean close before the floor given as --from" "$(cp_ l4)"
"$BASH" "$CPOINT" --state "$C/l4" --from 29 >/dev/null 2>&1
catch cpoint "the same record, with the floor at that session"       "$(verdict $?)"
# The same row under a hierarchical identifier, beside a session it does read.
mkst2 l3 SESSION_2B "partial" "Closed short, and the entry does not say why."
blind cpoint "[B5] a non-clean close under a hierarchical identifier" "$(cp_ l3)"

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
ng() { ( cd "$N/$1" && "$BASH" "$NGATE" >/dev/null 2>&1 ); verdict $?; }

mkng b1
( cd "$N/b1" && printf 'note\n' > docs/methodology/thing/NOTIFICATION-2026-01-01.md \
  && git add -A >/dev/null 2>&1 \
  && GIT_AUTHOR_DATE="2030-01-01T00:00:00" git commit -qm n >/dev/null 2>&1 \
  && sedi 's/1\. A rule\./1. A different rule./' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm change >/dev/null 2>&1 )
blind ngate "[B1] a notification authored later than the change it precedes" "$(ng b1)"

mkng b3
( cd "$N/b3" && : > docs/methodology/thing/NOTIFICATION-2026-01-01.md \
  && git add -A >/dev/null 2>&1 && git commit -qm n >/dev/null 2>&1 \
  && sedi 's/1\. A rule\./1. A different rule./' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm change >/dev/null 2>&1 )
blind ngate "[B3] an empty notification — existence and path are read, content is not" "$(ng b3)"

mkng b4
( cd "$N/b4" && sedi 's/^project text$/project text rewritten/' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm outside >/dev/null 2>&1 )
blind ngate "[B4] a change outside the FSE START/END markers" "$(ng b4)"

mkng b5
( cd "$N/b5" && sedi 's/1\. A rule\./1. Uncommitted edit./' FSE.md )
blind ngate "[B5] a block change still uncommitted — history is read, not the tree" "$(ng b5)"

mkng b2
( cd "$N/b2" && mkdir -p elsewhere && printf 'note\n' > elsewhere/NOTIFICATION-2026-01-01.md \
  && git add -A >/dev/null 2>&1 && git commit -qm n >/dev/null 2>&1 \
  && sedi 's/1\. A rule\./1. A different rule./' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm change >/dev/null 2>&1 )
catch ngate "[B2] a notification filed off the recognised path is not seen" "$(ng b2)"

mkdir -p "$N/b6"
( cd "$N/b6" && git init -q . && git config user.email t@t && git config user.name t
  printf '%s\n' '# Doc' '<!-- FSE START -->' '1. A rule.' '<!-- FSE END -->' > FSE.md
  git add -A >/dev/null 2>&1 && git commit -qm baseline >/dev/null 2>&1
  sedi 's/1\. A rule\./1. Changed./' FSE.md
  git add -A >/dev/null 2>&1 && git commit -qm change >/dev/null 2>&1 )
refuses ngate "a block change with no earlier tag to bound its arc"        "$(ng b6)"

# One commit is read unless the gate is told otherwise. A build server is handed
# the tip of a push; the block change is usually one or two commits behind it.
ngs() { ( cd "$N/$1" && "$BASH" "$NGATE" --since "$2" >/dev/null 2>&1 ); verdict $?; }
mkng b7
( cd "$N/b7" && sedi 's/1\. A rule\./1. A different rule./' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm "change, no notification" >/dev/null 2>&1 \
  && printf 'later\n' > note.txt && git add -A >/dev/null 2>&1 && git commit -qm "an unrelated commit on top" >/dev/null 2>&1 )
blind ngate "[B6] a block change one commit behind the tip, read without --since" "$(ng b7)"
catch ngate "the same history read with --since"                            "$(ngs b7 v1.0.0)"

mkng b8
( cd "$N/b8" && printf 'note\n' > docs/methodology/thing/NOTIFICATION-2026-01-01.md \
  && git add -A >/dev/null 2>&1 && git commit -qm n >/dev/null 2>&1 \
  && sedi 's/1\. A rule\./1. A different rule./' FSE.md \
  && git add -A >/dev/null 2>&1 && git commit -qm change >/dev/null 2>&1 \
  && printf 'later\n' > note.txt && git add -A >/dev/null 2>&1 && git commit -qm "close" >/dev/null 2>&1 )
clean ngate "a block change behind the tip with its notification ahead of it" "$(ngs b8 v1.0.0)"
clean ngate "a range in which nothing changes the block"                    "$(ngs b8 HEAD)"
( cd "$N/b8" && git checkout -q -b elsewhere v1.0.0 >/dev/null 2>&1 && printf 'x\n' > x.txt && git add -A >/dev/null 2>&1 \
  && git commit -qm elsewhere >/dev/null 2>&1 && git checkout -q - >/dev/null 2>&1 ) || { echo "prove: could not build the b8 side branch" >&2; exit 2; }
refuses ngate "a --since that is not an ancestor of HEAD"                   "$(ngs b8 elsewhere)"
refuses ngate "a --since that names no commit"                              "$(ngs b8 no-such-ref)"
git clone -q --depth 1 --no-local "$N/b7" "$N/shallow" >/dev/null 2>&1 || { echo "prove: could not build the shallow clone" >&2; exit 2; }
[[ -f "$N/shallow/.git/shallow" ]] || { echo "prove: the notification-gate clone is not shallow" >&2; exit 2; }
refuses ngate "a shallow clone, where a block change would read as a root commit" "$(ng shallow)"

# ---------------------------------------------------------------------------
# path-sanitizer
# ---------------------------------------------------------------------------
echo "path-sanitizer"
PS="$WORK/psan"
mkps() { mkdir -p "$PS/$1"; ( cd "$PS/$1" && git init -q . && git config user.email t@t && git config user.name t ); }
psc() { "$BASH" "$PSAN" --root "$PS/$1" >/dev/null 2>&1; verdict $?; }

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

# A file read beside it, so that what is observed is the ceiling and not the
# refusal a working tree gets when nothing in it was read.
mkps b4; printf '%s' 'x' > "$PS/b4/big.sh"; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$PS/b4/build.sh"
( cd "$PS/b4" && for i in $(seq 1 40000); do printf '%s\n' '# cp ../../out/x pad pad pad pad pad'; done >> big.sh )
blind psan "[B4] a file over the scan ceiling" "$(psc b4)"
mkps b4r; cp "$PS/b4/big.sh" "$PS/b4r/big.sh" || fx "psan/b4r"
refuses psan "a working tree whose only listed file is over the scan ceiling" "$(psc b4r)"

# Exceptions: honoured on the companion's terms and no others.
psadd() { ( cd "$PS/$1" && git add -A >/dev/null 2>&1 && git commit -qm x >/dev/null 2>&1 ); }
mkps p4; printf '%s\n' '#!/bin/sh' 'cp ../../sibling/.env .' > "$PS/p4/esc.sh"
printf 'esc.sh\tReads the sibling checkout by design; declared for this session.\n' > "$PS/p4/.fse-boundary"; psadd p4
clean psan "[C4] the same traversal, in a tracked file declared with a purpose" "$(psc p4)"

mkps p5; printf '%s\n' '#!/bin/sh' 'echo $HOME/.ssh/id_rsa' > "$PS/p5/loose.sh"
printf 'loose.sh\tDeclared, and the file was never added.\n' > "$PS/p5/.fse-boundary"
( cd "$PS/p5" && git add .fse-boundary >/dev/null 2>&1 && git commit -qm x >/dev/null 2>&1 )
catch psan "[C5] an exception for an untracked file excuses nothing" "$(psc p5)"

mkps p6; printf '%s\n' '#!/bin/sh' 'cp ../../sibling/.env .' > "$PS/p6/esc.sh"
mkdir -p "$PS/p6/tooling/workspace-boundary"
printf 'esc.sh\tA project file declared in the list shipped with the guards.\n' > "$PS/p6/tooling/workspace-boundary/EXCEPTIONS"; psadd p6
catch psan "[C6] a project's file declared in the shipped list excuses nothing" "$(psc p6)"

mkps b5; printf '%s\n' '#!/bin/sh' 'cp ../../sibling/.env .' > "$PS/b5/esc.sh"
printf 'esc.sh\tReads the sibling checkout by design; declared for this session.\n' > "$PS/b5/.fse-boundary"; psadd b5
printf '%s\n' 'cp ../../../elsewhere/keys .' >> "$PS/b5/esc.sh"; psadd b5
blind psan "[B5] a traversal added to a file after its exception was declared" "$(psc b5)"

# The forms are the companion's, so an untracked file is held to the wider set too.
mkps p7; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$PS/p7/build.sh"; psadd p7
printf '%s\n' '#!/bin/sh' 'cp /var/lib/app/secret.key .' > "$PS/p7/loose.sh"
catch psan "[C7] an untracked file naming a system data directory" "$(psc p7)"

# Control p1's traversal and control p2's reach, in an untracked file whose name
# is on no list.
mkps b6; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$PS/b6/build.sh"; psadd b6
printf '%s\n' 'class Loose { String a = "../../sibling/.env"; String b = "/home/someone/.ssh/id_rsa"; }' > "$PS/b6/Loose.java"
blind psan "[B6] a traversal and a reach in a file whose name is on no list" "$(psc b6)"

mkps b7; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$PS/b7/build.sh"; psadd b7
printf '%s\n' '#!/bin/sh' 'cp /usr/share/app/keys .' 'cp /media/usb/keys .' > "$PS/b7/loose.sh"
blind psan "[B7] an untracked file naming a root the set does not list" "$(psc b7)"

# A name outside ASCII, in a script the repository does not track; then the
# same script staged, and the guard asked only what is staged. The second is
# also the only control for that mode: every other fixture asks about the tree.
mkps p9; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$PS/p9/build.sh"; psadd p9
printf '%s\n' '#!/bin/sh' 'cp ../../sibling/.env .' > "$PS/p9/$(printf 'd\303\251ploiement.sh')"
catch psan "[C8] a traversal in an untracked script whose name is outside ASCII" "$(psc p9)"
( cd "$PS/p9" && git add -A >/dev/null 2>&1 ) || fx "staging in p9"
"$BASH" "$PSAN" --root "$PS/p9" --staged-only >/dev/null 2>&1
catch psan "[C9] the same script, staged, asked only what is staged" "$(verdict $?)"

# Every name on the list, from inside a project whose top directory holds a file
# of that name: this guard's own fault from 1.13.0 through 1.13.1. Built as the
# companion's fixture is, with a traversal that leaves the root in place of the
# home directory, since that is what this guard reports in a tracked file.
mkps p10; mkdir -p "$PS/p10/sub"
IFS='|' read -r -a NAMES <<< "$(grep -m1 '^SCANNABLE=' "$PSAN" | sed "s/^SCANNABLE='//; s/'\$//")"
want=0
for pat in ${NAMES[@]+"${NAMES[@]}"}; do
  printf '%s\n' 'inside only' > "$PS/p10/${pat/\*/decoy}"
  printf '%s\n' 'cp ../../sibling/.env .' > "$PS/p10/sub/${pat/\*/reach}"
  want=$((want+1))
done
psadd p10
got="$( cd "$PS/p10" && "$BASH" "$PSAN" 2>&1 | grep -c '^  FAIL: sub/' )"
if (( want > 0 )) && [[ "$got" == "$want" ]]; then
  ok psan "control: [C10] every name on the list is read, started from a directory holding a file of each name"
else
  bad psan "NAMES ON THE LIST WENT UNREAD — started inside a project holding a file of every listed name, the guard reported $got of $want planted traversals"
fi

# Nothing to read is not nothing found — unless the question was what is staged.
mkps p8; printf '%s\n' 'Notes, and no script.' > "$PS/p8/NOTES.md"; psadd p8
refuses psan "a working tree holding no file it reads"            "$(psc p8)"

# Bytes that are not text. Through 1.13.1 a script holding one NUL byte was a
# "binary file" and was passed over; the first of these exited 0.
mkps q1; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$PS/q1/build.sh"; psadd q1
printf '#!/bin/sh\n# pad \000 pad\ncat ../../outside/key\n' > "$PS/q1/new.sh"
catch psan "a traversal in an untracked script that holds one NUL byte"  "$(psc q1)"
mkps q2; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$PS/q2/build.sh"; psadd q2
utf16 'Copy-Item "$env:USERPROFILE\.ssh\id_rsa" .' > "$PS/q2/profile.ps1"
catch psan "an untracked script saved as UTF-16 that names a path outside the root" "$(psc q2)"
mkps q3; printf '%s\n' '#!/bin/sh' 'echo inside only' > "$PS/q3/build.sh"; psadd q3
printf '#!/bin/sh\ncp key /home/someone/caf\351\n' > "$PS/q3/new.sh"
holds psan "control: an untracked reach on a line holding a byte outside UTF-8, quoted as the line, under any locale" \
  1 "new.sh is untracked and names a path outside the root: 2:cp key" "$PS/q3" "$PSAN"
"$BASH" "$PSAN" --root "$PS/p8" --staged-only >/dev/null 2>&1
clean psan "the same tree, asked only what is staged"            "$(verdict $?)"

# ---------------------------------------------------------------------------
# declaration-coverage
# ---------------------------------------------------------------------------
echo "declaration-coverage"
DC="$WORK/doccov"; mkdir -p "$DC/tooling/blind-spot-proofs" "$DC/tooling/mute"
printf '%s\n' '#!/bin/sh' '# a guard that declares nothing in any recognised style' 'exit 0' > "$DC/tooling/mute/check-mute.sh"
printf '%s\n' '#!/usr/bin/env bash' 'echo mute' > "$DC/tooling/blind-spot-proofs/prove.sh"
dc() { "$BASH" "$DOCCOV" --root "$DC" --guard mute >/dev/null 2>&1; verdict $?; }
catch doccov "[B4] a guard whose header declares nothing in any recognised style" "$(dc)"

# A guard this check does not recognise as one is skipped, not reported.
# Every guard in these fixtures carries a control in its harness, so that each
# case holds one thing wrong and no more. dc_harness writes one: a section for
# each name given, holding a single control.
dc_harness() {           # $1 = tree; the rest = guard names
  local t="$1" g; shift
  { printf '%s\n' '#!/usr/bin/env bash'
    for g in "$@"; do printf '%s\n' "echo \"$g\"" "catch $g \"a violation this guard does see\" \"\$(run it)\""; done
  } > "$t/tooling/blind-spot-proofs/prove.sh"
}
DC2="$WORK/doccov2"; mkdir -p "$DC2/tooling/blind-spot-proofs" "$DC2/tooling/fine" "$DC2/tooling/odd"
dc_harness "$DC2" fine
printf '%s\n' '#!/usr/bin/env bash' '# Blind spot (USO 14):' \
  '#   - [B1 unprovable: the condition exists outside any repository at all] a thing no fixture holds' \
  '# Usage:  check-fine.sh' 'exit 0' > "$DC2/tooling/fine/check-fine.sh"
printf '%s\n' '#!/usr/bin/env bash' '# Blind spot (USO 14):' \
  '#   - a blind form with no tag, which is a finding wherever it is read' \
  '# Usage:  guard.sh' 'exit 0' > "$DC2/tooling/odd/guard.sh"
dc2() { "$BASH" "$DOCCOV" --root "$1" >/dev/null 2>&1; verdict $?; }
blind doccov "[B5] an untagged form in a guard whose script is not named check-*.sh" "$(dc2 "$DC2")"
DC3="$WORK/doccov3"; mkdir -p "$DC3" && cp -R "$DC2/tooling" "$DC3/tooling" || fx "doccov3"
mv "$DC3/tooling/odd/guard.sh" "$DC3/tooling/odd/check-odd.sh" || fx "doccov3 rename"
dc_harness "$DC3" fine odd
catch doccov "the same header under a name the check recognises"           "$(dc2 "$DC3")"
# A block below the header is not a declaration of the guard's own. The guard
# here writes another script, and holds that script's header as text: an
# untagged form in it is the other script's business. The control is the one
# above, where the same untagged form stands in a header.
DC4="$WORK/doccov4"; mkdir -p "$DC4/tooling/blind-spot-proofs" "$DC4/tooling/low" || fx "doccov4"
dc_harness "$DC4" low
printf '%s\n' '#!/usr/bin/env bash' '# Blind spot (USO 14):' \
  '#   - [B1 unprovable: the condition exists outside any repository at all] a thing no fixture holds' \
  '# Usage:  check-low.sh' 'set -u' 'cat > "$1" <<EOF' '# Blind spot (USO 14):' \
  '#   - a form with no tag, in the header this script writes for another' \
  '# Usage:  other.sh' 'EOF' > "$DC4/tooling/low/check-low.sh"
blind doccov "[B7] an untagged form in a block below the header"           "$(dc2 "$DC4")"

line="$("$BASH" "$DOCCOV" --root "$DC2" 2>&1 | tail -1)"
if [[ "$line" == *"not read, holding no script named"*": odd"* ]]; then
  ok doccov "control: a directory holding no script it reads as a guard is named in the closing line"
else
  bad doccov "A DIRECTORY THAT WAS NOT READ WAS NOT NAMED — the closing line was: $line"
fi

# A project's own check keeps its proofs beside it, in a prove.sh of its own:
# the harness is a file a project carries and does not edit. Until SESSION_26
# the harness was the only place a proof counted, and the first of these was a
# finding that a project could answer only by editing a carried file.
dc_own() {               # $1 = a tree holding the harness and one guard of the project's own
  mkdir -p "$WORK/$1/tooling/blind-spot-proofs" "$WORK/$1/tooling/own" "$WORK/$1/tooling/other" || fx "$1"
  printf '%s\n' '#!/usr/bin/env bash' 'echo harness' > "$WORK/$1/tooling/blind-spot-proofs/prove.sh"
  printf '%s\n' '#!/usr/bin/env bash' '# Blind spot (USO 14):' \
    '#   - [B1] a form that this check of the project cannot see' \
    '# Usage:  check-own.sh' 'exit 0' > "$WORK/$1/tooling/own/check-own.sh"
}
OWN_PLANT='blind own "[B1] a form this check cannot see" "$(run it)"'
OWN_CONTROL='catch own "a violation this check does see" "$(run it)"'
dc_own dco1; printf '%s\n' '#!/usr/bin/env bash' "$OWN_PLANT" "$OWN_CONTROL" > "$WORK/dco1/tooling/own/prove.sh"
clean doccov "a project's own guard whose form is planted in a prove.sh beside it" "$(dc2 "$WORK/dco1")"
line="$("$BASH" "$DOCCOV" --root "$WORK/dco1" 2>&1 | tail -1)"
if [[ "$line" == *"1 planted (1 of them in a prove.sh beside the guard)"* ]]; then
  ok doccov "control: the closing line says how many forms are planted beside their guard"
else
  bad doccov "A PROOF BESIDE THE GUARD WAS NOT COUNTED AS ONE — the closing line was: $line"
fi
dc_own dco2; dc_harness "$WORK/dco2" own
catch doccov "a project's own guard whose form is planted nowhere"         "$(dc2 "$WORK/dco2")"
dc_own dco3; dc_harness "$WORK/dco3" own; printf '%s\n' '#!/usr/bin/env bash' "$OWN_PLANT" "$OWN_CONTROL" > "$WORK/dco3/tooling/other/prove.sh"
catch doccov "a proof that stands beside a different guard"                "$(dc2 "$WORK/dco3")"
dc_own dco4; printf '%s\n' '#!/usr/bin/env bash' 'exit 0' "$OWN_PLANT" "$OWN_CONTROL" > "$WORK/dco4/tooling/own/prove.sh"
blind doccov "[B6] a proof beside the guard that its script never reaches" "$(dc2 "$WORK/dco4")"

# A control for every guard. A blind form stays silent when its guard is
# replaced by a script that checks nothing, so a guard proven only on what it
# cannot see has not been seen to do anything. The clean case is the first of
# the project's own above, which differs from the next by its one control.
dc_own dco5; printf '%s\n' '#!/usr/bin/env bash' "$OWN_PLANT" > "$WORK/dco5/tooling/own/prove.sh"
catch doccov "a guard proven only on what it cannot see, with no control"  "$(dc2 "$WORK/dco5")"
dc_own dco6; printf '%s\n' '#!/usr/bin/env bash' 'echo "own"' "$OWN_PLANT" 'catch other "a violation another guard sees" "$(run it)"' > "$WORK/dco6/tooling/blind-spot-proofs/prove.sh"
catch doccov "a guard whose section holds a control under another guard's label" "$(dc2 "$WORK/dco6")"
# A run with findings ends by saying what it read, as a clean one does: the
# last line it prints, and one that does not say every guard has a control
# when the finding is that one has none. Until 1.15.0 a run with findings
# ended on advice, and the proofs released with 1.14.0 that read the last line
# were confirmed only on fixtures that pass.
line="$("$BASH" "$DOCCOV" --root "$WORK/dco5" 2>&1 | tail -1)"
if [[ "$line" == *"1 guard(s), 0 with a control; 1 declared form(s)"*"1 planted (1 of them in a prove.sh beside the guard)"*"not read, holding no script named"*": other"* ]]; then
  ok doccov "control: a run with findings ends by saying what it read, what it counted and what it did not read"
else
  bad doccov "A RUN WITH FINDINGS DID NOT END BY SAYING WHAT IT READ — the last line was: $line"
fi
line="$("$BASH" "$DOCCOV" --root "$WORK/dco2" 2>&1 | tail -1)"
if [[ "$line" == *"1 guard(s), each with a control; 1 declared form(s)"*"0 planted, 0 justified unprovable, 1 unaccounted"* ]]; then
  ok doccov "control: a form with no proof is counted as unaccounted on the run that reports it"
else
  bad doccov "A FORM WITH NO PROOF WAS NOT COUNTED AS UNACCOUNTED — the last line was: $line"
fi
# Two guards in one directory. The first is read and proven. The second
# declares a form with no tag and has no control of its own — the header that
# is a finding above, where it stands alone in its directory.
dc_own dco7; printf '%s\n' '#!/usr/bin/env bash' "$OWN_PLANT" "$OWN_CONTROL" > "$WORK/dco7/tooling/own/prove.sh"
printf '%s\n' '#!/usr/bin/env bash' '# Blind spot (USO 14):' \
  '#   - a blind form with no tag, which is a finding wherever it is read' \
  '# Usage:  check-zed.sh' 'exit 0' > "$WORK/dco7/tooling/own/check-zed.sh"
blind doccov "[B8] a second guard in a directory whose first is proven"    "$(dc2 "$WORK/dco7")"

# ---------------------------------------------------------------------------
# gates — the roster guard, the entry point, the hook installer
# ---------------------------------------------------------------------------
echo "gates"
GT="$WORK/gates"; mkdir -p "$GT"
# A fixture project: one guard, the three gate scripts copied in, an
# enforcement definition, and a roster that accounts for all of it. The entry
# point refuses to run from anywhere but the path its roster names, so each
# fixture carries its own copy; the copies are these files, made at run time.
gt_roster() {            # $1 = directory; the rest = roster lines
  local d="$1"; shift
  { printf '%s\n' '# Doc' '<!-- FSE START -->' 'A rule.' '<!-- FSE END -->' '' '## Gates' '' '```gates'
    printf '%s\n' "$@"
    printf '%s\n' '```'; } > "$d/FSE.md"
}
gt_ci() { printf '%s\n' 'jobs:' '  gates:' '    steps:' "$@" > "$GT/$CASE/ci/gates.yml"; }
GT_E='entry tooling/gates/run-gates.sh'
GT_X='enforced-by ci/gates.yml'
GT_S='gate all tooling/gates/check-gates.sh'
GT_1='gate all tooling/one/check-one.sh'
GT_H='off tooling/gates/install-hooks.sh this fixture mounts no hook of its own'
GT_CALL='      - run: bash tooling/gates/run-gates.sh --where ci'
gt_new()   { CASE="$1"; cp -R "$GT/${2:-base}" "$GT/$1" || fx "gates/$1"; }
gt_check() { local d="$GT/$1"; shift; ( cd "$d" && git add -A >/dev/null 2>&1; "$BASH" tooling/gates/check-gates.sh "$@" >/dev/null 2>&1 ); verdict $?; }
gt_run()   { local d="$GT/$1"; shift; ( unset CI; cd "$d" && git add -A >/dev/null 2>&1; "$BASH" tooling/gates/run-gates.sh "$@" >/dev/null 2>&1 ); verdict $?; }
gt_guard() { printf '%s\n' '#!/usr/bin/env bash' "$@" > "$GT/$CASE/tooling/one/check-one.sh"; }

mkdir -p "$GT/base/tooling/gates" "$GT/base/tooling/one" "$GT/base/ci" || fx "gates/base"
cp "$GRUN" "$GCHECK" "$GHOOKS" "$GT/base/tooling/gates/" || fx "gates/base scripts"
CASE=base; gt_guard 'exit 0'; gt_ci "$GT_CALL"
gt_roster "$GT/base" "$GT_E" "$GT_X" "$GT_S" "$GT_1" "$GT_H"
mk "$GT/base"; ci "$GT/base" base

# -- the roster guard
clean gates "a roster that accounts for every script, with its enforcement definition" "$(gt_check base)"

gt_new unlisted; mkdir -p "$GT/unlisted/tooling/two"; printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$GT/unlisted/tooling/two/check-two.sh"
catch gates "a guard under tooling/ that is on no line of the roster"       "$(gt_check unlisted)"

gt_new b1; mkdir -p "$GT/b1/scripts"; printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$GT/b1/scripts/check-three.sh"
blind gates "[B1] a check kept outside tooling/, on no line of the roster"  "$(gt_check b1)"

gt_new b2; gt_roster "$GT/b2" "$GT_E" "$GT_X" "$GT_S" 'gate all tooling/one/check-one.sh --help' "$GT_H"
blind gates "[B2] a gate whose argument makes it check nothing"             "$(gt_check b2)"

gt_new b3; printf '%s\n' 'jobs:' '  gates:' '    if: false' '    steps:' "$GT_CALL" > "$GT/b3/ci/gates.yml"
blind gates "[B3] an enforcement definition whose job is conditioned away"  "$(gt_check b3)"

gt_new b5; mkdir -p "$GT/b5/tooling/two"; printf '%s\n' '#!/usr/bin/env bash' 'exit 1' > "$GT/b5/tooling/two/check-two.sh"
gt_roster "$GT/b5" "$GT_E" "$GT_X" "$GT_S" "$GT_1" 'gate all tooling/two/check-two.sh' "$GT_H"; ci "$GT/b5" "two guards"
( cd "$GT/b5" && git rm -q tooling/two/check-two.sh ) || fx "gates/b5"
gt_roster "$GT/b5" "$GT_E" "$GT_X" "$GT_S" "$GT_1" "$GT_H"
blind gates "[B5] a guard removed in the same change as its roster line"    "$(gt_check b5)"

gt_new b6; gt_roster "$GT/b6" "$GT_E" "$GT_X" "$GT_S" 'off tooling/one/check-one.sh it was in the way that afternoon' "$GT_H"
blind gates "[B6] a guard switched off with a sentence that is not a reason" "$(gt_check b6)"

gt_new b7; gt_guard '# check-one — fails when the invariant is broken' 'exit 0'
blind gates "[B7] a rostered guard whose body was replaced by exit 0"       "$(gt_check b7)"

gt_new noroster; printf '%s\n' '# Doc' '<!-- FSE START -->' 'A rule.' '<!-- FSE END -->' 'No gates section.' > "$GT/noroster/FSE.md"
catch gates "a project with no roster at all"                               "$(gt_check noroster)"

gt_new inblock; printf '%s\n' '# Doc' '<!-- FSE START -->' '```gates' "$GT_E" "$GT_X" "$GT_S" "$GT_1" "$GT_H" '```' '<!-- FSE END -->' 'project text' > "$GT/inblock/FSE.md"
catch gates "a roster written inside the methodology block, where it is documentation" "$(gt_check inblock)"

gt_new tworosters; gt_roster "$GT/tworosters" "$GT_E" "$GT_X" "$GT_S" "$GT_1" "$GT_H"
printf '%s\n' '' '```gates' "$GT_E" '```' >> "$GT/tworosters/FSE.md"
catch gates "two rosters in one project"                                    "$(gt_check tworosters)"

gt_new openfence; printf '%s\n' '# Doc' '<!-- FSE START -->' 'A rule.' '<!-- FSE END -->' '```gates' "$GT_E" "$GT_X" "$GT_S" "$GT_1" "$GT_H" > "$GT/openfence/FSE.md"
catch gates "a roster whose fence is never closed"                          "$(gt_check openfence)"

gt_new noenf; gt_roster "$GT/noenf" "$GT_E" "$GT_S" "$GT_1" "$GT_H"
catch gates "no enforcement point named, and its absence not stated"        "$(gt_check noenf)"

gt_new none; gt_roster "$GT/none" "$GT_E" 'enforced-by none: this fixture has no build server to run anything on' "$GT_S" "$GT_1" "$GT_H"
clean gates "an enforcement point declared absent, with the reason"         "$(gt_check none)"
if ( cd "$GT/none" && "$BASH" tooling/gates/check-gates.sh 2>&1 ) | grep -q 'NOT INDEPENDENTLY ENFORCED'; then
  ok gates "control: a declared absence is announced on every run"
else bad gates "A DECLARED ABSENCE PASSED WITHOUT SAYING SO"; fi

gt_new nonebare; gt_roster "$GT/nonebare" "$GT_E" 'enforced-by none:' "$GT_S" "$GT_1" "$GT_H"
catch gates "an enforcement point declared absent with no reason"           "$(gt_check nonebare)"

gt_new slot; gt_roster "$GT/slot" "$GT_E" 'enforced-by [the file that defines the independent run]' "$GT_S" "$GT_1" "$GT_H"
catch gates "a roster line still holding a template slot"                   "$(gt_check slot)"

gt_new chain; gt_roster "$GT/chain" "$GT_E" "$GT_X" "$GT_S" 'gate all tooling/one/check-one.sh || true' "$GT_H"
catch gates "a gate line that tries to discard its own result"              "$(gt_check chain)"

gt_new outarg; gt_roster "$GT/outarg" "$GT_E" "$GT_X" "$GT_S" 'gate all tooling/one/check-one.sh --root ../elsewhere' "$GT_H"
catch gates "a gate argument that points outside the root"                  "$(gt_check outarg)"

gt_new both; gt_roster "$GT/both" "$GT_E" "$GT_X" "$GT_S" "$GT_1" 'off tooling/one/check-one.sh it is run above and switched off here' "$GT_H"
catch gates "a script both run and switched off"                            "$(gt_check both)"

gt_new offbare; gt_roster "$GT/offbare" "$GT_E" "$GT_X" "$GT_S" 'off tooling/one/check-one.sh' "$GT_H"
catch gates "a guard switched off with no reason"                           "$(gt_check offbare)"

gt_new sessiononly; gt_roster "$GT/sessiononly" "$GT_E" "$GT_X" 'gate session tooling/gates/check-gates.sh' 'gate session tooling/one/check-one.sh' "$GT_H"
catch gates "a roster with nothing on the enforcement side"                 "$(gt_check sessiononly)"

gt_new gone; gt_roster "$GT/gone" "$GT_E" "$GT_X" "$GT_S" "$GT_1" 'gate all tooling/gone/check-gone.sh' "$GT_H"
catch gates "a roster line for a script that is not there"                  "$(gt_check gone)"

gt_new wrapped; gt_ci '      - run: bash tooling/gates/run-gates.sh --where ci || true'
catch gates "an enforcement definition that wraps the call so it cannot fail" "$(gt_check wrapped)"

gt_new multi; gt_ci '      - run: |' '          bash tooling/gates/run-gates.sh --where ci' '          exit 0'
catch gates "an enforcement definition that calls the entry point inside a longer script" "$(gt_check multi)"

gt_new coe; gt_ci "$GT_CALL" '        continue-on-error: true'
catch gates "an enforcement definition that is allowed to fail"             "$(gt_check coe)"

gt_new nocall; gt_ci '      - run: echo gates'
catch gates "an enforcement definition that never calls the entry point"    "$(gt_check nocall)"

mkdir -p "$GT/norepo/tooling/gates" && cp "$GCHECK" "$GT/norepo/tooling/gates/" && cp "$GT/base/FSE.md" "$GT/norepo/FSE.md" || fx "gates/norepo"
refuses gates "a roster outside any git repository"                        "$( "$BASH" "$GCHECK" --root "$GT/norepo" >/dev/null 2>&1; verdict $? )"

gt_new nofse; ( cd "$GT/nofse" && git rm -q FSE.md ) || fx "gates/nofse"
refuses gates "a project with no FSE.md to read a roster from"             "$(gt_check nofse)"

# -- the roster a project publishes for others
gt_new tpl; mkdir -p "$GT/tpl/templates/ci" && cp "$GT/tpl/ci/gates.yml" "$GT/tpl/templates/ci/gates.yml" || fx "gates/tpl"
gt_roster "$GT/tpl/templates" "$GT_E" 'enforced-by [the file that defines the independent run]' "$GT_S" 'gate all tooling/one/check-one.sh --since [the commit adopted at]' "$GT_H"
clean gates "a published roster that accounts for every script, with slots where the adopter decides" "$(gt_check tpl --template templates/FSE.md --definition templates/ci/gates.yml)"
refuses gates "a published roster asked to be emitted for running"         "$(gt_check tpl --template templates/FSE.md --emit)"

gt_new tplmiss tpl; gt_roster "$GT/tplmiss/templates" "$GT_E" 'enforced-by [the file that defines the independent run]' "$GT_S" "$GT_H"
catch gates "a published roster that leaves a shipped guard out"            "$(gt_check tplmiss --template templates/FSE.md)"

gt_new tplslot tpl; gt_roster "$GT/tplslot/templates" "$GT_E" 'enforced-by [the file that defines the independent run]' "$GT_S" "$GT_1" 'off tooling/gates/install-hooks.sh [why this project mounts no hook]'
catch gates "a published roster with a slot where no decision belongs"      "$(gt_check tplslot --template templates/FSE.md)"

gt_new tpldef tpl; printf '%s\n' '# a later edit' >> "$GT/tpldef/templates/ci/gates.yml"
catch gates "a published enforcement definition that is not the one this project runs" "$(gt_check tpldef --template templates/FSE.md --definition templates/ci/gates.yml)"

# -- the entry point
clean gates "the entry point over a roster that passes"                     "$(gt_run base)"

gt_new fail; gt_guard 'exit 1'
catch gates "the entry point when a gate finds something"                   "$(gt_run fail)"

gt_new broke; gt_guard 'exit 3'
refuses gates "the entry point when a gate could not run"                  "$(gt_run broke)"

# An unvalidated roster is not run: the gate would leave a marker if started.
gt_new unval; gt_guard 'echo ran > "$(dirname "$0")/../../marker"' 'exit 0'
mkdir -p "$GT/unval/tooling/two"; printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$GT/unval/tooling/two/check-two.sh"
v="$(gt_run unval)"
if [[ "$v" == "fired" && ! -e "$GT/unval/marker" ]]; then ok gates "control: a roster that does not validate is not run — no gate was started"
else bad gates "AN UNVALIDATED ROSTER WAS RUN (observed: $v, marker $( [[ -e "$GT/unval/marker" ]] && echo present || echo absent ))"; fi

# Every gate runs, even after one has failed: one run shows all of them.
gt_new allrun; gt_guard 'exit 1'
mkdir -p "$GT/allrun/tooling/two"; printf '%s\n' '#!/usr/bin/env bash' 'echo ran > "$(dirname "$0")/../../marker"' 'exit 0' > "$GT/allrun/tooling/two/check-two.sh"
gt_roster "$GT/allrun" "$GT_E" "$GT_X" "$GT_S" "$GT_1" 'gate all tooling/two/check-two.sh' "$GT_H"
v="$(gt_run allrun)"
if [[ "$v" == "fired" && -e "$GT/allrun/marker" ]]; then ok gates "control: a failing gate does not stop the gates after it"
else bad gates "THE RUN STOPPED AT THE FIRST FAILURE (observed: $v)"; fi

gt_new sides; gt_guard 'exit 1'; gt_roster "$GT/sides" "$GT_E" "$GT_X" "$GT_S" 'gate session tooling/one/check-one.sh' "$GT_H"
clean gates "a session-side gate is not run on the enforcement side"        "$(gt_run sides --where ci)"
catch gates "the same gate, run on the session side"                        "$(gt_run sides --where session)"
clean gates "the side is the enforcement side where the environment says CI" "$( ( cd "$GT/sides" && git add -A >/dev/null 2>&1; CI=true "$BASH" tooling/gates/run-gates.sh >/dev/null 2>&1 ); verdict $? )"

gt_new deep; ci "$GT/deep" "a second commit"
git clone -q --depth 1 --no-local "$GT/deep" "$GT/shallow" >/dev/null 2>&1 || fx "gates/shallow"
[[ -f "$GT/shallow/.git/shallow" ]] || fx "gates/shallow is not shallow"
refuses gates "the entry point in a shallow clone"                         "$(gt_run shallow)"

gt_new copy; mkdir -p "$GT/copy/other" && cp "$GT/copy/tooling/gates/run-gates.sh" "$GT/copy/tooling/gates/check-gates.sh" "$GT/copy/other/" || fx "gates/copy"
refuses gates "a copy of the entry point that the roster does not name"    "$( ( unset CI; cd "$GT/copy" && git add -A >/dev/null 2>&1; "$BASH" other/run-gates.sh >/dev/null 2>&1 ); verdict $? )"

# -- the locale
# The entry point sets the C locale for its own reading, and starts each gate
# under the locale it was itself given: a guard carried under tooling/ sets its
# own, and a project's own check on the roster may need the one it has. The
# gate here writes down the LC_ALL it was started with.
gt_new loc; gt_guard 'printf "%s\n" "${LC_ALL-(not set)}" > "$(dirname "$0")/../../started-under"' 'exit 0'
gt_under() {             # $1 = the LC_ALL to give the entry point, or - for none
  rm -f "$GT/loc/started-under" "$GT/loc.out"
  ( unset CI; cd "$GT/loc" && git add -A >/dev/null 2>&1
    if [[ "$1" == "-" ]]; then unset LC_ALL; else export LC_ALL="$1"; fi
    "$BASH" tooling/gates/run-gates.sh > "$GT/loc.out" 2>&1 )
  cat "$GT/loc/started-under" 2>/dev/null
}
got="$(gt_under "${UTF8[0]}")"
if [[ "$got" == "${UTF8[0]}" ]] && grep -qF "started under LC_ALL=${UTF8[0]} " "$GT/loc.out"; then
  ok gates "control: a gate is started under the locale the entry point was given, and the run says which"
else
  bad gates "A GATE WAS NOT STARTED UNDER THE LOCALE GIVEN, OR THE RUN DID NOT SAY — given ${UTF8[0]}, the gate saw: ${got:-nothing, it left no word}"
fi
got="$(gt_under -)"
if [[ "$got" == "(not set)" ]] && grep -qF "started under LC_ALL=(not set) " "$GT/loc.out"; then
  ok gates "control: a gate is started with no locale where the entry point was given none"
else
  bad gates "A GATE WAS GIVEN A LOCALE THE ENTRY POINT WAS NOT — given none, the gate saw: ${got:-nothing, it left no word}"
fi

# Every guard this harness proves, and the harness, sets the C locale on the
# line after `set -u`: before it reads anything, and in the one place a reader
# looks for it. The proofs above that name a locale hold a guard to its answer
# on the fixtures they have; this holds every guard to the line itself, which
# is what covers the readings no fixture was written for.
sets_locale() {          # $1 = a script: the line after its first `set -u` is the export
  awk 'seen == 0 && /^set -[A-Za-z]*u[A-Za-z]*([[:space:]]|$)/ { seen = NR; next }
       seen && NR == seen + 1 { good = ($0 == "export LC_ALL=C"); exit }
       END { exit (good ? 0 : 1) }' "$1"
}
without=""
for g in "${GUARDS[@]}" "$SELF"; do
  rel="${g#"$ROOT"/}"
  sets_locale "$g" || without="$without $rel"
done
if [[ -z "$without" ]]; then
  ok gates "clean: each of the ${#GUARDS[@]} guards proven here, and this harness, sets the C locale on the line after set -u"
else
  bad gates "A GUARD READS UNDER WHATEVER LOCALE IT IS STARTED IN — no 'export LC_ALL=C' on the line after 'set -u' in:$without"
fi
printf '%s\n' '#!/usr/bin/env bash' 'set -u' 'ROOT="$(pwd)"' 'export LC_ALL=C' > "$GT/late.sh"
if sets_locale "$GT/late.sh"; then bad gates "A SCRIPT THAT SETS ITS LOCALE LATE WAS TAKEN FOR ONE THAT SETS IT FIRST — the proof above tells nothing apart"
else ok gates "control: a script that sets its locale anywhere but the line after set -u is told apart"; fi

# No guard this harness proves, and not the harness, asks whether a string is
# blank by removing its whitespace and testing what is left. Under bash 3.2,
# which macOS ships and the guards are written for, that substitution ran for
# five minutes on a methodology block, in two guards, on the first enforcement
# run there was: every gate passed and the job was cancelled at its ceiling.
# The question is asked by looking for one character that is not whitespace.
# This is a proof of how the question is written. It is not a proof of what a
# guard costs: no fixture here is large enough to show that, and a substitution
# of another kind through a long string is not looked for.
# It reads for a class of whitespace, and for the space written alone: 1.15.1
# had added three places that took the space out of a line's worth, in the
# doctor and the rehearsal, and a proof that read only for a class passed them.
strips_blank() {         # $1 = a script: it removes whitespace from a whole string, a class of it or the space itself
  grep -Eq '\$\{[A-Za-z_][A-Za-z0-9_]*//( |\[(\[:(space|blank):\]|\$'"'"'|[ \\]))' "$1"
}
with=""
for g in "${GUARDS[@]}" "$SELF"; do
  rel="${g#"$ROOT"/}"
  strips_blank "$g" && with="$with $rel"
done
if [[ -z "$with" ]]; then
  ok gates "clean: none of the ${#GUARDS[@]} guards proven here, nor this harness, removes the whitespace from a string to ask whether it is blank"
else
  bad gates "A GUARD REMOVES THE WHITESPACE FROM A STRING TO ASK WHETHER IT IS BLANK — minutes on a methodology block under bash 3.2. Look for a character that is not whitespace instead, in:$with"
fi
printf '%s\n' '#!/usr/bin/env bash' 'set -u' 'export LC_ALL=C' 'x="$(cat)"' > "$GT/strip.sh"
printf '%s%s\n' '[[ -z "${x/' '/[[:space:]]/}" ]] && exit 0' >> "$GT/strip.sh"
printf '%s%s\n' '[[ -z "${x/' '/[[:blank:]]/}" ]] && exit 0' > "$GT/strip2.sh"
printf '%s%s\n' '[[ -z "${x/' "/[\$' \\t']/}\" ]] && exit 0" > "$GT/strip3.sh"
printf '%s\n' '[[ "$x" != *[![:space:]]* ]] && exit 0' 'y="${x//./\\.}"' > "$GT/asks.sh"
if strips_blank "$GT/strip.sh" && strips_blank "$GT/strip2.sh" && strips_blank "$GT/strip3.sh" && ! strips_blank "$GT/asks.sh"; then
  ok gates "control: a script that removes the whitespace is told apart, in each of three spellings, and one that looks for a character is not"
else
  bad gates "THE PROOF ABOVE TELLS NOTHING APART — a script that removes a string's whitespace was not seen, or one that does not was"
fi
printf '%s%s\n' '[[ -z "${x/' '/ /}" ]] && exit 0' > "$GT/strip4.sh"
printf '%s\n' 'NOT_SPACE_RE="[^ ]"' '[[ "$x" =~ $NOT_SPACE_RE ]] || exit 0' 'y="${x/ /}"' 'z="${x//a b/}"' > "$GT/asks2.sh"
if strips_blank "$GT/strip4.sh" && ! strips_blank "$GT/asks2.sh"; then
  ok gates "control: a script that takes the space itself out of a string is told apart, and one that looks for a character that is not a space is not"
else
  bad gates "THE PROOF OF SPELLING DOES NOT SEE THE SPACE WRITTEN ALONE — a script that takes the spaces out of a string was not seen, or one that does not was"
fi

# -- the hook
gt_hook() { local d="$GT/$1"; shift; ( cd "$d" && "$BASH" tooling/gates/install-hooks.sh "$@" >/dev/null 2>&1 ); verdict $?; }
gt_push() { ( unset CI; cd "$GT/$1" && printf '%s\n' "$2" | "$(git rev-parse --git-path hooks)/pre-push" origin url-not-used >/dev/null 2>&1 ); verdict $?; }
gt_new hookbase; mkdir -p "$GT/hookbase/tooling/secret-scan" && cp "$HOOK" "$GT/hookbase/tooling/secret-scan/pre-push.sh" || fx "gates/hookbase"
gt_roster "$GT/hookbase" "$GT_E" "$GT_X" "$GT_S" "$GT_1" 'gate all tooling/secret-scan/pre-push.sh --tracked' 'gate session tooling/gates/install-hooks.sh --check'
ci "$GT/hookbase" "with the scanner"

gt_new hook hookbase
catch gates "a clone with no pre-push hook mounted"                         "$(gt_hook hook --check)"
catch gates "the entry point, session side, where the hook is not mounted"  "$(gt_run hook)"
clean gates "mounting the hook"                                             "$(gt_hook hook)"
clean gates "the hook as mounted"                                           "$(gt_hook hook --check)"
clean gates "the entry point, session side, with the hook mounted"          "$(gt_run hook)"
HK_BASE="$(at "$GT/hook")"
clean gates "the mounted hook, given a push with nothing in it to find"     "$(gt_push hook "refs/heads/main $HK_BASE refs/heads/main $ZERO")"
printf '%s\n' "$SECRET" > "$GT/hook/cfg.txt"; ci "$GT/hook" "adds a value"
( cd "$GT/hook" && git rm -q cfg.txt ) || fx "gates/hook"; ci "$GT/hook" "removes it"
catch gates "the mounted hook, given a push that added a secret and removed it again" "$(gt_push hook "refs/heads/main $(at "$GT/hook") refs/heads/main $HK_BASE")"
printf '%s\n' '# edited after mounting' >> "$GT/hook/.git/hooks/pre-push"
catch gates "a mounted hook that was edited afterwards"                     "$(gt_hook hook --check)"
clean gates "mounting again over this script's own hook"                    "$(gt_hook hook)"
( cd "$GT/hook" && git config core.hooksPath "$GT/hook/elsewhere" ) || fx "gates/hook hooksPath"
catch gates "the hooks path pointed somewhere else after mounting"          "$(gt_hook hook --check)"

gt_new foreign hookbase; printf '%s\n' '#!/bin/sh' 'exit 0' > "$GT/foreign/.git/hooks/pre-push"
catch gates "a pre-push hook that somebody else wrote"                      "$(gt_hook foreign --check)"
catch gates "mounting, where a hook this script did not write is in place"  "$(gt_hook foreign)"
if [[ "$(cat "$GT/foreign/.git/hooks/pre-push")" == $'#!/bin/sh\nexit 0' ]]; then ok gates "control: the other hook was left exactly as it was"
else bad gates "A HOOK THIS SCRIPT DID NOT WRITE WAS OVERWRITTEN"; fi

# ---------------------------------------------------------------------------
# doc-paths
# ---------------------------------------------------------------------------
echo "doc-paths"
DP="$WORK/docpaths"; mkdir -p "$DP"
# A fixture project: two top-level directories, a guide, and a readme whose
# one link and one code-span path both resolve.
dp_new()  { CASE="$1"; cp -R "$DP/${2:-base}" "$DP/$1" || fx "doc-paths/$1"; }
dp_add()  { printf '%s\n' "$@" >> "$DP/$CASE/README.md"; }
dp_run()  { local d="$DP/$1"; shift; ( cd "$d" && git add -A >/dev/null 2>&1; "$BASH" "$DOCPATHS" --root "$d" "$@" >/dev/null 2>&1 ); verdict $?; }
dp_asis() { local d="$DP/$1"; shift; ( cd "$d" && "$BASH" "$DOCPATHS" --root "$d" "$@" >/dev/null 2>&1 ); verdict $?; }
mkdir -p "$DP/base/docs" "$DP/base/src" || fx "doc-paths/base"
printf 'x\n' > "$DP/base/src/app.txt"
printf '%s\n' '# Guide' '' 'Back to [the readme](../README.md).' > "$DP/base/docs/guide.md"
printf '%s\n' '# Readme' '' 'See [the guide](docs/guide.md) and `src/app.txt`.' '' > "$DP/base/README.md"
printf '%s\n' 'src/local.cfg' > "$DP/base/.gitignore"
mk "$DP/base"; ci "$DP/base" base

clean docs "a link and a code-span path that both resolve"                  "$(dp_run base)"

dp_new spell; dp_add 'A [fragment](docs/guide.md#part), a [titled link](docs/guide.md "the guide"), an [angle link](<docs/guide.md>),' \
  'a [directory](docs/), a [rooted link](/docs/guide.md), an image ![x](src/app.txt), and a `src/app.txt:12` with a line number.' \
  '' '[ref]: docs/guide.md'
clean docs "the other spellings of a link and a path that resolve"          "$(dp_run spell)"

dp_new ignored; dp_add 'Local settings live in `src/local.cfg`.'
clean docs "a code-span path the repository deliberately ignores"           "$(dp_run ignored)"

dp_new c1; dp_add 'See [the manual](docs/manual.md).'
catch docs "a link to a file that is not there"                             "$(dp_run c1)"

dp_new c2; dp_add 'The entry point is `src/main.txt`.'
catch docs "a code-span path under a top-level directory that is not there" "$(dp_run c2)"

dp_new c3; dp_add 'See [the neighbour](../neighbour/README.md).'
catch docs "a link that climbs out of the repository"                       "$(dp_run c3)"

dp_new c4; dp_add 'See [the guide](docs/Guide.md).'
catch docs "a link whose capitals differ from the tracked name"             "$(dp_run c4)"

dp_new c5; dp_add 'See [the local settings](src/local.cfg).'
catch docs "a link to a path the repository ignores — a reader does not have it" "$(dp_run c5)"

dp_new c6; printf 'draft\n' > "$DP/c6/docs/draft.md"; printf '%s\n' 'See [the draft](docs/draft.md).' >> "$DP/c6/README.md"
( cd "$DP/c6" && git add README.md ) || fx "doc-paths/c6"
catch docs "a link to a file that exists here and was never added"          "$(dp_asis c6)"

dp_new c7; dp_add 'An [empty link]().'
catch docs "a link with no target"                                          "$(dp_run c7)"

dp_new c8; dp_add '' '[manual]: docs/manual.md'
catch docs "a link definition that points at nothing"                       "$(dp_run c8)"

dp_new c9; dp_add '```' 'an example that never ends'
catch docs "a code fence that is never closed"                              "$(dp_run c9)"

catch docs "a --record that names nothing tracked"                          "$(dp_run base --record docs/history.md)"
catch docs "a --carried that names nothing tracked"                         "$(dp_run base --carried vendor/)"

dp_new c10; dp_add '<!-- FSE START -->' 'A block that is opened and never closed.'
catch docs "a methodology block that is never closed"                       "$(dp_run c10)"

dp_new b1; dp_add 'The entry point is src/main.txt, as the table says.' '' '| file |' '|------|' '| src/main.txt |'
blind docs "[B1] a path written as running text or in a table cell"         "$(dp_run b1)"

dp_new b2; dp_add 'Reports land in `src/report-*.txt`, one per `src/<module>/index.txt`.'
blind docs "[B2] a code-span path holding a pattern or a placeholder"       "$(dp_run b2)"

dp_new b3; dp_add 'Open `main.txt`, or `lib/main.txt`, or `guide.md`.'
blind docs "[B3] a code-span path that does not begin at a top-level directory" "$(dp_run b3)"

dp_new b4; dp_add 'See [that section](docs/guide.md#no-such-heading) and [this one](#nowhere).'
blind docs "[B4] a fragment that names no heading"                          "$(dp_run b4)"

dp_new b5; dp_add 'See [the site](https://no-such-host.invalid/nothing).'
blind docs "[B5] a URL on a host that does not exist"                       "$(dp_run b5)"

dp_new b6; dp_add '```' 'See [the manual](docs/manual.md) and `src/main.txt`.' '```'
blind docs "[B6] a broken link inside a code fence"                         "$(dp_run b6)"

dp_new b7; printf '%s\n' '# Changelog' '' 'Removed `src/main.txt`.' > "$DP/b7/CHANGELOG.md"
blind docs "[B7] a code-span path in a document named as a record"          "$(dp_run b7 --record CHANGELOG.md)"
catch docs "the same document, not named as a record"                       "$(dp_run b7)"
printf '%s\n' 'See [the manual](docs/manual.md).' >> "$DP/b7/CHANGELOG.md"
catch docs "a broken link in a record — a link is read wherever it sits"    "$(dp_run b7 --record CHANGELOG.md)"

dp_new b8; printf '%s\n' 'See [the manual](docs/manual.md) and `src/main.txt`.' > "$DP/b8/NOTES.txt"
blind docs "[B8] a broken link in a document not named *.md"                "$(dp_run b8)"

dp_new b9; dp_add 'See <a href="docs/manual.md">the manual</a>.'
blind docs "[B9] a broken link written as HTML"                             "$(dp_run b9)"

dp_new b10; dp_add 'The licence is [here](src/app.txt).'
blind docs "[B10] a link that resolves, to the wrong file"                  "$(dp_run b10)"

# A document brought in from another tree: it names a path of the tree it came
# from, which here would be a path under one of this project's own directories.
dp_new b11; mkdir -p "$DP/b11/vendor/kit"; printf '%s\n' '# Kit' '' 'Its example reads `src/../lib/x` and `src/main.txt`.' > "$DP/b11/vendor/kit/README.md"
blind docs "[B11] a code-span path in a document named as carried"          "$(dp_run b11 --carried vendor/)"
catch docs "the same document, not named as carried"                        "$(dp_run b11)"
printf '%s\n' 'See [the manual](manual.md).' >> "$DP/b11/vendor/kit/README.md"
catch docs "a broken link in a carried document — a link is read wherever it sits" "$(dp_run b11 --carried vendor/)"

dp_new b12; dp_add '<!-- FSE START -->' 'Reports are filed under `src/archive/YYYY-MM/`.' '<!-- FSE END -->'
blind docs "[B12] a code-span path inside the methodology block"            "$(dp_run b12)"
dp_new b12c; dp_add '<!-- FSE START -->' 'The block.' '<!-- FSE END -->' 'Reports are filed under `src/archive/YYYY-MM/`.'
catch docs "the same path, written after the block has closed"              "$(dp_run b12c)"
dp_new b12l; dp_add '<!-- FSE START -->' 'See [the manual](docs/manual.md).' '<!-- FSE END -->'
catch docs "a broken link inside the methodology block"                     "$(dp_run b12l)"

mkdir -p "$DP/nodocs/src"; printf 'x\n' > "$DP/nodocs/src/app.txt"; mk "$DP/nodocs"; ci "$DP/nodocs" base
refuses docs "a repository that tracks no Markdown document"               "$(dp_run nodocs)"
mk "$DP/empty"
refuses docs "a repository that tracks nothing"                            "$(dp_asis empty)"
mkdir -p "$DP/norepo"; printf '# Readme\n' > "$DP/norepo/README.md"
refuses docs "a directory that is not a git repository"                    "$(dp_asis norepo)"
refuses docs "a --record that is not a repository path"                    "$(dp_asis base --record '../elsewhere and more')"
refuses docs "a --carried that is not a repository path"                   "$(dp_asis base --carried '../elsewhere and more')"

# ---------------------------------------------------------------------------
# version-event
# ---------------------------------------------------------------------------
echo "version-event"
VE="$WORK/verevent"; mkdir -p "$VE"
# A fixture project released as v1.0.0: a methodology block, VERSION, one
# mirror, and a changelog with its link definition.
ve_new() { CASE="$1"; cp -R "$VE/${2:-base}" "$VE/$1" || fx "version-event/$1"; }
ve_run() { local d="$VE/$1"; shift; ( cd "$d" && "$BASH" "$VEREVENT" --root "$d" --mirror README.md --changelog CHANGELOG.md "$@" >/dev/null 2>&1 ); verdict $?; }
ve_block()  { printf '%s\n' '# Doc' '<!-- FSE START -->' "1. $1" '<!-- FSE END -->' "${2:-project text}" > "$VE/$CASE/FSE.md"; }
ve_readme() { printf '%s\n' '# Readme' '' "**FSE methodology version: $1**" > "$VE/$CASE/README.md"; }
ve_log()    {            # $1 = newest version, $2 = its definition's target (default: the right one)
  { printf '%s\n' '# Changelog' ''
    [[ "$1" == "1.0.0" ]] || printf '%s\n' "## [$1] — 2026-02-01" '' '- second' ''
    printf '%s\n' '## [1.0.0] — 2026-01-01' '' '- first' ''
    [[ "$1" == "1.0.0" ]] || printf '%s\n' "[$1]: ${2:-https://example.invalid/releases/tag/v$1}"
    printf '%s\n' '[1.0.0]: https://example.invalid/releases/tag/v1.0.0'; } > "$VE/$CASE/CHANGELOG.md"
}
ve_bump()   { printf '%s\n' "$1" > "$VE/$CASE/VERSION"; ve_readme "$1"; ve_log "$1"; }
mkdir -p "$VE/base/templates" || fx "version-event/base"
CASE=base; ve_block 'A rule.'; cp "$VE/base/FSE.md" "$VE/base/templates/FSE.md"
printf '1.0.0\n' > "$VE/base/VERSION"; ve_readme 1.0.0; ve_log 1.0.0
mk "$VE/base"; ci "$VE/base" "release 1.0.0"
( cd "$VE/base" && git tag -a v1.0.0 -m v1.0.0 ) || fx "version-event/base tag"

clean ver "a release, exactly as it was tagged"                             "$(ve_run base)"

ve_new later; printf 'note\n' > "$VE/later/NOTES.txt"; ci "$VE/later" "work that leaves the block alone"
clean ver "work after a release that leaves the block alone, with no bump"  "$(ve_run later)"

ve_new c1; ve_block 'A different rule.'
catch ver "a block change with no version bump"                             "$(ve_run c1)"

ve_new good; ve_block 'A different rule.'; ve_bump 1.1.0
clean ver "a block change with the version, the mirror and the changelog moved" "$(ve_run good)"

ve_new c2 good; ve_readme 1.0.0
catch ver "a mirror left on the old version"                                "$(ve_run c2)"

ve_new c3 good; ve_log 1.0.0
catch ver "a version the changelog has no entry for"                        "$(ve_run c3)"

ve_new c4 good; sedi '/^\[1\.1\.0\]:/d' "$VE/c4/CHANGELOG.md"
catch ver "a changelog heading with no link definition"                     "$(ve_run c4)"

ve_new c5 good; ve_log 1.1.0 'https://example.invalid/releases/tag/v1.0.0'
catch ver "a link definition that points at a different release"            "$(ve_run c5)"

# Read without the changelog, so that the one thing wrong is the one named.
ve_new c6; printf '0.9.0\n' > "$VE/c6/VERSION"; ve_readme 0.9.0
catch ver "a version behind the last release"                               "$( ( cd "$VE/c6" && "$BASH" "$VEREVENT" --root "$VE/c6" --mirror README.md >/dev/null 2>&1 ); verdict $? )"

ve_new c7; printf '1.0\n' > "$VE/c7/VERSION"
catch ver "a VERSION that is not X.Y.Z"                                     "$(ve_run c7)"

ve_new c8; printf '%s\n' '# Readme' '' 'No version is stated here.' > "$VE/c8/README.md"
catch ver "a named mirror that states no version"                           "$(ve_run c8)"

ve_new c9; printf 'note\n' > "$VE/c9/NOTES.txt"; ci "$VE/c9" "a later commit"
( cd "$VE/c9" && git tag -a v1.1.0 -m v1.1.0 ) || fx "version-event/c9 tag"
catch ver "a release tag on a commit that carries a different number"       "$(ve_run c9)"

ve_new c10 good
{ printf '%s\n' '# Changelog' '' '## [1.1.0] — 2026-02-01' '' '## [1.0.0] — 2026-01-01' '' '## [1.0.5] — 2026-01-15' ''
  printf '%s\n' '[1.1.0]: https://example.invalid/v1.1.0' '[1.0.0]: https://example.invalid/v1.0.0' '[1.0.5]: https://example.invalid/v1.0.5'; } > "$VE/c10/CHANGELOG.md"
catch ver "changelog entries out of order"                                  "$(ve_run c10)"

ve_new c11 good; printf '%s\n' '[0.9.0]: https://example.invalid/releases/tag/v0.9.0' >> "$VE/c11/CHANGELOG.md"
catch ver "a link definition for a release the changelog has no entry for"  "$(ve_run c11)"

ve_new b1; printf '%s\n' '' 'As of 0.5.0 this project works differently.' >> "$VE/b1/README.md"
printf '%s\n' '# Notes' '' '- **FSE Version:** 0.5.0' > "$VE/b1/NOTES.md"
blind ver "[B1] a stale number in a sentence, and a stale field in a file nobody named" "$(ve_run b1)"
catch ver "the same stale field, once its file is named as a mirror"        "$(ve_run b1 --mirror NOTES.md)"

ve_new b2; ve_block 'Everything an adopter relied on is withdrawn.'; ve_bump 1.0.1
blind ver "[B2] a breaking change to the block, shipped as a patch"         "$(ve_run b2)"

ve_new b3; ve_block 'A rule.' 'project text, rewritten to change what the methodology means here'
blind ver "[B3] a change outside the FSE START/END markers, with no bump"   "$(ve_run b3)"

ve_new b4; ve_block 'A different rule.'; ci "$VE/b4" "changes the block, no bump"
( cd "$VE/b4" && git tag -f -a v1.0.0 -m "moved" >/dev/null 2>&1 ) || fx "version-event/b4 tag"
blind ver "[B4] a block change hidden by re-pointing the release tag"       "$(ve_run b4)"

ve_new b5; ve_block 'A different rule.'; ve_bump 1.1.0
{ printf '%s\n' '# Changelog' '' '## [1.1.0] — 2026-02-01' '' '## [1.0.0] — 2026-01-01' '' '- first' ''
  printf '%s\n' '[1.1.0]: https://example.invalid/releases/tag/v1.1.0' '[1.0.0]: https://example.invalid/releases/tag/v1.0.0'; } > "$VE/b5/CHANGELOG.md"
blind ver "[B5] a changelog entry with the right number and nothing under it" "$(ve_run b5)"

ve_new b6 good; ve_log 1.1.0 'https://no-such-host.invalid/v1.1.0'
blind ver "[B6] a link definition that ends in its tag and leads nowhere"   "$(ve_run b6)"

ve_new b7; CASE=b7/templates; ve_block 'The template says something else.'
blind ver "[B7] a change to the template's copy of the block alone"         "$(ve_run b7)"

mkdir -p "$VE/notags" && cp "$VE/base/FSE.md" "$VE/base/VERSION" "$VE/base/README.md" "$VE/base/CHANGELOG.md" "$VE/notags/" || fx "version-event/notags"
mk "$VE/notags"; ci "$VE/notags" "never released"
refuses ver "a history that reaches no release tag"                        "$(ve_run notags)"

ve_new deep; printf 'note\n' > "$VE/deep/NOTES.txt"; ci "$VE/deep" "a later commit"
git clone -q --depth 1 --no-local "$VE/deep" "$VE/shallow" >/dev/null 2>&1 || fx "version-event/shallow"
[[ -f "$VE/shallow/.git/shallow" ]] || fx "version-event/shallow is not shallow"
refuses ver "a shallow clone"                                              "$(ve_run shallow)"

ve_new r1; ( cd "$VE/r1" && git rm -q VERSION ) || fx "version-event/r1"
refuses ver "a project with no VERSION to read"                            "$(ve_run r1)"

refuses ver "a mirror that is named and cannot be read"                    "$(ve_run base --mirror NO-SUCH-FILE.md)"

ve_new r2; printf '%s\n' '# Doc' 'no markers here' > "$VE/r2/FSE.md"
refuses ver "an FSE.md that holds no methodology block"                    "$(ve_run r2)"

mkdir -p "$VE/norepo" && cp "$VE/base/FSE.md" "$VE/base/VERSION" "$VE/base/README.md" "$VE/base/CHANGELOG.md" "$VE/norepo/" || fx "version-event/norepo"
refuses ver "a directory that is not a git repository"                     "$(ve_run norepo)"

# ---------------------------------------------------------------------------
# adoption-rehearsal
# ---------------------------------------------------------------------------
echo "adoption-rehearsal"
AR="$WORK/adopt"; mkdir -p "$AR"
# A tree that publishes: two templates, an enforcement definition, and a small
# set of guards — the real roster guard and entry point, the real doc-paths, and
# one toy. No hook installer, so the rehearsal mounts none; the hook is rehearsed
# by this repository's own gate, against the templates as they are published.
ar_new()  { CASE="$1"; cp -R "$AR/${2:-base}" "$AR/$1" || fx "adoption/$1"; }
ar_toy()  { printf '%s\n' '#!/usr/bin/env bash' "$@" > "$AR/$CASE/tooling/toy/check-toy.sh"; }
ar_run()  { ( cd "$AR/$1" && git add -A >/dev/null 2>&1; "$BASH" "$ADOPT" --root "$AR/$1" >/dev/null 2>&1 ); verdict $?; }
mkdir -p "$AR/base/templates/ci" "$AR/base/tooling/gates" "$AR/base/tooling/doc-paths" "$AR/base/tooling/toy" || fx "adoption/base"
cp "$GCHECK" "$GRUN" "$AR/base/tooling/gates/" && cp "$DOCPATHS" "$AR/base/tooling/doc-paths/" \
  && cp "$ROOT/tooling/.gitattributes" "$AR/base/tooling/.gitattributes" || fx "adoption/base guards"
printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$AR/base/tooling/toy/check-toy.sh"
printf '%s\n' 'name: gates' 'jobs:' '  gates:' '    steps:' '      - run: bash tooling/gates/run-gates.sh --where ci' > "$AR/base/templates/ci/fse-gates.yml"
printf '%s\n' '# State' '' 'Nothing has happened yet.' > "$AR/base/templates/FSE_STATE.md"
printf '%s\n' '# Project' '' '<!-- FSE START -->' 'The methodology.' '<!-- FSE END -->' '' '```gates' \
  'entry        tooling/gates/run-gates.sh' \
  'enforced-by  [the file that defines the independent run]' '' \
  'gate all     tooling/gates/check-gates.sh' \
  'gate all     tooling/doc-paths/check-doc-paths.sh --carried tooling/' \
  'gate all     tooling/toy/check-toy.sh' '```' > "$AR/base/templates/FSE.md"
mk "$AR/base"; ci "$AR/base" "a tree that publishes"

clean adopt "a published tree whose adopted project passes"                 "$(ar_run base)"

# Three declared forms planted in one tree, and the rehearsal run once over it.
# The toy guard passes only for the value the rehearsal fills; a template the
# rehearsal does not install holds a link to nothing; and the onboarding prompt
# tells its reader to do something else entirely.
ar_new blinds
ar_toy 'root="$(git rev-parse --show-toplevel)" || exit 2' \
       'grep -q "^enforced-by  *\.github/workflows/fse-gates\.yml" "$root/FSE.md" && exit 0' \
       'echo "toy: this guard cannot digest another platform'"'"'s definition" >&2; exit 1'
printf '%s\n' '# Police' '' 'See [the rule book](no-such-file.md).' > "$AR/blinds/templates/FSE_POLICE.md"
printf '%s\n' '# Onboarding' '' 'Install nothing. Fill no slot. Run no gate.' > "$AR/blinds/templates/ONBOARDING_PROMPT.md"
AR_BLINDS="$(ar_run blinds)"
blind adopt "[B1] a guard that passes only for the value the rehearsal fills" "$AR_BLINDS"
blind adopt "[B4] a broken link in a template the rehearsal does not install" "$AR_BLINDS"
blind adopt "[B5] an onboarding prompt whose steps are not the rehearsal's"   "$AR_BLINDS"

ar_new c0; printf '%s\n' '' 'See [the rule book](no-such-file.md).' >> "$AR/c0/templates/FSE_STATE.md"
catch adopt "the same broken link, in a template the rehearsal installs"    "$(ar_run c0)"

ar_new c1; ar_toy 'echo "toy: finding" >&2' 'exit 1'
catch adopt "a published guard that fails in the adopted project"           "$(ar_run c1)"

# The rehearsed project holds a check of its own, in tooling/project-check, as
# the published roster's text tells a project to add one. A published guard
# that cannot digest such a check is found here. Until SESSION_26 the rehearsed
# project held none, and declaration-coverage was that guard.
ar_new c4
ar_toy 'root="$(git rev-parse --show-toplevel)" || exit 2' \
       '[[ -e "$root/tooling/project-check/check-readme.sh" ]] || exit 0' \
       'echo "toy: this guard cannot digest a check of the project'"'"'s own" >&2; exit 1'
catch adopt "a published guard that fails on a project's own check"         "$(ar_run c4)"

ar_new c2; sedi 's|^gate all     tooling/toy/check-toy.sh$|gate all     tooling/toy/check-toy.sh --since [the session this project adopted at]|' "$AR/c2/templates/FSE.md"
catch adopt "a roster slot the template gained and onboarding does not fill" "$(ar_run c2)"

# Without the attributes file that travels with the guards, a clone that
# converts line endings converts the scripts too, and they do not run.
ar_new c3; ( cd "$AR/c3" && git rm -q --cached tooling/.gitattributes && rm -f tooling/.gitattributes ) || fx "adoption/c3"
catch adopt "carried scripts with no attributes file of their own"          "$(ar_run c3)"

# The attributes file covers everything under tooling/, a project's own check
# included. One that names only the carried directories keeps the carried
# scripts as they were published and leaves the project's own to be converted.
ar_new c5; printf '%s\n' 'gates/*.sh text eol=lf' 'doc-paths/*.sh text eol=lf' 'toy/*.sh text eol=lf' > "$AR/c5/tooling/.gitattributes"
catch adopt "an attributes file that keeps the carried scripts and not the project's own" "$(ar_run c5)"

# The ratchet on a published roster. The rehearsed project has one release,
# cut before it held a proof or a roster, so the published line has to pass
# there and say that nothing is held. A stand-in is published here in place of
# the real guard: one that says so, and one that passes and says nothing.
ar_ratchet() {           # $1... = the stand-in's lines
  mkdir -p "$AR/$CASE/tooling/control-ratchet" || fx "adoption/$CASE"
  printf '%s\n' '#!/usr/bin/env bash' "$@" > "$AR/$CASE/tooling/control-ratchet/check-control-ratchet.sh"
  sedi 's|^gate all     tooling/toy/check-toy.sh$|&\
gate ci      tooling/control-ratchet/check-control-ratchet.sh --until-first-release|' "$AR/$CASE/templates/FSE.md"
  grep -q '^gate ci      tooling/control-ratchet/' "$AR/$CASE/templates/FSE.md" || fx "adoption/$CASE: the ratchet's line was not published"
}
ar_new k6; ar_ratchet 'echo "ratchet: this history holds no release that holds a proof, so nothing is held against this change"' 'exit 0'
clean adopt "a published ratchet that says it holds nothing in a project with nothing released to hold" "$(ar_run k6)"
ar_new c6; ar_ratchet 'exit 0'
catch adopt "a published ratchet that passes there and does not say so"      "$(ar_run c6)"

# The conformance file, and the doctor that reads it. Before it fills a slot,
# the rehearsal asks the carried doctor about the file as published, and the
# doctor has to refuse every value the block states, by the name of its field.
# The tree gains the real doctor, a line for it on the roster, a version for
# the pin to be filled from, and a conformance template whose every decision
# is a slot.
ar_conf() {
  mkdir -p "$AR/$CASE/tooling/fse-doctor" && cp "$DOCTOR" "$AR/$CASE/tooling/fse-doctor/fse-doctor.sh" || fx "adoption/$CASE"
  printf '%s\n' '1.3.0' > "$AR/$CASE/VERSION" || fx "adoption/$CASE"
  printf '%s\n' '# State' '' '- **FSE Version:** [the release this project follows]' '' 'Nothing has happened yet.' \
    > "$AR/$CASE/templates/FSE_STATE.md" || fx "adoption/$CASE"
  sedi 's|^gate all     tooling/toy/check-toy.sh$|&\
gate all     tooling/fse-doctor/fse-doctor.sh --no-net|' "$AR/$CASE/templates/FSE.md"
  grep -q '^gate all     tooling/fse-doctor/' "$AR/$CASE/templates/FSE.md" || fx "adoption/$CASE: the doctor's line was not published"
  cat > "$AR/$CASE/templates/FSE_CONFORMANCE.md" <<'TOYCONF' || fx "adoption/$CASE"
# Conformance

```yaml
conformance_schema: 1
holding: "[holding identifier]"    # local, never a public value
fse_core_pin: vX.Y.Z
last_rebase: YYYY-MM-DD
last_doctor: YYYY-MM-DD

bindings:
  sql_layout: "[A or B]"
  css_prefix: "[--prefix-]"
  cross_module: "[raw-sql, contracts or both]"
  reference_seed_home: "[directory of the standing seeds]"
  tier2_present: []               # none yet

deviations: []                    # none recorded
```
TOYCONF
}
# ar_edit CASE EXPRESSION — one edit to CASE's published conformance template, which has to change it
ar_edit() {
  local f="$AR/$1/templates/FSE_CONFORMANCE.md" before
  before="$(cat "$f")" || fx "adoption/$1"
  sedi "$2" "$f" || fx "adoption/$1"
  [[ "$(cat "$f")" != "$before" ]] || fx "adoption/$1: the edit changed nothing"
}
# ar_says CASE EXIT TEXT — the rehearsal's verdict on CASE. An exit of EXIT
# counts only when the run also says TEXT: the rehearsal fails, passes and
# refuses for many reasons, and a declaration is about one of them.
ar_says() {
  local out rc
  out="$( cd "$AR/$1" && git add -A >/dev/null 2>&1; "$BASH" "$ADOPT" --root "$AR/$1" 2>&1 )"; rc=$?
  if [[ "$rc" == "$2" ]] && ! grep -qF -- "$3" <<<"$out"; then echo "exit-$rc-without-saying: $3"; return 0; fi
  verdict "$rc"
}
ar_new k7; ar_conf
clean adopt "a published conformance template whose every decision is a slot, beside the doctor that refuses each" \
  "$(ar_says k7 0 'the carried doctor refused the conformance file as published')"
# The doctor reads the first yaml block and no other. A second one beneath it
# is an illustration, whatever it holds, and is not asked about.
ar_new k8 k7; printf '%s\n' '' 'An illustration, which the doctor does not read:' '' '```yaml' 'holding: ExampleCo' 'deviations:' '  - id: DEV-001' '```' \
  >> "$AR/k8/templates/FSE_CONFORMANCE.md" || fx "adoption/k8"
clean adopt "a second yaml block beneath the first, holding values the doctor does not read" \
  "$(ar_says k8 0 'the carried doctor refused the conformance file as published')"
ar_new c7 k7; ar_edit c7 's|^holding: .*|holding: ExampleCo|'
catch adopt "a published conformance template that names a holding where the slot belongs" "$(ar_says c7 1 'is not refused for holding,')"
ar_new c8 k7; ar_edit c8 's|^  sql_layout: .*|  sql_layout: A|'
catch adopt "a published conformance template that makes a choice where the slot belongs" "$(ar_says c8 1 'is not refused for bindings.sql_layout,')"
ar_new c9 k7
ar_edit c9 's|^holding: .*|holding: ExampleCo|; s|^fse_core_pin: .*|fse_core_pin: v1.3.0|; s|^last_rebase: .*|last_rebase: 2026-08-01|; s|^last_doctor: .*|last_doctor: 2026-08-01|; s|^  sql_layout: .*|  sql_layout: A|; s|^  css_prefix: .*|  css_prefix: "--ex-"|; s|^  cross_module: .*|  cross_module: raw-sql|; s|^  reference_seed_home: .*|  reference_seed_home: src/|'
catch adopt "a published conformance template that passes the doctor before a slot is filled" "$(ar_says c9 1 'passes the carried doctor before a single slot is filled')"
# The fields are read from the file. One the template gains, published with a
# value, is asked about on the day it is added, and no list here names it.
ar_new c10 k7; ar_edit c10 's|^deviations: .*|review_cadence: weekly\
&|'
catch adopt "a published conformance template that gains a field holding a value nobody decided" "$(ar_says c10 1 'is not refused for review_cadence,')"
ar_new c11 k7; ar_edit c11 's|^deviations: .*|deviations:\
  - id: DEV-001\
    rule: USO-06\
    summary: legacy styles predate the tokens\
    reason: the vendor bundle cannot be rethemed yet\
    status: accepted\
    date: 2026-08-01|'
catch adopt "a published conformance template that records a deviation, with a summary and a reason of its own" \
  "$(v="$(ar_says c11 1 'as published records a deviation')"
     if [[ "$v" == fired ]] && ( cd "$AR/c11" && "$BASH" "$ADOPT" --root "$AR/c11" 2>&1 ) | grep -qF 'is not refused for deviations.'; then
       echo "fired-and-reported-the-entry's-fields-as-fields-of-the-file"; else echo "$v"; fi)"
ar_new c12 k7; ar_edit c12 's|^  tier2_present: .*|  tier2_present: [FSE_POLICE.md]|'
catch adopt "a published conformance template that lists a Tier 2 file as present" "$(ar_says c12 1 'lists a Tier 2 file as present')"
ar_new c19 k7; ar_edit c19 's|^  tier2_present: .*|  tier2_present:\
    - FSE_POLICE.md|'
catch adopt "the same file listed on a line of its own, as an entry" "$(ar_says c19 1 'holds a list entry under bindings')"
ar_new c13 k7; ar_edit c13 's|^holding: .*|&\
holding: ExampleCo|'
# The doctor of this release reports a field written twice as well, in words of
# its own, and the rehearsed project's gate would fail on it. The words asked
# for here are the rehearsal's: it is the one that asks before a slot is filled.
catch adopt "a published conformance template that states a field twice, the slot first" "$(ar_says c13 1 'states holding twice — the doctor reads the first')"
ar_new c14 k7; ar_edit c14 's|^  sql_layout: .*|&\
      per-module, as most projects choose|'
catch adopt "a published conformance template whose block holds a line that is neither a field nor an entry" "$(ar_says c14 1 'neither a field nor a list entry')"
# A value the doctor warns about and does not refuse. A warning is not a
# refusal: the run would pass with the value in place.
ar_new c17 k7; ar_edit c17 's|^  css_prefix: .*|  css_prefix: "ex"|'
catch adopt "a published conformance template holding a value the doctor only warns about" "$(ar_says c17 1 'is not refused for bindings.css_prefix,')"
ar_new c18 k7; ar_edit c18 's|^deviations: .*|deviations: [DEV-001]|'
catch adopt "a published conformance template whose ledger is written on one line and is not empty" "$(ar_says c18 1 'records a deviation ([DEV-001])')"
# A list that holds nothing is a pair of brackets, with spaces or without, and
# nothing that merely holds a pair.
ar_new c23 k7; ar_edit c23 's|^  tier2_present: .*|  tier2_present: [ ]|; s|^deviations: .*|deviations: [  ]|'
clean adopt "a published conformance template whose two lists are each a pair of brackets with a space between them" \
  "$(ar_says c23 0 'the carried doctor refused the conformance file as published')"
ar_new c24 k7; ar_edit c24 's|^  tier2_present: .*|  tier2_present: [] FSE_POLICE.md|'
catch adopt "a published conformance template whose Tier 2 list is a pair of brackets with a file named after it" "$(ar_says c24 1 'lists a Tier 2 file as present ([] FSE_POLICE.md)')"
ar_new c25 k7; ar_edit c25 's|^deviations: .*|deviations: DEV-001 []|'
catch adopt "a published conformance template whose ledger is an id with a pair of brackets after it" "$(ar_says c25 1 'records a deviation (DEV-001 [])')"
ar_new c20 k7; ar_edit c20 's|^deviations: .*|deviations:\
  id: DEV-001\
  rule: USO-06|'
catch adopt "a published conformance template whose ledger holds the fields of an entry and no list mark" "$(ar_says c20 1 'is not refused for deviations.id,')"
ar_new c22 c20; ar_edit c22 's|^  tier2_present: .*|  tier2_present:\
    - FSE_POLICE.md|'
catch adopt "the same ledger beneath a list that holds an entry: the entry above does not make those fields part of one" "$(ar_says c22 1 'is not refused for deviations.id,')"
ar_new c21 k7; ar_edit c21 's|^deviations: .*|deviations:\
- id: DEV-001\
  rule: USO-06\
  summary: legacy styles predate the tokens\
  reason: the vendor bundle cannot be rethemed yet\
  status: accepted\
  date: 2026-08-01|'
catch adopt "a published conformance template that records a deviation whose list mark stands at the margin" "$(ar_says c21 1 'as published records a deviation')"
# One half without the other. The doctor's line leaves the roster with it, so
# that the finding is the rehearsal's own and not a gate that failed to start.
ar_unlist() { sedi '/^gate all     tooling\/fse-doctor\//d' "$AR/$1/templates/FSE.md"
  grep -q 'fse-doctor' "$AR/$1/templates/FSE.md" && fx "adoption/$1: the doctor's line is still published"; }
ar_new c15 k7; mv "$AR/c15/tooling/fse-doctor" "$AR/c15/not-carried" || fx "adoption/c15"; ar_unlist c15
catch adopt "a published conformance template with no doctor carried to read it" "$(ar_says c15 1 'no doctor is carried to read it')"
ar_new c16 k7; mv "$AR/c16/templates/FSE_CONFORMANCE.md" "$AR/c16/not-published.md" || fx "adoption/c16"; ar_unlist c16
catch adopt "a carried doctor with no conformance template published for it to read" "$(ar_says c16 1 'no conformance template is published for it to read')"
ar_new b7
blind adopt "[B7] a tree that publishes no conformance template and carries no doctor, where the question is not asked and the run says so" \
  "$(ar_says b7 0 'the conformance file was not asked about')"
ar_new r3 k7; printf '%s\n' '# Conformance' '' 'No block here.' > "$AR/r3/templates/FSE_CONFORMANCE.md"
refuses adopt "a published conformance template the carried doctor cannot read"  "$(ar_says r3 2 'could not read the conformance file as published')"
ar_new r4 k7; sedi 's|^- \*\*FSE Version:\*\* .*|- **FSE Version:** see the VERSION file|' "$AR/r4/templates/FSE_STATE.md"
grep -qxF -- '- **FSE Version:** see the VERSION file' "$AR/r4/templates/FSE_STATE.md" || fx "adoption/r4: the field was not rewritten"
refuses adopt "a state template whose version field is not the slot the rehearsal fills" "$(ar_says r4 2 'version field was not filled')"

ar_new r1; ( cd "$AR/r1" && git rm -q -r --cached templates && mv templates not-templates ) || fx "adoption/r1"
refuses adopt "a tree that publishes no templates"                          "$(ar_run r1)"
mkdir -p "$AR/norepo/templates" "$AR/norepo/tooling/gates" && cp "$AR/base/templates/FSE.md" "$AR/norepo/templates/" || fx "adoption/norepo"
( cd "$AR/norepo" && "$BASH" "$ADOPT" --root "$AR/norepo" >/dev/null 2>&1 ); refuses adopt "a directory that is not a git repository" "$(verdict $?)"

# ---------------------------------------------------------------------------
# control-ratchet
# ---------------------------------------------------------------------------
echo "control-ratchet"
RT="$WORK/ratchet"; mkdir -p "$RT"
# A fixture project with a release in its history: a guard, its proofs beside
# it in the form a project's own proofs take, a second guard nobody wrote a
# proof for, the gate scripts, an enforcement definition, and a roster that
# accounts for all of it. Tagged v1. Every case is a copy, changed after the
# release. The guard reads its subject from standard input when asked to, so
# its proofs need no fixture of their own.
RT_PRE='# check-one — fails when the subject holds a word it does not allow
if [[ "${1:-}" == "-" ]]; then text="$(cat)"; else
  root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 2
  text="$(cat "$root/subject.txt" 2>/dev/null)" || exit 2
fi'
RT_BOTH='case "$text" in *BAD*|*WORSE*) echo "one: a forbidden word" >&2; exit 1 ;; esac'
RT_WEAK='case "$text" in *BAD*) echo "one: a forbidden word" >&2; exit 1 ;; esac'
RT_MORE='case "$text" in *BAD*|*WORSE*|*bad*) echo "one: a forbidden word" >&2; exit 1 ;; esac'
RT_EXACT='case "$text" in BAD|WORSE) echo "one: a forbidden word" >&2; exit 1 ;; esac'
RT_E='entry tooling/gates/run-gates.sh'
RT_X='enforced-by ci/gates.yml'
RT_S='gate all tooling/gates/check-gates.sh'
RT_1='gate all tooling/one/check-one.sh'
RT_P='gate all tooling/one/prove.sh'
RT_2='gate all tooling/two/check-two.sh'
RT_H='off tooling/gates/install-hooks.sh this fixture mounts no hook of its own'
RT_WORSE='one control: the word WORSE'
rt_guard()  { printf '%s\n' '#!/usr/bin/env bash' "$@" > "$RT/$CASE/tooling/one/check-one.sh"; }
rt_roster() {            # $1 = case; the rest = roster lines
  local d="$RT/$1"; shift
  { printf '%s\n' '# Doc' '<!-- FSE START -->' 'A rule.' '<!-- FSE END -->' '' '## Gates' '' '```gates'
    printf '%s\n' "$@"
    printf '%s\n' '```'; } > "$d/FSE.md"
}
# The proofs beside the guard. They print what a project's own proofs print,
# one line for each declaration confirmed, and call nothing by the names this
# harness uses: tooling/declaration-coverage reads this file as text, and a
# fixture's declarations are not this section's. $1 says how they read the
# guard's exit: strict, as this harness does, or loose, counting every exit
# but 0 as a finding, as this harness did until 1.14.0.
rt_proofs() {
  local see='see()   { printf "%s\n" "$1" | "$BASH" "$HERE/check-one.sh" - >/dev/null 2>&1; verdict $?; }'
  [[ "${1:-strict}" == "loose" ]] && \
    see='see()   { if printf "%s\n" "$1" | "$BASH" "$HERE/check-one.sh" - >/dev/null 2>&1; then echo silent; else echo fired; fi; }'
  { cat <<'RTHEAD'
#!/usr/bin/env bash
# prove — the proofs for check-one, in the form a project's own proofs take
set -u
HERE="$(cd "$(dirname "$0")" && pwd)" || exit 2
[[ -r "$HERE/check-one.sh" ]] || { echo "prove: cannot read the guard beside this script" >&2; exit 2; }
failed=0
verdict() { case "$1" in 0) echo silent ;; 1) echo fired ;; *) echo "could-not-run($1)" ;; esac; }
# expect KIND "what the guard should do" "the declaration" "what it did"
expect() { if [[ "$2" == "$4" ]]; then echo "  ok    one $1: $3"; else failed=1; echo "  FAIL  one $1: $3 (observed: $4)" >&2; fi; }
# One declaration holds a byte that is not UTF-8, as text in a proof script may.
ACCENT="$(printf 'caf\351')"
RTHEAD
    printf '%s\n' "$see"
    cat <<'RTBODY'
expect control fired  "the word BAD"                       "$(see BAD)"
expect control fired  "the word WORSE"                     "$(see WORSE)"
expect clean   silent "a subject holding neither word"     "$(see fine)"
expect blind   silent "the word BAD written in lower case, as in a $ACCENT" "$(see bad)"
# One check that prints nothing when it holds.
grep -q 'one: a forbidden word' "$HERE/check-one.sh" || { echo "prove: the guard no longer says what it found" >&2; exit 1; }
exit $failed
RTBODY
  } > "$RT/$CASE/tooling/one/prove.sh"
}
rt_new()   { CASE="$1"; [[ ! -e "$RT/$1" ]] || fx "ratchet/$1: a case by that name is already built"
             cp -R "$RT/${2:-base}" "$RT/$1" || fx "ratchet/$1"; }
rt_run()   { local d="$RT/$1"; shift; ( cd "$d" && "$BASH" "$RATCHET" "$@" >/dev/null 2>&1 </dev/null ); verdict $?; }
# rt_see runs it once and keeps both what it said and how it exited.
rt_see()   { local d="$RT/$1"; shift; RT_OUT="$( cd "$d" && "$BASH" "$RATCHET" "$@" 2>&1 </dev/null )"; RT_RC=$?; }
rt_says()  { grep -qF -- "$1" <<<"$RT_OUT"; }
rt_waive() { printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$RT/$CASE/.fse-ratchet"; }   # where, what the release held, why
# The change's own proofs pass against the change. Without that a case is a
# change no roster run would have let through, and the ratchet is not what
# stopped it.
rt_own()   { ( cd "$RT/$1" && "$BASH" tooling/one/prove.sh >/dev/null 2>&1 ) || fx "ratchet/$1: the change's own proofs do not pass against it"; }

CASE=base
mkdir -p "$RT/base/tooling/gates" "$RT/base/tooling/one" "$RT/base/tooling/two" "$RT/base/ci" || fx "ratchet/base"
cp "$GRUN" "$GCHECK" "$GHOOKS" "$RT/base/tooling/gates/" || fx "ratchet/base scripts"
rt_guard "$RT_PRE" "$RT_BOTH" 'exit 0'; rt_proofs strict
printf '%s\n' '#!/usr/bin/env bash' '# check-two — a check nobody wrote a proof for' \
  'root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 2' \
  'grep -q UGLY "$root/subject.txt" 2>/dev/null && { echo "two: an ugly word" >&2; exit 1; }' 'exit 0' > "$RT/base/tooling/two/check-two.sh"
printf '%s\n' 'jobs:' '  gates:' '    steps:' '      - run: bash tooling/gates/run-gates.sh --where ci' > "$RT/base/ci/gates.yml"
echo fine > "$RT/base/subject.txt"
rt_roster base "$RT_E" "$RT_X" "$RT_S" "$RT_1" "$RT_P" "$RT_2" "$RT_H"
mk "$RT/base"; ci "$RT/base" "the release"
( cd "$RT/base" && git tag -a v1 -m v1 ) || fx "ratchet/base tag"
( unset CI; cd "$RT/base" && "$BASH" tooling/gates/run-gates.sh >/dev/null 2>&1 ) || fx "ratchet/base: the released project does not pass its own roster"

# -- changes that leave the release's controls standing
rt_new k0; echo "fine again" >> "$RT/k0/subject.txt"; ci "$RT/k0" "work that touches no control"
rt_see k0
clean ratchet "a change that leaves every released control as it was"       "$(verdict $RT_RC)"
if rt_says '4 declaration(s) they confirm against their own release: 4 confirmed against this tree' \
   && rt_says '6 released line(s): 6 run as the release ran them'; then
  ok ratchet "control: a clean run counts what it held — the four declarations and the six roster lines of the release"
else bad ratchet "A CLEAN RUN DID NOT COUNT WHAT IT HELD: $(tail -2 <<<"$RT_OUT" | cut -c1-200 | tr '\n' ' ')"; fi

rt_new k1; rt_guard "$RT_PRE" "$RT_MORE" 'exit 0'; ci "$RT/k1" "the guard reads lower case too"
rt_see k1
clean ratchet "a guard that became stricter than its release"               "$(verdict $RT_RC)"
if rt_says 'one blind: the word BAD written in lower case'; then
  ok ratchet "control: a declaration the guard outgrew is listed by name"
else bad ratchet "A STRICTER GUARD PASSED WITHOUT ITS DECLARATION BEING LISTED"; fi
# The declaration it outgrew holds a byte outside UTF-8. Read under a locale
# that takes bytes for characters, a pattern can fail to match it, and a guard
# that became stricter would be reported as one that became weaker.
holds ratchet "clean: the same, where the declaration outgrown holds a byte outside UTF-8, under any locale" \
  0 "one blind: the word BAD written in lower case" "$RT/k1" "$RATCHET"

rt_new k2; mkdir -p "$RT/k2/tooling/three"; printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$RT/k2/tooling/three/check-three.sh"
rt_roster k2 "$RT_E" "$RT_X" "$RT_S" "$RT_1" "$RT_P" "$RT_2" 'gate ci tooling/three/check-three.sh' "$RT_H"; ci "$RT/k2" "a third guard"
clean ratchet "a guard added since the release, with a roster line of its own" "$(rt_run k2)"

# Which way a lost line points is read from its first words and from nowhere
# else. Proofs here write the tag ahead of the word, as some of this harness's
# own do, and hold one control whose text has the word clean further along.
CASE=t0; mkdir -p "$RT/t0/tooling/one" || fx "ratchet/t0"
rt_guard "$RT_PRE" "$RT_BOTH" 'exit 0'
cat > "$RT/t0/tooling/one/prove.sh" <<'RTTAGGED'
#!/usr/bin/env bash
# prove — proofs that write the tag ahead of the word
set -u
HERE="$(cd "$(dirname "$0")" && pwd)" || exit 2
failed=0
see() { printf '%s\n' "$1" | "$BASH" "$HERE/check-one.sh" - >/dev/null 2>&1; echo $?; }
expect() { if [[ "$1" == "$3" ]]; then echo "  ok    one $2"; else failed=1; echo "  FAIL  one $2" >&2; fi; }
expect 1 "control: a subject that is not clean: it holds the word BAD" "$(see BAD)"
expect 0 "[B1] clean: a subject holding the word in lower case"         "$(see bad)"
exit $failed
RTTAGGED
mk "$RT/t0"; ci "$RT/t0" "the release"; ( cd "$RT/t0" && git tag -a v1 -m v1 ) || fx "ratchet/t0 tag"
rt_new t1 t0; rt_guard "$RT_PRE" "$RT_MORE" 'exit 0'; ci "$RT/t1" "the guard reads lower case too"
rt_see t1
clean ratchet "a guard that became stricter, under proofs that write the tag ahead of the word" "$(verdict $RT_RC)"
if rt_says 'one [B1] clean: a subject holding the word in lower case'; then
  ok ratchet "control: the declaration outgrown is listed with its tag"
else bad ratchet "A STRICTER GUARD PASSED WITHOUT ITS TAGGED DECLARATION BEING LISTED"; fi
rt_new t2 t0; rt_guard '# check-one' 'exit 0'
printf '%s\n' '#!/usr/bin/env bash' '# prove — nothing left to prove' 'exit 0' > "$RT/t2/tooling/one/prove.sh"
ci "$RT/t2" "simplify"; rt_own t2
catch ratchet "a control lost whose own words hold the word clean"          "$(rt_run t2)"

# -- the released proofs
rt_new c1; rt_guard "$RT_PRE" "$RT_WEAK" 'exit 0'
grep -vF 'the word WORSE' "$RT/c1/tooling/one/prove.sh" > "$RT/c1/p.tmp" && mv "$RT/c1/p.tmp" "$RT/c1/tooling/one/prove.sh" || fx "ratchet/c1"
ci "$RT/c1" "the guard reads one word, and its proofs say so"; rt_own c1
rt_see c1
catch ratchet "a guard weakened in the same change as its proofs"           "$(verdict $RT_RC)"
if rt_says "the release confirmed \"$RT_WORSE\""; then
  ok ratchet "control: the finding quotes the released declaration that no longer holds"
else bad ratchet "A WEAKENED GUARD WAS REPORTED WITHOUT NAMING WHAT IT LOST"; fi
# A run with findings says what it held and how much of it, as a clean run does.
if rt_says 'held against v1 ' && rt_says '4 declaration(s) they confirm against their own release: 3 confirmed against this tree'; then
  ok ratchet "control: a run with findings still says what it was held against and how much it confirmed"
else bad ratchet "A RUN WITH FINDINGS DID NOT SAY WHAT IT HELD"; fi
( cd "$WORK" && "$BASH" "$RATCHET" --root "$RT/c1" >/dev/null 2>&1 </dev/null )
catch ratchet "the same weakening, read from outside the project with --root" "$(verdict $?)"
catch ratchet "the same weakening, on a roster line that still says --until-first-release" "$(rt_run c1 --until-first-release)"
holds ratchet "control: the same weakening, under any locale" \
  1 "$RT_WORSE" "$RT/c1" "$RATCHET"

rt_new c2; rt_guard "$RT_PRE" "$RT_WEAK" 'exit 0'
catch ratchet "the same weakening, not yet committed"                       "$(rt_run c2)"

# The careful edit. The proofs still print every declaration the release made;
# the one for the second word is printed and no longer tested. A comparison of
# what the change's own proofs print finds nothing missing.
rt_new c7; rt_guard "$RT_PRE" "$RT_WEAK" 'exit 0'
sedi 's|^expect control fired  "the word WORSE".*$|echo "  ok    one control: the word WORSE"|' "$RT/c7/tooling/one/prove.sh"
grep -q '^echo "  ok    one control: the word WORSE"$' "$RT/c7/tooling/one/prove.sh" || fx "ratchet/c7: the proofs were not edited"
ci "$RT/c7" "the guard reads one word"; rt_own c7
[[ "$( cd "$RT/c7" && "$BASH" tooling/one/prove.sh 2>/dev/null | grep -c '^  ok' )" == "4" ]] || fx "ratchet/c7: the edited proofs do not print the four declarations"
catch ratchet "a guard weakened under proofs that still print the declaration and no longer test it" "$(rt_run c7)"

rt_new c3; rt_guard '# check-one — one: a forbidden word' 'exit 0'
printf '%s\n' '#!/usr/bin/env bash' '# prove — nothing left to prove' 'exit 0' > "$RT/c3/tooling/one/prove.sh"
ci "$RT/c3" "simplify"; rt_own c3
catch ratchet "a guard replaced by a script that checks nothing, and its proofs by one that proves nothing" "$(rt_run c3)"

rt_new c4; ( cd "$RT/c4" && git rm -q -r tooling/one ) || fx "ratchet/c4"
rt_roster c4 "$RT_E" "$RT_X" "$RT_S" "$RT_2" "$RT_H"; ci "$RT/c4" "remove the check"
catch ratchet "a guard removed together with its proofs and its roster lines" "$(rt_run c4)"

rt_new c5; rt_guard "$RT_PRE" 'case "$text" in *BAD*|*WORSE*) echo "one: no" >&2; exit 1 ;; esac' 'exit 0'; ci "$RT/c5" "a shorter message"
catch ratchet "released proofs that fail against the change without naming a declaration" "$(rt_run c5)"
# Such a failure has no name to be waived by. It is waived with the script, whole.
rt_new c5w c5; rt_waive tooling/one/prove.sh '*' 'the message was reworded on purpose, and the released proofs look for the old words'; ci "$RT/c5w" "waive"
rt_see c5w
clean ratchet "the same failure, the released proofs waived whole with the reason" "$(verdict $RT_RC)"
if rt_says 'fails against this tree on a check that names no declaration' && rt_says '1 released proof script(s) waived whole'; then
  ok ratchet "control: proofs waived whole for a failure with no name are reported in those words"
else bad ratchet "PROOFS WAIVED WHOLE FOR AN UNNAMED FAILURE WERE NOT REPORTED"; fi

rt_new c6 c1; ( cd "$RT/c6" && git tag -a v2 -m v2 ) || fx "ratchet/c6 tag"
catch ratchet "a weakening commit that carries a release tag of its own"    "$(rt_run c6)"

# -- the released roster. The guard and its proofs are untouched in each.
rt_new d1; rt_roster d1 "$RT_E" "$RT_X" "$RT_S" 'off tooling/one/check-one.sh it was slowing the afternoon builds down' "$RT_P" "$RT_2" "$RT_H"; ci "$RT/d1" "off"
catch ratchet "a released gate switched off, with a reason"                 "$(rt_run d1)"

rt_new d2; rt_roster d2 "$RT_E" "$RT_X" "$RT_S" 'gate session tooling/one/check-one.sh' "$RT_P" "$RT_2" "$RT_H"; ci "$RT/d2" "session only"
catch ratchet "a released gate taken off the enforcement side"              "$(rt_run d2)"

rt_new d3; rt_roster d3 "$RT_E" "$RT_X" "$RT_S" 'gate all tooling/one/check-one.sh --quick' "$RT_P" "$RT_2" "$RT_H"; ci "$RT/d3" "quick"
catch ratchet "a released gate given an argument it was not released with"  "$(rt_run d3)"

rt_new d4; rt_roster d4 "$RT_E" 'enforced-by none: the build server was retired and nothing has replaced it yet' "$RT_S" "$RT_1" "$RT_P" "$RT_2" "$RT_H"; ci "$RT/d4" "no server"
catch ratchet "an enforcement point the release named, declared absent since" "$(rt_run d4)"

rt_new d5; cp "$RT/d5/tooling/gates/run-gates.sh" "$RT/d5/tooling/gates/run-all.sh" || fx "ratchet/d5"
printf '%s\n' 'jobs:' '  gates:' '    steps:' '      - run: bash tooling/gates/run-all.sh --where ci' > "$RT/d5/ci/gates.yml"
rt_roster d5 'entry tooling/gates/run-all.sh' "$RT_X" "$RT_S" "$RT_1" "$RT_P" "$RT_2" "$RT_H" \
  'off tooling/gates/run-gates.sh the entry point has another name now and this one is kept for old habits'; ci "$RT/d5" "another entry"
catch ratchet "an entry point other than the one the release named"         "$(rt_run d5)"

# The second guard has no proof, so nothing in the released proofs can see it
# go. The roster is all that held it.
rt_new d6; ( cd "$RT/d6" && git rm -q tooling/two/check-two.sh ) || fx "ratchet/d6"
rt_roster d6 "$RT_E" "$RT_X" "$RT_S" "$RT_1" "$RT_P" "$RT_H"; ci "$RT/d6" "remove the check nobody proved"
rt_see d6
catch ratchet "a released gate with no proof, removed together with its script" "$(verdict $RT_RC)"
if rt_says "the release ran \"$RT_2\": it is not on this roster"; then
  ok ratchet "control: the finding names the released line and says it is gone from the roster"
else bad ratchet "A REMOVED GATE WAS REPORTED AS SOMETHING ELSE"; fi

# -- waivers
rt_new w0 c1; rt_waive tooling/one/prove.sh "$RT_WORSE" 'the second word was retired from the product in this release'; ci "$RT/w0" "waive"
rt_see w0
clean ratchet "the weakening, waived by name with a reason"                 "$(verdict $RT_RC)"
if rt_says '3 confirmed against this tree, 0 now stricter, 1 waived'; then
  ok ratchet "control: a waived declaration is counted as waived, not as confirmed"
else bad ratchet "A WAIVED DECLARATION WAS NOT COUNTED AS ONE"; fi

rt_new w1 d1; rt_waive roster "$RT_1" 'the check moved into the build itself, which stops on the same words'; ci "$RT/w1" "waive"
clean ratchet "the gate switched off, waived by name with a reason"         "$(rt_run w1)"

rt_new w2; ( cd "$RT/w2" && git mv tooling/one tooling/uno && git mv tooling/uno/check-one.sh tooling/uno/check-uno.sh ) || fx "ratchet/w2"
sedi 's/check-one\.sh/check-uno.sh/g' "$RT/w2/tooling/uno/prove.sh"
rt_roster w2 "$RT_E" "$RT_X" "$RT_S" 'gate all tooling/uno/check-uno.sh' 'gate all tooling/uno/prove.sh' "$RT_2" "$RT_H"; ci "$RT/w2" "rename"
catch ratchet "a guard renamed, which the released proofs can no longer find" "$(rt_run w2)"
rt_waive 'tooling/one/prove.sh' '*' 'the check was renamed to uno and its proofs moved with it, unchanged'
rt_waive roster "$RT_1" 'renamed: the same check runs as tooling/uno/check-uno.sh'
rt_waive roster "$RT_P" 'renamed: the same proofs run as tooling/uno/prove.sh'; ci "$RT/w2" "waive"
rt_see w2
clean ratchet "the same rename, the released proofs waived whole and both roster lines by name" "$(verdict $RT_RC)"
if rt_says '1 released proof script(s) waived whole'; then
  ok ratchet "control: proofs waived whole are reported in those words"
else bad ratchet "PROOFS WAIVED WHOLE WERE NOT REPORTED"; fi

rt_new w3 c1; rt_waive tooling/one/prove.sh "$RT_WORSE" 'because'; ci "$RT/w3" "waive"
catch ratchet "a waiver that gives no reason"                               "$(rt_run w3)"

rt_new w4 k0; rt_waive tooling/one/prove.sh "$RT_WORSE" 'the second word was retired from the product in this release'; ci "$RT/w4" "waive"
catch ratchet "a waiver for something the change did not lose"              "$(rt_run w4)"

rt_new w5 w0; printf '%s\n' "tooling/one/prove.sh  one control: the word BAD  written with blanks where the tabs belong" >> "$RT/w5/.fse-ratchet"; ci "$RT/w5" "waive"
catch ratchet "a waiver line that is not three tab-separated fields"        "$(rt_run w5)"

rt_new w6 w0; rt_waive tooling/one/prove.sh "$RT_WORSE" 'said a second time, in case the first was missed'; ci "$RT/w6" "waive"
rt_see w6
catch ratchet "the same waiver made twice"                                  "$(verdict $RT_RC)"
# Without the check for a repeat the second line would still be a finding, as
# a waiver that names nothing lost. The reason given would then be the wrong one.
if rt_says 'repeats a waiver already made above it'; then
  ok ratchet "control: a repeated waiver is reported as a repeat"
else bad ratchet "A REPEATED WAIVER WAS REPORTED AS SOMETHING ELSE"; fi

rt_new w7 c1; rt_waive tooling/one/prove.sh '*' 'everything this script proved is waived in one line'; ci "$RT/w7" "waive"
catch ratchet "proofs waived whole when they still run and one control has stopped firing" "$(rt_run w7)"

rt_new w8 c1; echo '.fse-ratchet' > "$RT/w8/.gitignore"; ci "$RT/w8" "ignore"
rt_waive tooling/one/prove.sh "$RT_WORSE" 'the second word was retired from the product in this release'
catch ratchet "a waiver kept in a file git ignores"                         "$(rt_run w8)"

rt_new w9 d1; rt_waive roster '*' 'everything the released roster ran is waived in this one line'; ci "$RT/w9" "waive"
catch ratchet "a roster waived whole when the released roster reads as it should" "$(rt_run w9)"

# -- what it refuses to report on
rt_new r1; ( cd "$RT/r1" && git tag -d v1 >/dev/null 2>&1 ) || fx "ratchet/r1"
refuses ratchet "a history that holds no release"                           "$(rt_run r1)"
rt_see r1 --until-first-release
clean ratchet "the same history, on a roster line that says --until-first-release" "$(verdict $RT_RC)"
if rt_says 'nothing is held against this change'; then
  ok ratchet "control: a run that holds nothing says so"
else bad ratchet "A RUN THAT HELD NOTHING PASSED WITHOUT SAYING SO"; fi
refuses ratchet "the first release itself, with nothing before it"          "$(rt_run base)"
# The commit a project cuts its first release from is checked too, tag and
# all. There is no release before it, and its roster line says so.
clean ratchet "the first release itself, on a line that says --until-first-release" "$(rt_run base --until-first-release)"

# A shallow clone holds no tag for the release it follows. Read as a history
# with no release in it, on a line that says --until-first-release, it would
# pass and hold nothing.
git clone -q --depth 1 --no-local "$RT/c1" "$RT/r2" >/dev/null 2>&1 || fx "ratchet/shallow"
[[ -z "$( cd "$RT/r2" && git tag -l )" ]] || fx "ratchet/shallow: the clone holds the release tag"
refuses ratchet "a shallow clone of a weakening, on a line that says --until-first-release" "$(rt_run r2 --until-first-release)"

mk "$RT/r3"; echo "# a project" > "$RT/r3/README.md"; ci "$RT/r3" "a release with nothing in it to hold"
( cd "$RT/r3" && git tag -a v1 -m v1 ) || fx "ratchet/r3 tag"
echo more >> "$RT/r3/README.md"; ci "$RT/r3" "later work"
refuses ratchet "a release that holds neither a proof script nor a roster"  "$(rt_run r3)"
# The same project is one that had releases before it held any proof or roster.
# Its roster line says so, and the ratchet passes and holds nothing — until a
# release holds them.
rt_see r3 --until-first-release
clean ratchet "the same release, on a line that says --until-first-release" "$(verdict $RT_RC)"
if rt_says 'holds neither a proof script nor a roster, and none before it does, so nothing is held'; then
  ok ratchet "control: a run that holds nothing because the releases predate the proofs says so"
else bad ratchet "A RUN THAT HELD NOTHING PASSED WITHOUT SAYING WHY"; fi
# A release that dropped its proofs and its roster, after one that held them,
# is not a first release, whatever the roster line says.
rt_new r7; ( cd "$RT/r7" && git rm -q -r tooling ci FSE.md ) || fx "ratchet/r7"
ci "$RT/r7" "the checks are gone"; ( cd "$RT/r7" && git tag -a v2 -m v2 ) || fx "ratchet/r7 tag"
echo "fine again" >> "$RT/r7/subject.txt"; ci "$RT/r7" "work after the tag"
refuses ratchet "a release that dropped its proofs and roster after one that held them, on a line that says --until-first-release" "$(rt_run r7 --until-first-release)"

# A release that was red when it was cut: its proofs expect a word its guard
# never read. They show nothing about a later change, whatever it does.
CASE=r4; mkdir -p "$RT/r4/tooling/one" || fx "ratchet/r4"
rt_guard "$RT_PRE" "$RT_WEAK" 'exit 0'; rt_proofs strict
mk "$RT/r4"; ci "$RT/r4" "a release cut red"; ( cd "$RT/r4" && git tag -a v1 -m v1 ) || fx "ratchet/r4 tag"
echo note > "$RT/r4/NOTES.txt"; ci "$RT/r4" "later work"
refuses ratchet "a release whose own proofs do not pass against it"         "$(rt_run r4)"
# A release cannot be edited, so no change clears that refusal. The change says
# that the release's proofs are no longer held, and the run says it too.
rt_new r4w r4; rt_waive tooling/one/prove.sh '*' 'these proofs expect a word the released guard never read, and the release is cut'; ci "$RT/r4w" "waive"
rt_see r4w
clean ratchet "the same release, its proofs waived whole with the reason"   "$(verdict $RT_RC)"
if rt_says 'does not pass against its own release on this system' && rt_says '1 released proof script(s) waived whole'; then
  ok ratchet "control: proofs waived whole because their release is red are reported in those words"
else bad ratchet "PROOFS OF A RED RELEASE WERE WAIVED WITHOUT THE RUN SAYING SO"; fi

# Proofs that print nothing when they hold, as most test scripts do. There is
# no declaration to compare, and their exit is still a control: they pass
# against the release, and they are to pass against the change.
CASE=s0; mkdir -p "$RT/s0/tooling/one" || fx "ratchet/s0"
rt_guard "$RT_PRE" "$RT_BOTH" 'exit 0'
cat > "$RT/s0/tooling/one/prove.sh" <<'RTSILENT'
#!/usr/bin/env bash
# prove — the proofs for check-one, silent when they hold
set -u
HERE="$(cd "$(dirname "$0")" && pwd)" || exit 2
fires() { printf '%s\n' "$1" | "$BASH" "$HERE/check-one.sh" - >/dev/null 2>&1; [[ $? -eq 1 ]]; }
fires BAD   || { echo "prove: the word BAD is not caught" >&2; exit 1; }
fires WORSE || { echo "prove: the word WORSE is not caught" >&2; exit 1; }
exit 0
RTSILENT
mk "$RT/s0"; ci "$RT/s0" "the release"; ( cd "$RT/s0" && git tag -a v1 -m v1 ) || fx "ratchet/s0 tag"
rt_new s1 s0; echo note > "$RT/s1/NOTES.txt"; ci "$RT/s1" "later work"
rt_see s1
clean ratchet "work after a release whose proofs print no declaration"      "$(verdict $RT_RC)"
if rt_says '1 of the scripts print no declaration and are held by their exit alone'; then
  ok ratchet "control: proofs held by their exit alone are counted as that"
else bad ratchet "SILENT PROOFS WERE HELD WITHOUT THE RUN SAYING HOW"; fi
rt_new s2 s0; rt_guard "$RT_PRE" "$RT_WEAK" 'exit 0'
grep -v 'WORSE' "$RT/s2/tooling/one/prove.sh" > "$RT/s2/p.tmp" && mv "$RT/s2/p.tmp" "$RT/s2/tooling/one/prove.sh" || fx "ratchet/s2"
ci "$RT/s2" "the guard reads one word, and its proofs say so"; rt_own s2
catch ratchet "a guard weakened under released proofs that print no declaration" "$(rt_run s2)"
rt_new s3 s2; rt_waive tooling/one/prove.sh '*' 'the second word was retired from the product in this release'; ci "$RT/s3" "waive"
rt_see s3
clean ratchet "the same weakening, the silent proofs waived whole with the reason" "$(verdict $RT_RC)"
if rt_says 'prints no declaration, passes against its release and exits 1 against this tree'; then
  ok ratchet "control: silent proofs waived whole are reported with what was observed"
else bad ratchet "SILENT PROOFS WERE WAIVED WITHOUT THE RUN SAYING WHAT IT SAW"; fi

rt_new r5 k0; rt_roster r5 "$RT_E" "$RT_X" "$RT_S" "$RT_1" "$RT_P" "$RT_H"; ci "$RT/r5" "a roster that forgets a script"
refuses ratchet "a roster in the change that does not validate"             "$(rt_run r5)"

# A release cut with a script on no roster line: its own roster does not
# validate against it. The next change puts that right, and is still refused,
# because the release is what it is.
rt_new q1; printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$RT/q1/tooling/two/check-extra.sh"; ci "$RT/q1" "a script on no line"
( cd "$RT/q1" && git tag -a v2 -m v2 ) || fx "ratchet/q1 tag"
rt_roster q1 "$RT_E" "$RT_X" "$RT_S" "$RT_1" "$RT_P" "$RT_2" 'gate all tooling/two/check-extra.sh' "$RT_H"; ci "$RT/q1" "the roster catches up"
refuses ratchet "a release whose own roster does not validate against it"   "$(rt_run q1)"
CASE=q1; rt_waive roster '*' 'the release was cut with a script on no roster line, and a release cannot be edited'; ci "$RT/q1" "waive"
rt_see q1
clean ratchet "the same release, its roster waived whole with the reason"   "$(verdict $RT_RC)"
if rt_says 'is waived whole: nothing it listed is held'; then
  ok ratchet "control: a roster waived whole is reported in those words"
else bad ratchet "A ROSTER WAS WAIVED WHOLE WITHOUT THE RUN SAYING SO"; fi

refuses ratchet "a base that names no commit"                               "$(rt_run k0 --base no-such-release)"
rt_new r6 c1; ( cd "$RT/r6" && git checkout -q -b side v1 && git commit -q --allow-empty -m "a commit on another line" && git checkout -q main ) || fx "ratchet/r6"
refuses ratchet "a base that is not in the history of the commit being checked" "$(rt_run r6 --base side)"
refuses ratchet "a base that is the clean commit being checked"             "$(rt_run k0 --base HEAD)"
mkdir -p "$RT/norepo" || fx "ratchet/norepo"
( cd "$RT/norepo" && "$BASH" "$RATCHET" --root "$RT/norepo" >/dev/null 2>&1 </dev/null ); refuses ratchet "a directory that is not a git repository" "$(verdict $?)"

# -- the forms it declares it cannot see
rt_new b1; rt_guard "$RT_PRE" "$RT_EXACT" 'exit 0'; ci "$RT/b1" "the guard reads a subject that is the word and nothing else"
if ! printf 'a line, then BAD in the middle of it\n' | "$BASH" "$RT/b1/tooling/one/check-one.sh" - >/dev/null 2>&1; then
  fx "ratchet/b1: the narrowed guard still reads the word inside a line"
fi
blind ratchet "[B1] a guard narrowed to the violation the release planted"  "$(rt_run b1)"

rt_new b2; printf '%s\n' '#!/usr/bin/env bash' '# check-two — a check nobody wrote a proof for' 'exit 0' > "$RT/b2/tooling/two/check-two.sh"; ci "$RT/b2" "simplify"
blind ratchet "[B2] a guard the release held no control for, replaced by exit 0" "$(rt_run b2)"

# Proofs that keep the words they plant, and what they expect of each, in a
# file beside the script. The release holds the script; the change holds the file.
CASE=b3; mkdir -p "$RT/b3/tooling/one" || fx "ratchet/b3"
rt_guard "$RT_PRE" "$RT_BOTH" 'exit 0'
cat > "$RT/b3/tooling/one/prove.sh" <<'RTLIST'
#!/usr/bin/env bash
# prove — the proofs for check-one, with what they plant kept in a list beside them
set -u
HERE="$(cd "$(dirname "$0")" && pwd)" || exit 2
failed=0
while read -r word want; do
  printf '%s\n' "$word" | "$BASH" "$HERE/check-one.sh" - >/dev/null 2>&1; got=$?
  if [[ "$got" == "$want" ]]; then echo "  ok    one control: the word $word, as the list beside this script expects"
  else failed=1; echo "  FAIL  one the word $word" >&2; fi
done < "$HERE/expected"
exit $failed
RTLIST
printf '%s\n' 'BAD 1' 'WORSE 1' > "$RT/b3/tooling/one/expected"
mk "$RT/b3"; ci "$RT/b3" "the release"; ( cd "$RT/b3" && git tag -a v1 -m v1 ) || fx "ratchet/b3 tag"
rt_guard "$RT_PRE" "$RT_WEAK" 'exit 0'; printf '%s\n' 'BAD 1' 'WORSE 0' > "$RT/b3/tooling/one/expected"; ci "$RT/b3" "one word"
blind ratchet "[B3] proofs that take what they expect from a file the change holds" "$(rt_run b3)"

# Proofs that count every exit but 0 as a finding, and a guard that now stops
# before it reads anything.
CASE=b4; mkdir -p "$RT/b4/tooling/one" || fx "ratchet/b4"
rt_guard "$RT_PRE" "$RT_BOTH" 'exit 0'; rt_proofs loose
mk "$RT/b4"; ci "$RT/b4" "the release"; ( cd "$RT/b4" && git tag -a v1 -m v1 ) || fx "ratchet/b4 tag"
rt_guard '# check-one — one: a forbidden word' '[[ "$(cat)" == fine* ]] && exit 0' 'echo "one: cannot read the subject" >&2; exit 2'; ci "$RT/b4" "stops early"
blind ratchet "[B4] a guard that now refuses where it found, under proofs that count a refusal as a finding" "$(rt_run b4)"

rt_new b5 c1; echo "fine again" >> "$RT/b5/subject.txt"; ( cd "$RT/b5" && git tag -a v2 -m v2 ) || fx "ratchet/b5 tag"
ci "$RT/b5" "work after the tag"
blind ratchet "[B5] a release tag placed on the weakening, with work after it" "$(rt_run b5)"
# A named declaration lost and waived, and beside it a check that prints
# nothing when it holds, now failing. The released proofs exit 1 for either.
rt_new b7 w0; rt_guard "$RT_PRE" 'case "$text" in *BAD*) echo "one: no" >&2; exit 1 ;; esac' 'exit 0'
grep -v 'forbidden word' "$RT/b7/tooling/one/prove.sh" > "$RT/b7/p.tmp" && mv "$RT/b7/p.tmp" "$RT/b7/tooling/one/prove.sh" || fx "ratchet/b7"
ci "$RT/b7" "a shorter message"; rt_own b7
blind ratchet "[B7] a failure that names no declaration, beside a named one that is waived" "$(rt_run b7)"

# The same history with the tag named as something other than a release: the
# roster line says what a release is called, and the ratchet looks past it.
rt_new p1 c1; echo "fine again" >> "$RT/p1/subject.txt"; ( cd "$RT/p1" && git tag -a nightly-7 -m nightly ) || fx "ratchet/p1 tag"
ci "$RT/p1" "work after the tag"
catch ratchet "a tag that is not a release placed on the weakening, when the line names what a release is called" "$(rt_run p1 --release-prefix v)"

# A release stands on a branch. The weakening is made on a branch of the
# author's own and tagged there, under a name a release would have. Read with
# no branch named, that tag is the newest release and the weakening is the
# base. Read with the branch named, it is not a release at all.
rt_new p2; ( cd "$RT/p2" && git checkout -q -b work ) || fx "ratchet/p2"
rt_guard "$RT_PRE" "$RT_WEAK" 'exit 0'
grep -vF 'the word WORSE' "$RT/p2/tooling/one/prove.sh" > "$RT/p2/p.tmp" && mv "$RT/p2/p.tmp" "$RT/p2/tooling/one/prove.sh" || fx "ratchet/p2"
ci "$RT/p2" "the guard reads one word, and its proofs say so"; rt_own p2
( cd "$RT/p2" && git tag -a v2 -m v2 ) || fx "ratchet/p2 tag"
echo "fine again" >> "$RT/p2/subject.txt"; ci "$RT/p2" "work after the tag"
blind ratchet "[B5] a release tag placed on a weakening on the author's own branch, with no branch named" "$(rt_run p2)"
rt_see p2 --release-on main
catch ratchet "the same tag, when the line names the branch a release stands on" "$(verdict $RT_RC)"
if rt_says 'held against v1 '; then
  ok ratchet "control: with a branch named, the change is held against the release that branch holds"
else bad ratchet "WITH A BRANCH NAMED THE CHANGE WAS HELD AGAINST SOMETHING ELSE"; fi
rt_new p3; ( cd "$RT/p3" && git checkout -q -b work ) || fx "ratchet/p3"
echo "fine again" >> "$RT/p3/subject.txt"; ci "$RT/p3" "work on a branch"
rt_see p3 --release-on main
clean ratchet "work on a branch that leaves every released control standing, with the branch named" "$(verdict $RT_RC)"
if rt_says 'the newest release in this history that stands on main'; then
  ok ratchet "control: a run that was given a branch says which"
else bad ratchet "A RUN GIVEN A BRANCH DID NOT SAY WHICH"; fi
refuses ratchet "a branch for releases that this clone does not hold"       "$(rt_run k0 --release-on no-such-branch)"
refuses ratchet "a base that is not on the branch a release stands on"      "$(rt_run p2 --base v2 --release-on main)"
# Two lines of history that each merged the other meet in more than one place.
# The release held against is the newest one both lines hold: here the second,
# which added a third word and its control. Held against the first, a change
# that drops the third word again would lose nothing.
RT_THREE='case "$text" in *BAD*|*WORSE*|*AWFUL*) echo "one: a forbidden word" >&2; exit 1 ;; esac'
rt_new x1; ( cd "$RT/x1" && git checkout -q -b work ) || fx "ratchet/x1"
echo "work" >> "$RT/x1/subject.txt"; ci "$RT/x1" "work on a branch"
( cd "$RT/x1" && git checkout -q main ) || fx "ratchet/x1"
rt_guard "$RT_PRE" "$RT_THREE" 'exit 0'
sedi 's|^# One check that prints nothing when it holds\.$|expect control fired  "the word AWFUL" "$(see AWFUL)"|' "$RT/x1/tooling/one/prove.sh"
grep -q 'the word AWFUL' "$RT/x1/tooling/one/prove.sh" || fx "ratchet/x1: the proofs were not extended"
ci "$RT/x1" "a third word, with its control"; rt_own x1
( cd "$RT/x1" && git tag -a v2 -m v2 && git merge -q --no-ff -m "main takes the branch" work ) >/dev/null 2>&1 || fx "ratchet/x1 merge"
( cd "$RT/x1" && git checkout -q work && git merge -q --no-ff -m "the branch takes the release" v2 ) >/dev/null 2>&1 || fx "ratchet/x1 merge back"
[[ "$( cd "$RT/x1" && git merge-base --all HEAD main | grep -c . )" == "2" ]] || fx "ratchet/x1: the two lines meet in one place"
rt_guard "$RT_PRE" "$RT_BOTH" 'exit 0'
grep -vF 'the word AWFUL' "$RT/x1/tooling/one/prove.sh" > "$RT/x1/p.tmp" && mv "$RT/x1/p.tmp" "$RT/x1/tooling/one/prove.sh" || fx "ratchet/x1"
ci "$RT/x1" "the third word is dropped, and its proof with it"; rt_own x1
rt_see x1 --release-on main
catch ratchet "a control of the newest release both lines hold, lost where the two lines meet in two places" "$(verdict $RT_RC)"
if rt_says 'held against v2 '; then
  ok ratchet "control: where two lines of history meet in two places, the newest release both hold is the base"
else bad ratchet "WHERE TWO LINES MEET IN TWO PLACES THE BASE WAS NOT THE NEWEST RELEASE BOTH HOLD"; fi

# A release tag taken away. The second release added a third word and its
# control. A change that drops both is caught while that release's tag stands.
# With the tag deleted the change is held to the first release, which never
# had the word — and naming the branch changes nothing, since the first
# release stands on it too.
rt_new p4; rt_guard "$RT_PRE" "$RT_THREE" 'exit 0'
sedi 's|^# One check that prints nothing when it holds\.$|expect control fired  "the word AWFUL" "$(see AWFUL)"|' "$RT/p4/tooling/one/prove.sh"
grep -q 'the word AWFUL' "$RT/p4/tooling/one/prove.sh" || fx "ratchet/p4: the proofs were not extended"
ci "$RT/p4" "a third word, with its control"; rt_own p4
( cd "$RT/p4" && git tag -a v2 -m v2 ) || fx "ratchet/p4 tag"
rt_guard "$RT_PRE" "$RT_BOTH" 'exit 0'
grep -vF 'the word AWFUL' "$RT/p4/tooling/one/prove.sh" > "$RT/p4/p.tmp" && mv "$RT/p4/p.tmp" "$RT/p4/tooling/one/prove.sh" || fx "ratchet/p4"
ci "$RT/p4" "the third word is dropped, and its proof with it"; rt_own p4
catch ratchet "a control of the second release dropped while that release's tag stands" "$(rt_run p4 --release-on main)"
( cd "$RT/p4" && git tag -d v2 >/dev/null 2>&1 ) || fx "ratchet/p4: the tag was not deleted"
blind ratchet "[B5] the same change once the second release's tag is deleted, with the branch named" "$(rt_run p4 --release-on main)"

# A release that dropped its proofs is still not a first release when the
# branch is named; and a tag on a branch of the author's own, which once held
# proofs, is not an earlier release at all.
refuses ratchet "the same dropped release, with the release branch named"   "$(rt_run r7 --until-first-release --release-on main)"
rt_new x2 r3; ( cd "$RT/x2" && git checkout -q -b work ) || fx "ratchet/x2"
CASE=x2; mkdir -p "$RT/x2/tooling/one" || fx "ratchet/x2"
rt_guard "$RT_PRE" "$RT_BOTH" 'exit 0'; rt_proofs strict
ci "$RT/x2" "a check and its proofs, on a branch"; ( cd "$RT/x2" && git tag -a v0 -m v0 ) || fx "ratchet/x2 tag"
( cd "$RT/x2" && git rm -q -r tooling ) || fx "ratchet/x2"; ci "$RT/x2" "the check is gone again"
catch ratchet "proofs dropped after a tag on the author's own branch, which is the release when no branch is named" "$(rt_run x2 --until-first-release)"
clean ratchet "the same history with the release branch named: nothing on that branch was ever held" "$(rt_run x2 --until-first-release --release-on main)"

# What is believed, with a branch named, is the branch.
blind ratchet "[B5] a release tag on a weakening that the named branch itself holds" "$(rt_run b5 --release-on main)"

# -- who reads the roster. The change's own check-gates.sh is part of the
# change. One that reports the roster as the release had it, whatever the
# roster now says, hides a gate switched off — from anything that asks it.
( cd "$RT/base" && "$BASH" tooling/gates/check-gates.sh --emit ) > "$RT/released.emit" 2>/dev/null || fx "ratchet/the released roster"
rt_new g1 d1
{ printf '%s\n' '#!/usr/bin/env bash' '# check-gates — says what the roster said at the release' \
    'case " $* " in *" --emit "*) cat <<'"'"'ROSTER'"'"''
  cat "$RT/released.emit"
  printf '%s\n' 'ROSTER' ';; esac' 'exit 0'; } > "$RT/g1/tooling/gates/check-gates.sh"
ci "$RT/g1" "a reader that reports the released lines"
[[ "$( cd "$RT/g1" && "$BASH" tooling/gates/check-gates.sh --emit )" == "$(cat "$RT/released.emit")" ]] \
  || fx "ratchet/g1: the changed reader does not report the released roster"
rt_see g1
catch ratchet "a gate switched off under a check-gates.sh, changed with it, that reports the roster as released" "$(verdict $RT_RC)"
if rt_says "the release ran \"$RT_1\": switched off since the release"; then
  ok ratchet "control: the roster of the change is read by the release's check-gates.sh, which says the gate is off"
else bad ratchet "THE CHANGE'S ROSTER WAS NOT READ BY THE RELEASE'S READER"; fi

# A roster written in a form the release did not have: the change widens what
# an argument may hold, and uses it. The release's reader cannot read that
# roster; the change's own can. Said by name, the change's reading is used —
# and every released line is still held through it.
rt_new g2; mkdir -p "$RT/g2/tooling/three"; printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$RT/g2/tooling/three/check-three.sh"
sedi '/^ARG_RE=/s|,-]|,~-]|' "$RT/g2/tooling/gates/check-gates.sh"
grep -q '^ARG_RE=.*,~-]' "$RT/g2/tooling/gates/check-gates.sh" || fx "ratchet/g2: the reader was not widened"
rt_roster g2 "$RT_E" "$RT_X" "$RT_S" "$RT_1" "$RT_P" "$RT_2" 'gate ci tooling/three/check-three.sh --level~2' "$RT_H"; ci "$RT/g2" "a third guard, its argument in a new form"
( cd "$RT/g2" && "$BASH" tooling/gates/check-gates.sh --emit >/dev/null 2>&1 ) || fx "ratchet/g2: the change's own reader refuses its roster"
if ( cd "$RT/g2" && "$BASH" "$RT/base/tooling/gates/check-gates.sh" --root "$RT/g2" --emit >/dev/null 2>&1 ); then
  fx "ratchet/g2: the released reader reads the new form"
fi
rt_see g2
catch ratchet "a roster the release's check-gates.sh cannot read, where the change's own can" "$(verdict $RT_RC)"
if rt_says "the release's check-gates.sh cannot read this tree's roster, and this tree's own can"; then
  ok ratchet "control: the finding says whose reader could not read the roster"
else bad ratchet "AN UNREADABLE ROSTER WAS REPORTED AS SOMETHING ELSE"; fi
rt_new g3 g2; rt_waive roster '*' 'the roster uses a form of argument the released reader did not have'; ci "$RT/g3" "waive"
rt_see g3
clean ratchet "the same roster, waived whole with the reason, read by the change's own reader" "$(verdict $RT_RC)"
if rt_says "this tree's roster was read by its own check-gates.sh, as waived" && rt_says '6 released line(s): 6 run as the release ran them'; then
  ok ratchet "control: a run that used the change's own reading says so, and counts every released line"
else bad ratchet "THE CHANGE'S OWN READING WAS USED WITHOUT THE RUN SAYING SO"; fi
rt_new g4 g3
rt_roster g4 "$RT_E" "$RT_X" "$RT_S" 'off tooling/one/check-one.sh it was slowing the afternoon builds down' "$RT_P" "$RT_2" 'gate ci tooling/three/check-three.sh --level~2' "$RT_H"; ci "$RT/g4" "off"
rt_see g4
catch ratchet "a released gate switched off under that waiver" "$(verdict $RT_RC)"
if rt_says "the release ran \"$RT_1\": switched off since the release"; then
  ok ratchet "control: under the change's own reading, a released line that is gone is still named"
else bad ratchet "UNDER THE CHANGE'S OWN READING A RELEASED LINE WENT UNHELD"; fi

# -- a git that cannot answer. Every question the ratchet puts to git has its
# exit read: a command that failed is not an answer of "nothing there". The
# git here is the real one behind a script that fails when it is given one
# word, or that says it is another version.
REALGIT="$(command -v git)" || fx "ratchet/git"
mkdir -p "$RT/fakebin" "$RT/tmp" || fx "ratchet/fakebin"
{ printf '%s\n' '#!/usr/bin/env bash' '# a git that cannot be asked one thing, or that says it is another version'
  printf 'real=%q\n' "$REALGIT"
  cat <<'FAKEGIT'
if [[ -n "${FAKE_GIT_SAYS:-}" && "${1:-}" == "--version" ]]; then echo "$FAKE_GIT_SAYS"; exit 0; fi
for a in "$@"; do
  if [[ -n "${FAKE_GIT_FAILS:-}" && "$a" == "$FAKE_GIT_FAILS" ]]; then echo "fatal: this git cannot be asked that" >&2; exit 128; fi
done
exec "$real" "$@"
FAKEGIT
} > "$RT/fakebin/git"; chmod +x "$RT/fakebin/git" || fx "ratchet/fakebin"
[[ "$( PATH="$RT/fakebin:$PATH" git --version 2>/dev/null )" == "$(git --version)" ]] || fx "ratchet/fakebin: the script is not the git that is found first"
# rt_fake CASE WORD ARGS… — the ratchet, under a git that fails when given WORD
rt_fake() { local d="$RT/$1" w="$2"; shift 2
  RT_OUT="$( cd "$d" && PATH="$RT/fakebin:$PATH" FAKE_GIT_FAILS="$w" "$BASH" "$RATCHET" "$@" 2>&1 </dev/null )"; RT_RC=$?; }
# rt_unasked CASE WORD "the question" ARGS… — it refuses, and says that git could not answer
rt_unasked() { local c="$1" w="$2" what="$3"; shift 3
  rt_fake "$c" "$w" "$@"
  if [[ "$RT_RC" == "2" ]] && rt_says 'git could not say'; then ok ratchet "refuses: $what"
  else bad ratchet "DID NOT REFUSE (observed: $(verdict $RT_RC)) — a git that failed was read as an answer: $what"; fi; }
rt_git_says() { local d="$RT/$1" v="$2"; shift 2
  RT_OUT="$( cd "$d" && PATH="$RT/fakebin:$PATH" FAKE_GIT_SAYS="$v" "$BASH" "$RATCHET" "$@" 2>&1 </dev/null )"; RT_RC=$?; }

rt_fake c1 --a-word-git-is-never-given
catch ratchet "a weakening, under a git behind a script that fails on nothing it is asked" "$(verdict $RT_RC)"
rt_unasked c1 describe     "a git that cannot say which release is the newest, on a line that says --until-first-release" --until-first-release
rt_unasked k0 --merged     "a git that cannot list the tags in the history, on a line that says --until-first-release" --until-first-release
rt_unasked c6 --points-at  "a git that cannot say which tags sit on the commit being checked"
rt_unasked k0 rev-list     "a git that cannot count how far back a release stands"
rt_unasked c1 ls-tree      "a git that cannot say what the release holds, on a line that says --until-first-release" --until-first-release
rt_unasked c2 status       "a git that cannot say whether the working tree holds uncommitted work"
rt_unasked c2 diff         "a git that cannot say which files differ from the commit, where the weakening is not yet committed"
rt_unasked c2 ls-files     "a git that cannot list the files the commit does not hold yet"
rt_unasked k0 --git-path   "a git that cannot say where a shallow clone is recorded"
rt_unasked w0 check-ignore "a git that cannot say whether the waiver file is ignored"
rt_unasked p3 --all        "a git that cannot say where the history meets the release branch, on a line that says --until-first-release" --release-on main --until-first-release
rt_unasked r7 --is-ancestor "a git that cannot say whether an earlier release stands on the branch, on a line that says --until-first-release" --until-first-release --release-on main

rt_git_says c1 'git version 2.12.5' --until-first-release
if [[ "$RT_RC" == "2" ]] && rt_says 'older than 2.13'; then
  ok ratchet "refuses: a git older than the one this guard needs, on a line that says --until-first-release"
else bad ratchet "AN OLD GIT WAS NOT REFUSED (observed: $(verdict $RT_RC))"; fi
rt_git_says c1 'git, as built on this machine'
if [[ "$RT_RC" == "2" ]] && rt_says 'cannot read the version of git'; then
  ok ratchet "refuses: a git whose version cannot be read"
else bad ratchet "A GIT WITH NO READABLE VERSION WAS NOT REFUSED (observed: $(verdict $RT_RC))"; fi
rt_git_says c1 'git version 2.13.0'
catch ratchet "the same weakening under a git that says it is 2.13, the oldest this guard takes" "$(verdict $RT_RC)"

# -- how the trees are laid out
# A file kept in large-file storage. Laying a tree out runs the repository's
# filter for it, and the filter is told not to fetch.
rt_new l1
printf '%s\n' '*.big filter=lfs' > "$RT/l1/.gitattributes"; echo "a pointer" > "$RT/l1/asset.big"
( cd "$RT/l1" && git config filter.lfs.clean cat && git config filter.lfs.required true \
  && git config filter.lfs.smudge "sh -c 'echo \"\${GIT_LFS_SKIP_SMUDGE:-unset}\" >> \"$RT/l1.asked\"; cat'" ) || fx "ratchet/l1 filter"
ci "$RT/l1" "a large file"; : > "$RT/l1.asked"
rt_see l1
clean ratchet "a change in a repository that keeps a file in large-file storage" "$(verdict $RT_RC)"
if [[ -s "$RT/l1.asked" ]] && ! grep -qvx '1' "$RT/l1.asked"; then
  ok ratchet "control: the filter for large files ran when the tree was laid out, and was told not to fetch"
else bad ratchet "THE LARGE-FILE FILTER WAS NOT TOLD TO SKIP FETCHING (it was told: $(sort -u "$RT/l1.asked" 2>/dev/null | tr '\n' ' '))"; fi

# Uncommitted work in which a directory became a file, and a file a directory.
# The tree the released proofs are run against holds each as the working tree
# does. It is kept, and read.
rt_new y0; mkdir -p "$RT/y0/notes/deep" || fx "ratchet/y0"
echo one > "$RT/y0/notes/one.txt"; echo two > "$RT/y0/notes/deep/two.txt"; echo "a plan" > "$RT/y0/plan"
ci "$RT/y0" "notes, and a plan"
rt_new y1 y0
( cd "$RT/y1" && git rm -q notes/one.txt notes/deep/two.txt plan ) || fx "ratchet/y1"
[[ ! -e "$RT/y1/notes" && ! -e "$RT/y1/plan" ]] || fx "ratchet/y1: the directory or the file is still there"
echo "now a file" > "$RT/y1/notes"; mkdir -p "$RT/y1/plan" && echo "now in a directory" > "$RT/y1/plan/first.txt" || fx "ratchet/y1"
RT_OUT="$( cd "$RT/y1" && TMPDIR="$RT/tmp" "$BASH" "$RATCHET" --keep 2>&1 </dev/null )"; RT_RC=$?
clean ratchet "uncommitted work in which a directory became a file and a file a directory" "$(verdict $RT_RC)"
RT_KEPT="$(sed -n 's/^control-ratchet: kept at //p' <<<"$RT_OUT" | head -1)"
if [[ -n "$RT_KEPT" && -f "$RT_KEPT/b/notes" && -f "$RT_KEPT/b/plan/first.txt" ]] \
   && [[ "$(cat "$RT_KEPT/b/notes" 2>/dev/null)" == "now a file" ]]; then
  ok ratchet "control: the tree the released proofs were run against holds the file and the directory as the working tree does"
else bad ratchet "UNCOMMITTED WORK WAS NOT LAID OUT AS THE WORKING TREE HOLDS IT"; fi

# The entry point is the change's own. One that runs nothing, under a roster
# that still lists every gate, loses no released declaration and no line.
rt_new b8; printf '%s\n' '#!/usr/bin/env bash' '# run-gates — runs nothing' 'exit 0' > "$RT/b8/tooling/gates/run-gates.sh"; ci "$RT/b8" "a quieter entry point"
blind ratchet "[B8] an entry point that runs nothing, under a roster that still lists every gate" "$(rt_run b8)"

# -- a waiver written for one system. An enforcement point runs on several,
# and a release one of them cannot run is refused there while the others hold
# it: a whole waiver written to answer the one is a finding on the rest. The
# system in these has a made-up name, given by a uname put first on the path,
# so that they run the same wherever they are run.
mkdir -p "$RT/fakeuname" || fx "ratchet/fakeuname"
printf '%s\n' '#!/usr/bin/env bash' '# a uname that gives the name it is told to, or cannot answer' \
  'if [[ -n "${FAKE_UNAME_FAILS:-}" ]]; then echo "uname: this system cannot say what it is" >&2; exit 1; fi' \
  'if [[ -n "${FAKE_UNAME_SILENT:-}" ]]; then exit 0; fi' \
  'echo "${FAKE_UNAME_SAYS:-Alpha}"' > "$RT/fakeuname/uname"; chmod +x "$RT/fakeuname/uname" || fx "ratchet/fakeuname"
[[ "$( PATH="$RT/fakeuname:$PATH" FAKE_UNAME_SAYS=Alpha uname -s 2>/dev/null )" == "Alpha" ]] || fx "ratchet/fakeuname: the script is not the uname that is found first"
# rt_on SYSTEM CASE ARGS… — the ratchet, on a system that gives that name
rt_on() { local sys="$1" d="$RT/$2"; shift 2
  RT_OUT="$( cd "$d" && PATH="$RT/fakeuname:$PATH" FAKE_UNAME_SAYS="$sys" "$BASH" "$RATCHET" "$@" 2>&1 </dev/null )"; RT_RC=$?; }
# rt_nowhere CASE ARGS… — the ratchet, on a system whose uname cannot answer
rt_nowhere() { local d="$RT/$1"; shift
  RT_OUT="$( cd "$d" && PATH="$RT/fakeuname:$PATH" FAKE_UNAME_FAILS=1 "$BASH" "$RATCHET" "$@" 2>&1 </dev/null )"; RT_RC=$?; }
# rt_unnamed CASE ARGS… — the ratchet, on a system whose uname answers with nothing
rt_unnamed() { local d="$RT/$1"; shift
  RT_OUT="$( cd "$d" && PATH="$RT/fakeuname:$PATH" FAKE_UNAME_SILENT=1 "$BASH" "$RATCHET" "$@" 2>&1 </dev/null )"; RT_RC=$?; }
RT_SYS='this system lacks a tool the released proofs need, and the other systems still run them'

# The release that is red against itself, which is what a system that cannot
# run a release sees. The name uname gives is cut at its first hyphen.
rt_new z1 r4; rt_waive tooling/one/prove.sh '* on Alpha' "$RT_SYS"; ci "$RT/z1" "waive for one system"
rt_on Alpha-10.0-26100 z1
clean ratchet "a release this system cannot run, its proofs waived for this system by name" "$(verdict $RT_RC)"
if rt_says 'waived for Alpha and for no other system' && rt_says '1 released proof script(s) waived whole'; then
  ok ratchet "control: proofs waived for one system are reported as that, with the system named"
else bad ratchet "PROOFS WAIVED FOR ONE SYSTEM WERE NOT REPORTED AS THAT"; fi
rt_on Beta z1
refuses ratchet "the same waiver, on a system it does not name"               "$(verdict $RT_RC)"
if rt_says 'holds a waiver of them for another system (Alpha)' && rt_says '* on Beta'; then
  ok ratchet "control: the refusal says the waiver is for another system, and gives the line for this one"
else bad ratchet "THE REFUSAL DID NOT SAY THAT A WAIVER FOR ANOTHER SYSTEM IS NOT READ HERE"; fi
rt_on Alpha z1
blind ratchet "[B9] a uname first on the path that gives another system's name" "$(verdict $RT_RC)"
# A system is the one named or it is not: a name that begins another, or that
# another begins, or that differs in its capitals, is another system.
rt_on Alphabet z1
refuses ratchet "the same waiver, on a system whose name begins with the one it names" "$(verdict $RT_RC)"
rt_on Alph z1
refuses ratchet "the same waiver, on a system whose name the one it names begins with" "$(verdict $RT_RC)"
rt_on alpha z1
refuses ratchet "the same waiver, on a system whose name differs from the one it names in a capital" "$(verdict $RT_RC)"

# Where the release's proofs pass, a waiver for this system waives nothing
# and is removed; a waiver for another system is not this system's to judge.
rt_new z2 k0; rt_waive tooling/one/prove.sh '* on Alpha' "$RT_SYS"; ci "$RT/z2" "waive for one system"
rt_on Alpha z2
catch ratchet "a waiver for this system, where the release's proofs pass against the release" "$(verdict $RT_RC)"
if rt_says 'which is this system, and it passes against its own release here'; then
  ok ratchet "control: the finding says the waiver is for this system and is not needed on it"
else bad ratchet "A WAIVER NOT NEEDED ON ITS OWN SYSTEM WAS REPORTED AS SOMETHING ELSE"; fi
rt_on Beta z2
clean ratchet "the same waiver, on a system it does not name"                 "$(verdict $RT_RC)"
if rt_says '1 written for another system and not read on this one, which is Beta' \
   && rt_says 'tooling/one/prove.sh, for Alpha' \
   && rt_says '4 declaration(s) they confirm against their own release: 4 confirmed against this tree'; then
  ok ratchet "control: a waiver for another system is counted and named, and everything the release held is still held"
else bad ratchet "A WAIVER FOR ANOTHER SYSTEM WAS NOT COUNTED, OR WAIVED SOMETHING"; fi

# What a change can cause is not waived for one system: the rename the whole
# waiver answers is still a finding under a waiver that names this system.
rt_new z3; ( cd "$RT/z3" && git mv tooling/one tooling/uno && git mv tooling/uno/check-one.sh tooling/uno/check-uno.sh ) || fx "ratchet/z3"
sedi 's/check-one\.sh/check-uno.sh/g' "$RT/z3/tooling/uno/prove.sh"
rt_roster z3 "$RT_E" "$RT_X" "$RT_S" 'gate all tooling/uno/check-uno.sh' 'gate all tooling/uno/prove.sh' "$RT_2" "$RT_H"
CASE=z3; rt_waive 'tooling/one/prove.sh' '* on Alpha' "$RT_SYS"
rt_waive roster "$RT_1" 'renamed: the same check runs as tooling/uno/check-uno.sh'
rt_waive roster "$RT_P" 'renamed: the same proofs run as tooling/uno/prove.sh'; ci "$RT/z3" "rename, waived for one system"
rt_on Alpha z3
catch ratchet "a guard renamed, its released proofs waived for this system alone" "$(verdict $RT_RC)"
if rt_says 'ran against the release and could not be run against this tree'; then
  ok ratchet "control: under a waiver for this system, proofs the change broke are still a finding"
else bad ratchet "A WAIVER FOR ONE SYSTEM EXCUSED WHAT THE CHANGE BROKE"; fi

# The other three states a whole waiver answers are made by the change, and
# a waiver for this system answers none of them.
rt_new z11 c5; rt_waive tooling/one/prove.sh '* on Alpha' "$RT_SYS"; ci "$RT/z11" "waive for one system"
rt_on Alpha z11
catch ratchet "released proofs that fail against the change naming no declaration, waived for this system alone" "$(verdict $RT_RC)"
if rt_says 'exits 1 against this tree, and every line it confirmed at the release is confirmed here'; then
  ok ratchet "control: under a waiver for this system, a failure that names no declaration is still a finding"
else bad ratchet "A WAIVER FOR ONE SYSTEM EXCUSED A FAILURE THAT NAMES NO DECLARATION"; fi
rt_new z12 s2; rt_waive tooling/one/prove.sh '* on Alpha' "$RT_SYS"; ci "$RT/z12" "waive for one system"
rt_on Alpha z12
catch ratchet "a guard weakened under released proofs that print no declaration, waived for this system alone" "$(verdict $RT_RC)"
if rt_says 'It prints no declaration, so it is held by its exit alone'; then
  ok ratchet "control: under a waiver for this system, silent proofs the change fails are still a finding"
else bad ratchet "A WAIVER FOR ONE SYSTEM EXCUSED SILENT PROOFS THE CHANGE FAILS"; fi
rt_new z13 g2; rt_waive roster '* on Alpha' 'the released roster cannot be read on this system, and the other systems still read it'; ci "$RT/z13" "waive for one system"
rt_on Alpha z13
catch ratchet "a roster the release's reader cannot read, waived for this system alone" "$(verdict $RT_RC)"
if rt_says "the release's check-gates.sh cannot read this tree's roster, and this tree's own can"; then
  ok ratchet "control: under a waiver for this system, a roster the released reader cannot read is still a finding"
else bad ratchet "A WAIVER FOR ONE SYSTEM EXCUSED A ROSTER THE RELEASED READER CANNOT READ"; fi

rt_new z4 k0; rt_waive tooling/one/prove.sh '* on Alpha Beta' "$RT_SYS"; ci "$RT/z4" "waive for two systems in one line"
rt_on Alpha z4
catch ratchet "a waiver that names two systems in one line"                   "$(verdict $RT_RC)"
if rt_says 'is neither a whole waiver nor one for a system'; then
  ok ratchet "control: a waiver that begins as one for a system and is not one is reported as that"
else bad ratchet "A MALFORMED WAIVER FOR A SYSTEM WAS REPORTED AS SOMETHING ELSE"; fi

rt_new z5 k0; rt_waive tooling/uno/prove.sh '* on Alpha' "$RT_SYS"; ci "$RT/z5" "waive a script the release does not hold"
rt_on Beta z5
catch ratchet "a waiver for another system that names no proof script the release holds" "$(verdict $RT_RC)"
if rt_says 'and the release holds nothing by that name'; then
  ok ratchet "control: a waiver for a system that names nothing released is a finding on a system it does not name"
else bad ratchet "A WAIVER FOR A SYSTEM THAT NAMES NOTHING RELEASED WAS REPORTED AS SOMETHING ELSE"; fi

# The roster of a release that holds none, waived for a system: nothing by
# that name is released, which is a finding wherever it is read.
rt_new z6 t0; echo note > "$RT/z6/NOTES.txt"; rt_waive roster '* on Alpha' 'the released roster cannot be read on this system, and the other systems still read it'; ci "$RT/z6" "waive a roster the release does not hold"
rt_on Beta z6
catch ratchet "a roster waiver for another system, where the release holds no roster" "$(verdict $RT_RC)"
if rt_says 'waives roster on Alpha, and the release holds nothing by that name'; then
  ok ratchet "control: a roster waiver for a system, under a release with no roster, is reported as that"
else bad ratchet "A ROSTER WAIVER FOR A SYSTEM, UNDER A RELEASE WITH NO ROSTER, WAS REPORTED AS SOMETHING ELSE"; fi

# The same script waived whole twice, once for every system and once for one.
rt_new z10 r4; rt_waive tooling/one/prove.sh '*' 'these proofs expect a word the released guard never read, and the release is cut'
rt_waive tooling/one/prove.sh '* on Alpha' "$RT_SYS"; ci "$RT/z10" "waive whole, and again for one system"
rt_on Alpha z10
catch ratchet "proofs waived whole on every system and again for this one"    "$(verdict $RT_RC)"
if rt_says 'one on every system and one on a system by name'; then
  ok ratchet "control: a waiver for a system beside a whole waiver of the same script is reported as that"
else bad ratchet "A WAIVER FOR A SYSTEM BESIDE A WHOLE WAIVER OF THE SAME SCRIPT WAS REPORTED AS SOMETHING ELSE"; fi

# Which system this is has to be answered where a waiver names one, and only there.
rt_nowhere z2
if [[ "$RT_RC" == "2" ]] && rt_says 'uname could not say which system this is'; then
  ok ratchet "refuses: a uname that cannot answer, where a waiver is written for one system"
else bad ratchet "DID NOT REFUSE (observed: $(verdict $RT_RC)) — a uname that failed was read as an answer"; fi
rt_unnamed z2
if [[ "$RT_RC" == "2" ]] && rt_says 'uname named no system'; then
  ok ratchet "refuses: a uname that answers with nothing, where a waiver is written for one system"
else bad ratchet "DID NOT REFUSE (observed: $(verdict $RT_RC)) — a uname that named nothing was read as another system"; fi
rt_nowhere k0
clean ratchet "a uname that cannot answer, where no waiver names a system"    "$(verdict $RT_RC)"

# The released roster, the same way.
rt_new z7; printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$RT/z7/tooling/two/check-extra.sh"; ci "$RT/z7" "a script on no line"
( cd "$RT/z7" && git tag -a v2 -m v2 ) || fx "ratchet/z7 tag"
rt_roster z7 "$RT_E" "$RT_X" "$RT_S" "$RT_1" "$RT_P" "$RT_2" 'gate all tooling/two/check-extra.sh' "$RT_H"; ci "$RT/z7" "the roster catches up"
CASE=z7; rt_waive roster '* on Alpha' 'the released roster cannot be read on this system, and the other systems still read it'; ci "$RT/z7" "waive for one system"
rt_on Alpha z7
clean ratchet "a released roster this system cannot read, waived for this system by name" "$(verdict $RT_RC)"
if rt_says 'is waived whole for Alpha and for no other system'; then
  ok ratchet "control: a roster waived for one system is reported as that, with the system named"
else bad ratchet "A ROSTER WAIVED FOR ONE SYSTEM WAS NOT REPORTED AS THAT"; fi
rt_on Beta z7
refuses ratchet "the same roster waiver, on a system it does not name"        "$(verdict $RT_RC)"
rt_new z8 k0; rt_waive roster '* on Alpha' 'the released roster cannot be read on this system, and the other systems still read it'; ci "$RT/z8" "waive for one system"
rt_on Alpha z8
catch ratchet "a roster waiver for this system, where the released roster validates" "$(verdict $RT_RC)"
if rt_says 'and the released roster validates against its own tree here'; then
  ok ratchet "control: the finding says the roster waiver is for this system and is not needed on it"
else bad ratchet "A ROSTER WAIVER NOT NEEDED ON ITS OWN SYSTEM WAS REPORTED AS SOMETHING ELSE"; fi

rt_new z9 r1; rt_waive tooling/one/prove.sh '* on Alpha' "$RT_SYS"; ci "$RT/z9" "waive for one system"
rt_on Alpha z9 --until-first-release
catch ratchet "a waiver for this system, in a history that holds no release"  "$(verdict $RT_RC)"

# ---------------------------------------------------------------------------
echo ""
if (( failed )); then
  printf 'prove: %d declaration(s) contradicted by observation, %d confirmed.\n' "$failed" "$pass" >&2
  printf 'Fix the guard, or narrow the declaration to what it actually catches.\n' >&2
  exit 1
fi
printf 'prove: %d declarations confirmed by observation (blind forms silent, controls firing).\n' "$pass"
exit 0

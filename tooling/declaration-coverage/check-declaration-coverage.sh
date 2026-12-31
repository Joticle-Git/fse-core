#!/usr/bin/env bash
# ============================================================================
# check-declaration-coverage — every declared blind form is accounted for
# ----------------------------------------------------------------------------
# Universal Standing Order 14 clause 4 obliges a guard that keys on a name, a
# spelling, or source text to state the form it cannot see, and to carry the
# known violation it is proven against. This checks the second half, which until
# SESSION_25 nothing checked at all.
#
# The audit that prompted it: 50 blind forms declared across the guard set, 21
# with a planted proof. Twenty-nine claims nobody had tested. Two guards —
# notification-gate and path-sanitizer — declared five each and proved none.
#
# The deeper defect was not the count. Some declared forms CANNOT be planted:
# "the session itself", "anything outside the working tree", "a client
# configured to ignore ignore-files". Those are real blindnesses that no fixture
# can reproduce, and removing them would be worse than leaving them unproven,
# because the blindness is true. But "unproven because untestable" and "unproven
# because nobody tried" read identically in a file, and a reader cannot tell them
# apart. That indistinguishability is what this check removes.
#
# THE SCHEME
#
# Each declared blind form carries a tag, unique within its guard:
#
#   #   - [B1] a credential in a file not shaped like one. The list above is a
#   #     list of names ...
#
# and resolves one of exactly two ways:
#
#   PROVEN      prove.sh carries a declaration whose text begins with the same
#               tag, so the form has a fixture and the fixture is run.
#   UNPROVABLE  the tag itself states why no fixture can exist:
#
#   #   - [B4 unprovable: the condition exists outside any repository] a session
#   #     that writes outside the root and commits nothing ...
#
# An untagged blind form is a finding. A tag that is neither proven nor marked
# unprovable is a finding. An unprovable marker with no reason after the colon
# is a finding — "unprovable" asserted without argument is the same move as a
# restated invariant, and USO 18 already rules on that.
#
# Blind spot (USO 14):
#   - [B1 unprovable: judging whether a fixture is faithful to the claim it cites
#     is a semantic question, and a fixture asserting faithfulness would beg it] a tag that is proven by a fixture which does not actually exercise
#     the declared form. This reads tags, not fixtures: it verifies that a proof
#     was written for each claim, never that the proof is faithful to it. The
#     fixtures themselves are checked by being run, which is prove.sh's job.
#   - [B2 unprovable: a form nobody wrote down cannot be planted, since planting it
#     is writing it down] a blind form nobody wrote down. The deepest limit here, and it is the
#     same shape as the thing it checks: this audits declarations against proofs
#     and cannot audit a guard against reality. SESSION_25 found two such forms
#     in workspace-boundary by testing the guard, not by reading it.
#   - [B3 unprovable: the marker's truth is a claim about the world, not about
#     the file] an "unprovable" reason that is wrong — a form that could in fact
#     be planted by someone who thought harder. No check can referee that; a
#     reviewer can.
#   - [B4] a guard whose header uses a different comment style entirely and is
#     therefore read as declaring nothing. Mitigated by failing when a guard
#     declares no blind forms at all, which is itself suspicious for a guard that
#     keys on text.
#   - [B5] a guard this check does not recognise as one. A guard is found by the
#     name of its script — check-*.sh, or pre-push.sh — and a directory whose
#     script is named anything else is skipped without a word. fse-doctor is
#     one: its blind forms are stated in its README and are not held to this
#     scheme. Found in SESSION_26 by reading how this check finds a guard; the
#     count it printed had been one short of the directories all along.
#
# Usage:  check-declaration-coverage.sh [--root PATH] [--guard NAME]
# Exit:   0 every declared form proven or justified | 1 finding | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ROOT=""; ONLY=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)  ROOT="${2:-}"; shift 2 ;;
    --guard) ONLY="${2:-}"; shift 2 ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "declaration-coverage: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "declaration-coverage: not inside a git repository" >&2; exit 2; }
fi
TOOLING="$ROOT/tooling"
PROVE="$TOOLING/blind-spot-proofs/prove.sh"
[[ -d "$TOOLING" ]] || { echo "declaration-coverage: no tooling/ under $ROOT" >&2; exit 2; }
[[ -r "$PROVE" ]]   || { echo "declaration-coverage: cannot read $PROVE" >&2; exit 2; }

# tags prove.sh claims, as "<guard>/<tag>"
# A fixture may be &&-chained rather than sitting at the start of its line, so the
# call is matched anywhere. An early draft anchored to ^ and reported a tagged,
# running fixture as missing — the check's own first false finding.
PROVEN="$(grep -oE '(blind|catch|clean|ok) +[a-z-]+ +"\[[A-Z][0-9]+\]' "$PROVE" 2>/dev/null \
          | sed -E 's/(blind|catch|clean|ok) +([a-z-]+) +"\[([A-Z][0-9]+)\]/\2\/\3/' | sort -u)"

guards=0; forms=0; proven=0; unprov=0; findings=()
TAG_RE='\[([A-Z][0-9]+)([^]]*)\]'      # held in a variable: bash 3.2 parses it reliably there

for d in "$TOOLING"/*/; do
  name="$(basename "$d")"
  [[ "$name" == "blind-spot-proofs" ]] && continue
  [[ -n "$ONLY" && "$name" != "$ONLY" ]] && continue
  src="$(ls "$d"check-*.sh "$d"pre-push.sh 2>/dev/null | head -1)"
  [[ -n "$src" && -r "$src" ]] || continue
  guards=$((guards+1))

  # a guard's declared forms: its own header, else its README's "cannot see" section
  # Declarations are joined to one logical line each: a `#   - ` opener plus its
  # `#     ` continuations. An early draft read only the opener, so a tag whose
  # text wrapped — `[B3 unprovable: ...` with the `]` on the next line — parsed
  # as untagged. The check found that in its own header, which is the behaviour
  # wanted, but it found it as the wrong finding.
  decl="$(sed -n '/[Bb]lind spot/,/^# Usage/p' "$src" 2>/dev/null | awk '
    /^#   - / { if (buf != "") print buf; buf = $0; next }
    /^#     / { if (buf != "") { sub(/^#     /, " ", $0); buf = buf $0 } ; next }
    { if (buf != "") { print buf; buf = "" } }
    END { if (buf != "") print buf }')"
  if [[ -z "$decl" && -r "$d/README.md" ]]; then
    decl="$(sed -n '/## What this cannot see/,/^## [^W]/p' "$d/README.md" 2>/dev/null | awk '
      /^- / { if (buf != "") print buf; buf = $0; next }
      /^  [^ ]/ { if (buf != "") buf = buf " " $0 ; next }
      { if (buf != "") { print buf; buf = "" } }
      END { if (buf != "") print buf }')"
  fi
  if [[ -z "$decl" ]]; then
    findings+=("$name declares no blind form in any recognised style — a guard that keys on text and sees everything is a claim in itself")
    continue
  fi

  # the proof label this guard's declarations use in prove.sh
  label="$(awk -v s="$name" '/^echo "[a-z]/{c=$0; gsub(/echo "|"/,"",c)} c==s && match($0,/^ *(blind|catch|clean|ok) +[a-z-]+/){split(substr($0,RSTART,RLENGTH),a," "); print a[2]; exit}' "$PROVE")"

  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    forms=$((forms+1))
    if [[ ! "$line" =~ $TAG_RE ]]; then
      snip="$(printf '%s' "$line" | sed -E 's/^(#   )?- +//' | cut -c1-58)"
      findings+=("$name has an untagged blind form: \"$snip...\"")
      continue
    fi
    tag="${BASH_REMATCH[1]}"; rest="${BASH_REMATCH[2]}"
    if [[ "$rest" == *unprovable* ]]; then
      reason="${rest#*unprovable}"; reason="${reason#:}"
      reason="${reason#"${reason%%[![:space:]]*}"}"
      if (( ${#reason} < 15 )); then
        findings+=("$name [$tag] is marked unprovable with no reason given — asserting unprovability without argument is the move USO 18 rules on")
      else
        unprov=$((unprov+1))
      fi
      continue
    fi
    if [[ -z "$label" ]]; then
      findings+=("$name [$tag] has no proof: prove.sh carries no section for this guard at all")
      continue
    fi
    if grep -qx "$label/$tag" <<< "$PROVEN"; then
      proven=$((proven+1))
    else
      findings+=("$name [$tag] is declared but neither planted in prove.sh nor marked unprovable")
    fi
  done <<< "$decl"
done

if (( guards == 0 )); then
  echo "declaration-coverage: no guards found under $TOOLING — refusing to report green" >&2
  exit 2
fi

if ((${#findings[@]})); then
  echo "declaration-coverage: ${#findings[@]} declared form(s) unaccounted for across $guards guard(s)" >&2
  for f in "${findings[@]}"; do echo "  FAIL: $f" >&2; done
  echo "" >&2
  echo "USO 14 clause 4: a declared blind form carries the known violation it is proven" >&2
  echo "against. Plant it in prove.sh under a matching [tag], or mark the tag" >&2
  echo "[Bn unprovable: <why no fixture can exist>] so a reader can tell the two apart." >&2
  exit 1
fi

echo "declaration-coverage: $guards guard(s), $forms declared form(s) — $proven planted, $unprov justified unprovable, 0 unaccounted"
exit 0

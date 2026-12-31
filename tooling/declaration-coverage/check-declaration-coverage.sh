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
#   PROVEN      a proof script carries a declaration whose text begins with the
#               same tag, so the form has a fixture and the fixture is run. The
#               proof script is the harness, tooling/blind-spot-proofs/prove.sh,
#               under the section named for the guard's directory — or a script
#               named prove.sh in the guard's own directory. The second is
#               where a project's own check keeps its proofs: the harness is a
#               file a project carries and does not edit, and until SESSION_26
#               said so a project could add a section to it. A proof beside
#               one guard does not count for another.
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
# Every run ends with one line that says what was read: the guards and how many
# carry a control, the forms declared, planted, justified and unaccounted for,
# and the directories not read. On a run with findings it is the last line on
# standard error.
#
# A CONTROL FOR EVERY GUARD
#
# The scheme above accounts for what a guard cannot see. It does not show that
# the guard sees anything: a blind form stays silent when the guard is replaced
# by a script that checks nothing. So each guard read here also has at least
# one control — a `catch`, the guard seen firing on a violation that was
# planted — in the section of the harness named for its directory, under the
# label its declarations use there, or in the prove.sh beside it. A guard
# with none is a finding. USO 14: an enforcement
# artifact is observed failing on a known violation before it is trusted to
# pass. tooling/control-ratchet holds a later change to what a release proved,
# and a control is the one proof that stops passing when a guard is weakened.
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
#     script is named anything else is not read. The closing line names each
#     such directory; it cannot say whether what stands in one is a guard.
#     fse-doctor is one: its blind forms are stated in its README and are not
#     held to this scheme. Found in SESSION_26 by reading how this check finds
#     a guard; the count it printed had been one short of the directories all
#     along, and through 1.13.1 it said nothing of the ones it had not read.
#   - [B6] a proof that is written and never run. This reads that a declaration
#     stands in a proof script, never that the script reaches it: one that
#     exits first still counts, and so does a proof script switched off on the
#     roster. Whether a proof runs is the roster's matter, where a script that
#     is off says why.
#   - [B7] a blind-spot block written below the header. Declarations are read
#     from the comment block at the top of the script, down to the first line
#     that is not a comment, and one written further down is not read. Until
#     SESSION_26 it was, and with it the header a script holds for another
#     script it writes: the rehearsal writes a project's check, and that
#     check's declared form was counted as the rehearsal's own.
#   - [B8] a second guard in one directory. A guard's header is read from the
#     first script its directory holds under a name this check knows, and
#     proofs and controls are counted for the directory. A second guard beside
#     a proven one is covered by its neighbour: its declarations are not read
#     and it needs no control of its own. No directory in this repository
#     holds two. Stated in SESSION_27; it had been so from the start.
#
# Usage:  check-declaration-coverage.sh [--root PATH] [--guard NAME]
# Exit:   0 every declared form proven or justified, and every guard carries a
#         control | 1 finding | 2 cannot run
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

guards=0; noctl=0; forms=0; proven=0; beside_n=0; unprov=0; findings=(); notread=()
TAG_RE='\[([A-Z][0-9]+)([^]]*)\]'      # held in a variable: bash 3.2 parses it reliably there

for d in "$TOOLING"/*/; do
  name="$(basename "$d")"
  [[ "$name" == "blind-spot-proofs" ]] && continue
  [[ -n "$ONLY" && "$name" != "$ONLY" ]] && continue
  src="$(ls "$d"check-*.sh "$d"pre-push.sh 2>/dev/null | head -1)"
  [[ -n "$src" && -r "$src" ]] || { notread+=("$name"); continue; }
  guards=$((guards+1))

  # A proof script of the guard's own, beside it: where a project's own check
  # keeps its proofs. Its tags are taken whatever label its declarations use.
  # The file stands in the guard's directory, and that is what ties the two.
  beside=""
  if [[ -r "${d}prove.sh" ]]; then
    beside="$(grep -oE '(blind|catch|clean|ok) +[a-z-]+ +"\[[A-Z][0-9]+\]' "${d}prove.sh" 2>/dev/null \
              | sed -E 's/.*"\[([A-Z][0-9]+)\]$/\1/' | sort -u)"
  fi

  # a guard's declared forms: its own header, else its README's "cannot see" section
  # Declarations are joined to one logical line each: a `#   - ` opener plus its
  # `#     ` continuations. An early draft read only the opener, so a tag whose
  # text wrapped — `[B3 unprovable: ...` with the `]` on the next line — parsed
  # as untagged. The check found that in its own header, which is the behaviour
  # wanted, but it found it as the wrong finding.
  # The header is the comment block at the top, down to the first line that is
  # not a comment. Nothing below it is read: a script that writes another
  # script holds the other's header as text.
  decl="$(awk 'NR > 1 && !/^#/ { exit } /[Bb]lind spot/ { on = 1 } on { print } on && /^# Usage/ { on = 0 }' "$src" 2>/dev/null | awk '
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

  # A control: the guard seen firing on a planted violation. Counted as the
  # declarations are — as text, in the harness under this guard's label, or in
  # the prove.sh beside it under any.
  controls=0
  if [[ -n "$label" ]]; then
    controls="$(grep -cE "(^|[^A-Za-z0-9_\$])catch +$label +\"" "$PROVE" 2>/dev/null)" || controls=0
  fi
  if [[ -r "${d}prove.sh" ]]; then
    more="$(grep -cE '(^|[^A-Za-z0-9_$])catch +[a-z-]+ +"' "${d}prove.sh" 2>/dev/null)" || more=0
    controls=$(( ${controls:-0} + ${more:-0} ))
  fi
  if (( ${controls:-0} == 0 )); then
    noctl=$((noctl+1))
    findings+=("$name has no control: nothing in its section of the harness, and nothing in a prove.sh beside it, shows it firing on a planted violation")
  fi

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
    if [[ -n "$beside" ]] && grep -qx "$tag" <<< "$beside"; then
      proven=$((proven+1)); beside_n=$((beside_n+1))
      continue
    fi
    if [[ -z "$label" ]]; then
      if [[ -r "${d}prove.sh" ]]; then
        findings+=("$name [$tag] is declared, and the prove.sh beside the guard does not plant it; the harness carries no section for this guard")
      else
        findings+=("$name [$tag] has no proof: the harness carries no section for this guard, and no prove.sh stands beside it")
      fi
      continue
    fi
    if grep -qx "$label/$tag" <<< "$PROVEN"; then
      proven=$((proven+1))
    else
      findings+=("$name [$tag] is declared but neither planted in a proof script nor marked unprovable")
    fi
  done <<< "$decl"
done

if (( guards == 0 )); then
  echo "declaration-coverage: no guards found under $TOOLING — refusing to report green" >&2
  exit 2
fi

# What was read and what was not, said as the last line of every run, whichever
# way the run ends. A directory that holds no script named the way a guard is
# named was not opened, and a line that did not say so would cover it. Until
# 1.15.0 a run with findings named those directories on its first line, counted
# nothing, and ended on advice: the run that most needs reading was the one
# that did not say what it had read.
NOTREAD=""
if [[ -z "$ONLY" ]] && ((${#notread[@]})); then
  NOTREAD="; not read, holding no script named check-*.sh or pre-push.sh: ${notread[*]}"
fi
BESIDE=""
(( beside_n )) && BESIDE=" ($beside_n of them in a prove.sh beside the guard)"
if (( noctl )); then CTL="$((guards - noctl)) with a control"; else CTL="each with a control"; fi
ACCOUNT="declaration-coverage: $guards guard(s), $CTL; $forms declared form(s) — $proven planted$BESIDE, $unprov justified unprovable, $((forms - proven - unprov)) unaccounted$NOTREAD"

if ((${#findings[@]})); then
  echo "declaration-coverage: ${#findings[@]} finding(s) across $guards guard(s)" >&2
  for f in "${findings[@]}"; do echo "  FAIL: $f" >&2; done
  echo "" >&2
  echo "USO 14 clause 4: a declared blind form carries the known violation it is proven" >&2
  echo "against. Plant it under a matching [tag] — in the harness for a guard that ships" >&2
  echo "with it, in a prove.sh beside the guard for a project's own — or mark the tag" >&2
  echo "[Bn unprovable: <why no fixture can exist>] so a reader can tell the two apart." >&2
  echo "USO 14 also asks that a guard be observed failing on a known violation before it" >&2
  echo "is trusted to pass: each guard carries at least one control, a catch, in the same place." >&2
  echo "" >&2
  echo "$ACCOUNT" >&2
  exit 1
fi

echo "$ACCOUNT"
exit 0

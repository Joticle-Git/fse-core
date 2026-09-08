NOTIFICATION — Session Custody, Count Provenance, and the blind-spot clause
Filed: 2026-09-07
Session: SESSION_14
Session shape: heavy (methodology block edit + version event)

INTENT

Three rule changes, measured together because they were found together, each
against an existing fse-core surface that was counted before any text was
proposed.

  1. Universal Standing Order 14 gains a fourth clause. Clauses 2 and 3 govern
     the guard that does not run, or runs on nothing. They do not reach the
     guard that runs, has a non-empty subject set, and passes the known
     violation it was proven against — while blind to the same construct
     written in another form. Clause 4 requires a guard that must key on a
     name, a spelling, or source text to state the form it cannot see, and to
     ship with a known violation written in that form. It does not forbid
     name-keying, which would be unsatisfiable; it forbids the unstated blind
     spot.

  2. Universal Standing Order 15, Session Custody. The session protocol
     assumed a single writer and never said so. Custody is taken by claiming
     the session identifier in the living state file before any other write;
     VERIFY names the commit it was taken at; a measurement carried out of the
     phase that produced it is re-derived or restated as of that commit. The
     failure needs no second person — one operator with two windows is two
     writers and one author, and every signal that would otherwise expose the
     collision reports agreement.

  3. Universal Standing Order 16, Count Provenance. A count written in prose
     either points at the source holding the fact, or carries the session it
     was derived at and states what it counts. Pointing is preferred: a roll
     that names its members has no number to rot.

Each is stated in the abstract. Where an incident is referenced it is an
anonymous observed instance; no holding, project, client, or portfolio value
appears in any text this arc adds.

PLACEMENT

  FSE.md                                     methodology block — the roll
  templates/FSE.md                           methodology block mirror
  FSE_STATE.md, templates/FSE_STATE.md       two-write protocol (USO 15)
  templates/FSE.md, templates/FSE_STATE.md,
  templates/FSE_DISCOVERY.md, FSE_DISCOVERY.md
                                             warning-baseline single holder
                                             (USO 16 self-application)
  tooling/fse-doctor/README.md               blind-spot column; stale count
  tooling/secret-scan/README.md              blind-spot section
  tooling/block-parity/check-block-parity.sh blind-spot header
  tooling/blind-spot-proofs/prove.sh         NEW — the known violations
  README.md                                  roll 14 -> 16; portfolio count
  VERSION, CHANGELOG.md                      version event

PROTECTIONS

  - The FSE START ... FSE END blocks stay byte-identical in root and template.
    Verified by tooling/block-parity/check-block-parity.sh after every edit.
  - Standing-order numbers are never reused. The roll reads 1..16 with 2
    withdrawn, and 15 and 16 were written in one edit so no intermediate
    state published a numbering hole.
  - Each new rule states what it obliges and what evidence satisfies it. A
    rule with no satisfying evidence is a sentence, not a rule.
  - Each rule lands satisfied by this repository, or it does not land. Clause
    4 is satisfied by tooling/blind-spot-proofs/prove.sh, which plants a known
    violation in all 31 declared forms and asserts every blind form stays
    silent and every paired control fires. USO 16 is satisfied by the four
    warning-baseline files and the fse-doctor scope note. USO 15 is satisfied
    by this session's own claim and VERIFY hash, with one recorded shortfall
    (see SCOPE).
  - No holding, codename, client, or portfolio specific enters fse-core.

SCOPE

  This notification authorizes the three rule changes above, their self-
  application across the files listed, and the version event.

  It does not authorize editing the FSE START ... FSE END block beyond the
  addition of USO 15 and USO 16 and the fourth clause of USO 14. It does not
  authorize amending the VERIFY phase's numbered steps — USO 15 states the
  obligation, and wiring it into the protocol's step list is a separate,
  narrower change left to a later session.

  Recorded deviation from Project-Specific Standing Order 2. That order
  requires a notification authored and committed before implementation. This
  arc implemented first and authored this notification afterward, at operator
  direction. Authoring order cannot be recovered; commit order can, and this
  file is committed ahead of the implementation it opens. The deviation is
  recorded here rather than smoothed over, for the same reason USO 15 is
  recorded as landing one obligation short of its own author's VERIFY: a
  methodology that hides its own process breaches teaches nothing.

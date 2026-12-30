NOTIFICATION — Run Provenance
Filed: 2026-12-30
Session: SESSION_20
Session shape: Heavy (methodology block edit + version event)

Filed before implementation.

INTENT

Universal Standing Order 15 makes VERIFY name the commit a session was taken at,
so that a measurement can be re-derived and an approved change cannot be applied
against coordinates that have moved. The commit is half the inputs. The model,
the effort or mode, and the tool surface in effect are the other half, and FSE
names none of them.

That gap was identified in this repository's November review and deliberately
deferred for want of evidence. The evidence has arrived.

  - The vendor's own support documentation states that automatic model
    switching is on by default, that safety classifiers cause a model to fall
    back to an earlier one mid-conversation, and that the fallback response is
    billed at the responding model's rate.

  - The vendor's own public issue tracker carries multiple reports that the
    switch is unannounced, persists for the rest of the session, and overrides
    an explicitly pinned model. One report states that the session's own
    identity line continues to name the original model after the substitution,
    so the running session is not merely unaware of the change: it is actively
    misinformed about what it is.

A methodology that makes a session name its commit, and then lets the model
underneath it change without record, has named the cheaper half of the pair. Two
sessions at the same commit can produce different work, and nothing in the record
says why.

This is not one vendor's defect. Model routing, capability fallback, staged
rollouts and feature flags are ordinary across the industry, and a methodology
that intends to outlive any one supplier has to assume the runtime moves.

THE AMENDMENT

One standing order, Run Provenance, with two clauses.

  1. The run is named. A session records the model and the effort or mode it
     ran under, alongside the commit USO 15 already requires. These are inputs
     to the result in the same sense the code is.

  2. Substitution is reported, and so is the inability to detect it. Where the
     platform may substitute a model or change a mode mid-session, the record
     states whether it happened. A session that cannot tell says so. An
     undetectable substitution is a finding to be written down, not a silence
     to be assumed — the same shape as the unheld-record statement USO 15
     already requires at VERIFY, and for the same reason: a check performed and
     not written is indistinguishable afterward from a check skipped.

The second clause is the load-bearing one, and it is deliberately satisfiable.
It does not require a session to prevent substitution, which it cannot, or to
detect it, which it often cannot either. It requires the record to be honest
about which of those is the case.

Out of scope for this arc, and named so it is on record rather than scheduled:
the trust surface of the toolchain itself — what the tools a session runs are
able to do on the operator's machine, as distinct from what the session asks
them to do. December 2026 produced a live instance of that question in a widely
used desktop client, and it deserves its own arc and its own evidence rather
than being folded in here because it arrived in the same week.

PLACEMENT

  FSE.md                                   USO 17
  templates/FSE.md                         methodology block mirror
  templates/FSE_STATE.md                   run-provenance block for adopters
  tooling/run-provenance/                  NEW — the executable half
  VERSION, CHANGELOG.md, README.md         version event
  FSE_STATE.md                             session record

PROTECTIONS

  - The FSE START ... FSE END blocks stay byte-identical in root and template.
  - USO 17 is additive. No existing order is altered, renumbered or withdrawn;
    the roll becomes 1..17 with 2 still withdrawn in place.
  - The order states what it obliges and what evidence satisfies it.
  - It lands satisfied by this repository in this arc or it does not land.
  - No vendor is named in the methodology text. The orders are written to
    outlast any supplier, and an order that names the supplier of the month
    dates itself the way the split trigger's context-window rationale did.

SCOPE

  This notification authorizes USO 17, the adopter block in the state template,
  the run-provenance check, and the version event. It does not authorize
  altering any existing standing order, nor amending the VERIFY, PLAN, EXECUTE
  or VALIDATE step lists.

  It does not resolve SESSION_19's open question — whether Standing Order 2
  binds every methodology-block edit or only rule-altering ones. That arc stays
  open under its own notification and is not advanced here.

NOTIFICATION — Control Integrity, first addendum: every guard carries a control
Filed: 2026-12-31
Session: SESSION_27
Amends: docs/methodology/control-integrity/NOTIFICATION-2026-12-31.md

Filed before the change it describes. The ratchet and its proofs are written in
the working tree and not committed; writing the proofs showed this.

WHAT WAS FOUND

The ratchet holds a change to what the last release proved. One of the forms
it cannot see was written down as: a guard the release shipped with no proof
at all. Planting that form showed how wide it is.

A proof is one of two kinds. A control shows a guard firing on a violation
that was planted. A blind form shows it silent on something it is declared
not to see. Replace a guard with a script that checks nothing, and every
blind form it declared is still silent: those proofs pass. Only a control
stops passing. So the ratchet holds a guard exactly as far as the release
held a control for it, and a guard proven only on what it cannot see is held
by nothing.

Nothing requires a control. Universal Standing Order 14 says an enforcement
artifact is observed failing on a known violation before it is trusted to
pass. declaration-coverage enforces the other half of that order — every
declared blind form is planted or justified — and never asks whether the
guard has been seen to fire at all. A project's own check can declare one
form, plant it, show nothing else, and pass every gate this repository
publishes.

Every guard in this repository has a control: sixteen sections of the
harness, between one and thirty in each, counted before this was written.
The gap is in what is published, not in what is held here.

WHAT CHANGES

declaration-coverage gains one finding. Each guard it reads has at least one
control where its declarations are proven: a `catch` in the section of the
harness named for the guard's directory, or in a prove.sh beside the guard.
A guard with none is a finding, in the words of the order it enforces.

It is read as the declarations are read: as text. That a `catch` stands in a
proof script is established; that it plants what it says is not, and the
form already declared for that — a proof faithful to its claim cannot be
judged by this check — covers it without a new one.

One form is declared and planted with the change, because the change leans on
it: a directory holding two guards. Proofs are counted for the directory, and
only the first script's header is read, so a second guard beside a proven one
is covered by its neighbour. No directory in this repository holds two. This
has been so since the check was written and was not stated.

The ratchet's own declared form is narrowed to match: a guard the release
held no control for. From the first release cut under this rule, that is a
guard declaration-coverage does not read — one whose script is named neither
check-*.sh nor pre-push.sh — and nothing else.

WHAT ELSE BUILDING THE RATCHET SETTLED

Each is inside the design the opening notification gives, and is written here
so the design is in one place:

  - A tag on the commit being checked is passed over only when the working
    tree is clean. With uncommitted work on top of a tagged commit, the work
    is the change and that tag is its release.
  - A roster line may say what a release is called: --release-prefix v holds
    a change to the newest tag whose name begins with v, and looks past any
    other. This repository's line says so. The platform rule that restricts
    who may create a tag is written for names of that shape, and a ratchet
    that believed every tag would believe tags the rule does not protect.
  - Released proofs that can no longer be run at all — the guard they stand
    beside was renamed or removed — are waived whole, with one line naming
    the proof script. That waiver is refused while the proofs still run: it
    cannot stand in for the name of a control that stopped firing.
  - A waiver file that git ignores is a finding. It would waive in one clone
    and exist in no other.
  - A proof script's confirmed declarations are compared as text, so the text
    of a declaration is fixed by the script: no path, no count taken from the
    tree, no date. This is stated in the published description of a proof
    script, since the ratchet depends on it.

WHAT THIS DOES NOT DO

It does not make declaration-coverage read the roster. A guard is still found
by the name of its script, and a rostered script under another name is not
held to a control or to its declarations. The closing line of every run names
each directory that was not read. That limit is older than this arc and is
recorded as open.

No change to the methodology block. No historical entry is rewritten.

SCOPE

Modified, beyond what the opening notification lists:
  tooling/declaration-coverage/check-declaration-coverage.sh
  tooling/adoption-rehearsal/check-adoption.sh    only if the rehearsed
                                                  project's roster or counts
                                                  have to follow the new gate

PROVENANCE

Inferred, as everything in this arc beyond its purpose is. Listed in
FSE_STATE.md for the operator to confirm or reject.

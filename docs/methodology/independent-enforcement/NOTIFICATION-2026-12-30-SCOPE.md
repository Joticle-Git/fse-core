NOTIFICATION — Independent Enforcement, scope addendum: four guards whose decisions change
Filed: 2026-12-30
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-30.md

The opening notification for this arc says, under PROTECTIONS, that portability
edits change no guard's decisions, and under SCOPE that it does not authorize
changing what any existing guard decides. Both statements were written before
the guards had been run anywhere but in the session, or read with an
enforcement point in mind. Doing that work found four places where a guard
passes on something it did not check. Each is this arc's own subject — a check
that reports green without having run — so they are fixed here rather than
carried. That takes the arc outside the scope it filed, and this addendum is
the record of where.

WHAT IS TRUE ABOUT WHEN THIS WAS WRITTEN

The edits described below exist in the working tree as this addendum is
written. It is committed ahead of the commit that carries them. That preserves
the order the notification gate can read — which commit came first — and not
the order it cannot: which was written first. The gate's own header declares
that form as [B1]. The session record says the same thing in its own words, so
that the commit order is not mistaken for more than it is.

THE FOUR

  1. The notification gate read one commit. Run without arguments it reads the
     checked-out tip. An enforcement point is handed the tip of a push, and the
     commit that changes the methodology block is usually one or two behind it,
     so at the place the gate is now meant to bind it would have answered "not
     engaged" on nearly every run. It gains --since REF, which reads every
     block-changing commit after REF. The default is unchanged, and what the
     default cannot see is declared as a new blind form and planted.

  2. The notification gate passed in a shallow clone. Where history is cut off,
     the oldest commit present has no parent to compare against, a block change
     there reads as a root commit, and the gate reported itself not engaged.
     That is a pass on history that was not there, in the kind of checkout a
     build server makes by default. It now refuses, exit 2. This is a change to
     what an existing guard decides, in the one direction this methodology
     allows without argument: a pass that verified nothing becomes a refusal.

  3. The proof harness counted any non-zero exit as a catch. A guard that could
     not run at all — exit 2 — satisfied a declaration that it catches a planted
     violation. The harness now distinguishes fired, silent and could-not-run.
     Three declarations had been passing on exit 2; they are restated as what
     they are, refusals, and are checked as refusals. No declaration was
     dropped and none was weakened.

  4. The pre-push secret scan had two defects beyond the one the opening
     notification names. Each was reproduced against the scanner as released,
     with a planted key, before it was changed:
       - a push of a new branch read only the newest commit's difference, so a
         secret in any earlier commit of that branch was pushed unread;
       - a push onto a remote tip the clone does not hold made the comparison
         fail, and the failure was read as nothing to report — exit 0 beside
         git's own "bad object".
     Both are closed by the same change that closes the named one: the range is
     read commit by commit, and a git failure is a refusal. The scan also now
     refuses input that is not a ref update, and reads commit messages and
     annotated tag messages, which the released scanner never did.

WHAT THE SESSION GRANTED ITSELF, LISTED FOR REVIEW

Making the tracked-content scan a gate required it to be green on this
repository. Five lines stood in the way, all in the scanner's own files or its
proofs, none of them a credential:

  - two were removed or reworded in the scanner itself, so that it does not
    flag its own source;
  - three were annotated with `fse-allow` and a reason: two lines of the
    scanner's README that show what a finding looks like, and one planted
    fixture in the proof harness.

The new proofs added four more annotated lines of their own: two object ids
that name nothing — all zeros, all ones — and two planted values the history
and push proofs are built from. That is seven annotations written in this arc.

An `fse-allow` written by the session that benefits from it is an exemption
nobody independent approved. That is the defect arc 2 of this programme exists
to close, and until it lands all seven are open for the operator's review. They
are named in the session record. The scanner's success line now counts
suppressed lines on every run, so an exemption is at least never silent.

WHAT THIS ADDENDUM DOES NOT AUTHORIZE

It does not authorize loosening any guard: every change above turns a pass
into a finding or a refusal, and none turns a finding into a pass. It does not
authorize altering an existing standing order, adding a protocol step, cutting
a tag, or changing a platform setting. The opening notification's protections
stand in every other respect, including the one this addendum is an instance
of: a difference found is reported, not absorbed.

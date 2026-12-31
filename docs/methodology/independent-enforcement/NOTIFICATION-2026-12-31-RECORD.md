NOTIFICATION — Independent Enforcement, fifth addendum: the run-provenance guard has not been reading the newest entry
Filed: 2026-12-31
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-30-ADOPTION.md

Filed before the changes it describes. The third addendum moves the default
floor of two record guards to session 1. Reading those guards in order to do
it found a defect in one of them that the floor had nothing to do with, and two
smaller faults in the other.

WHAT WAS FOUND

  run-provenance      reads each session entry from its heading to the end of
                      the file, not to the next heading. The code that bounds
                      an entry takes the heading above it as the limit, which
                      is never below it, and falls back to the end of the file
                      every time. In a record kept newest first — this
                      repository's, and the order the template prescribes — a
                      new entry with no run line passes if any older entry has
                      one. Universal Standing Order 17 has therefore been
                      enforced on the oldest entry in scope and on no other
                      since the guard shipped. Demonstrated in SESSION_26 with
                      a two-entry record: the newest entry carrying no run
                      line, the guard exiting 0. The guard's proofs each used a
                      record holding one entry, so none of them could show it.
  counter-point       bounds an entry at the next session heading only, so the
                      last session's entry runs on through whatever follows it
                      in the file; skips a row whose identifier is not a plain
                      number, without saying so and without declaring that it
                      does; and accepts an outcome word, "failed", that the
                      methodology's own list of outcomes does not contain and
                      that the stale-claim guard reads as an open claim.

WHAT CHANGES

  run-provenance      an entry ends at the next heading of its own level or
                      above. A proof is added in the shape that was missing.
  counter-point       the same bound. The skipped identifier becomes a declared
                      blind form with a planted proof. The outcome vocabulary
                      becomes the methodology's: success, partial, reverted,
                      stood down, and the open claim. A row reading "failed" is
                      reported as carrying no recognized outcome. No row in this
                      repository's record reads so.

Each change makes a guard stricter. Whether any entry in this repository's
record has been passing on another entry's run line is read before the fix is
committed, and what is found is stated in the release notes either way.

WHAT THIS DOES NOT AUTHORIZE

No change to the methodology block. No historical entry is rewritten to make
the corrected guard pass: an entry found without its own run line is reported,
and what is done about it is the operator's decision.

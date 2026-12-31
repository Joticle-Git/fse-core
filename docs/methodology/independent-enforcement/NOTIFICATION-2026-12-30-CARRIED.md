NOTIFICATION — Independent Enforcement, fourth addendum: what a project carries and what it owns
Filed: 2026-12-30
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-30-ADOPTION.md

Filed before the changes it describes, and after the third addendum was
committed. Designing the fixes the third addendum authorizes showed that three
of them could not be made as it described them. This says what differs, so the
record does not show one design and the tree another.

THE DISTINCTION THE THIRD ADDENDUM DID NOT DRAW

A project that adopts the methodology holds two kinds of file. Some it carries:
the guards, taken whole at the release it pins, and the methodology block. Some
it owns: its roster, its record, its declarations. A carried file that a
project must edit to pass its own gates stops being the release it was taken
from, and nothing can then show that the guards a project runs are the guards
that were published. The third addendum would have had every adopter edit one.

WHAT CHANGES, BEYOND THE THIRD ADDENDUM

  Boundary exceptions divide.   The list shipped beside the boundary guard
                                declares the guards' own files and nothing
                                else; an entry there naming a path outside the
                                guards' directory becomes a finding. A
                                project's own exceptions move to a file the
                                project owns, at its root. Both guards that
                                read exceptions read both lists. fse-core's
                                exception for its permission template moves to
                                fse-core's own list, which is where an adopter
                                declares theirs for the installed copy.
  A dead exception is a         An exception naming a path the repository does
  finding.                      not track is refused. Until now it was accepted
                                in silence, and stood as leave already granted
                                to whatever file later appeared at that path.
                                Stricter, in two existing guards.
  The methodology block is      doc-paths does not hold code-span paths inside
  carried text.                 the block against the tree, in any project. The
                                block describes a project in general; a project
                                that follows its session-file convention would
                                otherwise fail on the block's own examples, in
                                text it is forbidden to edit. Declared as a
                                form the guard cannot see, with a planted
                                proof. Links inside the block are still held.
  The rehearsal is its own      Not a section of the proof harness, as the
  guard.                        third addendum had it. The harness is on the
                                roster the rehearsal runs, so a rehearsal
                                inside the harness would run itself. It is
                                rostered here and switched off, with the
                                reason, in the roster a project receives.
  The rehearsal is run as a     The rehearsed project is committed, cloned with
  second developer.             line-ending conversion turned on, and its
                                roster is run in the clone with the hook
                                mounted there — what a colleague on a default
                                Windows installation gets.
  Carried scripts keep their    An attributes file inside the guards'
  line endings.                 directory, so the property travels with the
                                copy and does not depend on the project having
                                one of its own.

WHAT THIS DOES NOT AUTHORIZE

No change to the methodology block. No guard is loosened: the one relaxation
above, in doc-paths, is declared and planted as a blind form, and exists
because the alternative is a gate no adopter could pass. Showing that a
project's carried guards equal the release they were taken from is not built
here; this arrangement is what makes it buildable, and it belongs to the arc
that follows.

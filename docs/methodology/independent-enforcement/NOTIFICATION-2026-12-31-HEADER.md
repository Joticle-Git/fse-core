NOTIFICATION — Independent Enforcement, twelfth addendum: a guard's declarations are read from its header
Filed: 2026-12-31
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-31-OWN.md

Filed before the change it describes, and after the eleventh addendum's changes
were written into the working tree, where carrying them out showed this. None
of them is committed.

WHAT WAS FOUND

The eleventh addendum has the rehearsal write a check of the project's own
into the project it builds. The check declares a form it cannot see, in its
header, and the rehearsal's script holds that header as text to be written.

declaration-coverage reads a guard's declarations from wherever in the guard's
script a blind-spot block begins. It read the header the rehearsal writes for
another script as a declaration of the rehearsal's own: seven forms where the
rehearsal declares six, and one counted as planted that the rehearsal never
declared. The total it printed for this repository was one too high. Nothing
failed, which is why it is written down.

The header is where this check's own text says it reads: "a guard's declared
forms: its own header". It read further than it said.

WHAT CHANGES

declaration-coverage reads a guard's declarations from its header: the comment
block at the top of the script, down to the first line that is not a comment.
For each of the fifteen guards in this repository that is every form read
today, counted both ways in SESSION_26 before this was written. The rehearsal
returns to six.

One form is declared and planted with it: a blind-spot block written below the
header is not read. Until now an untagged form in such a block was a finding.
That is the one place this is less strict than before, and it is the price of
not counting another script's declarations as a guard's own.

WHAT THIS DOES NOT DO

It does not change where else a declaration is read. A guard whose header
declares nothing is still read from its README, as the secret scan is.

No change to the methodology block. No historical entry is rewritten.

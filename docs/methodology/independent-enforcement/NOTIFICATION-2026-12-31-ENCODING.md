NOTIFICATION — Independent Enforcement, tenth addendum: a script saved as UTF-16 is read after all
Filed: 2026-12-31
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-31-BYTES.md

Filed before the changes it describes, and before any of the ninth addendum's
were written. It corrects the ninth, committed earlier the same night, in the
one place where carrying it out goes further than it said.

WHAT THE NINTH SAID

That a file holding a NUL byte would be read as bytes. That a file in an
encoding such as UTF-16 would be "read, counted, and matched by nothing". And
that the change "does not make any guard read an encoding".

WHAT WAS FOUND

The tools on the three systems the enforcement point names are not known to
agree on a line that holds a NUL byte, and none of them could be asked. The
way to read such a line that does not depend on their agreeing is to take the
NUL bytes out before the forms are looked for.

UTF-16 and UTF-32 write a character in the ASCII range as its ASCII byte
beside NUL bytes. With those out, a file saved that way is the bytes of its
text, line for line. Tried on this machine with a three-line PowerShell
profile whose third line copies a key out of a home directory, saved as UTF-16
in each byte order and as UTF-32: read as the bytes stand, none of the three
was matched by anything, and with the NUL bytes taken out each was matched at
line 3.

WHAT CHANGES

The two path guards and fse-doctor read a file's bytes with the NUL bytes
removed. A script saved as UTF-16 or UTF-32 is therefore read, and a reach in
it is a finding.

The boundary guard has declared such a script as a form it cannot see since
a1de952, the commit in this arc that added the declaration. It was never
released. The declaration is withdrawn, and its proof, which planted the reach
and required silence, now requires the finding.

This is stricter than the ninth addendum said the change would be. Nothing
that failed now passes.

WHAT THIS DOES NOT DO

It does not decode anything. A character outside the ASCII range is left as
whatever bytes it was, less its NUL bytes, and those bytes can spell a form
that the text does not hold. A finding of that kind is loud, and is answered
by a declared exception like any other.

The secret scan is unchanged, as the ninth said.

No change to the methodology block. No historical entry is rewritten.

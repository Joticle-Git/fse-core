NOTIFICATION — Conformance defaults, thirteenth addendum: an entry written as a list, or under a second mark, has no fields; and the reader built here was weaker than the one it replaces, a third time
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Filed before the change it describes is written. The reader it corrects
is in the working tree and is not committed.

HOW IT WAS FOUND

By a planted defect that no proof caught. A hundred and thirty-two
defects were planted in the doctor, one at a time, and its new proofs run
against each. One left every proof passing: with it, the reader no longer
steps over a colon standing alone before it looks for a value.

Asked what that defect changes, the answer is one thing: what the reader
makes of a list mark followed by a colon and nothing else. And there the
defect was right and the reader was wrong. That led to the rest, by hand,
with a YAML parser beside the doctor.

WHAT WAS FOUND

An entry of the ledger is a mapping: a list mark, and fields beneath it
at one column. Four ways of writing something else beneath a list mark
were read as an entry with fields. In each, the lines that read like
fields stand deeper, inside something that is not the entry.

  A list inside the entry, written on the entry's own line: a list mark,
  a second list mark, and nothing more, with lines that read like fields
  beneath. To a YAML parser the entry is a list that holds one mapping,
  and no field is the entry's.

  The same written over two lines: a list mark alone, a second list mark
  alone beneath it and deeper, and the lines beneath that.

  A list mark followed by a question mark and nothing more: a key written
  out in full, whose content is the lines beneath. They are the key's.

  A list mark followed by a colon and nothing more: a value with no key
  before it, whose content is the lines beneath.

Observed of each, in a holding with two findings of one rule and an entry
written so, scoped to every path. The reader in the working tree read the
entry, applied the scope, and ended clean with neither finding reported.
The doctor of 1.15.0 does not open an entry that does not begin with a
list mark and an id, and reported both findings. PyYAML 6.0.3 accepts the
first two and gives the entry as a list. It refuses to build the third,
since a mapping cannot be a key there, and refuses the fourth, which the
YAML specification allows as the session reads it.

So the reader built in this session was weaker than the one it replaces.
That is the third time, and the changelog says twice. None of the three
was committed.

Two lines of the reader are at fault.

  The ninth addendum says a list mark with nothing after it but a
  comment, a tag or an anchor is a mark alone, and that the column of the
  entry's fields is then that of its first line of content. As built, a
  line that holds two marks and nothing else was taken for a mark alone.

  The third addendum says a list mark deeper than the ledger's own is a
  list inside an entry, and is passed over. As built it is passed over
  without being taken for the entry's first line of content, where it is
  that. The line beneath it then set the column of the fields.

None of the six thousand ledgers written at random holds either shape:
no line of two marks and nothing else, and no list mark alone with a
deeper list mark beneath it. Counted, in all four sets.

WHAT CHANGES

  A line is a mark alone only where it holds one mark. A list mark
  followed by a second mark — a list mark, a question mark or a colon —
  has that second mark as its first line of content, and the column of
  the entry's fields is where the second mark stands.

  The first line of content of an entry fixes the column of its fields,
  whatever that line is. A list mark deeper than the ledger's, standing
  first beneath an entry's mark, fixes it.

  In each of the four shapes above, what stands deeper is then inside the
  entry's first line of content and is not read. The entry states no id,
  and is reported as one that states no id. Nothing it scoped is applied.

  A colon standing alone is no longer stepped over as a mark before a
  value. It is read as a key with nothing before its colon, which finds
  the same value, at the same column, and sees the same quotation mark
  left open. The one thing the change alters is the first item above.
  The code taken out is what the planted defect took out.

  Proofs: a control for each of the four shapes, which asks for the
  finding that the entry states no id, held by exactly one line, and for
  both findings of the rule. The defect that was not caught is no longer
  a defect and leaves the list. Two take its place: a line of two marks
  taken for a mark alone, and a deeper list mark that does not fix the
  column.

  The changelog says three times where it says twice, and the session's
  entry says what the planted defect found.

WHAT THIS DOES NOT CLOSE

A line written at the column of the second mark, beneath a list inside
an entry, is read as a field of the entry. No YAML reader accepts such a
file. That a ledger no YAML reader accepts can still be read is the blind
form the README declares, and this is one more instance of it.

The defect was found because one planted defect in a hundred and
thirty-two happened to remove code whose absence is the better reading.
Nothing in the method finds a fault like it on purpose. The random
ledgers did not hold the shape, the hand-written ones did not, and six
thousand clean runs said nothing about it.

SCOPE

No file beyond those the opening notification lists:
  tooling/fse-doctor/fse-doctor.sh
  tooling/fse-doctor/README.md
  tooling/blind-spot-proofs/prove.sh
  CHANGELOG.md  FSE_STATE.md

PROVENANCE

Inferred, all of it. The operator has seen none of it. Nothing here is
released, pushed or tagged.

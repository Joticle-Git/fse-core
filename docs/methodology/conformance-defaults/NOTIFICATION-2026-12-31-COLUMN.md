NOTIFICATION — Conformance defaults, sixth addendum: the fields of an entry stand at one column, and four more places where the doctor read a line as something a YAML reader does not
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Five things, each filed before it is written, here or in any copy. The
reader the third, fourth and fifth addenda describe is in the doctor of this
repository, uncommitted, as this is filed.

The first was found by holding that reader against the fifth addendum once
more before the session's commit. The others were found by what that led
to: fifteen hundred ledgers were written at random by a script, some as the
template shows one and most not, and the doctor's reading of each was held
against what a YAML parser makes of the same file, and against what the
script had meant each entry to scope. The parser is PyYAML 6.0.3, which was
on the machine; the script is not part of the repository. Every observation
below was then made again by hand, on a file written for it.

WHAT WAS FOUND

  1. The fifth addendum says the fields of an entry are the lines at the
     column of its first line of content, and that what is indented deeper is
     not read. As built, a line that stands short of that column was read as
     a field of the entry. Where the first field of an entry is written
     further right than the rest — its id set several spaces after the list
     mark, the other fields beneath where the template shows them — every
     other line of the entry stands short of the first, and so does a line
     written inside one of those fields. Observed with such an entry, which
     states no scope and holds, inside a field the doctor does not know, a
     scope of every path: the doctor took that scope for the entry's own,
     suppressed every finding of the entry's rule, and the run ended clean.
     The doctor of 1.15.0 reports both findings on the same file, because it
     never opened that entry. Here the reader as built is weaker than the
     one it replaces.

     The plain case was observed as well: an entry written as the template
     shows one, with a scope beneath it one column short of its fields. The
     doctor of 1.15.0 reads that scope as the entry's, and so did the reader
     as built. The parser refuses both files.

  2. The reader places a line by counting the characters of its indentation,
     and a tab is one character. A line indented with four tabs is counted
     at the column of a line indented with four spaces, and is shown by an
     editor well to the right of it. Observed with an entry that states no
     scope, and beneath a field the doctor does not know, indented with tabs
     so that it reads as part of that field, a scope of every path: the
     doctor took it for the entry's own, and the run ended clean. YAML does
     not allow a tab as indentation, so whose line that is has no answer.

     The gap after a list mark is read the same way. A list mark followed by
     a tab was not taken for a list mark: the entry it opens was never
     opened, and its fields went to the entry before. Observed with a second
     entry written so, holding a scope of every path, after a first that
     states none: clean. A line that begins with the mark and no space after
     it gave the same result.

     The doctor of 1.15.0 does the same in each of these three.

  3. A block of the file — the bindings, the ledger — is read to the next
     key at the margin, and a key was recognised there only when written in
     lower-case letters and underscores. A key at the margin that holds a
     capital letter, a digit or a hyphen did not end the block, and the
     lines beneath it were read as part of it. Observed on a file the parser
     accepts: a ledger of one entry with no scope, and after it a key at the
     margin written with a capital, holding a line named scope. The doctor
     gave that scope to the entry and suppressed what it names. A line there
     named for a binding is read as the binding in the same way.

  4. A deviations line that says there are none, with entries written
     beneath it, was read as a ledger of those entries, and nothing was
     said. Observed with a tilde on the line, and with the empty brackets.
     The parser refuses both. The second is the mistake this release's own
     template invites: it publishes the line with the brackets, and a
     project recording its first deviation writes the entry beneath them.

  5. A comment that holds a quotation mark was not taken off the value it
     follows. The doctor of every release removes a comment only where no
     quotation mark stands after its sign. Three things follow, each
     observed. The refusals this release adds are passed by: the example
     holding followed by such a comment is not refused, and an entry that
     carries the example's summary and reason, each followed by one, with a
     scope of every path, ends the run clean. A correct file is refused: a
     date or a status followed by such a comment is reported as malformed.
     And a correct ledger loses a scope with nothing said: a scope or a rule
     followed by such a comment is read with the comment in it and matches
     nothing. That last was observed on ledgers written exactly as the
     template shows one.

WHAT CHANGES

  With an entry open, a line that stands short of the column of the entry's
  fields, and is not a list mark, is a finding that names the line, and it
  ends the entry: nothing beneath it is read into that entry, or into any
  other, until a list mark opens the next. A field written there is
  reported missing where the entry has to state it, and a scope written
  there suppresses nothing.

  In the ledger, a line whose indentation holds a character that is not a
  space, or whose list mark is followed by one, is a finding, said once for
  the ledger. Such a line cannot be placed, so it ends the entry it stands
  in the same way.

  A block ends at the next key at the margin, however the key is written:
  letters of either case, digits, the underscore and the hyphen. It is the
  pattern the doctor already uses to find a key stated twice at the margin.
  It applies to the bindings wherever they are read, and to the ledger.

  A deviations line that says there are none, with anything but comments
  beneath it, is a finding. The entries beneath are still read, so that the
  finding is the one thing to repair.

  The value of a line ends where YAML ends it. A value that opens with a
  quotation mark ends at the mark that closes it, and what follows is not
  part of it. Any other value ends at the first comment sign that follows a
  space. This is the one reader of values the doctor has: it reads the keys
  at the margin, the bindings and the fields of an entry.

  Each change has a control that names its finding and names the findings
  that have to remain, a correct file that passes, and a defect planted
  against both before the commit. The changed reader is then run on the
  same fifteen hundred ledgers and on as many written afresh, and what that
  shows goes in the record with its figures.

WHAT THIS DOES NOT CLOSE

  A line that begins with the mark and no space after it, written at the
  column of an entry's fields, is a field the doctor does not know and is
  passed over, as any such field is. That is how YAML reads it too.

  The bindings are read as they were, a line at a time: a binding is the
  first indented line beneath the bindings key that begins with its name,
  at whatever depth and however indented, and a second such line is a
  finding. A tab there is not reported.

  A value is the text between its quotation marks, or the text before its
  comment. What a double-quoted value writes with a backslash is not
  interpreted, and a value written over several lines is read as its first.

  The doctor is still not a YAML parser. What is refused is what was found
  to change whose field a line is, or what a value says. A file no YAML
  reader accepts can still pass where its fault is none of those: the
  random ledgers will show how often, and the record will say.

WHAT IT DOES TO A PROJECT

A project whose ledger holds an entry with a line short of its fields — one
field set a column to the left, or a first field written further right than
the rest — gets a finding where that line was read. A scope taken from such
a line no longer suppresses, and what it suppressed is reported. The repair
is to set the entry's fields at one column. A project whose ledger is
indented with tabs gets a finding until spaces replace them, and one whose
deviations line still says none above its entries gets a finding until the
line says nothing.

A project with a comment that holds a quotation mark after a value gets a
different reading of that line, and it is the one the file states. A scope
that was dropped is applied. A date that was refused is accepted. An
example value that passed is refused.

A ledger written as the template shows one, with no such comment in it, is
read exactly as it was. The changelog says all of this, among what a
project moving its pin checks.

SCOPE

No file beyond those the opening notification lists.

PROVENANCE

Inferred, all of it. The operator has seen none of it. Nothing here is
released, pushed or tagged.

NOTIFICATION — Conformance defaults, tenth addendum: a comment is not a key, and three places where the reader as built is not what the eighth and ninth addenda say
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

The reader of the sixth to the ninth addenda was built in a copy of the
doctor kept outside the repository. The doctor of this repository holds
none of it as this is filed. Before the copy goes in, it was read against
those four addenda a clause at a time, as the fifth addendum read an
earlier reader against the third. One fault was found in the copy, and
three places where the copy and the words differ, or the words stop short.

This was not filed before all of it was written. The fault was corrected
in the copy when it was found, and four proofs for what follows were
written into the harness in the working tree of this repository, before
this was filed. Nothing of either is committed. Every file below was read
by the copy, by the doctor of 1.15.0 and by PyYAML 6.0.3.

WHAT WAS FOUND

  1. A comment read as a key. The ninth addendum has a line read past
     every key, to find what it states. The copy looked for a key in
     plain words before it took a comment off them. A comment that reads
     like a key, with a quotation mark, a bracket or a brace left open
     after it, was taken for a key and a value left open.

     Observed on an entry written as the template shows one and scoped
     to one folder, in a holding that carries two findings of one rule,
     one of them in that folder. The entry's summary is followed by a
     comment that reads see, a colon, and a quotation mark that is never
     closed. The parser reads the entry in full. The copy reported a
     value left open, read neither that entry nor anything beneath it,
     and listed both findings of the rule, the accepted one among them.
     Observed the same with a bracket; with a brace, in a comment after
     an item of a list inside the entry; after the sign of a folded
     block; and after the entry's scope. The doctor of 1.15.0 reads the
     first four as the parser does. On the fifth it loses the scope, for
     the reason the sixth addendum gives.

     The random ledgers did not show it. The copy as it then stood was
     run on all three sets, four thousand five hundred ledgers. On none
     did it suppress what the parser does not give an entry, and on none
     did a file written only in ways meant to draw no finding draw one.
     Their comments held quotation marks, an apostrophe, and a key with
     a quoted value. None held a colon and then a mark left open.

  2. The eighth addendum says a double-quoted value ends at the first
     quotation mark that has no backslash before it. As built, a
     backslash and the character after it are read together, which is
     how YAML reads them: a mark that follows two backslashes closes the
     value, because the second backslash is what the first one writes.
     Observed with a value that is a drive letter, a colon and two
     backslashes, between quotation marks. The parser reads a closed
     value, and so does the copy. By the words of the eighth addendum it
     is a value left open, on a correct line.

  3. The ninth addendum says the text of a value is what stands deeper
     than the key the value belongs to. Where an anchor or a tag stands
     before the key, the copy counts from where the anchor or the tag
     begins, which is the column YAML gives the key. Observed with a
     value written over two lines after an anchored key, the second line
     a column short of the key's first letter and beginning with a
     quotation mark. The parser reads both lines as the value, and the
     copy passes the second over.

  4. The ninth addendum says the further lines of a value written on the
     line after its key are text only where they stand deeper than its
     first. It does not say what follows from that. A further line at
     the column of the first, or short of it, that begins with a
     quotation mark, a bracket or a brace left open is read as a value
     left open. To a YAML parser the line is more of the value's text.
     Observed with a field the doctor does not know, its value on the
     two lines beneath it at one column, the second beginning with a
     quotation mark, in the first of two entries. The parser reads one
     value of two lines and both entries in full. The copy reports a
     value left open and reads neither entry. The doctor of 1.15.0 ends
     clean on the file.

WHAT CHANGES

  Plain words end at the first comment sign that follows a space, before
  a key is looked for in them. It is the rule the sixth addendum gave for
  where a value ends. What a comment holds is neither a key nor a value:
  a colon there states nothing, and a quotation mark, a bracket or a
  brace there opens nothing. A comment sign inside quotation marks is
  part of the value, as it was.

  The second and the third stand as built, and this addendum corrects
  the words of the eighth and the ninth. Inside double marks a backslash
  and the character after it are read together. The text of a value
  written after a key is what stands deeper than the key, or than a tag
  or an anchor written before it.

  The fourth stands as built too, and is a finding by decision: a file a
  YAML reader accepts draws it. It joins the quoted value wrapped over
  lines and the bracketed one of the eighth addendum, and the repair is
  the same: the value on one line, or as a folded block.

  The change has a correct file that passes, holding comments of that
  kind after an id, a summary, a quoted value that itself holds a
  comment sign, an item of a list, the sign of a folded block and a
  scope. Two defects are planted against it before the commit: one that
  reads a comment as a key, and one that ends a quoted value at a
  comment sign inside it. The fourth has a control that names the
  finding, and a correct file whose further line stands deeper.

  The third set of random ledgers is written again, with these among
  what it holds: comments that read like a key with a mark left open,
  after a value, after an item of a list and after the sign of a folded
  block; values written on the line after their key, over one line and
  over several; and a scope whose key is followed by a space before its
  colon. The reader is run on that set, on the third set as it was first
  written, and on both earlier sets. What the four show goes in the
  record with its figures, beside what the copy showed before the
  correction.

WHAT THIS DOES NOT CLOSE

  A field whose key is followed by a space before its colon is a field
  the doctor does not know, as in every release. YAML takes it for the
  field. It is loud through what goes missing: an entry written so
  throughout is reported as one that states no id, and a scope written
  so suppresses nothing.

  The reading that found the first of these was done by the session that
  built the reader. It is not a proof that nothing else differs. Twice
  now the random ledgers have shown nothing where a reading then found
  a fault.

WHAT IT DOES TO A PROJECT

Nothing beyond what the sixth to the ninth addenda say, in the reader
they describe. A comment after a value is read as a comment, whatever it
holds. A value written on the line after its key, over several lines at
one column, draws a finding where a later line begins with a mark left
open, until it is written as a folded block.

A ledger written as the template shows one is read exactly as it was. The
changelog says all of this, among what a project moving its pin checks.

SCOPE

No file beyond those the opening notification lists.

PROVENANCE

Inferred, all of it. The operator has seen none of it. Nothing here is
released, pushed or tagged.

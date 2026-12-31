NOTIFICATION — Conformance defaults, ninth addendum: where a value begins on a line, an entry written as text, and nothing read beneath a value left open
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Filed before any of it is written, here or in any copy, with one
exception: the fourth finding below falls under the third addendum's own
rule, and the copy was corrected for a comment when it was found. The
reader of the eighth addendum was built in a copy of the doctor kept
outside the repository and run on three thousand ledgers written at
random, fifteen hundred of them written afresh with values that run over
lines. On none did it suppress what a YAML parser does not give an entry.
What follows was then found by hand, by asking where else on a line YAML
lets a value begin, and what else an entry can be. The random ledgers
held none of these shapes, which is why they showed nothing. Every file
below was read by that copy, by the doctor of 1.15.0 and by PyYAML 6.0.3.

WHAT WAS FOUND

  1. The eighth addendum looks for a value in three places: after a list
     mark, after a key, and at the start of a line. YAML lets one begin in
     more. A question mark opens a key written out in full, and a colon
     standing alone opens that key's value; either can be followed on its
     line by a value, by a key and a value, or by a list mark. A tag or an
     anchor can stand before an item of a list, or before a value on a
     line of its own, and the copy stepped over one only after a key.

     Observed, each in a holding that carries two findings of one rule, on
     a ledger of one entry for that rule that states no scope. Beneath the
     entry's fields stand a line that opens a quotation mark in one of
     those places, a line at the column of the fields that reads scope and
     every path, and a line that closes the mark. Observed with the mark
     opened after a colon standing alone and a key; after a colon standing
     alone and a list mark; after a question mark, where what is left open
     is the key itself; after a tag before an item of a list, and after an
     anchor there; and after a tag at the start of a line. The parser
     reads the three lines as one value, or as one key, and gives the
     entry no scope. The copy read the second line as the entry's scope,
     and the run ended clean with neither finding reported. The doctor of
     1.15.0 ends clean on every one of these files too.

  2. An entry written as text. A list mark followed by the sign for a
     literal or a folded block makes the entry one string, and the lines
     beneath the mark are its text. Since the third addendum an entry
     opens at a list mark whatever follows it, and its fields are the
     lines at the column of its first line of content. The copy therefore
     read the lines of the text as fields: an id, a rule and a scope of
     every path, in a ledger that to the parser holds one string and no
     entry. The run ended clean with neither finding reported. The doctor
     of 1.15.0 reports both, because it opened an entry only at a line
     that begins with a list mark and id. On this shape the reader this
     release had built is weaker than the one it corrects.

     The cause is where the text of a value is taken to begin. The eighth
     addendum passes over what stands deeper than a line that states a
     value. For a value written after a key that is right. For an item
     written straight after its list mark, YAML takes as text what stands
     deeper than the mark, and the lines at the column of the fields do.

  3. Under the eighth addendum, after a value left open, the reader takes
     its place again at the next list mark at the column of the ledger's
     own. That mark can stand inside the text of the value. Observed: a
     field left open in the first entry, and beneath it a second entry
     written whole, with a scope, before the line that closes the mark.
     The parser reads one entry, with no scope. The copy reported the
     value left open, then read the second entry and applied its scope:
     the run that ended on the finding listed one of the two findings of
     the rule. The doctor of 1.15.0 applies the scope the same way, and
     says nothing of the value.

  4. A list mark followed by a comment. The copy took the comment for the
     entry's first line of content and set the column of the fields by
     it. An entry whose comment stands beyond that column was reported as
     one with no id, on a file the parser accepts and reads as one entry
     in full. The third addendum says the first line of content, and a
     comment is not content.

WHAT CHANGES

  A line is read from its start as YAML reads it: past every mark that
  can stand before a value, which are a list mark, a question mark and a
  colon standing alone; past every tag and anchor; and past every key,
  whether the key is written plainly, in quotation marks or in brackets.
  What stands there and opens a quotation mark, a bracket or a brace
  without closing it on the line is the finding of the eighth addendum.
  It is so whether what is left open is a value, an item of a list, or a
  key written after a question mark.

  The text of a value is what stands deeper than the mark or the key the
  value belongs to: deeper than the key, for a value written after a key,
  and deeper than the mark, for one written straight after a list mark, a
  question mark or a colon. An entry written as text therefore has no
  fields. The lines beneath its mark are passed over, and the entry is
  reported as one that states no id. The same holds of an entry that is
  plain words, a quoted string, or brackets closed on their line.

  After a value left open, nothing beneath it in the ledger is read. The
  entries above it stand as they were read. This replaces the sentence of
  the eighth addendum under which the reader took its place again at the
  next list mark. What the entries beneath would have scoped is reported
  until the value is closed on its line.

  A list mark followed by nothing but a comment, or by a tag or an anchor
  and nothing more, is read as a mark alone. The column of the entry's
  fields is that of the first line of content beneath it.

  Outside the ledger a line is read the same way, and the finding there
  is still said once, for the first.

  Each change has a control that names its finding and names the findings
  that have to remain, a correct file that passes, and a defect planted
  against both before the commit. The random ledgers are written a third
  time with these shapes among them: a value opened in each place a line
  lets one begin, entries written as text, an entry written inside a
  value left open, and list marks followed by comments, tags and anchors.
  The reader is run on those and on both earlier sets. What all three
  show goes in the record with its figures, beside what the three
  thousand showed and what they could not.

WHAT THIS DOES NOT CLOSE

  A field written out in full, with a question mark and the key on one
  line and a colon and the value on the next, is valid YAML and is not
  read as a field of the entry. It is reported missing.

  The text of a plain value is passed over whatever it holds. A line
  there that is shaped like a key, which no YAML reader accepts in that
  place, draws no finding. A ledger that is not YAML can still be read,
  and can still end clean.

  A value written on the line after its key is not read as that key's
  value, as before. Its further lines are taken for text only where they
  stand deeper than its first.

  Random ledgers show what their writer can write. The reading of a line
  above follows the places YAML's own grammar lets a value begin in a
  block, and that is an argument, not a proof. The doctor is still not a
  YAML parser.

WHAT IT DOES TO A PROJECT

A project whose ledger leaves a value open has nothing beneath that line
read. Until the value is closed on its line, every finding that the
entries beneath it scoped is reported, and not only those of the entry it
stands in.

An entry written as a block of text, or as plain words, is reported as an
entry with no id. No release read such an entry as one: the doctor of
1.15.0 opened none at such a mark, and the reader that did was never
committed.

A quoted or bracketed value left open after a question mark, after a
colon standing alone, or after a tag or an anchor draws the finding of
the eighth addendum, and the entry it stands in is not read.

A ledger written as the template shows one is read exactly as it was. The
changelog says all of this, among what a project moving its pin checks.

SCOPE

No file beyond those the opening notification lists.

PROVENANCE

Inferred, all of it. The operator has seen none of it. Nothing here is
released, pushed or tagged.

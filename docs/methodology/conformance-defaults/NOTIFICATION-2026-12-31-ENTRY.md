NOTIFICATION — Conformance defaults, eleventh addendum: an entry written in braces, or with its keys in quotation marks, is reported as one that states no id
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

No line of the doctor changes with this. The reader of the sixth to the
tenth addenda went into the working tree of this repository after the
tenth was filed, and is not committed. More ledgers were then written by
hand, in ways a project might write one, and each was read by that
doctor, by the doctor of 1.15.0 and by PyYAML 6.0.3. Two are read in a
way no addendum says.

This was not filed before what it describes was written. Six proofs were
written into the harness in the working tree first, with one paragraph
and one row of a table in the doctor's README and two sentences of the
changelog. None of it is committed.

WHAT WAS FOUND

  1. An entry written in braces on one line, after its list mark, with
     its id, its rule, its status and its scope inside the braces. To a
     YAML parser that is an entry in full. The eighth addendum says
     braces that close on their line are not read into. The ninth says
     what follows for an entry written as plain words, as a quoted
     string, or in brackets closed on their line: it has no fields, and
     is reported as one that states no id. That list stops short of
     braces. As built the same holds of them. Observed: the entry is
     reported as one that states no id, the scope inside the braces is
     not applied, and both findings of the rule are listed. The doctor
     of 1.15.0 opens no entry at such a mark and says nothing of it.

  2. An entry whose every key is written in quotation marks, as a
     program that writes JSON writes one. A YAML parser reads each key
     without its marks. The doctor does not know a field written so, in
     any release, and no addendum says it: the doctor's README does, and
     the harness in the working tree holds a control for a scope written
     that way. Observed with the whole entry written so: it is reported
     as one that states no id, and its scope is not applied. The doctor
     of 1.15.0 says nothing of it and applies nothing.

  Observed of both: beneath two entries written as the template shows
  one, each scoping one finding of the rule, a third entry written
  either way. The doctor of 1.15.0 ends clean on the file. The third
  entry is not read, and nothing says so. The doctor as built ends on
  the finding.

WHAT CHANGES

  Nothing in the doctor. Both stand as built, and each is a finding by
  decision: a file a YAML reader accepts draws it. They join the entry
  whose every key is followed by a space before its colon, of the tenth
  addendum, and the entry whose fields are each written out in full, of
  the ninth. In all four the finding is the one for an entry that states
  no id, and nothing the entry was written to scope is suppressed.

  Each of the four has a control that names that finding, held by one
  line of the run and no more, and names the two findings of the rule,
  which have to remain. Two forms the earlier addenda state get a
  control of their own as well: a scope written after an anchor, which
  the eighth says is read with the anchor in it, and a scope written on
  the line after its key, which the ninth says is not read. Under each,
  both findings of the rule are listed and nothing is said of the
  ledger.

  The doctor's README listed four things a valid file can hold that are
  findings by decision. It now lists those that are known, and does not
  count them.

WHAT THIS DOES NOT CLOSE

  The list is of what has been found. The ledgers written by hand for
  this were chosen by the session that built the reader, and the random
  ones hold neither of these two shapes.

  A field whose key is written in quotation marks is still a field the
  doctor does not know. Where only some of an entry's keys are written
  so, the entry is read, and what those fields state goes missing: a
  scope written so suppresses nothing.

WHAT IT DOES TO A PROJECT

A project whose ledger holds an entry written in braces, or with its
keys in quotation marks, passed the doctor of 1.15.0 where nothing else
was wrong: the entry was not read, and nothing said so. It now gets a
finding that says the entry states no id, until the entry is written as
the template shows one. Nothing such an entry scoped was suppressed
before, and nothing is now.

A ledger written as the template shows one is read exactly as it was.

SCOPE

No file beyond those the opening notification lists.

PROVENANCE

Inferred, all of it. The operator has seen none of it. Nothing here is
released, pushed or tagged.

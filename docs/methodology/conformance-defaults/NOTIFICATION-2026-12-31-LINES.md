NOTIFICATION — Conformance defaults, eighth addendum: a value is written on one line, and a block written twice is read once
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Filed before any of it is written, here or in any copy. Found while the
reader of the sixth and seventh addenda was being tested in a copy of the
doctor kept outside the repository, by asking what a YAML parser makes of a
value that runs over more than one line. Every file below was read by that
copy, by the doctor of 1.15.0 and by PyYAML 6.0.3.

WHAT WAS FOUND

  1. A value that opens a quotation mark and does not close it on its line.
     A YAML parser reads the lines beneath, as far as the closing mark, as
     part of the value. The doctor reads each as a line of its own. YAML's
     grammar asks that those lines stand deeper than the key, where the
     doctor passes them over. The parser does not hold a file to that, and
     accepts them at any column.

     Observed in a holding that carries two findings of one rule, on a
     ledger of one entry for that rule that states no scope. Its summary
     opens a double quotation mark and does not close it. The next line
     stands at the column of the entry's fields and reads scope, and every
     path. The line after closes the mark. The parser reads the three lines
     as the summary and gives the entry no scope. The doctor read the second
     as the entry's scope, and the run ended clean with neither finding
     reported.

     Observed the same with single marks; with the value opened one level
     down, inside a field the doctor does not know, and continued at the
     column of the entry's fields; with the id itself opened on the line of
     the list mark; and with a first line that ends in a quotation mark
     written after a backslash, which YAML does not take for the closing one
     and the reader of the sixth addendum does.

  2. The same with a brace or a bracket. A field the doctor does not know
     opens a brace, the line beneath it at the column of the fields reads
     scope and every path, and the line after closes the brace. The parser
     reads a field that holds a scope of its own. The doctor read the
     entry's scope, and the run ended clean. Observed with a bracket too.

     The doctor of 1.15.0 ends clean on every one of these files, and so
     does the reader as this release had built it.

  3. Among the bindings. A line there opens a quotation mark, the line
     beneath it is named for a binding and holds a pattern, the line after
     closes the mark, and the binding is stated nowhere else. The parser
     gives the bindings no such binding. The doctor of 1.15.0 read the
     pattern as the token prefix, one that every line matches, and ended
     clean with neither finding reported. This release reads a prefix as
     the text it is, so both are reported, and it still does not say that
     the binding is missing.

  4. A block written twice at the margin. Since the fourth addendum that is
     a finding, and the finding says the first is read and the second is
     not. As built, the lines beneath both were read as one block. Observed
     with the deviations key: a second block, holding one entry scoped to
     every path, suppressed both findings in the run that said it was not
     read. The doctor of 1.15.0 reads the two the same way, says nothing,
     and ends clean. Two blocks of bindings are read as one in the same way.

  5. The indentation rule of the sixth addendum, as built, is applied to the
     text of a value. Observed on a file the parser accepts: a reason
     written as a literal block, one line of its text indented with a tab
     after its spaces. The changed reader reported the tab, ended the entry
     there, and reported the status and the date beneath it as missing. The
     file states both, and the tab is part of what the reason says.

WHAT CHANGES

  In the ledger, a value that opens a quotation mark, a bracket or a brace
  and does not close it on the same line is a finding that names the line.
  The entry it stands in is not read: none of its fields is held to
  anything, and its scope suppresses nothing. Nothing beneath the line is
  read until a list mark at the column of the ledger's own opens the next
  entry. It is so wherever in the ledger the line stands: a field of an
  entry, a line inside one of its fields, the line of its list mark, or a
  line with no entry open. A tag or an anchor written before the value is
  stepped over when the doctor looks for what the value opens.

  A line that is the text of a value is not held to this, nor to the
  indentation rule of the sixth addendum. Inside an entry, what stands
  deeper than a line that states a value is that value's text: the rest of
  a folded or a literal block, or of a plain value written over lines. It
  is passed over, as it always was. What stands deeper than a line that
  states a key and no value is structure, and is held to both rules.

  Outside the ledger — the keys at the margin, the bindings, and any other
  block — a value opened and not closed on its line is a finding, said once
  for the first. What is deeper than a line that states a value is passed
  over there in the same way. The values are read as they were.

  A double-quoted value ends at the first quotation mark that has no
  backslash before it, which is the mark that closes it in YAML. Nothing
  else that a value writes with a backslash is interpreted. This replaces
  the reading the sixth addendum gave, under which the value ended at the
  next mark whatever stood before it.

  A block written twice at the margin is read once. The first is the one
  read, as the finding has said since the fourth addendum, and the lines
  beneath the second are no part of the bindings or of the ledger.

  Each change has a control that names its finding and names the findings
  that have to remain, a correct file that passes, and a defect planted
  against both before the commit. The random ledgers are written again with
  values that run over lines among them: wrapped at the column of the
  fields, short of it and deeper than it, in quotation marks, in brackets
  and in braces, and folded text that holds lines shaped like fields. The
  reader is run on those and on the fifteen hundred of the sixth addendum,
  and what both show goes in the record with its figures.

WHAT THIS DOES NOT CLOSE

  A quoted value whose later lines stand deeper than its key is valid YAML,
  and so is a bracketed one written that way. Each is a finding now. The
  doctor reads a value on one line. A value that has to run over lines is
  written as a folded or a literal block, whose text is passed over, and
  such a value is still read as its first line.

  What is text is decided by the column a line stands at and by the line
  above it, not by parsing. With no entry open nothing in the ledger is
  taken for text.

  A value written after a tag or an anchor is read with the tag or the
  anchor in it, as it was. Brackets and braces that close on their line
  are not read into: a scope written as a bracketed list scopes nothing,
  as before.

  The bindings are still read a line at a time, at whatever depth, and a
  tab there is still not reported.

  The doctor is still not a YAML parser. What is refused is what was found
  to change whose field a line is, or what a value says.

WHAT IT DOES TO A PROJECT

A project whose ledger holds a quoted value wrapped over lines, or a
bracketed one, gets a finding that names the line. Until the value is
written on one line, or as a folded block, the entry it stands in is not
read and what that entry scoped is reported. A conformance file with such
a value outside the ledger gets the finding and is otherwise read as it
was.

A file whose deviations key or bindings key stands twice at the margin
already drew a finding. The second block is no longer read, so what its
entries scoped is reported, and a binding stated only there is reported
missing.

A ledger whose folded or literal text holds a tab is read as it was
through 1.15.0, without a finding.

A ledger written as the template shows one is read exactly as it was. The
changelog says all of this, among what a project moving its pin checks.

SCOPE

No file beyond those the opening notification lists.

PROVENANCE

Inferred, all of it. The operator has seen none of it. Nothing here is
released, pushed or tagged.

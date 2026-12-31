NOTIFICATION — Conformance defaults, fifth addendum: what is written inside a field of a ledger entry is not the entry's, and four places where what was built is stated exactly
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Five things. The reader of the third and fourth addenda is built in a copy of
the doctor kept outside the repository, and the doctor here does not hold it
yet: the first two things below are filed before they are written into it.
The other three were written in the working tree before this was filed, and
are there, uncommitted, as it is filed: one sentence of the doctor's README,
one sentence of the conformance template, and a change to how the rehearsal
reads the ledger, with its proofs.

WHAT WAS FOUND

Each was found while the reader the third addendum describes was being built
and tested, and each was observed by running.

  1. A line indented beneath a field of an entry was read as a field of the
     entry, where it began with the name of one. The third addendum says a
     list inside an entry is not read. Through 1.15.0 it was, in part: a list
     inside an entry, or a field holding fields of its own, whose lines
     include one named scope, gave that scope to the entry. Observed with an
     entry that states no scope and holds, inside another field, a scope of
     every path: the doctor suppressed every finding of the entry's rule, and
     the run ended clean.

  2. The third addendum says anything on the deviations line other than an
     empty list is a finding. A file may also say there is no value there in
     the words YAML has for it: a tilde, or null. The doctor of every release
     reads those as no deviation recorded, as it reads a file with no
     deviations key at all. No entry is read from such a line and nothing is
     suppressed by it. A finding there would be raised against a well-formed
     file, for nothing.

  3. The third addendum says a ledger whose every entry begins with its id is
     read exactly as before. That holds where the fields of an entry stand
     beneath its id, at the id's column, which is where a YAML mapping has
     them and where the template shows them. Fields written deeper than the
     id were read through 1.15.0. They are not fields of the entry, and under
     this change the entry is reported as missing each of them.

  4. The conformance template says what each field of an entry means and does
     not say how an entry is written. The doctor's README now does. A project
     writing an entry reads the template, and may never open the README.

  5. The rehearsal read the ledger of the published template less closely
     than the first addendum says it does. That addendum says every field
     that holds a value has to be refused by the doctor under its name, and
     that the two lists are published empty. A template that published the
     fields of an entry under the ledger with no list mark before them was
     passed: the rehearsal skipped every indented field beneath the ledger as
     part of an entry, whether one had been opened or not. A template whose
     entry had its list mark at the margin of the block was failed, as a line
     that is neither a field nor an entry, and not as the deviation it
     records.

WHAT CHANGES

  The fields of an entry are the lines at the column of its first line of
  content. What is indented deeper is inside one of them, and is not read:
  a list, a field that holds fields of its own, or the later lines of a
  longer value.

  On the deviations line, each of these records none: nothing at all, an
  empty list, a tilde, and null in the three spellings YAML reads. Anything
  else on that line is a finding, as the third addendum says.

  The README and the changelog say "read exactly as it was" of a ledger
  written as the template shows one: each entry beginning with its id, its
  fields beneath at the id's column, each written once.

  The field reference of the conformance template gains one sentence, on how
  an entry is written, that the doctor reads the ledger a line at a time, and
  what it reports. No slot, no value and no line of the block changes.

  The rehearsal takes a list mark at any column for an entry of a list, and
  asks about a field written under the ledger with no entry open as it asks
  about any other field. Each has a proof, and each proof fails against the
  rehearsal as it stood.

WHAT THIS DOES NOT CLOSE

  Nothing further. The three limits the third addendum lists stand, and the
  first of the changes above is the reason one of them is true: what is
  inside a field of an entry is not read, so a scope written as a list of
  globs scopes nothing.

WHAT IT DOES TO A PROJECT

A project whose ledger holds a list or a set of fields inside an entry, with
a line in it named for a field the doctor reads, gets a different result. A
scope that was taken from inside the entry is no longer the entry's: what it
suppressed is reported. A status, a date or a reason taken from there is no
longer read, and the entry is reported as missing it unless it states its
own. The changelog says so, among what a project moving its pin checks.

SCOPE

No file beyond those the opening notification lists.

PROVENANCE

Inferred, all of it. The operator has seen none of it. Nothing here is
released, pushed or tagged.

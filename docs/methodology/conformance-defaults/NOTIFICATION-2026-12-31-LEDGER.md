NOTIFICATION — Conformance defaults, third addendum: the doctor gives a ledger entry's fields to the entry before it
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Filed before the change is written. The finding was observed by running the
doctor of the working tree, which reads the ledger as the doctor of every
release since 1.3.0 has.

WHAT WAS FOUND

The doctor opens a ledger entry at a line that begins "- id:", and at no
other. Every field line after it is given to the entry that is open. So:

  An entry whose first key is not its id is not opened, and its fields go to
  the entry before it. Observed with two entries: the first accepts one folder
  of stylesheets against the token rule; the second is written with its rule
  first, names another rule, and is scoped to the source tree. The doctor
  suppressed the token-rule finding in the source tree, which nobody had
  accepted, and reported the one in the folder that had been. It said nothing
  of the second entry. A scope written for one rule was applied to another.

  Where such an entry is the first in the ledger, or the only one, it is
  dropped. Nothing is suppressed and nothing is said: not that it has no id,
  and not that anything else in it is missing.

  A ledger written on the deviations line itself, in brackets, is not read,
  and nothing is said.

The session was in this reader to add the refusal of the example's text, and
found the fault by reading what it was adding to. It is the fifth finding of
the opening notification again — a run that says nothing about what it did not
read — and worse, because here what it did read went to the wrong entry.

WHAT CHANGES

  An entry opens at a list mark, whatever key follows it, and its id is read
  wherever in the entry it is written. A list mark indented deeper than the
  first one in the ledger is inside an entry and opens nothing.

  An entry that states no id is a finding. So is a field of the ledger written
  before any entry is open. So is anything on the deviations line other than
  an empty list.

  A ledger whose every entry begins with its id is read exactly as before.

WHAT THIS DOES NOT CLOSE

  - A field of an entry that the doctor does not know is passed over, as
    before. A known field misspelt is one of those, and is loud only through
    what goes missing: a status, a reason, or a suppression.
  - A value written over several lines is read as its first line.
  - A list inside an entry is not read. A scope written as a list of globs
    scopes nothing, and the findings it was meant to cover are reported.

  Each is declared in the doctor's README and planted.

WHAT IT DOES TO A PROJECT

A project whose ledger holds an entry that does not begin with its id gets a
different result from the doctor of this release, in one of two ways. An entry
that was dropped is read: it is held to the hygiene every entry is held to,
and its scope suppresses what it names. Fields that went to the wrong entry go
back to their own, so a finding that was suppressed by a scope nobody wrote
for its rule is reported, and one that was reported against an accepted
deviation is suppressed. The changelog says so, among what a project moving
its pin checks.

SCOPE

No file beyond those the opening notification lists.

PROVENANCE

Inferred. The operator has seen none of it. Nothing here is released, pushed
or tagged.

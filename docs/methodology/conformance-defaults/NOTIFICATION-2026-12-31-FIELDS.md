NOTIFICATION — Conformance defaults, first addendum: the rehearsal reads the fields from the file, and three limits stated
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Filed after a first form of the change was written in the working tree, and
before any of it is committed. Each addendum of the arc before this one was
filed before the change it describes was written. This one was not. What the
first form showed is the reason it exists, and the session's entry records the
order as it happened.

WHAT WAS FOUND

The opening notification says the rehearsal fails unless the doctor refuses
every decision in the published conformance file by name. The first form
written kept those decisions as a list of eight names inside the rehearsal.
Its header then had to declare a form it could not see: a field the template
gains later, published with a value. That is the defect this session exists to
repair — a value where a decision belongs, in a file nobody has opened — left
open for the next field to walk through.

Three more things were found while the proofs were being written.

  1. The block can state a field twice. The doctor reads the first. A slot
     followed by a value satisfies the question and leaves the value in the
     file.

  2. The published roster names the doctor, and the conformance template is
     what the doctor reads. Either can leave the tree without the other. With
     the doctor's line off the roster, a rehearsal that finds one of the two
     missing has nothing to ask, and passes.

  3. Two limits of the doctor that the opening notification does not list.

     The date of a ledger entry. The example entry carried 2026-01-01 through
     1.15.0, the same default this session refuses in the two dates above it.
     In an entry it is held to its form and to nothing else.

     The cross-module binding. It is held to its three values, and no check
     reads a tree against the one chosen. The doctor's documentation says, in
     its opening paragraph, that a binding nothing checks is a comment.

WHAT CHANGES

  The rehearsal reads the fields from the published file, the way the doctor
  reads them: the first fenced yaml block, a key at the margin or a key
  indented under one, the value after the colon. Every field that holds a
  value has to be refused by the doctor under that field's name. Three fields
  state no decision and are held to that: the file's own format version, and
  the two lists, which have to be published empty.

  It also fails when the block states a field twice; when the block holds a
  line that is neither a field nor an entry of a list, because what such a
  line states was not asked about; and when a conformance template is
  published with no doctor carried, or a doctor is carried with no conformance
  template published.

  The new proofs say why. A control in the harness has counted as fired when
  the guard exited 1, and a refusal when it exited 2. Each new control also
  requires the finding it was written for, in the guard's own words, and each
  new refusal its reason. A control satisfied by some other finding has shown
  nothing about its own.

  The first holding in the doctor's proofs moves its two dates past the floor.
  They were 2026-01-01, written as filler. Under this change they would be two
  findings in a fixture that is there to plant others. No declaration that has
  shipped changes its text.

WHAT THIS DOES NOT CLOSE

  - A tree that publishes no conformance template and carries no doctor.
    Nothing is asked, the rehearsal passes, and its closing lines say that the
    question was not asked. Declared in the rehearsal's header, and planted.

  - The date of a ledger entry. What that date is the date of has never been
    defined: the day the entry was written, or the day the departure began.
    Under the second reading a date older than the file that holds it is
    correct. Refusing one would tell a project that dated a real entry that
    way that its record is wrong. That is a decision about what the field
    means, and it is the operator's. Stated in the doctor's documentation,
    planted, and listed as an open decision.

  - The cross-module binding stays enforced by nothing. Stated in the doctor's
    documentation, which implied otherwise, and planted. Recorded as debt.

SCOPE

No file beyond those the opening notification lists.

PROVENANCE

Inferred, all of it. The operator has seen neither the plan in the opening
notification nor this change to it. Nothing here is released, pushed or
tagged.

NOTIFICATION — Independent Enforcement, second addendum: the two clauses of fse-core's own gate that nothing runs
Filed: 2026-12-30
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-30.md

Filed before the work it describes. Neither guard named below exists as this is
written, in the working tree or anywhere else.

THE FINDING

Universal Standing Order 20, as this arc drafts it, says every check a project
relies on is on one declared list, and that a check on no list is a finding.
Pricing that against fse-core before it lands turned up the two oldest checks
in the repository. Its own VALIDATE gate, written in SESSION_01 and unchanged
since, has two clauses:

  (1) all internal links and file paths in the changed documents resolve;
  (2) the methodology blocks are unchanged unless the change is an explicit
      methodology version bump.

Neither has ever been a check. Each is a sentence the session reads and then
reports on. Under the order this arc writes, that is a check on no list — and
under order 14, which has said since 1.3.0 that a rule existing only as prose
is unenforced, it was already a debt nobody had recorded.

Both have failed in practice, which is why they are not left as prose:

  - Clause 2's subject, the version, is restated in three living places beside
    the file that holds it. Those copies have gone stale more than once and
    were corrected by hand each time, on the operator's instruction, after a
    reader noticed.
  - Clause 1's subject is broken today. The changelog's version headings are
    reference links, and the five newest have no definition, so they render as
    bracketed text where the thirteen older ones render as links. Nothing
    reported it.

A rule this arc adds is not allowed to land with its author in breach of it. So
both clauses become guards here, on the roster, in the same commit as the order.

WHAT IS ADDED

  tooling/doc-paths/check-doc-paths.sh
      Every Markdown link to a path in the repository resolves to a tracked
      path, in every tracked document. Every path written in a code span that
      starts at one of the repository's own top-level directories resolves, in
      every document not named as a historical record. Records — the
      changelog, the state file, filed notifications — say what was true when
      they were written and are not held to today's tree; which documents are
      records is stated on the roster line, where it is reviewed with the
      roster, and not inside the guard.

  tooling/version-event/check-version-event.sh
      The version is one fact. VERSION holds it; every named mirror must agree;
      the changelog's newest entry must be that version and every version
      heading in it must have its link definition. And clause 2 itself: where
      the methodology block differs from the block at the last release tag, the
      version must be greater than that tag's. A commit that carries a release
      tag carries that tag's number.

  Both land with their blind forms declared and planted, clean cases, and the
  conditions under which they refuse. Both go on fse-core's roster.

TWO SMALLER THINGS FOUND ON THE WAY, ALSO IN SCOPE

  - The declaration-coverage guard finds a guard by the name of its script. A
    directory whose script is named otherwise is skipped without a word, and
    fse-doctor is one. That is a blind form nobody had written down. It is
    declared and planted here. Bringing fse-doctor's own declarations under the
    scheme is not attempted in this arc and is recorded as open.
  - The gate roster this arc publishes for adopters, in the template, is a
    second list. Two lists drift. The roster guard gains a mode that holds the
    template's roster against the tooling this repository ships, so a guard
    added here and left out of the template fails here.

WHAT THIS DOES NOT AUTHORIZE

No change to the methodology block beyond what the opening notification names.
No change to what any existing guard decides: the declaration-coverage change
adds a declaration and its proof, and nothing else. Historical records are not
rewritten to satisfy the new guards, with one exception that is not a rewrite:
the changelog gains the five link definitions its own headings have been
missing, because a heading that points nowhere is a defect in a living index
and not a statement about the past.

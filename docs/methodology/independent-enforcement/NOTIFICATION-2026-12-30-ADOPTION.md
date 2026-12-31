NOTIFICATION — Independent Enforcement, third addendum: a project built from the published templates fails the published guards
Filed: 2026-12-30
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-30.md

Filed before the changes it describes. The opening notification's phase 4 work
is to wire the guards into onboarding, so that an adopter's first session runs
them. Before writing that wiring the session rehearsed it: a throwaway project
was built from the templates exactly as published, with the tooling copied in
beside them, and the gate roster was run. Eight of fifteen gates did not pass.
None of the eight failures was the adopter's doing.

WHAT THE REHEARSAL FOUND

  - Three record guards refuse. counter-point, run-provenance and stale-claim
    read a session log table and session-numbered history entries. The
    published state-file template has neither: its one history entry is headed
    by a date, and it has no table to claim an identifier in. An adopter cannot
    satisfy Universal Standing Order 15 with the file fse-core hands them.
  - Two of those guards would pass on nothing even then. Their default floors
    are fse-core's own history — session 24 and session 20 — so a project on
    its fifth session has every entry below the floor.
  - The read-surface guard refuses. It needs an ignore file, and fse-core
    publishes none. It keeps one for itself.
  - The boundary guard fires on fse-core's own permission template. Installed
    where the template says to install it, the file's deny list names
    home-directory paths, and the exception fse-core declares for it names the
    template's path, not the installed one.
  - The structural pass fires on the proof harness. The harness plants stub
    markers as fixtures, and writes them as literals in its own source, which a
    project that carries the tooling then carries too.
  - Two documents name paths that exist only here.

The published record describes these guards as what an adopter runs. Until now
no one had run them as an adopter. That is the general case this arc is about,
found once more in the place the arc was about to describe.

WHAT CHANGES

  templates/FSE_STATE.md        gains the session log table and the
                                session-numbered entry, with the markers the
                                record guards read.
  templates/.claudeignore       NEW — the read-surface floor, for an adopter to
                                install. fse-core's own stays as it is.
  templates/FSE_DISCOVERY.md    one line reworded so that it names no path a
                                project may not hold; this is in addition to
                                the security fields the opening notification
                                already places here.
  tooling/counter-point,        the default floor becomes session 1. fse-core's
  tooling/run-provenance        own floors move onto its roster lines, where
                                they are stated and reviewed, and stop being
                                what every other project inherits unasked.
                                This changes what two existing guards decide
                                when run bare, in the direction the first
                                addendum already set: stricter.
  tooling/blind-spot-proofs     the stub-marker fixtures are assembled at run
                                time. What is planted is unchanged; the
                                harness's source no longer holds the markers.
                                And a new proof: a project is built from the
                                templates and the tooling, its slots are
                                filled, and its roster must pass. The rehearsal
                                becomes a gate, so the templates and the guards
                                cannot drift apart again without this
                                repository's own roster going red.
  tooling/doc-paths             a document carried in from elsewhere can be
                                named as such, like a record, on the roster
                                line; an adopter's copy of these guards'
                                documentation describes no tree in particular.

How a project obtains the tooling is stated for the first time, in the
onboarding prompt: it carries a copy, taken at the release it pins, and records
the commit that release resolved to. A control fetched when it is run can
change between the review and the run.

WHAT THIS DOES NOT AUTHORIZE

No change to the methodology block beyond the opening notification. No guard is
loosened. The boundary guard is not changed to accept the permission template:
an adopter declares that exception themselves, in onboarding, where the
operator approves it — a default exception shipped to every project would be
one nobody declared.

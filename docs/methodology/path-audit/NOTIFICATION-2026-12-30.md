NOTIFICATION — VALIDATE path audit, path-sanitizer, deny-by-default template
Filed: 2026-12-30
Session: SESSION_25
Session shape: Heavy (methodology block edit + version event)

Filed before implementation. Arc 5 of five, and the last of the aligned
Security & Isolation specification.

A FINDING AGAINST THIS REPOSITORY'S OWN ARC 3

Measuring what a second path guard would add turned up two forms the arc 3
guard does not catch and did not declare. Both were demonstrated rather than
reasoned about, in throwaway repositories:

  1. RELATIVE TRAVERSAL to a destination outside the pattern set.
     `cp ../../sibling-checkout/.env ./grabbed`, tracked and committed, exits 0.
     The matcher keys on absolute forms — home directories, /etc, drive paths —
     so a traversal lands only when its destination happens to be one of them.
     `../../../etc/passwd` is caught, and it is caught for the wrong reason: the
     `/etc/` matched, not the `../`.

  2. UNTRACKED FILES. `git ls-files` enumerates the index. A script that reaches
     outside the root and is never added is invisible to the check entirely.

Neither appears in that guard's declared blind spots, which name prose, runtime
assembly, history and siblings, and the session itself. Universal Standing Order
14 clause 4 exists for exactly this: a guard that keys on a form states the form
it cannot see, and a blind form that goes undeclared is the one nobody compensates
for. Arc 3 declared four and had six.

That is recorded as a defect in shipped work, not presented as this arc's
discovery. The correction is part of this arc: the declaration is amended to name
both, and both are covered.

WHAT path-sanitizer ADDS, STATED NARROWLY

It would be easy to ship a second guard that mostly repeats the first. It does
not:

  - `workspace-boundary` reads the index at VERIFY — tracked files, committed or
    staged, as the repository stands when the session opens.
  - `path-sanitizer` reads what is about to land, at VALIDATE: the working tree
    including untracked files, and relative traversal in added content, which is
    the form the first guard cannot see at all.

The timing difference matters less than the coverage difference, and the coverage
difference is the two forms above. Where the two guards overlap, the sanitizer
does not re-report: a tracked absolute-path reach is the boundary check's finding
and stays there.

WHY A VALIDATE STEP RATHER THAN ANOTHER STANDING ORDER

USO 19 already states the rule. What was missing was a phase that runs the check
against the change rather than against the repository. VALIDATE is where the
self-healing loop already inspects what the session produced, so the information
is in hand. No standing order is added.

THE SESSION-LEVEL GAP IS NARROWED, NOT CLOSED

USO 19's largest blind spot is that its evidence reads the repository rather than
the process: a session that writes outside the root and commits nothing leaves no
trace. The sanitizer narrows this — untracked files in the working tree are now
in scope, which is where such a write most often lands. It does not close it. A
write to a path outside the working tree leaves nothing for any repository-scoped
guard to find, and no check shipped from inside a repository can change that.
This is stated plainly because the alternative is a reader assuming arc 5 finished
the job.

THE SETTINGS TEMPLATE

`templates/.claude/settings.json`, deny-by-default. This is adopter scaffolding
and names a specific client, which is acceptable where methodology text is not:
templates are versioned with the repository and edited by whoever adopts them,
and the same reasoning already placed client-specific ignore filenames in
`context-fence` rather than in the block.

A deny list that is wrong is worse than none — too permissive and it reassures,
too strict and it is switched off in a week. So the template denies a short,
defensible set, each entry annotated with the standing order it serves, and says
in its own header that it is a floor to be extended rather than a finished
policy.

PLACEMENT

  FSE.md                                   VALIDATE step list
  templates/FSE.md                         methodology block mirror
  templates/.claude/settings.json          NEW — deny-by-default scaffolding
  tooling/path-sanitizer/                  NEW
  tooling/workspace-boundary/              blind-spot declaration corrected
  tooling/blind-spot-proofs/prove.sh       declarations for both
  VERSION, CHANGELOG.md, README.md         version event
  FSE_STATE.md                             session record

PROTECTIONS

  - The FSE START ... FSE END blocks stay byte-identical in root and template.
  - Additive. No standing order is added, altered, renumbered or withdrawn; the
    roll stays 1..19 with 2 withdrawn in place.
  - Controls land with planted violations in the same commit, clean cases
    included, and the two newly-found forms are planted specifically.
  - The arc 3 correction is made in this arc and not deferred.

SCOPE

  This notification authorizes the VALIDATE path-audit step, `path-sanitizer`
  with its proof declarations, the corrected `workspace-boundary` declaration,
  the deny-by-default settings template, and the version event to 1.13.0.

  It does not authorize adding or altering a standing order, nor amending the
  VERIFY, PLAN or EXECUTE step lists.

  Still open after this arc, and not closed by it: SESSION_19's question on the
  notification gate's scope, and the clause 4 gap from SESSION_22 —
  `notification-gate` is absent from `prove.sh`'s guard list, which is the same
  defect class as the arc 3 finding above and now has a second instance
  supporting it.

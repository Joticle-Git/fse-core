NOTIFICATION — Independent Enforcement, eighth addendum: two verdicts that depended on where the guard was run
Filed: 2026-12-31
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-31-NAMES.md

Filed before the changes it describes. Both faults were found while carrying
out the seventh addendum, by reading the two path guards line by line, and both
were demonstrated in SESSION_26 against released guards before this was
written. The first cannot be seen from fse-core: it needs a project whose top
directory holds a script or a configuration file, and this repository's holds
none.

WHAT WAS FOUND

  the list of names   path-sanitizer holds its list of file names as patterns
                      in a variable, and walks the list in a way that has the
                      shell expand each pattern against the directory the guard
                      was started in. Started from a project's top directory
                      holding `run.sh`, the pattern for shell scripts became
                      `run.sh`, and no other script was read. The guard as
                      released in 1.13.1 reported one scannable file and no
                      reach, and exited 0, on a project whose tracked
                      `scripts/steal.sh` copies a file from outside the root by
                      traversal. Started from an empty directory against the
                      same project, it reported the reach. It has done this
                      since 1.13.0, the release it shipped in. Most projects
                      hold a script or a configuration file in their top
                      directory.

                      The sixth addendum gave the boundary guard the same list
                      and, in this session's working tree, the same way of
                      walking it. That copy has the same fault, and was never
                      committed. No proof showed either one: every fixture is
                      run from the harness's own directory, and the top
                      directory of the rehearsed project holds no file on the
                      list.

  where a link        The boundary guard decides whether a tracked symlink
  leads               leaves the root by changing directory along its target in
                      the working tree and comparing where it arrives with the
                      root, as text. A link to `../repo-secrets/key` passed
                      when a directory of that name stood beside a root named
                      `repo`, because one name begins with the other. The same
                      link was a finding where no such directory stood. A link
                      whose target is rooted with a backslash passed: nothing
                      in the check reads a leading backslash as a root. A link
                      that stays inside the root was a finding wherever the
                      directory it points into had not been created. The
                      verdict depended on what stood beside the checkout.

WHAT CHANGES

  the list of names   is split once, by a means that does not expand it, in
                      both path guards. The same is done where the sanitizer
                      walks the components of a path.

  where a link        is decided from the index alone: the link's own
  leads               directory and its target, resolved as text, with either
                      separator. A target that climbs above the root is a
                      finding. So is one that passes through another tracked
                      symlink and then climbs, because where that lands cannot
                      be read without following it; this is stricter than
                      before. A rooted target is a finding whichever separator
                      roots it. A link that stays inside the root passes
                      whether or not what it points at exists; this is the one
                      change in these addenda by which something that failed
                      now passes, and what failed was a false finding.

  proofs              each path guard is run from inside a project whose top
                      directory holds a file of every name on the list, with a
                      reach one directory down in a file of every such name,
                      and must report every one. Each link above is planted
                      alone.

WHAT THIS DOES NOT DO

It does not change the list or the forms.

The two faults make one point about the proofs — a guard run only from the
harness's directory has been shown to work from there — and the proofs take it
up for these two guards only. The other guards were read for a pattern the
shell expands. notification-gate passes one to git unquoted; it changes to the
root first, so the expansion does not depend on where it was started. mcp-audit
walks connector names as shell words, so a name holding a blank or a pattern
character is reported as something else, and is reported. Both are recorded as
open and neither is changed here.

No change to the methodology block. No historical entry is rewritten.

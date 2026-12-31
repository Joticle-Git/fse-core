NOTIFICATION — Independent Enforcement, seventh addendum: files that were listed and not read
Filed: 2026-12-31
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-31-CLAIMS.md

Filed before the commit that carries what it describes, and not before all of
the work. The first change below was written into the working tree while the
sixth addendum was being carried out, and was then found to be something that
addendum does not say. The second was found by asking what else the path guards
list and do not read. Both were demonstrated in SESSION_26 against the guards
as the last commit holds them.

WHAT WAS FOUND

  nothing to read     The two path guards pass on a repository in which they
                      read no file. Given one holding a document and a Java
                      source file that names a home directory, the boundary
                      guard reported that nothing tracked reaches beyond the
                      root, the sanitizer reported no scannable file and no
                      reach, and both exited 0. A check that passes on an
                      empty subject set is the condition Universal Standing
                      Order 14 names. The sixth addendum made counter-point
                      refuse on one and did not say the same of these two.

  a name git quotes   Three guards take the list of files from git in its
                      default form, in which a name holding a character
                      outside ASCII is printed quoted and escaped. The guard
                      looks for a file under the quoted form, finds none, and
                      goes on to the next without a word. A tracked script
                      with an accented name, copying a key out of a home
                      directory, left the boundary guard green. An untracked
                      one holding a traversal out of the root left the
                      sanitizer green. A tracked source file holding a stub
                      marker was not reported by fse-doctor, which reported
                      the same marker in the file beside it. A tracked symlink
                      to the system's password file, which the boundary guard
                      reports under a plain name, passed under an accented one.
                      That guard also passes over a symlink whose target it
                      cannot read, where it should refuse.

WHAT CHANGES

  the two path        refuse when they find no file to read and none excepted.
  guards              The sanitizer does so when asked about the working tree.
                      Asked only what is staged, a change that stages no such
                      file is a pass, and the closing line says that nothing
                      was read. The sanitizer's closing line says how many
                      files it did not read, and why.

  the three guards    take names from git unquoted, one name to a record, so
                      that every name listed is the name looked for. The
                      boundary guard reads a symlink's target from the object
                      the index names for it, not by its path, and refuses
                      when it cannot read one.

  proofs              a repository holding nothing either path guard reads;
                      and, for each of the three guards, a violation it
                      already catches, in a file whose name is outside ASCII.

WHAT THIS DOES NOT DO

It does not change which files a guard reads by name, or what it looks for in
them, and it makes no guard more lenient: a repository that failed before fails
now.

The other guards were read for the same fault when this was written. The secret
scan and the roster check already take names unquoted. context-fence walks the
directory and takes no names from git. doc-paths takes them with quoting turned
off for characters outside ASCII, which leaves a name holding a double quote, a
backslash or a control character still printed quoted. Whether it then skips a
document so named was not demonstrated: the machine this was written on cannot
hold such a name. It is recorded as open and not changed here.

No change to the methodology block. No historical entry is rewritten.

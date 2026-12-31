NOTIFICATION — Independent Enforcement, ninth addendum: a verdict that depended on the locale, and a file passed over for one byte
Filed: 2026-12-31
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-31-WHERE.md

Filed before the changes it describes. The eighth addendum ended on a point
about the proofs: a guard run only from the harness's directory has been shown
to work from there. The same holds of the locale. Every run in this arc was
made on one machine, in a shell with no locale set, where a text tool takes a
file as bytes. A build server's shell, and most developers', set a UTF-8
locale, and there the same tools take a file as characters. Both faults below
were demonstrated in SESSION_26 on this machine, by setting the locale, before
this was written. What could not be observed here is said to be so.

WHAT WAS FOUND

  the locale          Fifteen of the nineteen scripts under tooling/ read text
                      in whatever locale they are started in. Under a UTF-8
                      locale, the grep on this machine answers a matching line
                      that holds a byte outside UTF-8 with a notice that a
                      binary file matches, in place of the line, and reads no
                      further in that file. One such byte is enough, and a
                      word pasted from a document in an older encoding puts
                      one there.

                      stale-claim reads the rows of the session log that way.
                      Given a log whose second row holds such a byte and whose
                      third is a claim opened 358 days earlier and never
                      closed, the guard as released in 1.13.1 reported the
                      claim when no locale was set. Started under en_US.UTF-8
                      it read no row after the second, took the notice for a
                      row, and exited 2 on a date it could not parse: a
                      refusal, for a reason that has nothing to do with the
                      claim, and no word about the claim.

                      run-provenance finds the entries of the record that way.
                      With the byte in the heading of an older entry, the
                      guard as committed in this arc reported the newest
                      entry's missing run line when no locale was set. Under
                      en_US.UTF-8 it stopped on a shell error and exited 1,
                      which a reader takes for a finding and is not one.

                      workspace-boundary reads each file for its forms that
                      way. A reach on a line holding the byte was reported
                      under both, and under en_US.UTF-8 the finding quotes the
                      notice and not the line.

                      Not observed, because this machine holds grep 3.0: that
                      tool's release notes say that from 3.5 the notice is
                      written to standard error. Each of these guards reads
                      standard output. Read against that, on such a grep the
                      notice is not taken for a row, a heading or a line, and
                      there is nothing where it was. stale-claim then reports
                      no open claim below the byte. run-provenance loses every
                      heading from the byte on, so the entry above it runs to
                      the end of the file and passes on an older entry's run
                      line, which is the fault the fifth addendum corrected,
                      arriving by another road. workspace-boundary reports
                      nothing for the line. Each is a pass on what was not
                      read, and it would happen at the enforcement point and
                      not in the session that prepared the change.

                      Other tools follow the locale too: the order a sort
                      puts lines in, and what a range in a pattern matches.
                      The order was seen to differ on this machine. Neither
                      was seen to change a verdict.

  one byte            A NUL is the other byte that is not text. The two path
                      guards ask grep whether a file is binary and pass over
                      one that is, and a script holding one NUL byte is binary
                      by that test. Given an untracked script that holds a
                      traversal out of the root and one such byte, the
                      sanitizer as released reported no reach and exited 0. It
                      has declared "binary files" as a form it cannot see
                      since 1.13.0, the release it shipped in. A script with
                      one stray byte in it is not what a reader takes that to
                      mean.

                      The boundary guard as released did report such a file.
                      This session's rewrite of that guard added the same
                      test to it, committed in a1de952, and with the test the
                      same pass: "1 more not read, being binary or empty", and
                      exit 0. No addendum named that change. It is a guard
                      made weaker by this arc, found before the arc was
                      pushed.

WHAT CHANGES

  the locale          Every script under tooling/ sets the C locale before it
                      reads anything, so that each text tool takes a byte as a
                      byte on every system and under every setting. The entry
                      point does the same for its own reading, and starts each
                      gate under the locale the entry point was itself given:
                      a project's own check on the roster may need the one it
                      has, and a guard carried under tooling/ sets its own.

  one byte            The two path guards read a file on their list as bytes,
                      whatever it holds. A file holding a NUL byte is read,
                      and the closing line says how many such files there
                      were. A file with nothing in it is still nothing to
                      read. The sanitizer's declared form narrows from binary
                      files to the scan ceiling. The boundary guard's
                      declaration of a file that is not text stands for an
                      encoding in which the forms are different bytes — UTF-16
                      is the usual one — and such a file is now read, counted,
                      and matched by nothing.

                      fse-doctor's two readings of file content are made the
                      same way, so that a marker in a file holding a NUL byte
                      is reported at its line.

  proofs              A proof that every script under tooling/ sets its
                      locale. For stale-claim, run-provenance, the two path
                      guards and fse-doctor, a fixture of the kind above, run
                      under a UTF-8 locale by name and held to the finding it
                      gives under none, in the same words. The harness says
                      which UTF-8 locales take effect on the system it is run
                      on, because on a system that has none these pass without
                      having tested anything. For each path guard, a script
                      holding one NUL byte and a reach. For the entry point, a
                      gate that reports the locale it was started under.

WHAT THIS DOES NOT DO

The secret scan already sets its locale. It also passes over a file that
holds a NUL byte, declares that it does, and is not changed here: read as
bytes, a compiled file is a great deal of noise to a scanner that measures
entropy. Recorded as open, for the arc on the read surface.

It does not make any guard read an encoding. A script saved as UTF-16 holds
none of the forms as the guards know them, before and after.

It does not show any of this on the three systems the enforcement point
names. Nothing in 1.14.0 has yet run on any of them.

No change to the methodology block. No historical entry is rewritten.

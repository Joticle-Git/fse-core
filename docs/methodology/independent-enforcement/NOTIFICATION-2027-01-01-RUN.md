NOTIFICATION — Independent Enforcement, thirteenth addendum: what the first enforcement run found
Filed: 2027-01-01
Session: SESSION_29
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-31-HEADER.md

Filed before the changes it describes. The branch that carries 1.14.0 was
pushed by the operator on 2026-12-31, and the enforcement definition ran for the
first time, against 05bc525, on the three systems it names. Until then nothing
in this arc had executed anywhere but one Windows machine. This addendum says
what that run showed and what it found, read from the run's own logs.

WHAT THE RUN SHOWED

  Linux               18 gates run on the enforcement side, each passed, and
                      the harness confirmed 363 declarations. The job took 38
                      seconds.

  Windows             the same 18 gates and the same 363 declarations, in ten
                      minutes.

  macOS               the same 18 gates, each passed, and the same 363
                      declarations, under bash 3.2.57 and the system's own awk.
                      The job was cancelled at its ceiling of 45 minutes, a
                      twentieth of a second after the entry point printed that
                      every gate had passed. The check a platform rule would
                      require is red.

  the three together  from the entry point's first line to its last, what the
                      three systems printed is the same line for line, but for
                      the line that names the system, the seconds beside each
                      gate, and one line on macOS, which is the second finding
                      below.

WHAT WAS FOUND

  a cost              On macOS block-parity took 602 seconds and
                      notification-gate 1,981. No other gate took more than
                      six; the harness took 41 and the rehearsal 60.

                      Both guards ask whether a methodology block holds
                      anything by removing every whitespace character from it
                      and testing what is left. The block is 38,420 bytes.
                      block-parity does that twice. notification-gate does it
                      seven times, for the four commits since the last release
                      that touch the two files holding the block. That is 301
                      seconds a time in the one and 283 in the other, under the
                      bash macOS ships, which is the oldest the guards are
                      written for. On the machine this was written on, under
                      bash 5.2, the same substitution on the same block takes
                      a sixth of a second.

                      That the substitution is the cost is an inference from
                      those figures and from the text of the two guards: they
                      do nothing else to the block that the other guards do not
                      also do. It was not measured apart from them, and no
                      bash 3.2 is available to this session.

                      No proof could have shown it. The harness gives these
                      guards blocks of a few lines, and ran in 41 seconds on
                      the same system. The cost is in the size of what this
                      repository holds, and it grows with every commit that
                      touches the block's two files.

                      The same construct stands in ten more places in the
                      guards, on strings that are small today: a line, a list
                      of commit names, the rows of a session log, a registry.

  a stray line        The rehearsal printed "tr: stdout: Broken pipe" on macOS.
                      It asks whether a file holds a carriage return by passing
                      it through tr into cmp, and cmp stops reading at the
                      first byte that differs. Where the system does not end tr
                      for writing to a reader that has gone, tr says so. It
                      changed no verdict. It is a line in a gate's output that
                      reports a failure where nothing failed.

WHAT CHANGES

  the question        Every guard that asks whether a string holds anything but
                      whitespace asks it by looking for one character that is
                      not whitespace, and no longer by removing the whitespace
                      and testing the rest. The answer is the same for every
                      string: a string is empty once its whitespace is removed
                      exactly when it holds no other character. No guard's
                      decision changes, and no closing line.

                      In block-parity, notification-gate, stale-claim,
                      mcp-audit, secret-scan, path-sanitizer,
                      workspace-boundary and fse-doctor: thirteen places.

  a proof             The harness holds every guard it proves to that: none
                      removes a class of whitespace from a whole string. It is
                      a proof of how the question is written, with a control
                      that a script which writes it the old way is told apart.

  the rehearsal       asks whether a file holds a carriage return by counting
                      its bytes with and without them. Nothing stops reading
                      early, and nothing is written to a reader that has gone.

  the text            CONTRIBUTING.md says how a guard asks the question, and
                      that the harness refuses the other way of writing it.

  the record          The changelog entry for 1.14.0 says what the first run
                      showed and found, and takes the date of the commit the
                      release is now to be cut from. The state file no longer
                      says the enforcement point has never run.

WHAT THIS DOES NOT DO

It does not show that the change works. Nothing on this machine runs bash 3.2.
The evidence is the next run of the enforcement definition on macOS, against
the commit that carries this, and until it has run the cause stated above is
an inference.

It does not bound what a guard costs on the oldest shell it supports. Other
substitutions run through strings whose length a project decides, and the one
known is in secret-scan, which lowers the case of a candidate value a letter at
a time. Those are recorded as debt and not changed here. The proof added is of
one spelling and not of a cost: a guard can still be slow in a way nobody has
written down.

It does not change the ceiling. Forty-five minutes stays, for a roster that
took 38 seconds, ten minutes and, less the two guards, under three.

It does not carry the change to the two branches that stand on this one. Each
is brought onto the new commit afterwards, and the same thirteen places are
not the only ones there: what those branches added is read for the same
construct when they are.

No change to the methodology block. No historical entry is rewritten.

PROVENANCE

Directed: that the fix lands on this branch and is then merged forward into
the two that stand on it. The operator chose that, from three ways of doing it,
after being told what the run found. Inferred: everything else here, including
the cause.

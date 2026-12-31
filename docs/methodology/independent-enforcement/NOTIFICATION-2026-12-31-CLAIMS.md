NOTIFICATION — Independent Enforcement, sixth addendum: closing lines that claimed more than the guard had read
Filed: 2026-12-31
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-31-RECORD.md

Filed before the changes it describes, and after the commit that carries the
rest of this arc. Writing the release notes meant reading each guard's closing
line against what the guard had read in order to print it. Three of them say
more than was read. Each was demonstrated in SESSION_26 before this was
written, against the guards as that commit holds them.

WHAT WAS FOUND

  counter-point       counts every session row in the file and reports that
                      number as rows "checked at or after" its floor. Given a
                      floor above every session in this repository's record,
                      it read no row, reported twenty-six checked and none
                      closed outside clean, and exited 0. A floor that leaves
                      nothing in scope is an empty subject set, and the
                      companion guard for run lines already refuses on one.
                      Its proof of the floor is also not a proof: the fixture
                      carries the line the guard looks for, so it passes with
                      the floor and without it.

  workspace-boundary  reports that nothing tracked reaches beyond the root,
                      having read files by a list of names that holds scripts
                      and configuration and no source code. Its companion,
                      path-sanitizer, reads source files, and declares that an
                      absolute path in a tracked file is the boundary guard's
                      finding and so does not report it. A tracked Python file
                      that copies a key out of a home directory, and a tracked
                      Dockerfile that copies the system's password file, are
                      therefore read by neither guard, and the text of each
                      says the other reads them. Both guards exit 0 on a
                      repository holding both.

  the forms looked    are home directories, the system's configuration
  for, in both        directory, and three Windows profile variables. An
                      absolute path under any other root matches nothing: a
                      script copying from the system's data directories, from
                      a mounted volume, from another drive, or from a network
                      share leaves both guards green. So does a home directory
                      written with braces around the variable's name. None of
                      these forms is declared as one the guards cannot see.

WHAT CHANGES

  counter-point       refuses when no row is in scope. Its closing line says
                      how many rows were in scope, and how many were not read
                      and why — before the floor, or under an identifier it
                      does not read. The proof of the floor is replaced by a
                      plant that fires without the floor and is silent with it.

  the two path        read one list of file names and look for one set of
  guards              forms, written identically in each and held identical by
                      a proof. The list becomes the union of the two lists.
                      The set gains the braced form, further profile and
                      temporary-directory variables, the data and temporary
                      roots of a POSIX system, any drive letter, and file URLs.
                      It gains forms and loses none: nothing that matched
                      before stops matching. The boundary guard's closing line
                      says how many files it read.

  what is still       is declared in both guards and planted: a file whose
  not seen            name is on neither list; and an absolute path under a
                      root the set does not hold — program locations, which
                      every script names; one root that is also the commonest
                      address prefix in web code; a root with nothing after
                      it; a network share.

WHAT THIS DOES NOT DO

It does not make the guards read every file by default, and it does not make an
exception narrower than a whole file. The first belongs with containment and
the second with the arc on who may approve an exception; both are recorded as
open. A wider set of forms makes the second matter more: a false match costs a
whole file's worth of exception, and that file is then unread.

No change to the methodology block. No form is removed or narrowed. No historical
entry is rewritten.

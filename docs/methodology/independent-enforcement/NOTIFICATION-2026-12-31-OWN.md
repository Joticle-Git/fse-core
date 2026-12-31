NOTIFICATION — Independent Enforcement, eleventh addendum: a project's own check had nowhere to keep its proofs
Filed: 2026-12-31
Session: SESSION_26
Amends: docs/methodology/independent-enforcement/NOTIFICATION-2026-12-31-ENCODING.md

Filed before the changes it describes. Found while writing the proof the ninth
addendum promised, by asking which scripts under tooling/ that proof should
hold to its rule, and so what a project's own script under tooling/ is held to
already. Tried in SESSION_26, in a clone of this repository, before this was
written.

WHAT WAS FOUND

The fourth addendum divided what a project carries from what it owns, and this
arc's text then said where a project's own checks go: beside the carried ones,
in directories of their own under tooling/, on the roster like any other.
Universal Standing Order 14 obliges such a check, where it keys on a name or on
text, to state the form it cannot see and to carry the violation it is proven
against. And the roster a project receives runs declaration-coverage, which
holds every guard under tooling/ to that.

  nowhere to plant    declaration-coverage accepts a planted proof in one
                      place: the proof harness, under a section named for the
                      guard's directory. The harness is a carried file. A
                      project that does what the paragraph above says, names
                      its check the way the guards are named, and declares one
                      form, fails its own gate: "has no proof: prove.sh carries
                      no section for this guard at all". It can pass by editing
                      a file it is told not to edit, by calling a form
                      unprovable that is not, or by switching the guard off.
                      Before this arc nothing said the harness was not a
                      project's to change, and a section could be added to it.
                      The division this arc drew closed the only way through.

  not tried           The rehearsal builds a project of one source file and one
                      readme. Its header says so, as a form it cannot see: the
                      project holds no script of its own to trip a guard. The
                      declaration was true. What it left unrehearsed is what
                      the published roster's own text tells a project to do
                      next.

  not said            A directory under tooling/ whose script is not named
                      check-*.sh or pre-push.sh is not read by
                      declaration-coverage at all. That is declared. But the
                      closing line counts the guards read and says nothing of
                      the directories that were not, so a project whose own
                      check is named some other way is told "0 unaccounted" by
                      a guard that never opened it.

WHAT CHANGES

  a proof beside      A guard's declared form is planted when the proof harness
  the guard           carries it, as now, or when a script named prove.sh in
                      the guard's own directory does, in the same words. That
                      script is the project's. Like every script under
                      tooling/ it goes on the roster, and the roster guard
                      already fails on one that is on no line. No carried file
                      is edited. A proof beside one guard does not count for
                      another.

  the closing line    declaration-coverage says how many forms are planted
                      beside their guard, and names each directory under
                      tooling/ in which it found no script it reads as a guard.

  the rehearsal       The rehearsed project gains a check of its own, made the
                      way the published text describes: a directory under
                      tooling/, a script that declares one form, its proofs
                      beside it, and both on the roster. The published roster
                      is then run over a project that has done what it says.
                      The rehearsal's declared form narrows by that much.

  one form declared   declaration-coverage reads that a proof was written,
                      never that it is reached or run. A proof script switched
                      off on the roster, or one that exits before the
                      declaration, still counts. Declared, and planted. Whether
                      a proof runs is the roster's matter, where a script that
                      is off says why.

  the text            The roster template's line on a project's own checks, and
                      the guards' documentation, say where such a check keeps
                      its proofs.

WHAT THIS DOES NOT DO

It does not make a project's own check declare anything. A check named
otherwise than the guards are named is still not read; it is now named in the
closing line as not read.

It does not give a project's proofs the harness's helpers. The proof script
beside a guard is a script of its own. The one the rehearsal writes is the
shortest that works, and the documentation points to it.

It does not hold a project's own script to the rule the ninth addendum set for
the carried ones. The entry point starts a project's own check under the locale
it was given, for the reason the ninth states.

No change to the methodology block. No historical entry is rewritten.

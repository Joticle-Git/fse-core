NOTIFICATION — Conformance defaults, seventh addendum: what ends a block is any key at the margin, wider than the sixth addendum says
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

One thing, filed before any of the sixth addendum's changes is written, here
or in any copy. It was found while the third of them was being worked out on
paper, and it changes what that one will be.

WHAT WAS FOUND

  The sixth addendum says a block ends at the next key at the margin,
  however the key is written, and then says how: letters of either case,
  digits, the underscore and the hyphen, the pattern the doctor uses to find
  a key stated twice. That is narrower than its first clause. A key may be
  written with a space in it, with a dot, inside quotation marks, or in
  letters outside ASCII, and a YAML reader takes each for a key. Under the
  pattern as stated such a key, standing after the ledger, would not end
  it. With the first change of the sixth addendum in place it would then be
  reported as a line that stands short of an entry's fields, in a file a
  YAML reader accepts. Not observed: nothing of the sixth is written yet.
  It follows from the two changes as they are stated.

WHAT CHANGES

  A block ends at the next key at the margin, and a key at the margin is
  any line that begins there with something other than a list mark or a
  comment sign and holds a colon followed by a space or by nothing. That is
  how YAML tells a key from other text. It applies to the bindings wherever
  they are read, and to the ledger.

  A line at the margin that is none of those — a list mark, or text with no
  such colon — does not end the block. In the ledger a list mark there
  opens an entry, as it did, and anything else is a line that stands short
  of an entry's fields.

  Two things the sixth addendum leaves unsaid are settled the same way they
  were before it. A comment line and an empty line are not held to the rule
  on indentation, since nothing is read from either. And the doctor looks
  for a key stated twice at the margin with the pattern it had: a key
  written in other characters is not one it reads, and is not counted.

WHAT THIS DOES NOT CLOSE

  Nothing further.

WHAT IT DOES TO A PROJECT

Nothing beyond what the sixth addendum says. A file with a key at the
margin that the narrower pattern would have missed is read as a YAML
reader reads it.

SCOPE

No file beyond those the opening notification lists.

PROVENANCE

Inferred, all of it. The operator has seen none of it. Nothing here is
released, pushed or tagged.

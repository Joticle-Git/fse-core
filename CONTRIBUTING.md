# Contributing to FlowState Engineering

Thanks for considering a contribution to FSE. This methodology grew out of real production pain — every rule, every protocol, every standing order earned its place. Contributions that share the same standard are welcome.

---

## Ways to Contribute

There are four distinct ways to contribute. Each has a different process.

### 1. Methodology Improvements

You found a gap, an edge case, or a better way to do something in the FSE protocol itself.

**Process:**
- Open an issue using the **Methodology Question** template before opening a PR
- Describe the problem with a real example (not theoretical)
- Wait for discussion before writing the change
- PRs that change methodology without prior discussion will be closed

The methodology evolves slowly and deliberately. Production-tested wins over clever.

### 2. Bug Reports

Something in the templates, the guards, or the documentation is wrong, broken, or misleading.

**Process:**
- Use the **Bug Report** issue template
- Include the file, the exact line or section, and what happened
- If you have a fix, open a PR linked to the issue

### 3. Real-World Reports

You used FSE on a project. Share what worked, what didn't, and what you learned. These reports shape future versions of the methodology.

**Process:**
- Open a Discussion (not an issue) under the **Show and Tell** category
- Describe the project type, stack, team size, duration
- Share which Tier 2 files you ended up creating and why
- Share lessons learned that might benefit others

These reports are the most valuable contribution. They are how the methodology stays grounded.

### 4. Stack Extensions

You want to contribute language-specific or framework-specific rules.

**Stack extensions live in a separate repo:** [fse-extensions](https://github.com/Joticle-Git/fse-extensions). Do not add stack-specific content to fse-core. See the extensions repo for its contribution guide.

---

## What This Repo Contains

```
fse-core/
  README.md              ← methodology overview
  LICENSE                ← Apache 2.0
  VERSION                ← methodology version, mirrored by a git tag
  CHANGELOG.md           ← release history
  CONTRIBUTING.md        ← this file
  CODE_OF_CONDUCT.md     ← community standards
  SECURITY.md            ← security disclosure policy
  FSE.md, FSE_STATE.md, FSE_DISCOVERY.md   ← fse-core's own foundation files
  templates/             ← what an adopting project copies and fills in
  tooling/               ← the guards an adopting project carries
  docs/methodology/      ← filed notifications and specifications
  .github/               ← issue templates, PR template, the enforcement workflow
```

**fse-core is the methodology, its templates, and the guards that enforce it.** The guards are shell scripts that take no dependency beyond `bash` and `git`. No language-specific rules — those live in extensions — and nothing that runs inside an adopter's product.

---

## The Gate Every Change Passes

fse-core runs under its own methodology, and a change is accepted when its gate passes somewhere the author does not control.

- **Run it before you push.** `bash tooling/gates/run-gates.sh` runs every check on the roster. `bash tooling/gates/install-hooks.sh` mounts a pre-push hook that does the same. Your own run is preparation; it is not what a pull request is judged on.
- **The `fse-gates` check decides.** It runs the same roster on Linux, macOS and Windows against your commit. A pull request with that check failing is not merged.
- **A change to the methodology block is a release.** The block between FSE START and FSE END exists in two copies, in `FSE.md` and `templates/FSE.md`, which must stay identical. Changing it moves `VERSION` and the changelog, and needs a notification filed under `docs/methodology/` and committed *before* the change. The gate reads the order of the commits.
- **A guard is proven by watching it fail.** Every form a guard cannot see is declared in its header and planted in `tooling/blind-spot-proofs/prove.sh`, or marked unprovable with the reason. A new control arrives with an input that makes it fire and an input it passes. Every guard has at least one control, and `tooling/declaration-coverage` fails a guard proven only on what it cannot see.
- **A released control stays.** `tooling/control-ratchet` runs the proofs of the last release against your change. A control that release confirmed and your change does not is a finding, whatever the proofs in your change say, and so is a released roster line that no longer runs as it did. If your change is meant to give one up, say so by name in `.fse-ratchet`, with the reason. The reason is read.
- **A guard gives one answer on every machine.** It sets the C locale on the line after `set -u`, so that its tools read a file as bytes whatever shell started it, and it reads a file's content with the NUL bytes taken out, so that one stray byte does not turn a script into a file it passes over. A verdict that changes with the locale, with the directory the guard is started from, or with what stands beside the checkout is a fault in the guard.
- **A guard is written for the oldest shell it runs under.** That is bash 3.2, which macOS ships, and what is instant elsewhere can take minutes there. Ask whether a string holds anything but whitespace by looking for one character that is not whitespace, `[[ "$x" != *[![:space:]]* ]]`, and never by removing the whitespace and testing what is left: on a methodology block that substitution ran for five minutes under bash 3.2. The harness refuses it as it is usually spelt, on a class of whitespace written in brackets or on the space written alone. It reads for those spellings and for no other, so the rule is wider than its proof: a guard that removes whitespace some other way breaks the rule and passes the harness. A substitution of any kind through a string whose length you do not control costs the same way. The harness does not look for those, and the `fse-gates` check on macOS is where you find out.
- **A change to a template is rehearsed.** `tooling/adoption-rehearsal` builds a project from the templates and the guards and runs that project's gate. If your change makes an adopter's first run fail, that is where you will find out.
- **A new script under `tooling/` goes on the roster** — fse-core's own in `FSE.md`, and the one published to adopters in `templates/FSE.md`.

---

## Pull Request Standards

### Before opening a PR

- [ ] An issue exists describing the problem you're solving (except for typo fixes)
- [ ] Discussion happened on the issue before code was written (for non-trivial changes)
- [ ] You have read the README to understand FSE's scope and philosophy
- [ ] You have read this CONTRIBUTING guide

### PR description must include

- **What** — the change being made
- **Why** — the problem being solved (with a real-world example)
- **Impact** — what existing FSE projects need to know if this lands
- **Backward compatibility** — does this break existing FSE.md files? If yes, justify

### What gets accepted

- Changes that solve real problems verified in production
- Changes that strengthen the methodology without complicating adoption
- Changes that maintain the tool-agnostic and stack-agnostic principles
- Documentation improvements that make the methodology clearer

### What gets rejected

- Theoretical improvements without production evidence
- Changes that add a dependency beyond `bash` and `git`, or anything that runs inside an adopter's product
- A guard that cannot be shown to fire, or whose blind forms are not declared
- Stack-specific or tool-specific rules (those go in extensions)
- Changes that complicate first-time adoption
- Vibes-driven refactors with no problem statement

---

## The FSE Standard for Contributions

This is a methodology repo, but contributions still follow FSE's own standards:

- **Complete files only.** No partial PRs. No "I'll fix the rest later."
- **No stubs or TODOs.** If a section can't be finished, leave it for a future PR.
- **No assumptions about other files.** If your change touches the README, the templates, and a guard, all three must be coherent in one PR.
- **One concern per PR.** Mixing methodology changes with typo fixes is a fast rejection.

---

## What Doesn't Belong Here

This repo is the constitution of FSE. It does not contain:

- Tool integrations beyond the published templates (Claude Code, Cursor, etc. — those are external bridges, not FSE)
- Language-specific rules (those live in fse-extensions)
- Anything that runs inside an adopter's product (FSE has no runtime). The guards under `tooling/` run in a repository and on a build server
- Examples of completed FSE.md files from real projects (those will eventually live in a separate examples repo)

If your contribution doesn't fit here, it probably belongs in fse-extensions or in a future examples repo.

---

## Communication

- **Issues** — bugs, methodology questions, feature proposals
- **Discussions** — real-world reports, broader methodology conversations
- **Pull Requests** — actual changes (after issue/discussion)

There is no Discord, Slack, or Twitter community yet. Communication happens on GitHub.

---

## Code of Conduct

This project follows the [Contributor Covenant 2.1](CODE_OF_CONDUCT.md). Be respectful, be specific, be kind. Disagreement is welcome; disrespect is not.

---

## Recognition

Contributors who make substantive methodology improvements will be credited in:

- `CHANGELOG.md`
- A future CONTRIBUTORS.md
- The release notes when methodology versions are tagged

Stack extension contributors are credited in the fse-extensions repo.

---

## License

By contributing to FSE, you agree that your contributions will be licensed under the Apache 2.0 license, the same license that covers the rest of the repository.

---

*FlowState Engineering — Created by Scott Michael Wilson, Joticle Inc.*
*Maintained by the community.*

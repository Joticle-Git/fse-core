# Security Policy

## Reporting a Vulnerability

FlowState Engineering is a methodology, and this repository also ships the guards that enforce it: shell scripts that an adopting project copies into its own repository and runs at its desks and on its build server, a pre-push hook installer, a build-server definition, and an agent permission template. That is executable code that runs inside other people's repositories with whatever access their build gives it. Treat it as such when you assess what you have found.

Send reports to **security@joticle.com**.

Include as much of the following as you can:

- A description of the issue
- The file, template or guard involved, and the release tag you found it at
- Why you believe it represents a security risk
- Steps to reproduce, if applicable
- Any suggested remediation

## What Counts as a Security Issue Here

**In the guards and what ships beside them:**

- A guard that reports clean on the violation it exists to catch, in a form its own header does not already declare as one it cannot see. Each guard lists its blind forms; a bypass that is not on that list is a vulnerability, and one that is on it is a known limit
- A guard, the entry point or the hook that can be made to execute content from the repository it is reading — a file name, a roster line, a commit message — as a command
- Anything in the published build-server definition that grants more than it needs, runs unpinned third-party code, or lets a change discard a failing result
- A way to alter what a project's gate runs without changing a file that review would show
- Anything in the permission template that an adopter would reasonably read as a protection and that is not one

**In the methodology and templates:**

- A template that, if followed literally, would lead a developer to commit secrets or expose credentials
- A prompt or onboarding instruction that could trick an AI assistant into producing insecure patterns, or into following instructions found in content it was only meant to read
- Documentation that recommends a known-vulnerable library, version, or pattern
- A link in any document that points to a compromised or malicious resource
- Anything in the templates that would cause a downstream project to violate basic security hygiene (hardcoded secrets, missing tenant scoping, unsafe SQL patterns, etc.)

## What the Guards Do Not Claim

Read this before reporting that a guard "can be bypassed". Three limits are stated throughout the repository and are not vulnerabilities:

- **A check a session can run, edit and exempt itself from is not a control.** What binds is the run at an enforcement point the session does not control, and a platform rule that makes a failure there block a change. A project that has not set that rule is told so by its own gate.
- **The guards read the repository, not the process.** A session that acts outside the repository and commits nothing leaves them nothing to read.
- **The permission template is a deny list keyed to the shape of a command.** The same action reached another way is not stopped by it.

A report that one of these limits is *wider* than the repository says it is, is welcome.

## What Does Not Belong Here

Bugs in your own implementation of FSE are not security issues with this repo. If you adopted FSE in your project and have a vulnerability there, that is yours to triage. We're happy to discuss methodology improvements that would have helped you avoid it — open an issue or discussion for that.

## Supported Versions

The newest release is the supported one. A project carries the guards at the release it pins, so a fix reaches a project when that project moves its pin: every fix ships as a new tagged release, and its changelog entry says what was wrong, since which release, and what an adopter on an earlier pin should do.

## Response Expectations

This project is maintained by a small team. We will acknowledge security reports within 7 days and aim to address valid issues within 30 days. We will credit reporters in the resolution unless they request otherwise.

## Disclosure

Please do not open public GitHub issues for security concerns. Use the email address above. Once an issue is resolved, it is described in the changelog entry of the release that fixes it.

## Scope

This policy covers the contents of the `Joticle-Git/fse-core` repository. The companion repository `Joticle-Git/fse-extensions` has its own SECURITY.md. Production solutions built using FSE are out of scope — those are the responsibility of the teams operating them.

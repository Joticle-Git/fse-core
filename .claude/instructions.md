Read FSE.md, FSE_STATE.md, and FSE_DISCOVERY.md at the start of every session.
Follow the FSE protocol defined in FSE.md without exception.

fse-core self-hosts: it is the FlowState Engineering methodology repository and runs
under the methodology it publishes. It holds the methodology, its templates, and the
guards that enforce it; there is no build. The gate is the roster in FSE.md, run through
its one entry point: bash tooling/gates/run-gates.sh. A run made by a session is
preparation, and is reported as session-run. The FSE START / FSE END methodology blocks
(in templates/ and in the root FSE.md) are not edited outside an explicit methodology
version bump, with its notification committed first.

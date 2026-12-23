## How this was built

I built OcuDocket with Claude Code agents, working to the BMAD Method. A brief, a requirements document, a UX design and an architecture came before any code. Then the work went story by story, and each story was specified, built, reviewed and tested before the next.

The idea, the product decisions and the final review are mine. The agents wrote most of the code and the tests.

The working records are in this repository on purpose, so that you can see how it was made:

- `_bmad-output/planning-artifacts/`: the brief, the requirements, the UX design, the architecture and the epics. They are planning documents for a contest entry, and they say so plainly, goals included.
- `_bmad-output/implementation-artifacts/`: a specification for each story with its review findings, the logs of each run, and the ledger of deferred work, with what was accepted and left as it is.
- `docs/handoff/`: the hand-over document the build started from.
- `_bmad/`, `.claude/` and `CLAUDE.md`: the method's settings and the rules the agents worked under.

None of this is part of the product. The Docker image and the IPM package do not contain these folders.

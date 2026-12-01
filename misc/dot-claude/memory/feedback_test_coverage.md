Every code change ships with tests in the same turn; not a follow-up or option.

**Why:** user counts coverage as part of finishing a change.

- Follow repo test conventions (location, fixtures, naming).
- Run relevant tests before reporting done.
- Data-only edits (lookup/pattern files): not unit-testable; verify by running through consuming code.
- No test scaffolding → test isolatable pieces; state plainly what's uncovered.

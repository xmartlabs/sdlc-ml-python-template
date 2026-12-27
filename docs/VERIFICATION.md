# Functional verification

> **Status: TEMPLATE** — not filled in; agents skip it. Optional: delete this line once
> the content is real, delete sections that do not apply, or delete the file.

How to show that this project works, beyond `make check`. The `verify_changes` skill
runs the scenarios a change touches. Patterns per project type:
[`functional-verification.md`](functional-verification.md).

## Environment

- Runs in: <local, container or test account — never production>
- Prerequisites: <services, variables by name only, sample files>
- Test data: <path or generator; synthetic or anonymized>
- Off limits: <actions a verification must not perform>

A missing prerequisite makes the scenario `BLOCKED`. It does not make it pass.

## Critical scenarios

Keep the few that would embarrass you if they broke. One block each:

### <Scenario name>

- **Covers:** <behavior or module, so an agent knows when it applies>
- **Command:** `<one command, or a Make target>`
- **Expected:** <exact output, exit code, state or metric range>
- **Evidence:** <what to report: exit code, output line, screenshot path>
- **Needs:** <prerequisite beyond the list above, or "nothing">

---
description: Run the read-only gate, exercise the changed behavior, and report a status with evidence.
allowed-tools: Bash(make check:*), Bash(make test:*), Bash(make check-sync:*), Bash(pytest:*), Read
---

Verify the current state of the working tree with the `verify_changes` skill
(`.github/skills/verify_changes.md`): the gate, the changed behavior, then its
completion report. Do not mutate files as part of verification.

This is the verification gate referenced in the operating playbook. Run it after
substantive changes and before considering work done.

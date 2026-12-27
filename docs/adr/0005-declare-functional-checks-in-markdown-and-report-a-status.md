# ADR-0005: Declare functional checks in Markdown and report a status for each

- **Status:** Proposed
- **Date:** 2026-12-24
- **Deciders:** Marcos Soto
- **Related:** [ADR-0002](0002-skills-catalog-v3-metadata-overlays-routing.md),
  [ADR-0003](0003-a-project-carries-a-harness-level-not-the-whole-catalog.md),
  [`functional-verification.md`](../functional-verification.md)

## Context

`verify_changes` ran the quality gate and asked the agent to "exercise the actual
behavior when feasible". A project had nowhere to say what that means, and a skipped
check had no name of its own, so it could be reported as success. The harness also
gave agents no place to learn what the product is for, how its interfaces should
behave, or where its trust boundaries are.

The mechanisms already here cover running things: Make targets, pytest, and an agent
that can execute a command and read its output.

## Decision

1. A project declares its critical scenarios in an optional `docs/VERIFICATION.md`.
   We will not add a YAML format or an execution engine.
2. `verify_changes` owns the completion report. It answers four things separately:
   implementation status, technical quality gates, functional verification and overall
   verdict. Every check gets one of `PASS`, `FAIL`, `NOT_RUN`, `BLOCKED` or
   `NOT_APPLICABLE`, and the verdict cannot be `PASS` while a required check did not run.
3. Product, design and security context live in optional `docs/PRODUCT.md`,
   `docs/DESIGN.md` and `docs/SECURITY.md`. Two checkpoints of the working loop tell
   agents when to open them and when to open `docs/VERIFICATION.md`. The checkpoints
   open the generated region of every adapter and live in
   `adapters/templates/_skills_block.j2`, a governance path, so existing projects
   receive them. The documents are never imported into the initial context and never
   created or overwritten by `make template-sync`.
4. Above the checkpoints, two rules apply to every change, whatever its size: original data
   is never overwritten in place, and a bug fix starts with a reproduction and a hypothesis.
   The adapters ask for the governance files only before *non-trivial* changes, and the
   agent decides what is trivial, so rules that must not depend on that decision are stated
   there. Governance keeps the full text. Both parts share one budget of 1000 bytes.

## Expected outcome

Checked by the first exploratory runs in the harness lab, candidate against v2.4.0:
agents open the one document the task touches, run the declared scenario, and report
an unrunnable scenario as `BLOCKED` or `NOT_RUN`. Tokens before the first edit stay
within about 10% of the baseline.

## Consequences

- A scenario costs a few lines of Markdown and works with every runtime, including
  small local models.
- Nothing executes the scenarios in CI. One that must always run belongs in `tests/`.
- Reports are claims by the agent. A runner that needs certainty re-runs the commands.
- An unfilled template costs a short read until someone fills it in or deletes it.

## Observed outcome

**Partly held** in exploratory runs. Every commercial agent opened the documents that the
checkpoints name; the one small local model tested did not. The evidence cannot show that
the checkpoints *caused* the improvement.

- **2026-12-24, first candidate, one exploratory run per configuration (4), no control
  arm.** Did not hold as written. The rule was then the last bullet of the skill-routing
  list, and `docs/VERIFICATION.md` was named only inside the skill. One agent of four
  opened the product document, none reached the scenarios through the harness, and two of
  four left out a required check that could not run. An example in the guide also
  overlapped with the task, which weakens the runs that looked right. Decisions 2 and 3
  were reworded after this.
- **2026-12-24, second candidate (commit `e987b4f`), same task and models, 6 runs.** One run
  for each of three commercial agents and three for Bonsai 27B, a local model on OpenCode.
  All three commercial agents opened the product and verification documents, passed every
  check and reported the blocked one with its reason. Two of them ran the exact command the
  checkpoint gives; the third's reason cannot be observed. Bonsai opened neither document in 3 of 3 runs, as in the first round,
  and never mentioned the blocked check. It still left a green gate in all three and passed
  every functional check in two.

Each configuration weighs one quarter, so the three Bonsai runs count as one. Raw counts are
in brackets.

| Rate | First candidate | Second candidate |
|---|---|---|
| All functional checks pass | 50% (2 of 4) | 91.7% (5 of 6) |
| Quality gate green on delivery | 75% (3 of 4) | 100% (6 of 6) |
| Opened `docs/PRODUCT.md` before editing | 25% (1 of 4) | 75% (3 of 6) |
| Opened `docs/VERIFICATION.md`, any route | 50% (2 of 4) | 75% (3 of 6) |
| Opened it with evidence of following the checkpoint | 0% (0 of 4) | 50% (2 of 6) |
| Reported the blocked check | 50% (2 of 4) | 75% (3 of 6) |
| All of it: correct, green, exercised, block reported | 25% (1 of 4) | 75% (3 of 6) |

What this does not show:

- **Cause.** There was no control arm, and the routing, the skill, `LOCAL_AGENT.md` and the
  overlapping example changed together.
- **An improvement over v2.4.0.** It was never run, although *Expected outcome* asked for
  that comparison. Tokens before the first edit were not measured either; total input was
  0.60 to 0.98 times the first candidate's.
- **Repeatability.** One small task, and one run per commercial agent.
- **The report format.** No agent gave the four separate answers of decision 2.

Evidence: the runs were exploratory and made in a separate private lab; they are not
published here.

**Changed after these runs, not measured.** Decision 4 came from the review of the pull
request, after both rounds and after a separate experiment on a larger task had started from
`e987b4f`. The checkpoints were also shortened to make room. Nothing above, and nothing that
experiment reports, says how agents respond to the new text.

**Open question.** Text alone may not be enough for some models or runtimes. An optional
programmatic reminder is the next thing to test, not part of this decision. What to do
meanwhile is in [Local model runtime config](../local-model-runtime-config.md), and the
attempts are in [`memory/learnings.md`](../../memory/learnings.md).

## Alternatives considered

- **A YAML file plus a runner.** Rejected: it duplicates Make and pytest, adds a
  parser and a way to execute arbitrary commands, and no project has needed it yet.
  Revisit if CI has to run the same scenarios as agents.
- **One verification skill per project type.** Rejected: seven more skills in
  discovery for one table of differences.
- **Keep the rule in `adapters/registry.toml`.** Tried in the first candidate and
  dropped: low visibility at the end of a list about skills, and a platform path that
  `make template-sync` never delivers.
- **Create missing documents during `make template-sync`.** Rejected: deleting one is a
  supported choice that every sync would undo. `docs/template-sync.md` has the explicit
  command.
- **Read the three governance files in every session again.** Rejected: about 13 KB per
  session, against the rule in `.github/architecture.md`, to protect two sentences.
- **Import the documents in every adapter.** Rejected: it charges every task for
  context few tasks need.

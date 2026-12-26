# Learnings

> Non-obvious facts discovered while working: gotchas, why-it-is-this-way, dead ends
> to avoid. Append new entries at the top. One fact per entry.
>
> Record a fact here the moment you learn something that would have saved you time.
> Skip anything already obvious from the code, the docs, or commit messages. Correct
> facts that turn out to be wrong, but never delete a failed attempt: mark it
> Refuted. A problem you keep working on gets the problem and attempt format. See
> `memory/README.md` for both formats, and `/retro` to capture entries at the end of
> a unit of work.

<!--
Template for a new entry — newest first, directly below this comment.

## <short title> — <YYYY-MM-DD>

<one or two sentences of fact>

**Why it matters:** <the consequence — why the next person should care>
**How to apply:** <what to do differently next time>

Template for a problem you keep working on (open it the second time it happens,
or when a fix you expected to work does not hold):

## Problem: <root cause, not the symptom> — opened <YYYY-MM-DD>

### Attempt 1 — <YYYY-MM-DD> — <Confirmed | Refuted | Inconclusive>

- **Changed:** <what you did, and where>
- **Expected:** <written before checking; a value against today's>
- **Compared against:** <the baseline>
- **Observed:** <what happened, with the command, run or metric>
- **Context:** <model, dataset, environment, version>
-->

## Problem: a small local model does not open the project documents — opened 2026-12-24

### Attempt 1 — 2026-12-24 — Refuted

- **Changed:** one routing rule in every adapter, as the last bullet of the skill list.
- **Expected:** the agent opens `docs/PRODUCT.md` before editing.
- **Compared against:** nothing; no control arm.
- **Observed:** 0 of 1 runs. Commercial agents mostly missed it too (1 of 3 opened it).
- **Context:** Qwen Bonsai 27B, OpenCode 1.19.6, one small task, template `cefa9b5`.

### Attempt 2 — 2026-12-24 — Refuted

- **Changed:** two numbered checkpoints that open every adapter's generated region, and the
  documents named in `LOCAL_AGENT.md`.
- **Expected:** the agent opens `docs/PRODUCT.md` and `docs/VERIFICATION.md`.
- **Compared against:** attempt 1, same task and model.
- **Observed:** 0 of 3 runs. The commercial agents went to 3 of 3, so the text reaches
  some models and not this one.
- **Context:** same model, runtime and task, template `e987b4f`. ADR-0005 has the numbers.

**How to apply:** do not try a third wording. The next attempt is an optional programmatic
reminder, described in `docs/local-model-runtime-config.md`, against the current text as
control and with 3 to 5 runs per arm.

## `git checkout <ref> -- <path>` stages what it pulls — 2026-12-24

`make template-sync` pulled governance files with it and then re-applied the package
rename in the working tree only. The index kept the template's name, so a plain
`git commit` recorded the wrong one, a second sync never came out clean, and `git diff`
showed only the rename instead of the incoming change.

**Why it matters:** the working tree looks right, so nobody notices until the commit.
**How to apply:** a script that edits files after `git checkout <ref> -- <path>` stages
them again; review such a sync with `git diff HEAD`.

## A rule reaches existing projects only from a governance path — 2026-12-24

`make template-sync` copies `governance_paths` and nothing else. Text added to
`adapters/registry.toml`, the Makefile or `scripts/` stays behind, and that includes
improvements to `scripts/template_sync.py` itself. The same text as static prose in
`adapters/templates/_skills_block.j2` reaches every adapter of every project, with no
engine change and no protocol bump.

**Why it matters:** a rule can ship in a release and never arrive.
**How to apply:** put instructions every tool must see in the shared template. Keep
`registry.toml` for what a project may want to change.

## Tests in this template also run in every project created from it — 2026-12-24

`make init` keeps `tests/` and ends in `make ci`. At v2.4.0 a new `minimal` project failed
10 inherited tests, all of which assumed the `full` catalog; a `full` project passed. A
longer project name also failed the format check, because nothing reformatted the renamed
imports.

**Why it matters:** the template's own gate stayed green; only downstream saw it.
**How to apply:** read expectations from what the project carries
(`levels.carried_names`), not from `full`. `tests/init_project/test_derived_projects.py`
now creates a project per level and runs the inherited suite inside it.

## A commit-msg hook sees more than the final message — 2026-11-19

Git runs the `commit-msg` hook on the raw message file and cleans it afterwards.
With `git commit -v` that file still holds the staged diff below the scissors
line (`# ------------------------ >8 ------------------------`), plus every `#`
comment line. The first port of the authorship guard scanned the diff and
refused verbose commits that merely touched a line quoting "Generated with
Claude". Separately, pre-commit hands the message file to every hook whose
stages include `commit-msg`, so an unpinned fixer can rewrite the message.

**Why it matters:** the bug is invisible to unit tests on clean messages and to
`git commit -m`; it shows up only for developers who use `-v`/`commit.verbose`.
**How to apply:** any commit-msg check stops at the scissors line and skips `#`
lines; pin file-editing hooks to `stages: [pre-commit]`. Verify a hook in a
throwaway repo with `GIT_EDITOR=true git commit -v -e -m ...`. The harness lab's
`scripts/check_commit_authorship.py` still has the bug.

## A vendored engine needs its extension points upstream, or it cannot be upgraded — 2026-09-12

Adopting catalog v3 in the harness lab failed 12 of its tests on the first pass, and
none was a governance regression: the lab had extended the `skills_sync` engine it
vendors with four things the template did not have — `link_tool(..., strategy=)`,
`linker.add_skills()`, `render_tool(..., template_root=)` and `cli.check_drift()`.
All four exist for the same shape (projecting a governed harness into a *foreign*
root, i.e. a cloned target repository), and without them a platform upgrade could
only be done by forking the engine — which silently loses the catalog rules (legacy
filtering, overlays) on the next change.

Upstreaming the four turned that platform upgrade from an unmergeable 3-way patch
into a plain directory copy plus the lab's own `projection.py`, and its suite went
from 255 passed / 12 failed to **1917 passed / 0 failed**.

**Why it matters:** a downstream that had to fork to extend will drift, and the drift
surfaces as "your release broke our tests" long after the release. The migration
contract is only real if the extension points a real consumer needs are part of the
published surface.
**How to apply:** when a downstream's tests break on a platform upgrade, classify each
failure before fixing anything — *intentional breaking change*, *API that should be
backward compatible* (fix upstream), *downstream extension that must migrate*, or
*real regression*. Only the first and third belong in the downstream's patch. Also: a
foreign-root projection means `Path.relative_to(root)` can raise —
`overlay._source_label` falls back to the governed path rather than leaking an
absolute one.

## Skills catalog v3: metadata rides the frontmatter, policy rides the projection — 2026-09-12

Reorganising the 27-skill flat catalog into entrypoints / primitives / optional /
hidden / legacy surfaced three constraints that shape any future skill change:

1. **Symlink projection means one frontmatter for every tool.** `.claude/skills/x/SKILL.md`
   is the governed file itself, so a per-tool key (`disable-model-invocation`, a
   Claude-only description) cannot be added at projection time — unless the projected
   `SKILL.md` becomes a *generated* file. That is what the overlay does for vendored
   skills with a policy or a description override; the vendor source, lock hash and
   NOTICE never change. Anything that assumed "every native entry is a symlink" must
   branch on content.
2. **Adapter templates are governance, the engine is platform.** A template that
   references a new variable breaks every downstream repo that governance-syncs it
   before adopting the engine (`StrictUndefined: 'intents' is undefined`, verified
   against the lab's vendored engine). Bump `template_sync.protocol` whenever a
   template needs a new engine capability; the lab's `harness-sync-preview` then
   blocks adoption (exit 4) until the platform is upgraded.
3. **The harness lab's engine copy has diverged** (`projection.py`, `check_drift`
   export, 7 shared modules differ). A platform upgrade there is a merge of the
   template's engine *diff*, never a copy of the directory. Its ablation path
   (`scripts/bench_run.py::build_effective_skills` / `restore_full_skill_views`) must
   also pass `registry=` to `discover_skills`, or a run regenerates views without
   overlays and leaves the tree dirty.

**Why it matters:** the three are invisible until a downstream sync or a lab run
fails; each was found by exercising the lab's own code against the new tree, not by
unit tests here.
**How to apply:** new skill → frontmatter metadata + one routing scenario; vendored
skill that instructs git mutations → `[policy.git-actions].applies_to` (a test
fails otherwise); retired name → `[alias.*]` (an alias that still finds a directory
projects it as legacy with a warning); any template change that needs engine support
→ protocol bump + CHANGELOG migration note. Source: skills catalog v3 work,
`docs/skills-catalog-v3-audit.md`, ADR-0002.

## The docs-coverage gate only counts `docs/` — 2026-09-07

`make check-docs-coverage` fails any diff that touches `src/` or `tests/` without a
changed file under `docs/`. Updating `.github/skills/README.md` or `CONTRIBUTING.md`
does not satisfy it, even when those are the natural home for the prose.

**Why it matters:** `make check` passes and `make ci` still fails, so the gate is
easy to hit at the very end of a change that looked finished.
**How to apply:** When an engine change lands in `src/`, write the reference prose in
the matching `docs/` page (for the skills engine, `docs/skills-management.md`) and
let `.github/` docs point at it.

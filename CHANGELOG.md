# Changelog

All notable changes to this template are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/), and this project adheres to
[Semantic Versioning](https://semver.org/). Downstream projects adopt a release with
`make template-sync REF=vX.Y.Z` (see `docs/template-sync.md`).

## [2.5.0]

`[template_sync].protocol` stays **2**, so a protocol-2 consumer adopts this release with
`make template-sync REF=v2.5.0`. The checkpoints, skills and governance travel with the
sync; the platform changes and the project documents do not (see *Migration* below).
Decision record: `docs/adr/0005-declare-functional-checks-in-markdown-and-report-a-status.md`.

### Added
- **Optional project documents**: `docs/PRODUCT.md`, `docs/DESIGN.md`,
  `docs/SECURITY.md` and `docs/VERIFICATION.md`, as short templates. They are never
  loaded up front, and agents skip one still marked `Status: TEMPLATE`.
- **Working loop checkpoints**: every adapter's generated region opens with two steps,
  which project document to open before the first edit and which scenarios to run before
  calling the work done. One source, `adapters/templates/_skills_block.j2`.
- **Rules for every change**: above the checkpoints, every adapter states two rules that do
  not depend on whether the agent considers its change trivial. Original data is never
  overwritten in place, and a bug fix, even of one line, starts with a reproduction and a
  hypothesis. Both already were in `.github/`; `CLAUDE.md` no longer lists one-line fixes as
  tiny changes.
- `docs/functional-verification.md`: how to declare functional checks, with patterns
  for a Python library, CLI, API, UI, ML pipeline, LLM agent and MCP server.
- `make check-derived-projects`, part of `make ci`: creates a project per harness level,
  under another name, and runs the inherited suite inside it (under a minute). It also
  checks that an older project can adopt a release without losing its own files.
- `make opencode-doctor` checks that the installed OpenCode accepts `opencode.json`.

### Changed
- **`verify_changes`** exercises the changed behavior as well as the gate, and defines
  one completion report with four separate answers: implementation status, technical
  quality gates, functional verification and overall verdict. Each check gets `PASS`,
  `FAIL`, `NOT_RUN`, `BLOCKED` or `NOT_APPLICABLE`; the verdict is not `PASS` while a
  required check did not run, and a blocked check does not stop the others. Tiny changes
  and `local_model_32k` use a four-line form. A runner can ask for the same report as
  JSON. `/verify` and `.github/sdlc.md` now point here.
- `LOCAL_AGENT.md` names the product and verification documents, and asks for a failed or
  blocked check on the first line of the report.
- `plan_and_execute_feature`: a low-risk, one-step change needs a one-to-three sentence
  plan, not phase reports, a backlog and a skills map.
- The adapters ask for the governance files before *non-trivial* changes, as
  `.github/architecture.md` already did, and drop prose that repeated the generated
  skills block. `OPENCODE.md` and `.github/orchestration.md` name `make check` as the
  gate instead of an older `format → fix → lint → test` sequence.

### Fixed
- **`opencode.json`** carried a `_comment` key that OpenCode rejects, so it did not start
  (already in 2.4.0). A test now checks the file against the closed objects of the schema.
- **New projects started with a red gate** (already in 2.4.0): 10 inherited tests failed
  at the `minimal` level, because they assumed the `full` catalog. Expectations now follow
  the skills the project carries.
- `make init` also preserves HTTPS template URLs, not only SSH ones, under the current and
  the former repository name, and keeps the `owner/name` slug of the upstream repository.
- `make init` runs `make format` after the rename. A name longer than the template's
  failed the format check.
- `make template-sync` stages the renamed governance files. The index used to keep the
  template's package name, and a second run was never clean.
- `.github/standards.md` and `make help` described `make ci` without all of its gates.
- **The release manifest names the right commit.** `release.commit` held the SHA of the
  annotated tag object. It is now the commit that the tag marks.
- **The release manifest reports platform changes.** `channels.platform` always said
  `changed: false` with no paths. It now lists the platform files changed since the previous
  release, with the same rule as the preflight, and `make publish-release` prints them before
  the confirmation. A release whose previous version cannot be found stops before the tag.
- The release tooling takes only `vX.Y.Z` tags as the previous release, and counts a file
  moved out of a platform or governance path as a change to it.

The manifest schema (`harness-release-v1`) and the sync protocol do not change. Manifests
published up to 2.4.0 keep the old values; `docs/harness-release-lifecycle.md` says how to
read them.

### Known limitations
- **Some models may not open the project documents.** The adapters ask for them in text.
  In exploratory runs three commercial agents did, and one small local model (Qwen Bonsai
  27B on OpenCode) did not in any of its runs. `docs/local-model-runtime-config.md` →
  *Project documents may go unread* says what to do.
- **The effect on agents is not proven.** Results improved between the two candidates of this
  release, with one run per commercial agent and no control arm. v2.4.0 was not measured.
  The rules for every change came later and were not measured at all.

### Migration
- `make template-sync` brings the skills, the governance changes and the checkpoints in
  every adapter. Nothing to copy by hand. An existing project still runs its own older
  sync script: use `git add -A` before committing the result, so that the renamed files
  replace the ones the script staged.
- The project documents stay out of the sync, which never creates or overwrites them.
  `docs/template-sync.md` → *Adopt the project documents* has a command that adds only the
  missing ones. A full merge conflicts with a project file of the same name; keep the
  project's.
- `opencode.json`, `LOCAL_AGENT.md`, `Makefile`, `scripts/` and `tests/` are not governance
  paths. In an existing project, delete the `_comment` key from
  `provider.gateway.models` by hand, and take the rest with a full merge.
- Two sentences sit outside the generated region, so the sync does not bring them: in
  `CLAUDE.md`, one-line fixes are no longer tiny changes; in `.github/copilot-instructions.md`,
  the `local_model_32k` mode keeps the rules for every change. Edit them by hand.
- A project that already fails the inherited tests keeps failing them after the sync.
  `docs/updating-existing-projects.md`, now rewritten around the current commands, shows
  how to take the corrected ones.
- **Why this is a minor release.** The release tooling sees changes in `Makefile`,
  `pyproject.toml`, `scripts/init_project.py` and `scripts/template_sync.py`, which are
  platform paths, and recommends MAJOR. They add a target, a pytest marker and fixes. No
  target, skill or governed path was removed or renamed, the registry and the sync protocol
  are unchanged, and the new templates render on the 2.4.0 engine. A consumer adopts them in
  its own reviewed PR.

## [2.4.0]

`[template_sync].protocol` stays **2**, so a protocol-2 consumer adopts this
release with `make template-sync REF=v2.4.0`. The skill travels with the sync;
the one platform change, in the `Makefile`, needs the consumer's own reviewed
PR (see *Migration* below).

### Added
- **`address_review`**: run it on your own PR after a review. It reads every
  open review thread, fixes or argues each one, and before closing a thread
  asks whether the lesson would bite someone else. When it would, it writes a
  `memory/learnings.md` or `memory/patterns.md` entry (or proposes an ADR) in
  the same PR, so the reviewer checks the lesson together with the fix. The
  entries follow the attempt format of 2.3.0. Replies are posted only after the
  author approves them; the skill never resolves threads, approves or merges.
  Each reply carries a `<!-- address_review:v1 -->` marker, so a review-loop
  measurement can count its use. It is a skill bundle
  (`.github/skills/address_review/`) with a standard-library helper
  (`scripts/threads.py`, no network) and its own tests.
- `make check-skill-tests` runs each bundled skill's own tests
  (`.github/skills/*/tests`, standard-library `unittest`, outside pytest's
  `testpaths`), and `make check` calls it.

### Migration (platform paths)
The release tooling classifies the `Makefile` change as a platform change and
recommends MAJOR. It is additive and backward compatible, so this release is
minor, like 2.2.0. A consumer adopts it in its own reviewed PR:
- `Makefile`: the `check-skill-tests` target, and the line in `check` that
  calls it. Without them the skill still works; only its tests stay out of
  `make check`.

## [2.3.0]

`[template_sync].protocol` stays **2** and no platform path changed, so a
protocol-2 consumer adopts this release with `make template-sync REF=v2.3.0`.

### Changed
- **Project memory records attempts, not only conclusions** (ADR-0004). A problem
  the team keeps working on is recorded as one problem with its attempts. Each
  attempt states what changed, `Expected` (written before checking, against
  today's value), what it was compared against, `Observed`, and the context.
  Failed attempts are marked `Refuted` and kept instead of deleted. A problem
  opens when it repeats, or when a fix expected to work does not hold. Based on
  Yu et al., arXiv:2611.18856.
- `retrospective` and `/retro` record attempts in that format.
  `systematic_debugging` searches the memory for earlier attempts at step 1,
  before any hypothesis, and records a fix that does not hold before trying the
  next one.
- The ADR template gains `Expected outcome` and `Observed outcome`. `/adr` fills
  the first and leaves the second `Pending` until there is evidence.

### Migration
- The governed skills (`.github/skills/`) travel with `make template-sync`.
- The ADR template (`docs/adr/0000-template.md`), `/adr` and `/retro`
  (`.claude/commands/`) and `memory/` are outside `governance_paths`: copy those
  changes by hand, including the *Problems and attempts* section of
  `memory/README.md` and the problem template in `memory/learnings.md`. Existing
  memory entries need no change.

## [2.2.0]

`[template_sync].protocol` stays **2**: no adapter template needs a new engine
capability, so a protocol-2 consumer can adopt this release. The governance
changes (`.github/standards.md`, `.github/automation.md`) travel with
`make template-sync`; the platform changes need the consumer's own reviewed PR
(see *Migration* below).

### Fixed
- `make test` fails when a test fails. It used to run `make format` and
  `make fix` first, mutating the tree, and ended with
  `|| echo "No tests found to run"`, so a failing suite exited 0. It now runs
  pytest with coverage only and propagates the failure.
  `tests/test_makefile_test_targets.py` guards the contract against a stub
  virtualenv.

### Added
- **Authorship rule and `commit-msg` guard.** `.github/standards.md` →
  Authorship: the developer is the sole author of every commit and PR; AI agents
  never appear as author, committer or co-author, never set a git identity, and
  never add AI co-author or "Generated with" lines. `scripts/check_commit_authorship.py`
  enforces it as the `commit-authorship` hook at the `commit-msg` stage, which
  `make setup-hooks` now installs (as does a plain `pre-commit install`, via
  `default_install_hook_types`). The guard ignores the diff `git commit -v`
  appends below the scissors line. Each adapter's runtime rules carry one line
  pointing at the rule. The harness lab's full `make ci` hook is documented as
  an optional pre-push add-on in `docs/development-hooks.md`, not shipped (every
  commit would pay a full `make ci`; about three minutes in the lab).
- `make test-integration` runs the tests marked `integration`; `make test-unit`
  now runs the rest (`-m "not integration"`).

### Docs
- ADR-0003 amendment: the harness lab's first `full` vs `minimal` measurement
  (Claude Haiku 4.5, four cases, 11 valid runs per arm). Recorded as a
  measurement, not proof: `minimal` stays the default and unchanged.

### Migration (platform paths)
The release tooling classifies these as platform changes and recommends MAJOR.
They are additive and backward compatible, so this release is minor, like
2.1.0. A consumer adopts them in its own reviewed PR:
- `Makefile`: the `test`, `test-unit`, `test-integration` and `setup-hooks`
  targets. A pipeline that relied on `make test` exiting 0 with failing tests
  now fails; that is the fix. `make test-unit` used to run the whole suite and
  now skips tests marked `integration`; a pipeline that runs only `test-unit`
  should add `make test-integration` (or use `make test`).
- `scripts/check_commit_authorship.py` and `.pre-commit-config.yaml`, now listed
  as platform paths in `adapters/registry.toml`. Re-run `make setup-hooks` to
  install the `commit-msg` hook.
- Bring `tests/test_makefile_test_targets.py` and
  `tests/test_check_commit_authorship.py` along.
- The authorship line in each adapter's runtime rules (`CLAUDE.md`,
  `AGENTS.md`, `OPENCODE.md`, `.agents/rules/GEMINI.md`,
  `.github/copilot-instructions.md`) sits in hand-written text that
  `make template-sync` does not deliver; copy it by hand. The rule itself
  reaches agents through `.github/standards.md`.

A consumer that syncs governance before adopting the platform gets the
authorship rule without the hook (the rule applies, only its enforcement is
missing), and a `.github/automation.md` that describes the new `make test`
before its own Makefile has it.

## [2.1.0]

### Changed
- feat(skills): harness levels — minimal / full per project (ADR-0003)

## [Unreleased]

### Added (minor — becomes 2.1.0)
- **Harness levels** (ADR-0003). A project carries `minimal` (7 skills: plan,
  debug, verify, research, review, `writing-plans`, `brainstorm_quick`) or `full`
  (every live skill). The other skills stay in `.github/skills*/` as optional
  add-ons: not linked, not listed in adapters, switched on with `include` in
  `harness.toml`.
  - Defined in `.github/harness-levels.toml` (governance); selected in the
    project-owned `harness.toml`.
  - `make init NAME=x` defaults to `minimal`; `LEVEL=full` keeps everything.
  - `make skill-level [SET=minimal|full]` lists or switches the level.
  - Under a level, adapters never route to a skill the project does not carry
    (intents, routing rules and legacy aliases are filtered). The catalog page
    marks each skill *carried* or *optional*.
  - No `harness.toml` means `full`, with byte-identical output. Protocol stays 2.

### Changed
- `TEMPLATE_REPO` and the template-sync docs point at
  `git@github.com:xmartlabs/sdlc-ml-python-template.git`. `make init` preserves
  upstream lines under both the current and the former (`ml-python-base`) name.
- The operating playbook and `/plan`, `/orchestrate` name full-level skills
  (`brainstorming`, `subagent-driven-development`) as "if carried", so they read
  correctly at either level.

## [2.0.0]

### Changed
- Add comprehensive tests for skills synchronization and governance

## [Unreleased]

Skills catalog v3, adopted from the upstream template. **Breaking**: two duplicate
skills are removed and `[template_sync].protocol` moves to **2**, so projects that
vendor the `skills_sync` engine must adopt the platform upgrade (engine + the
registry's `[catalog]` blocks) before syncing protocol-2 governance. Migration
steps: [`docs/skills-catalog-v3-audit.md`](docs/skills-catalog-v3-audit.md) §6.
Classified MAJOR by the release tooling (removals + platform paths).

### Added
- **Skills catalog v3** (`docs/skills-guide.md`, `docs/generated/skills-catalog.md`,
  ADR-0002). Every skill now carries catalog metadata — `family`, `visibility`
  (`developer | internal | optional | hidden | legacy`), `profile`, `auto_trigger`,
  `maturity`, `risk`, `small_model_path`, `triggers`, `replacement`, `summary` —
  authored in the frontmatter of internal skills and declared as `[skill.<name>]`
  overlays in `adapters/registry.toml` for vendored ones. The developer-facing
  catalog shrinks to nine intent-driven entrypoints; primitives and specialists
  remain available but no longer compete at the same level. The generated
  catalog document is written by `make sync-skills` and guarded by
  `make check-sync`; hand-maintained skill lists were removed from `README.md`,
  `.github/skills/README.md` and `docs/skills-management.md`.
- **Projection-time overlays and policies for vendored skills.** A skill with a
  registry `description` override or a policy gets a generated native `SKILL.md`
  (governed frontmatter + a short precedence banner + the vendor body verbatim);
  the vendor source, its lock hash and licence record stay untouched.
  `[policy.git-actions]` states once that agents may recommend and prepare git
  actions but MUST NOT commit, push, merge or delete branches unasked; it renders
  into every adapter and into the six covered Superpowers skills.
  `tests/skills_sync/test_policies.py` fails if a vendored skill instructs a
  mutating git action without coverage, and `.claude/settings.json` now asks
  before `git commit` / `push` / `merge` / `rebase` / branch deletion.
- **Routing evals.** `tests/routing/scenarios.toml` (30 versioned scenarios:
  positive, negative, overlap, legacy, small-model, specialist, hidden) run in CI
  through a deterministic reference router (`skills_sync.routing`); `make route
  PROMPT=…` explains one decision; `make routing-eval-live` (`scripts/routing_eval.py
  --live`) asks a real model the same questions, opt-in.
- Make targets `render-catalog`, `route`, `routing-eval`, `routing-eval-live`;
  engine subcommands `catalog` and `route`.
- **Tool-level enforcement of the `git-actions` policy.** The mutating command
  list lives once in `skills_sync.permissions` and is derived into every dialect
  a platform offers: Claude Code `permissions.ask`, an OpenCode
  `permission.bash` glob map (in `opencode.json` **and** in every generated
  `.opencode/agents/*.md` that may run shell), and VS Code
  `chat.tools.terminal.autoApprove` rules shipped as
  `.vscode/settings.recommended.json` for Copilot agent mode. `ask`, never
  `deny`, so an explicitly requested action still runs. Codex and Antigravity
  expose no per-command repository primitive and stay instruction-level;
  `docs/skills-guide.md` carries the matrix.
- **Four engine extension points, for downstream repositories that project a
  governed harness into a foreign root**: `linker.link_tool(..., strategy=)`,
  `linker.add_skills()` (copy without pruning the target's own view),
  `renderer.render_region/render_tool(..., template_root=)` and
  `cli.check_drift()` (the programmatic half of `check`). All four apply the
  catalog rules — legacy skills are still filtered, overlays are still written —
  and the overlay banner now names the governed path instead of raising when the
  source lives outside the projection root.

- **Test suite for the catalog, the policy and the routing** (`tests/skills_sync/test_catalog.py`, `test_overlay.py`, `test_policies.py`,
  `test_aliases.py`, `test_linker_extensions.py`, `test_frontmatter.py`, `tests/routing/`): 260 tests, up from 134.

### Changed
- **`brainstorming` no longer claims every creative task.** Its projected
  description is the governed one ("design-impacting work: new subsystem,
  significant architecture change, ambiguous requirements; bounded change →
  `brainstorm_quick`"); the routing rule is rendered in every adapter and the
  contradictory "choose the stricter one" prose in `.agents/rules/GEMINI.md` is
  gone.
- **Adapter skills block** redesigned for progressive disclosure: intents →
  primitives → optional → routing rules → small-model line → policies → legacy
  names. About 19% smaller than the flat 27-line list it replaces.
- The hand-written "NEVER perform git commits …" runtime rule now exists in all
  five adapters (it was missing from `CLAUDE.md`, `OPENCODE.md` and Copilot) and
  names the `git-actions` policy.
- `template_sync.protocol` is now **2**: adapter templates reference catalog
  metadata that only the v3 engine provides. Downstream repositories and the
  harness lab must adopt the platform upgrade (engine + registry `[catalog]`
  blocks) before syncing protocol-2 governance; `harness-sync-preview` blocks
  until they do.
- `make check-sync` additionally verifies generated overlay files, the absence of
  legacy entries in native views, and the generated catalog document.
- Catalog validation distinguishes hard errors (invalid vocabulary, legacy without
  a live replacement, alias collisions) from warnings (references to skills absent
  from the tree), so `make purge-external-skills` and partial downstream catalogs
  keep working.

### Removed
- `source-command-verify` and `source-command-retro` (first-party duplicates of
  `verify_changes` / `retrospective`, no consumer by name). Their names, and the
  earlier-retired `execute_engineering_task`, `create_use_case` and
  `create_repository_interface`, resolve through `[alias.*]` and are listed as
  legacy names in every adapter.

## [1.1.0]

Internal skills gain the shape external skills always had: a folder. Backward
compatible — every existing flat `.md` skill projects byte-identically.

### Added
- **Internal skills may be folders** (`skills_sync/discovery.py`,
  `skills_sync/models.py`, `skills_sync/linker.py`): an internal skill is no longer
  restricted to a flat `.github/skills/<name>.md`. It may be a `<name>/` directory
  with `SKILL.md` as its entry point and the scripts, templates or references it runs
  beside it; a directory without `SKILL.md` is not a skill and is skipped. Shape and
  provenance are now independent, so an internally authored skill that ships a script
  no longer has to be smuggled into `.github/skills-external/`. `Skill.is_bundle`
  exposes the shape and the linker branches on it instead of on `kind`.
- **Documented both skill shapes** (`docs/skills-management.md`,
  `.github/skills/README.md`, `CONTRIBUTING.md`): which layout to use, that the skill name comes from the file stem or folder name
  rather than the frontmatter, and that agents must call the governed path of a
  bundled script (`.github/skills/<name>/<script>`) — never a native copy, which is
  rebuilt on every sync.

### Fixed
- **Bundled scripts stay executable in copied views** (`skills_sync/linker.py`): the
  copy strategy used by Antigravity replicated files with `shutil.copyfile`, which
  drops the mode bit, so a projected helper script was not runnable. It now uses
  `copy2`. Folder digests hash content only, so no manifest changes.

## [1.0.0]

First release from the organizational repository (`xmartlabs/sdlc-ml-python-template`),
snapshotted from the personal template at v0.7.0 with squashed history. Distribution
and open-source readiness work; no functional change to the harness.

### Added
- **Apache-2.0 licence and third-party attribution** (`LICENSE`, `NOTICE`): the
  repository previously carried no licence at all. `NOTICE` attributes the twelve
  skills vendored under `.github/skills-external/` — eight from
  [obra/superpowers](https://github.com/obra/superpowers) (MIT),
  [ui-ux-pro-max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) (MIT),
  [the-elements-of-style](https://github.com/obra/the-elements-of-style) (Public
  Domain), and two that turned out to be first-party. All inbound licences are
  compatible with Apache-2.0 outbound.
- **Declared provenance for vendored skills** (`adapters/registry.toml`,
  `skills_sync/config.py`, `skills_sync/lockfile.py`): a new `[external_skill]` table
  records `upstream` and `license` per skill, which `make sync-skills` now emits into
  every `skills-lock.json` entry. An undeclared skill renders as `UNKNOWN` and fails
  `make check`, so redistribution rights cannot silently lapse again.
- **Community and governance files**: `SECURITY.md` (private vulnerability
  reporting), `CONTRIBUTING.md`, `.github/CODEOWNERS`,
  `.github/PULL_REQUEST_TEMPLATE.md`.

### Changed
- **CI runs with least privilege** (both workflows): added
  `permissions: contents: read`. Previously both inherited the repository default,
  which is often read/write on every scope.
- **Release manifests name the repository being released**
  (`scripts/harness_release.py`): the hardcoded personal `REPOSITORY` constant is now
  `repository()`, resolving from `HARNESS_RELEASE_REPOSITORY`, then the `origin`
  remote, then a default. Forks and downstream projects stamp their own slug.
- **README states what the repository is**: a template shipping an AI harness and a
  skills-projection engine, not an ML application. Repaired two `U+FFFD` corruptions,
  one of which had swallowed the "Dev Containers" heading into a code fence.
- **English-only code artifacts** (`pyproject.toml`, `.gitignore`,
  `.devcontainer/*`): translated the remaining Spanish comments, per the repository's
  own Runtime Rules.
- **`.env.example` and `opencode.json` describe an example topology**, not one
  private LiteLLM instance. The previous model aliases resolved only against the
  original author's gateway.

### Removed
- **Dead application scaffolding** (`Makefile`, `README.md`): the
  `run-dev`/`run-api`/`run-question`/`run-interactive` targets and the whole Docker
  section referenced `api.py`, `main.py`, `Dockerfile.api`, `langgraph` and
  `uvicorn` — none of which exist or are declared. They were advertised in
  `make help` and the README, so a new developer hit them immediately.
- **Stale `.gitignore` rules** from an unrelated earlier project (`webapp01/`,
  `dash/`, `milvus/`, `.promptflow/`, `.langgraph_api/`, notebook data paths).
- **Project memory reset** (`memory/learnings.md`): the template now ships an empty
  learnings file instead of the originating project's session history. Everything
  substantive in it was already captured permanently — the CI git-identity gotcha in
  `docs/harness-release-lifecycle.md`, the docs-coverage rule in `CONTRIBUTING.md`
  and the workflow, and the repo-agnostic debugging protocol in
  `.github/skills/systematic_debugging.md`.

## [0.7.0]

### Changed
- **Repo-agnostic debugging protocol and verification ladder** (`OPENCODE.md`,
  `AGENTS.md`, `.github/skills/systematic_debugging.md`,
  `.github/skills/verify_changes.md`, `.github/standards.md`, `LOCAL_AGENT.md`):
  the front-loaded adapter protocol no longer assumes this template's layout.
  Root pinning now derives the working root from `.git` / the failing test's path
  (template markers cited as the local example) and forbids retrying a failed
  path (one `find`, use its output). A new step requires reproducing the failure
  through the repo's own documented runner **before editing**, with a strict
  fallback ladder (documented gate/runner → `python -m pytest <test> -x` → direct
  execution of the real test functions) that explicitly bans self-written
  synthetic test scripts. Failed edits must be retried from a narrow ~10-line
  re-read with a smaller hunk instead of free-handed. Closure requires a green
  rerun of the exact reproduction command; after a failed verification the agent
  must change code or advance the diagnostic, never re-read unchanged code.
  `standards.md` Bug-Fix Discipline adds three matching **workflow failure
  signals** (synthetic-script verification, done-claims without an executed
  command, post-failure re-read/retry loops), `verify_changes` gains the runner
  ladder and an honest-closure rule, and `LOCAL_AGENT.md` ties the `✅ DONE`
  line to an executed validation command. Adapter copies remain byte-identical
  (HEP-2026-000, #47).
- **verify-gate plugin degrades safely outside the template**
  (`.opencode/plugin/verify-gate.ts`): the plugin now self-detects the template
  (`uv.lock` + `pyproject.toml` at the workspace root). In a foreign bench
  workspace it skips ruff (never reformats subject code), parse-checks edited
  files with plain `python -m py_compile`, suppresses exit-127 "command not
  found" noise (previously injected into the model's tool output as a fake
  `py_compile` error), and no longer runs `make check` on session idle — which
  previously could execute a foreign subject repo's Makefile (HEP-2026-000, #47).

### Added
- **Adapter-prose parity test** (`tests/governance/test_adapter_protocol_parity.py`):
  asserts the `## Debugging protocol` and `## Working loop` sections stay
  byte-identical between `OPENCODE.md` and `AGENTS.md` — the hand-written region
  that `make check-sync` cannot guard (HEP-2026-000, #47).
- **Foreign-workspace behavior documentation** (`docs/opencode-workflow.md`):
  how the harness behaves when mounted over a bench subject repo — root pinning,
  the runner preference ladder, verify-gate degradation, closure discipline.

## [0.6.0]

### Added
- **Front-loaded debugging protocol for opencode/codex adapters** (`OPENCODE.md`,
  `AGENTS.md`, `.github/skills/systematic_debugging.md`, `.github/standards.md`):
  a mandatory ordered checklist inserted before the skills block in both adapters —
  repo-root confirmation before any read/edit, open-the-evidence grounding,
  exact-failure restatement (exception, operands, call site), one-hypothesis-at-a-time
  probing with a stop-and-reframe rule, a parse/compile gate after every edit batch,
  targeted-test verification with an immediate lightest-executable fallback when the
  preferred runner is unavailable, and an incremental-edit rule. Includes a "Do not"
  section clarifying that `systematic_debugging` is a workflow to follow, not an agent
  to invoke. The canonical loop lives in the skill and `standards.md` Bug-Fix
  Discipline; the adapter copies are byte-identical (HEP-2026-000, #43).
- **`make check-docs-coverage` — docs-coverage gate, now local and in CI**
  (`Makefile`, `.github/workflows/docs-quality-guardrails.yml`,
  `.github/automation.md`): the PR rule "changes in `src/` or `tests/` require at
  least one updated file in `docs/`" previously lived only in the workflow YAML, so
  a green local `make ci` could still fail CI. The logic now lives once in the
  Makefile (`ci` includes it; the workflow calls the same target with
  `DOCS_BASE_REF=FETCH_HEAD`), diffing merge-base against the working tree so
  uncommitted changes count locally.

### Fixed
- **Release-flow tests failed on CI runners with no git identity**
  (`tests/harness_release/test_harness_release.py`): the publish tests execute a
  real `git tag -a` via the script under test, which inherits the process
  environment; fixtures now persist `user.name`/`user.email` in each temp repo's
  local config (`_configure_identity`) instead of relying on env-var identity that
  only covered the tests' own git calls. Reproduction recipe documented in
  `docs/harness-release-lifecycle.md`.

## [0.5.0]

### Added
- **`bootstrap_company_brain` skill** (`.github/skills/bootstrap_company_brain.md`):
  guides the interview-and-mine process that instantiates the company-brain template for
  a new organization — filling domain, glossary, conventions, architecture, and ownership
  from real sources (repos, docs, team interviews) and replacing every `_PENDIENTE_`
  marker with verified content. Companion guide: `docs/company-brain.md`.
- **`source-command-retro` and `source-command-verify` external skills**
  (`.github/skills-external/`): the `/retro` and `/verify` close-out and quality-gate
  loops projected as synced skills, so they are available in every supported tool rather
  than only as Claude Code slash commands.
- **Local-model Mac setup guide** (`docs/local-model-mac-setup.md`): the install path
  from a fresh clone to `make opencode` running against a self-hosted model — LM Studio,
  a local LiteLLM gateway, an honest memory budget for 16 GB / 24 GB machines, the
  environment-variable contract, and which knob is owned by the server, the gateway card,
  or `.env`. Complements the tuning levers in `docs/local-model-runtime-config.md`
  instead of duplicating them; both docs now cross-link.
- **`gateway/config.example.yaml`**: versioned LiteLLM gateway template carrying the
  output cap, temperature, repetition penalty, and timeouts as configuration rather than
  prose. The documented launch command pins `fastapi==0.140.0` — `litellm[proxy]` declares
  `fastapi>=0.136.3,<1.0` but imports `get_flat_dependant`, removed during the 0.140 patch
  series, so an unpinned install dies at startup. The real config (`gateway/config.yaml`)
  is git-ignored.

## [0.4.0]

### Added
- **Subagent handoff contract** (`.github/orchestration.md`): delegation is a closed
  loop — bound a discrete subproblem, delegate it, receive an explicit inspectable
  result, and merge it into the plan before advancing. Task-create/task-update activity
  is bookkeeping, not delegation; includes positive/negative examples and the degraded
  runtime fallback (HEP-2026-000, #37, PR #38).
- **Resumable execution and checkpointing** (`.github/orchestration.md`): checkpoint
  each verified milestone (milestone, plan position, green gates); resume from the last
  confirmed checkpoint after a session or transport drop; a checkpoint is valid only
  once its gate is green, and unrecorded progress is re-verified on resume.
- **Operating discipline rules 10–11** (`.github/sdlc.md`): delegate-as-closed-loop and
  checkpoint-verified-milestones, plus run-trace anchors — a per-phase checkpoint line
  (the resume anchor) and a per-delegation subproblem → result → merge record.
- **`make new-version [VERSION=X.Y.Z]`** — Step 2 of the release flow in one command:
  writes the version into `pyproject.toml`, scaffolds the `## [X.Y.Z]` CHANGELOG section
  from the commit subjects since the last tag, refreshes `uv.lock`, and prints the
  branch/commit/PR commands (`prepare` subcommand in `scripts/harness_release.py`).
  File-mutating but git-untouched; refuses non-increasing versions, existing tags, and
  duplicate CHANGELOG sections.

## [0.3.0]

### Added
- **First-pass discipline** (`.github/architecture.md`): a mandatory governance and
  memory read, followed by an explicit written plan — intended fix, files or symbols
  in scope, and the exact verification command — before the first edit. Repeated
  reads of the same file without a plan update are a workflow failure signal.
- **Verification gate** (`.github/domain-boundaries.md`): the narrowest relevant
  target test runs before `make check`; stateful and edge-case behavior requires a
  deterministic recipe that forces the transition. Narrative assertions never
  substitute for an executed check.
- **Retry and malformed-command policy** (`.github/standards.md`): one run per
  hypothesis, diagnose before re-running, and never retry a malformed command as-is.
- **Bug-fix discipline** (`.github/standards.md`): the explicit reproduce → isolate →
  hypothesize → fix → verify loop, carried by the `systematic_debugging` skill.
- **Branch finishing scope rule** (`.github/standards.md`): lateral setup work during
  branch finishing is a scope leak and is deferred or raised separately.
- **Release discipline** (`.github/standards.md`): the tag is the last step, never the
  first; a published tag is immutable; the files define the version and the tag only
  records it. Includes the recovery path for a tag created too early, so an agent
  driving a release cannot invert the order.
- README: a preflight troubleshooting table mapping every failure code
  (`version_mismatch`, `changelog_missing`, `tag_exists`, `dirty_tree`,
  `platform_change`, `invalid_semver`) to its cause and fix, plus the `tag_exists`
  recovery procedure.
- `docs/harness-release-lifecycle.md`: a "Recovering from a premature tag" section, an
  explicit note that pre-release (`-rc.N`) tags are outside the contract, and the rule
  that the version bump always trips `platform_change` — so `ALLOW_PLATFORM=1` is
  justified only when `pyproject.toml` and `uv.lock` are the entire platform delta.

### Changed
- The pre-finalization checklist now requires the focused target test to have run and
  passed, not just "relevant quality checks".
- README command table: the release row no longer advertises the deprecated
  `make template-release` as the way to tag; it lists the `harness-*` targets and marks
  `template-release` as deprecated.

## [0.2.1]

### Added
- `make version` — prints the `pyproject.toml` version (source of truth), the latest
  published tag, and whether a release is pending.
- `make harness-change-summary` now prints the concrete next version
  (`current → next`), not just the SemVer bump type.

### Changed
- Release manifests are written to the git-ignored `dist/` so the asset (which carries
  a self-referential commit SHA) is never accidentally committed.
- README: clearer, numbered "cut a release" flow with a concrete version example and a
  "what goes where" table; the deprecated `make template-release` points to it.

## [0.2.0]

### Added
- **Selective governance sync**: `make template-sync [REF=vX.Y.Z] [TOOL=...] [PREVIEW=1]`
  pulls only the governance layer (skills, agents, governance docs, adapter templates)
  from a tag/branch and regenerates adapters — without touching code, `Makefile`, or data.
  Records the synced version in `.template-version` (`scripts/template_sync.py`).
- **Traceable release contract**: read-only preflight and manifest tooling
  (`scripts/harness_release.py`, `make/harness.mk`, `schemas/harness-release-v1.schema.json`).
  `make harness-release-check VERSION=X.Y.Z` validates SemVer, version/changelog
  agreement, tag collision, a clean tree, governance-vs-platform classification, and
  provenance; `make harness-release VERSION=X.Y.Z` prints the exact manual tag/publish
  commands; `make harness-release-manifest` generates the release asset after tagging.
  Tagging, pushing, and GitHub Release publication stay manual. A structured
  `harness-improvement` issue form and a read-only `release-check` workflow accompany it.
- Governance run-trace and operating-discipline rules in `.github/sdlc.md` (mandatory SDLC
  skill flow, validate-before-done, minimize human interventions, task-scope confinement,
  start/end run trace).

### Changed
- `.github/skills/verify_changes.md`: required auditable output (manual checks, remaining
  risks, ready-for-review).
- `.github/skills/plan_and_execute_feature.md`: publish a visible plan before editing;
  execute in small checkpoints.
- `.agents/rules/GEMINI.md`: surface the operating discipline for Antigravity and clarify
  brainstorming vs brainstorm_quick vs plan_and_execute_feature precedence.

## [0.1.0]

### Added
- Initial template: governed `.github/` skills/agents, multi-tool adapters
  (Claude, OpenCode, Antigravity, Codex, Copilot), `skills_sync` engine, `make init`
  bootstrap, and full-repo template sync (`template-sync-merge` / `-rebase`).

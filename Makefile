# =============================================================================
# ML Python base template — commands to configure, develop, and govern
# AI-assisted projects across Claude Code, OpenCode, Codex, Antigravity,
# and GitHub Copilot.
#
# Main features:
# - Virtual environment management with uv
# - Linting, formatting, typing, and security gates (ruff/mypy/bandit/pytest)
# - Governed skills/agents sync engine (single source: .github/)
# - Template lifecycle: bootstrap new projects + sync from upstream template
# - Docker containerization support
#
# Basic usage:
#   make init NAME=my_project  # Bootstrap a fresh clone as a new project
#   make install               # Set up development environment
#   make format                # Automatically format code
#   make check                 # Read-only quality gate (CI-safe)
#   make sync-skills           # Refresh native skill/agent views + adapters
# =============================================================================

export PYTHON_VERSION=3.11.9
export ENVIRONMENT=localhost
VENV_DIR ?= .venv
KERNEL_NAME=ai-kernel
TEMPLATE_REMOTE ?= template
TEMPLATE_REPO ?= git@github.com:xmartlabs/sdlc-ml-python-template.git
TEMPLATE_BRANCH ?= main

# Declarative skills/adapters sync engine (replaces inline bash projection).
SKILLS_SYNC = uv run python -m ml_python_base.skills_sync

# Traceable harness release contract targets (read-only preflight + manifest).
include make/harness.mk

# =============================================================================
# DEVELOPMENT ENVIRONMENT CONFIGURATION
# =============================================================================

# Set up virtual environment and install all dependencies using uv.lock
install:
	@set -e; \
	echo "🚀 Configuring project with uv..."; \
	UV_BIN="$$(command -v uv || true)"; \
	if [ -z "$$UV_BIN" ]; then \
		echo "❌ uv is not installed. Installing..."; \
		curl -LsSf https://astral.sh/uv/install.sh | sh; \
		for candidate in "$$HOME/.local/bin/uv" "$$HOME/.cargo/bin/uv"; do \
			if [ -x "$$candidate" ]; then UV_BIN="$$candidate"; break; fi; \
		done; \
	fi; \
	if [ -z "$$UV_BIN" ]; then \
		echo "❌ Could not find uv after installation. Add it to PATH and retry."; \
		exit 1; \
	fi; \
	echo "✅ Using uv at $$UV_BIN"; \
	echo "📌 Pinning Python version $(PYTHON_VERSION)..."; \
	"$$UV_BIN" python pin $(PYTHON_VERSION); \
	echo "📦 Syncing dependencies (creating .venv if it doesn't exist)..."; \
	"$$UV_BIN" sync; \
	echo "🔌 Registering Jupyter kernel..."; \
	"$$UV_BIN" run python -m ipykernel install --user --name=$(KERNEL_NAME) --display-name="Python (uv)"; \
	echo "✅ Environment ready! Use 'source .venv/bin/activate' to activate."

# Add a new library to the project (replaces editing requirements.in)
# Usage: make add PKG=tensorflow
add:
	@echo "📦 Adding package $(PKG)..."
	@uv add $(PKG)
	@echo "✅ Package added and lockfile updated."

# Remove a library from the project
# Usage: make remove PKG=tensorflow
remove:
	@echo "🗑️ Removing package $(PKG)..."
	@uv remove $(PKG)
	@echo "✅ Package removed and lockfile updated."

# Generate requirements.txt (for legacy compatibility or simple deployments)
generate-requirements:
	@echo "📋 Exporting requirements.txt from uv.lock..."
	@uv export --format requirements-txt > requirements.txt
	@echo "✅ requirements.txt generated"

# Set up git hooks (Recommended to run once): the pre-commit stage (format/lint)
# and the commit-msg stage (commit-authorship guard, .github/standards.md).
setup-hooks:
	@echo "🪝 Installing pre-commit and commit-msg hooks..."
	@if [ ! -d .venv ]; then make install; fi
	@echo "📦 Syncing dev dependencies required for hooks..."
	@uv sync --group dev
	@. $(VENV_DIR)/bin/activate && pre-commit install --hook-type pre-commit --hook-type commit-msg
	@echo "✅ Hooks installed!"

# =============================================================================
# CODE QUALITY AND LINTING
# =============================================================================

# Automatically format code with ruff
format:
	@echo "🎨 Formatting code with ruff..."
	@if [ ! -d .venv ]; then make install; fi
	@. $(VENV_DIR)/bin/activate && ruff format src/ tests/ scripts/
	@. $(VENV_DIR)/bin/activate && ruff check --select I --fix src/ tests/ scripts/
	@echo "🧹 Cleaning notebook outputs..."
	@. $(VENV_DIR)/bin/activate && nbstripout notebooks/*.ipynb 2>/dev/null || echo "⚠️  No notebooks found or nbstripout not installed"
	@echo "✅ Code formatted and notebooks cleaned!"

# Check code quality with multiple tools
lint:
	@echo "🔍 Running code quality analysis..."
	@if [ ! -d .venv ]; then make install; fi
	@echo "🚀 Ruff (fast linter)..."
	@. $(VENV_DIR)/bin/activate && ruff check src/ tests/ scripts/
	@echo " Bandit (security)..."
	@. $(VENV_DIR)/bin/activate && bandit -r src/ tests/ scripts/ -f json -o security-report.json -ll -q || true
	@. $(VENV_DIR)/bin/activate && bandit -r src/ tests/ scripts/ -ll || true
	@echo "✅ Quality analysis completed!"

# Check only with ruff (faster for development)
lint-fast:
	@echo "⚡ Fast analysis with ruff..."
	@if [ ! -d .venv ]; then make install; fi
	@. $(VENV_DIR)/bin/activate && ruff check src/ tests/ scripts/
	@echo "✅ Fast analysis completed!"

# Automatically fix linting issues when possible
fix:
	@echo "🔧 Fixing issues automatically..."
	@if [ ! -d .venv ]; then make install; fi
	@. $(VENV_DIR)/bin/activate && ruff check --fix src/ tests/ scripts/ || echo "⚠️  Some issues remain for manual review."
	@. $(VENV_DIR)/bin/activate && ruff format src/ tests/ scripts/
	@echo "🧹 Cleaning notebook outputs..."
	@. $(VENV_DIR)/bin/activate && nbstripout notebooks/*.ipynb 2>/dev/null || echo "⚠️  No notebooks found or nbstripout not installed"
	@echo "✅ Code formatted and cleanups applied!"

# Fix issues aggressively (includes unsafe fixes)
fix-force:
	@echo "🚨 Applying aggressive fixes (unsafe)..."
	@if [ ! -d .venv ]; then make install; fi
	@. $(VENV_DIR)/bin/activate && ruff check --fix --unsafe-fixes src/ tests/ scripts/ || echo "⚠️  Issues remain."
	@. $(VENV_DIR)/bin/activate && ruff format src/ tests/ scripts/
	@echo "✅ Aggressive fixes applied!"

# =============================================================================
# SYSTEM TESTING
# =============================================================================

# Run all tests with coverage. Runs pytest only (it never formats or fixes
# source) and fails when pytest fails, so a red suite is a red target.
test:
	@echo "🧪 Running tests with coverage..."
	@if [ ! -d .venv ]; then make install; fi
	@. $(VENV_DIR)/bin/activate && PYTHONPATH=${PWD}/src pytest tests/ --cov=src --cov-report=html --cov-report=term-missing
	@echo "✅ Tests completed! See report in htmlcov/index.html"

# Unit tests only: everything not marked `integration`.
test-unit:
	@echo "🧪 Running unit tests..."
	@if [ ! -d .venv ]; then make install; fi
	@. $(VENV_DIR)/bin/activate && PYTHONPATH=${PWD}/src pytest tests/ -m "not integration" -v

# Integration tests only: tests marked `integration` (registered in pyproject).
# pytest exits 5 when it selects no test, so this target fails if none exist.
test-integration:
	@echo "🧪 Running integration tests..."
	@if [ ! -d .venv ]; then make install; fi
	@. $(VENV_DIR)/bin/activate && PYTHONPATH=${PWD}/src pytest tests/ -m integration -v

# =============================================================================
# OPENCODE RUNTIME (self-hosted / cloud, configured via .env)
# =============================================================================

# Launch the opencode TUI with .env loaded so opencode.json {env:...} resolves.
# Installs opencode-conductor-plugin into the global opencode config dir on first run.
opencode:
	@command -v opencode >/dev/null 2>&1 || { echo "❌ opencode not found. Install: brew install anomalyco/tap/opencode"; exit 1; }
	@[ -f .env ] || echo "⚠️  no .env found — copy .env.example to .env and edit (or use 'opencode auth login' / the /models picker)."
	@if [ ! -d "$$HOME/.config/opencode/node_modules/opencode-conductor-plugin" ]; then \
	  echo "🔌 Installing opencode-conductor-plugin..."; \
	  npm install --prefix "$$HOME/.config/opencode" opencode-conductor-plugin; \
	fi
	@set -a; [ -f .env ] && . ./.env; set +a; opencode

# Verify opencode is installed, accepts opencode.json (no model call) and can reach the
# configured local endpoints. The file is checked from outside the repository: inside it,
# a first start also installs the .opencode/ plugin dependency, which takes minutes.
opencode-doctor:
	@set -a; [ -f .env ] && . ./.env; set +a; \
	if command -v opencode >/dev/null 2>&1; then echo "✅ opencode: $$(opencode --version 2>/dev/null || echo installed)"; \
	  if err=$$(cfg="$$PWD/opencode.json"; cd / && OPENCODE_CONFIG="$$cfg" opencode debug config 2>&1 >/dev/null); then echo "✅ opencode.json loads"; \
	  else echo "❌ opencode rejects its configuration:"; echo "$$err"; fi; \
	else echo "❌ opencode not installed (brew install anomalyco/tap/opencode)"; fi; \
	for pair in "Ollama=$$OLLAMA_BASE_URL" "LM_Studio=$$LMSTUDIO_BASE_URL"; do \
	  name=$${pair%%=*}; url=$${pair#*=}; \
	  if [ -z "$$url" ]; then echo "–  $$name: not configured in .env"; continue; fi; \
	  if curl -fsS --max-time 4 "$$url/models" >/dev/null 2>&1; then echo "✅ $$name reachable: $$url"; \
	  else echo "❌ $$name unreachable: $$url (is the host up and the server listening?)"; fi; \
	done; \
	if [ -n "$$GATEWAY_BASE_URL" ]; then \
	  if curl -fsS --max-time 4 "$$GATEWAY_BASE_URL/models" -H "Authorization: Bearer $$GATEWAY_TOKEN" >/dev/null 2>&1; then echo "✅ AI Gateway reachable: $$GATEWAY_BASE_URL"; \
	  else echo "❌ AI Gateway unreachable: $$GATEWAY_BASE_URL (is 'docker compose up' running on :4000 and GATEWAY_TOKEN correct?)"; fi; \
	else echo "–  AI Gateway: GATEWAY_BASE_URL not set in .env (using direct ollama/lmstudio providers)"; fi

# Inspect the local Claude toolbelt: CLIs and optional service endpoints.
toolbelt-doctor:
	@python3 scripts/toolbelt_doctor.py

# =============================================================================
# USEFUL COMMANDS
# =============================================================================

# Read-only quality gate (CI-safe: never mutates the working tree).
# Mirrors `make fix`/`make format` checks without applying changes.
# `uv sync --locked --exact` first asserts pyproject <-> uv.lock are consistent
# and rebuilds .venv to EXACTLY the lock (--exact prunes anything extra) — so the
# gate cannot pass on a manually pip-installed (undeclared) dependency. It mutates
# only .venv, never source.
check:
	@echo "🔎 Running read-only quality gate..."
	@if [ ! -d .venv ]; then make install; fi
	@echo "🔒 Syncing environment from uv.lock (drift guard)..."
	@uv sync --locked --exact
	@. $(VENV_DIR)/bin/activate && ruff format --check src/ tests/ scripts/
	@. $(VENV_DIR)/bin/activate && ruff check src/ tests/ scripts/
	@. $(VENV_DIR)/bin/activate && bandit -r src/ tests/ scripts/ -ll -q
	@. $(VENV_DIR)/bin/activate && mypy src/ scripts/
	@. $(VENV_DIR)/bin/activate && PYTHONPATH=${PWD}/src pytest tests/ --cov=src --cov-report=term-missing
	@$(MAKE) --no-print-directory check-skill-tests
	@echo "✅ Quality gate passed (read-only)."

# The skills' own tests (.github/skills/*/tests): standard-library unittest,
# outside pytest's testpaths. One discover per folder, so each runs as
# <skill>.tests and the skills' test packages never clash.
# -B: no __pycache__ under .github/skills, which check-sync would see as drift.
check-skill-tests:
	@if [ ! -d .venv ]; then make install; fi
	@echo "🧪 Running the skills' own tests..."
	@for d in .github/skills/*/tests; do \
		[ -d "$$d" ] || continue; \
		$(VENV_DIR)/bin/python -B -m unittest discover -s "$$d" -t .github/skills -q || exit 1; \
	done
	@echo "✅ Skill tests passed."

# Create a project per harness level from this tree and run its inherited suite, then
# adopt this tree as a release in an older project. Part of `make ci`, not of
# `make check`: it runs the whole suite once per level. In a project that already ran
# `make init` there is no template to create from, so every test is skipped.
check-derived-projects:
	@if [ ! -d .venv ]; then make install; fi
	@echo "🌱 Creating projects from this template and running their checks..."
	@. $(VENV_DIR)/bin/activate && PYTHONPATH=${PWD}/src pytest tests/init_project -m derived_projects -q --no-cov

# Static type checking only.
typecheck:
	@if [ ! -d .venv ]; then make install; fi
	@. $(VENV_DIR)/bin/activate && mypy src/ scripts/

# Full CI pipeline: read-only quality gate + skill-sync drift gate + derived projects +
# docs gate.
# CI must verify, not mutate — use `make fix`/`make format` locally instead.
ci:
	@echo "🚀 Running full CI pipeline (read-only)..."
	@make check
	@make check-sync
	@make check-derived-projects
	@make check-docs-coverage
	@echo "✅ CI pipeline completed successfully!"

# =============================================================================
# TEMPLATE SYNC WORKFLOW
# =============================================================================

# Bootstrap a fresh clone of this template as a new project.
# Renames the package, rewrites references (keeping the upstream template URL),
# creates .env, then chains environment setup and the read-only gates.
# Carries the `minimal` harness level by default (ADR-0003); LEVEL=full keeps
# every skill. Skills outside the level stay in .github/skills*/ as optional
# add-ons (switch one on with `include` in harness.toml).
# Usage:
#   make init NAME=my_project [LEVEL=minimal|full]
# Preview without writing:
#   python3 scripts/init_project.py --name my_project --dry-run
init:
	@[ -n "$(NAME)" ] || { echo "❌ Usage: make init NAME=my_project [LEVEL=minimal|full]"; exit 1; }
	@python3 scripts/init_project.py --name "$(NAME)" $(if $(LEVEL),--level "$(LEVEL)",)
	@$(MAKE) install
	@$(MAKE) format  # a longer or shorter package name moves line breaks and import order
	@$(MAKE) sync-skills
	@$(MAKE) template-remote-setup
	@$(MAKE) ci
	@echo "✅ Project '$(NAME)' initialized. Review the diff and commit."

# Add (or update) template remote used for repository synchronization.
# Usage:
#   make template-remote-setup
#   make template-remote-setup TEMPLATE_REPO=git@github.com:org/your-template.git
template-remote-setup:
	@set -e; \
	echo "🔗 Configuring template remote '$${TEMPLATE_REMOTE:-$(TEMPLATE_REMOTE)}'..."; \
	if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then \
		echo "❌ This directory is not a git repository."; \
		exit 1; \
	fi; \
	if git remote get-url $(TEMPLATE_REMOTE) >/dev/null 2>&1; then \
		echo "ℹ️  Remote '$(TEMPLATE_REMOTE)' already exists. Updating URL..."; \
		git remote set-url $(TEMPLATE_REMOTE) $(TEMPLATE_REPO); \
	else \
		echo "➕ Adding remote '$(TEMPLATE_REMOTE)'..."; \
		git remote add $(TEMPLATE_REMOTE) $(TEMPLATE_REPO); \
	fi; \
	echo "✅ Template remote configured:"; \
	git remote -v | grep '^$(TEMPLATE_REMOTE)\s' || true

# Fetch template updates and show commit delta before merging/rebasing.
# Usage:
#   make template-sync-preview
template-sync-preview:
	@set -e; \
	echo "📥 Fetching updates from $(TEMPLATE_REMOTE)..."; \
	git fetch $(TEMPLATE_REMOTE); \
	echo "📊 Incoming commits from $(TEMPLATE_REMOTE)/$(TEMPLATE_BRANCH):"; \
	if git rev-list --count HEAD..$(TEMPLATE_REMOTE)/$(TEMPLATE_BRANCH) >/dev/null 2>&1; then \
		count="$$(git rev-list --count HEAD..$(TEMPLATE_REMOTE)/$(TEMPLATE_BRANCH))"; \
		echo "   $$count commit(s) ahead in template branch."; \
		git --no-pager log --oneline --decorate --graph HEAD..$(TEMPLATE_REMOTE)/$(TEMPLATE_BRANCH) | head -n 30 || true; \
	else \
		echo "⚠️  Could not compare branches. Verify remote/branch names."; \
	fi

# Merge template changes into current branch.
# Usage:
#   make template-sync-merge
#   make template-sync-merge TEMPLATE_BRANCH=develop
template-sync-merge:
	@set -e; \
	echo "🧭 Checking working tree status..."; \
	if [ -n "$$(git status --porcelain)" ]; then \
		echo "❌ Working tree is not clean. Commit or stash before syncing."; \
		exit 1; \
	fi; \
	git fetch $(TEMPLATE_REMOTE); \
	echo "🔀 Merging $(TEMPLATE_REMOTE)/$(TEMPLATE_BRANCH) into $$(git branch --show-current)..."; \
	git merge --no-ff $(TEMPLATE_REMOTE)/$(TEMPLATE_BRANCH) || { \
		echo "⚠️  Merge conflicts detected. Resolve them and continue with 'git commit'."; \
		echo "   Tip: git status && git diff --name-only --diff-filter=U"; \
		exit 1; \
	}; \
	echo "✅ Template merge completed."

# Rebase current branch on top of template changes.
# Usage:
#   make template-sync-rebase
template-sync-rebase:
	@set -e; \
	echo "🧭 Checking working tree status..."; \
	if [ -n "$$(git status --porcelain)" ]; then \
		echo "❌ Working tree is not clean. Commit or stash before syncing."; \
		exit 1; \
	fi; \
	git fetch $(TEMPLATE_REMOTE); \
	echo "🧬 Rebasing $$(git branch --show-current) onto $(TEMPLATE_REMOTE)/$(TEMPLATE_BRANCH)..."; \
	git rebase $(TEMPLATE_REMOTE)/$(TEMPLATE_BRANCH) || { \
		echo "⚠️  Rebase conflicts detected. Resolve and continue with 'git rebase --continue'."; \
		echo "   If needed: git rebase --abort"; \
		exit 1; \
	}; \
	echo "✅ Template rebase completed."

# Selective sync: pull ONLY the governance layer (skills, agents, governance docs,
# adapter templates) from the template at a tag/branch, then regenerate adapters.
# Unlike template-sync-merge/-rebase, this does NOT touch your code, Makefile, or data.
# Usage:
#   make template-sync                          # latest v* tag, all tools
#   make template-sync REF=v0.2.0 TOOL=opencode # pin a tag, one tool
#   make template-sync PREVIEW=1                # show incoming governance diff only
template-sync:
	@uv run python scripts/template_sync.py \
		$(if $(REF),--ref $(REF),) \
		$(if $(TOOL),--tool $(TOOL),) \
		$(if $(REMOTE),--remote $(REMOTE),) \
		$(if $(BRANCH),--branch $(BRANCH),) \
		$(if $(PREVIEW),--preview,)

# DEPRECATED: the old release flow auto-committed and auto-tagged with no
# guard. Releases now go through the guarded traceable release contract.
# Usage: make publish-release
template-release:
	@echo "⚠️  'make template-release' is deprecated (it auto-committed and tagged with no guard)."
	@echo "   Use the guarded release contract instead:"
	@echo "     make new-version        # scaffold the bump, curate the CHANGELOG"
	@echo "     make release-pr         # guard -> confirm -> branch+commit+push+PR"
	@echo "     make publish-release    # on main: preflight -> confirm -> tag+Release+manifest"
	@exit 1

# =============================================================================
# AI TOOL SKILLS SYNC
# Declarative engine: src/ml_python_base/skills_sync, driven by
# adapters/registry.toml. Add a new AI tool by adding ONE [[tool]] entry to
# the registry (plus a template under adapters/templates/) -- no Makefile edit.
# =============================================================================

# Materialize Claude Code native skills (.claude/skills symlinks).
setup-claude-skills:
	@$(SKILLS_SYNC) link --tool claude

# Materialize OpenCode native skills (.opencode/skills symlinks).
setup-opencode-skills:
	@$(SKILLS_SYNC) link --tool opencode

# Materialize Antigravity native skills (.agents/skills copies + manifest).
setup-antigravity-skills:
	@$(SKILLS_SYNC) link --tool antigravity

# Project governed agents (.github/agents) into each tool's native agent format.
sync-agents:
	@$(SKILLS_SYNC) agents

# Regenerate the managed skill region inside every adapter file.
render-adapters:
	@$(SKILLS_SYNC) render

# Ingest ad-hoc external skills, refresh skills-lock.json, and rebuild every
# native adapter view (Claude / OpenCode / Antigravity) + adapter skill regions.
sync-skills:
	@$(SKILLS_SYNC) sync

# Regenerate the derived skills catalog document (docs/generated/skills-catalog.md).
render-catalog:
	@$(SKILLS_SYNC) catalog

# Fail if any generated skill artifact is stale (CI drift gate). Covers adapter
# regions, native views (overlays, legacy removals), manifests, the lock file,
# projected agents, and the generated skills catalog.
# Harness level (ADR-0003): list the levels and what this project carries, or
# select one (writes harness.toml, relinks native views, re-renders adapters).
# Usage: make skill-level            # list
#        make skill-level SET=full   # select
skill-level:
	@uv run python -m ml_python_base.skills_sync level $(if $(SET),--set "$(SET)",)

check-sync:
	@$(SKILLS_SYNC) check

# Route one request through the catalog with the deterministic reference router.
# Usage: make route PROMPT="pytest fails with KeyError in repository.py"
route:
	@[ -n "$(PROMPT)" ] || { echo "❌ Usage: make route PROMPT=\"<request>\""; exit 1; }
	@$(SKILLS_SYNC) route "$(PROMPT)"

# Deterministic skill-routing evals (tests/routing/scenarios.toml). Runs in CI
# as part of `make check`; this target runs just that suite.
routing-eval:
	@if [ ! -d .venv ]; then make install; fi
	@. $(VENV_DIR)/bin/activate && PYTHONPATH=${PWD}/src pytest tests/routing -q --no-cov

# Opt-in live routing eval: asks a real model (claude CLI by default) which skill
# it would pick for every scenario and compares with the expectations.
# Usage: make routing-eval-live [RUNNER=claude|opencode] [MODEL=...] [ADAPTER=CLAUDE.md]
routing-eval-live:
	@uv run python scripts/routing_eval.py --live \
		$(if $(RUNNER),--runner $(RUNNER),) \
		$(if $(MODEL),--model $(MODEL),) \
		$(if $(ADAPTER),--adapter $(ADAPTER),) \
		$(if $(OUT),--out $(OUT),)

# Docs-coverage gate: changes under src/ or tests/ must ship with at least one
# updated file under docs/. Same rule the PR workflow enforces; run locally so a
# green `make ci` means a green CI. Diffs merge-base(DOCS_BASE_REF, HEAD) against
# the working tree, so uncommitted changes count too. Skips (with a warning) when
# DOCS_BASE_REF cannot be resolved, e.g. a clone without an origin remote.
DOCS_BASE_REF ?= origin/main

check-docs-coverage:
	@if ! git rev-parse --verify --quiet "$(DOCS_BASE_REF)" >/dev/null; then \
		echo "⚠️  Docs-coverage gate skipped: base ref '$(DOCS_BASE_REF)' not found."; \
	else \
		BASE=$$(git merge-base "$(DOCS_BASE_REF)" HEAD 2>/dev/null || echo "$(DOCS_BASE_REF)"); \
		CHANGED_FILES=$$(git diff --name-only "$$BASE"); \
		if echo "$$CHANGED_FILES" | grep -qE '^(src/|tests/)'; then \
			if ! echo "$$CHANGED_FILES" | grep -qE '^docs/'; then \
				echo "❌ Changes in src/tests require at least one updated file in docs/."; \
				exit 1; \
			fi; \
		fi; \
		echo "✅ Docs-coverage gate passed."; \
	fi

# Remove all external skills and reset native views to internal-only.
purge-external-skills:
	@$(SKILLS_SYNC) purge

# Show help information about available commands
help:
	@echo "🧰 ML Python Base Template - Available Commands:"
	@echo ""
	@echo "Development Setup:"
	@echo "  make init NAME=my_project Bootstrap a fresh clone as a new project (rename + env + gates)"
	@echo "  make install              Set up virtual environment and dependencies"
	@echo "  make setup-hooks          Set up git hooks (pre-commit + commit-msg authorship guard)"
	@echo "  make generate-requirements Generate requirements.txt from current environment"
	@echo ""
	@echo "Code Quality:"
	@echo "  make format               Automatically format code (ruff format + imports)"
	@echo "  make lint                 Full quality analysis (ruff + bandit)"
	@echo "  make lint-fast            Fast analysis with ruff only"
	@echo "  make fix                  Automatically fix issues (ruff check + format)"
	@echo "  make check                Read-only quality gate (CI-safe: format+lint+bandit+mypy+tests)"
	@echo "  make typecheck            Static type checking with mypy"
	@echo "  make ci                   Full read-only pipeline: check + check-sync + check-derived-projects + check-docs-coverage"
	@echo "  make check-derived-projects Template only: projects created from it start green"
	@echo "  make check-docs-coverage  Fail if src/tests changed without a docs/ update (vs origin/main)"
	@echo ""
	@echo "Testing:"
	@echo "  make test                 Run all tests with coverage (no format/fix; fails if a test fails)"
	@echo "  make test-unit            Run unit tests only (not marked integration)"
	@echo "  make test-integration     Run integration tests only (marked integration)"
	@echo ""
	@echo "OpenCode (self-hosted / cloud, via .env):"
	@echo "  make opencode            Launch opencode TUI with .env loaded"
	@echo "  make opencode-doctor     Check opencode install + local endpoints"
	@echo ""
	@echo "Claude Toolbelt:"
	@echo "  make toolbelt-doctor     Check MCP-adjacent CLIs and optional local services"
	@echo ""
	@echo "Release (template maintainers):"
	@echo "  make version             Show pyproject version, latest tag, pending release"
	@echo "  make new-version         Scaffold the bump (pyproject + CHANGELOG + uv.lock)"
	@echo "  make release-pr          Guarded: branch + commit bump + push + open the PR"
	@echo "  make publish-release     Guarded, on main: preflight -> confirm -> tag + Release"
	@echo ""
	@echo "Utilities:"
	@echo "  make help                Show this help message"
	@echo "  make template-remote-setup Add/update template upstream remote"
	@echo "  make template-sync-preview Fetch template and preview incoming commits"
	@echo "  make template-sync-merge Merge template branch into current branch"
	@echo "  make template-sync-rebase Rebase current branch onto template branch"
	@echo "  make setup-claude-skills Generate .claude/skills native symlinks from governed skills"
	@echo "  make setup-antigravity-skills Generate .agents/skills native mirror from governed skills"
	@echo "  make setup-opencode-skills Generate .opencode/skills native symlinks from governed skills"
	@echo "  make render-adapters     Regenerate the managed skill region in every adapter file"
	@echo "  make sync-skills         Sync external skills to .github/skills-external and refresh native adapters"
	@echo "  make check-sync          Fail if generated skill artifacts are stale (CI drift gate)"
	@echo "  make skill-level [SET=]  List harness levels / select one (minimal|full, ADR-0003)"
	@echo "  make render-catalog      Regenerate docs/generated/skills-catalog.md"
	@echo "  make route PROMPT=..     Route one request through the skills catalog"
	@echo "  make routing-eval        Deterministic skill-routing evals (tests/routing)"
	@echo "  make routing-eval-live   Opt-in live routing eval against a real model"
	@echo "  make purge-external-skills Purge all external skills and reset metadata"
	@echo "  make clean               Clean cache and generated files"
	@echo ""

# Clean generated files and cache
clean:
	@echo "🧹 Cleaning..."
	@rm -rf __pycache__ .pytest_cache htmlcov .coverage .mypy_cache .ruff_cache
	@rm -f security-report.json
	@find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	@find . -type f -name "*.pyc" -delete 2>/dev/null || true
	@echo "✅ Cleanup completed!"

# Set help as default goal
.DEFAULT_GOAL := help

# Declare phony targets
.PHONY: init install setup-hooks opencode opencode-doctor toolbelt-doctor clean help generate-requirements test test-unit test-integration format lint lint-fast fix fix-force check check-skill-tests check-derived-projects typecheck ci template-remote-setup template-sync-preview template-sync-merge template-sync-rebase setup-claude-skills setup-antigravity-skills setup-opencode-skills sync-agents render-adapters render-catalog route routing-eval routing-eval-live sync-skills check-sync check-docs-coverage purge-external-skills skill-level

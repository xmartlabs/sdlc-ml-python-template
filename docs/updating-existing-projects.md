# Updating an existing project to the latest template governance

Step-by-step, copy-paste guide to bring a project that was created from
`ml-python-base` (e.g. `eng_dacs`) up to date with the latest governance layer
(rules, skills, agents, adapters) — **without** disturbing your code, data, or `Makefile`.

It uses the **selective governance sync** (`scripts/template_sync.py`). Because older
projects don't have that script yet, the first time you pull it by hand; after that it's
one command.

> Replace `eng_dacs` / paths with your project. Requires Python 3.11+ and `uv`.

---

Releases are cut in the template by its maintainers; see
[`harness-release-lifecycle.md`](harness-release-lifecycle.md). A project adopts one by its
tag. Before starting, read the *Migration* section of that version in the template's
[`CHANGELOG.md`](https://github.com/xmartlabs/sdlc-ml-python-template/blob/main/CHANGELOG.md),
and of every version you skip.

---

## Part A — Update the project

Run these inside the project you want to update. The example adopts `v2.5.0`.

```bash
cd /path/to/eng_dacs
REF=v2.5.0

# 1. Clean tree + work on a branch (so you can review the diff before merging)
git status                      # must be clean; commit or stash first
git switch -c "chore/template-sync-$REF"

# 2. Make sure the 'template' remote points at ml-python-base (idempotent)
make template-remote-setup
# (or, if that target doesn't exist yet in this old project:)
# git remote add template git@github.com:xmartlabs/sdlc-ml-python-template.git

# 3. Take the sync script of the release. An existing project otherwise runs its own
#    older copy, and one created before the script existed has none.
git fetch template --tags
git checkout "$REF" -- scripts/template_sync.py

# 4. Preview, then run the selective governance sync (regenerates all tool adapters)
uv run python scripts/template_sync.py --ref "$REF" --preview
uv run python scripts/template_sync.py --ref "$REF" --tool all
#   Only one tool?  ... --tool opencode
```

The script pulls only the governance layer, re-applies **your** package name to the pulled
files, regenerates the adapters, and writes `.template-version`.

```bash
# 5. Review what changed: .github/**, adapters/templates/**, the generated adapters and
#    native views, docs/generated/, .template-version and scripts/template_sync.py
git status
git diff HEAD

# 6. Verify nothing drifted and gates pass
make check-sync
make check                      # 10 failures at the minimal level? See Part B, item 2

# 7. Commit + open a PR
git add -A
git commit -m "chore: sync template governance to $REF"
git push -u origin "chore/template-sync-$REF"
```

## Part B — Take what the sync leaves out

The sync never touches files the project owns or platform files. For `v2.5.0` that leaves
these, and only the ones that apply to you:

1. **`opencode.json`**: delete the `_comment` key under `provider.gateway.models`. OpenCode
   rejects it and does not start. `opencode debug config` shows whether the file loads.
2. **Inherited tests**: a project created at the `minimal` level by v2.4.0 fails 10 of
   them; one at `full` passes. The sync neither causes nor fixes that. Take the
   corrected tests and restore your package name in them:

   ```bash
   PKG=your_package                # the directory under src/
   git checkout "$REF" -- tests/skills_sync
   perl -pi -e "s/ml_python_base/$PKG/g" tests/skills_sync/*.py
   make format && make check
   ```

   This replaces your own edits to those files, if you made any.
3. **Project documents**: run the command in
   [`template-sync.md`](template-sync.md#adopt-the-project-documents) to add the missing
   ones, fill them in, and delete their `Status: TEMPLATE` line. Until then agents skip them.
4. **`LOCAL_AGENT.md`, `Makefile`, the rest of `scripts/` and `tests/`**: take them with
   `make template-sync-merge` in a separate reviewed PR. Not needed for the skills or the
   checkpoints to work.

---

## Notes & troubleshooting

- **What it touches:** `.github/skills/`, `.github/skills-external/`, `.github/agents/`,
  the `.github/*.md` governance docs, `adapters/templates/`. It does **not** touch `src/`,
  `tests/`, `data/`, `Makefile`, or `adapters/registry.toml`.
- **`adapters/registry.toml`:** left alone on purpose. If the new template version added a
  tool, compare manually: `git diff vX.Y.Z -- adapters/registry.toml`.
- **Local governance customizations:** if your project edited a governance file, the sync
  overwrites it and you'll see it in `git diff HEAD` — reconcile by hand before committing.
- **Engine too old:** the selective sync does NOT update the `skills_sync` engine
  (`src/<pkg>/skills_sync/`). If regeneration errors on new template features, do a one-time
  full sync instead: `make template-sync-merge` (resolve conflicts keeping your package name),
  then resume selective syncs.
- **Pin vs latest:** prefer `--ref vX.Y.Z` for reproducibility; `make template-sync` with no
  REF takes the latest `v*` tag.

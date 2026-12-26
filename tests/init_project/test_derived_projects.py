"""A project created from this template starts green and can adopt a later release.

`make init` keeps `tests/`, so a test that assumes this repository's name, its `full`
catalog or its line lengths is red in every new project while the template's own gate
stays green. These tests create real projects from the working tree and run the
inherited suite inside them, one per harness level.

`make ci` runs them through `make check-derived-projects`; a plain `pytest` leaves them
out (see `addopts`). They need the pristine template: in a project that already ran
`make init` there is nothing to create one from, so the fixture skips there.
"""

from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[2]
TEMPLATE_PACKAGE = "ml_python_base"
# Long on purpose: a longer name than the template's also moves line breaks.
PROJECT = "warehouse_demand_forecasting_service"
LEVELS = (
    "full",
    *tomllib.loads(
        (REPO_ROOT / ".github/harness-levels.toml").read_text(encoding="utf-8")
    )["level"],
)
ADAPTERS = (
    "CLAUDE.md",
    "AGENTS.md",
    "OPENCODE.md",
    ".agents/rules/GEMINI.md",
    ".github/copilot-instructions.md",
)

pytestmark = [pytest.mark.integration, pytest.mark.derived_projects]


def _run(root: Path, *cmd: str, check: bool = True) -> subprocess.CompletedProcess[str]:
    env = {k: v for k, v in os.environ.items() if not k.startswith(("COV_", "GIT_"))}
    env["PYTHONPATH"] = str(root / "src")
    env.pop("PYTEST_ADDOPTS", None)
    result = subprocess.run(
        cmd, cwd=root, env=env, capture_output=True, text=True, check=False
    )
    if check:
        assert result.returncode == 0, f"{cmd}\n{result.stdout}\n{result.stderr}"
    return result


def _python(root: Path, *args: str, check: bool = True):
    return _run(root, sys.executable, *args, check=check)


def _commit(root: Path, message: str) -> None:
    _run(root, "git", "add", "-A")
    _run(
        root,
        *("git", "-c", "user.name=t", "-c", "user.email=t@t"),
        *("-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null"),
        *("commit", "-q", "-m", message),
    )


@pytest.fixture
def template(tmp_path: Path) -> Path:
    """This working tree, uncommitted changes included, as a fresh clone."""
    if not (REPO_ROOT / "src" / TEMPLATE_PACKAGE).is_dir():
        pytest.skip("already an initialized project: only the template creates others")
    root = tmp_path / "template"
    listed = _run(
        REPO_ROOT, "git", "ls-files", "-z", "-co", "--exclude-standard"
    ).stdout.split("\0")
    for rel in filter(None, listed):
        source = REPO_ROOT / rel
        if source.is_symlink() or source.is_file():
            (root / rel).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, root / rel, follow_symlinks=False)
    _run(root, "git", "init", "-q", "-b", "main")
    _commit(root, "template")
    return root


def _create_project(template: Path, level: str) -> Path:
    """The offline steps of `make init`: rename, format, sync."""
    root = template.parent / f"project-{level}"
    _run(template, "git", "clone", "-q", str(template), str(root))
    _python(root, "scripts/init_project.py", "--name", PROJECT, "--level", level)
    _python(root, "-m", "ruff", "format", "src", "tests", "scripts")
    _python(
        root, "-m", "ruff", "check", "--select", "I", "--fix", "src", "tests", "scripts"
    )
    _python(root, "-m", f"{PROJECT}.skills_sync", "sync")
    _commit(root, "init")
    return root


def _assert_inherited_suite_passes(root: Path) -> None:
    suite = _python(
        root, "-m", "pytest", "-q", "-p", "no:cacheprovider", "tests", check=False
    )
    assert suite.returncode == 0, suite.stdout[-4000:]


@pytest.mark.parametrize("level", LEVELS)
def test_a_new_project_passes_its_inherited_checks(template: Path, level: str) -> None:
    root = _create_project(template, level)

    # The template's package is importable here through the editable install, so a
    # leftover import would not fail on its own.
    leftovers = [
        str(path.relative_to(root))
        for base in ("src", "tests")
        for path in (root / base).rglob("*.py")
        if TEMPLATE_PACKAGE in path.read_text(encoding="utf-8")
        and "tests/init_project/" not in path.as_posix()
    ]
    assert leftovers == []

    _python(root, "-m", "ruff", "format", "--check", "src", "tests", "scripts")
    _python(root, "-m", "ruff", "check", "src", "tests", "scripts")
    _python(root, "-m", f"{PROJECT}.skills_sync", "check")
    _assert_inherited_suite_passes(root)


def test_an_older_project_adopts_the_checkpoints_and_keeps_its_own_files(
    template: Path,
) -> None:
    project = _create_project(template, "minimal")

    # Make the project older than the release: its templates lack the opening block.
    block = project / "adapters/templates/_skills_block.j2"
    text = block.read_text(encoding="utf-8")
    start, end = text.index("**Every change"), text.index("{{ intro }}")
    block.write_text(text[:start] + text[end:], encoding="utf-8")
    for name in ("DESIGN", "SECURITY", "VERIFICATION", "functional-verification"):
        (project / f"docs/{name}.md").unlink()

    # Customize it the supported ways.
    own = {
        "docs/PRODUCT.md": "# Product\n\nA pallet is never split between trucks.\n",
        ".github/skills/house_rules.md": (
            "---\nname: house_rules\ndescription: House rules.\n---\n\n# House rules\n"
        ),
        "harness.toml": '[skills]\nlevel = "minimal"\ninclude = ["house_rules"]\n',
    }
    for rel, content in own.items():
        (project / rel).write_text(content, encoding="utf-8")
    registry = project / "adapters/registry.toml"
    registry.write_text(
        registry.read_text(encoding="utf-8").replace(
            "routing_rules = [", 'routing_rules = [\n    "Our own routing rule.",'
        ),
        encoding="utf-8",
    )
    claude = project / "CLAUDE.md"
    claude.write_text(
        claude.read_text(encoding="utf-8") + "\nOur own closing note.\n",
        encoding="utf-8",
    )
    _python(project, "-m", f"{PROJECT}.skills_sync", "sync")
    _commit(project, "our own project")
    own["adapters/registry.toml"] = registry.read_text(encoding="utf-8")
    before = claude.read_text(encoding="utf-8").split("BEGIN GENERATED SKILLS")[1]
    assert "Working loop checkpoints" not in before and "data/raw/" not in before

    _run(template, "git", "tag", "v99.0.0")
    _run(project, "git", "remote", "add", "template", str(template))
    sync = ("scripts/template_sync.py", "--ref", "v99.0.0")

    preview = _python(project, *sync, "--preview").stdout
    assert "adapters/templates/_skills_block.j2" in preview
    assert _run(project, "git", "status", "--porcelain").stdout == ""

    _python(project, *sync)
    for adapter in ADAPTERS:
        content = (project / adapter).read_text(encoding="utf-8")
        region = content.split("BEGIN GENERATED SKILLS")[1]
        invariants, checkpoints = region.split("**Working loop checkpoints**")
        assert "data/raw/" in invariants and "hypothesis" in invariants, adapter
        assert "docs/VERIFICATION.md" in checkpoints, adapter
        assert "Our own routing rule." in content, adapter
    assert "Our own closing note." in claude.read_text(encoding="utf-8")
    assert (project / ".claude/skills/house_rules/SKILL.md").exists()
    for rel, content in own.items():
        assert (project / rel).read_text(encoding="utf-8") == content, rel
    assert not (project / "docs/VERIFICATION.md").exists(), "documents are opt-in"

    # A second run changes nothing, even on a later day.
    version = project / ".template-version"
    version.write_text(
        re.sub(r"date: .*", "date: 2020-01-01", version.read_text(encoding="utf-8")),
        encoding="utf-8",
    )
    _commit(project, "adopt v99.0.0")
    _python(project, *sync)
    assert _run(project, "git", "status", "--porcelain").stdout == ""

    # Its own skill and its missing documents are supported, so the suite stays green.
    _assert_inherited_suite_passes(project)

    # The documented command for the project documents fills the gaps only.
    guide = (REPO_ROOT / "docs/template-sync.md").read_text(encoding="utf-8")
    section = guide.split("### Adopt the project documents")[1]
    snippet = re.search(r"```bash\n(.*?)```", section, re.DOTALL)
    assert snippet
    command = re.sub(r"REF=\S+", "REF=v99.0.0", snippet.group(1))
    _run(project, "sh", "-ec", command)
    assert (project / "docs/VERIFICATION.md").is_file()
    assert (project / "docs/PRODUCT.md").read_text(encoding="utf-8") == own[
        "docs/PRODUCT.md"
    ]

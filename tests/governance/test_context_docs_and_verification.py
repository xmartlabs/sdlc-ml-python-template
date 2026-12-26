"""Guard the on-demand project docs and the completion-report contract (ADR-0005).

Projects created from this template inherit these tests, so a project that fills
in, grows or deletes an optional document must stay green: size limits apply only
while a document still carries the ``Status: TEMPLATE`` marker.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

import pytest

from ml_python_base.skills_sync.config import load_registry

REPO_ROOT = Path(__file__).resolve().parents[2]
REGISTRY = load_registry(REPO_ROOT / "adapters/registry.toml")

ROUTED_DOCS = ("docs/PRODUCT.md", "docs/DESIGN.md", "docs/SECURITY.md")
OPTIONAL_DOCS = (*ROUTED_DOCS, "docs/VERIFICATION.md")
TEMPLATE_MARKER = "Status: TEMPLATE"
MAX_TEMPLATE_BYTES = 2500

SKILL = REPO_ROOT / ".github/skills/verify_changes.md"
GUIDE = REPO_ROOT / "docs/functional-verification.md"
STATUSES = {"PASS", "FAIL", "NOT_RUN", "BLOCKED", "NOT_APPLICABLE"}
REPORT_ANSWERS = (
    "Implementation status",
    "Technical quality gates",
    "Functional verification",
    "Overall verdict",
)
CHECKPOINTS_TITLE = "**Working loop checkpoints**"
# Invariant rules plus checkpoints: loaded in every session by every tool.
MAX_CHECKPOINTS_BYTES = 1000
# What each invariant has to say, in whatever words: every pattern must match one line.
INVARIANTS = {
    "raw data is immutable": (r"immutable", r"never overwrite", r"data/raw/"),
    "bug-fix discipline": (
        r"\bbug",
        r"reproduce",
        r"hypothesis",
        r"before (editing|the first edit)",
        r"\.github/standards\.md",
    ),
}
# Words that let an agent decide that a rule does not apply to its change.
EXEMPTIONS = r"\bskip|\bunless\b|\bexcept|trivial|\btypo|refactor|observe|optional"


def generated_region(text: str) -> str:
    match = re.search(
        r"<!-- BEGIN GENERATED SKILLS.*?-->(.*?)<!-- END GENERATED SKILLS -->",
        text,
        re.DOTALL,
    )
    assert match, "adapter file has no generated skills region"
    return match.group(1)


def expected_verdict(statuses: list[str]) -> str:
    """The verdict rule stated in verify_changes, over required checks."""
    for status in ("FAIL", "BLOCKED", "NOT_RUN"):
        if status in statuses:
            return status
    return "PASS"


def opening_block(text: str) -> tuple[str, str]:
    """What opens an adapter's region: (invariant rules, contextual checkpoints)."""
    region = generated_region(text).strip()
    block = region.split("**Start here")[0].rsplit("\n\n", 2)[0]
    assert block.count(CHECKPOINTS_TITLE) == 1, "one checkpoints block, before skills"
    invariants, contextual = block.split(CHECKPOINTS_TITLE)
    return invariants, CHECKPOINTS_TITLE + contextual


@pytest.mark.parametrize("tool", REGISTRY.tools, ids=lambda t: t.id)
def test_adapters_open_with_rules_that_apply_to_every_change(tool) -> None:
    """The agent decides what is trivial, so these rules must not depend on it."""
    text = (REPO_ROOT / tool.adapter_file).read_text(encoding="utf-8")
    invariants, contextual = opening_block(text)
    title, *rules = [line for line in invariants.splitlines() if line.strip()]
    assert re.search(r"\bevery change\b", title, re.IGNORECASE), title
    for name, patterns in INVARIANTS.items():
        assert any(
            all(re.search(p, rule, re.IGNORECASE) for p in patterns) for rule in rules
        ), f"{tool.adapter_file} lacks the invariant: {name}"
    assert not re.search(EXEMPTIONS, invariants, re.IGNORECASE), invariants
    assert re.search(EXEMPTIONS, contextual, re.IGNORECASE), "checkpoints stay optional"
    size = len((invariants + contextual).encode("utf-8"))
    assert size <= MAX_CHECKPOINTS_BYTES, f"{tool.adapter_file}: {size} bytes"


def test_the_invariants_restate_rules_that_governance_still_has() -> None:
    """The short form points at the canonical rule; it must not outlive it."""
    boundaries = (REPO_ROOT / ".github/domain-boundaries.md").read_text("utf-8")
    assert re.search(r"never overwrite raw data", boundaries, re.IGNORECASE)
    standards = (REPO_ROOT / ".github/standards.md").read_text(encoding="utf-8")
    discipline = standards.split("### Bug-Fix Discipline")[1].split("\n#")[0]
    assert "**Reproduce**" in discipline and "**Hypothesize**" in discipline


def test_claude_does_not_call_a_fix_tiny_because_it_is_short() -> None:
    text = (REPO_ROOT / "CLAUDE.md").read_text(encoding="utf-8")
    section = re.search(r"#### Tiny changes\n+(For [^.:]*)", text)
    if section is None:
        pytest.skip("the project rewrote its own playbook")
    assert not re.search(r"\bone-line\b|\bfix(es)?\b", section[1]), section[1]


@pytest.mark.parametrize("tool", REGISTRY.tools, ids=lambda t: t.id)
def test_adapters_route_the_project_documents_and_load_none(tool) -> None:
    text = (REPO_ROOT / tool.adapter_file).read_text(encoding="utf-8")
    _, block = opening_block(text)
    ground, verify = block.split("2. **Verify")
    for doc in ROUTED_DOCS:
        assert f"→ `{doc}`" in ground, f"{tool.adapter_file} does not route {doc}"
    assert "Open `docs/VERIFICATION.md`" in verify
    assert TEMPLATE_MARKER in block, "agents must know when to skip a document"
    for doc in OPTIONAL_DOCS:
        # `@path` is an eager import in Claude Code and Antigravity.
        assert f"@{doc}" not in text, f"{tool.adapter_file} loads {doc} eagerly"


def test_the_opening_block_travels_with_a_governance_sync() -> None:
    """It lives in a governance path, so an existing project receives it."""
    source = "adapters/templates/_skills_block.j2"
    template = (REPO_ROOT / source).read_text(encoding="utf-8")
    assert CHECKPOINTS_TITLE in template
    assert "data/raw/" in template.split(CHECKPOINTS_TITLE)[0]
    paths = REGISTRY.template_sync.governance_paths
    assert any(source.startswith(f"{path}/") for path in paths)


def test_template_sync_never_overwrites_project_owned_docs() -> None:
    for doc in OPTIONAL_DOCS:
        for path in REGISTRY.template_sync.governance_paths:
            assert doc != path and not doc.startswith(f"{path}/"), (
                f"governance path '{path}' would overwrite {doc}"
            )


@pytest.mark.parametrize("doc", OPTIONAL_DOCS)
def test_unfilled_templates_stay_small(doc: str) -> None:
    path = REPO_ROOT / doc
    if not path.is_file():
        pytest.skip(f"{doc} is optional and absent")
    text = path.read_text(encoding="utf-8")
    if TEMPLATE_MARKER not in text:
        pytest.skip(f"{doc} is filled in; its size is the project's choice")
    assert TEMPLATE_MARKER in "\n".join(text.splitlines()[:5]), (
        "keep the marker at the top so an agent can stop reading there"
    )
    assert len(text.encode("utf-8")) <= MAX_TEMPLATE_BYTES


def test_verify_changes_defines_the_completion_report() -> None:
    text = SKILL.read_text(encoding="utf-8")
    for status in STATUSES:
        assert f"`{status}`" in text, f"verify_changes does not define {status}"
    for answer in REPORT_ANSWERS:
        assert f"- **{answer}** — " in text, f"completion report lacks '{answer}'"


def test_verify_changes_opens_with_the_rules_a_partial_read_must_catch() -> None:
    """An agent may read only the first lines, or grep the numbered ones."""
    _, frontmatter, body = SKILL.read_text(encoding="utf-8").split("---\n", 2)
    assert "docs/VERIFICATION.md" in frontmatter
    first, second = [line for line in body.splitlines()[:6] if re.match(r"\d\. ", line)]
    assert "`docs/VERIFICATION.md`" in first
    assert "`BLOCKED`" in second and "`NOT_RUN`" in second


def test_structured_evidence_example_follows_the_contract() -> None:
    if not GUIDE.is_file():
        pytest.skip("the guide is optional and absent")
    blocks = re.findall(
        r"```json\n(.*?)```", GUIDE.read_text(encoding="utf-8"), re.DOTALL
    )
    reports = [json.loads(block) for block in blocks]
    assert reports, "the guide must show one structured report"
    for report in reports:
        assert report["schema"] == "verification-report/v1"
        assert set(report) == {
            "schema",
            "objective",
            "changes",
            "checks",
            "functional",
            "risks",
            "verdict",
        }
        entries = report["checks"] + report["functional"]
        for entry in entries:
            assert set(entry) == {"name", "command", "status", "evidence"}
            assert entry["status"] in STATUSES
        assert report["verdict"] == expected_verdict([e["status"] for e in entries])

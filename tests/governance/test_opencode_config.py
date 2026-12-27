"""``opencode.json`` must match the schema OpenCode enforces, or it does not start.

OpenCode validates the file before anything else and stops on an unknown key or a
wrong type, so a comment smuggled in as a key breaks every project made from this
template. The key sets below come from https://opencode.ai/config.json (read on
2026-12-24), where each of these objects declares ``additionalProperties: false``.
Extend a set only after finding the key there. `make opencode-doctor` checks the same
file with the installed CLI.
"""

from __future__ import annotations

import copy
import json
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[2]
CONFIG = REPO_ROOT / "opencode.json"
SAMPLE = {
    "agent": {"build": {"temperature": 0.2}},
    "provider": {"sample": {"models": {"some-model": {"name": "Sample"}}}},
}

TOP_LEVEL_KEYS = frozenset(
    [
        "$schema",
        "agent",
        "agents",
        "attachment",
        "automations",
        "autoshare",
        "autoupdate",
        "command",
        "commands",
        "compaction",
        "default_agent",
        "disabled_providers",
        "enabled_providers",
        "enterprise",
        "experimental",
        "formatter",
        "identities",
        "instructions",
        "layout",
        "logLevel",
        "lsp",
        "mcp",
        "media",
        "mode",
        "model",
        "permission",
        "permissions",
        "plugin",
        "plugins",
        "policies",
        "provider",
        "providers",
        "reference",
        "references",
        "server",
        "share",
        "shell",
        "skills",
        "small_model",
        "snapshot",
        "snapshots",
        "subagent_depth",
        "timezone",
        "tool_output",
        "tools",
        "update",
        "username",
        "warming",
        "watcher",
        "websearch",
        "worktree",
    ]
)
PROVIDER_KEYS = frozenset(
    ["api", "blacklist", "env", "id", "models", "name", "npm", "options", "whitelist"]
)
MODEL_KEYS = frozenset(
    [
        "attachment",
        "cost",
        "experimental",
        "family",
        "headers",
        "id",
        "interleaved",
        "limit",
        "modalities",
        "name",
        "options",
        "provider",
        "reasoning",
        "release_date",
        "status",
        "temperature",
        "tool_call",
        "variants",
    ]
)


def _check_object(where: str, value: object, known: frozenset[str]) -> list[str]:
    if not isinstance(value, dict):
        return [f"{where}: expected an object, got {type(value).__name__}"]
    return [f"{where}.{key}: unknown key" for key in value if key not in known]


def schema_errors(config: dict) -> list[str]:
    """Every place where ``config`` breaks the closed objects of the schema."""
    errors = _check_object("config", config, TOP_LEVEL_KEYS)
    for name, provider in config.get("provider", {}).items():
        where = f"provider.{name}"
        errors += _check_object(where, provider, PROVIDER_KEYS)
        if isinstance(provider, dict):
            for model, entry in provider.get("models", {}).items():
                errors += _check_object(f"{where}.models.{model}", entry, MODEL_KEYS)
    for name, agent in config.get("agent", {}).items():
        if not isinstance(agent, dict):
            errors.append(f"agent.{name}: expected an object")
    return errors


def test_shipped_config_matches_the_schema() -> None:
    if not CONFIG.is_file():
        pytest.skip("this project does not configure OpenCode")
    assert schema_errors(json.loads(CONFIG.read_text(encoding="utf-8"))) == []


@pytest.mark.parametrize(
    ("path", "value"),
    [
        (("_comment",), "a note"),
        (("provider", "sample", "_comment"), "a note"),
        (("provider", "sample", "models", "_comment"), ["a", "note"]),
        (("provider", "sample", "models", "some-model", "_comment"), "a note"),
        (("agent", "_comment"), "a note"),
    ],
    ids=lambda v: ".".join(v) if isinstance(v, tuple) else "",
)
def test_a_comment_key_is_rejected_at_every_level(path, value) -> None:
    config = copy.deepcopy(SAMPLE)
    assert schema_errors(config) == []
    target = config
    for key in path[:-1]:
        target = target[key]
    target[path[-1]] = value
    assert len(schema_errors(config)) == 1

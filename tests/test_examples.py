"""Smoke tests for the standalone examples: every one renders offscreen."""

from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
EXAMPLES = [
    "hello",
    "todo",
    "settings",
    "notes",
    "dashboard",
    "assistant",
    "mail",
    "music",
    "tracker",
    "finance",
    "caffeine",
    "backdrop",
    "titlebar",
    "components",
]


@pytest.mark.parametrize("name", EXAMPLES)
def test_example_renders_offscreen(name: str, tmp_path: Path) -> None:
    path = tmp_path / f"{name}.png"
    script = ROOT / "examples" / f"{name}.py"
    if name == "components":
        args = [str(path), "--dark"]
    else:
        args = ["--shot", str(path)]
    result = subprocess.run(
        [sys.executable, str(script), *args],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    assert result.returncode == 0, result.stderr or result.stdout
    assert "DrawData" in result.stdout
    assert path.stat().st_size > 1000


@pytest.mark.parametrize("name", EXAMPLES)
def test_example_runs_as_a_single_file(name: str, tmp_path: Path) -> None:
    script = tmp_path / "alone" / f"{name}.py"
    script.parent.mkdir()
    shutil.copy2(ROOT / "examples" / f"{name}.py", script)

    result = subprocess.run(
        [sys.executable, "-I", str(script), "--help"],
        cwd=tmp_path,
        capture_output=True,
        text=True,
    )
    assert result.returncode == 0, result.stderr or result.stdout

"""The generated layer stays in sync with CUI's headers."""

from __future__ import annotations

import ast
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def test_generated_files_are_up_to_date():
    result = subprocess.run(
        [sys.executable, str(ROOT / "tools" / "gen_cui.py"), "--check"],
        capture_output=True,
        text=True,
        cwd=ROOT,
    )
    assert result.returncode == 0, result.stderr or result.stdout


def test_coverage_report_exists():
    report = (ROOT / "src" / "cui" / "_gen" / "COVERAGE.md").read_text(encoding="utf-8")
    assert "callable CUI functions" in report
    assert "## Not wrapped yet" in report


def test_wrapped_api_is_importable_and_documented():
    import cui._api as api

    functions = [name for name in dir(api) if not name.startswith("_")]
    assert len(functions) > 300
    for name in ("button", "switch", "input", "select", "tabs", "heading", "text"):
        assert hasattr(api, name), name


def test_package_version_tracks_the_vendored_cui_release():
    import cui

    header = (ROOT / "CUI" / "include" / "cui" / "cui.h").read_text(encoding="utf-8")
    match = re.search(r'^#define CUI_VERSION_STRING "([0-9.]+)"', header, re.M)
    assert match is not None
    vendored = match.group(1)
    project = (ROOT / "pyproject.toml").read_text(encoding="utf-8")
    version = re.search(r'^version = "([^"]+)"', project, re.M).group(1)
    assert cui.CUI_VERSION == vendored
    assert cui.__version__ == version
    assert version.startswith(vendored + ".")


def test_every_generated_wrapper_is_unique_and_importable():
    """A legacy C function and its _ex form must not overwrite each other."""
    from cui import _api

    stub = (ROOT / "src" / "cui" / "_api.pyi").read_text(encoding="utf-8")
    functions = [
        node.name for node in ast.parse(stub).body if isinstance(node, ast.FunctionDef)
    ]
    assert len(functions) == len(set(functions)), "duplicate generated wrapper name"
    for name in functions:
        assert callable(getattr(_api, name)), name


def test_handwritten_coverage_claims_exist_in_the_core():
    report = (ROOT / "src" / "cui" / "_gen" / "COVERAGE.md").read_text(encoding="utf-8")
    core = (ROOT / "src" / "cui" / "_cui.pyx").read_text(encoding="utf-8")
    claimed = re.findall(r"^\| `(cui_\w+)` \| wrapped by hand", report, re.M)
    assert claimed
    missing = [name for name in claimed if name not in core]
    assert not missing, missing

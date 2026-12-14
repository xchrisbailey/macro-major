"""Mechanical guardrails for Macro Major: Bedrock colour tokens, safety, SwiftPM pins, strings."""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

COLOR_NAMES = (
    r"(?:red|blue|green|orange|yellow|pink|purple|white|black|gray|grey|brown|cyan|indigo|mint|teal)"
)
COLOR_PATTERN = re.compile(
    r"\bColor\((?:red|hue|white|\.sRGB|\.displayP3|\"|#)"
    rf"|\b(?:Color|UIColor|NSColor)\.(?:{COLOR_NAMES}|system[A-Z]\w*)\b"
    rf"|\.(?:foregroundStyle|foregroundColor|tint|background|fill|stroke)\(\.{COLOR_NAMES}\b"
    r"|\bPalette\."
)
PALETTE_ALLOWED = (
    "MacroMajor/Dashboard/",
    "MacroMajor/Weight/WeightChart.swift",
)
TRY_BANG_PATTERN = re.compile(r"\btry!")
KIT_RESOLVED = "MacroMajorKit/Package.resolved"
APP_RESOLVED = "MacroMajor.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
XCSTRINGS_PATH = "MacroMajor/Localizable.xcstrings"


def repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def check_colors(path: str, text: str) -> list[str]:
    if not path.startswith("MacroMajor/") or not path.endswith(".swift"):
        return []
    errors: list[str] = []
    allows_palette = path.startswith(PALETTE_ALLOWED)
    for number, line in enumerate(text.splitlines(), 1):
        match = COLOR_PATTERN.search(line)
        if not match:
            continue
        if match.group(0) == "Palette." and allows_palette:
            continue
        errors.append(f"{path}:{number}: raw colour or disallowed Palette ramp; use Bedrock Colors.*")
    return errors


def check_safety(path: str, text: str) -> list[str]:
    is_app_source = path.startswith("MacroMajor/") and not path.startswith("MacroMajor/Previews/")
    is_kit_source = path.startswith("MacroMajorKit/Sources/")
    if not (is_app_source or is_kit_source) or not path.endswith(".swift"):
        return []
    return [
        f"{path}:{number}: avoid `try!` in production code"
        for number, line in enumerate(text.splitlines(), 1)
        if TRY_BANG_PATTERN.search(line)
    ]


def check_strings(path: str, text: str) -> list[str]:
    if path != XCSTRINGS_PATH:
        return []
    try:
        data = json.loads(text)
    except json.JSONDecodeError as exc:
        return [f"{path}: invalid JSON ({exc})"]
    if not isinstance(data, dict) or not isinstance(data.get("strings"), dict):
        return [f"{path}: expected object with top-level 'strings' map"]
    return []


def check_package_pins(root: Path, staged_texts: dict[str, str] | None = None) -> list[str]:
    def read_resolved(rel: str) -> dict | None:
        if staged_texts is not None and rel in staged_texts:
            raw = staged_texts[rel]
        else:
            p = root / rel
            if not p.is_file():
                return None
            raw = p.read_text(encoding="utf-8")
        try:
            return json.loads(raw)
        except json.JSONDecodeError:
            return {}

    kit_data = read_resolved(KIT_RESOLVED)
    app_data = read_resolved(APP_RESOLVED)
    if kit_data is None or app_data is None:
        return []

    def pins(data: dict) -> dict[str, dict]:
        return {
            pin["identity"]: pin.get("state", {})
            for pin in data.get("pins", [])
            if isinstance(pin, dict) and "identity" in pin
        }

    kit_pins = pins(kit_data)
    app_pins = pins(app_data)
    errors: list[str] = []
    if "bedrock" in kit_pins:
        errors.append(
            f"{KIT_RESOLVED}: contains `bedrock` pin (keep MacroMajorKit out of Xcode as a folder reference)"
        )
    for identity, state in sorted(kit_pins.items()):
        app_state = app_pins.get(identity)
        if app_state is None:
            errors.append(f"{APP_RESOLVED}: missing pin for {identity}")
        elif app_state.get("revision") != state.get("revision"):
            errors.append(
                f"{APP_RESOLVED}: {identity} revision {app_state.get('revision')} != {KIT_RESOLVED} ({state.get('revision')})"
            )
    return errors


def git_staged_files(root: Path) -> dict[str, str]:
    names = subprocess.check_output(
        ["git", "-C", str(root), "diff", "--cached", "--name-only", "--diff-filter=ACMR"],
        text=True,
    ).splitlines()
    files: dict[str, str] = {}
    for rel in names:
        if not (rel.endswith(".swift") or rel in {KIT_RESOLVED, APP_RESOLVED, XCSTRINGS_PATH}):
            continue
        files[rel] = subprocess.check_output(
            ["git", "-C", str(root), "show", f":{rel}"],
            text=True,
        )
    return files


def run_lint(root: Path, staged: bool = False) -> list[str]:
    errors: list[str] = []
    if staged:
        files = git_staged_files(root)
        for rel, text in sorted(files.items()):
            errors.extend(check_colors(rel, text))
            errors.extend(check_safety(rel, text))
            errors.extend(check_strings(rel, text))
        errors.extend(check_package_pins(root, files))
        return errors

    for folder in ("MacroMajor", "MacroMajorKit/Sources"):
        base = root / folder
        if not base.exists():
            continue
        for path in sorted(base.rglob("*.swift")):
            rel = str(path.relative_to(root))
            text = path.read_text(encoding="utf-8")
            errors.extend(check_colors(rel, text))
            errors.extend(check_safety(rel, text))
    xcstrings = root / XCSTRINGS_PATH
    if xcstrings.is_file():
        errors.extend(check_strings(XCSTRINGS_PATH, xcstrings.read_text(encoding="utf-8")))
    errors.extend(check_package_pins(root))
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--staged", action="store_true", help="Inspect staged Git index entries only")
    args = parser.parse_args()
    errors = run_lint(repo_root(), staged=args.staged)
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print("lint: ok")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

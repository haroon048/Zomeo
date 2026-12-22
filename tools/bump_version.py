#!/usr/bin/env python3
"""Bump the Mini Voice Party version for a Firebase App Distribution release.

Every run increases BOTH the visible version (patch by default) and the
Android build number, keeps lib/core/app_version.dart in sync with
pubspec.yaml, prepends an entry to RELEASE_NOTES.md and writes the
latest notes to distribution/release-notes.txt for the Firebase CLI.

Usage:
  python tools/bump_version.py --notes "Fixed voice, new theme"
  python tools/bump_version.py --minor --notes "New games"
  python tools/bump_version.py --major --notes "Big update"
"""
import argparse
import re
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--minor", action="store_true", help="bump minor, reset patch")
    group.add_argument("--major", action="store_true", help="bump major, reset minor/patch")
    parser.add_argument("--notes", default="", help="release notes for this build")
    args = parser.parse_args()

    pubspec = ROOT / "pubspec.yaml"
    text = pubspec.read_text(encoding="utf-8")
    match = re.search(r"^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$", text, re.M)
    if not match:
        print("Could not find 'version: x.y.z+build' in pubspec.yaml", file=sys.stderr)
        return 1
    major, minor, patch, build = (int(v) for v in match.groups())
    if args.major:
        major, minor, patch = major + 1, 0, 0
    elif args.minor:
        minor, patch = minor + 1, 0
    else:
        patch += 1
    build += 1
    name = f"{major}.{minor}.{patch}"
    pubspec.write_text(
        text[: match.start()] + f"version: {name}+{build}" + text[match.end():],
        encoding="utf-8",
    )

    version_file = ROOT / "lib" / "core" / "app_version.dart"
    version_text = version_file.read_text(encoding="utf-8")
    version_text = re.sub(r"static const String name = '[^']*';",
                          f"static const String name = '{name}';", version_text)
    version_text = re.sub(r"static const int build = \d+;",
                          f"static const int build = {build};", version_text)
    version_file.write_text(version_text, encoding="utf-8")

    notes = args.notes.strip() or "Bug fixes and improvements."
    entry = f"## Version {name} ({build}) - {date.today().isoformat()}\n\n{notes}\n"
    notes_file = ROOT / "RELEASE_NOTES.md"
    old = notes_file.read_text(encoding="utf-8") if notes_file.exists() else "# Mini Voice Party release notes\n"
    header = "# Mini Voice Party release notes\n"
    body = old[len(header):].lstrip("\n") if old.startswith(header) else old
    notes_file.write_text(f"{header}\n{entry}\n{body}", encoding="utf-8")

    latest = ROOT / "distribution" / "release-notes.txt"
    latest.parent.mkdir(exist_ok=True)
    latest.write_text(f"Mini Voice Party {name} ({build})\n\n{notes}\n", encoding="utf-8")
    print(f"{name}+{build}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

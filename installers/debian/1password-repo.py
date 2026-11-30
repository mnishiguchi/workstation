#!/usr/bin/env python3
"""Inspect the two 1Password-owned APT source files, without changing them."""
import re
import sys
from pathlib import Path

URI = "https://downloads.1password.com/linux/debian/amd64"
KEY = "/usr/share/keyrings/1password-archive-keyring.gpg"
EXPECTED = {
    "types": "deb", "uris": URI, "suites": "stable", "components": "main",
    "architectures": "amd64", "signed-by": KEY,
}


def read(path):
    return path.read_text() if path.exists() else ""


def legacy_count(path):
    count = 0
    for line in read(path).splitlines():
        active = line.split("#", 1)[0].strip()
        if not active:
            continue
        match = re.fullmatch(r"deb\s+\[([^]]+)\]\s+(\S+)\s+stable\s+main", active)
        if not match or match[2] != URI or sorted(match[1].split()) != ["arch=amd64", f"signed-by={KEY}"]:
            raise ValueError("unexpected active legacy entry")
        count += 1
    return count


def deb822_count(path):
    count = 0
    fields = {}

    def finish():
        if not fields:
            return 0
        if fields.get("enabled", "yes").lower() == "no":
            return 0
        if fields.get("enabled", "yes").lower() != "yes":
            raise ValueError("unexpected Enabled value")
        active = {k: " ".join(v.split()) for k, v in fields.items() if k != "enabled"}
        if active != EXPECTED:
            raise ValueError("unexpected active Deb822 stanza")
        return 1

    last = None
    for line in [*read(path).splitlines(), ""]:
        if line.lstrip().startswith("#"):
            continue
        if not line.strip():
            count += finish()
            fields = {}
            last = None
        elif line[0].isspace():
            if last is None:
                raise ValueError("unexpected continuation")
            fields[last] += " " + line.strip()
        else:
            key, sep, value = line.partition(":")
            key = key.lower()
            if not sep or not key or key in fields:
                raise ValueError("malformed Deb822 stanza")
            fields[key] = value.strip()
            last = key
    return count


def status(legacy, sources):
    try:
        old, new = legacy_count(legacy), deb822_count(sources)
    except (OSError, UnicodeError, ValueError) as exc:
        print(f"1Password APT source inspection: {exc}", file=sys.stderr)
        return "conflict"
    if old > 1 or new > 1:
        return "conflict"
    if old and new:
        return "duplicate"
    if new:
        return "deb822"
    if old:
        return "legacy"
    return "missing"


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Usage: 1password-repo.py LEGACY_LIST DEB822_SOURCES")
    print(status(Path(sys.argv[1]), Path(sys.argv[2])))

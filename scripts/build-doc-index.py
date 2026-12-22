#!/usr/bin/env python3
"""Regenerate the three navigation lists in the project library."""
import argparse
from pathlib import Path
import re
import sys


START = "<!-- BEGIN INDEX -->"
END = "<!-- END INDEX -->"
ANCHOR = re.compile(r'<a id="([a-z][a-z0-9-]*)"></a>')
HEADING = re.compile(r"(#{2,3}) (.+)")
CAPTION = re.compile(r"\*\*(Figure|Table) ([1-9][0-9]*) — (.+)\*\*")


def build_index(document):
    if document.count(START) != 1 or document.count(END) != 1:
        raise ValueError("Expected one pair of index markers")
    before, _, remainder = document.partition(START)
    _, marker, after = remainder.partition(END)
    if not marker:
        raise ValueError("Index markers are out of order")

    lists = {"Contents": [], "List of figures": [], "List of tables": []}
    anchors = set()
    caption_ids = set()
    pending_anchor = None
    fence = None
    for raw in (before + after).splitlines():
        line = raw.strip()
        fenced = re.match(r"^(`{3,}|~{3,})(.*)$", line)
        if fence:
            if fenced and fenced[1][0] == fence[0] and len(fenced[1]) >= len(fence) and not fenced[2].strip():
                fence = None
            continue
        if fenced:
            fence = fenced[1]
            pending_anchor = None
            continue
        if match := ANCHOR.fullmatch(line):
            pending_anchor = match[1]
            if pending_anchor in anchors:
                raise ValueError(f"Duplicate anchor: {pending_anchor}")
            anchors.add(pending_anchor)
        elif match := HEADING.fullmatch(line):
            if not pending_anchor:
                raise ValueError(f"Missing anchor for {line}")
            indent = "  " if len(match[1]) == 3 else ""
            lists["Contents"].append(f"{indent}- [{match[2]}](#{pending_anchor})")
            pending_anchor = None
        elif match := CAPTION.fullmatch(line):
            kind, number, title = match.groups()
            if not pending_anchor or (kind, number) in caption_ids:
                raise ValueError(f"Missing anchor or duplicate caption: {line}")
            caption_ids.add((kind, number))
            group = "List of figures" if kind == "Figure" else "List of tables"
            lists[group].append(f"- [{kind} {number} — {title}](#{pending_anchor})")
            pending_anchor = None
        elif line:
            pending_anchor = None
    if fence:
        raise ValueError("Unclosed fenced block")
    sections = [f"**{name}**\n\n" + ("\n".join(entries) or "None recorded.")
                for name, entries in lists.items()]
    return before + START + "\n\n" + "\n\n".join(sections) + "\n\n" + END + after


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("path", nargs="?", type=Path,
                        default=Path(__file__).resolve().parents[1] / "docs/mcoreai-gcp-engine.md")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    try:
        original = args.path.read_text(encoding="utf-8")
        updated = build_index(original)
        if updated != original:
            if args.check:
                sys.exit("Documentation index is stale. Run the builder.")
            args.path.write_text(updated, encoding="utf-8")
    except (OSError, ValueError) as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()

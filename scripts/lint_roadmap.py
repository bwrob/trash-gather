#!/usr/bin/env python3
"""Check roadmap schemas, local links, and the derived index and diagram."""

import re
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit

from generate_roadmap_dag import synchronize
from roadmap_model import ROOT, load_milestones, without_fences

LINK = re.compile(r"\[[^\]\n]+\]\((<[^>\n]+>|(?:[^()\s]|\([^()\n]*\))+)\)")


def local_links(content: str) -> set[str]:
    """Return local Markdown link paths, including links labeled with inline code."""
    prose = without_fences(content)
    prose = re.sub(r"`+[^`\n]+`+", "code", prose)
    paths: set[str] = set()
    for target in LINK.findall(prose):
        link = urlsplit(target.strip("<>"))
        if not (link.scheme or link.netloc) and link.path:
            paths.add(unquote(link.path))
    return paths


def lint(root: Path) -> list[str]:
    """Check milestone sources, their rendered views, and links without editing files."""
    roadmap = root / "roadmap/README.md"
    readme = root / "README.md"
    milestones = load_milestones(roadmap.parent)
    original = roadmap.read_text(encoding="utf-8")
    errors = []
    if synchronize(original, milestones) != original:
        errors.append(f"{roadmap}: derived fields or edges are stale. Run 'just update-dag'.")
    root_links = local_links(readme.read_text(encoding="utf-8"))
    if not any((root / link).resolve() == roadmap.resolve() for link in root_links):
        errors.append(f"{readme}: missing link to roadmap/README.md")
    for path in (readme, roadmap, *(milestone.path for milestone in milestones.values())):
        for link in sorted(local_links(path.read_text(encoding="utf-8"))):
            if not (path.parent / link).exists():
                errors.append(f"{path}: broken local link ({link})")
    return errors


def main() -> int:
    """Report validation failures in a form suitable for local and CI checks."""
    try:
        errors = lint(ROOT)
    except (OSError, ValueError) as exc:
        errors = [str(exc)]
    for error in errors:
        print(f"ERROR: {error}", file=sys.stderr)
    if not errors:
        print("Roadmap schema, prerequisite order, diagram, index, and local links are valid.")
    return int(bool(errors))


if __name__ == "__main__":
    raise SystemExit(main())

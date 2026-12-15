#!/usr/bin/env python3
"""Synchronize derived roadmap fields and Mermaid dependency edges."""

import re
import sys

from roadmap_model import (
    ID,
    ROOT,
    STATUS_DISPLAY,
    Milestone,
    load_milestones,
    prerequisite_graph,
    reduced_edges,
)

MERMAID = re.compile(r"^```mermaid\n(.*?)^```$", re.M | re.S)
EDGE_START = "  %% ROADMAP_EDGES_START\n"
EDGE_END = "  %% ROADMAP_EDGES_END\n"
NODE = re.compile(rf'^(?P<label> +m_(?P<key>{ID})\["[^\n]*?"\]:::)\w+$', re.M)
ROW = re.compile(
    rf"^1\. \*\*\[[^\n]+\]\([^\n]+\)\*\*\n\n"
    rf" +\- \*\*ID:\*\* `(?P<key>{ID})`\n(?: +\- \*\*[^\n]+\n)*",
    re.M,
)


def format_index_entry(milestone: Milestone) -> str:
    """Render the Markdown fields beneath an existing tier heading."""
    status = STATUS_DISPLAY[milestone.status][0]
    prerequisites = ", ".join(f"[`{name[:7]}`]({name})" for name in milestone.prerequisites)
    return (
        f"1. **[{milestone.title}]({milestone.path.name})**\n\n"
        f"   - **ID:** `{milestone.key}`\n"
        f"   - **Status:** {status}\n"
        f"   - **Difficulty:** {milestone.difficulty} / 5\n"
        f"   - **Prerequisites:** {prerequisites or 'None'}\n"
        f"   - **Focus:** {milestone.focus}\n"
    )


def tiers_in(content: str, heading: str, entry: re.Pattern[str], label: str) -> dict[str, int]:
    """Resolve each entry's manually chosen tier and reject duplicate placement."""
    tier = None
    tiers: dict[str, int] = {}
    markers = re.compile(rf"{heading}|{entry.pattern}", re.M)
    for match in markers.finditer(content):
        if match["tier"] is not None:
            next_tier = int(match["tier"])
            if next_tier not in range(6) or (tier is not None and next_tier <= tier):
                raise ValueError(f"{label}: tiers must appear once each in increasing order")
            tier = next_tier
            continue
        key = match["key"]
        if tier is None or key in tiers:
            raise ValueError(f"{label}: duplicate entry or missing tier for {key}")
        tiers[key] = tier
    return tiers


def validate_placement(
    milestones: dict[str, Milestone],
    graph: dict[str, tuple[str, ...]],
    index_tiers: dict[str, int],
    node_tiers: dict[str, int],
) -> None:
    """Require matching placements, calibrated tiers, and prerequisite-first reading order."""
    for label, entries in (("index", index_tiers), ("diagram", node_tiers)):
        missing = sorted(milestones.keys() - entries.keys())
        unknown = sorted(entries.keys() - milestones.keys())
        if missing or unknown:
            raise ValueError(
                f"{label}: milestone IDs differ (missing={missing}, unknown={unknown})"
            )
    for key, tier in index_tiers.items():
        milestone = milestones[key]
        if node_tiers[key] != tier:
            raise ValueError(
                f"{key}: index tier {tier} differs from diagram tier {node_tiers[key]}"
            )
        expected = 0 if tier == 0 and milestone.status == "Completed" else milestone.difficulty
        if tier != expected:
            raise ValueError(f"{key}: expected tier {expected}, found tier {tier}")
    seen: set[str] = set()
    for key in index_tiers:
        if missing_dependencies := set(graph[key]) - seen:
            raise ValueError(
                f"index: place {key} after its prerequisites {sorted(missing_dependencies)}"
            )
        seen.add(key)


def render_edges(mermaid: str, edges: list[tuple[str, str]]) -> str:
    """Replace the marked edge block while preserving the surrounding layout."""
    if mermaid.count(EDGE_START) != 1 or mermaid.count(EDGE_END) != 1:
        raise ValueError("diagram: expected one marked prerequisite edge block")
    start, _, after = mermaid.partition(EDGE_START)
    _, end, suffix = after.partition(EDGE_END)
    if not end:
        raise ValueError("diagram: prerequisite edge markers are out of order")
    unmanaged = NODE.sub("", start + suffix)
    if re.search(r"^ *m_\w+\s+[-<.]", unmanaged, re.M):
        raise ValueError("diagram: milestone edges must be inside the generated block")
    return (
        start + EDGE_START + "".join(f"  m_{a} --> m_{b}\n" for a, b in edges) + EDGE_END + suffix
    )


def synchronize(content: str, milestones: dict[str, Milestone]) -> str:
    """Produce the canonical index and diagram while respecting manual tier placement."""
    graph = prerequisite_graph(milestones)
    edges = reduced_edges(graph)
    diagrams = [
        match
        for match in MERMAID.finditer(content)
        if EDGE_START in match[1] or EDGE_END in match[1]
    ]
    if len(diagrams) != 1:
        raise ValueError("expected one Mermaid diagram with a marked prerequisite edge block")
    diagram = diagrams[0]
    mermaid = diagram[1]
    index = content[diagram.end() :]
    nodes = tiers_in(mermaid, r"^  subgraph Tier(?P<tier>\d+) \[", NODE, "diagram")
    rows = tiers_in(index, r"^### Tier (?P<tier>\d+):", ROW, "index")
    if len(re.findall(r"^ +m_\w+\[", mermaid, re.M)) != len(nodes):
        raise ValueError("diagram: invalid milestone node; use m_<hash> with a status class")
    validate_placement(milestones, graph, rows, nodes)
    mermaid = NODE.sub(
        lambda match: match["label"] + STATUS_DISPLAY[milestones[match["key"]].status][1], mermaid
    )
    return (
        content[: diagram.start(1)]
        + render_edges(mermaid, edges)
        + content[diagram.end(1) : diagram.end()]
        + ROW.sub(lambda match: format_index_entry(milestones[match["key"]]), index)
    )


def main() -> int:
    """Update the roadmap after all sources and placements pass validation."""
    path = ROOT / "roadmap/README.md"
    try:
        original = path.read_text(encoding="utf-8")
        updated = synchronize(original, load_milestones(path.parent))
        if updated != original:
            path.write_text(updated, encoding="utf-8")
    except (OSError, ValueError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1
    print(
        "Roadmap already synchronized."
        if updated == original
        else "Synchronized roadmap index and diagram."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

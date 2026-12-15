"""Parse milestone files and validate their prerequisite graph."""

import hashlib
import re
from collections import defaultdict
from dataclasses import dataclass
from graphlib import TopologicalSorter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SLUG = r"[a-z0-9]+(?:_[a-z0-9]+)*"
ID = r"[a-f0-9]{7}"
FILENAME = re.compile(rf"({ID})_({SLUG})\.md")
STATUS_DISPLAY = {
    "Planned": ("📋 Planned", "planned"),
    "In Progress": ("⏳ In Progress", "inProgress"),
    "Completed": ("✅ Completed", "completed"),
}
SECTIONS = (
    "## 1. Objective & Technical Scope",
    "## 2. Architectural Design & Invariants",
    "## 3. Systems Concepts & Guiding Questions",
    "## 4. Implementation Steps & Touchpoints",
    "## 5. Verification & Acceptance Criteria",
    "## 6. Recommended Reading & External References",
)
TITLE = re.compile(r"# Milestone: (.+)")
PREREQUISITE = re.compile(rf"\[[^\]\n]+\]\((?P<file>{ID}_{SLUG}\.md)\)")


def milestone_id(slug: str) -> str:
    """Return the stable ID used in filenames and the roadmap."""
    return hashlib.sha256(slug.encode()).hexdigest()[:7]


def without_fences(content: str) -> str:
    """Remove fenced examples before inspecting headings or Markdown links."""
    return re.sub(r"^\s*(`{3,}|~{3,})[^\n]*\n.*?^\s*\1[ \t]*$", "", content, flags=re.M | re.S)


@dataclass(frozen=True)
class Milestone:
    """The fields owned by a single milestone writeup."""

    key: str
    path: Path
    title: str
    status: str
    difficulty: int
    focus: str
    prerequisites: tuple[str, ...]


def parse_prerequisites(value: str, path: Path) -> tuple[str, ...]:
    """Read exact prerequisite filenames and reject malformed or duplicate links."""
    if value == "None":
        return ()
    links = re.split(r",\s+(?=\[)", value)
    files = []
    for link in links:
        match = PREREQUISITE.fullmatch(link)
        if not match:
            raise ValueError(
                f"{path}: prerequisites must be 'None' or comma-separated milestone links"
            )
        files.append(match["file"])
    if len(files) != len(set(files)):
        raise ValueError(f"{path}: duplicate prerequisite")
    return tuple(files)


def load_milestone(path: Path) -> Milestone:
    """Load a single milestone file."""
    return parse_milestone(path, path.read_text(encoding="utf-8"))


def parse_milestone(path: Path, content: str) -> Milestone:
    """Validate the schema and parse the header used by both roadmap commands."""
    filename = FILENAME.fullmatch(path.name)
    if not filename or filename[1] != milestone_id(filename[2]):
        raise ValueError(f"{path}: expected a snake_case filename with its matching milestone hash")
    lines = without_fences(content).splitlines()
    title = TITLE.fullmatch(lines[0]) if lines else None
    if not title:
        raise ValueError(f"{path}: missing '# Milestone: <title>' heading")
    sections = tuple(line for line in lines if line.startswith("## "))
    if sections != SECTIONS:
        raise ValueError(f"{path}: expected the six roadmap sections in order")

    required = ("ID", "Status", "Difficulty", "Focus", "Prerequisites")
    header = lines[: lines.index(SECTIONS[0])]
    fields: dict[str, str] = {}
    for name in required:
        pattern = re.compile(rf"\*\*{name}:\*\*\s+(.+)")
        matches = [
            match[1].removesuffix("\\").strip()
            for line in header
            if (match := pattern.fullmatch(line))
        ]
        if len(matches) != 1 or not matches[0]:
            raise ValueError(f"{path}: expected exactly one nonempty '{name}' field")
        fields[name] = matches[0]

    key = filename[1]
    difficulty = re.fullmatch(r"([1-5]) / 5", fields["Difficulty"])
    if fields["ID"] != f"`{key}`" or not difficulty or fields["Status"] not in STATUS_DISPLAY:
        raise ValueError(f"{path}: invalid ID, difficulty or status in milestone header")
    return Milestone(
        key,
        path,
        title[1],
        fields["Status"],
        int(difficulty[1]),
        fields["Focus"],
        parse_prerequisites(fields["Prerequisites"], path),
    )


def load_milestones(directory: Path) -> dict[str, Milestone]:
    """Load every writeup and reject duplicate milestone IDs."""
    milestones: dict[str, Milestone] = {}
    for path in sorted(directory.glob("*.md")):
        if path.name == "README.md":
            continue
        milestone = load_milestone(path)
        if milestone.key in milestones:
            raise ValueError(f"{path}: duplicate milestone ID {milestone.key}")
        milestones[milestone.key] = milestone
    if not milestones:
        raise ValueError(f"{directory}: no milestone files found")
    return milestones


def prerequisite_graph(milestones: dict[str, Milestone]) -> dict[str, tuple[str, ...]]:
    """Resolve exact filename links and check readiness of active milestones."""
    by_filename = {entry.path.name: entry for entry in milestones.values()}
    graph: dict[str, tuple[str, ...]] = {}
    for key, milestone in milestones.items():
        dependencies = []
        for filename in milestone.prerequisites:
            dependency = by_filename.get(filename)
            if dependency is None:
                raise ValueError(f"{milestone.path}: unknown prerequisite {filename}")
            if milestone.status != "Planned" and dependency.status != "Completed":
                raise ValueError(f"{milestone.path}: prerequisite {filename} must be completed")
            dependencies.append(dependency.key)
        graph[key] = tuple(dependencies)
    return graph


def reduced_edges(graph: dict[str, tuple[str, ...]]) -> list[tuple[str, str]]:
    """Return prerequisite edges without redundant paths, rejecting cycles."""
    ordered = tuple(TopologicalSorter(graph).static_order())
    children: dict[str, set[str]] = defaultdict(set)
    for key, prerequisites in graph.items():
        for prerequisite in prerequisites:
            children[prerequisite].add(key)
    descendants: dict[str, set[str]] = {}
    for key in reversed(ordered):
        descendants[key] = children[key].union(*(descendants[child] for child in children[key]))
    return sorted(
        (key, child)
        for key in graph
        for child in children[key]
        if not any(child in descendants[other] for other in children[key] - {child})
    )

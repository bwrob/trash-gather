"""Exercise roadmap maintenance against small, isolated fixtures."""

import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import override
from unittest.mock import patch

import new_milestone
from generate_roadmap_dag import EDGE_END, EDGE_START, NODE, format_index_entry, synchronize
from lint_roadmap import lint
from roadmap_model import ROOT, SECTIONS, Milestone, load_milestones, milestone_id
from typer.testing import CliRunner


class RoadmapTests(unittest.TestCase):
    """Check that stale views can be repaired and invalid planning state fails closed."""

    @override
    def setUp(self) -> None:
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.roadmap = self.root / "roadmap"
        self.roadmap.mkdir()
        (self.root / "README.md").write_text("[Roadmap](roadmap/README.md)\n")

    def write_milestone(
        self, slug: str, *, status: str = "Planned", prerequisites: str = "None"
    ) -> Path:
        """Write the minimal milestone schema to a temporary roadmap."""
        key = milestone_id(slug)
        path = self.roadmap / f"{key}_{slug}.md"
        path.write_text(
            f"# Milestone: {slug}\n\n**ID:** `{key}`\\\n**Status:** {status}\\\n"
            f"**Difficulty:** 1 / 5\\\n**Focus:** Learn {slug}\\\n"
            f"**Prerequisites:** {prerequisites}\n\n" + "\n\n".join(SECTIONS) + "\n",
            encoding="utf-8",
        )
        return path

    def write_index(self, milestones: list[Milestone]) -> Path:
        """Create a hand-placed index and diagram with an empty edge block."""
        path = self.roadmap / "README.md"
        nodes = "".join(f'    m_{entry.key}["{entry.title}"]:::planned\n' for entry in milestones)
        rows = "\n".join(map(format_index_entry, milestones))
        path.write_text(
            '```mermaid\nflowchart TD\n  subgraph Tier1 ["Intro"]\n'
            + nodes
            + "  end\n"
            + EDGE_START
            + EDGE_END
            + "```\n\n### Tier 1: Intro\n\n"
            + rows,
            encoding="utf-8",
        )
        return path

    def test_synchronize_repairs_derived_fields_and_reduces_edges(self) -> None:
        a = self.write_milestone("start", status="Completed")
        b = self.write_milestone("middle", prerequisites=f"[Start]({a.name})")
        c = self.write_milestone("end", prerequisites=f"[Start]({a.name}), [Middle]({b.name})")
        milestones = load_milestones(self.roadmap)
        keys = [path.name[:7] for path in (a, b, c)]
        path = self.write_index([milestones[key] for key in keys])
        drift = path.read_text().replace("Learn middle", "Stale focus").replace("1 / 5", "2 / 5")
        path.write_text(drift)
        self.assertIn("stale", lint(self.root)[0])
        self.assertEqual(path.read_text(), drift)
        rendered = synchronize(drift, milestones)
        self.assertIn(f'm_{keys[0]}["start"]:::completed', rendered)
        self.assertIn(f"m_{keys[0]} --> m_{keys[1]}", rendered)
        self.assertIn(f"m_{keys[1]} --> m_{keys[2]}", rendered)
        self.assertNotIn(f"m_{keys[0]} --> m_{keys[2]}", rendered)
        self.assertEqual(synchronize(rendered, milestones), rendered)
        path.write_text(rendered)
        self.assertEqual(lint(self.root), [])

    def test_rejects_bad_order_tiers_and_missing_nodes(self) -> None:
        a = self.write_milestone("start")
        b = self.write_milestone("end", prerequisites=f"[Start]({a.name})")
        milestones = load_milestones(self.roadmap)
        first, second = (milestones[path.name[:7]] for path in (a, b))
        out_of_order = self.write_index([second, first]).read_text()
        with self.assertRaisesRegex(ValueError, "after its prerequisites"):
            synchronize(out_of_order, milestones)
        content = self.write_index([first, second]).read_text()
        with self.assertRaisesRegex(ValueError, "differs from diagram tier"):
            synchronize(content.replace("subgraph Tier1", "subgraph Tier2"), milestones)
        with self.assertRaisesRegex(ValueError, "diagram: milestone IDs differ"):
            synchronize(NODE.sub("", content, count=1), milestones)
        with self.assertRaisesRegex(ValueError, "marked prerequisite edge block"):
            synchronize(content.replace(EDGE_START, ""), milestones)
        with self.assertRaisesRegex(ValueError, "inside the generated block"):
            stray = f"  m_{first.key} -.-> m_{second.key}\n"
            synchronize(content.replace(EDGE_END, EDGE_END + stray), milestones)

    def test_rejects_invalid_dependencies_cycles_and_status(self) -> None:
        a = self.write_milestone("start")
        b = self.write_milestone("end", status="In Progress", prerequisites=f"[Start]({a.name})")
        with self.assertRaisesRegex(ValueError, "must be completed"):
            synchronize("", load_milestones(self.roadmap))
        self.write_milestone("end", prerequisites=f"[Start]({a.name[:7]}_other.md)")
        with self.assertRaisesRegex(ValueError, "unknown prerequisite"):
            synchronize("", load_milestones(self.roadmap))
        self.write_milestone("end", prerequisites=f"[Start]({a.name})")
        self.write_milestone("start", prerequisites=f"[End]({b.name})")
        with self.assertRaisesRegex(ValueError, "cycle"):
            synchronize("", load_milestones(self.roadmap))
        self.write_milestone("start", prerequisites="[malformed](not-a-milestone.md)")
        with self.assertRaisesRegex(ValueError, "comma-separated milestone links"):
            load_milestones(self.roadmap)

    def test_checks_local_links_and_exact_metadata(self) -> None:
        path = self.write_milestone("start")
        self.write_index(list(load_milestones(self.roadmap).values()))
        with path.open("a", encoding="utf-8") as file:
            file.write("\n[`missing`](missing.md)\n")
        self.assertIn("broken local link (missing.md)", lint(self.root)[0])
        path.write_text(path.read_text().replace("**Difficulty:** 1 / 5", "**Difficulty:** 1 / 5?"))
        with self.assertRaisesRegex(ValueError, "difficulty"):
            load_milestones(self.roadmap)

    def test_scaffold_matches_parser_and_synchronizer(self) -> None:
        relative = Path(".agents/skills/roadmap-milestone/resources/template.md")
        target = self.root / relative
        target.parent.mkdir(parents=True)
        target.write_bytes((ROOT / relative).read_bytes())
        runner = CliRunner()
        title = 'A "quoted" milestone'
        with patch.object(new_milestone, "ROOT", self.root):
            args = ["--difficulty", "1", "--", "new_example", title]
            result = runner.invoke(new_milestone.app, args)
            self.assertEqual(result.exit_code, 0, result.output)
            self.assertNotEqual(runner.invoke(new_milestone.app, args).exit_code, 0)
            self.assertNotEqual(runner.invoke(new_milestone.app, ["Invalid Slug"]).exit_code, 0)
        milestones = load_milestones(self.roadmap)
        entry = next(iter(milestones.values()))
        self.assertEqual(entry.title, title)
        self.assertEqual(entry.status, "Planned")
        self.assertIn(format_index_entry(entry), result.output)
        node = next(line.strip() for line in result.output.splitlines() if line.startswith("  m_"))
        content = NODE.sub(f"    {node}", self.write_index([entry]).read_text())
        self.assertEqual(synchronize(content, milestones), content)

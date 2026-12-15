#!/usr/bin/env python3
"""Scaffold a milestone and print its placements for the roadmap README."""

import html
import re
from typing import Annotated

import typer
from generate_roadmap_dag import format_index_entry
from roadmap_model import ROOT, SLUG, milestone_id, parse_milestone

app = typer.Typer(add_completion=False)


@app.command()
def main(
    slug: Annotated[str, typer.Argument(help="Lowercase snake_case milestone slug.")],
    title: Annotated[
        str, typer.Argument(help="Single-line title; defaults to title-cased slug.")
    ] = "",
    difficulty: Annotated[int, typer.Option("--difficulty", "-d", min=1, max=5)] = 3,
) -> None:
    """Create a planned milestone writeup without changing roadmap placement."""
    if not re.fullmatch(SLUG, slug):
        raise typer.BadParameter(
            "Use lowercase snake_case with letters and digits.", param_hint="slug"
        )
    title = title.strip() or slug.replace("_", " ").title()
    if len(title.splitlines()) != 1:
        raise typer.BadParameter("Use a single-line title.", param_hint="title")

    key = milestone_id(slug)
    directory = ROOT / "roadmap"
    path = directory / f"{key}_{slug}.md"
    template = ROOT / ".agents/skills/roadmap-milestone/resources/template.md"
    try:
        if duplicate := next(directory.glob(f"{key}_*.md"), None):
            raise ValueError(f"Milestone ID {key} already belongs to {duplicate.name}")
        content = template.read_text(encoding="utf-8")
        values = {"<hash_id>": key, "<Milestone Title>": title, "<1-5>": str(difficulty)}
        content = re.sub("|".join(map(re.escape, values)), lambda match: values[match[0]], content)
        milestone = parse_milestone(path, content)
        with path.open("x", encoding="utf-8") as file:
            file.write(content)
    except (OSError, ValueError) as exc:
        typer.echo(f"ERROR: {exc}", err=True)
        raise typer.Exit(1) from exc

    typer.echo(f"Created {path.relative_to(ROOT)}. Fill in the focus, prerequisites, and sections.")
    typer.echo(f"Place this node in Mermaid Tier {difficulty}:")
    typer.echo(f'  m_{key}["{html.escape(title)}"]:::planned')
    typer.echo(f"\nPlace this entry in Tier {difficulty} after its prerequisites:")
    typer.echo(format_index_entry(milestone))
    typer.echo("Run 'just update-dag' and 'just lint-roadmap'.")


if __name__ == "__main__":
    app()

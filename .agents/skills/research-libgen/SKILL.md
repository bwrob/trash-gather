---
name: research-libgen
description: >-
  Search and download educational engineering books and papers from Library Genesis using
  libgen-api-enhanced, save copies to resources/, and maintain BibTeX bibliography entries in
  resources/references.bib. Activate ONLY when introducing a new book or paper not already
  present in resources/references.bib.
---

# Libgen Resource Skill (`research-libgen`)

This skill defines the process and tooling for searching, downloading, and indexing educational engineering literature from Library Genesis into the project's tracked `resources/` directory.

______

## 🎯 Core Objectives & Operational Boundaries

1. **Missing-Book Acquisition Only**: Check [`resources/references.bib`](../../../resources/references.bib) first. Only query Library Genesis when introducing a new textbook or paper that is **not** already tracked in `resources/`. Never re-query LibGen for already-tracked references.
2. **Tracked Repository Storage**: Downloaded artifacts and bibliography files are placed in `resources/` (which is **never gitignored**).
3. **Persistent Bibliography**: Every retrieved or cited resource must have an authoritative BibTeX entry maintained in [`resources/references.bib`](../../../resources/references.bib).
4. **Resilient Failure Handling**: Network interruptions or mirror rate-limits must never halt workflow progress. If an automated download stream times out, record the BibTeX citation and primary mirror URL cleanly into `resources/references.bib`.

______

## 🔄 Standard Workflow

```mermaid
flowchart TD
  W1["1. Identify Cited Book in Lesson/Roadmap"] --> W2["2. Search Mirror via libgen_fetch.py"]
  W2 --> W3{"Matches Found?"}
  W3 -- Yes --> W4["3. Download Preferred Format to resources/"]
  W3 -- No --> W5["Record BibTeX Citation Manually"]
  W4 --> W6["4. Append Entry to resources/references.bib"]
  W5 --> W6
  W6 --> W7["5. Link Resource in Lesson/Roadmap Writeup"]
```

### Step 1: Search for Literature

To inspect candidates without downloading:

```bash
just libgen-search "<Title or Author>"
```

### Step 2: Download & Register into Bibliography

To fetch the book, save it to `resources/`, and register its BibTeX entry:

```bash
just libgen-download "<Title or Keywords>"
```

- Target file is saved strictly as `resources/<author_surname>_<year>_<short_title_slug>.<ext>` (e.g. `seacord_2020_effective_c.pdf`).
- Formatted `@book{...}` entry is appended to [`resources/references.bib`](../../../resources/references.bib) with matching key `<author_surname><year><short_title>` (e.g. `seacord2020effective`).

### Step 3: Index into Local Literature RAG & Validate Parity

Once downloaded and recorded in `references.bib`, index the new book into the offline LanceDB vector database and verify resource consistency:

```bash
just rag-index <author_surname>
just lint-resources
```

The new volume is now immediately searchable by AI agents via the `search_literature` MCP tool or command line (`just rag-search`).

______

## 📝 External Templates & Reference Manuals

- **BibTeX Schema Template**: [resources/bibtex_template.bib](./resources/bibtex_template.bib)
- **Mirror Architecture & Troubleshooting Manual**: [references/manual.md](./references/manual.md)
- **CLI Tool Source**: [scripts/libgen_fetch.py](./scripts/libgen_fetch.py)

______

## 📋 Quality Invariants

- [ ] `resources/` and all files inside it must remain strictly tracked by git (never gitignored).
- [ ] Every downloaded or cited resource has a corresponding entry in `resources/references.bib`.
- [ ] Script adheres strictly to `scripts/AGENTS.md` (built with `typer`, no `argparse`).
- [ ] All code conforms to `ruff`, `pyrefly`, and formatting standards (`just check`).

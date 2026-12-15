---
name: learn-extract-lesson
description: >-
  Provides a structured rubric and workflow for documenting and synthesizing educational
  engineering lessons in lessons/ (e.g. lessons/01_*.md) upon milestone completion, major
  refactors, or subtle bug resolutions. Use whenever creating, updating, or reviewing lessons.
---

# Educational Lesson Extraction Skill (`learn-extract-lesson`)

This skill defines the process, structure, and quality standards for extracting and maintaining **educational engineering lessons** in the `lessons/` directory.

In this project, capturing deep systems understanding is just as important as writing the code. Every milestone branch, Merge Request (MR), or significant debugging breakthrough must leave behind a durable, structured record of **transferable engineering principles**.

______

## 🎯 Extraction Triggers

Activate this skill and create/update a lesson when:

1. **Milestone / MR Finalization**: Preparing to open, merge, or conclude a pull request or milestone branch.
1. **Subtle Bug Diagnosis**: Resolving tricky runtime failures (e.g., ASan `heap-use-after-free`, double frees, uncollected cyclic leaks).
1. **Architectural Pivots**: Transitioning runtime paradigms (e.g., pure Mark-and-Sweep $\rightarrow$ Hybrid Reference Counting, explicit VM arguments $\rightarrow$ global singleton).
1. **Systems & OS Discoveries**: Uncovering C compiler quirks, POSIX collisions, or tooling breakthroughs.

______

## 🧭 Guiding Philosophy: Transferable Wisdom Over Codebase Trivia

A lesson must **not** read like an ephemeral commit message or a blow-by-blow narrative of line edits. Instead:

- **Focus on Universal Principles**: Frame every problem around transferable computer science concepts, data-structure and algorithmic invariants (time/space bounds, amortized vs. worst-case trade-offs, loop invariants), systems programming patterns, memory management trade-offs, and compiler/OS invariants.
- **Audience**: Write the lesson so that a systems engineer building an allocator, VM, or garbage collector in C, Rust, or Zig would find immediate, durable value in reading it.
- **Mental Models**: Clearly state the broken invariant and the architectural mental model that resolved it. Anchor principles with concrete examples without getting lost in trivialities.

______

## 📁 File Naming & Indexing

- **Path Pattern**: `lessons/NN_<topic_slug>.md`
  - Zero-padded two-digit sequence number: `01`, `02`, `03`, etc.
  - Descriptive lowercase slug: `01_mark_and_sweep_basics.md`, `02_hybrid_gc_and_desneking.md`.
- **Index Maintenance**:
  - Every new lesson must be added to the index table in `lessons/README.md` with:
    - Sequence number (`**03**`)
    - Markdown link to the file
    - Key concepts explored

______

## 📝 Lesson Structure & Template

Every lesson must follow the 6-section schema defined in [resources/template.md](./resources/template.md).

Start with what the developer noticed, expected, or revised. If they have already explained it during debugging or review, carry that explanation into the lesson with its supporting observation. Otherwise, offer a brief reflection before drafting and let them skip. If they skip, summarize the evidence and attribute only observations or reasoning they actually shared.

Include one small transfer case where the reader can apply the invariant to a different input or failure point. Give the reader an opportunity to predict the result before presenting the explanation.

______

## 🔍 Literature RAG Workflow

When synthesizing a lesson, grounding engineering concepts in canonical systems textbooks is strictly required:

1. **Find and verify passages**:
   - Follow the [literature lookup workflow](../../../resources/README.md#verify-citations-without-mcp) to confirm each citation against MCP page tools or the tracked PDF or EPUB. Use the milestone's reading list as a starting point when the index is unavailable.
2. **Discover Tracked Literature Dynamically**:
   - Query `list_literature_books` (MCP) or run `just rag-stats` to check indexing. Consult [`resources/references.bib`](../../../resources/references.bib) for bibliographic metadata.
3. **Mandatory Citations in Section 6**:
   - Every lesson must link directly to the tracked edition in `../resources/` and identify the chapter and section. Include the page range for editions with stable pagination.

______

## ✅ Quality Rubric

Before finalizing a lesson, verify that it meets these standards:

- [ ] **Transferable, Not Localized**: Focuses on durable systems engineering principles (e.g., decoupling payload release from reference clearing, POSIX Darwin namespace collisions, unsigned loop underflow) rather than superficial code changes.
- [ ] **Defines the Invariants**: Clearly identifies what invariants broke and what invariants restored correctness.
- [ ] **Diagnostic Fidelity**: Quotes real sanitizer errors or test failures that guided the investigation.
- [ ] **Explains the "Why"**: Compares architectural alternatives and explains the performance/safety trade-offs. When a CPython counterpart exists, contrasts the textbook/runtime implementation against CPython's production design (verified via `just cpython-search` / `just cpython-view`).
- [ ] **Relevant machine model**: Explains the state transition or machine behavior that mattered. Label the target for measured layouts, and distinguish observed effects from assumptions.
- [ ] **Literature grounding**: Section 6 contains verified links to `resources/` with exact chapters and page ranges where the edition has stable pagination.
- [ ] **New External References**: If introducing a new textbook or paper not currently in `resources/references.bib`, fetch it via [`research-libgen`](../research-libgen/SKILL.md) (`just libgen-download "<Title>"`), verify `resources/references.bib`, and index it via `just rag-index`.
- [ ] **Formatting**: Markdown is clean and formatted compliant with prek checks (`just check`).

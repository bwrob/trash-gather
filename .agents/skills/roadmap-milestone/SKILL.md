---
name: roadmap-milestone
description: >-
  Provides a standardized workflow and uniform schema for defining, structuring, and maintaining
  project roadmap milestones in roadmap/ (e.g. roadmap/NN_*.md). Use whenever planning new architectural
  milestones, decomposing complex features into sequential steps, or updating roadmap status.
---

# Roadmap Milestone Planning Skill (`roadmap-milestone`)

This skill defines the process, structure, and quality standards for creating, updating, and maintaining **project roadmap milestones** in the `roadmap/` directory.

In this learning project, complex systems engineering challenges (like moving to variable-sized objects, generational collection, or Python-style tuples) must be decomposed into small, incremental, verifiable milestones. Every milestone must be self-contained, testable, and preserve a passing test suite at every step.

______

## 🎯 Milestone Creation Triggers

Activate this skill and create or update roadmap milestones when:

1. **Decomposing Major Features**: Breaking down high-level architectural goals into incremental stepping stones.
1. **Planning Architectural Refactors**: Structuring breaking changes into non-breaking, intermediate phases.
1. **Milestone Progression**: Marking completed milestones, refining upcoming steps based on lessons learned, or adjusting future milestones.

______

## 🧭 Guiding Philosophy: Single Tiered DAG & Incrementalism

1. **Single Tiered DAG Mandate**: The roadmap must **never** be fragmented into separate, parallel, or isolated "tracks". It is strictly maintained as **one single unified Directed Acyclic Graph (DAG)** organized into **sequential, difficulty-calibrated Tiers** (e.g., Tier 0: Foundation, Tier 1: Core Ergonomics (Diff 1), Tier 2: Intermediate Arithmetic & Slabs (Diff 2), Tier 3: Advanced Views & Pools (Diff 3), etc.).
1. **Easiest-First Ordering Principle**: Milestones must be ordered logically with easiest tasks first. A lower-difficulty milestone (e.g. Difficulty 1) should always be prioritized over higher-difficulty milestones unless it is strictly blocked by an architectural prerequisite it builds upon.
1. **Intentional DAG Placement**: Every new milestone must be intentionally situated within the single tiered DAG:
   - Assign an accurate **Difficulty Level** from `1 / 5` (entry) to `5 / 5` (expert).
   - Place the milestone into its matching difficulty tier in `roadmap/README.md`.
   - Determine its exact prerequisite foundations (what concepts and runtime invariants must exist before this goal is approachable?).
   - Place the index entry and Mermaid node in the matching tier in `roadmap/README.md`, with the entry after its prerequisites. Run `just update-dag` to synchronize the derived fields and dependency edges.
   - Maintain a gentle learning slope, ensuring complexity advances incrementally without overwhelming jumps in abstraction.
1. **Enumerated Progression**: Roadmaps must always use enumerated lists (`1.`, `2.`, `3.`), never unstructured bullet points. Learning systems programming requires a clear, ordered sequence of operations.
1. **Small, Verifiable Steps**: Each milestone must be small enough to implement and verify within a single focused session.
1. **Zero-Regression Invariant**: Every milestone must keep existing tests passing (`just test`, `boot_all_freed()`, `just lint`, `just check`).
1. **Socratic Integration**: Follow the [tutoring loop](../../../AGENTS.md#2-tutoring-loop). State the observable contract and give the developer a concrete case to reason through. Keep candidate layouts, algorithms, and worked traces as optional hints for after their first sketch.

______

## 📁 File Naming & Indexing

1. **Path Pattern**: `roadmap/<hash>_<milestone_slug>.md`
   - Stable 7-character hexadecimal hash: `hashlib.sha256(slug.encode()).hexdigest()[:7]`.
   - Descriptive lowercase slug: `d9c6780_learning_friendly_setup.md`, `f9c475f_heap_allocated_variable_length_tuple.md`.
   - **Order Decoupling**: Sequence order lives exclusively in `roadmap/README.md` and the root `README.md`. Writeup filenames and titles never hardcode milestone sequence numbers, making reordering and inserting friction-free.
1. **Milestone metadata and roadmap index**:
   - Each milestone file owns its status and prerequisite links.
   - `roadmap/README.md` defines the display order, tier placement, and short Mermaid labels. Use `just update-dag` to regenerate the index metadata, Mermaid status classes, and prerequisite edges from milestone files.
   - Every milestone is cataloged with its title, persistent hash ID, status (`✅ Completed`, `⏳ In Progress`, `📋 Planned`), difficulty rating (`**Difficulty:** <1-5> / 5`), and technical focus.
1. **Top-Level README Linkage**:
   - The top-level `README.md` does not duplicate the milestone list; it maintains a concise roadmap summary that links directly to `roadmap/README.md`.
1. **Automation & Quality Tooling**:
   - **Scaffolding**: Run `just new-milestone <slug> "[Title]" [difficulty]` with a lowercase snake-case slug. Fill in the writeup and place the printed node and index entry in the appropriate tier.
   - **Synchronization**: Run `just update-dag` after changing metadata or prerequisites. Resolve placement or order errors in the index and Mermaid tier groups, then rerun the command.
   - **Linting**: Run `just lint-roadmap` to check schemas, links, prerequisite order and readiness, and whether the views are current. This check runs in `just lint` and `just check`.

______

## 📄 Standalone Template Reference

Every milestone file in `roadmap/` must strictly follow the 6-section schema and metadata header defined in [resources/template.md](./resources/template.md).

______

## ✅ Quality Rubric

Before finalizing a roadmap milestone, verify:

1. **Single Tiered DAG Placement**: Is the milestone placed into the single unified DAG within the appropriate difficulty tier, ensuring easier prerequisites are satisfied first?
1. **Difficulty Rating**: Does the milestone define a calibrated `**Difficulty:** <1-5> / 5` consistent with its complexity?
1. **Enumeration**: Is every list in the roadmap file enumerated (`1.`, `2.`, etc.) rather than bulleted?
1. **Self-Containment**: Can this milestone be completed and verified on its own without breaking the master build?
1. **Uniform Format**: Does the milestone match the exact template above, with all 6 numbered sections present?
1. **Curated References**: Does Section 6 provide specific, valid URLs with 1-sentence annotations for both Before and After reading?
1. **Index & Tier Updated**: Is the milestone registered in `roadmap/README.md` under its difficulty tier and connected with incoming/outgoing edges in the Mermaid DAG?
1. **Roadmap Linter Passing**: Does `just lint-roadmap` pass with zero errors?
1. **Single Source of Truth**: Does the root `README.md` link directly to `roadmap/README.md` without duplicating the milestone list?
1. **Status Emojis**: Are completed milestones marked with `✅ Completed` in `roadmap/README.md`?

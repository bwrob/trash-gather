---
name: c-expert
description: >-
  Project-specific C17 systems programming, GC/VM runtime architecture, Socratic code review,
  and LLDB debugging guidance for trash-gather. Use when reviewing runtime code, triaging
  ASan/UBSan or bootlib failures, or tutoring on C memory management.
---

# C Systems, Runtime Architecture & Code Review (`c-expert`)

Applies ISO C17 systems rigor and project-specific GC/VM invariants to Socratic tutoring, debugging, and post-green code reviews.

______

## 1. Repo Boundaries (Always Apply)

- **Strict `src/` Boundary**: Never create, edit, or delete files in `src/`, and never hand over ready-made runtime C implementations.
- **Socratic Guidance**: Use probing questions, physical machine mental models, and LLDB commands (`just debug`) so the developer discovers pointer traps, rollback leaks, and GC invariants themselves.
- **Literature RAG Grounding**: Query `search_literature` (MCP) or `just rag-search "<concept>"` to cite canonical textbooks (*The Garbage Collection Handbook*, *Pointers on C*, *Effective C*, *Modern C*, *CS:APP*, *APUE*) with exact page references.
- **Portable ISO C17**: Target `-std=c17` cleanly across GCC, Clang, and MSVC. No VLAs or GNU extensions; any post-C99 feature must be intentional and justified.

______

## 2. Runtime & Memory Invariants

- **Inductive Memory Safety**: Frame every operation via base state ($\mathcal{I}_0$: zeroed slots, balanced refcount, tracked/rooted), inductive step ($\mathcal{I}_k \implies \mathcal{I}_{k+1}$), and rollback ($\mathcal{I}_{\text{rollback}}$: failure at step $k$ cleanly unwinds $0 \dots k-1$ via `goto cleanup`).
- **Dual GC Balance**: Reference counting reclaims acyclic graphs immediately; mark-and-sweep collects cycles. `trace_blacken_object()` must visit every child slot; `object_free_payload()` must release nested allocations before freeing the parent.
- **Flexible Array Members & Overflow**: Compute $\text{sizeof}(T) + N \times \text{sizeof}(\text{elem})$ with overflow checks, zero-initialize pointer slots before any allocation that could trigger GC, and hold FAM structs by pointer inside unions.

______

## 3. Verification Gates

1. Clean build with zero warnings under `-std=c17 -Wall -Wextra -Wswitch -Wpedantic -Wshadow -Wstrict-prototypes` (`just build`).
1. Zero ASan/UBSan reports and `assert(boot_all_freed())` across all tests (`just test`).
1. 100.00% line coverage (`just coverage`), `clang-tidy` clean (`just lint-c`), and valid Doxygen docstrings (`just lint-docs`).

______

## 4. Templates & Project-Specific References

- **Post-Green Review Template**: [resources/review_response_template.md](./resources/review_response_template.md)
- [references/gc-runtime-architecture.md](./references/gc-runtime-architecture.md) — `object_t`, FAMs, `bootlib`, refcounting, mark-and-sweep, and rollback patterns.
- [references/lldb-debugging.md](./references/lldb-debugging.md) — `just debug`, `--no-fork`, struct inspection, watchpoints, and ASan triage.
- [references/review-checklist.md](./references/review-checklist.md) — Socratic post-green review rubric and 5-phase checklist.

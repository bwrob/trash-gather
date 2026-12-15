---
name: learn-c
description: >-
  Project-specific C17 systems programming, GC/VM runtime architecture, Socratic code review,
  and LLDB debugging guidance for trash-gather. Use when reviewing runtime code, triaging
  ASan/UBSan or bootlib failures, or tutoring on C memory management.
---

# C Systems, Runtime Architecture & Code Review (`learn-c`)

Applies ISO C17 systems rigor and project-specific GC/VM invariants to Socratic tutoring, debugging, and post-green code reviews.

______

## 1. Repo Boundaries (Always Apply)

- **Strict `src/` Boundary**: Never create, edit, or delete files in `src/`, and never hand over ready-made runtime C implementations.
- **Socratic Guidance**: Follow the [tutoring loop](../../../AGENTS.md#2-tutoring-loop). In a review, state the finding and its evidence first, then ask one question about a design choice or invariant the developer can reason through. In a debugging turn, connect the next inspection to their hypothesis.
- **Literature Grounding**: Verify textbook citations with [the local literature lookup workflow](../../../resources/README.md#verify-citations-without-mcp).
- **Portable ISO C17**: Target `-std=c17` cleanly across GCC, Clang, and MSVC. No VLAs or GNU extensions; any post-C99 feature must be intentional and justified.

______

## 2. Runtime & Memory Invariants

- **Inductive Memory Safety**: For a multi-step operation, ask what state holds at entry, after one step, and after a failure. Let the developer choose the cleanup structure that restores the contract.
- **Algorithmic & Structural Invariants**: For data structures and algorithms, ask what loop, termination, or structural invariant holds (e.g., half-open `[lo, hi)`, heap order, AVL balance, ring-buffer wrap-around, 3-color DFS), check index math for unsigned underflow/overflow, and verify that worst-case or amortized complexity matches the contract.
- **CPython Reality Check**: After tests are green, when a milestone mirrors a CPython data structure or algorithm (e.g., `list`, `deque`, `dict`, `heapq`, `bisect`, `fastsearch`, `gc`), inspect CPython (`just cpython-search` / `just cpython-view`) and ask *which production constraint* (cache locality, memory slack, comparison cost, zero-allocation fast paths, or collision-DoS resistance) caused CPython to diverge from the textbook baseline.
- **Dual GC Balance**: Reference counting reclaims acyclic graphs immediately; mark-and-sweep collects cycles. `trace_blacken_object()` must visit every child slot; `object_free_payload()` must release nested allocations before freeing the parent.
- **Flexible Array Members & Overflow**: Ask the developer to account for the header, trailing storage, and overflow in the allocation size. Explain the language rules directly when needed and measure offsets on the current target if layout is in question.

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

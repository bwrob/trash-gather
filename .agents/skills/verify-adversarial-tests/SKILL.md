---
name: verify-adversarial-tests
description: >-
  Provides comprehensive guidelines, heuristics, and patterns for creating adversarial unit tests
  in C using µnit and bootlib. Use whenever writing, reviewing, or expanding tests in tests/
  to stress-test memory management, simulate allocation failures, and probe reference cycles.
---

# Adversarial Testing Skill (`verify-adversarial-tests`)

This skill defines the methodology, patterns, and verification requirements for writing **adversarial unit tests** in `trash-gather`.

The goal of adversarial testing is not merely to confirm happy paths, but to actively probe edge cases, break assumptions, expose use-after-free bugs, and guarantee 100% leak-free execution.

______

## 🎯 Core Principles

1. **Be Adversarial**: Probe nullable inputs and graceful rejection where the contract permits them, exercise fallible allocations, and test the cycles the API can represent.
1. **Never Touch `src/`**: As an AI agent, you write and maintain tests in `tests/` and benchmarks in `bench/`, but never edit runtime code in `src/`.
1. **Enforce Zero Leaks**: Every test must conclude with `assert_true(boot_all_freed())` or `assert(boot_all_freed())` to ensure no heap blocks remain orphaned.
1. **Atomic Micro-Loop Delivery**: When collaborating on multi-operation milestones (e.g. `append` $\\to$ `insert` $\\to$ `pop`), tests must be written and delivered incrementally in lockstep with the active micro-loop. Generate tests strictly targeting the currently implemented function $A$ rather than dumping tests for future functions $B$ or $C$.
1. **Mandate 100.00% Line Coverage**: Require **100.00% line coverage** for each runtime C translation unit (`just coverage`). Exercise defensive guards, NULL checks, allocation rollbacks, and error paths in `tests/`.

### Use a test as an observation

Follow the [tutoring loop](../../../AGENTS.md#2-tutoring-loop) when working through a case with the developer. Before revealing the outcome of a new probe, ask for one prediction about the return value, surviving references, or state after an injected failure. Use a prediction they already shared, and let them skip straight to the result. Test creation, requested test runs, and verification can proceed while the teaching conversation is optional.

Assert contract-visible behavior. Inspect internal state when it directly measures an agreed invariant, such as ownership or tracking, and explain what that observation distinguishes. After a failure, give the case and the expected and observed state. Use coverage separately to find paths that still need evidence.

______

## 🔬 Adversarial Test Categories & Patterns

### 1. Pointer & Boundary Safety

- **NULL Handles**: For APIs that accept or gracefully reject `NULL`, exercise that case and assert the documented outcome.
- **Sparse Containers (NULL Slots)**: Construct lists where only some slots are populated and others remain `NULL`. Verify that iteration, tracing, decref, and sweeping handle `NULL` without dereferencing invalid memory.
- **Out-of-Bounds Access**: Attempt reading and writing past list bounds (`list_set(list, list_length(list) + 5, val)`, `list_get(list, 999)`).

### 2. Allocation Failure Simulation (`bootlib`)

`bootlib` provides an allocation failure injector: `boot_set_fail_alloc_after(N)`.

- Use this to simulate heap exhaustion during VM initialization, stack frame expansion, or object constructors.
- **Implementation Pattern**: Use a fresh fixture for each threshold. Verify whether the injector fired, check the operation's return value and the surviving inputs' ownership, and compare live allocations before and after a failed operation. Release the inputs and check for leaks after resetting the injector.

### 3. Reference Counting & Cycles

- **Container Ownership & Reference Parity**: Whenever a function returns a container holding newly created elements (e.g. `add(tupleA, tupleB)`):
  - **The `vm_free()` Masking Trap**: Teardown via `vm_free()` unconditionally frees all objects tracked in `vm.objects`. Relying solely on `vm_free()` **masks reference count leaks**!
  - **Lifecycle Test**: For a freshly allocated child with one owner, verify that its count reflects that owner. Account for shared or immortal children according to their contracts. Release the container through `object_refcount_dec(container)` and use the test suite's `vm_cleanup_after_refcount()` pattern before asserting `boot_all_freed()`.
- **Mutual Cycles ($A \\leftrightarrow B$)**: Two containers pointing to each other. Verify that pure reference counting traps them, but `vm_collect_garbage()` cleanly reclaims them.
- **Self-Referencing Cycles ($A \\rightarrow A$)**: An array pointing to itself. Tests cycle self-loop detection during gray tracing and sweep deallocation.
- **Dead Cycles with Live Escapes**: A dead cycle ($A \\leftrightarrow B$) holds an outgoing reference to a live, rooted object (`live_obj`).
  - Verify that the cycle is collected.
  - Verify that `live_obj` is **not** collected.
  - Verify that `live_obj->refcount` is accurately decremented when the dead parent container is swept.
- **Multi-Node Cycle Meshes**: Complex topologies (e.g. triangles $A \\rightarrow B \\rightarrow C \\rightarrow A$ with external tails $C \\rightarrow \\text{tail}$) to ensure graph traversal does not suffer from stack overflow or order-of-destruction dependencies.

### 4. Partial Loop Failure & Rollback ($K$-of-$N$ Failure Probe)

Whenever code allocates or transforms a sequence of $N$ objects in a loop:

- **The Entry-Guard Illusion**: Testing whole-operation rejection at entry (e.g. length mismatch $a_len \\neq b_len$) only tests the initial guard. It completely fails to exercise the loop's rollback mechanism.
- **Mandatory Mid-Loop Failure Probe**: Adversarial tests MUST probe failure midway ($0 < k < N$). For example, construct an input where element $0$ succeeds, but element $1$ fails (incompatible type or NULL). Verify that the function returns `NULL` AND that element $0$ is not leaked on the heap under `vm_cleanup_after_refcount(); assert(boot_all_freed())`.
- **Heap Failure Sweep**: Run `boot_set_fail_alloc_after(i)` across all steps of the composite operation to verify that heap exhaustion midway through creating child objects unwinds cleanly.

### 5. Teardown & Compaction Verification

- **Arbitrary Creation Order**: Allocate children before containers and containers before children. Ensure `vm_free()` and `sweep()` do not suffer from order-of-destruction `heap-use-after-free` (the Single-Pass Deallocation Trap).
- **Tracker ID Invariant**: After `vm_collect_garbage()`, verify that surviving objects in `CURRENT_VM->objects` have their `obj->tracker_id` re-synchronized to their new array index following compaction.

### 6. Algorithmic & Data-Structure Invariants

Whenever testing a data structure or algorithm (deques, bisection, heaps, sorts, trees, tries, string matchers, or graph traversals):

- **Structural Invariant Checkers**: Write a test-side validator that asserts the defining invariant after every mutation (e.g., `parent <= child` across a binary heap, BST key ordering + exact node heights + $|\text{bf}| \le 1$ in an AVL tree, ring-buffer wrap-around order, or zero dead leaves in a trie).
- **Degenerate & Adversarial Topologies**: Probe inputs that trigger worst-case behavior or subtle off-by-one bugs: empty and single-element inputs, non-power-of-two lengths, sorted/reverse-sorted/all-equal sequences, clustered duplicates, repetitive overlapping substrings (`"aaab"` in `"aaaa...ab"`), diamond DAGs, self-loops, figure-8 cycles, and cross-edges into finished SCCs.
- **Stability & Equivalence Checks**: Verify sort stability using distinct objects with equal keys, and cross-check optimized algorithms (e.g., KMP, bottom-up merge sort, AVL traversal) against simple brute-force oracles on small inputs.

______

## 📝 Maintained Test Examples

Use the current test files for µnit declarations and suite registration. In [`tests/test_tuple.c`](../../../tests/test_tuple.c), `test_tuple_add_refcount_lifecycle` checks child ownership and `test_tuple_add_component_failure_rollback` checks rollback after a child has already been produced. See [`tests/test_bootlib.c`](../../../tests/test_bootlib.c) for the fault injector API.

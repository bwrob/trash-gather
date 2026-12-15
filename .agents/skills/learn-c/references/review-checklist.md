# Systems C Code Review & Socratic Tutoring Protocol

This guide defines the code review checklist and Socratic feedback protocol for C systems code, virtual machines, and garbage-collected runtimes.

______

## 1. The Archimedean / Socratic Review Model

When reviewing code written by the human developer:

- **Never Hand Over Ready-Made Code**: Do not provide copy-paste implementations for runtime source files.
- **Show the evidence**: Report confirmed defects and compiler or sanitizer messages directly. For a hypothesis, name the evidence that would confirm or disprove it.
- **Ask one follow-up**: Choose the consequential ownership or state transition the developer can reason through. Use the [tutoring loop](../../../../AGENTS.md#2-tutoring-loop) if they want help working through it.
- **Choose the relevant model**: Start with the ownership contract or language rule. Bring in measured layout or hardware behavior when it explains the finding.

### Socratic Review Question Templates

| Defect Class                 | Socratic Question Pattern                                                                                                                                                                  |
| :--------------------------- | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Unchecked Allocation**     | *"If `malloc()` returns `NULL` on line X, what will happen when line Y attempts to dereference that pointer?"*                                                                             |
| **Partial Rollback Leak**    | *"If the secondary allocation on line X fails, what happens to the memory allocated on line W? Where is it freed?"*                                                                        |
| **Uninitialized Reference**  | *"What initial values do `items[0..size-1]` contain immediately after allocation? What happens if the GC traces this object before values are assigned?"*                                  |
| **Size Sizing Math**         | *"Under C17, does `sizeof(tuple_t)` include the flexible array member? What does `malloc(sizeof(tuple_t) + N * sizeof(ptr))` allocate when $N=0$ vs $N=1$?"*                               |
| **Refcount Symmetry**        | *"When `tuple_set()` replaces an existing element at index $I$, does it adjust the refcount of the incoming object? What happens to the refcount of the old object?"*                      |
| **Tracing Completeness**     | *"Does `trace_blacken_object()` account for the new object variant? What happens if a cycle is formed through this new type?"*                                                             |
| **Algorithmic Invariant**    | *"What loop or structural invariant holds at each step (e.g., `[lo, hi)`, heap order, AVL balance, `on_stack`), and which edge case could break termination?"*                             |
| **Index & Complexity Bound** | *"What happens to your index math or runtime on a degenerate input (empty, all-equal, sorted, cyclic, or near `SIZE_MAX`)? Does it preserve the target complexity?"*                       |
| **CPython Reality Check**    | *"CPython solves this differently (`just cpython-search ...`). Which constraint—memory slack, comparison cost, cache misses, or DoS safety—drove its departure from the textbook design?"* |

______

## 2. 5-Phase Systems Review Checklist

Every C systems review must systematically verify the following 5 phases:

### Phase 1: Pointer Ownership & Lifetime Contracts

- [ ] Is ownership clearly defined for every pointer returned by or passed to a function (borrowed vs. owned)?
- [ ] If returning a borrowed pointer, is its lifetime tied to a rooted or alive parent object?
- [ ] Are reference count increments and decrements strictly balanced across all execution paths?
- [ ] **Inductive Invariant Preservation**: Does the operation preserve invariant $\mathcal{I}_k \implies \mathcal{I}_{k+1}$ (valid refcount parity, zero dangling pointers, and data-structure invariants such as ordering, balance, wrap-around, or visited-set separation)?
- [ ] **Complexity & Termination**: Do loops and traversals strictly progress toward termination with overflow-safe index arithmetic and meet the documented time/space complexity contract?

### Phase 2: Allocation Sizing & Failure Recovery

- [ ] Is allocation size arithmetic checked against integer overflow before calling `malloc`?
- [ ] Are all fallible allocation calls checked for `NULL` before dereferencing?
- [ ] **Base Invariant $\mathcal{I}_0$**: Are all freshly allocated object slots zero-initialized to `NULL` to ensure GC tracing safety?
- [ ] **Rollback Invariant $\mathcal{I}_{\text{rollback}}$**: In multi-stage allocations, does a failure at step $k \in \{0, \dots, N-1\}$ strictly unwind and free steps $\{0, \dots, k-1\}$ without leaking or double-freeing?

### Phase 3: Runtime & GC Lifecycle Synchronization

- [ ] Does `trace_blacken_object()` iterate over all pointer fields in the new type variant?
- [ ] Does `object_decref_children()` decrement all referenced children when the object dies?
- [ ] Does `object_free_payload()` deallocate secondary heap buffers before freeing the outer object?
- [ ] Are newly allocated objects safely rooted before any subsequent allocation that could trigger GC?

### Phase 4: Standards & Portability Compliance

- [ ] Does the code adhere strictly to ISO C17 (`-std=c17`)?
- [ ] Are post-C99 language features (anonymous structs/unions, `_Static_assert`) conscious, intentional, and justified?
- [ ] Are optional C11/C17 features (such as Variable-Length Arrays) completely avoided?
- [ ] Are non-standard compiler extensions avoided to ensure GCC, Clang, and MSVC portability?

### Phase 5: Verification & Safety Nets

- [ ] Does the test suite pass with zero errors under `-fsanitize=address,undefined`?
- [ ] Are memory leaks verified to be zero via interceptors (`assert(boot_all_freed())`)?
- [ ] Does `clang-tidy` report zero warnings or lints?
- [ ] Are Doxygen function docstrings complete (`@brief`, `@param`, `@return`)?
- [ ] If the milestone mirrors a CPython structure or algorithm, has the post-green review contrasted the textbook implementation with CPython (`just cpython-search` / `just cpython-view`)?

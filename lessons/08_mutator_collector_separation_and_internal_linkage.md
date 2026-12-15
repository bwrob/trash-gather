# Lesson 08: Mutator–Collector Separation & Internal Linkage

**Branch:** `milestone/77a68dc-separate-gc-module`
**Focus:** Decoupling cyclic mark-and-sweep garbage collection from virtual machine execution state into an isolated translation unit (`gc.h` / `gc.c`), shrinking the public API surface with `static` internal linkage, and testing private traversal invariants strictly through public entry points.

______

## 1. System Engineering & Core Concepts

- **Mutator vs. Collector Separation**: In a managed runtime, the *mutator* creates objects, updates pointer graphs, and manages execution frames, while the *collector* discovers reachability and reclaims dead cyclic graphs. Keeping both in one translation unit (`vm.c`) conflates execution lifecycle with memory reclamation and forces every caller of VM frame or tracking primitives to see collector internals.
- **External vs. Internal Linkage in ISO C17**:
  - Functions declared in a public header (`gc.h`) have **external linkage**: they form the module's ABI contract across translation units and cannot be changed without updating callers and tests.
  - Helper functions marked `static` inside `gc.c` (`gc_trace_mark_object`, `gc_trace_blacken_object`, `gc_trace_mark_object_visitor`, `gc_object_refcount_dec_visitor`) have **internal linkage**: the compiler restricts their visibility strictly to `gc.c`, allowing aggressive inlining and free refactoring without breaking external callers.
- **Zero-Dependency Public Header & Acyclic Header DAG**: Because the public collector entry points (`gc_mark`, `gc_trace`, `gc_sweep`, `gc_collect`) take `void` and return `void`, `src/vm/gc.h` needs **zero `#include` directives**. All implementation dependencies (`vm/vm.h`, `vm/stack.h`, `vm_objects/object.h`) live exclusively in `src/vm/gc.c`, guaranteeing that `vm.h` never depends on `gc.h` and the header graph remains a strict DAG.

______

## 2. Pitfalls, Failure Modes & Diagnosis

- **Encapsulation Leak via White-Box Unit Tests**: Before the split, `trace_mark_object()` and `trace_blacken_object()` were declared in `vm.h` with external linkage, and `tests/test_trace.c` called them directly to test two edge cases (already-marked objects and `NULL` pointers). Once those helpers became `static` in `gc.c`, those tests immediately failed to compile.
- **Developer Insight**: Separating `gc.c` from `vm.c` made the real boundary obvious: *"we expose less, and it's clearer which static functions are used where."* Instead of keeping internal traversal helpers public just to satisfy unit tests, the tests were rewritten to trigger those exact branches through the public API (`gc_mark()` + `gc_trace()` on a reachable cycle/diamond DAG and a rooted sparse list containing `NULL` slots).
- **Hidden `tracker_id` Compaction Gap**: Auditing the refactored collector revealed that `gc_sweep()` compacts `vm->objects` and re-indexes `obj->tracker_id = i` on every surviving object, yet no test previously asserted that `tracker_id` stayed synchronized after compaction or that subsequent `object_refcount_dec()` calls untracked compacted survivors at their *new* indices.

______

## 3. Architectural Solutions & Mental Models

- **One-Way Module Boundary**:

  ```text
  callers / tests / main.c ──▶ gc.h / gc.c ──(vm_get_current())──▶ vm.h / vm.c
                                                                        ▲
  vm_objects/* (allocators & constructors) ─────────────────────────────┘
  ```

  - `gc.c` queries `vm->frames` (GC roots) and `vm->objects` (tracked heap registry) via `vm_get_current()`.
  - `vm.h` and `vm.c` have zero knowledge of `gc.h`, keeping allocation/frame management decoupled from collection passes.

- **Borrowed Visitor Context Invariant**: `object_visit_children(obj, visitor, ctx)` remains decoupled from both `vm.c` and `gc.c`. During tracing, `gc_trace_blacken_object()` passes `gray_objects` as a borrowed `void *ctx` to `gc_trace_mark_object_visitor`; during sweeping, `gc_sweep()` passes `NULL` to `gc_object_refcount_dec_visitor`. Distinct callers can supply independent visitor callbacks and contexts over the same graph without coupling container traversal to any single subsystem.

- **CPython Reality Check (`Modules/gcmodule.c`)**:
  - In CPython, the public Python-level collector entry point `gc_collect_impl()` in `Modules/gcmodule.c` delegates to `_PyGC_Collect(tstate, generation, _Py_GC_REASON_MANUAL)` rather than embedding cycle collection inside `ceval.c` or `pystate.c`.
  - **Key Divergence**: Today `gc.c` still reads `vm->objects` directly via a process-global `vm_get_current()`. In CPython, the collector owns its own tracked-container generation lists and pacing thresholds inside interpreter state (`tstate`), and receives `tstate` explicitly so multiple interpreters/threads don't collide on a global pointer and automatic allocation pacing can notify the collector without creating a circular header dependency.

______

## 4. What Changed in Memory

- **No Runtime Layout Change, Strict Linkage Boundary Change**: Struct layouts (`vm_t`, `frame_t`, `object_t`) and two-phase sweep semantics are unchanged. What changed is symbol visibility in the compiled object files (`bin/src_vm_gc.o` vs. `bin/src_vm_vm.o`):
  - **Exported (`T`) from `gc.o`**: Only `gc_mark`, `gc_trace`, `gc_sweep`, `gc_collect`.
  - **Internal (`t`) in `gc.o`**: `gc_object_refcount_dec_visitor`, `gc_trace_mark_object`, `gc_trace_mark_object_visitor`, `gc_trace_blacken_object`.
- **Two-Phase Sweep & Compaction State Transition**:
  1. **Pass 1** walks `vm->objects`: for each unmarked object, decrefs *marked* (live) children via `gc_object_refcount_dec_visitor` and frees the dead object's payload without unmarking live objects. This guarantees that dead containers both *before* and *after* a live child in `vm->objects` observe `child->is_marked == true` and decrement its refcount accurately.
  2. **Pass 2** frees dead object headers, sets their tracker slots to `NULL`, and resets `is_marked = false` on every survivor.
  3. **Compaction** packs surviving pointers to the front of `vm->objects` via `stack_remove_nulls()` and rewrites `obj->tracker_id = i` so future `vm_untrack_object()` calls clear the right slot in $O(1)$.

______

## 5. Tooling Insights & Workflow Takeaways

- **Header Self-Containment & DAG Gates**: `just lint-headers-standalone` verified `src/vm/gc.h` compiles cleanly in isolation with zero includes, and `just update-header-dag` / `just lint-header-dag` confirmed `gc.h` sits as a cycle-free leaf in `docs/header_dag.mmd`.
- **100% Coverage Through Public APIs**: Keeping `just coverage` at `100.00%` (73/73 lines in `src/vm/gc.c`, 99/99 lines in `src/vm/vm.c`) after hiding `trace_mark_object` and `trace_blacken_object` forced better black-box tests: diamond/cyclic reachable graphs, sparse lists with `NULL` slots, gray-stack growth beyond capacity 8, interleaved dead containers before/after a live child, and post-compaction `tracker_id` verification.
- **Transfer Case (Predict First)**: Suppose you later add **automatic GC pacing**—running `gc_collect()` automatically whenever net heap allocations cross a threshold (e.g., 700 allocations)—and you also implement a hash map (`dict.c`) with internal bucket-probing and rehashing helpers.
  - *Question*: (1) Why would calling `gc_collect()` directly from `vm_track_object()` in `vm.c` create a dependency tension with the current `gc -> vm` boundary, and (2) which `dict.c` helpers should be `static` vs. declared in `dict.h`?
  - *Answer*: (1) Having `vm.c` call `gc_collect()` introduces a reverse edge (`vm -> gc`) while `gc.c` already depends on `vm.h`, coupling allocation/frame state to collector policy; moving tracked-object ownership and allocation counters into `gc` (so constructors call `gc_track()`, while `gc.c` only reads `vm->frames`) preserves an acyclic boundary. (2) Keep hash-slot probing, tombstone skipping, and table-resizing helpers `static` inside `dict.c` so only the public dictionary operations (`dict_new`, `dict_get`, `dict_set`, `dict_del`) are exposed in `dict.h`, letting you change the probing strategy or table layout later without breaking callers or tests.

______

## 6. Recommended Reading & Literature References

- [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 10 (*Program Structure* — *Principles of Componentization: Coupling and Cohesion*, p. 216; *Linkage* and *Structuring a Simple Program*, pp. 221–222), detailing external vs. internal (`static`) linkage and minimal public headers.
- [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd Ed., 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 6 (*Comparing garbage collectors*, §6.4 *Implementation*, p. 120) and Chapter 11 (*Run-time interface*, §11.1 *Interface to allocation*, p. 208), discussing the interface boundary between mutator runtime state and the collector.

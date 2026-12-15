# Milestone: Trashcan Deferred Deallocation

**ID:** `9197f23`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Implement CPython's trashcan mechanism (`trash_nesting` depth cap + deferred deallocation worklist) so dropping deeply nested containers (e.g., 50,000-deep lists or linked chains) never overflows the C call stack.\
**Prerequisites:** [Dynamic Resizable List Mutations](d7b5feb_dynamic_resizable_list.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Add a deallocation recursion-depth counter (`trash_delete_nesting`) and a deferred-deallocation worklist (`trash_delete_later`) to `vm_t`.
   1. Guard container deallocation (`LIST`, `TUPLE`, and future container kinds) so that once nesting depth reaches a fixed limit (e.g., `TRASHCAN_MAX_DEPTH = 50`), dying child containers are pushed onto the deferred worklist instead of recursing further on the C call stack.
   1. When unwinding back to depth `0` (or below the limit), drain the deferred worklist iteratively in a loop until empty.
1. **Scope Boundaries**:
   1. Iterative mark-phase tracing (converting GC mark traversal from recursive to an explicit gray stack) is separate from refcount-triggered deallocation.
   1. Multi-threaded per-thread trashcan state belongs with [Isolated Worker Thread & Thread-Local VM](99d514b_isolated_worker_thread.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Deferral must work with **zero heap allocation** during deallocation—dropping references when memory is already exhausted must never fail due to `malloc` returning `NULL`!
   1. Preserve exact reference-count and `vm->objects` untracking semantics for both immediately freed and deferred containers.
1. **Core systems invariants**:
   1. **Zero-allocation deferral invariant**: Linking a dying container onto `trash_delete_later` must use intrusive storage (e.g., a pointer field inside the dying `object_t` or its union payload, or a pre-existing link slot) so deallocation is infallible even under OOM.
   1. **Bounded C stack depth**: For any acyclic container chain of arbitrary depth $D$ (e.g., $D = 50{,}000$), C stack recursion during `object_refcount_dec` never exceeds `TRASHCAN_MAX_DEPTH + O(1)` frames.
   1. **Single-entry & drain completeness**: Every deferred container enters `trash_delete_later` once (with `refcount == 0`), is popped and fully destroyed (releasing its children, which may themselves be deferred if deep), and `trash_delete_later` is guaranteed empty whenever top-level `object_refcount_dec` returns.
   1. **Symmetric nesting counter**: `trash_delete_nesting` is incremented on entering container deallocation and decremented on every exit path, always returning to `0` at quiescent state.
1. **Design choices**:
   1. Decide which field in a dead `object_t` (whose `refcount == 0` and whose children have not yet been released) can safely serve as the intrusive `next` link for `trash_delete_later`—without overwriting the container's child pointers before they are decremented!
   1. Decide whether `trash_delete_later` is drained as a LIFO stack (simpler intrusive singly linked list, $O(1)$ push/pop) or FIFO queue. Does drain order affect observable correctness for acyclic containers?

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: C call-stack limits (typically 1–8 MiB), recursive destructor cascades (`SIGSEGV` stack overflow), recursion-to-iteration trampolines, infallible destructor paths under OOM, and intrusive worklists.
1. **First prediction**: Build a nested list of depth `50,000`: `a = []; for i in 0..50000: a = [a]`. What happens when you call `object_refcount_dec(a)` with naive recursive `object_refcount_dec`? Roughly how many stack frames are active before it crashes?
1. **Follow-up case**: When container `X` hits `refcount == 0` at `trash_delete_nesting == TRASHCAN_MAX_DEPTH`, why must you **not** overwrite `X->data.v_list.items` to store the intrusive `next` pointer? What must still be intact when `X` is later popped from `trash_delete_later`?
1. **CPython Reality Check**: Inspect CPython's trashcan macros (`just cpython-search "Py_TRASHCAN_BEGIN" object` and `just cpython-search "_PyTrash_thread_deposit_object" object`). Notice the clever trick CPython uses: it temporarily reuses `PyGC_Head` (or `tp_dealloc` / `ob_type` tagging) as the intrusive link so it adds **zero bytes** to live objects!

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. First write a failing (or depth-bounded) test constructing a deeply nested list chain (e.g., 50,000 levels) to observe the stack-depth hazard directly.
   1. Add `trash_delete_nesting` and the intrusive `trash_delete_later` head pointer to `vm_t` (and intrusive link field or union slot as designed).
   1. Guard container deallocation with the nesting threshold and iterative drain loop, verifying 50,000-deep lists and tuples deallocate cleanly under ASan with `boot_all_freed()`.
   1. Verify OOM resilience: set `boot_set_fail_alloc_after(0)` *before* calling `object_refcount_dec` on a 10,000-deep chain and confirm deallocation still succeeds with zero leaks.
1. **File touchpoints**:
   1. [src/vm/vm.h](../src/vm/vm.h) and [src/vm/vm.c](../src/vm/vm.c)
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) and [src/vm_objects/object.c](../src/vm_objects/object.c)
   1. `tests/test_gc.c` (or `tests/test_object.c`)

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Deep nesting stress: 50,000-deep nested `LIST` chain and deeply nested `TUPLE` chain both deallocate cleanly without stack overflow under ASan/UBSan.
   1. Mixed branching tree: binary tree of depth 18+ and comb-shaped graphs (deep spine with shallow branches) deallocate cleanly and leave `trash_delete_nesting == 0` and `trash_delete_later == NULL`.
   1. Infallible OOM teardown: with `boot_set_fail_alloc_after(0)` active, dropping a 10,000-deep chain frees every node without attempting any heap allocation.
   1. Shallow fast path: containers below `TRASHCAN_MAX_DEPTH` never touch `trash_delete_later`.
1. **Zero-Leak Guarantee**: All 50,000+ nodes are freed cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 7 (§7.5 Recursion), analyzing call-stack frame growth and when to replace recursion with an explicit iterative worklist.
   - [CPython Trashcan Mechanism Documentation](https://docs.python.org/3/c-api/gcsupport.html#c.Py_TRASHCAN_BEGIN): Official C-API contract explaining why recursive `tp_dealloc` requires bounded nesting and deferred draining.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Objects/object.c` (`_PyTrash_thread_deposit_object`)](https://github.com/python/cpython/blob/main/Objects/object.c): Production C implementation of zero-allocation deferred deallocation (`just cpython-search "_PyTrash_" object`).
   - [CPython `Include/object.h` (`Py_TRASHCAN_MAX_NESTING`)](https://github.com/python/cpython/blob/main/Include/object.h): How CPython chooses `Py_TRASHCAN_MAX_NESTING = 50` and coordinates trashcan draining with cyclic GC.

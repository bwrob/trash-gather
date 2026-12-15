# Milestone: Container-Only Intrusive GC Tracking & Tuple Untracking

**ID:** `b6b4d14`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Stop tracking atomic scalar objects (`INT`, `FLOAT`, `STRING`, `BOOL`, `NONE`) in the cyclic GC, link tracked containers into an intrusive doubly linked list via a negative-offset `gc_head_t` prefix for $O(1)$ unlink, and untrack tuples whose elements are all atomic.\
**Prerequisites:** [Garbage Collector Telemetry & Allocation Statistics](330a2b1_gc_telemetry_and_metrics.md), [Metadata-Prefixed Byte Buffer](4ccac14_metadata_prefix_byte_buffer.md), [Doubly Linked Lists (`linked_list_t`)](11c2c6a_doubly_linked_lists.md), [Trashcan Deferred Deallocation](9197f23_trashcan_deferred_deallocation.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Partition objects into **atomic** (scalars that cannot hold references to other objects: `INT`, `FLOAT`, `STRING`, `BOOL`, `NONE`) and **container** types (`LIST`, `TUPLE`, and future collections).
   1. Allocate tracked containers with a hidden `gc_head_t` prefix (`prev`, `next`) immediately before `object_t` (reusing the negative-offset pattern from [Metadata-Prefixed Byte Buffer](4ccac14_metadata_prefix_byte_buffer.md)), linking them into a circular doubly linked sentinel list on `vm_t` for $O(1)$ insertion and $O(1)$ unlink on `refcount == 0`.
   1. Exclude atomic objects from the cyclic GC list entirely—they live and die purely by immediate reference counting.
   1. Implement CPython-style **tuple untracking** (`tuple_maybe_untrack`): if an immutable tuple contains only atomic objects (or already-untracked tuples), unlink it from the cyclic GC list so it costs zero GC traversal overhead.
1. **Scope Boundaries**:
   1. Multi-generation intrusive lists (moving survivors between young/old sentinel heads) build naturally on this representation in [Dual-Generation Tracking & Survivor Promotion](01be152_generational_garbage_collection.md).
   1. Replacing mark-and-sweep with trial deletion belongs to [Cycle Collection by Trial Deletion](f1af42e_trial_deletion_cycle_collection.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Maintain strict alignment: `sizeof(gc_head_t)` must be a multiple of `_Alignof(object_t)` (verified with `_Static_assert`) so the returned `object_t *` pointer after the prefix is properly aligned under ISO C17.
   1. Preserve `vm_free()` safety and `boot_all_freed()` across both atomic objects (reclaimed by refcounting) and tracked containers (reclaimed by refcounting or cyclic GC).
1. **Core systems invariants**:
   1. **Atomic acyclicity invariant**: An atomic object has out-degree `0` in the object graph, so it can never be part of a reference cycle; pure reference counting is complete for atomic objects.
   1. **Tuple untracking soundness**: Because tuples are strictly immutable after construction, a tuple whose elements are all atomic or already-untracked tuples can *never* later become part of a cycle. A tuple holding a mutable `LIST` (even an empty one!) **must stay tracked** because a cycle can be closed through that list later.
   1. **$O(1)$ intrusive list integrity**: With a circular sentinel node (`gc_head_t gc_list` where empty means `head.next == &head && head.prev == &head`), `gc_track` and `gc_untrack` execute in $O(1)$ with zero `NULL` edge-case branches and zero array compaction.
   1. **Correct base-pointer free**: Freeing a container allocated with a `gc_head_t` prefix must recover `((gc_head_t *)obj) - 1` before calling `boot_free`, while freeing an atomic object passes `obj` directly.
1. **Design choices**:
   1. Compare keeping a separate `gc_is_tracked(obj)` flag bit vs. encoding untracked state directly as `gc_head->prev == NULL` (mirroring CPython's `_PyObject_GC_IS_TRACKED`).
   1. Decide when `tuple_maybe_untrack` runs: immediately after `tuple_new` fills its slots, or lazily during the first GC pass (like CPython's `gc_collect` untracking surviving tuples). Compare the pros and cons of each.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Graph out-degree and cycle impossibility, intrusive doubly linked lists with circular sentinels ($O(1)$ unlink without searching or array shifting), negative-offset header prefixes (`container_of` / `PyGC_Head`), alignment invariants, and shrinking $V$ in $O(V + E)$ GC pauses.
1. **First prediction**: Suppose you create a tuple `t = (empty_list,)` where `empty_list` currently has length `0`. Why would untracking `t` immediately be a **memory-leak bug**, even though `empty_list` currently holds no references?
1. **Follow-up case**: A heap holds 100,000 integers, 50,000 strings, and 100 lists. How many objects does `vm_collect_garbage()` visit in the sweep phase before versus after container-only intrusive tracking, and what happens to `object_refcount_dec` cost when `vm->objects` array compaction is eliminated?
1. **CPython Reality Check**: Inspect CPython's `PyGC_Head`, `_PyObject_GC_TRACK`, and `_PyTuple_MaybeUntrack` (`just cpython-search "_PyTuple_MaybeUntrack" tupleobject` and `just cpython-search "PyGC_Head" gc`). Notice how CPython also aligns `PyGC_Head` to 16 bytes (or `max_align_t`) and uses the low bits of `_gc_prev` as flags!

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Define `gc_head_t`, add `_Static_assert` alignment checks, and implement `gc_list_init`, `gc_track`, and `gc_untrack` on a circular sentinel list.
   1. Allocate `LIST` and `TUPLE` with the `gc_head_t` prefix and route GC sweep over the intrusive list instead of scanning atomic objects.
   1. Stop tracking `INT`, `FLOAT`, `STRING`, `BOOL`, and `NONE` in the cyclic GC list; verify telemetry (`gc_stats_t`) shows tracked count excludes scalars.
   1. Implement `tuple_maybe_untrack` and verify `(1, 2, "abc")` and `((1, 2), 3)` become untracked while `(1, [])` remains tracked and is collected when a cycle is formed through the list.
1. **File touchpoints**:
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) and [src/vm_objects/object.c](../src/vm_objects/object.c)
   1. [src/vm_objects/tuple.c](../src/vm_objects/tuple.c)
   1. [src/vm/vm.h](../src/vm/vm.h) and [src/vm/vm.c](../src/vm/vm.c)
   1. `tests/test_gc.c` and `tests/test_tuple.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Telemetry check: allocating 1,000 ints/floats/strings leaves `gc_tracked_count == 0`; allocating 10 lists increments `gc_tracked_count` to `10`.
   1. Tuple untracking soundness: `(1, 2, "x")` and nested `((1, 2), (3, 4))` are untracked; `(1, list)` stays tracked and is cleanly reclaimed after `list_append(list, tuple)` creates a cycle.
   1. Intrusive unlink stress: allocate containers `A, B, C`, drop middle (`B`), head (`A`), and tail (`C`) in every permutation, verifying circular sentinel integrity and zero dangling links.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` ensuring failed container header allocations never link into the GC list or leak.
1. **Zero-Leak Guarantee**: All atomic objects and prefixed containers are freed with exact base pointers, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd Ed, 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 5 (Reference Counting), explaining why hybrid collectors restrict cycle tracking to container objects.
   - [Intrusive Linked Lists in C](https://www.kernel.org/doc/html/latest/core-api/kernel-api.html#list-management-functions): Circular sentinel doubly linked lists enabling branchless $O(1)$ insertion and removal.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Objects/tupleobject.c` (`_PyTuple_MaybeUntrack`)](https://github.com/python/cpython/blob/main/Objects/tupleobject.c): Production rules for safely untracking immutable tuples and nested tuples (`just cpython-search "_PyTuple_MaybeUntrack" tupleobject`).
   - [CPython `Include/internal/pycore_gc.h` (`PyGC_Head`)](https://github.com/python/cpython/blob/main/Include/internal/pycore_gc.h): Negative-offset GC header layout, alignment requirements, and flag bit-packing in `_gc_prev`.

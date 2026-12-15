# Milestone: Bounded Per-Type Object Freelists

**ID:** `aaa1fa9`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Implement bounded LIFO per-type freelists on the VM for hot short-lived object types (e.g., floats and lists), recycling recently freed headers in $O(1)$ without touching the system allocator while capping retained memory and draining cleanly on VM teardown.\
**Prerequisites:** [Garbage Collector Telemetry & Allocation Statistics](330a2b1_gc_telemetry_and_metrics.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Add bounded LIFO freelist caches to `vm_t` for at least two hot object kinds (such as `FLOAT` and `LIST`), with a small compile-time cap (e.g., 64–100 entries per type).
   1. On object deallocation (`refcount == 0` or GC sweep after releasing owned payload/children), push the dead header onto its type's freelist when below capacity instead of calling `boot_free`; otherwise free it normally.
   1. On allocation, pop from the type's freelist in $O(1)$ before falling back to `boot_alloc`, re-initializing header fields (`refcount = 1`, `is_marked = false`, `kind`, `tracker_id`) cleanly.
   1. Drain and free every cached freelist entry during `vm_free()` (and optionally expose an explicit `vm_clear_freelists()` helper) so `boot_all_freed()` remains exact.
1. **Scope Boundaries**:
   1. General-purpose slab/pool allocators for arbitrary sizes belong to [Single-Arena Object Slab Allocator](e10d642_object_slab_allocator.md) and [Multi-Size-Class Pool Allocator](7ebcf1a_size_class_pool_allocator.md).
   1. Variable-length tuple size-bucketed freelists (CPython's `tuple` freelist array by length) are optional extensions after fixed-size object freelists work.

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Cached freelist objects must **never** remain registered in `vm->objects` (or tracked by GC), and must have already decremented all children and released secondary heap payloads before entering the freelist.
   1. Record freelist hits, misses, and current cached counts in `gc_stats_t` from [Garbage Collector Telemetry & Allocation Statistics](330a2b1_gc_telemetry_and_metrics.md) so the cache's effect is directly observable.
1. **Core systems invariants**:
   1. **Zero stale state on reuse**: A recycled object popped from a freelist must behave identically to a freshly zero-initialized allocation—no leftover `refcount`, `is_marked`, `tracker_id`, or dangling payload pointers.
   1. **Bounded memory cap**: Each freelist holds at most `FREELIST_MAX` entries; once full, excess deallocations are returned immediately to `boot_free` so memory cannot grow unboundedly after a burst.
   1. **Strict ownership separation**: An object is either *live* (in `vm->objects`), *cached* (in exactly one freelist, owning zero child refs), or *freed*—never in two states at once (no double-free, no use-after-free).
   1. **Complete teardown**: `vm_free()` drains all freelists and frees their backing headers, guaranteeing zero leaked blocks under `boot_all_freed()`.
1. **Design choices**:
   1. Compare storing freelist entries in a small fixed pointer array (`object_t *items[FREELIST_MAX]; size_t count;`) vs. an intrusive singly linked list reusing a field inside the dead `object_t`. Compare memory overhead, strict aliasing rules, and cache locality.
   1. Decide whether `vm_collect_garbage()` should also clear freelists under memory pressure (mirroring CPython's `gc.collect()` clearing freelists) or keep them warm across routine sweeps.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Object pooling, LIFO temporal locality (recently freed headers are still hot in L1 cache), bounded caches vs. memory hoarding, allocator layering (per-type freelist above PyMalloc above OS `malloc`), and strict aliasing when recycling raw storage.
1. **First prediction**: A tight loop allocates and immediately drops 10,000 temporary floats (`for i in 0..10000: x = float_new(i); decref(x)`). With a freelist cap of `1`, how many calls to `boot_alloc` occur across the entire loop?
1. **Follow-up case**: Suppose a `LIST` object is pushed onto the list freelist, and its internal `data` array was *not* freed or nulled first. What happens if a later caller pops that list header and `vm_free()` runs before it is initialized—or if the list previously held a cycle?
1. **CPython Reality Check**: Inspect CPython's freelist implementation (`just cpython-search "_Py_FREELIST_PUSH" freelist` or `just cpython-search "freelist" floatobject`). Why does CPython keep per-type freelists *on top of* PyMalloc (`obmalloc.c`), and why does CPython cap each freelist to a small fixed count and clear them during full GC?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Add a bounded `FLOAT` freelist to `vm_t`, wire push/pop into float deallocation/allocation, and verify freelist hit counts and `boot_all_freed()` on teardown.
   1. Add a bounded `LIST` freelist, ensuring `data` buffers and child refs are released before caching and freshly initialized on pop.
   1. Test capacity overflow (freeing more than `FREELIST_MAX` objects) and verify excess headers are returned to `boot_free` immediately.
   1. Benchmark tight temporary-object churn with `just bench` before and after enabling the freelist.
1. **File touchpoints**:
   1. [src/vm/vm.h](../src/vm/vm.h) and [src/vm/vm.c](../src/vm/vm.c)
   1. [src/vm_objects/object.c](../src/vm_objects/object.c)
   1. `tests/test_gc.c` (or `tests/test_freelist.c`)

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. LIFO reuse check: allocate, free, and reallocate a `FLOAT` and verify telemetry records a freelist hit with zero new `boot_alloc` calls.
   1. Cap enforcement: allocate `FREELIST_MAX + 10` floats, free all of them, and verify freelist count stops at `FREELIST_MAX` while the extra `10` are immediately freed.
   1. Re-initialization hygiene: populate a `LIST`, drop it into the freelist, pop a fresh `LIST`, and verify `count == 0`, `refcount == 1`, `is_marked == false`, and clean GC cycle participation.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` confirming freelist hits still succeed when heap allocation fails and fallback failure is handled cleanly.
1. **Zero-Leak Guarantee**: Draining freelists in `vm_free()` leaves zero leaked bytes, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd Ed, 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 7 (Allocation), discussing free-list allocation and temporal locality in LIFO object reuse.
   - [Object Pool Pattern](https://en.wikipedia.org/wiki/Object_pool_pattern): Trade-offs of bounded object recycling vs. general-purpose heap allocation.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Include/internal/pycore_freelist.h`](https://github.com/python/cpython/blob/main/Include/internal/pycore_freelist.h): How CPython 3.13+ centralizes bounded per-type freelists per interpreter state (`just cpython-search "_Py_FREELIST_PUSH" freelist`).
   - [CPython `Objects/floatobject.c` and `Objects/listobject.c`](https://github.com/python/cpython/blob/main/Objects/listobject.c): Production freelist caps, hit paths, and `gc.collect()` clearing hooks.

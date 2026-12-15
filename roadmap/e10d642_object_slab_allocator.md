# Milestone: Single-Arena Object Slab Allocator

**ID:** `e10d642`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Build a fixed-size standalone slab allocator that reuses individual object-header slots in $O(1)$ via an intrusive free list while sibling slots remain live.\
**Prerequisites:** [Fixed-Buffer Bump Arena, Alignment & Reset](cc62f77_fixed_buffer_bump_arena.md), [Hybrid Reference Counting & Cycle Collection Runtime](393f420_hybrid_gc_runtime.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Carve one fixed backing buffer into $N$ equally sized, properly aligned slots large enough to hold an `object_t` header (starting from a 2-slot trace you can verify by hand before scaling to $N$ slots).
   1. Support $O(1)$ individual slot acquisition and $O(1)$ slot release via an intrusive singly linked free list threaded directly through unused slots, while other slots stay live.
   1. Keep the slab standalone in this milestone so its invariants are proven in isolation before VM integration in [Multi-Arena Slab Integration for VM Object Headers](f682854_multi_arena_slab_chaining.md).
1. **Scope Boundaries**:
   1. Attaching additional arenas on exhaustion belongs to [Growing Slab Across Two Arenas](f7d7a47_standalone_multi_arena_slab.md).
   1. Multiple size classes belong to [Multi-Size-Class Pool Allocator](7ebcf1a_size_class_pool_allocator.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Every slot stride must satisfy both `>= sizeof(void *)` (for the free-list pointer) and `_Alignof(object_t)` alignment so every handed-out slot is valid under UBSan.
   1. Acquire and free the single backing buffer through `boot_alloc` / `boot_free`.
1. **Core systems invariants**:
   1. **Exclusive slot state**: Each slot is either *live* (owned by one caller, absent from the free list, never touched by the allocator) or *free* (owned by the slab, reachable exactly once along the free list).
   1. **Zero-allocation steady state**: Acquiring a free slot and returning a live slot perform $O(1)$ pointer updates and zero calls to `boot_alloc`. Exhaustion returns `NULL` without corrupting live slots.
   1. **Invalid-return defense**: Reject `NULL`, out-of-arena pointers, misaligned interior pointers, or double-frees (if detectable or documented by contract) before linking corrupt addresses into the free list.
1. **Design choices**:
   1. Contrast an external occupancy array (`bool used[N]`, $O(N)$ scan) on a 2-slot example against an intrusive free list ($O(1)$ pop/push, zero extra memory). State who has permission to read a slot's bytes before and after `slab_free`.
   1. Compare initializing all $N$ free-list links upfront at slab creation vs. lazy bump-carving new slots until the high-water mark reaches $N$ (as CPython's `obmalloc` pools do!).

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Slab allocation (Bonwick), intrusive singly linked LIFO free lists, union/storage reuse and C17 effective-type rules, internal vs. external fragmentation, and $O(1)$ slot validation via pointer-offset modular check.
1. **First prediction**: Start with a 2-slot slab where slots `A` and `B` hold distinct values. Return `A` and acquire once: which slot must be returned, what must `B` still contain, and how does that generalize when slots `1` and `2` of a 4-slot LIFO slab are freed in order?
1. **Follow-up case**: A caller accidentally passes `slot_ptr + 4` (an interior unaligned pointer inside the arena bounds) to `slab_free`. What check catches this in $O(1)$ before the free list is corrupted?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Build a 2-slot slab first: fill both slots, verify the third request returns `NULL`, return slot `A`, reacquire it, and verify slot `B` was untouched.
   1. Scale to $N$ aligned `object_t`-sized slots with an intrusive free list, testing arbitrary release/reacquire permutations and full capacity recovery.
   1. Add boundary and alignment checks on `slab_free`, plus initialization OOM tests via `boot_set_fail_alloc_after`.
1. **File touchpoints**:
   1. `src/utils/slab.h` and `src/utils/slab.c`
   1. `tests/test_slab.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Alignment under UBSan, slot uniqueness, exhaustion at $N + 1$, arbitrary-order release and full capacity recovery, out-of-range and interior-pointer rejection on free, and initialization OOM.
   1. Verify via `bootlib` counters that 1,000 acquire/release cycles perform exactly one backing `boot_alloc`.
1. **Zero-Leak Guarantee**: Destroying the slab frees the backing block cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just coverage`, `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Randal E. Bryant, David R. O'Hallaron — *Computer Systems: A Programmer's Perspective* (Pearson, 3rd Ed, 2015)](../resources/bryant_2015_computer_systems.pdf): Chapter 9 (§9.9.13 Explicit Free Lists), explaining intrusive free-list pointer threading inside unallocated blocks.
   - [Jeff Bonwick — *The Slab Allocator: An Object-Caching Kernel Memory Allocator* (USENIX 1994)](https://www.usenix.org/legacy/publications/library/proceedings/bos94/full_papers/bonwick.a): Classic paper introducing fixed-size object slabs and free-list reuse.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Objects/obmalloc.c` Pool Free Lists (`pool->freeblock`)](https://github.com/python/cpython/blob/main/Objects/obmalloc.c): How CPython threads an intrusive singly linked `freeblock` list combined with a bump high-water mark inside each 4 KiB pool (`just cpython-search "freeblock" obmalloc`).

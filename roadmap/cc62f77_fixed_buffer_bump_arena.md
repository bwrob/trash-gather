# Milestone: Fixed-Buffer Bump Arena, Alignment & Reset

**ID:** `cc62f77`\
**Status:** Planned\
**Difficulty:** 1 / 5\
**Focus:** Allocate one backing buffer, serve aligned disjoint slices via cursor bumping, reuse storage in $O(1)$ after bulk reset, and release the backing allocation once.\
**Prerequisites:** [Learning-Friendly Modern Tooling & Safety Infrastructure](d9c6780_learning_friendly_setup.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Build a standalone bump arena backed by one fixed-size buffer obtained through `boot_alloc`, handing out disjoint, properly aligned byte ranges by advancing an offset cursor in $O(1)$ time.
   1. Support caller-specified power-of-two alignments (validated via `_Alignof` up to `_Alignof(max_align_t)`), accounting for alignment padding before checking remaining capacity.
   1. Implement an $O(1)$ bulk `arena_reset` that rewinds the cursor without freeing the backing buffer, and `arena_free` that releases the backing allocation once.
1. **Scope Boundaries**:
   1. Reclaiming individual slots while sibling allocations stay live belongs to [Single-Arena Object Slab Allocator](e10d642_object_slab_allocator.md).
   1. Growing across multiple chained backing buffers belongs to [Growing Slab Across Two Arenas](f7d7a47_standalone_multi_arena_slab.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Acquire and release the single backing allocation strictly through `boot_alloc` / `boot_free`, guarding size and padding arithmetic against `size_t` overflow.
1. **Core systems invariants**:
   1. **Disjoint aligned slices**: Every returned pointer satisfies `((uintptr_t)ptr % align) == 0` (or offset alignment from an aligned base) and never overlaps any other active slice from the current epoch.
   1. **Atomic failure**: Zero-size, invalid-alignment (non-power-of-two), or oversized requests (including alignment padding) fail cleanly without advancing the cursor or disturbing prior slices.
   1. **Epoch lifetime on reset**: After `arena_reset`, all pointers handed out in earlier epochs become invalid by contract while the single backing allocation is reused with zero new `boot_alloc` calls.
1. **Design choices**:
   1. Compare computing alignment padding on the integer byte offset (`(offset + align - 1) & ~(align - 1)`) versus aligning raw `uintptr_t` addresses, and state what base-buffer alignment guarantee `malloc` provides in ISO C17.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Bump/linear arena allocation ($O(1)$ cursor bump, zero per-allocation metadata overhead), natural alignment and padding holes (`_Alignof`, `max_align_t`), region/epoch-based lifetimes vs. per-object lifetimes, and CPython's compiler/AST arena (`Python/pyarena.c`).
1. **First prediction**: An 8-byte arena starts at a 4-byte-aligned base address. The first request consumes 1 byte; the second requests a 4-byte integer with 4-byte alignment. Which offset must the second slice start at, how many padding bytes are skipped, and does a subsequent 2-byte request fit?
1. **Follow-up case**: After `arena_reset`, a new request returns the exact same pointer address as an earlier slice. Why is reusing that address safe only under an epoch-based ownership contract, and why does CPython use an arena (`PyArena`) for AST nodes during compilation instead of reference counting each AST node?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Start with initialization, destruction, and unaligned byte slices (`align = 1`), checking non-overlap, exact fit, and exhaustion using [bootlib's counters](../vendor/bootlib/bootlib.h).
   1. Add power-of-two alignment validation and padding math, testing a typed `_Alignof` allocation after an odd-sized byte slice under UBSan.
   1. Add `arena_reset` and verify a second epoch reuses the buffer with zero additional backing allocations.
1. **File touchpoints**:
   1. `src/utils/arena.h` and `src/utils/arena.c` (standalone allocator module)
   1. `tests/test_arena.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Initialization failure (`boot_set_fail_alloc_after`), zero-size and non-power-of-two alignment rejection, non-overlap pattern check, exact fit with padding, and exhaustion caused purely by alignment padding.
   1. Valid aligned typed reads/writes under `-fsanitize=address,undefined` and multi-epoch reuse after `arena_reset` with exactly one `boot_alloc` call.
1. **Zero-Leak Guarantee**: Destroying the arena releases the backing block once, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just coverage`, `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Randal E. Bryant, David R. O'Hallaron — *Computer Systems: A Programmer's Perspective* (Pearson, 3rd Ed, 2015)](../resources/bryant_2015_computer_systems.pdf): Chapter 9 (§9.9.1 & §9.9.3), covering `malloc` base alignment guarantees, payload alignment, and non-overlap invariants.
   - [Region-Based Memory Management (Arena Allocation)](https://en.wikipedia.org/wiki/Region-based_memory_management): Bump pointer mechanics, $O(1)$ bulk deallocation, and epoch lifetimes.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Python/pyarena.c`](https://github.com/python/cpython/blob/main/Python/pyarena.c): How CPython's compiler allocates all AST nodes from a bump arena and frees the entire parse phase in one reset (`just cpython-search "PyArena" pyarena`).

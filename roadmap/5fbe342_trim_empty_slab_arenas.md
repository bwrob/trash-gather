# Milestone: Detach Empty Slab Arenas

**ID:** `5fbe342`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Use pointer-to-pointer traversal to unlink empty arenas from the standalone slab and return their backing allocations.\
**Prerequisites:** [Growing Slab Across Two Arenas](f7d7a47_standalone_multi_arena_slab.md)

______

## 1. Objective & Technical Scope

1. Add an explicit trim operation to the standalone growing slab. Traverse its singly linked chain while tracking the pointer that currently refers to each arena.
1. Release only arenas with no live slots. Leave automatic trimming policies and VM integration outside this exercise.

______

## 2. Architectural Design & Invariants

1. The link to the current arena can be the allocator's head pointer or the previous arena's next pointer. Use the same unlink contract in both cases.
1. Detaching an arena preserves every other arena, its live slot addresses, and its free-slot state. Remove any allocation hints that refer to the detached arena before releasing its backing memory.
1. The next traversal step uses a link owned by still-live storage. A trim that finds nothing to release preserves the allocator state.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Draw three arenas. The first and last are empty, and the middle has one live slot. Which pointer variable must change at each removal?
1. **Follow-up case**: Two empty arenas are adjacent. Which link should traversal examine after removing the first so that it still visits the second?

______

## 4. Implementation Steps & Touchpoints

1. Start with a two-arena fixture and trim the empty head while keeping a live slot in the other arena.
1. Apply the same pointer-to-pointer traversal to removal in the middle and at the tail. Check that the pointer to the link remains usable after detaching the current arena.
1. Test allocating again after trimming all arenas. Use the existing growing-slab tests as the starting point.

______

## 5. Verification & Acceptance Criteria

1. Cover an empty chain, no eligible arenas, removal at the head, middle, and tail, adjacent removals, and removal of every arena. Verify that surviving addresses and values remain valid.
1. Observe the drop in backing memory through bootlib. Verify allocation after a full trim and `boot_all_freed()` after teardown. Run the project gates.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.13, describes explicit free lists. Compare a link in free storage with a link that refers to an entire arena.
1. **After the first trim**: Compare the live-slot and backing-allocation invariants with [Growing Slab Across Two Arenas](f7d7a47_standalone_multi_arena_slab.md).

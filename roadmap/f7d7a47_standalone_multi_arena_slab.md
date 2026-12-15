# Milestone: Growing Slab Across Two Arenas

**ID:** `f7d7a47`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Grow the standalone slab by attaching another arena without moving any live slot.\
**Prerequisites:** [Single-Arena Object Slab Allocator](e10d642_object_slab_allocator.md)

______

## 1. Objective & Technical Scope

1. Start with one tiny slab arena. When all slots are occupied, attach a second arena so allocation can continue. Reuse an available slot from either arena before requesting more backing storage.
1. Keep the exercise allocator-only. Empty arenas stay owned by the allocator until destruction.
1. Returning an empty arena during execution is a follow-up in [Detach Empty Slab Arenas](5fbe342_trim_empty_slab_arenas.md).

______

## 2. Architectural Design & Invariants

1. Previously returned slots retain their addresses and contents when a new arena is attached. Returning a slot affects the arena that owns it.
1. A failed backing allocation leaves the old arenas and their live slots usable. A multi-step grow operation must publish only a fully initialized arena.
1. Choose an ownership lookup that works for separate C allocations. Begin with a simple correct lookup; pointer masking and faster lookup are later exercises.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Two slots fill the first arena and a third request creates another. If the first slot is then released, where can the next request be served without allocating more memory?

______

## 4. Implementation Steps & Touchpoints

1. Force growth with tiny arenas and keep the original slots live. Test return and reuse in the older arena.
1. Inject failure at the growth boundary, then release the old slots and verify that the allocator is still usable.

______

## 5. Verification & Acceptance Criteria

1. Test first growth, stable addresses and contents, reuse in either arena without growth, failure during growth, and destruction of both backing blocks.
1. Verify backing allocation counts across the boundary and `boot_all_freed()` after teardown.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.9, gives a general contrast between allocating from existing capacity and acquiring more backing memory.
1. **After the growth test**: Compare the failure state with the [single-arena slab](e10d642_object_slab_allocator.md).

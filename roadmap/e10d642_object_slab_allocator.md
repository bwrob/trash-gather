# Milestone: Single-Arena Object Slab Allocator

**ID:** `e10d642`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Scale the two-slot exercise to one fixed-size slab with a free list for reusable object-header slots.\
**Prerequisites:** [Two-Slot Allocation Pool](9eef802_two_slot_allocation_pool.md), [Hybrid Reference Counting & Cycle Collection Runtime](393f420_hybrid_gc_runtime.md)

______

## 1. Objective & Technical Scope

1. Replace the two-slot occupancy scan with a free list for many equally sized slots capable of holding an `object_t` header. Start with a tiny slab you can inspect by hand before trying a larger buffer.
1. Keep the allocator standalone. Objects retain their current production allocation path until VM integration.

______

## 2. Architectural Design & Invariants

1. Capacity comes from the actual aligned size of a slot and the available storage. A live slot is owned by one client and is absent from the free list.
1. Each free slot is reachable once from the free list. Acquiring one of those slots and returning a valid live slot require no backing allocation. An exhausted slab returns failure.
1. If free-list metadata shares a slot with an object, access it as allocator state only while the slot is free. The first exercise uses only slots returned by this slab and released once per acquisition.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Four slots are occupied and the middle two are returned in different operations. What must be true of the next two acquisitions, regardless of which free slot is offered first?
1. **Follow-up case**: If the slab changes the bytes in a slot to record its free state, who is allowed to read those bytes now?

______

## 4. Implementation Steps & Touchpoints

1. Carry the reuse tests from the two-slot exercise to a four-slot slab. Compare an external free-slot table with an intrusive free list that stores its links in free slots. Sketch what owns each slot's bytes before and after release.
1. Test aligned object-header slots and deliberately exhaust the slab. Compare availability and backing allocation counts with the earlier pool before scaling up.

______

## 5. Verification & Acceptance Criteria

1. Verify alignment, uniqueness, exhaustion, arbitrary-order release, and recovery of all capacity after release. Include initialization failure and a leak check after destroying the backing block.
1. Use bootlib to distinguish slot requests from backing allocations. Count both before drawing a conclusion about cost.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.13, explains the state an explicit free list represents.
1. **After the first reuse trace**: Compare with [Two-Slot Allocation Pool](9eef802_two_slot_allocation_pool.md). Identify the cost of finding a free slot in each design.

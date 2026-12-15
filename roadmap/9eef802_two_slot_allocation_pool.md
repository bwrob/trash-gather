# Milestone: Two-Slot Allocation Pool

**ID:** `9eef802`\
**Status:** Planned\
**Difficulty:** 1 / 5\
**Focus:** Reuse one of two equal-size slots while the other slot stays allocated.\
**Prerequisites:** [Bump Arena Alignment & Reset](1978f7e_bump_arena_alignment_and_reset.md)

______

## 1. Objective & Technical Scope

1. Reserve room for two equally sized and aligned records from one arena. Allow each slot to be acquired and returned on its own.
1. Use a simple occupancy record kept outside the slots for this exercise. Identify released slots by index to keep the first version focused on lifetime and reuse.

______

## 2. Architectural Design & Invariants

1. Each live slot has one active allocation. Acquisition reports exhaustion while both are occupied and changes neither slot on failure.
1. Returning one slot makes only that slot available. Returning an out-of-range slot or returning a slot that is already free is rejected.
1. Release the backing arena only after clients have stopped using both slots. Reset is unnecessary to reuse a slot.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Slots A and B contain distinct values. Return A and acquire another slot. Which slot must the new request receive, and what should B still contain?

______

## 4. Implementation Steps & Touchpoints

1. Reserve the two slots and test that a third request fails. Then make release of a single slot observable through successful reacquisition.
1. Add a second pattern and test that reacquiring A has no effect on B.

______

## 5. Verification & Acceptance Criteria

1. Fill both slots, check exhaustion, return either slot, reacquire it, and verify the other record. Reject invalid indices and return of an already free slot.
1. Check that repeated reuse creates no new backing allocations and that teardown passes `boot_all_freed()`.

______

## 6. Recommended Reading & External References

1. **Before implementation**: Revisit the ownership rule in [Bump Arena Alignment & Reset](1978f7e_bump_arena_alignment_and_reset.md). Identify the one lifetime rule this exercise changes.
1. **After the first reuse test**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.13, introduces explicit free lists for comparison with the two-slot occupancy record.

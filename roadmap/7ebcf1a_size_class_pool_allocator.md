# Milestone: Multi-Size-Class Pool Allocator

**ID:** `7ebcf1a`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Route small requests to two block sizes and measure the padding cost before adding more classes.\
**Prerequisites:** [Multi-Arena Slab Integration for VM Object Headers](f682854_multi_arena_slab_chaining.md)

______

## 1. Objective & Technical Scope

1. Build a standalone size-class exercise with two block sizes. Route small requests to the smallest fitting class and send larger requests to the tracked backing allocator.
1. Keep size-aware release for this step. Start with one pool per class; defer broad VM payload migration and pointer-only release until the size-class behavior is verified.

______

## 2. Architectural Design & Invariants

1. Every returned pooled block has sufficient size and alignment. Payload capacity rounded up to a class is separate from the byte count requested by the caller.
1. A returned block goes to the same pool or fallback that supplied it. Reusing one class cannot overwrite a live block in another class.
1. Exhaustion of a class or failure of a large fallback allocation leaves earlier allocations usable. Teardown returns all owned backing memory after clients have released their blocks.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: For example, try classes of 16 and 32 bytes. A caller requests 17 bytes. How much capacity must the pool reserve, and how many of those bytes were requested by the caller?
1. **Follow-up case**: One class fills up while the other has a free slot. What should the allocator promise to the next request for the full class?

______

## 4. Implementation Steps & Touchpoints

1. Start with size-to-class mapping and exact-boundary requests. Reuse the slot invariants from the standalone slab for one class, then add the second.
1. Add the large-request fallback and check release for both pooled and fallback allocations. Compare requested bytes and retained capacity under the same small workload before considering more classes.

______

## 5. Verification & Acceptance Criteria

1. Check requests just below, equal to, and just above a class boundary. Verify reuse in both classes, exhaustion, a larger fallback request, and injected backing failure.
1. Verify `boot_all_freed()` after teardown and run the project gates. Record internal padding and backing allocation counts separately.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.14, explains segregated free lists and size classes.
1. **After measuring the two classes**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.4, gives terms for interpreting reserved storage and internal fragmentation.

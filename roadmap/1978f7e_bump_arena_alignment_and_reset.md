# Milestone: Bump Arena Alignment & Reset

**ID:** `1978f7e`\
**Status:** Planned\
**Difficulty:** 1 / 5\
**Focus:** Make the fixed-buffer arena serve aligned requests and reuse its storage after all its slices expire.\
**Prerequisites:** [Fixed-Buffer Bump Arena](cc62f77_fixed_buffer_bump_arena.md)

______

## 1. Objective & Technical Scope

1. Make one typed allocation fit after a single byte allocation, using the type's alignment on the current target. Support fundamental alignment; make unsupported requests fail explicitly.
1. Add a reset for the case where the caller has finished using every slice. Keep one backing buffer and leave individual frees for the next milestone.

______

## 2. Architectural Design & Invariants

1. Account for padding when deciding whether a request fits. The returned range must have the requested alignment and remain within the buffer. A failure changes neither existing storage nor the cursor.
1. After reset, every earlier slice is invalid under the arena contract. Reusing the same address can be correct even though the old slice may no longer be used.
1. Reset preserves the backing allocation. Destruction frees the original allocation.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: On a target where a type requires four-byte alignment, imagine the arena begins at an aligned address and the first request consumes one byte. Which offset can the typed request start at, and how much space does the gap consume?
1. **Follow-up case**: After a reset, a new slice has the same address as a previous one. Which lifetime does the caller now have permission to use?

______

## 4. Implementation Steps & Touchpoints

1. Measure the alignment of the chosen type with `_Alignof` and test a typed request after an odd-size byte request.
1. Test exhaustion caused by padding. Add reset and verify that a second round of allocations uses the same backing block.

______

## 5. Verification & Acceptance Criteria

1. Verify valid aligned access under UBSan, non-overlap, exact fit including padding, unsupported alignment, and unchanged cursor on failure.
1. Drop all prior slices before reset in tests. Verify reuse without another backing allocation and `boot_all_freed()` after destruction.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.3, describes payload alignment and non-overlap requirements.
1. **After the first run**: Compare your measured type alignment with the simulated offsets in the prediction.

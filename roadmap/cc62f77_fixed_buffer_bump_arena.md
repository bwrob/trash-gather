# Milestone: Fixed-Buffer Bump Arena

**ID:** `cc62f77`\
**Status:** Planned\
**Difficulty:** 1 / 5\
**Focus:** Allocate one backing buffer, hand out disjoint byte ranges, and release the whole buffer once.\
**Prerequisites:** [Learning-Friendly Modern Tooling & Safety Infrastructure](d9c6780_learning_friendly_setup.md)

______

## 1. Objective & Technical Scope

1. Build a standalone arena that gets one fixed-size backing buffer through the project's tracked allocation path. Make two byte requests, write a different pattern into each, and release the buffer at destruction.
1. Accept positive-size byte requests. Leave reset, typed allocations, individual frees, and growth for later exercises.

______

## 2. Architectural Design & Invariants

1. A successful request reserves unused bytes within the backing allocation. The requested range remains available until destruction.
1. Initialization can fail. A zero-size or oversized request fails without changing the amount of storage already used or affecting previous slices.
1. The arena owns the original backing pointer. The client can write into a returned slice, and destruction releases the backing allocation once.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Draw eight bytes. Allocate three bytes, then four. How many bytes remain, and which of the earlier bytes would a request for two be allowed to change?

______

## 4. Implementation Steps & Touchpoints

1. Start with one backing allocation and one byte range. Add a second range once you can point out both boundaries on paper.
1. Add exact-fit and exhaustion cases. Verify one backing allocation using [bootlib's counters](../vendor/bootlib/bootlib.h) around the isolated exercise.

______

## 5. Verification & Acceptance Criteria

1. Test successful initialization, injected initialization failure, non-overlap, exact fit, a request larger than the capacity, and an unchanged arena after exhaustion.
1. Verify one backing allocation for the successful sequence and `boot_all_freed()` after destruction. Run the project gates.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.1, reviews what `malloc` returns and which pointer `free` accepts.
1. **After the first test**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.3, provides allocator correctness and usage requirements for comparison.

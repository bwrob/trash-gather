# Milestone: Page-Aligned PyMalloc with Bitmask Pool Recovery

**ID:** `a929415`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Recover a pool allocation’s owner and size class without a caller-supplied size. Compare an aligned-address shortcut with a portable ownership lookup.\
**Prerequisites:** [Multi-Size-Class Pool Allocator](7ebcf1a_size_class_pool_allocator.md)

______

## 1. Objective & Technical Scope

1. Extend the size-class allocator so a caller can release a valid allocation without supplying its size. Distinguish allocations from pools and from the system fallback.
1. Practice recovering a pool base with an address mask on a verified flat-address target that supports the required alignment. Use 4 KiB as a pool size for the exercise, independent of OS page size. Preserve a portable ownership path on targets where the shortcut's assumptions do not hold.
1. Keep allocation instrumentation intact and use only pointers returned by this allocator in its deallocation API.

______

## 2. Architectural Design & Invariants

1. Determine ownership before interpreting a masked address as a header. An address inside the overall arena envelope, by itself, is insufficient to identify a live allocation or a specific arena.
1. Pooled blocks satisfy their alignment and lie after the header. Each valid block is returned to its original owner. Each allocation from the system fallback is returned through that fallback.
1. Core ownership lookup operates without ordering unrelated C pointers. Label any flat-address integer conversion and address-ordering assumptions in the target-specific experiment.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Two pointers have the same low address bits, but only one belongs to a pool. What evidence is needed before reading the guessed header address?
1. **Follow-up case**: Two arenas bracket a system allocation in address order. Explain why checking the minimum and maximum arena addresses cannot identify the correct owner.
1. **CPython Reality Check (`obmalloc.c`)**: Inspect CPython's 3-tier **Arena (256 KiB) $\to$ Pool (4 KiB) $\to$ Block** hierarchy and `address_in_range()` (`just cpython-search "address_in_range" obmalloc`). How does CPython safely confirm a pointer belongs to a PyMalloc arena before trusting `POOL_ADDR(p)`?

______

## 4. Implementation Steps & Touchpoints

1. First recover ownership through explicit metadata and verify pooled and fallback release without a caller-supplied size.
1. On a suitable target, add the aligned-address experiment. Compare it with the original lookup and keep mixed-size allocation and release behavior identical.
1. Measure the effect of metadata, alignment overhead, and lookup on a representative workload before routing new runtime allocations through the allocator.

______

## 5. Verification & Acceptance Criteria

1. Check mixed size classes, system fallback, multiple disjoint arenas, pool reuse, and allocation failure. On a target with the alignment shortcut, cross-check every recovered pool against the metadata lookup.
1. Preserve allocation instrumentation, verify `boot_all_freed()` after teardown, and run the project gates. Record target assumptions and measured trade-offs in the lesson.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Randal E. Bryant, David R. O'Hallaron — *Computer Systems: A Programmer's Perspective* (Pearson, 3rd Ed, 2015)](../resources/bryant_2015_computer_systems.pdf): Chapter 9 (Virtual Memory, §9.6 Address Translation & TLBs, §9.9 Dynamic Memory Allocation), explaining page-aligned boundaries, memory fragmentation, and pointer address masking.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 2 (Objects, Functions, and Types, §Alignment) and Chapter 6 (§Standard Allocator Functions, `aligned_alloc`), covering page boundaries, memory alignment, and pointer masking.
   - [Jens Gustedt — *Modern C* (Manning Publications, 3rd Ed, 2023)](../resources/gustedt_2023_modern_c.epub): Level 2, Chapter 13 (Storage, §13.5 Digression: A Machine Model), detailing MMU pages, hardware cache line alignment, and pointer bitmask operations.
   - [Virtual Memory Page Alignment and POSIX memalign](<https://en.wikipedia.org/wiki/Page_(computer_memory)>): Allocating page-aligned heap memory (`posix_memalign`) and hardware memory boundaries.
   - [Bitmask Address Arithmetic for Header Recovery](<https://en.wikipedia.org/wiki/Mask_(computing)>): Using `ptr & ~0xFFF` to recover 4 KB pool headers in O(1) time without lookup tables.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Objects/obmalloc.c Pool Address Bitmasking](https://github.com/python/cpython/blob/main/Objects/obmalloc.c): The exact production code CPython uses to resolve pool headers from arbitrary object pointers.
   - [CPython Memory Management Architecture Overview](https://docs.python.org/3/c-api/memory.html): How PyMalloc arenas, pools, and blocks layer atop system memory allocators.

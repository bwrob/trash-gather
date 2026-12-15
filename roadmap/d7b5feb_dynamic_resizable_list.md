# Milestone: Dynamic Resizable List Mutations

**ID:** `d7b5feb`\
**Status:** In Progress\
**Difficulty:** 1 / 5\
**Focus:** Grow and mutate a list while preserving element order and ownership. Aim for amortized $O(1)$ append.\
**Prerequisites:** [Polymorphic Sequence Length Protocol](b81f9a7_polymorphic_sequence_length.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Add `list_append()`, `list_insert()`, and `list_pop()`. Preserve the order of unaffected elements. Append and insert report success or failure. Start with non-negative insertion and removal positions. Pop returns the removed item or `NULL` for an invalid index.
1. **Scope Boundaries**:
   - Extend mutation indices only after the [negative-index exercise](b0c1d8b_python_sequence_negative_indexing.md).
   - Dynamic slicing and sub-views are deferred to `c44db02_dynamic_slices_and_byte_buffers.md`.
   - In-place sorting is deferred to `3f1132d_rich_comparisons_and_sorting.md`.

______

## 2. Architectural Design & Invariants

1. **Core Systems Invariants**:
   - Every element occupies a valid slot and unused storage adds no logical elements.
   - Successful append or insert gives the list its own reference to the item. A successful pop transfers the list's reference to the caller.
   - If growth fails, preserve the list's length, order, and ownership and leave all existing storage reachable.
   - Verify that both the new element capacity and its byte size fit in `size_t` before using them. Publish the new buffer and capacity only after growth succeeds.
1. **Design choices**: Sketch how to represent logical length and allocated space. Decide when to reserve more space and how to keep successful and failed mutations observable through the same list handle.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: A list contains `[A, B]` and has room for exactly two elements. An attempt to append `C` fails during allocation. What should the caller observe about the list and the three objects immediately afterward?
1. **Follow-up case**: Insert an item at the front of a list that already has spare room. Draw the occupied slots before and after the operation and identify any source and destination ranges that share slots.

<details>
<summary>Design hints for after your sketch</summary>

- A representation with length, capacity, and a pointer to a separate buffer lets you compare the copying cost of growing by one slot with growing by a fixed factor.
- If you use `realloc`, a failed nonzero-size request leaves the original allocation live. Identify where its address is still stored at that point.
- C's `memmove` supports overlapping ranges. Compare it with the overlap requirements of `memcpy` once you know which slots are involved.

</details>

______

## 4. Implementation Steps & Touchpoints

1. **First micro-loop**: Sketch and implement append. Verify order and ownership with spare room, then probe success and failure when growth is required.
1. **Later micro-loops**: Add insert and verify order and index handling. Add pop and verify the returned item's lifetime after removal.
1. **File Touchpoints**:
   - Runtime: [list interface](../src/vm_objects/list.h) and [list implementation](../src/vm_objects/list.c).
   - Tests: [list tests](../tests/test_list.c).

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Verify appends from empty list up to 1,000 elements, mid-list order, and invalid index popping. Probe growth arithmetic near `SIZE_MAX` without attempting a huge allocation. Inject a growth failure and verify the original buffer, size, capacity, and live references remain usable.
1. **Zero-Leak Guarantee**: Verify full deallocation of grown dynamic lists via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly with zero warnings.
1. **Milestone Completion & Lesson Extraction**: Upon green tests and zero leaks, update status to `Completed` in this writeup and `✅ Completed` in `roadmap/README.md`, update Mermaid node styling to `:::completed`, and generate the educational lesson in `lessons/`.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Nystrom — *Crafting Interpreters* (Genever Benning, 2021)](../resources/nystrom_2021_crafting_interpreters.pdf): Chapter 14 (Chunks of Bytecode, §14.2 Dynamic Arrays), detailing geometric capacity growth, amortized O(1) allocation pacing, and buffer reallocation safety.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 6 (Dynamically Allocated Memory, §Standard Allocator Functions), explaining `realloc` error handling without leaking original pointers and memory lifecycle states.
   - [Dynamic Array Amortized Complexity Analysis](https://en.wikipedia.org/wiki/Dynamic_array): Mathematical proof of amortized O(1) appends under geometric capacity scaling.
   - [ISO C realloc and memmove Semantics](https://en.cppreference.com/w/c/memory/realloc): Safe memory reallocation patterns and using memmove for overlapping buffer shifts.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython listobject.c Growth Factor Formula](https://github.com/python/cpython/blob/main/Objects/listobject.c): Analysis of Python's over-allocation formula `new_allocated = (size_t)newsize + (newsize >> 3) + (newsize < 9 ? 3 : 6)`.
   - [SEI CERT C MEM30-C: Avoid Using Stale Pointers](https://wiki.sei.cmu.edu/confluence/display/c/MEM30-C.+Do+not+access+freed+memory): Handling pointer invalidation hazards when realloc moves heap memory buffers.

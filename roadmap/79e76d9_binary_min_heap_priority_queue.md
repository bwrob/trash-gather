# Milestone: Binary Min-Heap & Priority Queue

**ID:** `79e76d9`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Implement an array-backed binary min-heap (`heap_t` / `heapq`-style operations) supporting $O(\log n)$ push and pop, $O(1)$ peek, and $O(n)$ bottom-up Floyd heapify with fallible comparisons.\
**Prerequisites:** [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement binary min-heap operations over a contiguous dynamic array of `object_t *` (or a dedicated `HEAP` / `list_t`-backed API): `heap_push`, `heap_pop`, `heap_peek`, and in-place `heap_heapify`.
   1. Maintain the min-heap invariant using `sift_up` (bubble up) and `sift_down` (percolate down) driven by the fallible three-way ordering protocol.
   1. Support top-$k$ / heapsort extraction patterns while preserving exact reference-count ownership on every push, pop, and rollback.
1. **Scope Boundaries**:
   1. Indexed decrease-key priority queues (for Dijkstra's algorithm) and Fibonacci/pairing heaps are outside this exercise.
   1. Stable sorting of arbitrary sequences belongs to [Stable Bottom-Up Merge Sort](d55e7a5_stable_bottom_up_merge_sort.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Reuse the fallible ordering protocol from [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md) and the dynamic array growth / ownership model from [Dynamic Resizable List Mutations](d7b5feb_dynamic_resizable_list.md).
   1. Never leak or double-decref elements when an ordering comparison fails mid-sift.
1. **Core systems invariants**:
   1. **Implicit complete binary tree layout**: For 0-based index `i`, `parent(i) = (i - 1) / 2` (for `i > 0`), `left(i) = 2 * i + 1`, and `right(i) = 2 * i + 2`.
   1. **Heap-order property**: For every valid child index `c`, `compare(data[parent(c)], data[c]) <= 0`.
   1. **Refcount invariance on internal swaps**: Swapping two slots inside `sift_up` or `sift_down` permutes existing pointers without altering any element's reference count.
   1. **Failure containment**: If a comparison fails during `heap_push` (e.g., an incomparable object is pushed), restore the heap without leaking the incoming element or corrupting existing elements.
1. **Design choices**:
   1. Decide whether to expose `heapq`-style functions operating directly on a `list_t` (mirroring Python's `heapq` module) or a dedicated `heap_t` wrapper type. Compare type-safety against reuse of list GC traversal.
   1. Compare hole-shifting (`tmp = data[i]`, shift parents/children down, write `tmp` once) against repeated full swaps in `sift_up` / `sift_down`.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Implicit complete binary trees in contiguous arrays, $O(\log n)$ sift operations, Floyd's $O(n)$ bottom-up `heapify` (and why summing node heights yields linear rather than $O(n \log n)$ time), and cache-friendly parent-child traversal.
1. **First prediction**: Why does bottom-up `heapify` start at index `(count / 2) - 1` and walk down to `0`, rather than calling `sift_up` from `1` to `count - 1`? What is the asymptotic difference?
1. **Follow-up case**: During `heap_pop`, you save `data[0]`, move `data[count - 1]` into `data[0]`, decrement `count`, and call `sift_down(0)`. What must happen when `count` was `1` before the pop, and why must you avoid reading `data[0]` after decrementing?
1. **CPython Reality Check**: Inspect CPython's `Modules/_heapqmodule.c` (`just cpython-search "_siftup" _heapqmodule`). Why does CPython's Floyd sift-down push the hole all the way to a leaf (1 comparison per level instead of 2) and then bubble up once, and why does that matter far more when element comparisons are polymorphic VM calls?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Implement `sift_up` and `heap_push`, verifying min-element extraction on ascending, descending, and duplicate inputs.
   1. Implement `sift_down` and `heap_pop`, checking empty-heap, single-element, and two-element edge cases.
   1. Implement bottom-up `heap_heapify` and verify that popping all elements yields sorted order.
   1. Add adversarial tests for incomparable elements, `NaN`, and allocation failure during push growth.
1. **File touchpoints**:
   1. `src/vm_objects/heap.h` and `src/vm_objects/heap.c` (or list-based helpers in [src/vm_objects/list.c](../src/vm_objects/list.c))
   1. [src/vm_objects/object.h](../src/vm_objects/object.h)
   1. `tests/test_heap.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Heap-property checker helper asserting `parent <= child` across the entire array after every operation.
   1. Heapsort equivalence: push or heapify random, sorted, reverse-sorted, and all-duplicate sequences, then pop all elements and verify non-decreasing order.
   1. Edge cases: peek/pop on empty heap, single-element push/pop, two-element swap, and incomparable element rejection.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` during `heap_push` growth.
1. **Zero-Leak Guarantee**: All heap storage and contained elements are released cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Chapter 9 (Priority Queues and Heapsort, §9.3–§9.4), detailing implicit binary heap indexing, `sift_up`/`sift_down`, and bottom-up heap construction.
   - [Python `heapq` Module Documentation](https://docs.python.org/3/library/heapq.html): Specification of Python's list-backed binary min-heap protocol and invariants.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Modules/_heapqmodule.c`](https://github.com/python/cpython/blob/main/Modules/_heapqmodule.c): Production C implementation including the subtle `_siftup` / `_siftdown` hole-shifting optimization.
   - [d-ary Heaps and Cache Locality](https://en.wikipedia.org/wiki/D-ary_heap): Why 4-ary heaps often outperform binary heaps on modern CPU caches by trading comparisons for shallower tree depth.

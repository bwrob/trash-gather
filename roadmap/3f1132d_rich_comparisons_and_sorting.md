# Milestone: Rich Comparisons & In-Place List Sorting

**ID:** `3f1132d`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Define value equality and fallible ordering before using them to sort a list.\
**Prerequisites:** [Dynamic Resizable List Mutations](d7b5feb_dynamic_resizable_list.md), [Immutable ASCII String Object](e67154d_immutable_ascii_string_object.md)

______

## 1. Objective & Technical Scope

1. Implement value equality for core numeric, string, and sequence types. Define how values of different numeric kinds compare before using equality for dictionary keys.
1. Add three-way ordering and in-place list sorting (e.g., insertion sort or quicksort). Stable $O(n \log n)$ merging belongs to [Stable Bottom-Up Merge Sort](d55e7a5_stable_bottom_up_merge_sort.md); sorted lookup belongs to [Binary Search & Bisection](d459a26_binary_search_and_bisection.md).

______

## 2. Architectural Design & Invariants

1. Keep equality distinct from ordering. An incomparable pair can still be unequal. For an ordering operation, report success or failure separately from the less-than, equal, or greater-than result.
1. Define a boundary for cyclic sequence comparisons. Detect unsupported comparisons and report them consistently without unbounded recursion.
1. Sorting preserves the original references and their ownership. If sorting rejects a list or fails, leave its original order available to the caller.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying DSA Theory**: Strict weak ordering axioms (irreflexivity, antisymmetry, transitivity), why IEEE 754 `NaN` breaks total ordering, and the trade-off between $O(n^2)$ insertion sort (adaptive, in-place, zero allocation) and $O(n \log n)$ comparison sorts. This ordering contract powers [Binary Search & Bisection](d459a26_binary_search_and_bisection.md), [Binary Min-Heap & Priority Queue](79e76d9_binary_min_heap_priority_queue.md), [Stable Bottom-Up Merge Sort](d55e7a5_stable_bottom_up_merge_sort.md), and [Balanced BST (AVL) Ordered Map](f2ecdd8_balanced_bst_avl_ordered_map.md).
1. **First prediction**: Compare an integer at the edge of its range with a nearby floating-point value. What can go wrong if the integer is converted to the float type before checking equality?
1. **Follow-up case**: A list contains an incomparable element. What must be established before handing elements to a C library comparator that returns only a sort order?

______

## 4. Implementation Steps & Touchpoints

1. Implement and verify equality first, including numeric boundaries and nested sequences. Sequence membership and hashing consume this contract.
1. Add ordering with explicit handling of incomparable pairs and unordered floating-point values.
1. Add list sorting and compare candidate algorithms against the failure and ownership contract. Start from the [object interface](../src/vm_objects/object.h) and the [list implementation](../src/vm_objects/list.c).

______

## 5. Verification & Acceptance Criteria

1. Test equal-but-distinct objects, mixed numeric boundary cases, unordered floating-point inputs, lexicographic order, and the documented cycle boundary.
1. Test empty and populated lists, refusal of unsupported input, and reference parity after sorting. Run the project gates and verify `boot_all_freed()`.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 16 (Standard Library, §16.8 Sorting and Searching), explaining `qsort` polymorphic dispatch, function pointer comparators, and comparison invariants.
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Part 3 (Sorting, Chapters 6–8), covering insertion sort, quicksort partitioning mechanics, and three-way comparison predicates.
   - [Jens Gustedt — *Modern C* (Manning Publications, 3rd Ed, 2023)](../resources/gustedt_2023_modern_c.epub): Level 1, Chapter 8 (C Library Functions), detailing standard library search and sort contracts and comparator three-way ordering.
   - [ISO C Standard Library qsort Specification](https://en.cppreference.com/w/c/algorithm/qsort): Comparator function pointer signatures and casting rules for void pointer callbacks.
   - [Python Rich Comparison Protocols](https://docs.python.org/3/reference/datamodel.html#object.__lt__): Three-way comparisons, total ordering, and handling incomparable types.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython listobject.c List Sorting Implementation](https://github.com/python/cpython/blob/main/Objects/listobject.c): How Python manages list sorting and handles callback errors during element comparisons.
   - [Timsort Algorithm Design and Invariants](https://en.wikipedia.org/wiki/Timsort): Adaptive, stable sorting exploiting natural runs in real-world data.

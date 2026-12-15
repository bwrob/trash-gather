# Milestone: Stable Bottom-Up Merge Sort

**ID:** `d55e7a5`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Implement a stable, iterative bottom-up $O(n \log n)$ merge sort for lists with guaranteed worst-case bounds, fallible comparison rollback, and single-allocation scratch buffer management.\
**Prerequisites:** [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement a stable iterative bottom-up merge sort (`list_sort_stable` or upgrading `list_sort`) that runs in worst-case $O(n \log n)$ time and $O(n)$ auxiliary space with zero recursion depth.
   1. Preserve relative order of equal-comparing elements (stability), verifiable via distinct objects with equal keys (for example, `(key, original_index)` tuples or distinct equal numeric objects).
   1. Guarantee atomic rollback: if scratch allocation fails or a comparison errors mid-sort, the original list order and every element's refcount remain intact.
1. **Scope Boundaries**:
   1. Full Timsort galloping mode and dynamic run-stack merge invariants are outside this exercise (though a small-run insertion-sort pass is an optional extension).
   1. Custom `key=` projection functions belong to a future callable/closure milestone.

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Consume the fallible three-way ordering protocol from [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md).
   1. Allocate the auxiliary buffer once via `boot_alloc` (checked for `size_t` overflow) and release it on every exit path.
1. **Core systems invariants**:
   1. **Stability tie-break**: When merging left run `[lo, mid)` and right run `[mid, hi)`, take from the left run whenever `compare(left, right) <= 0` (strictly `<` only would break stability).
   1. **Single-buffer ping-pong or snapshot rollback**: Because a comparison can fail partway through a merge pass, keep a clean way to restore the original permutation on error without mutating any element's reference count.
   1. **Zero recursion stack**: Bottom-up doubling of run width (`width = 1, 2, 4, ...`) handles arbitrarily large lists without risking C call-stack overflow.
   1. **Refcount invariance**: Sorting permutes pointers already owned by the list; no `object_refcount_inc` or `object_refcount_dec` calls are needed during merges.
1. **Design choices**:
   1. Compare copying a snapshot of the original array for rollback vs. pre-validating comparability vs. merging into a staging buffer before committing back to `list->data`.
   1. Compare pure bottom-up merge (`width = 1`) against seeding small runs (e.g., `width = 16`) with stable insertion sort to reduce buffer copies.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Divide-and-conquer vs. iterative bottom-up merging, sort stability, worst-case $O(n \log n)$ guarantees vs. quicksort's $O(n^2)$ adversarial inputs, and buffer ping-ponging to halve copy traffic.
1. **First prediction**: Suppose you sort a list of 2-tuples `[(2, "a"), (1, "b"), (2, "c"), (1, "d")]` by their first element. What happens to the relative order of `(2, "a")` and `(2, "c")` if your merge step picks from the right run when `left == right`?
1. **Follow-up case**: An iterative bottom-up merge sort uses a ping-pong buffer swap (`src` and `dst`) after each pass. If the total number of passes is odd, where does the final sorted data live, and what breaks if you forget to copy it back into `list->data`?
1. **CPython Reality Check**: Inspect CPython's `list_sort_impl` (`just cpython-search "list_sort_impl" listobject`). How do Timsort/Powersort improve on pure bottom-up merge sort when real-world data already contains ascending or descending runs, and what problem does "galloping" solve during merges?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Implement the two-run `merge_runs` primitive and test it directly on adjacent sorted subarrays (including odd lengths and equal elements).
   1. Build the bottom-up `width` doubling loop and verify sortedness and stability on lengths `0, 1, 2, 3, 7, 8, 9, 100`.
   1. Add mid-sort comparison failure rollback and scratch-buffer allocation failure tests.
   1. Optionally measure comparisons/runtime against the baseline sort from [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md).
1. **File touchpoints**:
   1. [src/vm_objects/list.h](../src/vm_objects/list.h) and [src/vm_objects/list.c](../src/vm_objects/list.c)
   1. `tests/test_list.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Stability test: distinct objects comparing equal (e.g., distinct `INT(1)` and `FLOAT(1.0)` or tagged pairs) strictly preserve their initial relative order.
   1. Non-power-of-two lengths (`0, 1, 2, 3, 5, 7, 15, 17, 63, 65`) with sorted, reverse-sorted, organ-pipe, and all-equal inputs.
   1. Mid-sort error rollback: inject an incomparable element or `NaN` late in the list and verify the list retains its exact original order after the error returns.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` on the scratch buffer confirming zero leaks and intact original list.
1. **Zero-Leak Guarantee**: Auxiliary merge buffer is always freed on both success and failure, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Chapter 8 (Merging and Mergesort, §8.5 Bottom-Up Mergesort), covering iterative pass doubling and stability.
   - [Merge Sort Stability and Bottom-Up Variants](https://en.wikipedia.org/wiki/Merge_sort#Bottom-up_implementation): Iterative merge passes without recursion stack overhead.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Objects/listsort.txt`](https://github.com/python/cpython/blob/main/Objects/listsort.txt): Tim Peters' design document explaining how natural-run detection and stable merging evolve into Timsort.
   - [Powersort: Nearly-Optimal Adaptive Merge Sort](https://www.wild-inter.net/publications/munro-wild-2018): The modern merge policy adopted by CPython 3.11+ to improve upon Timsort's merge stack.

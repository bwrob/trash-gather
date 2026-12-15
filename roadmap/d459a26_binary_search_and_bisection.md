# Milestone: Binary Search & Bisection

**ID:** `d459a26`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Implement $O(\log n)$ binary search and lower/upper-bound bisection (`seq_bisect_left`, `seq_bisect_right`) on sorted sequences using half-open interval invariants and the fallible ordering protocol.\
**Prerequisites:** [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md), [Sequence Membership & Linear Search](13e2377_sequence_membership_and_search.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement `seq_bisect_left` returning the lowest insertion index `i` in a sorted sequence where all elements before `i` are strictly less than `target`.
   1. Implement `seq_bisect_right` returning the lowest insertion index `i` where all elements before `i` are less than or equal to `target`.
   1. Implement a sorted-sequence membership or exact-lookup helper built on `seq_bisect_left`, propagating ordering errors cleanly when an element is incomparable with `target`.
1. **Scope Boundaries**:
   1. Sorting unsorted inputs belongs to [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md) and [Stable Bottom-Up Merge Sort](d55e7a5_stable_bottom_up_merge_sort.md).
   1. Unsorted linear membership testing belongs to [Sequence Membership & Linear Search](13e2377_sequence_membership_and_search.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Consume the fallible three-way ordering protocol from [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md), distinguishing comparison failure (incomparable types, unordered `NaN`) from a valid index result.
   1. Support both `LIST` and `TUPLE` sequences without mutating elements or reference counts.
1. **Core systems invariants**:
   1. **Half-open search interval `[lo, hi)`**: Maintain `0 <= lo <= hi <= len` on every iteration, with the invariant that the answer lies in `[lo, hi]`, every index `< lo` fails the predicate, and every index `>= hi` satisfies it.
   1. **Overflow-safe midpoint**: Compute `mid = lo + (hi - lo) / 2` so `(lo + hi)` can never overflow `size_t`.
   1. **Strict termination**: Because `lo < hi` implies `lo <= mid < hi`, updating either `lo = mid + 1` or `hi = mid` strictly shrinks `hi - lo` on every step, guaranteeing $\lceil \log_2(n + 1) \rceil$ comparisons.
   1. **Duplicate boundary semantics**: For a range of equal elements `[first, last)`, `bisect_left` returns `first` and `bisect_right` returns `last`, so `bisect_right - bisect_left` equals the duplicate count.
1. **Design choices**:
   1. Decide how to represent fallible index return values in C (for example, `bool seq_bisect_left(const object_t *seq, const object_t *target, size_t *out_index)` vs. signed sentinel codes) so an index of `0` is unambiguous from an error.
   1. Decide whether to accept optional `[lo, hi)` subrange bounds (mirroring Python's `bisect` API) or keep the initial signature to full-sequence bounds.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Binary search loop invariants, half-open intervals `[lo, hi)`, monotone boolean predicates, lower-bound vs. upper-bound bisection, and integer overflow in midpoint calculation.
1. **First prediction**: Suppose a sorted list is `[10, 20, 20, 20, 30]` and `target = 20`. Trace `[lo, hi)` for both `bisect_left` and `bisect_right`—what single comparison operator change (`<` vs. `<=`) separates the two algorithms?
1. **Follow-up case**: A sorted list contains `[1, 2, "oops", 4, 5]` and you search for `3`. When does the comparison fail, and what guarantees your loop does not silently return a bogus insertion point?
1. **CPython Reality Check**: Inspect CPython's `internal_bisect_left` (`just cpython-search "internal_bisect_left" _bisectmodule`) to see how it combines `((size_t)lo + (size_t)hi) / 2` with fallible `PyObject_RichCompareBool` error returns.

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Implement `seq_bisect_left` with explicit status/out-parameter reporting and test empty, single-element, below-min, above-max, and interior targets.
   1. Implement `seq_bisect_right` and verify duplicate clusters (`[2, 2, 2]`) and range-count parity (`right - left`).
   1. Add exact sorted lookup built on `seq_bisect_left` and verify error propagation on incomparable elements and `NaN`.
1. **File touchpoints**:
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) and [src/vm_objects/object.c](../src/vm_objects/object.c)
   1. `tests/test_object.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Boundary tests: empty sequence (`len == 0` returns index `0`), single-element sequence (`<`, `==`, `>`), target smaller than all elements, target larger than all elements.
   1. Duplicate stress: all-equal sequences and clustered duplicates verifying `bisect_left <= bisect_right`.
   1. Fallible ordering tests: incomparable type at midpoint and `NaN` values return error cleanly without corrupting state.
   1. Comparison count bound: verify a large sorted sequence completes in logarithmic comparisons (not linear scan).
1. **Zero-Leak Guarantee**: Bisection allocates zero heap memory and performs zero refcount mutations, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Chapter 2 (§2.6 Examples of Algorithm Analysis) and Chapter 12 (§12.4 Binary Search), analyzing logarithmic search bounds and invariant proofs.
   - [Python `bisect` Module Documentation](https://docs.python.org/3/library/bisect.html): Canonical specification of `bisect_left` and `bisect_right` insertion-point semantics.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Modules/_bisectmodule.c`](https://github.com/python/cpython/blob/main/Modules/_bisectmodule.c): Production C implementation handling fallible rich comparisons during binary search.
   - [Nearly All Binary Searches and Mergesorts are Broken (Joshua Bloch)](https://research.google/blog/extra-extra-read-all-about-it-nearly-all-binary-searches-and-mergesorts-are-broken/): Classic postmortem on midpoint integer overflow in production standard libraries.

# Milestone: Substring Search (Naive & KMP)

**ID:** `b426ce6`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Implement substring search (`str_find`, `str_contains`) on immutable ASCII strings, contrasting naive $O(nm)$ matching against Knuth-Morris-Pratt (KMP) prefix-function matching in $O(n + m)$ time.\
**Prerequisites:** [Immutable ASCII String Object](e67154d_immutable_ascii_string_object.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement `str_find(const object_t *haystack, const object_t *needle)` returning the 0-based index of the first occurrence of `needle` in `haystack`, or `-1` if absent (with empty `needle` matching at index `0`).
   1. Build the KMP prefix function (failure table $\pi$) so pathological repetitive inputs (such as `"aaaa...ab"` in `"aaaa...aa"`) run in worst-case $O(n + m)$ time without backtracking in `haystack`.
   1. Fulfill the string-matching capability deferred from [Sequence Membership & Linear Search](13e2377_sequence_membership_and_search.md).
1. **Scope Boundaries**:
   1. Regular expressions, Unicode/UTF-8 normalization, and multi-pattern matching (Aho-Corasick) are outside this exercise.
   1. String splitting, replacement, and formatting belong to [Dynamic String Builder & Safe Formatting](4911b8b_dynamic_string_builder.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Operate directly on the explicit byte length of `str_t` from [Immutable ASCII String Object](e67154d_immutable_ascii_string_object.md) rather than assuming NUL-terminated scanning, so embedded `'\0'` bytes behave consistently if present.
   1. Track temporary prefix-table allocations through `boot_alloc` / `boot_free` and handle allocation failure explicitly.
1. **Core systems invariants**:
   1. **Prefix-function invariant**: For every pattern index $i \in [0, m)$, $\pi[i]$ is the length of the longest proper prefix of `needle[0..i]` that is also a suffix of `needle[0..i]`.
   1. **Zero haystack backtracking**: During the scan phase, the haystack cursor advances monotonically from `0` to `n`; on a mismatch at pattern index `q > 0`, only `q` falls back to `pi[q - 1]`.
   1. **Edge-case semantics**: An empty pattern (`m == 0`) matches at index `0` (even in an empty haystack); a pattern longer than the haystack (`m > n`) returns `-1` immediately without allocating a prefix table.
   1. **Failure-safe cleanup**: If allocating the $\pi$ table fails, report failure cleanly (or fall back deterministically per the documented contract) with zero memory leaks.
1. **Design choices**:
   1. Compare a naive nested loop against KMP on small patterns (where a fixed stack buffer or naive scan avoids heap allocation) versus large repetitive patterns.
   1. Decide whether to expose an explicit status/out-parameter API when KMP can fail on OOM, or use a documented fallback to naive search when `boot_alloc` returns `NULL`.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Prefix-function automata, amortized $O(m)$ table construction via potential analysis, worst-case $O(nm)$ vs. $O(n + m)$ string matching, and cache behavior of linear scans.
1. **First prediction**: Construct the $\pi$ table by hand for `"ababaca"`. When scanning `"abababaca"` and mismatching at index `5` (`'b'` vs. `'c'`), which pattern index does KMP resume from and why does it never need to re-read characters before index `5`?
1. **Follow-up case**: Why is the inner `while (k > 0 && pattern[k] != pattern[i]) k = pi[k - 1];` loop still $O(m)$ total across the entire table build, even though it is nested inside a `for` loop?
1. **CPython Reality Check**: Compare your KMP matcher with CPython's `Objects/stringlib/fastsearch.h` (`just cpython-search "fastsearch" stringlib`). Why does CPython combine a Boyer-Moore-Horspool bad-character bloom-mask skip with Crochemore-Perrin Two-Way instead of allocating an $O(m)$ KMP prefix table? (Optional extension: implement a Horspool bad-character skip table and benchmark both on prose vs. repetitive inputs.)

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Implement the empty-needle, `m > n`, and single-character edge cases first with a baseline naive matcher to lock down the observable contract.
   1. Implement KMP prefix-table construction (`kmp_build_prefix`) and verify $\pi$ values on overlapping and non-overlapping patterns.
   1. Replace or pair the scan loop with KMP and verify identical results against the naive oracle across adversarial repetitive inputs.
   1. Inject allocation failures into prefix-table allocation and verify clean handling and `boot_all_freed()`.
1. **File touchpoints**:
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) and string implementation in `src/vm_objects/`
   1. `tests/test_string.c` (or `tests/test_object.c`)

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Boundary cases: empty haystack, empty needle, both empty, `needle` longer than `haystack`, match at index `0`, match at final byte, and no match.
   1. Overlapping & repetitive patterns: `"aba"` in `"ababa"`, `"aaab"` in `"aaaaaaaaab"`, and partial matches that repeatedly fall back through multiple $\pi$ links.
   1. Differential check: assert KMP matches the naive reference across a corpus of short binary/ASCII strings.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` confirming zero leaks.
1. **Zero-Leak Guarantee**: All temporary prefix tables are freed before returning, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Chapter 19 (String Searching), comparing brute-force search with KMP finite-state prefix transitions.
   - [Knuth-Morris-Pratt Algorithm Overview](https://en.wikipedia.org/wiki/Knuth%E2%80%93Morris%E2%80%93Pratt_algorithm): Step-by-step derivation of the prefix function and linear-time amortized proof.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Objects/stringlib/fastsearch.h`](https://github.com/python/cpython/blob/main/Objects/stringlib/fastsearch.h): How CPython combines Boyer-Moore-Horspool bad-character skips with Two-Way matching for fast practical substring search.
   - [Crochemore & Perrin — Two-Way String-Matching Algorithm](https://en.wikipedia.org/wiki/Two-way_string-matching_algorithm): Constant-space $O(n + m)$ substring search used in glibc `memmem` and musl.

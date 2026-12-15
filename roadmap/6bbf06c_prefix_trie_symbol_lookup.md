# Milestone: Prefix Trie for Symbols & Command Lookup

**ID:** `6bbf06c`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Implement an ASCII prefix trie (`trie_t`) supporting $O(L)$ exact lookup, insertion, deletion with dead-branch pruning, and prefix enumeration for symbol tables, compiler keywords, and REPL command completion.\
**Prerequisites:** [Immutable ASCII String Object](e67154d_immutable_ascii_string_object.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement a prefix trie mapping ASCII string keys to associated `object_t *` values (or integer command/token IDs) in $O(L)$ time where $L$ is the key length, independent of the number of stored keys.
   1. Support `trie_insert`, `trie_get`, `trie_has_prefix`, `trie_delete` (pruning now-empty suffix branches), and lexicographic prefix collection (`trie_collect_prefix`).
   1. Handle allocation failure during multi-node insertion with complete rollback so no orphaned half-inserted branch leaks.
1. **Scope Boundaries**:
   1. Path-compressed radix trees (PATRICIA / crit-bit tries) and full Unicode code-point branching are outside this exercise (note them as memory-optimization follow-ups).
   1. General hash-table lookup for non-string keys belongs to [Fixed-Capacity Hash Table with Linear Probing](5895af9_hash_maps_and_dictionaries.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Accept ASCII string keys from [Immutable ASCII String Object](e67154d_immutable_ascii_string_object.md) (or `(const char *bytes, size_t len)` spans) and validate characters against the supported alphabet range before indexing.
   1. Track every trie node allocation via `boot_alloc` / `boot_free` and maintain exact reference-count ownership if storing `object_t *` payloads.
1. **Core systems invariants**:
   1. **No dead-leaf invariant**: After `trie_delete` removes a key, any ancestor node (except the root) that has no terminal value and zero remaining children must be freed immediately.
   1. **Prefix-preserving deletion**: Deleting `"car"` when `"carpet"` is also stored clears `"car"`'s terminal marker without removing shared nodes; deleting `"carpet"` frees `'p','e','t'` and stops at `'r'` because `"car"` is terminal.
   1. **Rollback on mid-insert OOM**: If inserting a length-$L$ key allocates $k < L$ new nodes and fails on node $k + 1$, all $k$ newly created nodes must be unlinked and freed before returning failure.
   1. **Deterministic lexicographic order**: Traversing child slots in ascending ASCII order produces all keys sharing a prefix in sorted order without needing a separate sort step.
1. **Design choices**:
   1. Compare a fixed child array (`trie_node_t *children[128]` or printable ASCII `[95]`) against a compact sorted-edge or linked-child representation. Measure bytes per node for 100 short keywords.
   1. Decide how `trie_collect_prefix` reports matches (for example, invoking a caller callback `(const char *key, size_t len, void *value, void *ctx)` vs. returning a list of strings) to keep traversal allocation-minimal.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Digital search trees (tries), $O(L)$ key-length lookup independent of dictionary cardinality $N$, space-time trade-offs of branching factor, shared-prefix compression, and post-order pruning.
1. **First prediction**: Suppose you insert `"gc"`, `"gc_stats"`, and `"gc_sweep"` into a trie, then delete `"gc_stats"`. Which exact nodes are freed, and why must deletion check *both* `is_terminal` and `child_count` as it unwinds?
1. **Follow-up case**: Inserting `"alphabet"` fails with OOM after allocating nodes for `'a'`, `'l'`, `'p'` when `"al"` was already present in the trie. Which nodes must rollback free, and which node must it leave untouched?
1. **CPython Reality Check**: Compare prefix-trie symbol lookup against CPython's hash-based string interning ([String Interning & Pointer-Identity Fast Path](0d95a72_string_interning_identity_pool.md)) and length-switched parser keyword dispatch (`just cpython-search "PyUnicode_InternInPlace" unicodeobject`). When does a trie beat a hash table (prefix queries, ordered completion), and when does interning win (exact identifier equality)?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Implement `trie_new`, `trie_free`, `trie_insert`, and `trie_get` for non-empty ASCII keys, plus the empty-string edge case.
   1. Add mid-insert OOM rollback and verify with `boot_set_fail_alloc_after` that partial branches never leak or corrupt existing prefixes.
   1. Implement `trie_has_prefix` and `trie_collect_prefix` (DFS in ASCII order), verifying lexicographic autocomplete results.
   1. Implement `trie_delete` with dead-branch pruning and verify node-count parity before and after insert+delete pairs.
1. **File touchpoints**:
   1. `src/utils/trie.h` and `src/utils/trie.c` (or `src/vm_objects/`)
   1. `tests/test_trie.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Exact lookup, overwrite of an existing key, missing key that is a prefix of a stored key (`"ca"` when `"cat"` exists), and missing key that extends a stored key (`"cater"` when `"cat"` exists).
   1. Prefix enumeration returning empty set, single match, and multiple matches in strict lexicographic order.
   1. Deletion of leaf key, prefix key, extended key, and absent key, verifying zero orphaned nodes remain.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` at every byte of a multi-character insert.
1. **Zero-Leak Guarantee**: All trie nodes and temporary path buffers are freed cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Chapter 15 (Radix Search, §15.2 Tries and §15.4 Multiway Tries), detailing trie branching, prefix search, and memory footprint trade-offs.
   - [Trie Data Structure Overview](https://en.wikipedia.org/wiki/Trie): Formal complexity analysis of $O(L)$ prefix lookup and pruning invariants.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [Adaptive Radix Tree (ART) — Leis et al. (ICDE 2013)](https://db.in.tum.de/~leis/papers/ART.pdf): How modern in-memory systems shrink trie memory overhead using 4 adaptive node sizes (`Node4`, `Node16`, `Node48`, `Node256`).
   - [CPython Keyword & Parser Token Dispatch](https://github.com/python/cpython/blob/main/Parser/tokenizer/tokenizer.c): Comparing trie-based keyword recognition with length-switched prefix checks in real compilers.

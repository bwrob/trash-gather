# Milestone: Compact Dictionary with Sparse Indices and Dense Entries

**ID:** `d3884b6`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Replace the classic single bucket array with a sparse probe index and a dense array of key-value entries. Preserve insertion order and measure the trade-offs against the classic layout.\
**Prerequisites:** [Dictionary Tombstone Deletion & Dynamic Rehashing](e883213_dict_tombstone_deletion_and_rehashing.md)

______

## 1. Objective & Technical Scope

1. **Learning goal**: Carry the classic dictionary's collision and deletion rules into a two-array layout inspired by CPython's compact combined dictionary.
1. **Established contract**: Keep insertion, lookup, replacement, deletion, and growth behavior. Traverse live entries in insertion order. Updating a key preserves its position, while deleting and reinserting it puts it last.
1. **Scope boundaries**: Keep linear probing for the comparison. Defer CPython's perturbation scheme, key-sharing split tables, and per-size index widths.

______

## 2. Architectural Design & Invariants

1. **Sparse indices**: A probe slot records an empty state, a deleted state, or an index into the entry array. Every live mapping has exactly one reachable probe slot pointing to its live entry.
1. **Dense entries**: Entries own the keys and values. Traversal and garbage collection visit each live pair once and skip holes left by deletions. The relative order of live entries survives a rebuild.
1. **Failure and ownership**: If a grow or rebuild cannot allocate everything it needs, callers can still use the old mapping with the same contents, order, and ownership.
1. **Design choices**: Sketch how to distinguish a deleted probe slot from a deleted entry, when to reclaim holes, and how to keep indices valid when an entry moves.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Insert two distinct keys that collide, then delete the first. Which state must the lookup for the second key observe before it can conclude that the second key is absent or present?
1. **Follow-up case**: Reinsert the deleted key, then rebuild the table. What should traversal report after each operation, and which part of the representation determines that order?
1. **Comparison**: Predict how many bytes the two layouts reserve at the same live size and load factor. Identify what the extra lookup indirection might cost and which workload could make that cost visible.

______

## 4. Implementation Steps & Touchpoints

1. Capture the single-array baseline from the completed prerequisite. Record representation bytes per live entry and lookup and traversal results with a fixed key workload. Keep the baseline result and its revision for the lesson.
1. Start with fixed-capacity insertion, lookup, and replacement in the two-array layout. Use a collision to check both probe paths and insertion order.
1. Carry over deletion and reinsertion. Check that deleting a key leaves other colliding keys reachable and releases the deleted key and value correctly.
1. Add rebuild and growth. Verify outcome, order, and ownership with allocation failures injected at each fallible step. Re-run the same measurements and explain the differences in the lesson.

______

## 5. Verification & Acceptance Criteria

1. Cover successful and unsuccessful lookups through collisions and deleted slots. Check replacement, deletion, reinsertion, and rebuild against the ordering contract.
1. Verify that only live entries retain keys and values, including when a dictionary participates in a reference cycle. Use reference-count and allocation checks before bulk teardown and assert `boot_all_freed()` after cleanup.
1. Use the same keys, operation mix, and comparable load factors in the before-and-after measurements. Report memory, lookup, and traversal results alongside the predicted trade-offs.
1. Pass `just test`, `just coverage`, `just lint`, and `just check`. Complete the roadmap and lesson through the finalization workflow.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Python dictionary semantics](https://docs.python.org/3/library/stdtypes.html#mapping-types-dict) describes the visible ordering, replacement, and reinsertion behavior to preserve.
1. **After the first design sketch**: [CPython `dictobject.c`](https://github.com/python/cpython/blob/main/Objects/dictobject.c) describes the sparse `dk_indices`, dense `dk_entries`, variable-width index arrays (`int8_t`/`int16_t`/`int32_t`/`int64_t`), perturbation probing, and key-sharing split tables (inspect locally with `just cpython-search "dk_indices" dictobject`). Compare its layout decisions with your sketch.

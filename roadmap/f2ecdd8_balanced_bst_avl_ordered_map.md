# Milestone: Balanced BST (AVL) Ordered Map

**ID:** `f2ecdd8`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Implement a self-balancing AVL binary search tree ordered map (`ordered_map_t`) supporting $O(\log n)$ lookup, insertion, deletion, min/max queries, and in-order traversal with tree rotations and GC integration.\
**Prerequisites:** [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement an AVL-balanced ordered map storing `(key, value)` object pairs ordered by the fallible three-way comparison protocol.
   1. Support $O(\log n)$ `omap_set`, `omap_get`, `omap_del`, `omap_min`, `omap_max`, and $O(n)$ sorted in-order traversal.
   1. Maintain strict AVL height balance ($|\text{height}(L) - \text{height}(R)| \le 1$) across all four rotation cases (LL, RR, LR, RL) on both insert and delete.
   1. Integrate keys and values with reference counting and `object_visit_children` so tree-stored objects participate cleanly in cycle collection.
1. **Scope Boundaries**:
   1. Hash-based $O(1)$ unordered dictionaries belong to [Fixed-Capacity Hash Table with Linear Probing](5895af9_hash_maps_and_dictionaries.md).
   1. Red-Black trees, B-trees, and persistent/immutable trees are outside this exercise.

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Consume the fallible ordering protocol from [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md); reject incomparable keys without corrupting tree structure or balance.
   1. Track every tree node allocation through `boot_alloc` / `boot_free` and release all nodes and owned `(key, value)` references on teardown.
1. **Core systems invariants**:
   1. **BST ordering invariant**: For every node $u$, every key in $u.\text{left}$ is strictly less than $u.\text{key}$, and every key in $u.\text{right}$ is strictly greater than $u.\text{key}$.
   1. **AVL balance invariant**: For every node $u$, $\text{height}(u) = 1 + \max(\text{height}(u.\text{left}), \text{height}(u.\text{right}))$ (with `NULL` height `0`), and balance factor $\text{bf}(u) = \text{height}(u.\text{left}) - \text{height}(u.\text{right}) \in \{-1, 0, +1\}$.
   1. **Rotation preservation**: Left and right rotations must preserve in-order key sequence, update affected child heights bottom-up (old root first, then new root), and perform zero `object_refcount_inc`/`object_refcount_dec` calls.
   1. **Ownership & replacement**: Inserting a new key acquires references to both key and value; updating an existing key acquires the new value before releasing the old one; deleting a node transfers or drops references cleanly (including two-child in-order successor replacement).
1. **Design choices**:
   1. Compare recursive insert/delete with height rebalancing on unwind vs. iterative traversal with parent pointers or an explicit ancestor stack (bounded by $\le 1.44 \log_2(n + 2)$, so at most ~92 nodes for 64-bit `size_t`!).
   1. Decide whether deleting a two-child node swaps `(key, value)` payloads with its in-order successor or physically unlinks and re-links the successor node.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Binary search trees, worst-case $O(n)$ degeneration on sorted inputs, AVL height bounds (Fibonacci minimal trees yielding $h < 1.44 \log_2 n$), single (LL/RR) vs. double (LR/RL) rotations, and ordered vs. hashed associative containers.
1. **First prediction**: Insert keys `1, 2, 3, 4, 5, 6, 7` in ascending order into an unbalanced BST versus an AVL tree. Which rotation triggers first, and what is the height of each tree after all 7 inserts?
1. **Follow-up case**: Why can an AVL *insertion* always restore balance with at most one single or double rotation, whereas an AVL *deletion* may require rebalancing multiple ancestors all the way back to the root?
1. **CPython Reality Check**: Unlike C++ (`std::map`) or Java (`TreeMap`), CPython deliberately omits a balanced BST from its standard library, relying on compact insertion-ordered `dict`, `bisect`, and `heapq`. Compare the per-entry memory overhead (left/right pointers + height + allocator metadata) and L1/L2 cache locality of your AVL nodes against flat contiguous arrays.

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Implement basic BST node creation, `omap_get`, `omap_min`, `omap_max`, and in-order traversal, plus a test-only invariant checker verifying BST order and exact node heights.
   1. Implement `rotate_left`, `rotate_right`, and `omap_set` with LL, RR, LR, and RL rebalancing, testing every rotation case explicitly.
   1. Implement `omap_del` (leaf, one-child, and two-child successor cases) with upward rebalancing and verify the AVL invariant after every deletion.
   1. Wire into `object_visit_children`, `object_refcount_dec`, and GC cycle collection, then test incomparable keys and allocation failures.
1. **File touchpoints**:
   1. `src/vm_objects/ordered_map.h` and `src/vm_objects/ordered_map.c`
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) and [src/vm_objects/object.c](../src/vm_objects/object.c)
   1. `tests/test_ordered_map.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Explicit unit tests exercising all four rotation patterns (LL, RR, LR, RL) on both insertion and deletion, asserting BST order, exact heights, and $|\text{bf}| \le 1$ at every node.
   1. Sequential ascending, descending, and zig-zag insert/delete sequences verifying $O(\log n)$ height bound and sorted in-order output.
   1. Incomparable key rejection mid-search leaves the tree structure, heights, and refcounts unchanged.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` during node insertion and cycle collection when a value references the map itself.
1. **Zero-Leak Guarantee**: All tree nodes and owned references are freed cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Chapter 12 (Symbol Tables and BSTs) and Chapter 13 (Balanced Trees), covering tree rotations, height invariants, and balanced search performance.
   - [AVL Tree Rotations and Balance Factors](https://en.wikipedia.org/wiki/AVL_tree): Visual derivation of LL, RR, LR, and RL rotations and Fibonacci height proofs.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [Linux Kernel `lib/rbtree.c` Intrusive Balanced Trees](https://www.kernel.org/doc/html/latest/core-api/rbtree.html): How systems software embeds balanced-tree links directly inside structs to eliminate separate node allocations.
   - [Pfaff — Performance Analysis of BSTs in System Software (2004)](https://benpfaff.org/papers/libavl.pdf): Empirical comparison of AVL vs. Red-Black trees across lookup-heavy and mutation-heavy workloads.

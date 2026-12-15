# Milestone: Fixed-Capacity Hash Table with Linear Probing

**ID:** `5895af9`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Implement a classic dictionary with one fixed-capacity bucket array that stores keys and values inline, using open addressing with linear probing.\
**Prerequisites:** [Object Hashing Protocol & Bitwise Hash Mixing](8782a4d_object_hashing_protocol.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   - Introduce `DICT` as an `object_kind_t` backed by an embedded `dict_t` payload in `object_data_t`.
   - Define dictionary entry structure (`object_t *key`, `object_t *value`, `uint64_t hash`, `bool occupied`).
   - Implement `new_dict(size_t capacity)` allocating a fixed-capacity power-of-two bucket array.
   - Implement `dict_set(object_t *dict, object_t *key, object_t *val)` inserting or updating entries using open addressing with linear probing.
   - Implement `dict_get(object_t *dict, object_t *key)` returning the associated value or `NULL` if not found.
   - Enforce bidirectional GC reachability: trace and mark both `entry->key` and `entry->value` during cycle detection and mark phases.
1. **Scope Boundaries**:
   - Tombstone-based deletion and dynamic table growth/rehashing are deferred to Milestone `e883213_dict_tombstone_deletion_and_rehashing.md`.
   - Keep the classic single-array representation here and through the deletion and rehashing milestone. The [compact dictionary milestone](d3884b6_compact_dictionary_sparse_dense.md) will replace it with a sparse index and dense entries.

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Pointer Graph**:
   - Fixed-capacity open addressing hash table:

     ```text
     dict_t
       capacity: 8 (power of two)
       count: 2
       entries: ------------------------\
                                        v
     [0] EMPTY: key=NULL, val=NULL, hash=0
     [1] OCCUPIED: key="name", val="Alice", hash=0x83FA...
     [2] EMPTY: key=NULL, val=NULL, hash=0
     [3] OCCUPIED: key="age", val=30, hash=0x19B2...
     [4..7] EMPTY
     ```

   - Bitwise index masking:
     $$\\text{slot} = \\text{hash} \\ & \\ (\\text{capacity} - 1)$$
1. **Core Systems Invariants**:
   - Probe termination: Limit each lookup or insert probe to one circuit. A full table can still replace an existing value; a new key reports failure without changing the table.
   - The Python equality invariant: Two keys are considered identical if `key1 == key2` (pointer identity) OR (`hash(key1) == hash(key2)` AND `object_equal(key1, key2)`).
   - Bidirectional GC marking: Dictionaries can participate in reference cycles (e.g., a dictionary holding a list that references the dictionary). Tracing visits the keys and values of occupied entries. Reference-count release drops both owned references.
   - Ownership: Insertion retains both references. Replacing a value keeps the stored key and acquires the incoming value before releasing the old one. A rejected operation leaves ownership unchanged.
1. **Architectural Trade-offs**: A bucket array can improve locality. Predict how clustering affects unsuccessful lookup as the table fills.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Open addressing vs separate chaining; load factor $\alpha = n / m$ and primary clustering in linear probing (where expected unsuccessful probe length grows as $\frac{1}{2}(1 + \frac{1}{(1-\alpha)^2})$); bitwise fast modulo using power-of-two capacities; $O(1)$ average hashed lookup contrasted with $O(\log n)$ ordered lookup in [Balanced BST (AVL) Ordered Map](f2ecdd8_balanced_bst_avl_ordered_map.md); garbage collection traversal of associative structures.
1. **Socratic Inquiries**:
   - Why does `hash & (capacity - 1)` only work as a modulo replacement when `capacity` is an exact power of two ($2^K$)?
   - Why must you check both hash equality AND `object_equal(key, entry_key)` before declaring a key match?
   - How does reference cycle detection behave when a dictionary contains a self-referential cycle?
   - **CPython Reality Check**: Inspect `Objects/dictobject.c` (`just cpython-search "perturb" dictobject`). Why does CPython replace linear probing (`i + 1`) with pseudo-random perturbation probing (`j = (5*j + 1 + perturb) & mask; perturb >>= 5`) and SipHash randomization, and what clustering / collision-DoS failure modes do they prevent?
1. **Failure Modes & Pitfalls**: Infinite loops during probe search if the table becomes completely full without resizing; failing to decref old values on key overwrite; forgetting to trace keys in GC marking.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   - Define `dict_entry_t` and `dict_t` in `src/vm_objects/object.h`.
   - Add `DICT` to `object_kind_t` and `dict_t v_dict;` to `object_data_t` in `src/vm_objects/object.h`.
   - Implement `new_dict` in `src/vm_objects/object.c`.
   - Implement `dict_set` and `dict_get` in `src/vm_objects/object.c` using linear probe loop.
   - Update `object_visit_children` and `object_free_payload` in `src/vm_objects/object.c` to visit/release all occupied key and value entries.
   - Update `trace_blacken_object` in `src/vm/vm.c` to mark both keys and values.
   - Add unit tests in `tests/test_dict.c`.
1. **File Touchpoints**:
   - `src/vm_objects/object.h`, `src/vm_objects/object.c`
   - `src/vm/vm.c`
   - `tests/test_dict.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Verify key insertion and retrieval across strings, integers, and tuples; test colliding unequal keys, wraparound, missing keys and replacement in a full table, self-replacement, and multiple distinct keys that compare equal; test cycle reclamation when dict references itself.
1. **Zero-Leak Guarantee**: Verify zero memory leaks via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly with zero compiler warnings.
1. **Milestone Completion & Lesson Extraction**: Upon green tests and zero leaks, update status to `Completed` in this writeup and `✅ Completed` in `roadmap/README.md`, update Mermaid node styling to `:::completed`, and generate the educational lesson in `lessons/`.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Nystrom — *Crafting Interpreters* (Genever Benning, 2021)](../resources/nystrom_2021_crafting_interpreters.pdf): Chapter 20 (Hash Tables), pp. 380–405, providing the canonical implementation of open-addressed hash tables with linear probing and load factor tracking in C.
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Part 4 (Searching, Chapter 14: Hashing), covering hash functions, modular arithmetic, linear probing collision resolution, and clustering.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 6 (Dynamically Allocated Memory), on allocating bucket arrays and handling allocation failure rollbacks.
   - [Open Addressing with Linear Probing](https://en.wikipedia.org/wiki/Open_addressing): Hash table collision resolution using contiguous bucket probe sequences.
   - [Primary Clustering and Load Factors](https://en.wikipedia.org/wiki/Primary_clustering): Mathematical analysis of probe degradation as hash table occupancy increases.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Dictionary Implementation History (R. Hettinger)](https://mail.python.org/pipermail/python-dev/2012-December/123028.html): The classic explanation of Python's open addressing hash tables and collision probe algorithms.
   - [CPython PyDictObject C-API Reference](https://docs.python.org/3/c-api/dict.html): Dictionary C-API semantics, key lookups, and participating in cyclic garbage collection.

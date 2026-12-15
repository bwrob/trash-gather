# Milestone: String Interning & Pointer-Identity Fast Path

**ID:** `0d95a72`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Implement a VM-owned string interning table (`str_intern`) that deduplicates immutable ASCII strings into canonical pointers, turning repeated identifier equality checks into $O(1)$ pointer identity (`a == b`) while keeping interned entries reclaimable without leaking.\
**Prerequisites:** [Immutable ASCII String Object](e67154d_immutable_ascii_string_object.md), [Object Header Bitflags & Memory Layout](c87f151_object_header_bitflags.md), [Fixed-Capacity Hash Table with Linear Probing](5895af9_hash_maps_and_dictionaries.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement a canonical string intern pool on the VM (`vm_intern_string(vm_t *vm, const char *bytes, size_t len)` or `str_intern(object_t *str)`) that returns the unique canonical `object_t *` for a given byte sequence.
   1. Mark interned strings (via a flag or state bit) so `object_equal` on two interned strings resolves in $O(1)$ via pointer comparison (`a == b`) without scanning characters.
   1. Ensure interned strings do not pin dead strings forever: either evict an interned string from the pool when its external reference count reaches zero, or release all pooled entries cleanly on VM teardown without double-frees.
1. **Scope Boundaries**:
   1. Prefix-based autocomplete and longest-prefix lookup belong to [Prefix Trie for Symbols & Command Lookup](6bbf06c_prefix_trie_symbol_lookup.md).
   1. Weak-reference handle objects exposed to user code belong to [Weak References & Non-Owning Pointers (`weakref_t`)](a7ca40b_weak_references_and_non_owning_pointers.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Only immutable `STRING` objects from [Immutable ASCII String Object](e67154d_immutable_ascii_string_object.md) may be interned; mutating an interned buffer would silently corrupt every aliasing holder and invalidate the pool's hash table.
   1. Cache or reuse the string's hash from [Object Hashing Protocol & Bitwise Hash Mixing](8782a4d_object_hashing_protocol.md) so intern lookups avoid rehashing unchanged bytes.
1. **Core systems invariants**:
   1. **Canonical uniqueness**: For any two interned strings `s1` and `s2`, `s1 == s2` if and only if their byte lengths and byte contents are identical.
   1. **$O(1)$ negative and positive equality**: When *both* `s1` and `s2` are interned, `s1 == s2` proves equality AND `s1 != s2` proves inequality in a single pointer comparison (no `memcmp` fallback).
   1. **No immortality leak (or explicit lifetime contract)**: Decide whether the intern table holds a *non-owning* (weak) entry that removes itself in `string_dealloc` before freeing, or a VM-lifetime strong entry freed at `vm_free()`. Verify that no dangling pointer ever remains in the intern table.
   1. **Rollback on OOM**: If inserting a new string into the intern table fails to allocate or grow, return `NULL` cleanly without leaking the candidate string or corrupting existing table slots.
1. **Design choices**:
   1. Compare a non-owning intern table (like CPython's `PyUnicode_InternInPlace` immortal/mortal split, where mortal interned strings unlink themselves on deallocation) against a VM-owned strong pool cleared at `vm_free()`. What happens to memory usage in a long-running loop that interns transient strings?
   1. Compare linear probing against CPython's perturbation probing (`j = (5*j + 1 + perturb) & mask`) when interning many short sequential identifiers (`"var_0"`, `"var_1"`, ...).

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Canonicalization (flyweight pattern), pointer-identity fast paths (`O(1)` equality), weak/non-owning hash-table membership, hash-based symbol tables vs. prefix tries, and CPython's `PyUnicode_InternInPlace` mechanics.
1. **First prediction**: Suppose `s1` is interned (`"count"`) and `s2` is a freshly allocated, *non-interned* string with the same bytes (`"count"`). Why can `object_equal(s1, s2)` **not** immediately return `false` just because `s1 != s2`? When *is* `s1 != s2` sufficient to return `false`?
1. **Follow-up case**: If the intern table stores a strong reference (`refcount += 1`) to every interned string, what happens to `s->refcount` when the last user frame drops `s`? How does CPython avoid leaking mortal interned strings while preventing use-after-free?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Implement the VM intern table and `str_intern` lookup/insert, verifying that interning `"hello"` twice returns the exact same `object_t *` address.
   1. Add the interned-state marker and the `O(1)` pointer-identity fast path in `object_equal` (handling interned-vs-interned and interned-vs-non-interned correctly).
   1. Implement safe deallocation/eviction (or teardown) and test churn: intern, drop, and re-intern the same string across multiple cycles and GC sweeps.
   1. Inspect CPython's implementation with `just cpython-search "PyUnicode_InternInPlace" unicodeobject` and compare its refcount/immortality handling against yours.
1. **File touchpoints**:
   1. [src/vm/vm.h](../src/vm/vm.h) and [src/vm/vm.c](../src/vm/vm.c)
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) and [src/vm_objects/object.c](../src/vm_objects/object.c)
   1. `tests/test_string.c` (or `tests/test_dict.c`)

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Canonical identity: two separately constructed `"alpha"` strings intern to the identical pointer (`s1 == s2`).
   1. Mixed equality: interned `"alpha"` equals non-interned `"alpha"`, while two distinct interned strings `"alpha"` and `"beta"` take the $O(1)$ negative fast path.
   1. Lifecycle & GC stress: interned strings survive GC while rooted, are cleanly evicted/reclaimed when unreferenced (if mortal), and never leave dangling pointers in the intern table.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` during intern insertion and table growth.
1. **Zero-Leak Guarantee**: All interned strings and intern-table storage are released cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Nystrom — *Crafting Interpreters* (Genever Benning, 2021)](../resources/nystrom_2021_crafting_interpreters.pdf): Chapter 20 (§20.5 String Interning), walking through hash-table string deduplication and `O(1)` pointer equality in a C VM.
   - [String Interning Overview](https://en.wikipedia.org/wiki/String_interning): Canonical string pools, flyweight memory savings, and lifetime trade-offs.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Objects/unicodeobject.c` (`PyUnicode_InternInPlace`)](https://github.com/python/cpython/blob/main/Objects/unicodeobject.c): Production C implementation balancing mortal eviction, immortal compile-time identifiers, and thread safety (inspect locally with `just cpython-search "PyUnicode_InternInPlace" unicodeobject`).
   - [CPython `Objects/dictobject.c` (`lookdict_unicode_nodummy`)](https://github.com/python/cpython/blob/main/Objects/dictobject.c): How CPython's dict lookup specializes for interned Unicode keys using pointer-identity checks before value comparison.

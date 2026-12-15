# Milestone: Object Hashing Protocol & Bitwise Hash Mixing

**ID:** `8782a4d`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Define fallible hashing for immutable keys and check it against the established equality relation.\
**Prerequisites:** [Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md), [Boolean Immortal Singletons & Truthiness](6c3a989_bool_singletons_and_truthiness.md)

______

## 1. Objective & Technical Scope

1. Introduce a 64-bit non-cryptographic hash protocol. Start with scalar immutable values, then strings and tuples of hashable elements.
1. Defer probing and table storage to the [single-array dictionary](5895af9_hash_maps_and_dictionaries.md). Measure any caching benefit before making it part of the representation.

______

## 2. Architectural Design & Invariants

1. Report hashing success separately from the resulting bits. Every 64-bit result can be a valid hash.
1. Hashable values that compare equal must have equal hashes, even across numeric kinds if the equality protocol equates them. Collisions between unequal keys are valid.
1. Reject mutable keys and tuples containing unsupported keys. Explicitly handle unsupported recursive inputs. A cached hash, if used, is valid only after successful computation.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Two different objects compare equal through the value protocol. What would a dictionary lookup do if hashing sent them to different probe sequences?
1. **Follow-up case**: A tuple contains an otherwise valid key and a mutable list. Which state may the caller observe after attempting to hash it?

______

## 4. Implementation Steps & Touchpoints

1. Start with a fallible scalar hash and verify agreement with equality. Add hashing over the bytes of a string, followed by ordered combination of tuple elements.
1. Probe mutable and nested inputs, then evaluate caching with repeated hashes. Use the [object interface](../src/vm_objects/object.h) and [tuple interface](../src/vm_objects/tuple.h) as touchpoints.

______

## 5. Verification & Acceptance Criteria

1. Check equal strings, nested tuples, and numeric equality classes. Exercise rejection and ensure failures never publish a cached hash.
1. Check distribution as a measurement; use equality/hash consistency and collision tolerance as correctness criteria. Run project gates and check leaks.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Nystrom — *Crafting Interpreters* (Genever Benning, 2021)](../resources/nystrom_2021_crafting_interpreters.pdf): Chapter 20 (Hash Tables, §20.1 Open Addressing & Linear Probing), illustrating bitwise hash mixing, integer hashing, and table distribution.
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 5 (Operators and Expressions, §5.1 Bitwise Operators), covering bitwise shift and XOR mixing patterns.
   - [Fowler–Noll–Vo (FNV-1a) Hash Algorithm](http://www.isthe.com/chongo/tech/comp/fnv/): Non-cryptographic bitwise mixing, prime multipliers, and 64-bit offset bases.
   - [Python Hash Contract and Equality Invariant](https://docs.python.org/3/reference/datamodel.html#object.__hash__): The formal rule that equal objects must have equal hash codes and mutable containers must reject hashing.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Python/pyhash.c Implementation](https://github.com/python/cpython/blob/main/Python/pyhash.c): Production hashing algorithms used for strings, numbers, and composite tuples.
   - [MurmurHash3 and Hash Avalanche Properties](https://en.wikipedia.org/wiki/MurmurHash): Bit rotation and mixing techniques to achieve uniform distribution across hash table buckets.

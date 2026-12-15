# Milestone: Retaining Sequence Views (`slice_t`)

**ID:** `c44db02`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Build read-only zero-copy sequence views that keep their source alive and access mutable storage through current logical bounds.\
**Prerequisites:** [Raw Byte Buffer Object (`bytes_t`)](52fb556_raw_byte_buffer.md), [Python-Style Sequence Negative Indexing](b0c1d8b_python_sequence_negative_indexing.md)

______

## 1. Objective & Technical Scope

1. Build read-only views over lists, tuples, and byte buffers. Start with a contiguous interval, then add nonzero strides and signed bounds.
1. Use live positions: edits to an in-bounds source region can be visible through the view. Slice assignment and copying Python list slices are outside this exercise.

______

## 2. Architectural Design & Invariants

1. A slice owns a reference to its source object and traces that source during collection. Its elements are borrowed from the source rather than copied into new storage.
1. Store a mapping to logical positions. Resolve the current storage on access, check the mapped position against the current source length, and report out-of-range positions after a shrink. A backing-buffer move alone must not make the view stale.
1. Check bounds and arithmetic for forward and reverse iteration, including empty slices and extreme signed offsets. A zero stride fails.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: A view starts at position two in a list. The list grows and moves its allocation. What must the view still be able to find at position two?
1. **Follow-up case**: The list shrinks so the view's last mapped position no longer exists. What can the caller now observe, and why is holding the list alive insufficient on its own?

______

## 4. Implementation Steps & Touchpoints

1. Implement a contiguous view over a tuple and verify retention when the original owner is released.
1. Bring the same access contract to lists and byte buffers. Force a backing move and a shrink before implementing general signed strides.
1. Use the [list accessors](../src/vm_objects/list.h), [tuple accessors](../src/vm_objects/tuple.h), and [array index rules](b0c1d8b_python_sequence_negative_indexing.md) as touchpoints.

______

## 5. Verification & Acceptance Criteria

1. Check normal and reverse access, empty views, zero stride, overflow boundaries, base retention, and invalid positions after mutation.
1. Exercise collection of a cycle containing a view. Run project gates and verify `boot_all_freed()`.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 6 (Pointers, §6.9–6.14 Pointer Arithmetic) and Chapter 8 (Arrays), explaining interior pointers, non-owning offsets, and bounds safety.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 6 (Dynamically Allocated Memory, §Memory States), covering shared ownership and avoiding dangling references.
   - [Python Slice Objects and Indices Resolution](https://docs.python.org/3/c-api/slice.html): The C-API specification for evaluating `[start:stop:step]` slice parameters.
   - [Non-Owning String Views and Buffer Windows](https://en.wikipedia.org/wiki/String_view): Borrowed references, interior offset calculations, and lifetime bounds in systems languages.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [PEP 3118 – Revising the Buffer Protocol](https://peps.python.org/pep-3118/): How Python standardizes zero-copy buffer sharing between strings, bytes, and external views.
   - [CPython Objects/sliceobject.c Implementation](https://github.com/python/cpython/blob/main/Objects/sliceobject.c): Production mechanics of slice instantiation, bounds clamping, and length evaluation.

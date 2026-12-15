# Milestone: Full CPython-Style Offset-0 Hierarchy

**ID:** `222f6ce`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Eliminate the tagged union by adopting offset-0 base header embedding (`PyObject` style), and measure per-type representation costs.\
**Prerequisites:** [Type Descriptor Tables & Function Pointer Dispatch](54d0d12_type_descriptor_vtables.md), [Object Header Bitflags & Memory Layout](c87f151_object_header_bitflags.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Replace the tagged union architecture with CPython-style offset-0 struct inheritance, so each representation can choose its own payload allocation strategy.
1. **Scope Boundaries**: Preserve the behavior of whichever container kinds are already present. Resizable buffers may still need separate storage so the object header retains a stable address.

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Offset-0 Prefix Principle**:
   - Instead of every `object_t` paying for the largest variant of a tagged `union`, define `object_t` purely as the common metadata header (`kind`, mark/flags, `refcount`, `tracker_id`) and embed `object_t base;` as the **very first member (byte offset `0`)** of each concrete object struct (including variable-sized `tuple` with a trailing flexible array member):

     ```text
     int_object_t                    tuple_object_t (variable-length FAM)
     +------------------------+      +------------------------+
     | offset 0: object_t base|      | offset 0: object_t base|
     +------------------------+      +------------------------+
     | int value              |      | size_t size            |
     +------------------------+      +------------------------+
                                     | object_t *items[0..N)  |
                                     +------------------------+
     ```

1. **Core Systems Invariants**:
   - Each concrete object embeds a real `object_t` as its first member. Recover the concrete pointer only from the base subobject of the matching live type. Check that the kind agrees before accessing concrete fields.
   - Compare the tagged union's discriminator and active member with the embedded-header representation. In both layouts, reading a payload requires knowing which type is present.
1. **Architectural Trade-offs**: Compare measured per-kind allocation sizes with the tagged-union baseline. Report payload allocations separately when the layout keeps them separate.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: C99 struct pointer casting; union bloat vs external fragmentation; single vs multiple heap allocations.
1. **Socratic Inquiries**:
   - How does dynamic polymorphism work without a tagged union when `kind` remains at offset `0`?
   - What allocator strategy (e.g. CPython's `obmalloc` size-class pools) is needed when objects vary in size?
1. **Failure Modes & Pitfalls**: Unaligned struct accesses; incorrect pointer casts; allocator external fragmentation.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   - Start with a layout-only exercise that embeds a test header as a first member. Predict the offset and alignment, then use `offsetof` and `_Static_assert` to catch accidental member reordering.
   - Redefine `object_t` as a base metadata header in `src/vm_objects/object.h`.
   - Define concrete per-type structs (`int_object_t`, `tuple_object_t`, etc.) in `src/vm_objects/object.h`.
   - Update `object_new()` in `src/vm_objects/object.c` to accept `size_t total_bytes`.
   - Update constructors to allocate unified memory blocks.
   - Update GC traversal and deallocation in `src/vm/vm.c` and `src/vm_objects/object.c`.
1. **File Touchpoints**:
   - `src/vm_objects/object.h`, `src/vm_objects/object.c`
   - `src/vm/vm.h`, `src/vm/vm.c`
   - `tests/`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Run the full suite with polymorphic casts across all object types.
1. **Zero-Leak Guarantee**: `assert(boot_all_freed())` verifies zero leaks with single-allocation objects.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 2 (Objects, Functions, and Types, §Derived Types & Tags), explaining ISO C17 struct layout, offset-0 subobject alignment, and pointer upcasting safety.
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 10 (Structures and Unions, §10.1–10.3 Structure Storage Allocation), detailing memory offsets and simulated single-inheritance via header structs.
   - [C structure members](https://en.cppreference.com/w/c/language/struct): Review how an actual first-member subobject relates to its enclosing object.
   - [CPython PyObject Base Header Definition](https://docs.python.org/3/c-api/structures.html#c.PyObject): How Python achieves single-allocation polymorphism by embedding PyObject at offset 0.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Include/object.h PyObject Definition](https://github.com/python/cpython/blob/main/Include/object.h): Inspection of `_PyObject_HEAD_EXTRA` and base object layout in modern CPython.
   - [Polymorphism via Offset-0 Embedding in Production Runtimes](https://devguide.python.org/internals/exploring-cpython/): Comparative study of C-based object-oriented runtimes avoiding C++ vtable overhead.

# Milestone: Heap-Allocated Variable-Length Tuple

**ID:** `f9c475f`\
**Status:** Completed\
**Difficulty:** 2 / 5\
**Focus:** Implement Python-style arbitrary-length immutable tuples via heap-allocated `tuple_t` with a C99 flexible array member, contiguous allocation math, and GC lifecycle integration.\
**Prerequisites:** [Hybrid Reference Counting & Cycle Collection Runtime](393f420_hybrid_gc_runtime.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Replace the fixed 3-element tuple representation with an arbitrary-capacity, heap-allocated `tuple_t` payload using a C99 flexible array member (struct hack), implement `tuple_new(size_t size)`, and integrate into GC tracing and sweeping.
1. **Scope Boundaries**: Eliminating the tagged union and unifying `object_t` with the tuple payload into a single allocation belongs to the [offset-0 hierarchy milestone](222f6ce_cpython_offset0_hierarchy.md).

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Pointer Graph**:
   - Contiguous payload structure:

     ```c
     typedef struct {
       size_t size;
       object_t *items[];
     } tuple_t;
     ```

   - In `object_data_t`, `v_tuple` is stored as a pointer (`tuple_t *v_tuple`), preserving uniform `sizeof(object_t)`.
1. **Core Systems Invariants**:
   - Allocation math invariant: Payload size is computed as $\\text{sizeof(tuple_t)} + \\text{size} \\times \\text{sizeof(object_t\*)}$.
   - Slot safety invariant: All slots in `items[0 .. size-1]` must be initialized to `NULL` before returning.
   - Reclamation invariant: Sweeping a dead `TUPLE` must invoke `free(obj->data.v_tuple)` inside `object_free_payload()` prior to deallocating the parent `object_t`.
1. **Architectural Trade-offs**: Storing `tuple_t *` as a pointer in `object_data_t` requires two allocations per tuple, but avoids altering the uniform `object_t` size and tracking infrastructure.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: C99 flexible array members (§6.7.2.1); union constraints; contiguous memory layout vs pointer arrays.
1. **Socratic Inquiries**:
   - Why can't a flexible array member appear directly inside a union?
   - How does tuple allocation differ from list allocation in terms of buffer resizing and immutability?
   - How does the runtime handle allocation failure rollback if `object_new` succeeds but `malloc(payload)` fails?
1. **Failure Modes & Pitfalls**: Uninitialized slot dereferences during GC tracing; memory leaks on failed allocation paths; integer overflow during size multiplication.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   - Update `tuple_t` in `src/object.h` with `size_t size;` and `object_t *items[];`.
   - Update `object_data_t` in `src/object.h` to declare `tuple_t *v_tuple;`.
   - Implement `tuple_new(size_t size)` in `src/new.c` and `src/new.h`.
   - Implement `tuple_set()` and `tuple_get()` accessors in `src/object.c` and `src/object.h`.
   - Update `trace_blacken_object()` in `src/vm.c` to iterate over tuple items.
   - Update `object_decref_children()` and `object_free_payload()` in `src/object.c`.
   - Create adversarial tests in `tests/test_new.c` and `tests/test_object.c`.
1. **File Touchpoints**:
   - `src/object.h`, `src/object.c`
   - `src/new.h`, `src/new.c`
   - `src/vm.c`
   - `tests/test_new.c`, `tests/test_object.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Verify empty tuples ($N = 0$), singletons ($N = 1$), large tuples ($N = 1{,}000$), and simulated allocation failures via `bootlib`.
1. **Zero-Leak Guarantee**: Confirm `assert(boot_all_freed())` passes at the end of all test cases.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass with zero errors.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 6 (Dynamic Memory Allocation), covering flexible array members, trailing element sizing, and avoiding struct padding calculation errors.
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 10 (Structures and Unions, §10.3 Structure Storage Allocation), detailing hardware word alignment and contiguous memory offsets.
   - [C99 Flexible Array Members (ISO/IEC 9899:1999 §6.7.2.1)](https://en.cppreference.com/w/c/language/struct): Official standard rules governing trailing zero-size array members in contiguous structures.
   - [Struct Memory Alignment and offsetof in C](https://en.cppreference.com/w/c/types/offsetof): Hardware alignment requirements and calculating exact contiguous allocation byte sizes.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Objects/tupleobject.c Implementation](https://github.com/python/cpython/blob/main/Objects/tupleobject.c): How CPython uses flexible contiguous memory arrays and singleton empty tuples for immutable sequences.
   - [CPython PyTupleObject C API Reference](https://docs.python.org/3/c-api/tuple.html): API contracts, immutability guarantees, and initialization semantics for Python tuples.

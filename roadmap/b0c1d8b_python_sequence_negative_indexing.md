# Milestone: Python-Style Sequence Negative Indexing

**ID:** `b0c1d8b`\
**Status:** Planned\
**Difficulty:** 1 / 5\
**Focus:** Support signed integer offsets (`int64_t`) across list and tuple accessors, enabling Python-style negative indexing with robust bounds validation.\
**Prerequisites:** [Polymorphic Sequence Length Protocol](b81f9a7_polymorphic_sequence_length.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Update `list_get()`, `list_set()`, and `tuple_get()` to accept signed integer indices (`int64_t`), allowing negative indices where `-1` maps to the last element, `-2` to the second-to-last, etc.
1. **Scope Boundaries**: Full slice syntax belongs to the [sequence view milestone](c44db02_dynamic_slices_and_byte_buffers.md). If list mutations are already available, apply the agreed signed-index contract to them in a follow-up micro-loop.

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Pointer Graph**:
   - Index translation logic:

     ```text
     For a sequence of length N:
       Index:   0    1    2   ...   N-1
       Negative: -N -(N-1) ...   -2    -1
     ```

   - Normalization formula:
     $$\\text{normalized} = \\begin{cases} \\text{idx} & \\text{if } \\text{idx} \\ge 0 \\ \\text{size} + \\text{idx} & \\text{if } \\text{idx} < 0 \\end{cases}$$
1. **Core Systems Invariants**:
   - Bounds invariant: An access is valid if and only if $0 \\le \\text{normalized} < \\text{size}$.
   - Underflow rejection: Any negative index where $\\text{idx} < -\\text{size}$ (e.g. `list[-10]` on a 5-element list) must be rejected safely without reading or writing out-of-bounds memory.
   - Const-correctness: Negative index reading does not mutate the sequence header or element pointers.
1. **Architectural Trade-offs**: Switching accessor signatures from unsigned `size_t` to signed `int64_t` simplifies user ergonomics and mirrors Python, while requiring explicit underflow checks to guard against sign-conversion bugs.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Signed vs unsigned integer representation in C (two's complement); integer overflow and underflow vulnerabilities; arithmetic promotion rules.
1. **Socratic Inquiries**:
   - In C, what happens if you compare a negative signed integer (`int64_t index = -1`) directly with an unsigned `size_t size = 5`? Which common type do C’s usual arithmetic conversions select on your target? How could a different width change that result?
   - How can you safely convert a signed negative offset without triggering integer underflow if `index == INT64_MIN`?
   - Why do Python programmers consider `seq[-1]` an essential language idiom?
1. **Failure Modes & Pitfalls**: Implicit unsigned conversion causing wild out-of-bounds heap reads; buffer overruns on negative write operations; off-by-one errors on boundary indices `0` and `-size`.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   - Update function declarations in `src/vm_objects/object.h`:
     - `bool list_set(object_t *list, int64_t index, object_t *value);`
     - `object_t *list_get(object_t *list, int64_t index);`
     - `object_t *tuple_get(object_t *tuple, int64_t index);`
   - Implement index normalization helper `static bool normalize_index(int64_t index, size_t size, size_t *out_idx)` in `src/vm_objects/object.c`.
   - Update accessor implementations in `src/vm_objects/object.c` using the normalization helper.
   - Add comprehensive unit tests in `tests/test_object.c`.
1. **File Touchpoints**:
   - `src/vm_objects/object.h`, `src/vm_objects/object.c`
   - `tests/test_object.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Verify valid negative access (`seq[-1]`, `seq[-size]`), edge bounds (`seq[-size - 1]` rejected), and positive bounds (`seq[size]` rejected) across both lists and tuples.
1. **Zero-Leak Guarantee**: Negative index mutation (`list_set(list, -1, val)`) properly manages reference counts without leaks via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly with zero compiler warnings.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 8 (Arrays, §8.1 Array Mechanics), explaining array subscripting, pointer offset arithmetic, and bounds validation in C.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 3 (Arithmetic Types, §Integers), on signed integer wraparound, two's complement representation, and safe indexing conversions.
   - [Two's Complement Integer Representation in C](https://en.wikipedia.org/wiki/Two%27s_complement): Binary representation of signed negative integers and behavior of sign extension.
   - [SEI CERT C INT31-C: Signed to Unsigned Conversion](https://wiki.sei.cmu.edu/confluence/display/c/INT31-C.+Ensure+that+unsigned+integer+operations+do+not+wrap): Preventing subtle security vulnerabilities when converting negative signed offsets to unsigned size_t.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython listobject.c Index Normalization](https://github.com/python/cpython/blob/main/Objects/listobject.c): Exact production logic used by CPython to validate and normalize positive and negative offsets.
   - [PySequence_GetItem API Reference](https://docs.python.org/3/c-api/sequence.html#c.PySequence_GetItem): Official C-API specifications for sequence index resolution, bounds checking, and IndexError emission.

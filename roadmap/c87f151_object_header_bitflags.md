# Milestone: Object Header Bitflags & Memory Layout

**ID:** `c87f151`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Replace separate boolean fields in `object_t` with a packed bitflags field (`uint16_t flags`), mastering bitwise operations (`&`, `|`, `^`, `~`, `<<`), bitmasks, struct alignment boundaries, and padding reduction.\
**Prerequisites:** [Boolean Immortal Singletons & Truthiness](6c3a989_bool_singletons_and_truthiness.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   - Define bitmask constants for object header flags (`OBJ_FLAG_MARKED`, `OBJ_FLAG_IMMORTAL`, `OBJ_FLAG_TRACKED`).
   - Replace `bool is_marked` and related ad-hoc flags in `struct Object` with `uint16_t flags;`.
   - Implement bitwise inline helpers: `object_has_flag()`, `object_set_flag()`, `object_clear_flag()`, and `object_toggle_flag()`.
   - Profile `sizeof(struct Object)` before and after the change to measure memory padding savings across 64-bit architectures.
1. **Scope Boundaries**:
   - Tagged pointers (storing data in unused pointer address bits) are deferred to advanced optimization milestones.
   - Slab allocator integration is handled in Milestone `e10d642_object_slab_allocator.md`.

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Pointer Graph**:
   - Bitfield layout inside `uint16_t flags`:

     ```text
     Bit:   15 ... 3      2            1            0
          +----------+----------+------------+------------+
          | Reserved | TRACKED  |  IMMORTAL  |   MARKED   |
          +----------+----------+------------+------------+
          Mask:        (1 << 2)    (1 << 1)     (1 << 0)
                         0x04        0x02         0x01
     ```

   - Predict the size, alignment, and member offsets before and after the change. Measure both layouts on the current target with `sizeof`, `_Alignof`, and `offsetof` and include the array stride in the comparison.

1. **Core Systems Invariants**:
   - Bitwise idempotency: Setting an already-set flag (`flags |= MASK`) or clearing an already-cleared flag (`flags &= ~MASK`) must produce stable results without corrupting adjacent flag bits.
   - Preserve the immortal-object contract. If a flag replaces the existing refcount sentinel as the source of truth, migrate the checks together so the two representations cannot disagree.
   - Mark invariant: During GC mark-and-sweep, only the `OBJ_FLAG_MARKED` bit may be toggled; all other flags must remain invariant.
1. **Architectural Trade-offs**: Packing flags changes the representation of field access. Compare measured object sizes before attributing any memory savings to the flags; alignment can absorb the saved bytes.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Bitwise arithmetic in C (`AND`, `OR`, `XOR`, `NOT`, left/right shifts); hardware struct alignment (natural alignment to 4 or 8 byte boundaries); structure padding bytes inserted by compilers; C11 `_Static_assert` and `offsetof` macro.
1. **Socratic Inquiries**:
   - Predict the offsets and array stride of `struct { bool a; uint64_t b; bool c; }` on your target. What changes if the two `bool` members are adjacent?
   - How does `flags &= ~MASK` work step-by-step in two's complement binary?
   - Why do production runtimes like CPython (`ob_flags`), Linux kernel (`page->flags`), and V8 rely heavily on header bitflags rather than `bool` members?
   - **CPython Reality Check (PEP 683)**: Compare storing immortality as a header flag bit versus CPython's PEP 683 sentinel refcount (`just cpython-search "_Py_IMMORTAL_REFCNT" object`). Why does avoiding memory writes to `ob_refcnt` matter for copy-on-write fork pages and multi-core cache-line contention?
1. **Failure Modes & Pitfalls**: Forgetting parentheses around bitwise operations due to operator precedence (e.g., `flags & MASK == 0` evaluates `==` before `&`); integer promotion of `uint16_t` causing signed comparison bugs; accidentally modifying adjacent bits with incorrect bitshift masks.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   - Define flag bitmasks (`OBJ_FLAG_MARKED = 1U << 0`, etc.) in `src/vm_objects/object.h`.
   - Implement inline bit manipulation functions (`object_set_flag`, `object_clear_flag`, `object_has_flag`) in `src/vm_objects/object.h`.
   - Update `struct Object` in `src/vm_objects/object.h` to replace `bool is_marked` with `uint16_t flags`.
   - Use `_Static_assert` to check a representation invariant, such as disjoint masks that fit the flags field. Record object size as a measurement for the current ABI.
   - Update `mark()`, `trace()`, `sweep()`, and immortality checks across `src/vm/vm.c` and `src/vm_objects/object.c` to use the new bitwise helpers.
   - Add comprehensive unit tests in `tests/test_object.c` verifying flag operations and edge cases.
1. **File Touchpoints**:
   - `src/vm_objects/object.h`, `src/vm_objects/object.c`
   - `src/vm/vm.c`
   - `tests/test_object.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Test independent setting, clearing, and querying of every individual flag bit; ensure setting one flag never mutates or resets other bits; verify GC mark and sweep behavior remains 100% correct.
1. **Zero-Leak Guarantee**: Verify zero memory leaks under `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly with zero compiler warnings.
1. **Milestone Completion & Lesson Extraction**: Upon green tests and zero leaks, update status to `Completed` in this writeup and `✅ Completed` in `roadmap/README.md`, update Mermaid node styling to `:::completed`, and generate the educational lesson in `lessons/`.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 5 (Operators and Expressions, §5.1 Bitwise Operators) and Chapter 10 (Structures and Unions, §10.3 Structure Storage Allocation), detailing bitwise masks and alignment.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 2 (Objects, Functions, and Types, §Alignment), explaining bitmask packing, word boundaries, and `_Static_assert` layout verification.
   - [Bitwise Operators in ISO C](https://en.cppreference.com/w/c/language/operator_arithmetic#Bitwise_arithmetic_operators): Bit masks, bitwise shifts, inversion, and bitwise boolean logic.
   - [Structure Alignment, Padding, and \_Static_assert](https://en.cppreference.com/w/c/language/object#Alignment): Hardware alignment requirements, compiler padding rules, and compile-time size assertions.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Include/object.h ob_flags Architecture](https://github.com/python/cpython/blob/main/Include/object.h): How CPython packs GC tracking bits, immortality, and type flags into single-word headers.
   - [Linux Kernel Page Flags Design](https://www.kernel.org/doc/gorman/html/understand/understand005.html): Production bitflag packing representing page lifecycle states in high-performance kernel code.

# Milestone: Type-Generic Numeric Object Construction

**ID:** `2607f83`\
**Status:** Planned\
**Difficulty:** 1 / 5\
**Focus:** Use C17 `_Generic` to select an existing VM constructor from a numeric expression's C type and evaluate the expression once.\
**Prerequisites:** [Hybrid Reference Counting & Cycle Collection Runtime](393f420_hybrid_gc_runtime.md)

______

## 1. Objective & Technical Scope

1. Add a single convenience macro that sends `int` expressions to `integer_new()` and `float` expressions to `float_new()`. Keep the existing explicit constructors as the shared implementation.
1. Keep the exercise to scalar `int` and `float` inputs. Leave string literals, conversions from additional types, and dispatch on a runtime object's `kind` outside this milestone.

______

## 2. Architectural Design & Invariants

1. The input's C type determines which constructor is called. An unsupported type such as `double` receives a compile-time diagnostic. A caller can use an explicit conversion when that is the intended operation.
1. A supported argument expression is evaluated once per call, even if allocation fails.
1. The result follows the selected constructor's existing contract: an owned reference on success or `NULL` on allocation failure.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Predict the object kind for inputs `7` and `7.0f`. If the integer input is `i++` with `i` initially `7`, what value should the object contain and what value should remain in `i`?
1. **Follow-up case**: The allocator is forced to fail on the `i++` call. What should the caller observe about `i` and the result?

______

## 4. Implementation Steps & Touchpoints

1. Start with the two calls in the [object interface](../src/vm_objects/object.h). Define the macro's supported input types and sketch where selection ends and actual argument evaluation begins.
1. Verify the two constructors through the macro, then add the side-effect and allocation-failure cases in the [object tests](../tests/test_object.c).
1. Use a separate compile-only probe for an unsupported argument so the regular test suite still compiles.

______

## 5. Verification & Acceptance Criteria

1. Verify the result kind and numeric value for an `int` and a `float`. Check that a side-effecting input is evaluated once and returns the pre-increment value in the integer example.
1. Force the selected constructor to fail and check that the macro returns `NULL` with exactly one evaluation. Drop successful results through the ordinary reference-count path and verify `boot_all_freed()`.
1. Under C17, verify that passing a `double` literal produces a diagnostic and that an explicit conversion to `float` keeps the supported contract. Run `just test`, `just coverage`, and `just check`.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [WG14 draft, §6.5.1.1, Generic selection](https://www.open-std.org/jtc1/sc22/wg14/www/docs/n1570.pdf#page=97) specifies matching, diagnostics, and expression evaluation.
1. **After verification**: Compare this compile-time exercise with the planned [Type Descriptor Tables & Function Pointer Dispatch](54d0d12_type_descriptor_vtables.md), where dispatch starts from a VM value's runtime kind.

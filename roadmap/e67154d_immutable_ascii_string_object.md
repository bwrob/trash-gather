# Milestone: Immutable ASCII String Object

**ID:** `e67154d`\
**Status:** Planned\
**Difficulty:** 1 / 5\
**Focus:** Refactor the existing string object to store an immutable, length-prefixed ASCII payload and verify C string interoperability.\
**Prerequisites:** [Hybrid Reference Counting & Cycle Collection Runtime](393f420_hybrid_gc_runtime.md)

______

## 1. Objective & Technical Scope

1. Keep the existing `STRING` kind and give its owned ASCII payload an explicit length. Preserve `string_new()` and `object_len()` behavior while allowing the length query to avoid scanning the text.
1. Define a borrowed C string accessor with an explicit lifetime. Use a separate [string builder](4911b8b_dynamic_string_builder.md) for mutable construction. Unicode decoding and embedded NUL support are outside this exercise.

______

## 2. Architectural Design & Invariants

1. Construction checks allocation size and produces a terminating NUL after the last text byte. A failed constructor leaves no published object or payload.
1. The stored length agrees with the payload, and the payload remains immutable while the object is alive. The borrowed view stays valid only while its owner survives.
1. Compare a separate header plus buffer with a length-prefixed payload allocation. Measure the layout of the chosen type when that helps explain the trade-off.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**:
   1. Pascal strings (length-prefixed) vs C strings (null-terminated).
   2. C99 flexible array members (FAM) and contiguous memory allocation.
   3. Cache locality and single vs two-pointer allocation patterns.
   4. Fast-path string comparison via length mismatch checking.
2. **Socratic Inquiries**:
   1. What is the algorithmic complexity difference between calling `object_len()` on a length-prefixed string versus calling `strlen()` on a plain C string?
   2. Why do production runtimes like CPython (`PyASCIIObject`) and Redis (`sds`) retain the trailing `\0` byte on length-prefixed strings? What would occur if a string without a null terminator were passed to `printf("%s", ...)`?
   3. Why is `memcpy` preferred over `strcpy` when initializing a string object whose length has already been computed?
   4. If two strings have different `length` values, why can string equality comparison immediately return `false` without inspecting any characters?
3. **Failure Modes & Pitfalls**:
   1. Forgetting the `+ 1` null-terminator in allocation sizing, causing buffer overruns when strings are read by standard C routines.
   2. Calling `strlen()` inside hot loops rather than reading `str->length`.
   3. Dereferencing NULL when passed an uninitialized string pointer.

______

## 4. Implementation Steps & Touchpoints

1. Start from the [current string constructor and length operation](../src/vm_objects/object.c). Sketch the owned payload and borrowed C string view.
1. Update construction, length, concatenation, and cleanup paths together for the new representation. Check existing behavior using the [object tests](../tests/test_object.c).
1. Add string value comparison and allocation failure cases before depending on strings for object hashing.

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Constructor verification: Allocate empty string `""`, single-char `"a"`, and multi-word strings, asserting correct length and null-termination.
   2. Polymorphic length: Verify `object_len(new_string("hello")) == 5`.
   3. Equality testing: Confirm identical strings compare equal, differing strings compare false, and length mismatches exit early without comparing contents.
   4. C-string interoperability: Pass `string_cstr()` directly to `strcmp` and standard library formatting.
   5. Garbage collection cleanup: Allocate 1,000 strings, trigger `vm_collect_garbage()`, and assert all memory is reclaimed without leaks.
2. **Zero-Leak Guarantee**: String headers and payload buffers are confirmed 100% freed via `assert(boot_all_freed())`.
3. **Tooling Quality Gates**: `just test` (100% pass under ASan/UBSan), `just lint`, and `just check` pass cleanly.
4. **Milestone Completion & Lesson Extraction**: Upon green tests and zero leaks, update writeup and roadmap status, and generate educational lesson in `lessons/` following the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [C99 Flexible Array Members (FAM)](https://en.cppreference.com/w/c/language/struct): Standard specification and allocation patterns for flexible array members in C.
   - [CPython Compact ASCII Strings (PEP 393)](https://peps.python.org/pep-0393/): Design of contiguous, length-prefixed ASCII string objects in CPython.
2. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Objects/unicodeobject.c](https://github.com/python/cpython/blob/main/Objects/unicodeobject.c): Production C implementation of Python's string layout and length caching.
   - [Redis Simple Dynamic Strings (SDS)](https://github.com/redis/redis/blob/unstable/src/sds.c): Renowned systems string library combining explicit length prefixing with null-termination.

# Milestone: Cycle-Safe String Representation & Object Printing

**ID:** `bf0a981`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Format core objects as human-readable strings (`object_to_string()`), detecting and suppressing recursive loops for cyclic structures (`[...]`), paving the way for the interactive REPL.\
**Prerequisites:** [Dynamic String Builder & Safe Formatting](4911b8b_dynamic_string_builder.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Implement `object_to_string(object_t *obj)` returning a dynamically allocated `char *` containing human-readable representations for the core scalar, list, and tuple types. Later types can extend the formatter as they are introduced.
1. **Scope Boundaries**: Terminal colorization and an interchange format are outside this exercise.

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Pointer Graph**:
   - Recursive formatter using a dynamic string builder buffer:

     ```text
     Integer:  "42"
     Float:    "3.14"
     Bool:     "True"
     String:   "\"hello\""
     Tuple:    "(1, 2, 3)"
     List:     "[1, [2, 3], None]"
     Cyclic:   "[1, 2, [...]]"
     ```

1. **Core Systems Invariants**:
   - Cycle suppression invariant: If a container object is already being visited along the current print callstack, recursion must terminate immediately and emit a cycle indicator (`[...]` for lists, `(...)` for tuples) instead of recursing infinitely.
   - Memory management invariant: The returned string is a standard heap buffer (`malloc`) owned by the caller, who is responsible for calling `free()`.
   - Const-safety invariant: Serializing an object to a string must not mutate its internal data or alter its reference counts.
1. **Architectural Trade-offs**: Detecting cycles during printing requires tracking an active visitation stack (e.g. a small dynamic pointer array), adding minor tracking overhead during printing while guaranteeing immunity against stack overflow crashes.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: 3-color DFS cycle detection (distinguishing an *active recursion stack* of gray nodes—which detects true cycles—from a *global visited set* of black nodes, which would falsely suppress shared non-cyclic DAG subtrees); dynamic string concatenation buffer strategies; Python's `repr()` implementation mechanics.
1. **Socratic Inquiries**:
   - Suppose `x = [1, 2]` and `y = [x, x]` (a shared DAG, not a cycle). What does a global visited set print for `y` versus an active recursion stack, and why is only the active stack correct for `repr()`?
   - What happens if a list contains itself (`list[0] = list`) and you attempt a naive recursive `printf`? Why does the C runtime crash with `SIGSEGV` (stack overflow)?
   - How does Python's `repr()` detect that a list or dictionary is currently being printed?
   - How can you implement a dynamic string buffer in C using `snprintf` and geometric doubling without buffer overflows?
1. **Failure Modes & Pitfalls**: Infinite recursion on cyclic structures; buffer overflow on formatting large strings or deep sequences; memory leaks from untracked intermediate string fragments.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   - Reuse the builder from [Dynamic String Builder & Safe Formatting](4911b8b_dynamic_string_builder.md).
   - Implement cycle-tracking stack `ptr_stack_t *visiting` to record objects currently in the active print recursion chain.
   - Implement recursive formatter `object_format_recursive(object_t *obj, str_builder_t *sb, ptr_stack_t *visiting)` in `src/vm_objects/object.c`.
   - Implement public API `char *object_to_string(object_t *obj)` and `void object_print(object_t *obj)` in `src/vm_objects/object.h` and `src/vm_objects/object.c`.
   - Write comprehensive unit tests in `tests/test_object.c`.
1. **File Touchpoints**:
   - `src/vm_objects/object.h`, `src/vm_objects/object.c`
   - `tests/test_object.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Verify formatting across all types: ints, floats, strings, tuples, empty containers, nested lists, and deliberate self-referencing cycles (`list -> list`).
1. **Zero-Leak Guarantee**: Formatted strings freed by tests leave zero leaked bytes confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly with zero warnings.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 7 (Functions, §7.5 Recursion), explaining recursive stack frames, base cases, and visited-pointer guards.
   - [Robert Nystrom — *Crafting Interpreters* (Genever Benning, 2021)](../resources/nystrom_2021_crafting_interpreters.pdf): Chapter 20 (Hash Tables) and Chapter 26 (Garbage Collection), covering visited sets and cycle detection during recursive graph traversals.
   - [Cycle Detection in Directed Graphs](<https://en.wikipedia.org/wiki/Cycle_(graph_theory)>): Using DFS and visited address sets to detect circular pointer graphs.
   - [Python repr() Protocol and Recursion Suppression](https://docs.python.org/3/reference/datamodel.html#object.__repr__): Language conventions for printing nested containers and displaying `[...]` for self-references.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Python/sysmodule.c Py_ReprEnter Mechanism](https://github.com/python/cpython/blob/main/Python/sysmodule.c): How Python tracks currently printing objects using an internal thread-safe recursion dictionary.
   - [Depth-First Graph Traversal with Visited Sets](https://en.wikipedia.org/wiki/Depth-first_search): Memory-efficient graph traversal techniques avoiding stack overflows on deeply nested structures.

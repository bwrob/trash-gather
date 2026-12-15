# Milestone: Function Objects, Upvalue Cells & Lexical Closures (`closure_t`)

**ID:** `a0c00e1`\
**Status:** Planned\
**Difficulty:** 5 / 5\
**Focus:** Implement first-class bytecode function closures that capture outer local variables via shared heap-allocated upvalue cells (`cell_t`), allowing lexical bindings to outlive their declaring stack frames while remaining collectable when cyclic.\
**Prerequisites:** [Bytecode Calls, Returns & Unwinding](eb33886_bytecode_calls_and_unwinding.md), [Dictionary Tombstone Deletion & Dynamic Rehashing](e883213_dict_tombstone_deletion_and_rehashing.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Introduce first-class `CLOSURE` (and captured `CELL` / upvalue) objects pairing a verified bytecode function chunk with an array of captured lexical variable cells.
   1. Allow inner functions to read and mutate outer local variables both while the enclosing call frame is active on the stack (*open* upvalue or shared cell) and after the enclosing call frame has returned (*closed* / heap-retained cell).
   1. Integrate `CLOSURE` and `CELL` objects into `object_visit_children` and `object_refcount_dec` so recursive closures (`f` captures a cell pointing to `f`) are cleanly reclaimed by the cyclic collector.
1. **Scope Boundaries**:
   1. Class/instance method binding (`self` descriptors) and coroutine frame suspension (`yield`) are outside this exercise.

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Build directly on the call-frame and unwinding stack machinery from [Bytecode Calls, Returns & Unwinding](eb33886_bytecode_calls_and_unwinding.md).
   1. Track all closure and cell allocations through `boot_alloc` / `boot_free` and the VM's cyclic GC.
1. **Core systems invariants**:
   1. **Upward funarg survival**: Popping an outer call frame on normal return or error unwinding must never leave a dangling stack pointer inside an escaped closure; captured variables remain live on the heap as long as any closure references their cell.
   1. **Shared-mutation aliasing**: If two sibling closures (`inc` and `get`) capture the *same* outer local variable `x`, mutating `x` through `inc()` must be immediately observable through `get()`—proving they share one cell rather than copying `x` by value.
   1. **Recursive closure cycle safety**: A self-recursive local function (`let fact = fn(n) ... fact(n-1)`) creates a `closure -> cell -> closure` reference cycle; dropping external roots must allow mark-and-sweep (or trial deletion) to reclaim both.
1. **Design choices**:
   1. Compare Lua's **open-to-closed upvalue** design (`Crafting Interpreters` Ch. 25: point into the stack slot while active, hoist to the cell on frame exit) against CPython's **eager `PyCellObject`** design (`Objects/cellobject.c`: allocate a `cell_t` upfront for any variable known to be captured). What are the stack-unwinding and bytecode complexity trade-offs?

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: The upward Funarg Problem, lexical (static) vs. dynamic scoping, shared mutable cells vs. flat value capture, open vs. closed upvalues, and cyclic closure-environment topologies.
1. **First prediction**: Function `make_counter()` initializes `count = 0`, defines two closures `inc` and `read` both referencing `count`, and returns `(inc, read)`. What happens if each closure copies the `object_t *` value of `count` at creation time instead of sharing an indirection cell when `inc` rebinds `count = count + 1`?
1. **Follow-up case**: An outer frame exits early due to a runtime error partway through execution after one inner closure has already escaped into a global/outer list. What must the unwinding path in `eb33886` do if you chose open stack-pointing upvalues?
1. **CPython Reality Check**: Inspect CPython's `PyCellObject` and `LOAD_DEREF` / `STORE_DEREF` (`just cpython-search "PyCell_New" cellobject`). Why does CPython's compiler statically classify captured locals as "cellvars" and "freevars" so ordinary non-captured locals stay fast flat array slots?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Implement `CELL` and `CLOSURE` object lifecycles (`new`, `object_visit_children`, `object_free_payload`) and test direct cyclic GC reclamation when a cell holds its owning closure.
   1. Add bytecode instructions for creating closures and loading/storing captured cells (`MAKE_CLOSURE`, `GET_UPVALUE` / `LOAD_DEREF`, `SET_UPVALUE` / `STORE_DEREF`) and extend the verifier (`0cd42f8`) to check upvalue indices.
   1. Verify escaped closures (`make_adder`, `make_counter`), shared sibling cells, multi-level nesting (grandchild capturing grandparent local), and unwinding safety.
1. **File touchpoints**:
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) and [src/vm_objects/object.c](../src/vm_objects/object.c)
   1. [src/vm/vm.h](../src/vm/vm.h) and [src/vm/vm.c](../src/vm/vm.c) (and bytecode execution / verification modules)
   1. `tests/test_closure.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Escaped counter & sibling sharing: two closures mutating and reading one shared outer variable after the outer frame has returned and dozens of new frames have overwritten the stack.
   1. Deep lexical capture (3+ nested function levels) and self-recursive local closures reclaimed cleanly by cyclic GC.
   1. Unwinding & allocation failure sweeps via `boot_set_fail_alloc_after` during closure and cell construction.
1. **Zero-Leak Guarantee**: All closures, cells, and captured values are freed cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just coverage`, `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Nystrom — *Crafting Interpreters* (Genever Benning, 2021)](../resources/nystrom_2021_crafting_interpreters.pdf): Chapter 25 (Closures), pp. 485–512, detailing open vs. closed upvalues, shared cell semantics, and stack unwinding.
   - [Lexical Scoping and the Funarg Problem](https://en.wikipedia.org/wiki/Funarg_problem): Why first-class closures break pure LIFO stack allocation of local variables.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Objects/cellobject.c` & `Objects/funcobject.c`](https://github.com/python/cpython/blob/main/Objects/cellobject.c): How CPython represents `co_cellvars`, `co_freevars`, and `func_closure` tuples (`just cpython-search "PyCell_New" cellobject`).
   - [The Implementation of Lua 5.0 (Ierusalimschy et al.)](https://www.lua.org/doc/jucs05.pdf): Classic systems paper introducing open/closed upvalue hoisting.

# Lesson 07: Child Visitor Protocols, Overflow-Safe Allocation & Ownership Invariants

**Branch:** `chore/code-polish`\
**Focus:** Unifying container traversal behind a C function-pointer visitor protocol (`object_visit_children`), centralizing overflow-safe dynamic growth (`mem_realloc_array` / `mem_grow_capacity`), and clarifying pointer ownership and `const`-correctness across `ptr_stack_t`, `tuple_t`, and `list_t`.

______

## 1. System Engineering & Core Concepts

### Function Pointers + `void *ctx` as C's Closure Idiom

Languages like Python let you pass a closure (`lambda child: trace_mark_object(gray_objects, child)`) directly into a traversal helper. ISO C17 has no closures, so generic callbacks split the callable into two explicit arguments:

1. **A function pointer** (`typedef void (*object_visitor_t)(object_t *obj, void *ctx);`) pointing to code in `.text`.
1. **An opaque context pointer (`void *ctx`)** pointing to caller-owned state (a stack local or struct) whose lifetime spans the synchronous traversal.

Crucially, C does **not** permit passing a one-argument function `void (*)(object_t *)` through a two-argument function pointer `void (*)(object_t *, void *)` — calling a function through an incompatible pointer type is Undefined Behavior (ISO C17 §6.3.2.3¶8), even when it happens to work on x86-64 or ARM64 due to register calling conventions. Callbacks that need no state accept `void *ctx` and silence `-Wunused-parameter` portably with `(void)ctx;`.

### Modular Unsigned Arithmetic & Allocation Overflow

In C, `calloc(count, size)` is required to detect `count * size` overflow internally, whereas `malloc(bytes)` and `realloc(ptr, bytes)` only see the already-multiplied `size_t`. If `count * elem_size` wraps modulo $2^{64}$ to a small byte count, `realloc` can *succeed* with a tiny buffer while the container records a huge `capacity` — turning an allocation guard into a heap buffer overflow.

Equally treacherous is **unsigned subtraction underflow**: subtracting a larger value from a smaller `size_t` never produces a negative number; it wraps to near `SIZE_MAX` ($\approx 1.84 \times 10^{19}$ on 64-bit). Overflow guards must always subtract from `SIZE_MAX`, never from the small variable:

```text
Unsafe:  tuple_size - sizeof(*tuple) > SIZE_MAX / sizeof(object_t *)   // 1 - 8 wraps to SIZE_MAX - 6!
Safe:    tuple_size > (SIZE_MAX - sizeof(*tuple)) / sizeof(object_t *) // always well-defined
```

### Non-Owning Pointer Containers vs. `const` Laundering

In C, a generic pointer stack (`ptr_stack_t` storing `void **data`) owns only two allocations: its header struct and its `data` pointer array. It does **not** own the pointees (`frame_t *`, `object_t *`, or stack-allocated test locals).

Because `stack_pop` returns a **mutable** `void *` (which callers like `vm_mark`, `vm_sweep`, and `vm_free` mutate or `free()`), `stack_push` cannot accept `const void *obj` without discarding `const` on assignment (`-Werror=discarded-qualifiers`). Allowing a `const void *` in and a mutable `void *` out would let callers silently strip `const` from read-only objects (e.g., string literals in `.rodata`).

______

## 2. Pitfalls, Failure Modes & Diagnosis

### Pitfall A: Collapsing `object_free` and `vm_sweep` into One Visitor

While eliminating `object_decref_children(obj, bool live_only)`, we intentionally tested two broken simplifications to observe the exact failure modes:

1. **Marked-only decref everywhere (`if (obj->is_marked)`):** All GC tests passed, but **7 pure refcounting tests failed** (`tuple/vector3_refcounting`, `list/list_free`, `refcount/cycle_limitation`, etc.). Outside a GC cycle, `is_marked` is `false` for every live object, so `object_free` skipped every child and leaked them.
1. **Unconditional decref everywhere:** 138/139 tests passed, and `object/len_cyclic_containers` crashed immediately with ASan `heap-use-after-free`:

```text
==787281==ERROR: AddressSanitizer: heap-use-after-free on address 0xfc5f932e0338
READ of size 4 at 0xfc5f932e0338 thread T0
    #0 in object_free_payload src/vm_objects/object.c:47
    #1 in vm_sweep src/vm/vm.c:46
freed by thread T0 here:
    #2 in object_free src/vm_objects/object.c:101
    #3 in object_refcount_dec src/vm_objects/object.c:33
    #7 in vm_sweep src/vm/vm.c:45
```

On a self-referential cycle `L -> L` (`refcount == 1`, `is_marked == false`), `vm_sweep` Pass 1 decref'd `L`'s own child `L`, dropping `L->refcount` to `0` and freeing `L` *mid-sweep* right before `object_free_payload(L)` read `L->kind`.

### Pitfall B: `realloc(ptr, 0)` Freeing the Original Buffer

When `mem_grow_capacity` returned `0` on overflow and `mem_realloc_array` checked only `elem_size == 0` (not `count == 0`), calling `mem_realloc_array(arr, 0, sizeof(int))` invoked `realloc(arr, 0)`. On glibc, `realloc(ptr, 0)` **frees `ptr`** and returns `NULL` — turning a supposed no-op failure into a dangling pointer caught by `memory/realloc_array_guards_and_oom`:

```text
==863297==ERROR: AddressSanitizer: heap-use-after-free on address 0xfc1edfde02b0
    #0 in test_mem_realloc_array_guards_and_oom tests/test_memory.c:76
freed by thread T0 here:
    #1 in boot_realloc vendor/bootlib/bootlib.c:436
    #2 in mem_realloc_array src/utils/memory.c:24
```

### Pitfall C: Order of Validation vs. Allocation & `sizeof(T)` vs. `sizeof(T *)`

Two adversarial probes in `tuple/tuple_guards_and_overflow` caught three distinct bugs in `tuple_new`:

1. **Unsigned underflow** (`tuple_size - sizeof(tuple_t *) > ...`) broke all 17 tuple tests by rejecting every tuple with `size < 8`.
1. **7× heap over-allocation:** `malloc(sizeof(*tuple) + tuple_size * sizeof(object_t))` allocated 56 bytes per slot instead of 8 bytes (`sizeof(object_t *)`), caught by asserting `boot_ptr_size(tup->data.v_tuple) == sizeof(tuple_t) + sizeof(object_t *)`.
1. **Validate-after-allocate leak:** Calling `tuple_new_obj(size)` before checking `objects[i] == NULL` leaked a tracked `object_t` with `0xAA`-poisoned `elements[]` whenever an element was `NULL`. Conversely, looping over `objects[i]` *before* checking `size` overflow caused ASan `stack-buffer-overflow` on `tuple_new(items, SIZE_MAX)`.

### Pitfall D: Refcount Self-Assignment in `list_set`

Decrementing `elements[index]` before incrementing `value` triggers a use-after-free when `list[index]` is the **sole owner** (`refcount == 1`) of `value` and a caller runs `list_set(list, index, value)`.

______

## 3. Architectural Solutions & Mental Models

### Single Traversal, Separate Visitors

Both `object_free` (pure refcounting) and `vm_sweep` / `trace_blacken_object` (tracing GC) now share a single `switch (obj->kind)` in `object_visit_children`:

```text
                 object_visit_children(obj, visitor, ctx)
                  /                 |                  \
                 v                  v                   v
        trace_blacken_object   object_free           vm_sweep (Pass 1)
        visitor: mark + push   visitor: decref all   visitor: decref ONLY if
        ctx: gray_objects      ctx: NULL             child != NULL && child->is_marked
```

- **Performance trade-off:** Within `object.c`, `-O2`/`-O3` inlines and devirtualizes the callback completely. Across translation units (`vm.c` → `object.c` without LTO), the indirect call is monomorphic per container (~100% branch-predicted, ~2–4 cycles), which is negligible compared to the 15–200+ cycle L2/L3/RAM stalls of GC pointer chasing.
- **Safety invariant:** Adding a new container type (`DICT`, `CLOSURE`) requires updating **one** traversal switch, preventing silent GC leaks from forgetting either tracing or sweeping.

### Fail-Fast Validation Order for Variable-Length Constructors

For any constructor taking `(elem_t **items, size_t count)`:

1. **Cheap scalar guards first ($O(1)$, no pointer dereference):** `count == 0`, `items == NULL`, and `count` overflow check.
1. **Input validation scan ($O(N)$, no heap allocation yet):** verify `items[i] != NULL`.
1. **Heap allocation & ownership transfer last:** allocate exact byte count (`sizeof(*hdr) + count * sizeof(hdr->elements[0])`), copy pointers, and increment refcounts.

No rollback is needed for steps 1–2 because no memory has been allocated yet.

### `Py_SETREF` Ordering for Container Slot Mutation

Whenever replacing a refcounted pointer slot:

1. Save `old = slot`.
1. Increment `new_val` (`object_refcount_inc(new_val)`) **first**.
1. Store `slot = new_val`.
1. Decrement `old` (`object_refcount_dec(old)`) **last**.

Self-assignment (`old == new_val`, `refcount == 1`) transitions `1 → 2 → 1` safely instead of `1 → 0 (free!) → UAF`.

______

## 4. What Changed in Memory

### Tuple Payload Footprint (64-bit Linux, `aarch64`, GCC `-std=c17`)

Measured via `boot_ptr_size()` in `tests/test_tuple.c`:

- **Before (`sizeof(object_t)` = 56 bytes per slot):** a 1-element `tuple_t` allocated `8 + 56 = 64` bytes (56 bytes per slot, 48 bytes wasted per element).
- **After (`sizeof(tuple->elements[0])` = 8 bytes per slot):** a 1-element `tuple_t` allocates `8 + 8 = 16` bytes — an exact 4× reduction for 1-tuples and ~7× reduction for large tuples.

### Ownership Boundary of `ptr_stack_t`

```text
ptr_stack_t (owned by stack_new / stack_free)
  +-------------------+
  | count             |
  | capacity          |
  | data -------------+--> [ ptr0 | ptr1 | ... ]  (array owned by stack_new / stack_free)
  +-------------------+        |      |
                               v      v
                           [borrowed targets: owned by caller / vm_free / frame_free]
```

Renaming `vm_stack_t` → `ptr_stack_t` makes this non-owning boundary explicit in the type name.

______

## 5. Tooling Insights & Workflow Takeaways

- **Root-relative includes (`-Isrc` only):** Removing subdirectory `-Isrc/utils -Isrc/vm -Isrc/vm_objects` prevented `#include "memory.h"` from colliding with the POSIX `<memory.h>` system header and made cross-module dependencies explicit (`"utils/memory.h"`, `"vm/stack.h"`, `"vm_objects/object.h"`).
- **Extending `clang-tidy` to `vendor/bootlib/` and `tests/`** (with a scoped `tests/.clang-tidy`) immediately caught real padding waste in `boot_alloc_t` (reordering fields saved 8 bytes per tracked allocation) and signed-bitwise shifts in `hash_ptr`.
- **Adversarial tests pay off immediately:** Adding `boot_ptr_size` checks, `count == 0` / `SIZE_MAX` probes, `vm->objects->count` leak assertions, and sole-owner self-assignment tests caught 4 real bugs that happy-path tests completely missed.

### Transfer Case — Predict Before Reading

Suppose you implement `list_pop(object_t *list, int64_t index)` next in milestone `d7b5feb`, and a caller pops the only remaining element `x` (`x->refcount == 1`) from a list:

```c
object_t *item = list->elements[idx];
object_refcount_dec(item);   // <-- Bug or correct?
list->size--;
return item;
```

**Predict:** What happens if `list_pop` calls `object_refcount_dec(item)` before returning `item` to the caller?

<details>
<summary>Explanation</summary>

When the list was the **sole owner** of `item` (`refcount == 1`), calling `object_refcount_dec(item)` drops `refcount` to `0` and **frees `item` before returning it**, handing the caller a dangling pointer (instant `heap-use-after-free` on the next read). `list_pop` performs an **ownership transfer** (the list gives up its reference and the caller inherits it), so `refcount` stays unchanged (`1 → 1`) until the caller later calls `object_refcount_dec(item)`.

</details>

______

## 6. Recommended Reading & Literature References

- [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf):
  - Chapter 2 (Objects, Functions, and Types, §Type Qualifiers > `const`, p. 62): `const` pointer qualification rules and why discarding `const` leads to Undefined Behavior.
  - Chapter 3 (Arithmetic Types, §Unsigned Integers > Wraparound, pp. 68–70): unsigned modular wraparound and subtraction underflow pitfalls.
  - Chapter 6 (Dynamically Allocated Memory, §Memory Management Functions > The `reallocarray` Function, p. 137): multiplication overflow before `realloc` and `realloc(NULL, newsize)` equivalence to `malloc`.
- [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 13 (Advanced Pointer Topics, §13.3.1 Callback Functions, pp. 358–359): passing function pointers to decouple generic traversal from element-specific actions.
- [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd ed., 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 6 (Comparing Garbage Collectors, §6.6 A unified theory of garbage collection, p. 124): duality between tracing and reference-counting child scans.
- ISO/IEC 9899:2018 (C17): §6.3.2.3¶8 (function pointer type compatibility), §7.22.3.5 (`realloc` semantics for `NULL` and zero sizes).

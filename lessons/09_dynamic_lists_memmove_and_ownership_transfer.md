# Lesson 09: Dynamic Lists, Overlapping `memmove` Shifts, and Ownership Transfer

**Branch:** `milestone/d7b5feb-dynamic-resizable-list`
**Focus:** Grow and mutate a reference-counted dynamic list in ISO C17 with amortized $O(1)$ appends, strong OOM/overflow failure safety, exact overlapping buffer shifts via `memmove`, and reference ownership transfer on `list_pop`.

______

## 1. System Engineering & Core Concepts

### Dense Sequences vs. Sparse Slots (`list_new(void)`)

A dynamic array separates **logical length** (`size`) from **allocated backing storage** (`capacity`). Choosing whether empty slots are exposed as logical elements shapes every other operation:

- **Sparse fixed-size construction (`list_new(size_t n)`):** Initializes `n` logical slots to `NULL`. Every reader, writer, and GC tracer must tolerate `NULL` holes inside `[0, size)`. Calling `calloc(0, sizeof(object_t *))` for an empty list also runs into **ISO C17 §7.22.3**, where zero-sized allocations are implementation-defined (returning either `NULL` or a non-dereferenceable unique pointer).
- **Dense empty construction (`list_new(void)`):** Starts with `size = 0`, `capacity = 0`, `elements = NULL` (zero heap allocation for the backing buffer). Every index in `[0, size)` is guaranteed to hold a live `object_t *`. `list_set` becomes strictly an overwrite of an existing element, while `list_append` and `list_insert` grow the sequence. Two ISO C17 guarantees make `elements = NULL` seamless: `realloc(NULL, n)` behaves identically to `malloc(n)` (§7.22.3.5) and `free(NULL)` is a no-op (§7.22.3.3).

### Geometric Growth & Two-Stage Overflow Guards

Growing capacity by a constant factor (doubling from `MIN_CAPACITY = 8` via `mem_grow_capacity`) achieves **amortized $O(1)$** appends: across $N$ appends, total element copies form a geometric series $\sum_{k} 2^k < 2N$.

Before passing a resized count to `realloc`, two distinct `size_t` overflow boundaries must be checked:

1. **Element-count overflow:** `current > SIZE_MAX / GROWTH_FACTOR` (caught by `mem_grow_capacity` returning `0`).
2. **Byte-size multiplication overflow:** `new_capacity > SIZE_MAX / sizeof(object_t *)` (caught by `mem_realloc_array` returning `NULL` before computing `new_capacity * sizeof(object_t *)`).

### Overlapping Shifts: `memmove` vs. `memcpy`

- **ISO C17 §7.24.2.1 (`memcpy`):** Source and destination parameters are `restrict`-qualified; copying between overlapping ranges is **undefined behavior**.
- **ISO C17 §7.24.2.2 (`memmove`):** Guaranteed safe for overlapping ranges (behaving as if copied through a temporary buffer), and typically SIMD-vectorized in libc over contiguous 8-byte pointer arrays.
- **Zero-byte calls (ISO C17 §7.24.1p2):** `memmove(dest, src, 0)` is well-defined *only* when both pointers are valid (including one-past-the-end pointers `&arr[n]`), never `NULL`. Guarding tail pops (`index < size - 1`) and tail inserts (`index < size`) avoids both `NULL` pointer traps and unnecessary libc call overhead on the hottest LIFO paths.

______

## 2. Pitfalls, Failure Modes & Diagnosis

Several real failure modes surfaced during micro-loop development and adversarial testing:

1. **Struct Copy-by-Value Trap (`list_t list_data = list->data.v_list;`):**
   - Copying `list_t` by value onto the stack meant `list_append` mutated the stack local (`list_data.elements`, `list_data.capacity`, `list_data.size`) and discarded it on return—leaving `list->data.v_list` with `size == 0`, `elements == NULL`, and leaking the newly allocated buffer.
   - **Fix:** Extract a checked pointer (`static list_t *list_data(object_t *obj)` returning `&obj->data.v_list`), which simultaneously enforces `obj != NULL && obj->kind == LIST` and guarantees in-place mutation.

2. **Swallowed OOM in a `void` Helper (`list_ensure_capacity`):**
   - Refactoring growth into `static void list_ensure_capacity(list_t *data)` caused `list_append` and `list_insert` to continue executing after `mem_realloc_array` returned `NULL`.
   - **Observed failure:** `list/list_append_alloc_failure`, `list/list_append_capacity_overflow`, `list/list_insert_alloc_failure`, and `list/list_insert_capacity_overflow` all failed under `boot_set_fail_alloc_after(0)` and synthetic `SIZE_MAX` boundaries.
   - **Fix:** Return `bool` from `list_ensure_capacity` and abort immediately (`if (!list_ensure_capacity(data)) return false;`) before shifting elements or incrementing `value->refcount`.

3. **Asymmetric Shift Counts (`list_pop` vs. `list_insert`) & Unsigned Underflow:**
   - In `list_pop`, `elements[index]` is **removed**, so only `[index + 1, size)` shifts left (`size - index - 1` elements, skipped when `index == size - 1`).
   - Reusing `if (index < data->size - 1)` and `data->size - index - 1` in `list_insert` caused two bugs:
     - On an empty list (`size == 0`, `index == 0`), unsigned `0 - 1` wrapped to `SIZE_MAX`, making `0 < SIZE_MAX` true and passing a massive byte count to `memmove`.
     - On a non-empty list, `elements[index]` is **kept** and must move right along with everything after it—so `list_insert` must check `index < data->size` and shift `data->size - index` elements.
   - **Observed failure:** `list/list_insert_positions_and_order` and `list/list_insert_alloc_failure` caught the missing last-element shift immediately.

4. **Developer Takeaway (`memmove`):**
   - Working through `list_pop` and `list_insert` highlighted how powerful `memmove` is for contiguous pointer arrays: a single call handles arbitrary overlapping shifts in either direction safely and at hardware memory-bandwidth speed, while a simple `index < size` / `index < size - 1` guard keeps tail operations $O(1)$.

______

## 3. Architectural Solutions & Mental Models

### Checked Downcast Helper ("Parse, Don't Validate")

```c
static list_t *list_data(object_t *obj)
{
    if (!list_check(obj))
    {
        return NULL;
    }
    return &obj->data.v_list;
}
```

Every `list_*` operation obtains `list_t *data = list_data(list);` first. It is structurally impossible to read `v_list` without passing `list_check` or to mutate a stack copy by accident.

### Ownership Transfer on `list_pop`

When a container holds a sole-owned reference (`elem->refcount == 1`):

- `list_append` / `list_insert`: **Acquire** a new reference (`object_refcount_inc(value)`) *after* allocation succeeds.
- `list_pop` / `list_pop_tail`: **Transfer** the list's existing reference directly to the caller—**no `inc` and no `dec`**. Calling `object_refcount_dec` inside `list_pop` would free a sole-owned object and return a dangling pointer.

### CPython Reality Check (`Objects/listobject.c`)

Inspecting CPython's `Objects/listobject.c` via `just cpython-view` reveals how production constraints shape the same underlying dynamic-array design:

| Mechanism | `trash-gather` (`src/vm_objects/list.c`) | CPython (`Objects/listobject.c`) | Production Constraint |
| :--- | :--- | :--- | :--- |
| **Growth policy** | 2× doubling from `MIN_CAPACITY = 8` | Mild ~1.125× over-allocation: `(newsize + (newsize >> 3) + 6) & ~3` | Reduces peak memory waste on huge lists while preserving amortized $O(1)$ |
| **Shrinking on `pop`** | Capacity unchanged (infallible `pop`) | Shrinks when `newsize < allocated / 2` and `allocated > LIST_SMALL_ALLOCATED`; never fails if `realloc` returns `NULL` | Avoids `realloc` churn on small lists and prevents boundary thrashing |
| **Overlapping shift** | Standard C `memmove` | Standard `memmove` with GIL; `ptr_wise_atomic_memmove` (`_Py_atomic_store_ptr_release`, forward for `dest < src`, backward for `dest >= src`) for shared lists under `Py_GIL_DISABLED` | Prevents torn pointer reads during lock-free concurrent `lst[i]` in PEP 703 free-threaded builds |
| **Out-of-bounds `insert`** | Rejects `index > size` with `false` | `ins1` clamps `where > n` to `n` (and `where < 0` to `0`) | Python defines `a.insert(i, x)` as slice assignment `a[i:i] = [x]` |

______

## 4. What Changed in Memory

### Strong Failure Safety on Full-Capacity Growth

```text
Before list_append(list, C) on full list (size == capacity == 2):
  list->data.v_list: { size: 2, capacity: 2, elements: 0x1000 }
  0x1000: [ A (rc=2) | B (rc=2) ]         C (rc=1)

If mem_realloc_array(0x1000, 8, 8) returns NULL:
  - realloc leaves 0x1000 live and intact (ISO C17 §7.22.3.5)
  - data->elements and data->capacity are NOT overwritten
  - object_refcount_inc(C) is NOT called (C stays rc=1)
  - list remains valid: [ A, B ], size=2, capacity=2
```

### Sole-Owner Reference Transfer on `list_pop`

```text
Before list_pop(list, 0):
  list: [ 0: X ]  (size = 1)       X->refcount == 1 (list is sole owner)

After popped = list_pop(list, 0):
  list: [ _ ]     (size = 0, elements[0] = NULL)
  popped == X     (X->refcount == 1, caller is now sole owner)

After object_refcount_dec(list):
  list is freed; X is STILL alive (rc=1) until caller calls object_refcount_dec(popped).
```

______

## 5. Tooling Insights & Workflow Takeaways

- **Step-by-Step Oracle Testing (`test_list_interleaved_mutation_oracle`):** Comparing every interleaved `append`, `insert`, `set`, `pop`, and `pop_tail` against a plain C reference array immediately exposes subtle shift-count bugs that single-operation happy-path tests miss.
- **Dual Overflow Boundary Probing (`boot_total_alloc_count()`):** Testing both `cap = SIZE_MAX / 2 + 1` (element count overflow) and `cap = (SIZE_MAX / sizeof(object_t *) / 2) + 1` (byte-size multiplication overflow) verifies that neither path attempts an allocation.
- **Static Analysis & Toolchain Tuning:** `clang-tidy`'s `bugprone-easily-swappable-parameters` flagged `list_append(object_t *list, object_t *value)` because every runtime value shares the uniform `object_t *` type; disabling that single check in `.clang-tidy` aligns static analysis with a dynamically typed C VM architecture.

### Transfer Check (Predict Before Reading)

Suppose you later implement **in-place slice deletion** `list_delete_range(list, lo, hi)` removing all elements in the half-open range `[lo, hi)` (where `0 <= lo <= hi <= size`):

1. Which two steps must happen to the elements in `[lo, hi)` and `[hi, size)`—and in what order—to avoid leaking elements or use-after-free?
2. How many elements does a single `memmove` call shift left?

<details>
<summary>Answer & explanation</summary>

1. **First**, call `object_refcount_dec(elements[i])` for every `i` in `[lo, hi)` *before* overwriting their pointers. **Second**, shift the surviving tail `[hi, size)` left into `[lo, lo + (size - hi))` with a single `memmove`, then update `size -= (hi - lo)` and clear the newly vacated trailing slots `[size, old_size)` to `NULL`.
2. `memmove` shifts **`size - hi`** elements (`&elements[lo]` ← `&elements[hi]`, `(size - hi) * sizeof(object_t *)` bytes)—and can be skipped when `hi == size` (deleting a suffix).

</details>

______

## 6. Recommended Reading & Literature References

- [Robert Nystrom — *Crafting Interpreters* (Genever Benning, 2021)](../resources/nystrom_2021_crafting_interpreters.pdf): Chapter 14 (*Chunks of Bytecode — A dynamic array of instructions*, PDF pp. 231–234), detailing geometric capacity growth, minimum capacity thresholds, and amortized $O(1)$ append pacing.
- [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 6 (*Dynamically Allocated Memory — The `realloc` Function & The `reallocarray` Function*, PDF pp. 136–137), explaining how `realloc` preserves the original block on failure and why overwriting the original pointer leaks memory.
- **ISO/IEC 9899:2018 (C17):** §7.22.3 (`calloc(0, ...)` implementation-defined behavior, `realloc(NULL, n)` equivalence to `malloc(n)`), §7.24.1p2 (`memmove` zero-length pointer validity), §7.24.2.1–§7.24.2.2 (`memcpy` vs. `memmove` overlap guarantees).
- **CPython Reference:** `Objects/listobject.c` (`list_resize`, `py_list_resize`, `ins1`, `ptr_wise_atomic_memmove`, `list_pop_impl`).

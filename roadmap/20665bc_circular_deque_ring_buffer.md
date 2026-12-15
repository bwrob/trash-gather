# Milestone: Circular Deque & Ring Buffer

**ID:** `20665bc`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Implement a resizable circular deque (`deque_t`) backed by a ring buffer, supporting amortized $O(1)$ push and pop at both ends with modular wrap-around and safe linearization on growth.\
**Prerequisites:** [Dynamic Resizable List Mutations](d7b5feb_dynamic_resizable_list.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Introduce a `DEQUE` object kind backed by a circular array with `head`, `count`, and `capacity` metadata.
   1. Support amortized $O(1)$ `deque_push_back`, `deque_push_front`, `deque_pop_front`, `deque_pop_back`, and $O(1)$ `deque_peek_front` / `deque_peek_back` / `deque_len`.
   1. Integrate `DEQUE` with reference-count release and GC child visitation so only live logical slots are traced or decremented.
1. **Scope Boundaries**:
   1. Thread synchronization for producer-consumer queues belongs to [Thread-Safe Task Queue (Mutex & Condvar)](714027a_thread_safe_task_queue.md).
   1. Arbitrary mid-sequence insertion, slicing, and rotation helpers are outside this exercise.

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Reuse the existing `object_t` ownership rules (`object_refcount_inc`, `object_refcount_dec`) and `object_visit_children` traversal contract in [object.h](../src/vm_objects/object.h) and [object.c](../src/vm_objects/object.c).
   1. Track all buffer allocations through `boot_alloc` / `boot_realloc` / `boot_free` and guard growth math against `size_t` overflow.
1. **Core systems invariants**:
   1. **Logical-to-physical mapping**: Element $i \in [0, \text{count})$ lives at physical slot $(\text{head} + i) \bmod \text{capacity}$. Slots outside that range are logically empty and must never be traced or decremented.
   1. **Growth linearization**: When resizing from `old_cap` to `new_cap`, wrapped elements spanning the end of the old buffer must be copied in logical order starting at index `0` (resetting `head = 0`) so modular arithmetic remains valid under the new modulus.
   1. **Rollback on failure**: If growth fails under allocation pressure, the existing buffer, `head`, `count`, and all element refcounts remain unchanged.
   1. **Pop ownership transfer**: Popping from either end transfers ownership to the caller (or follows the documented borrow/transfer contract) and clears the vacated slot so stale pointers cannot linger.
1. **Design choices**:
   1. Compare storing `(head, count)` versus `(head, tail)` with a sentinel empty slot. What does each representation cost in wasted capacity and branch simplicity?
   1. Compare power-of-two capacity with bitmask wrap-around (`& (capacity - 1)`) versus general capacity with `%`. Decide whether unsigned subtraction wrap-around needs explicit guarding when moving `head` backward.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Circular arrays (ring buffers), amortized doubling analysis, modular arithmetic for unsigned indices, FIFO/LIFO duality, and contiguous memory locality versus linked-node queues.
1. **First prediction**: A deque of capacity `4` has `head = 3`, `count = 3` (logical elements at physical indices `3, 0, 1`), and you push a fifth element, doubling capacity to `8`. What goes wrong if you call `realloc` in place without relocating elements?
1. **Follow-up case**: `head` is `0` and you call `deque_push_front`. How do you compute the new `head` index in unsigned `size_t` arithmetic without underflowing or invoking undefined behavior?
1. **CPython Reality Check**: After your ring buffer passes, inspect CPython's `collections.deque` (`just cpython-search "BLOCKLEN" _collectionsmodule`). Why does CPython use a doubly linked list of 64-element blocks instead of a single doubling ring buffer—what latency vs. memory-overhead trade-off does it make?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Start with `deque_new`, `deque_push_back`, and `deque_pop_front` on a fixed capacity without growth, verifying FIFO order and wrap-around across the array boundary.
   1. Add `deque_push_front` and `deque_pop_back`, verifying LIFO and mixed double-ended operations.
   1. Add geometric growth with wrap-around linearization and inject an allocation failure right at the growth threshold.
   1. Wire `DEQUE` into `object_visit_children`, `object_refcount_dec`, and GC cycle collection.
1. **File touchpoints**:
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) and [src/vm_objects/object.c](../src/vm_objects/object.c)
   1. `src/vm_objects/deque.h` and `src/vm_objects/deque.c` (or alongside [list.c](../src/vm_objects/list.c))
   1. `tests/test_deque.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Wrap-around stress: repeatedly push and pop so `head` wraps around the backing array multiple times before triggering growth.
   1. Growth from every possible `head` offset (`0` through `capacity - 1`), verifying exact logical order preservation.
   1. Allocation failure sweeps via `boot_set_fail_alloc_after` during creation and growth, verifying zero leaks and intact pre-failure contents.
   1. Cyclic reference test: a deque referencing itself (directly or via a list) is reclaimed cleanly by mark-and-sweep GC.
1. **Zero-Leak Guarantee**: All deque buffers and contained objects are freed cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Chapter 4 (Abstract Data Types, §4.6 FIFO Queues and Generalized Queues), covering array-based circular queues and wrap-around invariants.
   - [Circular Buffer Data Structure](https://en.wikipedia.org/wiki/Circular_buffer): Mechanics of ring buffers, head/count indexing, and wrap-around linearization.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython `Modules/_collectionsmodule.c` (`deque`)](https://github.com/python/cpython/blob/main/Modules/_collectionsmodule.c): How CPython implements `collections.deque` as a doubly linked list of fixed-size 64-element blocks to avoid $O(n)$ resize spikes.
   - [Amortized Analysis of Dynamic Tables](https://en.wikipedia.org/wiki/Dynamic_array): Potential-method proof for $O(1)$ amortized growth and trade-offs of shrinking policies.

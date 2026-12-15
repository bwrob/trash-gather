# Milestone: Doubly Linked Lists (`linked_list_t`)

**ID:** `11c2c6a`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Implement a node-based doubly linked list with bidirectional `prev`/`next` pointers, mastering $O(1)$ end/interior unlinking while stress-testing cyclic GC reclamation on dense mutual reference loops.\
**Prerequisites:** [Dynamic Resizable List Mutations](d7b5feb_dynamic_resizable_list.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement a bidirectional doubly linked list (`LINKED_LIST` and node representation) supporting $O(1)$ `push_front`, `push_back`, `pop_front`, `pop_back`, and $O(1)$ interior node unlink.
   1. Maintain symmetric `prev` / `next` references across every adjacent pair so unrooted multi-node lists form dense mutual cycles ($A \leftrightarrow B \leftrightarrow C$) reclaimed cleanly by mark-and-sweep GC.
   1. Contrast heap-allocated wrapper nodes (`node -> value`) against contiguous `list_t` arrays (`d7b5feb`) and prepare directly for zero-allocation intrusive circular lists in [Container-Only Intrusive GC Tracking & Tuple Untracking](b6b4d14_container_only_intrusive_gc_tracking.md).
1. **Scope Boundaries**:
   1. Intrusive negative-offset `gc_head_t` rings belong to [Container-Only Intrusive GC Tracking & Tuple Untracking](b6b4d14_container_only_intrusive_gc_tracking.md).
   1. Lock-free concurrent lists and unrolled skip lists are outside this exercise.

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Route child traversal through `object_visit_children` and reference ownership through `object_refcount_inc` / `object_refcount_dec` in [object.h](../src/vm_objects/object.h).
   1. Pair with [Trashcan Deferred Deallocation](9197f23_trashcan_deferred_deallocation.md) (or test bounded depths first) when tearing down long chains.
1. **Core systems invariants**:
   1. **Bidirectional link symmetry**: For every internal edge $u \to v$, `u->next == v` if and only if `v->prev == u`, and `count` equals the exact number of reachable nodes from `head` to `tail`.
   1. **Immediate cycle formation**: Any list with $\ge 2$ GC-managed node objects creates mutual strong reference cycles (`rc >= 2` internally) that pure reference counting cannot free once external handles drop—requiring cyclic GC sweep.
   1. **Clean splice & pop decoupling**: Unlinking a node updates both neighbors (or head/tail/sentinel links), nulls the removed node's `prev`/`next` pointers, and balances reference counts so popped nodes do not retain the rest of the list.
1. **Design choices**:
   1. Compare `head` / `tail` nullable pointers (4 boundary cases on insert/remove) against a circular dummy sentinel node (`sentinel.next = head`, `sentinel.prev = tail`, zero `NULL` branches!).
   1. Compare making individual nodes full `object_t` instances (stressing cyclic GC directly) vs. internal raw structs owned exclusively by one outer `LINKED_LIST` `object_t`. Explain what each choice means for reference cycles and external node handles!

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Doubly linked list splicing, circular sentinel dummy nodes vs. nullable `head`/`tail` pointers, spatial locality & L1 cache misses on pointer chasing vs. contiguous dynamic arrays, and two-phase GC sweep safety on cyclic node graphs.
1. **First prediction**: Two adjacent GC-managed nodes `A <-> B` have no external references after their parent handle is dropped. Trace each node's `refcount`—why does neither reach `0`, and why would freeing `A` immediately during a *single-pass* GC sweep cause a `heap-use-after-free` when sweeping `B`?
1. **Follow-up case**: Compare removing the only element of a 1-element list under a `(head, tail)` representation versus a circular sentinel representation. Which pointer writes execute in each design?
1. **CPython Reality Check**: Notice that Python has no separate `LinkedList` builtin (`collections.deque` uses 64-element blocks instead for cache locality), yet CPython's internal GC relies everywhere on circular sentinel doubly linked lists (`PyGC_Head` in `Include/internal/pycore_gc.h`). Why are linked lists poor general-purpose user containers on modern CPUs, yet ideal for intrusive allocator/GC bookkeeping?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Design the list/node layout and implement `new`, `push_back`, `pop_front`, and a test-side structural validator asserting `head`/`tail` symmetry and exact `count`.
   1. Add `push_front`, `pop_back`, and interior unlink, testing 0-element, 1-element, and 2-element boundary transitions.
   1. Wire into `object_visit_children` and verify that dropping an unrooted 1,000-node cyclic list reclaims every node cleanly during GC collection.
   1. Inject allocation failures via `boot_set_fail_alloc_after` mid-push to verify intact list symmetry and zero leaks.
1. **File touchpoints**:
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) and [src/vm_objects/object.c](../src/vm_objects/object.c) (or `src/vm_objects/linked_list.h`, `src/vm_objects/linked_list.c`)
   1. `tests/test_linked_list.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Boundary transitions: empty $\to$ 1 $\to$ 2 $\to$ 1 $\to$ empty via every combination of `push_front`/`push_back`/`pop_front`/`pop_back`, running the bidirectional symmetry checker after each step.
   1. Cyclic reclamation: detach a 1,000-node list (and a list whose payload references the list itself) and verify full reclamation on GC sweep.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` confirming failed pushes leave existing nodes and `count` untouched.
1. **Zero-Leak Guarantee**: All list headers, nodes, and values are freed cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just coverage`, `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 12 (§12.3 Doubly Linked Lists), pp. 336–348, detailing bidirectional pointer splicing and boundary elimination.
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Chapter 3 (§3.3–§3.4 Elementary Data Structures: Linked Lists), covering circular lists, dummy head sentinels, and pointer-manipulation invariants.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [Linux Kernel Intrusive `list_head`](https://kernelnewbies.org/FAQ/LinkedLists): How systems C eliminates wrapper-node allocations via circular intrusive sentinel rings.
   - [CPython `Include/internal/pycore_gc.h`](https://github.com/python/cpython/blob/main/Include/internal/pycore_gc.h): How CPython threads doubly linked rings through every tracked container (`just cpython-search "gc_list" gc`).

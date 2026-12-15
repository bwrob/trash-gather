# Milestone: Doubly Linked Lists (`linked_list_t`)

**ID:** `11c2c6a`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Implement node-based doubly linked lists with mutual `prev`/`next` reference cycles to stress-test cyclic GC discovery, traversal, and reclamation.\
**Prerequisites:** [Hybrid Reference Counting & Cycle Collection Runtime](393f420_hybrid_gc_runtime.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Implement a bidirectional sequence container `linked_list_t` composed of individually heap-allocated `list_node_t` objects with mutual reference cycles ($A \\leftrightarrow B$).
1. **Scope Boundaries**: Unrolled linked lists and lock-free lists are deferred to advanced concurrency milestones.

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Pointer Graph**:
   - Node and list structures:

     ```c
     typedef struct {
       object_t *value;
       object_t *prev;
       object_t *next;
     } list_node_t;

     typedef struct {
       size_t count;
       object_t *head;
       object_t *tail;
     } linked_list_t;
     ```

1. **Core Systems Invariants**:
   - Immediate cycle invariant: Every adjacent node pair forms a reference cycle where `node->next->prev == node`.
   - Cycle termination invariant: Tracing must terminate despite bidirectional loops by checking `!child->is_marked` before pushing to the gray stack.
   - Decoupling invariant: Unlinking or popping a node must clear adjacent pointer references and decrement reference counts appropriately.
1. **Architectural Trade-offs**: Doubly linked lists permit $O(1)$ head/tail splicing without array shifts, but scatter node allocations across the heap, increasing pointer overhead and cache misses.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Dense cyclic graph reachability; bidirectional digraph traversal; pointer chasing vs cache line locality.
1. **Socratic Inquiries**:
   - Why are doubly linked lists the canonical leak source for pure reference counting without cycle collectors?
   - How does two-phase sweep prevent use-after-free when unrooted linked list nodes are ordered arbitrarily in the VM registry?
   - How does traversal latency compare between `list_t` (flat array) and `linked_list_t` (node graph)?
1. **Failure Modes & Pitfalls**: Infinite recursion on untracked back-pointers; dangling pointers after partial unlinking; stack overflow on deep linear chains.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   - Define `list_node_t` and `linked_list_t` in `src/vm_objects/object.h`.
   - Implement `list_new_node()` and `new_linked_list()` in `src/vm_objects/object.c` and `src/vm_objects/object.h`.
   - Implement `linked_list_push_back()`, `push_front()`, `pop_back()`, and `pop_front()` in `src/vm_objects/object.c`.
   - Integrate node types into `trace_blacken_object()` in `src/vm/vm.c`.
   - Integrate decref and payload reclamation in `src/vm_objects/object.c`.
   - Write adversarial tests in `tests/test_linked_list.c`.
1. **File Touchpoints**:
   - `src/vm_objects/object.h`, `src/vm_objects/object.c`
   - `src/vm/vm.c`
   - `tests/test_linked_list.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Verify push, pop, bidirectional traversal, arbitrary node splicing, and deep $1{,}000$-node chains.
1. **Zero-Leak Guarantee**: Detaching a $1{,}000$-node list reclaims all $1{,}001$ objects during `vm_collect_garbage()` with `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 12 (Using Structures and Pointers, §12.3 Doubly Linked Lists), pp. 336–348, detailing node allocation, bidirectional pointer linking, insertion invariants, and sentinel nodes.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 6 (Dynamically Allocated Memory), on explicit node lifecycle management and leak-free destruction loops.
   - [Doubly Linked Lists Structure and Sentinel Nodes](https://en.wikipedia.org/wiki/Doubly_linked_list): Bidirectional pointer linking, head/tail sentinels, and boundary condition safety.
   - [Pointer Cycle Hazards in Reference Counted Systems](https://en.wikipedia.org/wiki/Reference_counting#Dealing_with_reference_cycles): Why doubly-linked node pairs create immediate reference cycles requiring cyclic GC collection.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [Linux Kernel Intrusive list_head Implementation](https://kernelnewbies.org/FAQ/LinkedLists): The gold standard for high-performance intrusive bidirectional list management in C systems.
   - [CPython GC Doubly-Linked Tracking Rings](https://github.com/python/cpython/blob/main/Include/internal/pycore_gc.h): How CPython threads `PyGC_Head` intrusive links through every tracked container.

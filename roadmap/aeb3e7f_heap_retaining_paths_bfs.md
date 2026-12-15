# Milestone: Heap Retaining Paths via BFS

**ID:** `aeb3e7f`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Implement Breadth-First Search (BFS) over the live VM object graph to find the shortest retaining reference path from any active root frame to a target heap object.\
**Prerequisites:** [Garbage Collector Telemetry & Allocation Statistics](330a2b1_gc_telemetry_and_metrics.md), [Circular Deque & Ring Buffer](20665bc_circular_deque_ring_buffer.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement a non-intrusive BFS graph query (`vm_find_retaining_path(vm_t *vm, const object_t *target, ...)`) that discovers a shortest root-to-target chain of object pointers (`root -> ... -> target`).
   1. Maintain a FIFO BFS frontier and a visited/parent-pointer table so cyclic heap graphs terminate cleanly and the shortest path is reconstructed by walking parent links backward.
   1. Distinguish three observable outcomes: path found (root to target), target unreachable from roots (e.g., an uncollected cyclic island), and internal allocation failure.
1. **Scope Boundaries**:
   1. Full ASCII tree rendering of the entire heap belongs to [ASCII Heap Visualizer](81a16cb_ascii_heap_visualizer.md).
   1. Partitioning unreachable cyclic islands into strongly connected components belongs to [Heap Cycle Analysis via Tarjan's SCC](079a551_heap_cycle_analysis_tarjan_scc.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Traverse object edges strictly through `object_visit_children` in [object.h](../src/vm_objects/object.h) so every container kind (`LIST`, `TUPLE`, `DEQUE`, and future types) is handled uniformly.
   1. Track all temporary BFS structures (queue, visited set, parent map) through `boot_alloc` / `boot_free` and release them before returning.
1. **Core systems invariants**:
   1. **Non-intrusive inspection**: BFS must never modify object reference counts, GC mark bits (`is_marked`), or container payloads.
   1. **Shortest-path optimality**: Because all edges have unit weight and nodes are marked visited *when enqueued* (not when dequeued), the first time `target` is encountered yields a minimum-hop retaining chain.
   1. **Cycle immunity**: Each reachable object enters the BFS queue at most once, bounding runtime to $O(V + E)$ even on dense cyclic graphs.
   1. **Exact rollback on OOM**: If growing the queue or visited/parent table fails, release all temporary memory and report allocation failure cleanly.
1. **Design choices**:
   1. Decide how to map `const object_t *` to its BFS parent pointer: a temporary open-addressed pointer hash table ($O(1)$ average) vs. a parallel array indexed by an object's position in `vm->objects`. Compare lookup complexity and memory footprint.
   1. Decide whether to return the reconstructed path as a caller-owned array of `const object_t *` pointers (plus length) or format it into a diagnostic struct containing root frame index and hop list.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Breadth-First Search (BFS) level-order exploration, unweighted shortest paths, parent-pointer predecessor trees, visited-on-enqueue vs. visited-on-dequeue deduplication, and memory-leak root-cause diagnostics.
1. **First prediction**: Suppose `root` reaches `target` both directly (`root -> target`, 1 hop) and through a 4-hop chain (`root -> a -> b -> c -> target`). Why does BFS guarantee finding the 1-hop path, whereas DFS depends on child visitation order?
1. **Follow-up case**: What happens to queue size and worst-case time complexity if you mark a node visited when *dequeuing* it instead of when *enqueuing* it on a diamond-shaped DAG (`a -> b, c; b -> d; c -> d` repeated $k$ times)?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Seed the BFS frontier with all live stack/frame root references and handle the trivial 0-hop case (`target` is directly a root).
   1. Expand neighbors via `object_visit_children`, recording `(child -> parent)` in the predecessor map and stopping early upon enqueuing `target`.
   1. Reconstruct and reverse the `target -> ... -> root` predecessor chain into `root -> ... -> target`.
   1. Test unreachable objects (including cyclic islands), diamond graphs, self-loops, and OOM injection.
1. **File touchpoints**:
   1. `src/inspector.h` and `src/inspector.c` (or `src/vm/vm.h`, `src/vm/vm.c`)
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) (`object_visit_children`)
   1. `tests/test_inspector.c` (or `tests/test_gc.c`)

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Direct root hit (1-element path), multi-hop chain, and diamond graph verifying the shorter branch is always returned.
   1. Cyclic graph where `target` is reachable through a cycle, and an unreachable cyclic island returning "not reachable".
   1. Non-mutation check: verify every object's `refcount` and `is_marked` bit are identical before and after the query.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` confirming clean error reporting and zero leaks.
1. **Zero-Leak Guarantee**: All temporary BFS queues, visited maps, and returned path buffers (once freed by caller) leave zero leaks, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Chapter 5 (§5.8 Graph Traversal) and queue-based level-order search, explaining BFS shortest-path trees and predecessor arrays.
   - [Breadth-First Search Shortest Paths](https://en.wikipedia.org/wiki/Breadth-first_search): Formal proof of unweighted shortest-path optimality and $O(V + E)$ bounds.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [Python `objgraph.find_backref_chain`](https://objgraph.readthedocs.io/en/latest/chain.html): Real-world GC leak debugging tool using BFS to find the shortest retaining chain from roots.
   - [Chrome DevTools Heap Snapshot Retainers](https://developer.chrome.com/docs/devtools/memory-problems/memory-101#retaining_paths): How production VMs compute distance-from-GC-root and retaining paths to diagnose memory leaks.

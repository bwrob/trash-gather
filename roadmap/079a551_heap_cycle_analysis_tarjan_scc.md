# Milestone: Heap Cycle Analysis via Tarjan's SCC

**ID:** `079a551`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Implement Tarjan's Strongly Connected Components (SCC) algorithm in $O(V + E)$ time over the VM object graph to isolate exact reference cycles and self-loops without mutating GC state.\
**Prerequisites:** [Garbage Collector Telemetry & Allocation Statistics](330a2b1_gc_telemetry_and_metrics.md), [Fallible Stack and Frame Allocation Hardening](509705c_fallible_stack_and_frame_allocation.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement Tarjan's single-pass DFS algorithm over the tracked heap graph (`vm->objects` + `object_visit_children`) to partition all heap objects into Strongly Connected Components (SCCs) in $O(V + E)$ time.
   1. Identify every non-trivial cycle: any SCC with size $> 1$, plus any size-$1$ SCC that has a direct self-edge (`obj -> obj`).
   1. Report cyclic islands cleanly (component count, member lists, and whether each component is reachable from roots), providing a graph-theoretic counterpart to [Cycle Collection by Trial Deletion](f1af42e_trial_deletion_cycle_collection.md).
1. **Scope Boundaries**:
   1. Replacing the VM's primary mark-and-sweep collector is outside this exercise; Tarjan's SCC serves as an exact diagnostic analyzer and algorithmic comparison tool.
   1. Reconstructing shortest root-to-object chains belongs to [Heap Retaining Paths via BFS](aeb3e7f_heap_retaining_paths_bfs.md).

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Inspect object references strictly through `object_visit_children` in [object.h](../src/vm_objects/object.h) without altering `refcount`, `is_marked`, or container contents.
   1. Track all auxiliary tables (`index`, `lowlink`, `on_stack`, Tarjan stack, and explicit DFS call stack if iterative) through `boot_alloc` / `boot_free` and release them on all success and failure paths.
1. **Core systems invariants**:
   1. **Discovery & lowlink invariant**: Each vertex $v$ gets a unique discovery time `index[v]`, and `lowlink[v]` equals the smallest discovery index reachable from $v$'s DFS subtree using at most one back-edge or cross-edge *to a vertex currently on Tarjan's stack*.
   1. **On-stack check invariant**: When inspecting an already-visited neighbor $w$, update `lowlink[v] = min(lowlink[v], index[w])` **only if `on_stack[w]` is true**. Ignoring `on_stack` merges distinct SCCs across cross-edges!
   1. **SCC root pop**: When finishing $v$, if `lowlink[v] == index[v]`, pop vertices from Tarjan's stack until $v$ is popped (clearing `on_stack` for each); those popped vertices form one complete SCC.
   1. **Self-loop distinction**: A single-node SCC `{v}` is cyclic if and only if $v$ has a direct edge `v -> v`.
1. **Design choices**:
   1. Compare recursive Tarjan DFS (simpler to write, bounded by C stack depth) against iterative Tarjan DFS using an explicit frame stack (immune to stack overflow on deep linear object chains).
   1. Compare indexing auxiliary arrays by an object's slot index in `vm->objects` (via a temporary pointer-to-index map) vs. storing temporary integer IDs in a hash table.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Directed graph condensation (DAG of SCCs), DFS tree/back/forward/cross edges, Tarjan's lowlink invariant, topological reverse order of emitted SCCs, and graph-theoretic vs. reference-counting cycle detection.
1. **First prediction**: Suppose a directed graph has edges `A -> B`, `B -> A` (a cycle), and `C -> A` (a tail entering the cycle), and DFS starts at `A` first, finishes `{A, B}`, and later starts at `C`. When `C` inspects neighbor `A`, `A` is already visited—why must `C` **not** update `lowlink[C]` with `index[A]`?
1. **Follow-up case**: Consider two disjoint cycles `A <-> B` and `C <-> D` connected by a one-way bridge `B -> C`. How many SCCs does Tarjan's algorithm emit, in what order, and how does that compare to what naive undirected connected components (or Union-Find) would report?
1. **CPython Reality Check**: Inspect CPython's cyclic GC (`just cpython-search "subtract_refs" gc`). Why does CPython exclude atomic objects (ints, floats, strings) from its intrusive generation lists and run trial deletion (`gc_refs`) instead of running full-heap Tarjan SCC? What does that do to $V$ and pause times?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Build the pointer-to-vertex-ID mapping over `vm->objects` and verify empty heaps and acyclic chains produce only trivial size-1 non-cyclic SCCs.
   1. Implement Tarjan's discovery/lowlink/stack pass and verify simple 2-node cycles, 3-node rings, and self-loops (`list[0] = list`).
   1. Test complex topologies: figure-8 overlapping cycles (must merge into one SCC), bridged cycles (must stay two separate SCCs), and cross-edges from unvisited roots into finished SCCs.
   1. Inject allocation failures across all temporary arrays and verify clean rollback with `boot_all_freed()`.
1. **File touchpoints**:
   1. `src/inspector.h` and `src/inspector.c` (or `src/gc/gc_scc.h` and `src/gc/gc_scc.c`)
   1. [src/vm_objects/object.h](../src/vm_objects/object.h) (`object_visit_children`)
   1. `tests/test_scc.c` (or `tests/test_inspector.c`)

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Acyclic DAG (trees, diamonds): zero cyclic SCCs reported.
   1. Direct self-loop (`a -> a`): exactly one cyclic SCC of size `1`.
   1. Disjoint cycles, figure-8 overlapping cycles (`A <-> B <-> C` forming one SCC of size `3`), and bridged cycles (`A <-> B -> C <-> D` forming two SCCs of size `2`).
   1. Cross-edge regression test (`C -> A` visited after `{A, B}` is popped) ensuring `C` is not falsely merged into `{A, B}`.
   1. Allocation failure sweep via `boot_set_fail_alloc_after` and non-mutation check on all `refcount` and `is_marked` fields.
1. **Zero-Leak Guarantee**: All temporary index, lowlink, stack, and result buffers are freed cleanly, confirmed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Sedgewick — *Algorithms in C, Parts 1–4* (Addison-Wesley, 3rd Ed, 1998)](../resources/sedgewick_1998_algorithms_in_c.djvu): Graph search and strongly connected components foundations (DFS numbering, back edges, and cross edges).
   - [Tarjan's Strongly Connected Components Algorithm](https://en.wikipedia.org/wiki/Tarjan%27s_strongly_connected_components_algorithm): Complete walkthrough of `index`, `lowlink`, `on_stack`, and $O(V + E)$ proof.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [Robert Tarjan — *Depth-First Search and Linear Graph Algorithms* (SIAM J. Comput., 1972)](https://epubs.siam.org/doi/10.1137/0201010): The original paper introducing linear-time SCC decomposition via DFS lowlink numbers.
   - [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd Ed, 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 5 (Reference Counting), contrasting cycle-collection strategies against full graph reachability.

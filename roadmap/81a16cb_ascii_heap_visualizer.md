# Milestone: ASCII Heap Visualizer

**ID:** `81a16cb`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Build an ASCII pointer graph visualizer that renders live root frames, object topologies, reachable structures, and unreachable cyclic islands in the terminal.\
**Prerequisites:** [Garbage Collector Telemetry & Allocation Statistics](330a2b1_gc_telemetry_and_metrics.md), [Dynamic String Builder & Safe Formatting](4911b8b_dynamic_string_builder.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Implement a non-intrusive heap visualizer module (`src/inspector.c`) that traverses root frames and uncollected heap objects to render hierarchical ASCII trees, box-and-pointer diagrams, and cyclic reference markers directly to terminal output or via the REPL.
1. **Scope Boundaries**: Graphical web UIs or GUI desktop windows are intentionally out of scope; keep the base renderer ASCII so the output is portable and easy to assert in tests. Shortest root-to-object path queries belong to [Heap Retaining Paths via BFS](aeb3e7f_heap_retaining_paths_bfs.md), and exact SCC cycle partitioning belongs to [Heap Cycle Analysis via Tarjan's SCC](079a551_heap_cycle_analysis_tarjan_scc.md).

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Pointer Graph**:
   - Hierarchical ASCII graph rendering showing root frames, generations, children, and cyclic back-edges:

     ```text
     [Stack Root: Frame #0]
       ├── var 'root_list' ──> [List #12 (Gen 1, rc=2)]
       │                         ├── [0] ──> [Tuple #14 (Gen 0, rc=1)]
       │                         │             └── [0] ──> [Int 42]
       │                         └── [1] ──> [String "hello" (rc=1)]
       └── var 'head' ───────> [Node #20 (Gen 0, rc=2)]
                                 └── next ──> [Node #21 (Gen 0, rc=2)]
                                                └── next ──> [Node #20 (Cycle ↺)]
     [Unreachable Cyclic Island (Pending Sweep)]
       ├── [Node #30 (Gen 0, rc=1)] <───┐
       └── [Node #31 (Gen 0, rc=1)] ────┘
     ```

1. **Core Systems Invariants**:
   - Non-intrusive inspection invariant: Visualizing the heap or printing pointer graphs must never mutate refcounts, alter object payloads, or disturb GC mark bits.
   - Cycle suppression invariant: Visualizer graph traversal must track visited object pointers (using a temporary lookup set or address table) to guarantee termination on cyclic reference structures.
   - Safe root isolation invariant: Traversing live heap roots must strictly read through valid frame pointers and safely handle unused NULL slots or live objects without dereferencing NULL.
1. **Architectural Trade-offs**: Dynamic visited pointer tracking set vs static recursion depth limits; tracking visited objects prevents revisiting cycles. An explicit traversal worklist or a documented depth bound addresses stack usage separately.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Graph traversal (Depth-First Search vs. Breadth-First Search), DFS edge classification (tree edges, back edges indicating cycles, and cross/forward edges indicating shared DAG nodes), explicit-stack iterative DFS vs. recursion depth bounds, and structural representation of memory graphs.
1. **Socratic Inquiries**:
   - How does visualizing unreachable cyclic islands before and after a GC sweep reinforce the difference between reference counting and tracing collectors?
   - If a visualizer marks objects to prevent cycles, how does it avoid conflicting with the garbage collector's own mark phase?
   - What visual cues (e.g. `(Cycle ↺)`, indentation levels, box connectors) most clearly communicate ownership and reference loops in a text terminal?
1. **Failure Modes & Pitfalls**: Infinite loops during traversal of cyclic structures; stack overflow on deeply nested object graphs; reading uninitialized memory in partially constructed objects.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   1. Define visualizer configuration and rendering interfaces in `src/inspector.h`.
   1. Implement visited address set tracking and DFS tree traversal in `src/inspector.c`.
   1. Format box connectors, indentation levels, object metadata (type, ID, generation, refcount), and cyclic back-references.
   1. Expose diagnostic inspection functions `vm_dump_heap(vm)` and `vm_print_object(obj)` for CLI and debugging.
   1. Write unit tests in `tests/test_inspector.c` asserting correct ASCII rendering and cycle suppression on linear, tree, and cyclic graph topologies.
1. **File Touchpoints**:
   1. `src/inspector.h`, `src/inspector.c`
   1. `src/vm/vm.h`, `src/vm/vm.c`
   1. `tests/test_inspector.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Tests in `tests/test_inspector.c` verifying ASCII output on self-referential objects, two-node cycles, complex DAGs, and multi-frame stacks.
1. **Zero-Leak Guarantee**: All temporary buffers and visited tracking sets allocated during inspection are completely freed, confirmed by `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly with zero warnings under ASan/UBSan.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 15 (Input/Output Functions, §15.1–15.16 Standard I/O), detailing formatted terminal rendering, character buffering, and memory inspection.
   - [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd Ed, 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 2 (Mark-Sweep Garbage Collection), illustrating graphical heap block states (free, marked, allocated).
   - [Directed Graph ASCII Rendering Techniques](https://en.wikipedia.org/wiki/Graph_drawing): Algorithms for rendering trees, DAGs, and pointer relationships in plain text consoles.
   - [Depth-First and Breadth-First Tree Traversal](https://en.wikipedia.org/wiki/Tree_traversal): Visiting complex heap graphs and suppressing recursive loops during visualization.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [Graphviz DOT Engine Design Principles](https://graphviz.org/documentation/): Theory of hierarchical graph drawing and layout algorithms for complex dependency graphs.
   - [Linux Kernel kmemleak Memory Visualizer](https://www.kernel.org/doc/html/latest/dev-tools/kmemleak.html): How the Linux kernel scans, tracks, and visualizes unreferenced memory nodes in kernel space.

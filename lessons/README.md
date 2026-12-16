# Learning Log & Engineering Lessons (`lessons/`)

This directory documents the core engineering concepts, architectural trade-offs, debugging insights, and mental models discovered during work on each milestone branch (Merge Request / PR).

As a solo learning project, the primary deliverable is **deep understanding**. Each lesson records what went right, what went wrong, and why certain architectural decisions were made.

______

## Index of Lessons

| #      | Topic / Branch                                                                                               | Key Concepts Explored                                                                                                                                                                     |
| :----- | :----------------------------------------------------------------------------------------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **01** | [Foundational Mark-and-Sweep VM](01_mark_and_sweep_basics.md)                                                | Tri-color marking, tracing object graphs, stack frames as roots, memory leak tracking with `bootlib`.                                                                                     |
| **02** | [Hybrid RC + Mark-and-Sweep & De-sneking](02_hybrid_gc_and_desneking.md)                                     | POSIX header collisions, reference counting vs cycle sweeping, the Single-Pass Deallocation Trap (ASan use-after-free), two-phase reclamation.                                            |
| **03** | [Variable-Length Tuples & Allocation Rollback](03_arbitrary_tuples_and_allocation_rollback.md)               | Flexible array layouts, two-phase allocation rollback (ASan UAF), container reference count parity, realloc pointer traps, and adversarial test heuristics.                               |
| **04** | [Polymorphic Sequence Protocol & Const Invariants](04_polymorphic_sequence_protocol_and_const_qualifiers.md) | Tagged union sequence protocol, `const` pointer semantics, preprocessor macro comma pitfalls, and unified API namespacing.                                                                |
| **05** | [Immortal Singletons & PEP 683 Architecture](05_immortal_objects_and_pep683.md)                              | PEP 683 fixed refcounts (`SIZE_MAX`), C17 file-scope `const` linkage trap, eager startup rollback, cyclic GC bypass, and bootlib scoped checkpoints.                                      |
| **06** | [Translation Units & Linker Graph Mechanics](06_translation_units_and_linker_graph_mechanics.md)             | Header inclusion DAGs, link-time cyclic resolution, compiler translation unit isolation, hidden include traps under non-override builds, and domain separation.                           |
| **07** | [Visitor Protocols, Overflow-Safe Allocation & Ownership](07_visitor_protocol_overflow_and_ownership.md)     | Function-pointer visitors (`void *ctx`), `realloc(ptr, 0)` UAF, unsigned underflow, `ptr_stack_t` non-ownership & `const` laundering, `Py_SETREF` ordering.                               |
| **08** | [Mutator–Collector Separation & Internal Linkage](08_mutator_collector_separation_and_internal_linkage.md)   | Translation-unit isolation (`gc.h`/`gc.c` vs `vm.h`/`vm.c`), `static` internal linkage, zero-include headers, public-API testing, and `tracker_id` compaction.                            |
| **09** | [Dynamic Lists, `memmove` Shifts & Ownership Transfer](09_dynamic_lists_memmove_and_ownership_transfer.md)   | Dense `list_new(void)` vs `calloc(0)`, checked downcast helpers, `memmove` overlap & shift ranges, dual `size_t` overflow guards, refcount transfer on `pop`, and CPython `listobject.c`. |

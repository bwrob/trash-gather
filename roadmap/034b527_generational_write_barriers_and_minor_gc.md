# Milestone: Remembered Sets, Write Barriers & Minor Generational GC

**ID:** `034b527`\
**Status:** Planned\
**Difficulty:** 5 / 5\
**Focus:** Track old-to-young references so nursery collection preserves live young objects across mutation, promotion, and full collection.\
**Prerequisites:** [Dual-Generation Tracking & Survivor Promotion](01be152_generational_garbage_collection.md), [Dynamic Resizable List Mutations](d7b5feb_dynamic_resizable_list.md)

______

## 1. Objective & Technical Scope

1. Add a remembered set for mature objects that may reference young objects. Begin with a manually triggered nursery collection and a list mutation that introduces an old-to-young edge.
1. Extend the audit to every pointer-producing path for types already present, and only then let pacing request minor collections. Keep the full collector available.

______

## 2. Architectural Design & Invariants

1. Minor collection traces young objects from the normal VM roots and from remembered mature objects' outgoing edges. It reclaims only unreachable young objects. A remembered mature owner may still need scanning even when it is unreachable from current roots.
1. New edges and promotions must both maintain remembered coverage. When promotion makes an object mature while a younger child survives, the resulting edge must be visible to the next minor collection.
1. Recording an edge can fail. The mutation must either preserve the invariant without an allocation or take a safe failure or full-collection path. Never publish an unrecorded edge and proceed with an unsafe minor collection.
1. Remove or rebuild remembered entries when owners die. Keep reference counts and remembered entries valid across both minor and full collection.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Cross-generational pointer tracking; Dijkstra and Steele write barriers; card tables vs object-level remembered sets; stop-the-world minor collection pauses.
1. **Socratic Inquiries**:
   - What would happen during a minor collection if a mature list contains the *only* reference to a young string, but that mature list is not in the remembered set?
   - Why do young-to-old pointers (Gen 0 pointing to Gen 1) NOT need to be tracked in the remembered set?
   - When can an object be safely removed from the remembered set?
1. **Failure Modes & Pitfalls**: Missing a write barrier on a less common mutation path, including replacements and test-only constructors leading to catastrophic premature collection of live young objects; remembered set bloat if objects are not cleared when references are overwritten.

______

## 4. Implementation Steps & Touchpoints

1. Trace one remembered-list case through a manual minor collection. Then add promotion and a second collection after the original roots change.
1. Audit mutations and reference release paths using [list operations](../src/vm_objects/list.c), [object traversal](../src/vm_objects/object.c), and [VM collection](../src/vm/vm.c).
1. Only after the deterministic tests pass, integrate the minor trigger with pacing and measure nursery work, remembered-set scans, and pause time against full collection.

______

## 5. Verification & Acceptance Criteria

1. Check a survivor reachable only through a mature object, an edge created by promotion, barrier bookkeeping failure, and repeated minor and full collections after an owner dies. Check that tracing skips dead remembered owners.
1. Compare measured work and pauses on the same heap. Account for the size of the remembered set when explaining the result.
1. Run the project gates and verify `boot_all_freed()` after minor and full collection.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd Ed, 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 9 (Generational Garbage Collection, §9.3 Inter-Generational References & Write Barriers), pp. 225–248, detailing card marking, remembered sets, and mutator write interception.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 6 (Dynamically Allocated Memory), on mutator write hooks and tracking pointer mutations across heap boundaries.
   - [Dijkstra and Steele Write Barriers in Tracing Collectors](https://en.wikipedia.org/wiki/Write_barrier): Detecting mutations of pointer references to ensure garbage collector correctness.
   - [Remembered Sets and Card Tables](https://gchandbook.org/): Recording old-to-young pointers so minor collections avoid scanning mature heap generations.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Collector Design Notes](https://devguide.python.org/internals/garbage-collector/): Compare CPython’s cycle collector with the tracing design used in this milestone.
   - [V8 Minor GC (Scavenger) Concurrent Marking](https://v8.dev/blog/concurrent-marking): Production write barrier design and remembered set tracking in modern high-speed runtimes.

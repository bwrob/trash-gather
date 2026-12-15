# Milestone: Cycle Collection by Trial Deletion

**ID:** `f1af42e`\
**Status:** Planned\
**Difficulty:** 5 / 5\
**Focus:** Compare synchronous trial deletion with full tracing on the same reference-counted heap graphs.\
**Prerequisites:** [Fallible Stack and Frame Allocation Hardening](509705c_fallible_stack_and_frame_allocation.md), [Container-Only Intrusive GC Tracking & Tuple Untracking](b6b4d14_container_only_intrusive_gc_tracking.md), [Heap Cycle Analysis via Tarjan's SCC](079a551_heap_cycle_analysis_tarjan_scc.md)

______

## 1. Objective & Technical Scope

1. Add an experimental synchronous pass over tracked containers that reasons about external references (`gc_refs`) to a candidate subgraph. Start with a small, explicit candidate set and compare its dead-cycle decision against both full root tracing and the exact SCC decomposition from [Heap Cycle Analysis via Tarjan's SCC](079a551_heap_cycle_analysis_tarjan_scc.md).
1. Evaluate adoption after comparing correctness and cost. Concurrent collection and automatic candidate selection are outside the first exercise.

______

## 2. Architectural Design & Invariants

1. Treat multiple edges to the same target as separate references. External strong owners must keep the referenced part of a candidate graph alive.
1. Trial analysis cannot change the real counts or destroy objects before the result is known. If bookkeeping fails, leave state valid for the existing collector.
1. Reclaim a proven-dead group without following freed edges. Release outgoing references to surviving objects with the correct multiplicity.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Build two equivalent two-object cycles and keep one external strong reference to just one of them. Which cycle survives, and what distinguishes them if their internal reference counts are identical?
1. **Follow-up case**: The dead cycle has two outgoing edges to a live object. What should happen to that object's real reference count when the dead cycle is reclaimed?

______

## 4. Implementation Steps & Touchpoints

1. Reason about a rooted and an unrooted copy of the same graph with no reclamation, then compare the dead-set decision against full tracing.
1. Add reclamation and failure recovery. Extend the fixtures to include shared descendants, duplicate edges, and outgoing edges to survivors.
1. Capture inspected objects, inspected edges, auxiliary memory, and pause measurements for both passes on the same graph shapes and explain the trade-offs.

______

## 5. Verification & Acceptance Criteria

1. Check agreement with full tracing when the candidate set covers the compared objects. Test rooted cycles, dead cycles, repeated edges, and injected bookkeeping failure before reclamation.
1. Compare results with the existing telemetry, verify `boot_all_freed()` after cleanup, and run the project gates.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [The Garbage Collection Handbook](../resources/jones_2023_garbage_collection_handbook.pdf), Chapter 5, §5.5, *Cyclic reference counting*, introduces cycle collection in a reference-counted heap.
1. **After the first comparison**: Revisit [Garbage Collector Telemetry & Allocation Statistics](330a2b1_gc_telemetry_and_metrics.md) and use the same accounting definitions when comparing the two passes.

# Milestone: Automatic GC Pacing & Allocation Thresholds

**ID:** `eaa403e`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Transition from purely manual collection calls to an automatic, threshold-driven GC pacing engine triggered during memory allocation.\
**Prerequisites:** [Garbage Collector Telemetry & Allocation Statistics](330a2b1_gc_telemetry_and_metrics.md), [Fallible Stack and Frame Allocation Hardening](509705c_fallible_stack_and_frame_allocation.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Implement configurable allocation thresholds within `vm_t`; track cumulative heap allocations since the last cycle collection; automatically trigger cycle sweeps when thresholds are crossed during `vm_object_new()`; provide user-facing control APIs (`vm_gc_enable()`, `vm_gc_disable()`, `vm_gc_set_threshold()`).
1. **Scope Boundaries**: Keep one manually verifiable full collection path. Generational promotion belongs to the [dual-generation milestone](01be152_generational_garbage_collection.md).

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Pointer Graph**:
   - Threshold tracking and control counters embedded in `vm_t`:

     ```text
     [vm_object_new() Allocation Call]
                   │
                   ▼
     [Allocation Counter Check]
       allocs_since_gc >= alloc_threshold ?
            ├── YES ──> [Invoke gc_collect()] ──> Reset Counter to 0
            └── NO  ──> Increment Counter & Return Object
     ```

1. **Core Systems Invariants**:
   - Re-entrancy prevention invariant: The garbage collector must never trigger recursively while a collection pass is already in progress (`is_collecting == true`).
   - In-flight root protection invariant: Collect only at a defined safe point. All live temporary state must already be protected, and tracing must see only valid edges. If establishing protection fails, defer the trigger or fail the operation without publishing partial state.
   - Idempotent manual control invariant: Disabling automatic collection (`vm_gc_disable()`) must strictly suppress allocation-triggered collection while keeping manual collections (`vm_collect()`) fully operational.
1. **Architectural Trade-offs**: Allocation-triggered collection can reduce the buildup of unreachable objects and can introduce pauses in allocating code; configurable thresholds allow tests to run deterministically while supporting long-running programs.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Garbage collection pacing; allocation rate vs reclamation rate; amortized time complexity; CPython's collection thresholds (`gc.get_threshold()`).
1. **Socratic Inquiries**:
   - What happens if the VM triggers an automatic collection in the middle of creating a list, before the list pointer has been stored into a frame root?
   - How does tuning the allocation threshold higher or lower affect program throughput versus peak memory usage?
   - Why must an automatic GC trigger check an `is_collecting` re-entrancy flag before calling the cycle collector?
1. **Failure Modes & Pitfalls**: Recursive GC invocation during internal deallocations; collecting partially-initialized objects that have not yet been anchored to a stack root; infinite collection loops if sweep fails to reclaim memory.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   1. Add threshold fields (`uint64_t alloc_threshold`, `uint64_t allocs_since_gc`, `bool gc_auto_enabled`, `bool is_collecting`) to `vm_t` in `src/vm/vm.h`.
   1. Initialize default thresholds (e.g. 50 allocations) in `vm_new()` in `src/vm/vm.c`.
   1. Implement threshold checking and conditional collection dispatch in `vm_object_new()` in `src/vm/vm.c`.
   1. Expose control functions (`vm_gc_enable()`, `vm_gc_disable()`, `vm_gc_set_threshold()`) in `src/vm/vm.h` and `src/vm/vm.c`.
   1. Write adversarial unit tests in `tests/test_vm.c` verifying that cyclic structures are automatically collected under allocation churn without manual `vm_collect()` calls.
1. **File Touchpoints**:
   1. `src/vm/vm.h`
   1. `src/vm/vm.c`
   1. `tests/test_vm.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Create cyclic garbage in a tight loop without manual `vm_collect()` calls, asserting that the heap object count remains bounded as the automatic collector fires; test that disabling auto-GC suppresses automatic calls while retaining manual collection. Force the threshold at an allocation with live temporary operands, and separately inject a failed allocation while a collection is pending.
1. **Zero-Leak Guarantee**: All automatically collected cycles and surviving objects are completely accounted for, exiting cleanly with `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly with zero warnings under ASan/UBSan.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd Ed, 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 1 (Introduction, §1.3 Allocator Dynamics) and Chapter 2 (§2.1 The Classic Mark-Sweep Algorithm), covering allocation pacing, threshold triggers, and collector invocation heuristics.
   - [Robert Nystrom — *Crafting Interpreters* (Genever Benning, 2021)](../resources/nystrom_2021_crafting_interpreters.pdf): Chapter 26 (Garbage Collection, §26.5 Automatic GC Pacing & Headroom), detailing dynamic threshold scaling based on survivor volume.
   - [Python gc.set_threshold() Pacing Mechanics](https://docs.python.org/3/library/gc.html#gc.set_threshold): Understanding allocation-to-deallocation net thresholds for triggering garbage collections.
   - [Adaptive Allocation Pacing in Managed Runtimes](<https://en.wikipedia.org/wiki/Garbage_collection_(computer_science)>): Balancing throughput against memory footprint by pacing collection cycles.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [Go Runtime Garbage Collector Pacing Guide](https://go.dev/doc/gc-guide): Deep technical guide on how Go's concurrent collector paces sweeps based on heap growth targets.
   - [CPython gcmodule.c Threshold Evaluation](https://github.com/python/cpython/blob/main/Modules/gcmodule.c): The exact C logic evaluating generational thresholds during object tracking.

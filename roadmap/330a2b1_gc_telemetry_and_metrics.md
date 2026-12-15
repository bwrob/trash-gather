# Milestone: Garbage Collector Telemetry & Allocation Statistics

**ID:** `330a2b1`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Instrument the VM with a telemetry stats structure (`gc_stats_t`), tracking total allocations, freed bytes, sweep counts, and live object counts for runtime observability.\
**Prerequisites:** [Separate Garbage Collection from Virtual Machine Module](77a68dc_separate_gc_module.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Add a lightweight profiling and telemetry structure `gc_stats_t` to `vm_t`, tracking lifetime allocations, sweep counts, total bytes allocated and reclaimed, and peak object counts.
1. **Scope Boundaries**: Exporting metrics to Prometheus or external monitoring agents is out of scope; telemetry is exposed via C API and diagnostic dump functions.

______

## 2. Architectural Design & Invariants

1. **Established constraints & design choices**:
   1. Attach a telemetry record (`gc_stats_t`) to the VM/GC subsystem (`src/vm/vm.h` or `src/vm/gc.h`) without exposing mutable global state outside the VM instance.
   1. Decide which counters belong in `gc_stats_t` to observe both immediate reference-counted frees and cyclic GC sweeps: lifetime object allocations and deallocations, live and peak object watermarks, GC run and swept-object totals, and tracked payload bytes allocated/freed.

1. **Core Systems Invariants**:
   - Conservation invariant: At any time, $\\text{current_live_objects} == \\text{total_allocations} - \\text{total_deallocations}$.
   - Non-intrusive invariant: Update object totals at publication and reclamation and collection totals at the collector boundary. Define whether payload bytes and immortal objects contribute to each total.
   - Deterministic reset: `vm_new()` zeros all telemetry counters; `vm_free()` leaves zero uncollected accounting discrepancies.
1. **Architectural Trade-offs**: Incrementing counters on `object_new()` and `object_free()` makes allocation and reclamation measurable. Use the same workload before and after if measuring the overhead.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Systems telemetry and runtime observability; accounting invariants; measuring GC pause efficiency and throughput.
1. **Socratic Inquiries**:
   - How would a benchmark measure collection time with a target-appropriate monotonic clock while keeping platform APIs outside the GC core?
   - How can telemetry detect a memory leak early during integration testing?
   - What is the difference between measuring live heap object count vs total resident heap bytes?
1. **Failure Modes & Pitfalls**: Using wall-clock time (`gettimeofday`) which can jump backwards due to NTP adjustments; integer overflow on byte counters; forgetting to increment/decrement counters on specialized allocation paths.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   - Define `gc_stats_t` in `src/vm/vm.h`.
   - Add `gc_stats_t stats;` to `struct VM` in `src/vm/vm.h`.
   - Instrument `object_new()` in `src/vm_objects/object.c` to increment `total_allocations`, `current_live_objects`, and update `peak_live_objects`.
   - Instrument `object_free()` in `src/vm_objects/object.c` to increment `total_deallocations` and decrement `current_live_objects`.
   - Instrument `vm_collect_garbage()` in `src/vm/vm.c` to track `total_gc_runs` and `total_objects_swept`.
   - Implement `gc_stats_t vm_get_stats(void)` and `void vm_stats_print(void)` in `src/vm/vm.c` and `src/vm/vm.h`.
   - Write unit tests in `tests/test_vm.c`.
1. **File Touchpoints**:
   - `src/vm/vm.h`, `src/vm/vm.c`
   - `src/vm_objects/object.c`
   - `tests/test_vm.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Verify that allocating 100 objects and running GC accurately reflects 100 allocations, the exact number of objects swept, and the remaining live count.
1. **Zero-Leak Guarantee**: Telemetry calls introduce zero heap allocations and produce zero leaks verified via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly with zero errors.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd Ed, 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 1 (Introduction, §1.4 Measuring Collector Performance), covering pause times, mark duration, allocation throughput, and survivor tracking.
   - [Jens Gustedt — *Modern C* (Manning Publications, 3rd Ed, 2023)](../resources/gustedt_2023_modern_c.epub): Level 3, Chapter 16 (Performance), detailing high-resolution time measurement, counter aggregation, and performance benchmarking.
   - [Memory Profiling and Instrumentation Techniques in C](<https://en.wikipedia.org/wiki/Profiling_(computer_programming)>): Techniques for non-intrusive runtime metric collection and memory footprint tracking.
   - [Python gc.get_stats() Documentation](https://docs.python.org/3/library/gc.html#gc.get_stats): Standard API contracts for exposing collections, allocations, and survivor counts.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [V8 Garbage Collector Telemetry and Metrics](https://v8.dev/blog/trash-talk): How modern enterprise virtual machines instrument allocation rates and pause-time distributions.
   - [Prometheus Systems Monitoring Guidelines](https://prometheus.io/docs/concepts/metric_types/): Industry best practices for designing counters, gauges, and telemetry structs in systems code.

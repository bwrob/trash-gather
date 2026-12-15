# Milestone: Multi-Arena Slab Integration for VM Object Headers

**ID:** `f682854`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Use the tested growing slab for mortal VM object headers and preserve both reclamation paths.\
**Prerequisites:** [Growing Slab Across Two Arenas](f7d7a47_standalone_multi_arena_slab.md), [Fallible Stack and Frame Allocation Hardening](509705c_fallible_stack_and_frame_allocation.md)

______

## 1. Objective & Technical Scope

1. Route mortal `object_t` headers through the standalone growing slab. Keep variable-size payloads and immortal objects on their existing allocation paths during this step.
1. Preserve existing reference-count and tracing behavior. Pooling storage changes where a retired header goes; lifetime decisions remain with the VM.

______

## 2. Architectural Design & Invariants

1. Newly published headers have the initialized fields the VM currently expects. Failed allocation or tracking leaves no unowned slot, payload, or tracker entry.
1. Reference-count release and GC sweep return each dead mortal header to the slab exactly once, after payload cleanup. VM teardown releases slab backing blocks only after no collector work needs their contents.
1. Each allocation and release path agrees about the source of the memory. Keep the current leak-tracking facilities in use to account for backing blocks and payloads.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: A list loses its last reference. Which part of its storage returns to the slab, which part still needs its previous cleanup path, and when is its header safe to reuse?
1. **Follow-up case**: A cycle is swept. What keeps header reuse from making a later sweep step observe an object that has already changed identity?

______

## 4. Implementation Steps & Touchpoints

1. Record a baseline for creating and destroying a batch of small mortal objects. Start with the constructor and immediate reference-count release path in [the object module](../src/vm_objects/object.c).
1. Bring GC sweep and VM teardown onto the same ownership contract using [the VM module](../src/vm/vm.c). Check reuse before increasing the arena or workload size.
1. Repeat the baseline workload. Report backing allocations, live objects, and retained capacity separately; measure timing only if the workload supports a fair comparison.

______

## 5. Verification & Acceptance Criteria

1. Verify immediate reclamation, cycle sweep, registration failure, growth failure, and teardown with live objects. Check that recycled headers initialize correctly and payload ownership stays balanced.
1. Run `just test`, `just coverage`, and `just check`, and verify `boot_all_freed()` at VM teardown.

______

## 6. Recommended Reading & External References

1. **Before implementation**: Review [the earlier growing-slab milestone](f7d7a47_standalone_multi_arena_slab.md) and [fallible VM allocation](509705c_fallible_stack_and_frame_allocation.md) before choosing integration points.
1. **After comparison**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §§9.9.3–9.9.4, gives a vocabulary for discussing utilization and fragmentation alongside timing.

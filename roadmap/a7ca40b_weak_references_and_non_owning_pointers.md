# Milestone: Weak References & Non-Owning Pointers (`weakref_t`)

**ID:** `a7ca40b`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Add non-owning handles that clear when a target dies by reference counting or tracing collection.\
**Prerequisites:** [The `None` Immortal Singleton Object](fc1cc81_none_immortal_singleton.md)

______

## 1. Objective & Technical Scope

1. Add a weak handle whose target does not gain a strong reference and is not visited as a strong edge by the collector.
1. Accessing a live target returns an owned reference; an expired handle returns `None`. Dead-notification callbacks and weak-key dictionaries remain outside this milestone.

______

## 2. Architectural Design & Invariants

1. Every path that destroys a target must clear registered handles before reclaiming its memory, including immediate reference-count release and sweeping unreachable cycles.
1. Destroying a handle must unregister it while its target is still alive. Registry bookkeeping cannot keep the handle or target alive by accident.
1. Define the teardown ordering when a handle and its target both die. Address reuse must not make an expired handle appear live again.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: A rooted weak handle observes an object with one strong owner. What does the handle return after that last owner drops its reference, before any tracing collection runs?
1. **Follow-up case**: Change the target to a cycle with no roots. Identify which lifetime event must clear the handle now.

______

## 4. Implementation Steps & Touchpoints

1. Start with one target and one handle on the immediate reference-count path. Then test removal of a handle whose target survives.
1. Apply the same invalidation contract to cycle sweep and VM teardown. Start from the [object lifetime implementation](../src/vm_objects/object.c) and [VM implementation](../src/vm/vm.c).

______

## 5. Verification & Acceptance Criteria

1. Verify immediate expiry, cycle-sweep expiry, independent lifetime of a dereferenced live target, destruction in either order, and no new strong path through the registry.
1. Check `boot_all_freed()` after both lifetime paths and run the project gates.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Richard Jones, Antony Hosking, Eliot Moss — *The Garbage Collection Handbook* (CRC Press, 2nd Ed, 2023)](../resources/jones_2023_garbage_collection_handbook.pdf): Chapter 12 (Weak References and Finalization, §12.1 Weak Pointers), detailing non-owning references, referent invalidation, and dead pointer clearing during GC.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 6 (Dynamically Allocated Memory), on preventing dangling pointers and managing non-owning lifecycle observers.
   - [Weak Reference Semantics in Managed Runtimes](https://en.wikipedia.org/wiki/Weak_reference): Non-owning pointer handles observing target objects without prolonging lifetime.
   - [Python weakref Module Specification](https://docs.python.org/3/library/weakref.html): Language specification for dead referee notifications and weak reference dereferencing.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Objects/weakrefobject.c Source Walkthrough](https://github.com/python/cpython/blob/main/Objects/weakrefobject.c): How CPython maintains a doubly-linked list of weak references inside referee headers.
   - [Weak Reference Lifecycles in Tracing Collectors](https://gchandbook.org/): Ordering phases between reachability analysis, weak reference clearing, and finalizer execution.

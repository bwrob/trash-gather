# Milestone: Fallible Stack and Frame Allocation Hardening

**ID:** `509705c`\
**Status:** Planned\
**Difficulty:** 1 / 5\
**Focus:** Harden the VM stack, object tracking, and execution frame allocators against memory exhaustion, ensuring fallible push operations and frame creations propagate errors without memory leaks or premature garbage collection sweeps.\
**Prerequisites:** [Hybrid Reference Counting & Cycle Collection Runtime](393f420_hybrid_gc_runtime.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Check all fallible container operations (`stack_push`, `stack_new`, `malloc`, `realloc`) across VM runtime lifecycles.
   2. Harden `vm_track_object` so failure to append to `vm->objects` aborts object creation or triggers a safe rollback invariant ($\mathcal{I}_{\text{rollback}}$) instead of creating untracked "ghost" objects with corrupted `tracker_id`.
   3. Propagate allocation failure out of `vm_new_frame` and `frame_reference_object` so reference count increments and frame registrations stay strictly symmetrical without orphaned increments.
   4. Harden `trace_mark_object` so failure to push to `gray_objects` cannot mark an object `is_marked = true` while dropping its children from traversal (preventing reachable object reclamation).
   5. Fix `stack_push` capacity growth logic: eliminate integer truncation (`size_t` to `int`), handle initial zero-capacity allocations (`capacity == 0`), and guard against unsigned multiplication overflow.
   6. Make `vm_new()` return a status boolean (or `vm_t *`) rather than `void` so VM initialization failures are detectable, and protect `CURRENT_VM` against re-entrant overwrite leaks.
2. **Scope Boundaries**:
   1. Dynamic resizable lists (`list_t`) resizing policies are handled in `d7b5feb_dynamic_resizable_list.md`.
   2. Slab allocators and arena pools are deferred to `e10d642_object_slab_allocator.md`.

______

## 2. Architectural Design & Invariants

1. Check both capacity growth and conversion from capacity to bytes before doing the arithmetic. Keep the existing owner, size, and entries available until a replacement allocation succeeds.
1. A mortal object is visible to callers only after registration succeeds. A frame owns exactly the references it has successfully recorded. Failed VM initialization leaves the previous VM context intact.
1. A tracing worklist failure cannot be treated as completed marking. Abort and recover mark state or use a safe fallback before any sweep can reclaim an object whose reachability is still unknown.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**:
   - Tri-color garbage collection invariants (Dijkstra et al.): No black object may reference a white object unless an intermediate gray object exists. Marking an object without queuing it on the gray stack silently breaks the invariant.
   - Multi-stage allocation rollback and failure atomicity.
   - Fallible memory contracts in C systems programming (SEI CERT MEM32-C, MEM34-C).
2. **Socratic Inquiries**:
   - If `trace_mark_object` marks `obj->is_marked = true` but fails to push `obj` onto `gray_objects` due to OOM, what color does `obj` represent? What will `sweep()` do to `obj`'s children?
   - If `vm_track_object` assigns `tracker_id = vm->objects->count - 1` after a failed `stack_push`, what object's slot does `tracker_id` now refer to? What happens when `obj` is later freed and calls `vm_untrack_object`?
   - Why is `int new_capacity = stack->capacity * 2;` risky when `capacity` is typed as `size_t`?
3. **Failure Modes & Pitfalls**:
   - Silent OOM drop: Ignoring `stack_push` return value leads to dangling memory, state desynchronization, or use-after-free during subsequent garbage collections.
   - Overflow on zero: If `capacity == 0`, multiplying by 2 yields 0, leading to zero-byte realloc and out-of-bounds writes.

______

## 4. Implementation Steps & Touchpoints

1. Start with a stack insertion that fails during growth and check the existing entries. Carry the same failure contract into object tracking.
1. Exercise failed frame creation and failed root registration separately. Verify that ownership remains unchanged at each failed step.
1. Force the collector worklist to fail after tracing has started. Verify that no reachable object is swept and that a later clean collection can run.
1. Use [stack operations](../src/vm/stack.c), [VM roots and tracing](../src/vm/vm.c), [object construction](../src/vm_objects/object.c), and the [VM tests](../tests/test_vm.c) as touchpoints.

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Test `stack_push` starting from `capacity = 0` and a populated stack whose growth fails. Probe capacity and byte-count overflow before allocation and verify that failed growth leaves the old stack usable.
   2. Inject allocation failures via `boot_set_fail_alloc_after` during `object_new`, verifying clean rollback and zero leaks.
   3. Inject allocation failures during `frame_reference_object`, asserting refcounts remain unchanged on push failure.
   4. Inject allocation failures during `trace()` on `stack_new(8)` and subsequent gray stack pushes, verifying that reachable objects survive, incomplete marks cannot affect a later collection, and the next complete collection succeeds.
   5. Inject allocation failure during `vm_new()`, verifying no orphaned frames or object stacks leak.
2. **Zero-Leak Guarantee**: Explicit assertion that all allocations are tracked and confirmed freed via `assert(boot_all_freed())`.
3. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just coverage` (100.00% line coverage), `just lint` (`clang-tidy` + docstrings), `just check` (all pre-commit hooks).
4. **Milestone Completion & Lesson Extraction**: Upon green tests and zero leaks, update status to `Completed` in this writeup and `✅ Completed` in `roadmap/README.md`, update Mermaid node styling to `:::completed`, and generate the educational lesson file in `lessons/` following the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 6 (Dynamically Allocated Memory, §Common Dynamic Memory Errors), detailing multi-stage error rollbacks, allocation failure handling, and state restoration.
   - [Jens Gustedt — *Modern C* (Manning Publications, 3rd Ed, 2023)](../resources/gustedt_2023_modern_c.epub): Level 2, Chapter 15 (Program Failure), explaining degraded runtime invariants, defensive assertions, and structured cleanup.
   - [SEI CERT C Coding Standard - MEM32-C](https://wiki.sei.corg.cmu.edu/confluence/display/c/MEM32-C.+Detect+and+handle+memory+allocation+errors): Comprehensive rules for verifying all fallible allocation and realloc returns in C systems programming.
   - [On-the-Fly Garbage Collection: An Exercise in Cooperation (Dijkstra et al.)](https://www.cs.utexas.edu/users/EWD/ewd04xx/EWD496.PDF): Foundational paper defining the tri-color marking abstraction and the essential invariant that black nodes cannot point to white nodes without gray intermediaries.
2. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Internal Stack Evaluation (Python/ceval.c)](https://github.com/python/cpython/blob/main/Python/ceval.c): How production runtimes size and bounds-check evaluation stacks without runaway recursion or unhandled allocation crashes.
   - [Linux Kernel Memory Allocation Error Handling Patterns](https://www.kernel.org/doc/html/latest/process/coding-style.html#centralized-exiting-of-functions): The canonical `goto cleanup` idiom for unwinding multi-stage allocations on early failure.

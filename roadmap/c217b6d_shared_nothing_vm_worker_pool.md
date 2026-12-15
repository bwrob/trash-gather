# Milestone: Shared-Nothing VM Worker Pool & Cross-VM Marshaling

**ID:** `c217b6d`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Build a persistent shared-nothing VM worker pool (`vm_pool_t`) where each worker thread owns an isolated `vm_t` and local GC, exchanging task inputs and future results exclusively via deep-copied marshaled byte buffers to eliminate cross-heap pointer aliasing.\
**Prerequisites:** [Thread-Safe Task Queue (Mutex & Condvar)](714027a_thread_safe_task_queue.md), [Binary Heap Graph Serialization](402c62c_binary_heap_serialization.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   1. Implement a persistent worker pool (`vm_pool_t`) spawning $N$ threads that each initialize a dedicated, thread-local `vm_t` once on startup, pull tasks from `task_queue_t`, run local GC between tasks, and tear down their VM cleanly on shutdown.
   1. Reuse the acyclic serialization rules from [Binary Heap Graph Serialization](402c62c_binary_heap_serialization.md) in memory (`marshal` / `unmarshal`) so values cross thread boundaries strictly as heap-independent byte buffers—never as raw `object_t *` pointers.
   1. Implement a synchronized single-assignment result channel (`future_t`) allowing a caller to submit work (`vm_pool_submit`) and block until the worker resolves the marshaled result (or error) and reconstructs it inside the caller's VM.
1. **Scope Boundaries**:
   1. Keep OS threading primitives behind the platform boundary established in [Isolated Worker Thread & Thread-Local VM](99d514b_isolated_worker_thread.md).
   1. Reject cyclic object graphs during cross-VM marshaling (matching the acyclic DAG serialization contract), and keep shared-memory lock-free objects out of scope.

______

## 2. Architectural Design & Invariants

1. **Established constraints**:
   1. Reuse `task_queue_t` from [Thread-Safe Task Queue (Mutex & Condvar)](714027a_thread_safe_task_queue.md) for task dispatch and broadcast shutdown.
   1. Every object reconstructed on a recipient thread must be allocated and tracked exclusively inside that recipient thread's `vm_t`.
1. **Core systems invariants**:
   1. **Zero cross-heap pointer aliasing**: No raw `object_t *` from VM $A$ is ever read, incremented, decremented, or stored by VM $B$; only standalone serialized byte payloads reside inside in-flight tasks and futures.
   1. **Clean root reset between tasks**: Each worker resets or pops task frames after marshaling its result so leftover roots never pin dead graphs across subsequent jobs on the same persistent VM.
   1. **Single-resolution future**: Every submitted task resolves its `future_t` exactly once—even if execution or marshaling fails—and wakes waiting callers via condition variable so `future_get` can never deadlock on failed jobs.
   1. **Deterministic drain & join**: Shutdown closes the queue, wakes all workers, joins every OS thread *before* freeing pool structures, and leaves zero leaked marshal buffers or VM heaps.
1. **Design choices**:
   1. Decide who owns and frees the intermediate marshaled byte buffer when a caller retrieves a future result—and what happens if the caller destroys a `future_t` handle after a worker failed mid-task.
   1. Decide when a persistent worker triggers `vm_collect_garbage()` (after every task vs. threshold-driven) and ensure local GC never contends on a lock with sibling workers.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Shared-nothing actor/worker architectures, thread-pool lifecycle amortization, futures/promises under Mesa condition variables, deep-copy marshaling vs. shared-heap synchronization, and CPython subinterpreters (PEP 554 / PEP 684).
1. **First prediction**: Suppose Thread $A$ passes a raw `object_t *tuple` directly to Thread $B$ without marshaling, and both threads concurrently execute `object_refcount_inc` / `object_refcount_dec` or `vm_collect_garbage()`. List two distinct memory-safety bugs (even for an immutable tuple!) that immediately arise.
1. **Follow-up case**: A worker task pushes two frames, fails partway through building a return tuple, and returns an error to the `future_t`. What happens to the next 100 tasks executed by that persistent worker if those two frames were not unwound before pulling the next job?
1. **CPython Reality Check**: Contrast CPython's traditional single-GIL shared heap against **PEP 684 (A Per-Interpreter GIL)** and **PEP 734 (`interpreters` stdlib module)** (`just cpython-search "_PyInterpreterState" pystate`). Why do isolated subinterpreters pass data across channels via serialized bytes/memoryviews rather than sharing `PyObject *` pointers directly?

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**:
   1. Implement in-memory `marshal_to_bytes` and `unmarshal_from_bytes` on a single thread between two separate `vm_t` instances (or across a VM reset), verifying deep-copy pointer disjointness and cycle rejection.
   1. Implement `future_t` (`new`, `resolve`, `fail`, `get`, `free`) and verify single-producer / single-consumer blocking and error propagation.
   1. Build `vm_pool_t` (`new`, `submit`, `shutdown`, `free`) over `task_queue_t`, running concurrent tasks across 4 workers with independent local GC sweeps between tasks.
   1. Test partial startup failure, corrupted/oversized marshal rejection, and shutdown under queued backlog.
1. **File touchpoints**:
   1. `src/vm_pool.h`, `src/vm_pool.c` (and `src/channel.h`, `src/channel.c` behind the concurrency platform boundary)
   1. `src/serialize.h`, `src/serialize.c`
   1. `tests/test_vm_pool.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**:
   1. Concurrent stress: 4 persistent workers executing hundreds of independent allocation + cyclic-garbage tasks concurrently while returning marshaled primitives, strings, and nested tuples via futures.
   1. Heap isolation proof: assert reconstructed result pointers in the caller VM are distinct from worker addresses and survive worker pool destruction and caller GC sweeps.
   1. Failure & shutdown paths: cyclic input rejection during marshal, task execution failure resolving the future with an error (never hanging `future_get`), and clean shutdown with pending queued jobs.
1. **Zero-Leak Guarantee**: Once all futures are consumed/freed and the pool is joined and destroyed, `assert(boot_all_freed())` confirms zero leaked bytes across all threads.
1. **Tooling Quality Gates**: `just test`, `just coverage`, `just lint`, and `just check`.
1. **Milestone Completion & Lesson Extraction**: After review and verification, update the status to `Completed`, run `just update-dag`, and follow the `learn-extract-lesson` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [W. Richard Stevens, Stephen A. Rago — *Advanced Programming in the UNIX Environment* (Addison-Wesley, 3rd Ed, 2013)](../resources/stevens_2013_advanced_programming_unix.pdf): Chapter 11 (Threads) and Chapter 12 (Thread Control), covering worker lifecycle, condition variables, and thread-safe teardown.
   - [Actor Model & Shared-Nothing Concurrency](https://en.wikipedia.org/wiki/Shared-nothing_architecture): Isolating mutable heaps per worker and communicating exclusively by message passing.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [PEP 684 — A Per-Interpreter GIL](https://peps.python.org/pep-0684/) and [PEP 554 — Multiple Interpreters in the Stdlib](https://peps.python.org/pep-0554/): How CPython isolates per-interpreter allocators, freelists, and GCs while passing values across channels.
   - [Web Workers `structuredClone` Algorithm](https://developer.mozilla.org/en-US/docs/Web/API/Web_Workers_API/Structured_clone_algorithm): How JavaScript VMs (V8, SpiderMonkey) marshal object graphs across isolated worker heaps.

# Milestone: Bytecode Calls, Returns & Unwinding

**ID:** `eb33886`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Call bytecode functions and preserve frame ownership on normal return and error unwinding.\
**Prerequisites:** [Bytecode Verification](0cd42f8_bytecode_verification.md)

______

## 1. Objective & Technical Scope

1. Call a known bytecode function with explicit argument count, execute it in a new frame, and return one owned result to the caller. Support nested calls and propagation of execution errors.
1. Keep the function set explicit. Captured variables, exception handlers, and interoperability with [native closures](a0c00e1_closures_and_lexical_environments.md) stay outside this milestone.

______

## 2. Architectural Design & Invariants

1. A suspended caller retains its continuation and the values it still owns. Arguments, locals, and live temporaries in active frames remain visible to collection.
1. A normal return transfers one result to the caller and releases the rest of the callee state. A failed call unwinds exactly the frames it entered and leaves the invoking boundary in the documented error state.
1. Check call targets, arity, and the frame depth bound. Establish a new frame only when all required setup succeeds. Ensure the verifier and executor agree on call and return stack effects.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: A calls B, which calls C. On return from C, which frame owns the result and which instruction resumes?
1. **Follow-up case**: C fails while allocating a temporary. Name the values still owned by the caller and the values released as the error crosses each call boundary.

______

## 4. Implementation Steps & Touchpoints

1. Execute one known callee that returns a constant, then pass and return a heap object to exercise ownership transfer.
1. Add a nested call and check suspended and resumed frame state. Then make frame setup and execution fail in different frames.
1. Extend the verifier to check call sites against the agreed signatures and to check each function's return contract.

______

## 5. Verification & Acceptance Criteria

1. Verify nested calls, invalid targets, wrong arity, depth exhaustion, failed frame setup, and an error from a nested callee. Force collection while a caller is suspended and while the result is in transit.
1. Assert that frames and references return to their expected state after calls and errors. Verify `boot_all_freed()` and run the project gates.

______

## 6. Recommended Reading & External References

1. **Before implementation**: Revisit [Fallible Stack and Frame Allocation Hardening](509705c_fallible_stack_and_frame_allocation.md) for what a failed frame setup must preserve.
1. **After sketching nested ownership**: [Crafting Interpreters](../resources/nystrom_2021_crafting_interpreters.pdf), Chapter 24, *Calls and Functions*, shows how another VM associates instruction pointers, slots, and returns with frames.

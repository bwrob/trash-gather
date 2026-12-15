# Milestone: Bytecode Verification

**ID:** `0cd42f8`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Check instruction boundaries and stack effects before executing a chunk with branches and loops.\
**Prerequisites:** [Bytecode Local Slots & Control Flow](628262b_bytecode_locals_and_control_flow.md)

______

## 1. Objective & Technical Scope

1. Validate bytecode structure, constant and local operands, branch destinations, and stack-height consistency across reachable control-flow paths. Use the verifier's reachable maximum stack height as an observable result.
1. Keep validation within one chunk. Runtime value types and allocation failures remain execution concerns.

______

## 2. Architectural Design & Invariants

1. Decode instruction boundaries consistently with the executor. A branch target must be an instruction start, and an executed path may exit only through an allowed return.
1. Each reachable instruction receives a consistent stack height. Every instruction's pops have matching inputs, and a loop back edge must agree with the loop header state.
1. Reject malformed chunks before they change VM state. If verification itself cannot allocate, report failure separately from malformed input and leave no partial result.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying DSA Theory**: Control-Flow Graph (CFG) reachability and worklist-driven fixed-point traversal in $O(V + E)$ time—modeling each instruction offset as a vertex, fallthrough/branch targets as directed edges, and stack height as a dataflow state that must agree at every join point and loop back-edge.
1. **First prediction**: One branch arrives at a common instruction with zero operands and the other arrives with one. Can either path alone establish that the shared instruction is safe?
1. **Follow-up case**: A back edge lands on a byte that is inside an instruction's operand. Why is being inside the chunk insufficient?

______

## 4. Implementation Steps & Touchpoints

1. Check instruction boundaries and operand ranges in a small straight-line chunk.
1. Check a single conditional join, then a loop. Use existing instruction tests to verify that the decoder and executor agree.
1. Connect the verifier to the execution entry point only after tests demonstrate rejection before any chunk effects.

______

## 5. Verification & Acceptance Criteria

1. Accept valid branches and stable-height loops. Reject unknown or truncated instructions, invalid operands, non-boundary jumps, underflow, inconsistent joins, stack-growing loops, and reachable fallthrough past the end.
1. Verify the computed height on accepted examples, inject allocation failures into verification, and run the project gates with `boot_all_freed()`.

______

## 6. Recommended Reading & External References

1. **Before implementation**: Review the stack contracts in [Local Slots & Control Flow](628262b_bytecode_locals_and_control_flow.md) and draw the accepted paths through the countdown.
1. **After implementing a join check**: [Java VM Specification, verification by type checking](https://docs.oracle.com/javase/specs/jvms/se25/html/jvms-4.html#jvms-4.10.1) shows a production verifier that also tracks types.

# Milestone: Straight-Line Bytecode VM

**ID:** `ac32280`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Execute a hand-authored chunk on one operand stack and account for the lifetime of every operand and result.\
**Prerequisites:** [Fallible Stack and Frame Allocation Hardening](509705c_fallible_stack_and_frame_allocation.md)

______

## 1. Objective & Technical Scope

1. Execute a single chunk that can load integer constants, add the top operands, and return a value. Construct the chunk directly in tests.
1. Keep the exercise to one frame and one live instruction pointer. Branches, calls, and source parsing have their own milestones.

______

## 2. Architectural Design & Invariants

1. Specify the stack effect and ownership of each instruction. A loaded heap value remains alive for as long as execution owns it. A returned value remains valid after the frame is released.
1. Reject unknown instructions, truncated operands, invalid constant indices, and stack underflow. Any execution failure releases its temporary references and preserves the caller's state.
1. Make live operands visible to collection at any point where an operation can trigger it. Use the existing frame and object contracts to justify that visibility.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Predict the instruction pointer, operand stack, and owners after each instruction in a chunk that loads two constants, adds them, and returns.
1. **Follow-up case**: Allocation fails while adding the operands. Which references still belong to the chunk, and what should remain in the VM after execution fails?

______

## 4. Implementation Steps & Touchpoints

1. Start with a constant and a return. Inspect the instruction pointer and check that the returned object survives frame teardown.
1. Add integer addition through the existing object operation. Then exercise truncation, stack underflow, and allocation failure without publishing a result.
1. Once the first chunk runs, the [single-source opcode metadata exercise](1ced73b_single_source_opcode_metadata.md) gives you a small refactor to try with a working baseline.
1. Use [the VM interface](../src/vm/vm.h), [stack interface](../src/vm/stack.h), and [object interface](../src/vm_objects/object.h) to identify existing ownership boundaries.

______

## 5. Verification & Acceptance Criteria

1. Verify the result and ownership of a constant-only chunk and a two-operand addition. Test invalid operands, unknown instructions, and injected allocation failure. Include a collection while stack operands are live.
1. Verify `boot_all_freed()` after releasing the returned value or handling the error, and run `just test`, `just coverage`, and `just check`.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Crafting Interpreters](../resources/nystrom_2021_crafting_interpreters.pdf), Chapter 14, *Chunks of Bytecode*, distinguishes instruction storage from constant storage.
1. **After the first execution trace**: [Crafting Interpreters](../resources/nystrom_2021_crafting_interpreters.pdf), Chapter 15, *A Virtual Machine*, provides a dispatch-loop and operand-stack design to compare with your sketch.

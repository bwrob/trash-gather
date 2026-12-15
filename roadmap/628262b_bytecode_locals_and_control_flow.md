# Milestone: Bytecode Local Slots & Control Flow

**ID:** `628262b`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Add frame-local slots, conditional jumps, and backward jumps with explicit stack effects.\
**Prerequisites:** [Straight-Line Bytecode VM](ac32280_straight_line_bytecode_vm.md), [Boolean Immortal Singletons & Truthiness](6c3a989_bool_singletons_and_truthiness.md)

______

## 1. Objective & Technical Scope

1. Load and store local values and implement enough control flow to run a hand-authored countdown loop and a two-way branch. Use the runtime truthiness contract for conditional jumps.
1. Keep execution within a single frame. Calls, source compilation, and pre-execution control-flow analysis belong to later milestones.

______

## 2. Architectural Design & Invariants

1. Local reads require an initialized slot in the active frame. Replacing a local releases its previous reference and keeps the new value alive. Reads have an explicit ownership contract at the operand stack boundary.
1. Define whether a conditional jump consumes its predicate. Every path entering a loop header or branch join must agree with the chunk's expected stack height.
1. Runtime decoding must check jump destinations and operands before using them. Repeated iterations must leave locals and operands in a valid state and keep live values visible to collection.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Count down from three using one local and a conditional jump. What is on the stack before the first test, at the loop header on the second iteration, and after the exit?
1. **Follow-up case**: The taken branch drops its predicate and the other branch keeps it. What shows up at the next shared instruction?

______

## 4. Implementation Steps & Touchpoints

1. Round-trip a value through a local slot and test overwrite and uninitialized reads.
1. Add a forward conditional and check both paths. Then add a backward jump and inspect the same boundary over multiple loop iterations.
1. Add invalid target and slot cases once the hand-authored examples agree with the documented stack effects.

______

## 5. Verification & Acceptance Criteria

1. Verify both conditional outcomes, zero-iteration and multi-iteration loops, invalid destinations, local replacement, and an error while a local owns a heap value. Check that the countdown uses a bounded number of operand slots.
1. Run the project gates and check `boot_all_freed()` after both success and failure.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Crafting Interpreters](../resources/nystrom_2021_crafting_interpreters.pdf), Chapter 22, *Local Variables*, describes the relationship between local slots and stack state.
1. **After sketching the countdown**: [Crafting Interpreters](../resources/nystrom_2021_crafting_interpreters.pdf), Chapter 23, *Jumping Back and Forth*, provides control-flow examples to compare against your own predicate and stack rules.

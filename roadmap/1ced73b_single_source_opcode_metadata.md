# Milestone: Single-Source Opcode Metadata

**ID:** `1ced73b`\
**Status:** Planned\
**Difficulty:** 2 / 5\
**Focus:** Use an X-macro list, designated initializers, and compile-time checks to keep opcode numbers and metadata synchronized.\
**Prerequisites:** [Straight-Line Bytecode VM](ac32280_straight_line_bytecode_vm.md)

______

## 1. Objective & Technical Scope

1. Refactor the existing straight-line instruction set. Use one X-macro list to generate the opcode enum and a designated-initializer table for each instruction's name, operand width, and stack effect.
1. Keep execution behavior and byte encodings intact for the hand-authored chunks. Dispatch implementation, new opcodes, and control-flow verification remain outside this exercise.

______

## 2. Architectural Design & Invariants

1. Every supported encoding selects its own metadata row regardless of the declaration order. An unassigned encoding is recognized as invalid before the executor uses the row.
1. The decoder uses the recorded operand width. Tests compare each declared stack effect with what the corresponding instruction actually does.
1. Use `_Static_assert` for a fact the compiler can prove, such as each encoding fitting in the byte used to store an opcode. Keep behavioral checks in executable tests.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Move one opcode's definition earlier in the list. Which values must stay fixed for a previously hand-authored chunk to behave the same way?
1. **Follow-up case**: An unused encoding lies between two valid encodings. What should the decoder observe at that table index?

______

## 4. Implementation Steps & Touchpoints

1. Start with the existing constant-load and return operations. Write their metadata with designated initializers and compare it with the original decoder.
1. Generate the enum and table from one list, then inspect the expansion with `cc -E` to see what the compiler receives.
1. Add the compile-time encoding check and move one entry in the list. Re-run the unchanged straight-line chunks and invalid-input cases.

______

## 5. Verification & Acceptance Criteria

1. Verify the name, width, and stack effect of each opcode against the existing chunk exercises. Check stable encodings after row reordering and rejection of an unassigned encoding.
1. Use a compile-only scratch probe to verify the assertion rejects an encoding outside the supported range. Run the project gates and keep `boot_all_freed()` passing on the existing runtime cases.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [WG14 draft, §§6.7.9 and 6.10.3](https://www.open-std.org/jtc1/sc22/wg14/www/docs/n1570.pdf) describes initialization with designators and macro replacement.
1. **After inspecting the expansion**: Compare the generated metadata with the stack effects and decoder already tested in the [Straight-Line Bytecode VM](ac32280_straight_line_bytecode_vm.md).

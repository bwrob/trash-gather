# Milestone: A Small Source-to-Bytecode Compiler

**ID:** `eff9bb5`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Translate a small expression language to verified bytecode and compare its behavior with hand-authored chunks.\
**Prerequisites:** [Bytecode Verification](0cd42f8_bytecode_verification.md), [String Interning & Pointer-Identity Fast Path](0d95a72_string_interning_identity_pool.md)

______

## 1. Objective & Technical Scope

1. Compile integer and string/identifier literals (deduplicating identifiers/constants through the VM's string interning pool), addition, parentheses, and a conditional expression with two alternatives. Give the input syntax and precedence explicit rules.
1. Use the existing instruction set and verifier. Functions, source-level locals, loops, and interactive integration can wait.

______

## 2. Architectural Design & Invariants

1. Preserve the expression's grouping, evaluation order, and choice of branch. Each alternative leaves one result at the join.
1. Publish a chunk only after compilation and verification succeed. A syntax or allocation failure releases partial compiler state and preserves the caller's existing chunk or VM state.
1. Report an input location for malformed syntax. Keep source positions distinct from bytecode offsets when explaining errors.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Sketch the stack effects for compiling an integer literal plus a parenthesized expression. Where would the bytecode differ if the parentheses moved?
1. **Follow-up case**: One conditional alternative compiles successfully and the other contains invalid syntax. What can execution observe?

______

## 4. Implementation Steps & Touchpoints

1. Compile one integer literal, then add addition and grouping. Compare results with equivalent hand-authored chunks.
1. Add a conditional with two alternatives. Run the verifier on the emitted chunks and inspect the stack heights at the join.
1. Exercise source errors and failed allocation at points where compiler state is already partially built.

______

## 5. Verification & Acceptance Criteria

1. Compare executed results against hand-authored chunks for grouping and both conditional outcomes. Check branch selection with a trace that shows which instructions ran.
1. Reject malformed source and clean up on injected allocation failures. Verify `boot_all_freed()` and run the project gates.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Crafting Interpreters](../resources/nystrom_2021_crafting_interpreters.pdf), Chapter 16, *Scanning on Demand*, separates lexical input from parsing and emission.
1. **After compiling the first expression**: [Crafting Interpreters](../resources/nystrom_2021_crafting_interpreters.pdf), Chapter 17, *Compiling Expressions*, provides another approach to preserving grouping and precedence.

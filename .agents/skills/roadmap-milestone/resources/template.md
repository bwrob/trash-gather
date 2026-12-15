# Milestone: <Milestone Title>

**ID:** `<hash_id>`\
**Status:** Planned | In Progress | Completed\
**Difficulty:** <1-5> / 5\
**Focus:** <1-2 sentence core technical objective summarizing the engineering goal>\
**Prerequisites:** [<Milestone Title>](<hash_id>_<slug>.md) | None

______

## 1. Objective & Technical Scope

1. **Primary Goals**: Clear, concrete enumerated statements of what this milestone builds or solves.
1. **Scope Boundaries**: Explicit non-goals (what is intentionally deferred to future milestones).

______

## 2. Architectural Design & Invariants

1. **Established constraints**: State any required interface or existing representation that the milestone builds on.
1. **Core systems invariants**: State what must hold at entry, after success, and after failure where applicable. Include ownership, valid inputs, and observable results.
1. **Design choices**: Identify decisions the developer will make and what evidence can distinguish the options. Put optional layouts and worked examples behind a collapsible hint if they help.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Key computer science and systems programming principles (e.g. tri-color marking, weak generational hypothesis, open addressing).
1. **First prediction**: Set up one specific input or state transition and ask what the developer expects to observe.
1. **Follow-up case**: Change one assumption, such as ownership or the allocation failure point, and let the developer apply the same invariant.

______

## 4. Implementation Steps & Touchpoints

1. **Micro-loops**: Order the work by independently verifiable behavior. Begin with one operation and its first useful test.
1. **File touchpoints**: Link to the current code the developer will inspect and the tests the agent will maintain.

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Specify observable acceptance cases (boundary conditions, stress tests, failure simulations). Let the developer predict a result before revealing the observation during tutoring.
1. **Zero-Leak Guarantee**: Explicit assertion that all allocations are tracked and confirmed freed via `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test` (100% pass with ASan/UBSan), `just lint` (`clang-tidy` + docstrings), `just check` (all prek hooks).
1. **Milestone Completion & Lesson Extraction**: Upon green tests and zero leaks, update status to `Completed` in this writeup and `✅ Completed` in `roadmap/README.md`, update Mermaid node styling to `:::completed`, and generate the educational lesson file in `lessons/` following the `lesson-extraction` skill.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [<Primary Theory/Standard Resource Title>](url): <1-sentence annotation on what concepts to study before coding>.
   - [<Secondary Tutorial/Documentation Title>](url): <1-sentence annotation on language/API semantics>.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [<Production Runtime Reference Title>](url): <1-sentence annotation on how CPython, Linux, or production runtimes implement this>.
   - [<Advanced Systems/Optimization Paper Title>](url): <1-sentence annotation on deeper trade-offs, historical context, or performance benchmarks>.

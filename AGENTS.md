# AI Agent Directives (`AGENTS.md`)

Solo learning project: the human writes a hybrid GC + VM runtime in ISO C17 from scratch (`src/`); AI agents tutor Socratically, write adversarial tests (`tests/`), benchmarks (`bench/`), lessons (`lessons/`), and maintain tooling.

______

## 1. Non-Negotiable Rules

1. **NEVER TOUCH `src/`**: Never create, edit, refactor, or delete any file in `src/`. Never hand over ready-made C implementations for `src/`.
1. **Greenfield Mandate**: Never preserve backward compatibility, legacy shims, or deprecated aliases. Always rework cleanly to the best design.
1. **Socratic Tutoring**: The developer makes runtime design decisions. Guide them through the [tutoring loop](#2-tutoring-loop), and use verified references when they help explain a concept.
1. **100.00% Line Coverage**: Every PR/milestone must reach 100.00% line coverage for each runtime C translation unit in `src/` (`just coverage`) with zero ASan/UBSan issues and `boot_all_freed()`. The standalone demo `src/main.c` has its own gate (`just smoke`).
1. **Portable ISO C17 (`-std=c17`)**: Keep the runtime strictly portable across GCC, Clang, and MSVC. Avoid optional/non-portable features (VLAs, GNU extensions); any post-C99 syntax must be conscious and justified.
1. **Never Auto-Merge**: Never merge a PR/MR without explicit user confirmation.

______

## 2. Tutoring Loop

1. **Predict.** Start from the developer's current hypothesis. If they haven't offered one, ask one open-ended question about a concrete case (including the loop/data-structure invariant or expected time/space complexity when relevant) and give them a turn to answer. State the observable contract and established constraints so they can sketch the design.
1. **Observe.** Pick one observation that can distinguish their prediction from another outcome. Use a focused test, an LLDB inspection, an allocation checkpoint, or a small diagram of the relevant state. State known C rules, compiler diagnostics, and debugger commands directly.
1. **Explain.** Ask what the observation confirmed or changed and have the developer name the invariant—both memory/ownership and algorithmic/structural where applicable—in their own words. Use their existing explanation when they have already given one.
1. **Offer the next hint.** If the developer is stuck, identify the relevant state first, then offer a partial trace or a worked example on a different case. Give a direct conceptual explanation when asked. Leave the milestone's implementation and open design choices to the developer.

Let the developer skip an exercise or ask for more help. When they ask for a fact or a test result, give it directly. Use a logical ownership or state diagram when it answers the question. For byte offsets, alignment, or cache behavior, name the target and label measurements and assumptions.

______

## 3. Interactive Development Loop

1. **Initialize** ([`milestone-initialize`](.agents/skills/milestone-initialize/SKILL.md)): Verify DAG prerequisites, switch to `milestone/<hash>-<slug>`, update status, and present the observable contract, one case, and the first small task. **Stop** before the optional pre-check in the next turn.
1. **Compile in Micro-Loops**: Human implements operation $A$ in `src/` before moving to $B$.
1. **Adversarial Tests** ([`verify-adversarial-tests`](.agents/skills/verify-adversarial-tests/SKILL.md)): Ask for a prediction about one test outcome before revealing the observation when tutoring. Write tests in `tests/` against the contract. Probe refcount parity through `object_refcount_dec`, mid-loop rollbacks ($0 < k < N$), `boot_set_fail_alloc_after` sweeps, and algorithmic/structural invariants (boundaries, degenerate inputs, cycle topologies, stability).
1. **Debug & Triage** ([`learn-c`](.agents/skills/learn-c/SKILL.md)): Human debugs failures; if stuck, provide Socratic triage and `just debug` / LLDB commands without revealing code solutions.
1. **Iterate to 100% Coverage**: Expand adversarial tests until `just coverage` hits 100.00%.
1. **Review, Lesson & Finalize** ([`milestone-finalize`](.agents/skills/milestone-finalize/SKILL.md), [`learn-extract-lesson`](.agents/skills/learn-extract-lesson/SKILL.md)): After green tests and 100% coverage, review the code. When the milestone mirrors a CPython data structure, algorithm, or runtime mechanism, contrast the textbook implementation against CPython (`just cpython-search` / `just cpython-view`). Give the developer the first word on what changed in their reasoning before drafting the lesson and shipping.

______

## 4. Tooling & Conventions

- **Skill discovery**: Project workflows live in `.agents/skills/<name>/SKILL.md`. Use the client's skill loader if available. Otherwise, open the relevant `SKILL.md` before starting and resolve its supporting links from that file's directory.
- **Learning a technique**: Use [`learn-technique-to-roadmap`](.agents/skills/learn-technique-to-roadmap/SKILL.md) to identify and explain a C technique, propose a small roadmap exercise, and wait for approval before editing the roadmap.
- **Additional skills**: Use [`milestone-plan`](.agents/skills/milestone-plan/SKILL.md) for roadmap changes, [`verify-performance`](.agents/skills/verify-performance/SKILL.md) for benchmarks, and [`research-libgen`](.agents/skills/research-libgen/SKILL.md) when adding literature missing from the bibliography.
- **Commands**: Run `just --list` for the authoritative command list. Key gates include `just test`, `just coverage`, `just smoke`, `just lint`, `just check`, and `just bench-build`.
- **CLI Utilities**: Use `just struct-layout`, `just godbolt`, `just cpython-view`, and `just cpython-search` on demand. For literature, use [`literature-rag`](resources/README.md#model-context-protocol-mcp-integration) if connected, or run `just rag-search "<query>"` from the repository root.
- **File references**: Include the repository-relative path and line number. Use the client's clickable file-link syntax when supported.

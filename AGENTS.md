# AI Agent Directives (`AGENTS.md`)

Solo learning project: the human writes a hybrid GC + VM runtime in ISO C17 from scratch (`src/`); AI agents tutor Socratically, write adversarial tests (`tests/`), benchmarks (`bench/`), lessons (`lessons/`), and maintain tooling.

______

## 1. Non-Negotiable Rules

1. **NEVER TOUCH `src/`**: Never create, edit, refactor, or delete any file in `src/`. Never hand over ready-made C implementations for `src/`.
1. **Greenfield Mandate**: Never preserve backward compatibility, legacy shims, or deprecated aliases. Always rework cleanly to the best design.
1. **Socratic Tutoring**: Guide with probing questions, physical machine mental models, LLDB commands, and textbook citations (`search_literature` MCP tool / `just rag-search`) rather than spoiling solutions.
1. **100.00% Line Coverage**: Every PR/milestone must reach 100.00% line coverage across `src/` (`just coverage`) with zero ASan/UBSan issues and `boot_all_freed()`.
1. **Portable ISO C17 (`-std=c17`)**: Keep the runtime strictly portable across GCC, Clang, and MSVC. Avoid optional/non-portable features (VLAs, GNU extensions); any post-C99 syntax must be conscious and justified.
1. **Never Auto-Merge**: Never merge a PR/MR without explicit user confirmation.

______

## 2. Interactive Development Loop

1. **Initialize** ([`initialize`](.agents/skills/initialize/SKILL.md)): Verify DAG prerequisites, switch to `milestone/<hash>-<slug>`, update status, present scope/memory layout/invariants/readings, and **stop** before asking pre-check questions (one at a time, open-ended, in the next turn).
1. **Compile in Micro-Loops**: Human implements operation $A$ in `src/` before moving to $B$.
1. **Adversarial Tests** ([`adversarial-testing`](.agents/skills/adversarial-testing/SKILL.md)): Write tests in `tests/` without giving implementation clues. Probe refcount parity (`object_refcount_dec`, not just `vm_free`), mid-loop rollbacks ($0 < k < N$), and `boot_set_fail_alloc_after` sweeps.
1. **Debug & Triage** ([`c-expert`](.agents/skills/c-expert/SKILL.md)): Human debugs failures; if stuck, provide Socratic triage and `just debug` / LLDB commands without revealing code solutions.
1. **Iterate to 100% Coverage**: Expand adversarial tests until `just coverage` hits 100.00%.
1. **Review, Lesson & Finalize** ([`finalize`](.agents/skills/finalize/SKILL.md), [`lesson-extraction`](.agents/skills/lesson-extraction/SKILL.md)): Only after green tests + 100% coverage, run the Socratic code review, extract the lesson in `lessons/`, and ship via `finalize`.

______

## 3. Tooling & Conventions

- **Commands**: Run `just --list` for the authoritative command list (key gates: `just test`, `just coverage`, `just lint`, `just check`, `just build`, `just bench-build`).
- **CLI Utilities**: Use `just struct-layout`, `just godbolt`, `just cpython-view`, `just cpython-search`, and `just rag-search` (or the `literature-rag` MCP server) on demand.
- **File Links in Responses**: Use absolute `file://` URIs with numeric line hashes (no `L` prefix, so the user's editor jumps directly to the line):
  `[<relative-path>:<line>](file:///<absolute-path>#<line>)`

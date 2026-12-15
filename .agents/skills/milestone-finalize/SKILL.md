---
name: milestone-finalize
description: >-
  Orchestrates milestone finalization: runs build, tests, 100% coverage and adversarial
  audit, Socratic code review, lesson extraction and roadmap sync, prek checks, commit,
  push, PR creation, and CI monitoring. Halts on any failure. Never auto-merges.
---

# Milestone Finalization (`milestone-finalize`)

End-to-end verification and shipping pipeline for a milestone or feature branch.

______

## Hard Invariants

1. **Halt on Any Failure**: Stop immediately if any gate fails, reports errors, or uncovers defects. Report diagnostics clearly.
1. **Never Auto-Merge**: Never merge a PR into `main` without explicit user confirmation.
1. **Never Touch `src/`**: All runtime edits belong to the human developer.

______

## Pipeline Stages

1. **Build and Demo Smoke Test (`just smoke`)**: Build under ISO C17 with ASan/UBSan, run the demo, and verify its bootlib leak check.
1. **Tests (`just test`)**: 100% pass rate, zero ASan/UBSan reports, and `boot_all_freed()` verified. Inspect `.failures/` on failure.
1. **Coverage & Adversarial Audit (`just coverage`)**: Require **100.00% line coverage** for each runtime C translation unit. Verify the invariants from [`verify-adversarial-tests`](../verify-adversarial-tests/SKILL.md) (NULL safety, pure `object_refcount_dec` lifecycle parity, cycle reclamation, `boot_set_fail_alloc_after` rollback sweeps, boundary cases).
1. **Socratic Code Review**: Audit changes against [`learn-c`](../learn-c/SKILL.md) (API naming, pointer ownership, exhaustive switches, DRY/sizing, `const` correctness). Halt with Socratic feedback if runtime issues remain.
1. **Optional Reflection**: Before drafting the lesson, use the developer's explanation if they have already given one. Otherwise, invite them to name an assumption that changed and wait for an answer or a request to continue. If they answer, offer one related case where they can apply the insight. Accept an explicit skip at either point and continue shipping.
1. **Lesson & Roadmap Sync**:
   - Create `lessons/NN_<slug>.md` and update `lessons/README.md` per [`learn-extract-lesson`](../learn-extract-lesson/SKILL.md).
   - Mark `Completed` in `roadmap/<hash>_<slug>.md` and run `just update-dag` to refresh the index and diagram.
   - Verify with `just lint-roadmap`.
1. **Format, Static Analysis & Hooks**:
   - Run `just format-check`, `just lint`, `just bench-build`, and `just check` (`uv run prek run --all-files`). If formatting fails in `src/`, report the files for the developer to format.
1. **Commit & Push**:
   - Inspect `git status`, commit using [resources/commit_template.txt](./resources/commit_template.txt), and push (`git push -u origin <branch>`).
1. **PR Creation**:
   - Check `gh pr view 2>/dev/null || gh pr list --head $(git branch --show-current)`.
   - If none exists, create a PR with `gh pr create` using [resources/pr_template.md](./resources/pr_template.md).
1. **CI Monitoring & Stop**:
   - Run `gh pr checks --watch` to confirm the GitHub Actions `Build, Test & Lint` job passes (`prek`, `clang-tidy`, `test`, `smoke`, `bench-build`, `coverage`).
   - On failure, inspect `gh run view --log-failed` and halt.
   - **STOP** and ask the developer before merging.

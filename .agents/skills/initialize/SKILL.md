---
name: initialize
description: >-
  Orchestrates milestone initialization: verifies DAG prerequisites, switches to
  the milestone branch, marks status In Progress, presents scope/memory layout/invariants
  and foundation readings, unconditionally stops, and conducts an optional open-ended
  systems pre-check one question at a time in the next turn.
---

# Milestone Initialization (`initialize`)

Pre-flight protocol when starting a roadmap milestone.

______

## Phase 1: DAG Audit & Branch Assurance

1. Open each milestone linked on the `**Prerequisites:**` line in `roadmap/<hash>_<slug>.md`. Verify that each linked file has `**Status:** Completed`. **Halt and warn** if any prerequisite is incomplete.
1. Ensure branch `milestone/<hash>-<slug>` is checked out (`git switch milestone/<hash>-<slug>` or `git switch -c milestone/<hash>-<slug>`).

______

## Phase 2: Status Update

1. Set `**Status:** In Progress` in `roadmap/<hash>_<slug>.md`.
1. Update the entry in `roadmap/README.md` to `⏳ In Progress` and set its Mermaid node class to `:::inProgress`.
1. Run `just lint-roadmap` to verify links and DAG consistency.

______

## Phase 3: Architectural Briefing & Unconditional Stop

Present a concise, high-density briefing following [resources/briefing_template.md](./resources/briefing_template.md):

1. **Pedagogical Point & Learning Aims**: Why this milestone exists and what mental models it builds.
1. **Scope & API Contract**: Function prototypes, parameter ownership (borrowed vs. owned), and return contracts.
1. **Byte-Offset Memory Diagram & Hardware Mechanics**: Field offsets, padding/alignment, cache lines, and allocation behavior.
1. **Inductive Invariants**: Base ($\mathcal{I}_0$), inductive step ($\mathcal{I}_k \implies \mathcal{I}_{k+1}$), and failure rollback ($\mathcal{I}_{\text{rollback}}$).
1. **Micro-Loop Plan**: Break multi-operation milestones into sequential `implement A -> test A -> green -> B` steps.
1. **Before-Goal Readings**: Use the milestone's Section 6 references to locate relevant passages. Verify chapters and pages using the [literature lookup workflow](../../../resources/README.md#verify-citations-without-mcp).

### Mandatory Unconditional Stop

- **STOP** at the end of Phase 3.
- Save all pre-check questions for a subsequent turn.
- Invite the developer to review the briefing and reply when ready for the pre-check (or to skip straight to coding).

______

## Phase 4: Optional Pre-Check (Subsequent Turn Only)

1. If the developer hasn't chosen, ask whether they want a quick systems pre-check or to jump straight into `src/`.
1. If they opt in:
   - Ask **ONE open-ended question at a time** in plain text (no multiple choice), max 2–3 questions total.
   - Focus on concrete physical/machine consequences (calling conventions, alignment, pointer invalidation, rollback state), not trivia.
   - If there's a gap, give a brief physical mental model with a small diagram; otherwise acknowledge mastery and move on.
1. Hand off to the developer for **Step 1: Code Must Compile** (`just build`).

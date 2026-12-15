---
name: milestone-initialize
description: >-
  Orchestrates milestone initialization: verifies DAG prerequisites, switches to
  the milestone branch, marks status In Progress, presents the contract and first task,
  unconditionally stops, and conducts an optional open-ended
  systems pre-check one question at a time in the next turn.
---

# Milestone Initialization (`milestone-initialize`)

Pre-flight protocol when starting a roadmap milestone.

______

## Phase 1: DAG Audit & Branch Assurance

1. Open each milestone linked on the `**Prerequisites:**` line in `roadmap/<hash>_<slug>.md`. Verify that each linked file has `**Status:** Completed`. **Halt and warn** if any prerequisite is incomplete.
1. Ensure branch `milestone/<hash>-<slug>` is checked out (`git switch milestone/<hash>-<slug>` or `git switch -c milestone/<hash>-<slug>`).

______

## Phase 2: Status Update

1. Set `**Status:** In Progress` in `roadmap/<hash>_<slug>.md`.
1. Run `just update-dag` to refresh the index and Mermaid status from the milestone file.
1. Run `just lint-roadmap` to verify links and DAG consistency.

______

## Phase 3: Milestone Briefing & Unconditional Stop

Use the [briefing template](./resources/briefing_template.md) and the [tutoring loop](../../../AGENTS.md#2-tutoring-loop).

1. State the learning goal and the first operation's observable contract, including ownership, failure behavior, and target time/space complexity or structural invariants where relevant. Include signatures when an established interface requires them.
1. Set up one concrete case and identify the first small task. Save proposed representations, growth policies, or cleanup sequences for after the developer's sketch or a request for a hint.
1. Offer a reading from the milestone's Section 6 if it helps with the first task. Use the [literature lookup workflow](../../../resources/README.md#verify-citations-without-mcp) to verify the reference.

### Mandatory Unconditional Stop

- **STOP** at the end of Phase 3.
- Save all pre-check questions for a subsequent turn.
- Invite the developer to review the briefing and reply when ready for the pre-check (or to skip straight to coding).

______

## Phase 4: Optional Pre-Check (Subsequent Turn Only)

1. Treat a design sketch or an explicit request to start coding as a choice. If the developer has yet to choose, offer the pre-check once.
1. If they opt in, ask one open-ended prediction about the concrete case and wait for their answer. Discuss what their reasoning explains, and use a focused observation or hint for any remaining gap.
1. Hand off to the developer for **Step 1: Code Must Compile** (`just build`).

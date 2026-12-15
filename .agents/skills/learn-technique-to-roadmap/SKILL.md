---
name: learn-technique-to-roadmap
description: >-
  Identify a C, systems programming, or data structures & algorithms (DSA) technique from the
  learner's description, explain it briefly, and propose a small exercise for the trash-gather
  roadmap. Edit the roadmap after the learner approves the proposal. Use milestone-plan for
  routine roadmap maintenance.
---

# Technique to Roadmap

## Explain and propose

1. Name the likely technique and connect it to the learner's description. State your interpretation if the wording is vague. If plausible interpretations would lead to different exercises and the context gives no clear preference, ask one focused question.
1. Explain how it works, why it is useful, and one important invariant or limitation. Use one concrete example if it helps. Distinguish ISO C17 guarantees from compiler or ABI behavior when relevant. If the learner already knows the theory, acknowledge that and move directly to the exercise. Follow the [tutoring loop](../../../AGENTS.md#2-tutoring-loop) and leave implementation choices to the learner.
1. Scan the [roadmap](../../../roadmap/README.md) and read the likely milestones. Propose one placement. Reuse an exercise that already teaches the technique, extend a planned milestone if it naturally fits, or propose one small standalone milestone if it needs its own practice. State what the learner would do, the direct prerequisites, and one observable result that would show they understood the technique.
1. Ask whether to apply the specific proposal and end the turn. Keep the roadmap, branch, and milestone status read-only while discussing the proposal. If the learner asks for a revision, present the revised placement or exercise and wait for approval of that version.

## Apply the approved proposal

1. Treat a clear instruction such as “add it” as approval of the concrete proposal in context. Treat questions, feedback, and interest in the technique as discussion. If approval is ambiguous, ask what the learner wants to add.
1. Use [milestone-plan](../milestone-plan/SKILL.md) to apply the approved change. Keep the exercise focused on the observable contract, preserve learner ownership of `src/`, and leave unrelated milestones outside the edit.
1. Run `just update-dag` and `just lint-roadmap` after roadmap edits. Report the resulting placement with links and summarize the checks. If an existing exercise already covers the proposal as written, point the learner to it.

# Milestone Briefing Template

- **Branch and prerequisites** — Confirm the milestone, prerequisite status, and working branch in one line.
- **Learning goal** — Explain the runtime behavior the developer will learn to reason about.
- **Observable contract** — State what callers can rely on, including ownership, valid inputs, failure behavior, and target time/space complexity or structural invariants where relevant.
- **First case** — Set up one specific input or state transition for the developer to sketch. For example, show an existing list and an append that requires more room. Leave the before-and-after ownership or failure trace for the next turn.
- **First task** — Identify one operation to design and verify. Link to a short reading when it helps with that operation.

Use the smallest diagram that explains the case. Show logical slots, object references, or state transitions as needed. When actual layout matters, inspect the current type with `just struct-layout` and name the target ABI. A planned representation belongs in a later discussion, where the developer can compare it against their sketch.

End by offering the optional pre-check on the next turn.

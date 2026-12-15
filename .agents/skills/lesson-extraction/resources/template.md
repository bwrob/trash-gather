# Educational Lesson Template (`lessons/NN_<topic_slug>.md`)

This template defines the mandatory structure and quality rubric for educational lessons authored in `lessons/`.

______

```markdown
# Lesson NN: <Topic Title>

**Branch:** `<branch-name>` (Merged in PR #X)
**Focus:** <1-2 sentence core technical objective>

---

## 1. System Engineering & Core Concepts
- Explain the underlying computer science or systems programming concept.
- Highlight pointer mechanics, memory layouts, or graph reachability rules.
- Note platform or C-specific quirks (e.g., namespace limitations, POSIX header collisions, alignment).

---

## 2. Pitfalls, Failure Modes & Diagnosis
- Detail the exact failure mode or theoretical dilemma.
- Include the observation that drove the diagnosis, such as a sanitizer diagnostic, a failed assertion, or a debugger inspection.
- Capture the developer's original expectation and what changed if they shared that reasoning.

---

## 3. Architectural Solutions & Mental Models
- Provide the mental model or invariant that solved the problem.
- Explain trade-offs between alternative designs (e.g., throughput vs. pause times, memory footprint vs. code complexity).
- Diagram state transitions, phase separations, or multi-pass workflows.

---

## 4. What Changed in Memory
- Illustrate the relevant ownership, lifetime, or state transition.
- Include layout or hardware details when they explain the outcome. Name the target and label measurements and assumptions.

---

## 5. Tooling Insights & Workflow Takeaways
- What role did the tooling play in accelerating discovery? (e.g., ASan shadow bytes, `bootlib` leak tracking, `just test-filter`, `lldb` watchpoints).
- What testing heuristics or assertions caught the issue?
- Offer one short prediction about a new case and place its explanation after the prompt.

---

## 6. Recommended Reading & Literature References
- Anchor principles to canonical textbooks using Literature RAG (`search_literature` MCP tool or `just rag-search "<query>"`).
- Always include relative markdown links to local texts in `resources/` (e.g. `[Author — *Title*](../resources/file.pdf)`), citing exact chapters, sections, and page numbers.
- Cite relevant historical papers, RFCs/PEPs, or C standards clauses where appropriate.
```

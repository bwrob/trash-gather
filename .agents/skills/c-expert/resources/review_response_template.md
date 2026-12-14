# Socratic Code Review Response Template (`.agents/skills/c-expert/resources/review_response_template.md`)

Structured feedback format for Post-Green Retrospectives and C Systems Code Reviews. Keep clean phases compact; expand only phases with real findings, trade-offs, or Socratic inquiries.

______

```markdown
# 🔍 C Systems Code Review & Socratic Retrospective

- **Audited Files**: `src/<file>.c`, `src/<header>.h`
- **Verification**: `just test` pass, 100.00% line coverage, ASan/UBSan clean, `boot_all_freed()`.

## Phase Summary

- [x] **1. Ownership & Lifetimes**: <Pass / Finding>
- [x] **2. Allocation Sizing & Rollback**: <Pass / Finding>
- [x] **3. GC Tracing & Teardown**: <Pass / Finding>
- [x] **4. ISO C17 Portability**: <Pass / Finding>
- [x] **5. Maintainability & Const-Correctness**: <Pass / Finding>

## Findings & Socratic Inquiries

*(Include only phases with actionable observations, architectural trade-offs, or probing questions. Omit clean phases.)*

### <Phase Name>: <Concise Issue Title>
- **Location**: `[src/<file>.c:<line>](file:///.../src/<file>.c#<line>)`
- **Invariant / Risk**: <What breaks under failure, aliasing, or GC tracing.>
- **Socratic Inquiry**: <Probing first-principles question guiding the developer to the fix without handing over C code.>
```

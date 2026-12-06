# Design the project agent instructions

## Purpose and scope

Make future project work systematic: establish intent, select context, plan changes,
execute within scope, and retain verifiable evidence. Update the coordination
workspace AGENTS.md and plan conventions. Reference the active MATLAB project's
`.agents/matlab-coding-standards.md` without copying its contents or changing models.

## Intended behavior and milestones

First inspect existing instructions and user-added standards. Then write an
operating policy covering startup, task sizing, planning, MCP discovery, context
selection, constraints, validation, and handoff. Reconcile related documentation
with verified MCP connectivity. Finally check referenced files and policy coverage.

Every task receives an explicit plan appropriate to its scope. Read-only discovery
may precede the plan; changes follow it. Plans are not automatic requests for
approval. Delegation remains subject to explicit authorization and available tools.

## Acceptance and recovery

The entry file must identify the real source project and coding standards; explain
what to read before each task type; require a plan before changes; preserve current
user work; use discovered tool schemas; distinguish claims from evidence; and
provide a resumption procedure. Verify local links and the external standards path.
No runtime tests are necessary for instruction-only changes. If instructions
conflict, revise only this task's documentation rather than alter project behavior.

## Progress

- [x] Read current instructions, design, folder guide, and MATLAB standards.
- [x] Record scope, intended behavior, and acceptance before rewriting instructions.
- [x] Rewrite AGENTS.md and align plan/design conventions.
- [x] Verify references, inspect the final policy, and record outcomes.

## Discoveries

2026-12-06: The added standards file is in the active MATLAB project, not this
coordination workspace. It covers naming, formatting, authoring, and error handling.
Current native MATLAB/Simulink MCP connectivity passed in the prior verification;
older design prose still describes initial failures. The delegation interface
does not expose per-agent enabled_tools configuration.

## Decisions

Use progressive disclosure: keep operational rules here and domain detail in
existing project documents. Plan depth scales with change complexity; require
explicit intent even for small tasks. Do not turn planning into a repeated approval
gate. Do not spawn agents merely to implement the suggested context pattern.

## Outcomes

Completed 2026-12-06. The coordination AGENTS.md now defines startup, proportional
planning, source selection, tool discovery, context practices, delegated-work
boundaries, MATLAB standards, model constraints, verification, and resumption.
PLANS.md and the context index were aligned; stale connectivity prose in DESIGN.md
was reconciled with saved native MCP evidence. Local Markdown links and the active
project standards path passed filesystem checks. No model/runtime checks were
needed or run. The active MATLAB project's files were not modified; the updated
entry policy is installed in this coordination workspace only.

# Establish the current implementation as the working model reference

## Purpose and scope

Apply the user's 2026-12-06 decision to continue with the current implementation
until a future requested change corrects a documented difference. Create a single
reference beside requirements.md that records the current model, Version 5
misalignments, evidence, constraints, and the future change procedure. Update
AGENTS.md and docs/PLANS.md to require that reference during planning and checks.
Use the existing PLANS.md for planning; do not invent a separate plant policy file.
Do not change source, models, solver builds, raw results, or assignment content.

## Steps and acceptance

Read current instructions, indexes, requirements preface, and prior audit evidence.
Verify the key current configuration without launching tests or simulation. Save
the baseline/deviation reference with stable IDs, distinguish accepted model
differences from incomplete research deliverables, and record the user's direction
as an implementation policy overlay. Update source-precedence instructions so
future agents do not silently migrate to Version 5. Link the reference from planning
and project navigation. Check links, directive consistency, and unchanged code/model
hashes. Save verification evidence and complete this plan.

## Progress

- [x] Read current policy and the user's decision; define documentation-only scope.
- [x] Reconfirm current source values and preserve source/model identities.
- [x] Create baseline/deviation reference and align instructions/navigation.
- [x] Validate links, policy consistency, and source/model preservation.

## Discoveries

The existing instructions say older code cannot override Version 5 but do not yet
record the user's new explicit decision to retain the current implementation.
The prior audit plan was interrupted when the user requested a chat report only;
its planned separate gap report was not produced. The new reference will retain
the reported findings with their inspected scope and limitations.

## Decisions

The PDF stays the assignment specification. The user's dated decision establishes
the operational model baseline, including known departures, until a requested
change explicitly alters one. Acceptance of this baseline is not Version 5
compliance. Keep coding, logging integrity, reproducibility, access, and project
scope rules in force. Missing capabilities are open work, not behaviors to preserve.

## Recovery

Reject collisions. Back up documentation before edits and preserve concurrent user
changes. If verification fails, correct this task's documentation only. Do not
repair implementation differences as part of recording them.

## Outcomes

Completed 2026-12-06. Created the baseline/deviation register beside requirements.md
with 14 retained difference IDs, seven open/verification gap IDs, source links,
user decision history, preservation checks, and a scoped correction procedure.
Updated AGENTS.md, docs/PLANS.md, requirements policy overlay, navigation, active
adoption guidance, and technical-debt routing. Closed the interrupted audit plan
with its reduced scope recorded. No implementation remediation or simulation ran.
Link/policy/source-preservation evidence is in
docs/generated/implementation-baseline-verification.json. Entry-document originals
are backed up under build/archive/2026-12-06-working-baseline-policy.

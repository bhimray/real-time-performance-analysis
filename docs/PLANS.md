# Execution plans

Plan before every change: a brief chat plan suffices for small tasks; read-only
discovery may establish facts first. A plan is not an automatic approval gate.

## Required baseline check in every affected plan

Read the [working baseline/deviation register](references/implementation-baseline-and-deviations.md)
and applicable [assignment sections](references/requirements.md) before code/model
changes or checks. The current implementation is the user-selected model reference.
State the selected backend/build, applicable DEV/GAP IDs, and whether the task
preserves the baseline or corrects a named difference. If no deviation is affected,
state that and name the contract under check.

For preservation work, use baseline regression criteria and report any separate
Version 5 comparison as a known mismatch. For requested corrections, define the
before/after behavior, affected interfaces, regeneration/data consequences, and
acceptance evidence. A mismatch alone does not authorize remediation. Update the
register only after verifying the scoped change; retain old versions and results.
Open research capabilities may be added within requested scope and are not frozen
limitations. Planning is not an extra approval gate for already authorized work.

Use a living execution plan for model/interface changes, numerical experiments,
toolchain changes, and work spanning sessions. Small local corrections need only
an appropriately scoped verification note.

Store unfinished plans under `docs/exec-plans/active/` and finished plans under
`docs/exec-plans/completed/`. Maintain `docs/exec-plans/index.md` and record
remaining work in `docs/exec-plans/tech-debt-tracker.md`. Each plan must explain purpose,
current context and paths, intended observable behavior, ordered milestones,
exact commands or tool discovery steps, acceptance criteria, recovery, and risks.
State allowed changes, exclusions, dependencies, and unresolved assumptions.
After compaction or resumption, re-read this file and the active plan, then verify
live state before executing the next step.
It must include Progress, Discoveries, Decisions, and Outcomes sections. Date
evidence and distinguish reported, inspected, tested, blocked, and proposed facts.
Never mark a milestone complete on the basis of generated files alone.

Write enough detail that a new chat can resume from the files without chat memory.
After each milestone record what ran, the result location, remaining uncertainty,
and the next executable action. Keep acceptance thresholds tied to requirements;
do not invent numerical tolerances or declare them met without measurement.

On completion, retain the plan and evidence links, record remaining debt, and
update the context index. Do not silently convert historical evidence into a
claim about the current model or installed toolchain.

## Latest verified reproducibility refactor

The completed dated record is [refactor/refactor_2026-12-06.md](../refactor/refactor_2026-12-06.md).
Read its preservation, progress and validation evidence when resuming. Plans that
change code, analysis or paths must check requirements.md, the baseline/deviation
register, MATLAB coding standards and REPRODUCING_RESULTS.md. Preserve the current
model baseline; data stays under the central resolver in S3a-S8b run bundles.
VEOS multi-record/sample stages are the maintained S3b path. Never overwrite old
raw/reference/label output. Describe missing capabilities honestly and keep the
next runnable step, checks, limitations and source/build identity in the plan.

## Superseding user direction: recording names (2026-12-06)
Derived output uses recording names/numbers, not UUIDs, timestamps or numbered
versions. Repeating the same analysis replaces its previous derived output.
Raw input recordings remain untouched. This supersedes earlier instructions
requiring unique/immutable derived run folders. Multi-record batches list their
input files in the manifest and use first/last recording names plus count.

Current output contract: recording-based names; repeated derived analyses overwrite their own outputs. Raw inputs and other recording/analysis folders are preserved. Historical evidence may describe the superseded versioned policy.

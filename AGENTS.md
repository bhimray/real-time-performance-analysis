# Project Dspace agent instructions

## Purpose and scope

Work systematically: understand the objective, select context, plan, execute within
scope, verify, and retain evidence. This file is the operating map; domain detail
belongs in the referenced technical documents. User and higher-priority instructions
govern conflicts. Read applicable target-project and directory instructions before
editing. Resolve consequential conflicts explicitly.

## Assignment specification and working model reference

Read both [requirements.md](docs/references/requirements.md) and the
[current implementation baseline and deviations](docs/references/implementation-baseline-and-deviations.md)
before relevant planning, code/model changes, or checks. The
[Version 5 PDF](docs/Bimlendra_assignment_v5.pdf) governs the assignment specification.
The user's 2026-12-06 decision is to continue with the current implementation as
the working model reference until a future requested change corrects a difference.

Preserve documented baseline behavior during ordinary work. A mismatch with the
PDF alone does not authorize a migration. Plans must identify applicable DEV/GAP
IDs and state whether the task preserves the baseline or explicitly changes it.
Check regressions against the selected current model/build; report assignment
conformance separately. Open capabilities are not behaviors to freeze. Do not
silently change dimensions, units, horizon, constraints, geometry, penalties,
timeline, initialization, scenario identity, or failure policy to align with V5.

When a requested correction changes the reference, update the affected row with
date, scope, checks, evidence, and the new baseline identity where necessary.
Preserve historical data and unrelated user work. Follow the coding standards,
project scope limits, provisional labels, data-integrity rules, and operational
permissions throughout. Retaining deviations is not V5 compliance or validation.
Record later explicit user/PI clarifications with date and scope. Identify the
relevant assignment sections and research block without automatically expanding
the task to implement them. No source grants deployment or messaging access.

## Project identity and startup

This repository is the active MATLAB source project and owns these instructions:
`C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance`.
Paths below described as project paths are relative to that root.

1. Read [the context index](docs/README.md) and the active task's
   saved plan. Consult [the design](docs/design-docs/agent-engineering.md) when defining
   or changing the workflow. Do not reload all documents before every tool call.
2. Before implementation, read the project's `docs/FOLDER_GUIDE.md`, applicable
   instructions, relevant source, and technical contracts for the task.
3. Before MATLAB authoring or review, read the project's
   `docs/references/matlab-coding-standards.md`. Reference that file rather than duplicate it.
4. Establish the current project, model, backend, baseline, and relevant working
   changes. Historical paths and chat memory do not establish current state.

Do not treat `tmp/`, staged folders, archives, or `README.corrected.md` in this
former coordination workspace as authoritative implementation. Compare staged material with current
source before reuse. Respect the current chat's filesystem permissions. These documents do not grant
write access; attach this repository to the chat for project work or obtain the
required approval for writes outside its writable roots.

## Plan before changes

Every task starts with a concise objective, scope, and intended check. Read-only
discovery may precede planning to establish the facts. Before changing files,
models, settings, or experiment state, define:

- Observable outcome and relevant requirements.
- Allowed changes, preserved boundaries, and explicit exclusions.
- Required context, dependencies, unknowns, and baseline.
- Ordered steps, acceptance criteria, and proportionate recovery.

For a small local task, state a brief plan in chat. For model/interface changes,
experiments, toolchain changes, significant refactors, or multi-session work,
create or update a saved execution plan following [PLANS.md](docs/PLANS.md).
An inspection task may finish with findings; it need not invent changes.

Planning is not an automatic approval gate. Continue authorized work through its
checks. Ask only for information or authorization actually required, and continue
independent work while it is pending. Revise the plan when evidence changes its
assumptions or scope, before taking dependent actions.

## Select context and tools

Search available tools by relevant name/description before loading full schemas
or calling MCP. Inspect actual argument schemas; reuse discovered schemas within
the task unless the tools change. Load only tools needed for the next step.
A server advertising a tool does not establish that its execution succeeds.

| Task | Select relevant project context |
| --- | --- |
| Controller/numerics | CONTROLLER, CONTROLLER_PREPARATION, equations, configuration, solver options, initialization, tests |
| Model integration | ARCHITECTURE, INTERFACES, SIMULINK_GUIDE, LOGGING_CONNECTIONS, selected subsystem and parameter resolution |
| Simulation/logging | SIMULINK_RUN_PIPELINE, RUN_RECORDS, RUN_DIRECTORIES, scenario protocol, signal contract, existing runner |
| Replay | Recording identity, pre-solve inputs, initialization and retained solver memory, build identity, replay protocol |
| Target/timing | BUILD_TARGETS, applicable platform workflow, clocks, task mapping, profiler semantics |

Start from docs/README.md and its category indexes. Architecture lives at root
ARCHITECTURE.md; other technical names refer to docs/ files. Confirm relevance.
Read selected subsystems, named channels, and bounded log excerpts. Keep large
MAT files, full exports, logs, unrelated tools, and archives out of the prompt.

## Write, select, compress, and isolate

- Write durable decisions, uncertainties, requirements, and evidence paths into
  the active plan and existing technical documents.
- Select task-relevant source and schemas rather than the full project history.
- Compress outputs into findings with dates, scope, and raw evidence links.
  Preserve failures, numerical conditions, and qualifications.
- Isolate experiments by backend, configuration, build, and immutable run directory.

Delegate only when explicitly requested by the user or applicable instructions.
When authorized, assign bounded ownership, relevant context, permitted actions,
and expected evidence. Use per-agent tool restrictions only when the runtime
supports them; a tool-use instruction is not an enforced sandbox. Independent
agent compaction still needs a durable handoff. Files and MATLAB sessions may be
shared: avoid overlapping mutations and keep native solver execution serial until
parallel safety is established. Do not spawn agents just to apply this pattern.

## MATLAB and Simulink constraints

Use MATLAB and Simulink Agentic Toolkits through MCP. Native MATLAB calls and
Simulink model_overview passed the recorded
[connection check](docs/generated/agent-engineering/native-mcp-verification.json).
Recheck after session/setup changes or failures as needed. Use MATLAB tools for
code/numerics and toolkit model tools for model work. Preserve tool errors and
record the reason and limitations of any explicit fallback. Do not repeatedly
edit around a connection failure.

Before model edits, inspect relevant structure, parameter ownership, rates,
dimensions, units, interfaces, and unsaved state. Preserve a recoverable baseline
and inspect the scoped difference. Never discard, save over, or revert unrelated
user work. Inspection alone does not authorize compilation or simulation.

Use explicit project paths. Never recursively add the whole repository, archives,
or generated solver directories to the MATLAB path. Never run restoredefaultpath
in the connected session. Restore working directory/path state after necessary
scoped changes. Do not assume a previous base workspace supplies valid run inputs.

Apply the MATLAB standards to new and changed code. Preserve existing public APIs
and generated/toolchain contracts; incidental renaming or project-wide formatting
is outside task scope. Record necessary compatibility exceptions and rationale.
Use Code Analyzer on changed MATLAB code where supported; resolve introduced
warnings and document remaining relevant findings. Modify generated/vendor code
only for an explicit task reason through the appropriate generation workflow.

Reuse existing configuration, dictionaries, runners, signal contracts, and tests.
Shared controller/model modules remain independent of platform-specific paths.
Raw recordings and prior run folders are immutable. Save raw results before
transformation; store derived analyses separately. Model edits belong to the
requested task. Target deployment requires a request covering that action.

## Verify and report

Choose the smallest checks covering changed behavior and applicable contracts.
Broaden when failures or new evidence justify it. Documentation changes need
reference and consistency checks; runtime changes need relevant static, component,
model, or experiment checks. Reuse existing tests.

Derive tolerances and performance thresholds from requirements or a documented
rationale before comparing outcomes. Do not tune acceptance to the observed result.
Distinguish connectivity, structural validity, simulation success, logging validity,
numerical performance, exact replay, and target real-time compliance.
Solver success does not establish collision avoidance; desktop timing does not
establish ECU deadlines. Preserve failed runs and their validation status.

Record commands/tool arguments, relevant source/model/build identity, outcome,
and evidence location. Label facts as reported, inspected, tested, proposed, or
historical. Report what changed, what was checked, and material limitations.
Creating a file is not evidence that its behavior passes.

## Resume and maintain

At milestones and before handoffs, update the saved plan's progress, discoveries,
decisions, results, unresolved questions, and exact next step. After compaction or
in a new chat, re-read this file, docs/PLANS.md, and the active plan; verify live state
before continuing. Files survive as external records only if saved and re-read.
Update the context index and conflicting current-status summaries as evidence
changes. Retain historical evidence with its date.

## Reproducible workflow and storage contract (2026-12-06)

Read [REPRODUCING_RESULTS.md](docs/REPRODUCING_RESULTS.md) and the
[dated refactor record](refactor/refactor_2026-12-06.md) before changing runners,
paths, offline analysis, or result storage. These standing user decisions persist:

- All scientific data/results use `ecu.io.dataRoot`, default `data/`, with optional
  one-root `data_root` in the existing local profile. Categorize new runs by
  S3a/S3b/S4/S5/S6/S7/S8a/S8b, experiment and unique run ID. Shared inputs live under
  shared; historical files remain under legacy. Do not invent another output root.
- Allocate new runs with `ecu.io.runDirectory`; never overwrite raw recordings,
  saved references/labels, or prior runs. Legacy compatibility junctions are for
  old saved paths and read-only reproduction, never new output defaults.
- Retain VEOS-named multi-record/sample stages as the S3b reference workflow.
  Public orchestration takes explicit inputs, shares one study directory, and
  flows prepare -> replay -> reference -> compare -> labels -> plots/report.
  Keep numerical/reference/label semantics separate from orchestration cleanup.
- `startup_project` discovers current/future maintained subfolders, excluding
  data/generated/archive/vendor trees. Never use genpath on the whole checkout.
- Preserve uncommitted/untracked work before cleanup. Remove duplicate code only
  after replacement checks, recoverable preservation and reference searches.
- All blocks must be discoverable, but an unimplemented block must say so. Saved
  figures/labels and native smoke tests do not establish assignment completion.
- Use bounded searches, compact evidence and targeted checks to control token and
  compute cost. Re-read durable plan progress rather than replaying the full chat.

The absolute project location above identifies this machine's source checkout.
For a cloned checkout, compute paths using ecu.project.root and ecu.io.dataRoot;
do not hard-code the original Windows location into runnable code. Previously
tracked baseline fixtures and comparison evidence are tracked at their physical
data paths; all additional large run data remains excluded from ordinary Git.

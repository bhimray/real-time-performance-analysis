# Adopt the MATLAB/Simulink engineering harness

Implementation policy update, 2026-12-06: all remaining adoption work must preserve the [user-selected current model](../../references/implementation-baseline-and-deviations.md) unless a requested task changes it. This plan does not authorize a Version 5 formulation migration.

## Purpose and context

Enable future changes to the vehicle NMPC project through verified toolkit tools,
focused context, and reproducible evidence. The coordination workspace is
`C:/Users/rayyu/OneDrive/Documents/ChatGPT/Project Dspace`; the active MATLAB
project is `C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance`.
Open its `ECU_RealTime_Control_Performance.prj` for MATLAB work. This plan creates
the working design first; connection setup and runtime validation follow as
separate implementation milestones. No controller/model behavior changed here.

## Progress

- [x] 2026-12-06: Read the four requested references and inspect project entry docs.
- [x] 2026-12-06: Establish design, short working instructions, and plan conventions.
- [x] Verify toolkit versions, MCP configuration, and shared MATLAB session. Native MATLAB call and Simulink model_overview now pass; see ../../generated/agent-engineering/native-mcp-verification.json. Earlier failed checks remain historical evidence.
- [ ] Inventory current model, source, contracts, runners, and baseline evidence.
- [ ] Integrate instructions into the active project and reconcile stale status.
- [ ] Implement lightweight context checks and environment reporting.
- [ ] Complete one traceable model inspection and short simulation smoke check.

## Milestone 1: Verify the tool connection

Discover MATLAB/Simulink tools exposed to the chat. If absent, inspect only relevant
MCP configuration entries without printing credentials. Locate the installed
toolkits and read their setup instructions. Record versions and supported release.
The article uses `satk_initialize` to share a session; verify the installed
instructions and function resolution before invoking it. Do not assume this name
or an MCP configuration from a different installation.

Acceptance is a successful read-only MATLAB call identifying the release and
project plus a read-only Simulink overview of a selected existing model through
the advertised tool. Save a sanitized report with actual tool names and errors.
If transport/session sharing is unavailable, record the precise missing step;
filesystem discovery alone does not pass this milestone.

## Milestone 2: Establish the baseline

Read active project instructions and FOLDER_GUIDE, ARCHITECTURE, INTERFACES,
SIMULINK_RUN_PIPELINE, RUN_RECORDS, and relevant platform docs. Inspect current
source and test entry points. Enumerate models and references through toolkit
tools, resolve parameters, and identify current logging contract and backend.
Compare dated validation reports to source/build identities. Preserve historical
results and replace contradictory current-status summaries with evidence-backed
facts when implementing in the active repository.

Acceptance is a compact inventory linking each component to source/model,
configuration authority, tests, and current verification status. Unknown mappings
and versions remain explicit; no controller tuning is required.

## Milestone 3: Install the project workflow

Merge the short instruction map and plan conventions into the active project,
preserving any existing local instructions. Link existing technical documentation
and keep one current status index. Add a read-only environment report and a
documentation check for link targets and required plan/evidence fields. Select
the implementation language after inspecting project tooling; do not create a
new framework solely for these checks.

Acceptance is a passing documentation check and an environment report that
identifies missing prerequisites without claiming a successful simulation.
The active project lies outside this chat's writable roots; obtain the required
filesystem approval when that concrete write is reached, or use a chat attached
to that project. Do not silently edit outside the permitted workspace.

## Milestone 4: Demonstrate the feedback loop

Choose one existing desktop model and deterministic scenario from the inventory.
Use the current runner, explicit initial conditions and short duration, preserving
the existing raw-first storage and logging validation. Inspect the model before
execution. Record requested settings and resolved build/solver identities. Run
the relevant existing tests and report outcome separately from logging validity.
Any numerical thresholds must come from the applicable project protocol.

Acceptance is an immutable run with manifest, raw data, contract validation,
test report, and one reproducible offline inspection. A fresh chat must be able
to follow the saved commands/tool arguments and find that evidence. Desktop
success establishes only the desktop milestone; VEOS/SCALEXIO remain separate.

## Recovery

Keep a baseline model/source snapshot or clean version-control diff before edits.
Never overwrite run directories. On tool, compile, extraction, or validation
failure preserve the error and completed outputs, restore only this task's edits
if needed, and record an exact retry step. Do not start hardware deployment as a
recovery strategy. Keep native solver execution serial.

## Discoveries

2026-12-06 follow-up: native mcp__matlab tools now connect to R2026a Update 5.
model_overview and satk_doctor resolve in the installed Simulink Agentic Toolkit.
model_overview succeeded for nmpc_controller, identifying controller preparation,
acados S-function, output routing, and warm-start structure. Model remains dirty
and stopped, with configured fixed step 0.05. No model edits or simulation ran.

2026-12-06 connection check: direct stdio MCP reached the existing R2026a Update 5
session outside the sandbox. Current model nmpc_controller has unsaved changes.
model_overview is advertised but its MATLAB function is unresolved; live add-on
visibility differs from installer state. Codex has no native MATLAB MCP entry.
Full evidence: `../../generated/agent-engineering/2026-12-06-connection.md`.

2026-12-06: MATLAB R2026a executable was found on PATH. Tool inventory exposed no
MATLAB/Simulink MCP operations. Installation is user-reported; connectivity is
unverified. The active project exists and already contains architecture and tests.
Its status document mixes earlier ownership rules and milestones with later
appendices; current source and dated evidence must resolve that history.

## Decisions

2026-12-06: Reuse current project architecture, contracts, and run storage. Apply
context strategies without adding LangGraph. Prefer toolkit model operations
after verifying connectivity. Save the design in the writable coordination
workspace now; migration and runtime checks remain visible future milestones.

## Outcomes

Initial design delivered with durable entry instructions and adoption sequence.
No MATLAB runtime tests, MCP smoke calls, model edits, or deployment performed.
Connection verification now passes through native MATLAB and Simulink MCP tools.
Next executable action: inventory current model interfaces and logging contracts
against project documentation before selecting a baseline simulation.

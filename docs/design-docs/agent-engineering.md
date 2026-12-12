# Harness and context engineering for Project Dspace

Date: 2026-12-06. Status: design adopted; native MATLAB/Simulink MCP inspection verified.

## Purpose

Make changes to the real-time vehicle NMPC project repeatable, inspectable, and
resumable. The engineering harness is the whole loop around an agent: task
specification, context selection, tool access, execution, checks, evidence, and
recovery. A Simulink test harness is a model used to exercise a component; it is
one part of that larger engineering harness.

The research objective is to measure how computation choices affect control
performance and ECU timing. Desktop simulation, VEOS, SCALEXIO, and offline
replay must remain distinguishable experiment backends.

## Current documentation location

As of 2026-12-06, root AGENTS.md and ARCHITECTURE.md, docs/PLANS.md, and the indexed docs categories live in
the active MATLAB project. The former coordination workspace retains a routing
instruction only. The starting-point observations below are historical.

## Observed starting point

The workspace README points to the active ECU_RealTime_Control_Performance
project on the Desktop. Its folder guide, architecture, status document, test
names, and model directory names were inspected. Existing documentation describes
shared `src/+ecu` modules, experiments, platform adapters, explicit paths, and
immutable run records. The local pipeline design already separates raw capture,
signal extraction, validation, manifests, and offline analysis. Reconcile that
design with active implementations before extending it.

Initial inspection found MATLAB R2026a with toolkit connectivity pending.
Subsequent native MCP verification reached R2026a Update 5 and successfully ran
model_overview on nmpc_controller; see ../generated/agent-engineering/native-mcp-verification.json.
This verifies inspection, not all product licenses or test/build capabilities.
The project's STATUS.md contains earlier
R2025b milestones and later appendices; its opening status is not a reliable
single current-state summary.

## Operating architecture

    User objective and research requirement
      -> task context and living execution plan
      -> discovered MATLAB/Simulink MCP tools
      -> existing project runners and component models
      -> scoped tests and immutable experiment evidence
      -> assessment, decision log, context refresh

Keep controller equations, scenario logic, and logging independent of target
adapters. Reuse current configuration and dictionaries as the parameter/type
authority. An agent must inspect model structure and parameter resolution before
editing; a plausible block diagram does not establish correct wiring.

Prefer the toolkit's model tools for model work. The MathWorks article describes
model_overview, model_read, model_edit, model_check, model_query_params,
model_resolve_params, and model_test. These are expected capabilities, not verified
tool identifiers or schemas for this installation. Discover and record actual
names, arguments, versions, and return formats. Use MATLAB tools for MATLAB code
and numerical analysis. If a toolkit capability fails or is absent, record the
limitation and select a documented fallback rather than silently changing methods.

## Context architecture

Use a short AGENTS.md as an index. Keep stable domain knowledge in the active
project's existing ARCHITECTURE, INTERFACES, CONTROLLER, SCENARIOS, platform,
logging, and run-record documents. Add links and missing facts rather than a
second authoritative specification.

Select context by task. Controller changes need equations, solver options,
initialization rules, and controller tests. Model integration needs model identity,
bus contracts, rates, parameter ownership, and logging connections. Replay needs
recording identity, pre-solve inputs, warm-start state, and solver build identity.
Timing work needs target, clock definition, task mapping, and profiler semantics.

Every task begins with a small context record containing objective, requirement
IDs where available, backend, source revision or hashes, model and dictionary
identity, allowed change scope, relevant document paths, baseline evidence, and
acceptance criteria. Missing requirements remain explicit questions; provisional
criteria are labeled as proposals.

Apply four context practices from the LangChain reference. Write durable decisions
and evidence into files. Select only task-relevant sources. Compress long tool
outputs into findings with raw evidence links. Isolate unrelated experiments,
backend assumptions, and generated artifacts. This does not require adopting
LangGraph or adding a second orchestration framework.

Separate current verified facts, user-reported facts, hypotheses, and historical
results. Each current fact needs a date, scope, and evidence path. At every
handoff save completed work, outstanding questions, exact next step, and failures.
Keep large MAT files, full model exports, and console logs outside the prompt;
retrieve named channels or subsystems as needed.

## Verification gates

| Gate | Evidence required |
| --- | --- |
| Environment | MATLAB release, toolkit versions, available products, resolved functions, compiler and acados/CasADi identities; MCP smoke result |
| Structure | Model/dictionary identity, referenced models, rates, dimensions, units, parameter resolution, applicable model checks |
| Component | Existing MATLAB tests and relevant model tests for changed equations, horizon preparation, allocator, or initialization |
| Closed loop | Fixed scenario/configuration, initial conditions, logging validation, tracking/constraint outcomes, solver failures, reproducibility |
| Replay | Recorded pre-solve inputs plus documented primal, dual, slack, and solver-memory policy; numerical comparison with justified tolerances |
| Platform | Correct generated build/toolchain plus separate VEOS or SCALEXIO timing and integration evidence |

Choose the smallest gate set covering the change. Simulink Test Manager is optional
until availability is verified; MATLAB test classes remain a supported alternative.
Exact replay cannot be inferred from primal trajectories alone. Solver success
does not prove collision avoidance. Desktop simulation wall time does not prove
ECU deadline compliance. Derive numerical thresholds from project requirements
and record their rationale before comparing candidates.

## Evidence and recovery

Extend the existing run manifest rather than introduce competing storage. Resolve
existing field names before adding requirement/plan identity, toolkit versions,
tool operation summaries, test outcomes, or baseline comparison references.
Record source/model/config/build hashes, scenario, initialization, timestamps,
backend, clock, validation status, and raw-data location where applicable.

Save raw results before transformation. Keep failed runs and explicit failure
status. Never overwrite a baseline or rewrite raw recordings to improve a plot.
Use a separate analysis directory for derived outputs. For model changes inspect
unsaved state, preserve a recoverable baseline, scope the edit, and review the
model comparison before accepting it. Do not revert unrelated user changes.

Serialize native solver execution until safety is established. A failed MCP
session should produce a diagnostic and resumable plan, not repeated blind model
edits. Target deployment belongs to a separately requested experiment scope.

## Mechanical checks to implement

Add a lightweight documentation check for broken internal links, missing plan
sections, and missing evidence for claims marked verified. Add a read-only
environment report and a scoped model inventory. Reuse existing test entry
points and signal-contract validation. Introduce a single experiment smoke
entry point only after inspecting current runners; avoid duplicate runner APIs.

Context health is measured by whether a fresh chat can identify the correct
project/model, execute a documented smoke check, locate its evidence, and resume
the active plan without relying on earlier conversation.

## References and application

[OpenAI harness engineering](https://openai.com/index/harness-engineering/)
motivates a compact instruction map, repository knowledge, and executable checks.
[LangChain context engineering](https://github.com/langchain-ai/context_engineering)
supplies write/select/compress/isolate strategies; no framework dependency is needed.
[OpenAI execution plans](https://developers.openai.com/cookbook/articles/codex_exec_plans)
supplies durable plans with progress, decisions, and observable acceptance. The
recipe is archived; its planning pattern is used without adopting old model advice.
[MathWorks toolkit article](https://blogs.mathworks.com/simulink/2026/04/17/simulink-agentic-toolkit/)
supplies the model tool and specification/test workflow. Installed capabilities
must be checked against their own current documentation before use.

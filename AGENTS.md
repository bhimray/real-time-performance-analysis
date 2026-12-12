# Project Dspace agent instructions

This file is a task map. Keep detailed rules in the linked documents rather than
appending task history or coding examples here. User and higher-priority
instructions govern conflicts. Read applicable directory instructions.

## Start and work within scope

- Read [the documentation index](docs/README.md), [folder guide](docs/FOLDER_GUIDE.md)
  and the active task plan; select only context needed for this task.
- Follow the [agent working policy](docs/policies/AGENT_WORKFLOW.md) for planning,
  API verification, model safety, scoped checks, retries and token discipline.
  Read applicable sections once and reuse them during the task.
- State a brief plan before changes. Use [PLANS.md](docs/PLANS.md) and
  [execution plans](docs/exec-plans/index.md) for substantial or multi-session work.
  Keep decisions, evidence and the next step in the active plan.
- Stay within the request; preserve unrelated work and leave working,
  guideline-compliant code alone. Stop immediately when asked.
- Verify tool schemas and installed-version APIs before use; prefer verified
  MATLAB/Simulink Agentic Toolkit MCP tools. Before code analysis, changes or
  updates, verify the required MCP connection with a minimal read-only call.
  Reuse a successful check within the same unchanged session; recheck after a
  disconnect/session change. If unavailable, stop dependent work and report it;
  use a fallback only with explicit user authorization. See the working policy.
- Check only changed code and affected dependencies/callers. Keep tool output short.
  Do not repeat passed checks without relevant changes/new evidence or a request.
  Do not reproduce results or generate recording MAT files/plots without an explicit
  request. After two failed attempts, stop that approach; use a verified alternative
  or report the blocker. See the working policy for details.

## Select task references

| Task | Read the relevant guides |
| --- | --- |
| Code/model changes or requirement checks | [Assignment requirements](docs/references/requirements.md) **and** [current baseline/deviations](docs/references/implementation-baseline-and-deviations.md); preserve the selected baseline unless a correction is requested |
| MATLAB authoring/review | [Coding standards, including spacing](docs/references/matlab-coding-standards.md), [project coding policy](docs/policies/CODING_STYLE.md) |
| Controller/numerics | [Controller](docs/controller/CONTROLLER.md), [preparation](docs/controller/CONTROLLER_PREPARATION.md), relevant configuration/equations/tests |
| Models/interfaces | [Architecture](ARCHITECTURE.md), [interfaces](docs/controller/INTERFACES.md), [Simulink guide](docs/simulation/SIMULINK_GUIDE.md) |
| Simulation/logging | [Run pipeline](docs/simulation/SIMULINK_RUN_PIPELINE.md), [logging connections](docs/data-and-analysis/LOGGING_CONNECTIONS.md), [scenarios](docs/scenarios/SCENARIOS.md) |
| S3b/offline analysis/replay/plots | [Reproduction and storage](docs/data-and-analysis/REPRODUCING_RESULTS.md), [run records](docs/data-and-analysis/RUN_RECORDS.md), [temporary activity-data decision](docs/data-and-analysis/S3B_ACTIVITY_DATA_POLICY.md), relevant recording/build and signal contracts |
| Data paths/output naming | [Storage policy](docs/policies/AGENT_WORKFLOW.md#storage-and-s3b-boundaries), [run directories](docs/data-and-analysis/RUN_DIRECTORIES.md) |
| Builds/platform timing | [Build targets](docs/build-and-platforms/BUILD_TARGETS.md), applicable [platform guide](docs/build-and-platforms/README.md) |
| Agent workflow/context design | [Working policy](docs/policies/AGENT_WORKFLOW.md), [harness design](docs/design-docs/agent-engineering.md) |

## Essential project boundaries

- This checkout is the source of truth; coordination tmp/, staged copies and
  README.corrected.md are not. Use portable project paths and maintained startup
  discovery; never recursively add the whole checkout or reset the MATLAB path.
- Keep S3b calculations unchanged unless explicitly requested. Store scientific
  data under the single ecu.io.dataRoot, organized by assignment block/recording.
  Recording-based derived outputs overwrite their own prior outputs; raw inputs
  and unrelated recording/analysis outputs remain protected.
- Preserve unsaved models and unrelated user changes. Inspection does not authorize
  simulation or deployment. Delegate only when explicitly requested; keep native
  solver work serial until parallel safety is proven.
- Report scoped changes, checks and limitations. Simulation, logging, numerical
  performance and target real-time compliance require separate evidence.

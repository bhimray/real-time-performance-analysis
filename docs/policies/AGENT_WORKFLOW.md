# Agent working policy

Standing user directions consolidated on 2026-12-06. This policy is linked from
[AGENTS.md](../../AGENTS.md); read relevant sections once per task and reuse them.
The current rules below supersede conflicting historical plans and design notes.

## Planning and baseline

Start with an objective, allowed scope, preserved boundaries, relevant requirements,
ordered steps and the smallest useful check. Read-only discovery may establish facts.
A brief chat plan suffices for small changes; follow [PLANS.md](../PLANS.md) for
model/interface changes, experiments, toolchain changes, substantial refactors or
multi-session work. Planning does not create an extra approval gate. Continue
already authorized work; ask only for information or permission actually required.

Read both the [assignment](../references/requirements.md) and
[retained baseline/deviations](../references/implementation-baseline-and-deviations.md)
for affected code/model work. The Version 5 PDF governs assignment requirements;
the current implementation remains the selected working reference until a requested
correction. Identify applicable DEV/GAP IDs and whether the task preserves or changes
the baseline. A mismatch alone does not authorize changes to dimensions, units,
horizon, constraints, geometry, penalties, initialization, timeline or failure policy.
Report baseline regression separately from assignment conformance. Update affected
baseline rows after verified corrections, including date, scope and evidence.

## Source, tools and model safety

The active source is this checkout, not coordination-workspace tmp/, staged copies,
archives or README.corrected.md. Compare staged material before reuse. Resolve
portable paths through ecu.project.root; respect filesystem permissions.

Discover relevant MCP tools by name/description and inspect actual schemas before
calling them. Prefer MATLAB and Simulink Agentic Toolkits for their corresponding
work. Installed or advertised tools do not prove connectivity; historical connection
evidence does not prove the current session works. Record failures and the reason
and limitations of any verified fallback; do not repeatedly edit around a connection
failure. Verify installed-version APIs before mutations or expensive calls.

Before MATLAB/Simulink code analysis, changes or updates, establish current-session
connectivity using a minimal read-only call through the required MCP server. Tool
listing alone is insufficient. Reuse successful connectivity evidence within an
unchanged session; recheck after disconnects, session/setup changes or tool failures.
For model work, verify the needed Simulink toolkit capability read-only as well.
If the check fails, stop dependent analysis/edits, report the concise connection
error and wait for reconnection or explicit user authorization for a fallback.
Do not silently switch to shell MATLAB batches or edit around the failed connection;
follow the retry limits below. Reading instructions and making documentation-only
updates do not require starting MATLAB or connecting to a model.

Before model edits, inspect relevant structure, parameter ownership, rates,
dimensions, units, interfaces and unsaved state. Preserve a recoverable baseline and
review the scoped diff. Never discard, save over or revert unrelated user work.
Inspection alone does not authorize compilation or simulation. Target deployment
and messaging require an explicit request covering those actions.

Keep MATLAB paths explicit. Never recursively add the whole checkout, data,
archives, vendor trees or generated solver directories; never run restoredefaultpath
in the connected session. Restore scoped path/directory changes. Do not assume base
workspace variables are valid inputs. startup_project discovers maintained folders;
a new maintained top-level root requires an explicit setupPaths update.

Reuse existing configuration, dictionaries, runners, signal contracts and tests.
Keep shared controller/model modules independent of platform-specific paths.
Preserve public APIs, generated/toolchain contracts and unrelated changes; document
necessary compatibility exceptions. Edit generated/vendor code only through the
appropriate workflow when explicitly in scope. Follow the
[MATLAB standards](../references/matlab-coding-standards.md), including diagnostic
block spacing, within changed code rather than launching unrelated formatting.

Delegate only when explicitly requested by the user or applicable instructions.
When authorized, give bounded ownership and evidence requirements; do not assume
per-agent tool restrictions are supported or that shared sessions/files are isolated.
Keep native solver work serial until parallel safety is demonstrated.

## Storage and S3b boundaries

Use ecu.io.dataRoot (default data/, optional existing local-profile data_root) as
the single scientific-data root. Organize by S3a/S3b/S4/S5/S6/S7/S8a/S8b, experiment
and recording; shared inputs belong under shared, historical inputs under legacy.
Use ecu.io.runDirectory and the existing output contract, not a second storage API.
Derived output names use recording names/numbers, never UUIDs, timestamps or
numbered versions. Rerunning the same recording/analysis overwrites its own derived
outputs. Preserve raw inputs and unrelated recording/analysis outputs. Batch names
use first/last recording plus count; manifests identify all inputs. Guard collisions.
This supersedes historical instructions for immutable, uniquely named derived runs.
Do not recreate the removed results/ compatibility junction or use aliases as new
output roots. See [reproduction/storage](../data-and-analysis/REPRODUCING_RESULTS.md)
and the [refactor record](../../refactor/refactor_2026-12-06.md).

Retain VEOS-named multi-record/sample stages as the S3b reference workflow:
prepare -> replay -> reference -> compare -> labels -> plots/report. Preserve
numerical, reference-selection and label semantics during orchestration cleanup.
Do not silently change S3b calculations. Unimplemented assignment blocks must say
so; saved figures/labels or smoke tests alone do not establish completion.
Preserve uncommitted/untracked code before cleanup; remove duplicates only after
reference searches, replacement checks and recoverable preservation.

## Scope, API verification and token discipline — user direction 2026-12-06

These rules govern future work and supersede broader interpretations of earlier
maintenance instructions. They do not authorize new work or background retries.

- Stay within the requested scope. State the intended change and smallest useful
  check before acting. Do not turn missing-file cleanup into search-path pruning,
  dependency reconfiguration, broad refactoring, or environment repair. Record
  unrelated findings briefly; do not act on them without a request covering them.
- A missing project file is not needed unless the user or an explicit project
  requirement says otherwise. Remove its stale registration, not other existing
  files. Do not recreate or restore it speculatively. Keep valid existing paths
  and dependencies unchanged unless the requested task specifically covers them.
- Verify the exact API and supported arguments/properties for the installed
  version before mutation or an expensive call. Use tool schemas, local help or
  official documentation. Never guess property names or launch a costly batch
  to discover an API. Prefer verified bulk APIs for large metadata operations.
- Keep output short at the source. Ask tools for counts, summaries, changed paths
  and relevant error lines. Default shell output budget: about 1,000 tokens;
  default log tail: at most 20 lines. Save full logs outside the prompt and read
  a bounded excerpt only when it answers a concrete question. Never dump whole
  Git status, project metadata trees, all paths, large tables or recording arrays.
- On a failure, capture one concise cause, inspect the relevant API/state, and
  retry only when new evidence supports a specific correction. Do not repeat an
  unchanged failing approach. After two failed attempts at the same approach,
  stop that approach; use one verified alternative or report the blocker. Do not
  cycle through speculative batches, connection retries or progressively broader
  repairs. A long-running operation alone is not a reason to restart it.
- Reuse passed-check evidence for unchanged behavior. Repeat a check only after
  a relevant code/state change, a new failure, or an explicit user request; state
  that reason. Do not rerun full suites when a targeted check covers the change.
- Default maintenance validation is static analysis and small synthetic tests.
  Do not reproduce recording results, regenerate MAT files, labels or plots, or
  run native solver campaigns unless the user explicitly requests that work.
  Synthetic tests may use temporary text/JSON fixtures and must clean up their
  own fixtures. If real-data reproduction is necessary to resolve a demonstrated
  regression, explain why and obtain authorization before running it.
- Leave working, guideline-compliant code unchanged. Fix demonstrated defects or
  specific standards violations; do not introduce cosmetic churn or rewrite
  numerical code to satisfy unrelated cleanup goals.
- Give updates on meaningful findings, blockers or completed milestones. Avoid
  repetitive narration. For long operations, follow required progress cadence
  with a brief factual status; do not repeatedly re-read logs or reconsider the
  same hypotheses without new evidence.
- Honor stop immediately: cancel only this task's active operations, launch no
  follow-up checks or repairs, and report the unfinished step. Resume only on a
  subsequent user instruction authorizing the relevant work.

## Change-scoped checks — user direction 2026-12-06

Only inspect, check and test the changed code and its affected dependencies or
callers. Reading applicable AGENTS.md instructions does not require running every
check mentioned in them. Reuse those instructions during the task; do not reload
all documentation before each action.


## Verification evidence and project registrations

Use Code Analyzer for changed MATLAB code where supported; fix introduced warnings
and report relevant remaining ones. Prefer existing synthetic contract tests such
as testOutputContract for output/interface changes. A plot-only edit covers the
plot code, its callers and signal/unit contracts; it does not require unrelated
controller regression or simulation. Documentation edits need scoped reference and
consistency checks only.

Derive numerical tolerances from requirements or a documented rationale before
comparison. Distinguish connectivity, structure, simulation success, valid logging,
numerical performance, exact replay and target real-time compliance. Solver success
does not establish collision avoidance; desktop timing does not establish ECU
deadlines. Preserve failed-run status and never improve evidence by rewriting raw
recordings. Report what changed, what was checked and material limits.

For requested missing-file cleanup, remove stale registrations rather than restore
missing files unless explicitly required. After moving/deleting maintained files,
use the verified native ecu.project.reconcileFiles API and check missing entries
within that task; do not guess hashed project XML or prune valid search paths.

## Durable context and handoff

Use the active plan for progress, decisions, uncertainties, dated evidence paths,
failures and the exact next runnable step. Keep large arrays, model exports and
full logs outside the prompt. Label inspected, tested, proposed and historical
claims accurately. After compaction or resumption, read AGENTS.md, planning rules
and the active plan, then verify relevant live state. Do not reload every guide or
rerun checks merely because a task resumed. Keep current indexes consistent with
changes while retaining dated historical evidence. See the
[harness design](../design-docs/agent-engineering.md) for design rationale.


## Data folder README maps

Every new or changed data folder must have a concise README.md. Maintain parent-to-child navigation links and a small tree (group repetitive sample/file patterns). State origin, input dependencies, producer script/function with repository-relative and GitHub links, output variables/formats, how to read/use the data, and reproducible commands or runner options. Distinguish raw acquisitions from derived outputs; name required configuration/build identity, overwrite behavior and known missing evidence. Never invent provenance or completion claims. Keep detailed variable schemas in linked guides rather than duplicating them at every level. When implementing a new data-producing workflow, create/update its folder README and parent map; do not start a global documentation refresh or regenerate results.

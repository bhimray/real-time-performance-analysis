# MATLAB and Simulink MCP connection check

## Installed setup and configuration

Installer state reports MATK-2026.12.a, SATK-2026.12.a, and MATLAB MCP server
v0.16.2 under `%APPDATA%/MathWorks/Agentic Toolkits/v1`. The executable independently
reports v0.16.2. Installer registrations include GitHub Copilot CLI, but no Codex
MATLAB registration. The inspected Codex config has no `[mcp_servers.matlab]` entry.
No global configuration was changed.

## MATLAB connection

A direct stdio MCP client initialized the installed server with both extension
files and `--matlab-session-mode=existing`. Tool discovery succeeded. The initial
sandboxed MATLAB call failed to attach; an approved outside-sandbox retry succeeded.
No new MATLAB session was launched. `evaluate_matlab_code` returned R2026a Update 5
and the expected active project working directory. MATLAB MCP Server Toolbox
0.5.0 is enabled in the running session.

## Simulink toolkit connection

The server advertises model_overview with the expected schema, but calling it
returns `Unrecognized function or variable 'model_overview'`. Function resolution
also finds no satk_doctor. The running session's installedAddons table lists neither
Simulink Agentic Toolkit nor MATLAB Agentic Toolkit Core Tools, although installer
state and files on disk report their installation. This is an installation/session
visibility discrepancy; a restart or installer repair has not been attempted.
End-to-end Simulink toolkit connectivity therefore fails this check.

## Current model inspection

Following the toolkit failure, a documented read-only MATLAB fallback inspected
the in-memory model, without saving, loading another model, or simulating.

- Model: nmpc_controller.
- File: active project `models/harnesses/nmpc_controller.slx`.
- Dirty: on (existing unsaved changes; no baseline dirty-state change claimed).
- Simulation: stopped.
- Solver: fixed-step, configured step 0.05 seconds.
- Root: two In Bus Element blocks, controller_subsys, two Out Bus Element blocks.
- Subsystems inside controller_subsys: acados_solver, assemble_problem,
  horizon_prep, input_prep, output_routing, warm_start.

This is structural inspection only; no compilation or behavioral validation ran.
Raw MCP requests/responses are in `mcp-probe.json`; the reproducible client is
`../mcp_probe.py`. The server bridge was terminated after inspection; MATLAB was
left running. Preserve unsaved model changes before restarting MATLAB.

## Next action

Preserve the user's unsaved model work, reconcile installed add-ons with the live
session using the installed toolkit's setup guidance, and retry model_overview.
Register the existing server and both extension files for Codex with WINDIR
forwarding and an appropriate tool timeout when configuring native integration.
These repairs were not part of this read-only verification.

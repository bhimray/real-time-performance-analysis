# Generated evidence

- [Model schema](model-schema.md): bounded observations and remaining gaps.
- [Native MCP verification](agent-engineering/native-mcp-verification.json).
- [Earlier connection report](agent-engineering/2026-12-06-connection.md).
- [Earlier raw probe](agent-engineering/mcp-probe.json).
- [Existing validation reports](../validation/).

Do not manually improve raw tool output or treat old reports as fresh verification.
The [MCP probe](../../scripts/validation/mcp_probe.py) is an optional existing-session
diagnostic; prefer native MCP tools. It overwrites its named probe files if rerun,
so preserve historical outputs before a new diagnostic run.

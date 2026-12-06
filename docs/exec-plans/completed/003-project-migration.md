# Move agent engineering into the active project

## Purpose and scope

Make the active MATLAB repository own AGENTS.md, PLANS.md, and the complete
docs/agent-engineering tree, including plans, evidence, and the MCP probe.
Leave a small routing instruction in the old coordination workspace. Preserve
the project's existing .agents/matlab-coding-standards.md and all model/source data.

## Steps and acceptance

Inspect source and destination for collisions. Move only the named instruction
files and documentation tree after checking resolved paths. Verify moved-file
hashes before adapting location-dependent current instructions and the index.
Retain historical evidence as written. Check Markdown links and standards path.
Confirm through read-only MATLAB MCP that project-relative files are readable.
No model changes, project-path changes, or simulations are needed. Filesystem
write permission remains controlled by the chat's attached roots and approval;
moving documents does not itself expand those permissions.

## Progress

- [x] Inspect source files and destination; no destination collisions found.
- [x] Move and verify files; adapt current entry instructions and index.
- [x] Validate links and MATLAB readability; record completion.

## Discoveries

The active project has .agents/matlab-coding-standards.md, but no root AGENTS.md,
PLANS.md, or docs/agent-engineering tree. It is outside this chat's writable roots.

## Decisions

Use the active repository as the single authority. Keep only a routing AGENTS.md
in the old workspace. Preserve old evidence and completed-plan history; add a
dated migration record rather than rewrite historical results.

## Recovery and outcomes

Reject collisions before moving. Compare SHA256 identities before modifying
location-specific prose. If adaptation fails, the moved files remain recoverable
at their known destinations; do not overwrite user files or delete model data.
Completed 2026-12-06: moved 12 files and verified SHA256 identities before adapting current location prose. Markdown links and coding standards path passed. Native MATLAB MCP confirmed the project working directory and successfully read the root AGENTS.md; isfile returned true for AGENTS.md, PLANS.md, the context index, and coding standards. No model or project metadata was changed. A routing AGENTS.md remains in the former workspace. Write permissions remain governed by the chat environment.

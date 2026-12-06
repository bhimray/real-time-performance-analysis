# Adopt the project documentation structure

## Purpose and scope

Use root AGENTS.md and ARCHITECTURE.md with indexed design-docs, exec-plans,
generated, product-specs, and references. Move engineering documents and plans,
preserve evidence, and update current navigation. Keep model/source and raw results
unchanged. Existing domain guides remain available, indexed rather than duplicated.

## Steps and acceptance

Inspect destination collisions, preserve changed documents in a dated backup,
move files with hash verification, rewrite relative Markdown links, add category
indexes and project-specific policies, and check all newly maintained links.
Retain redirects for moved Markdown paths. Generated schemas must state what is
observed and what is unverified. No database schema or web implementation is assumed.

## Progress

- [x] Inspect source instructions and folder structure.
- [x] Move files, update links, and create indexed policy documents.
- [x] Verify links, file identities, and layout; archive this plan on completion.

## Discoveries

The repository already has domain-specific technical guides and validation data.
MCP inspection passed; interface semantics and runtime behavior need later checks.

## Decisions

Adapt the supplied pattern to MATLAB/Simulink. Preserve stable guide paths and
historical evidence. Keep one substantive source per policy; old paths redirect.

## Recovery

Use the backup of all edited/moved originals under build/archive. Reject destination
collisions before moving. Never delete or overwrite unrelated project files.

## Outcomes

Completed 2026-12-06. Moved originals passed hash checks before link adaptation.
New and moved maintained Markdown links passed. Backups preserve original files.
Models, source, project metadata, and raw experiment results were unchanged.
Generated evidence is retained; generated model schema labels unverified fields.

The user coding standards were found under the former agent-engineering folder
and moved intact to docs/references/matlab-coding-standards.md. Current instructions
now reference that canonical path. Final link check passed for 30 Markdown files.

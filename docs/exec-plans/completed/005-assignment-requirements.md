# Transcribe the authoritative assignment requirements

## Purpose and scope

Create docs/references/requirements.md from docs/Bimlendra_assignment_v5.pdf in
the active ECU_RealTime_Control_Performance project. The user designates this PDF
as the governing assignment source. Preserve its requirements, values, equations,
tables, deliverables, and distinctions; attach page/section references. Do not change
models, controller code, experiment protocols, or the source PDF.

## Steps and acceptance

Record this plan before extraction. Identify page count and source SHA256. Extract
page text and render pages, inspect all pages with particular attention to equations,
tables, and symbols. Produce a structured Markdown transcription, clearly separate
editorial notes from assignment content, and record ambiguities without resolving
them. Verify page/section coverage, key numerical values, source identity, and links.
Link the authoritative requirements from AGENTS.md and documentation indexes.

## Progress

- [x] Read project instructions and PDF skill; define authorized scope and plan.
- [x] Extract and visually inspect the entire PDF.
- [x] Author the requirements reference and source-precedence guidance.
- [x] Validate completeness and links; save evidence and complete the plan.

## Discoveries

The active project is outside the current chat's writable roots; writing there
requires filesystem approval. Existing engineering docs are secondary to the
assignment's research requirements. No implementation compliance is assumed.

## Decisions

Use docs/references/requirements.md as the single readable assignment reference,
with a relative link to the unchanged PDF and its checksum. Keep source order and
section labels to support traceability. If extraction is ambiguous, inspect the
rendered source and flag remaining uncertainty rather than invent text.

## Recovery

Reject an existing requirements.md collision. Preserve original entry documents
before updating navigation. Keep the PDF unchanged and extraction artifacts in
the coordination workspace until the final project write is authorized.

## Outcomes

Completed 2026-12-06. Created docs/references/requirements.md: full page-ordered
transcription of 47 pages and 12 tables, source SHA256 and page links, restored
visually checked math glyphs, and five clearly separated editorial notes. All
numeric tokens from each source page are retained. Source PDF checksum is unchanged.
AGENTS.md and four documentation indexes now identify Version 5 as governing.
No code, model, solver configuration, experiment data, or source PDF was changed.
Evidence: docs/generated/requirements-transcription-validation.json. Original
entry documents were backed up under build/archive/2026-12-06-assignment-reference.
No implementation compliance or attachment availability was assessed.

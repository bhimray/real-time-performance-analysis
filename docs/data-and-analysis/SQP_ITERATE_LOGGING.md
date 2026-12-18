# Full SQP iterate recording on SCALEXIO

## What changes on the next build
`build_scalexio` now sets `ocp.solver_options.store_iterates = true` for
ordinary and isolated timing builds before generation. The project-owned
`acados_solver_sfun.in.c` template exports the stored solutions with the pinned
acados API `ocp_nlp_get_from_iterate(solver, iteration, stage, field, destination)`.
No generated source needs a manual patch after regeneration.

The five-state/N40/physical-input model and stage layout are preserved
(DEV-01/02/03/04). Existing output numbers remain unchanged. Full history
telemetry requires SQP; the template rejects another NLP solver type.
Algebraic states are absent in this baseline; import explicitly rejects nz > 0.

## Build and record
1. When ready, run `result = build_scalexio(Jobs=4);` using the existing build
   procedure. This code change has not run that command.
2. Update/compile the application using the resulting S-function. Confirm the
   ordinary S-function has 33 outputs. Existing model/ControlDesk wiring is not
   changed automatically by this source update.
3. In ControlDesk select ALL elements of the new S-function ports below, on the
   same native controller sampling clock as Out1:Out26, with decimation 1.
   Record the actual values, not only their first elements. Record Out33 and
   the existing resultValid/run/job/status/SQP-count channels too.
4. Save a NEW raw acquisition. Existing MAT recordings retain their actual
   captured content.
5. Run `run_prepare_acquisitions`, then `run_prepare_dataset`.
   Re-decoding raw acquisitions is necessary: rerunning dataset preparation
   alone cannot add channels absent from older readable MAT files.
6. Inspect `prepared.GateReadiness` / `prepared_dataset_GateReadiness.csv`.
   Genuine full histories populate `selection.Records(k).LoggedIterates`.
   Library eligibility and convention checks remain separately enabled runs.

## Ordinary Out1:Out33 contract
These numbers apply to the ordinary five-state/N40 output configuration used by
the direct recording decoder. An isolated timing build enabling extra stock
outputs (for example pi_all) shifts the appended port numbers; inspect its
generated output declarations rather than applying this table blindly.

| Port | Field | Width at N40/cap200 |
| --- | --- | --- |
| Out27 | x iteration history | 205 * 201 = 41205 |
| Out28 | u iteration history | 120 * 201 = 24120 |
| Out29 | pi iteration history | 200 * 201 = 40200 |
| Out30 | lam iteration history | 1050 * 201 = 211050 |
| Out31 | sl iteration history | 200 * 201 = 40200 |
| Out32 | su iteration history | 200 * 201 = 40200 |
| Out33 | valid full-iterate count | 1 |

History ports are vectors. Their order is:
`iteration 0: all stages; iteration 1: all stages; ...; iteration 200`.
Components within a stage retain acados ordering. x/lam/sl/su include stage N;
u/pi stop at N-1. Zero-width terminal slacks/multipliers contribute no entries.
The incoming recorded stage layout is used to unpack widths, not guessed signs.

The valid count includes iteration zero. For status 4 the non-produced last
iterate is excluded. Unused history components are NaN; reset/disabled calls
publish count zero and resultValid zero. Consumers must use Out33 rather than
the residual-history length (Out15). Residual rows and complete iterate rows
are different contracts.

The direct decoder accepts older Out1:Out26 recordings without inventing
histories. If ANY new history port is present, ALL seven are required with
matching native clocks and complete indexed elements. Length inconsistencies
stop decoding. Full iteration values are preserved, including numerical failures;
a captured history is not proof of convergence or replay equivalence.

## Cost and evidence boundary
Six histories contain 396975 doubles per sample at N40/cap200: approximately
3.18 MB (3.03 MiB), excluding other channels/metadata. At 20 Hz this is about
63.5 MB/s before export overhead. Confirm target memory, ControlDesk channel
capacity and recording bandwidth with a short acquisition before a campaign.
Storage is fixed at generation capacity; validity may be much shorter.

acados allocates stored iterates at solver creation. The extension writes into
preallocated S-function outputs, without allocation inside the periodic solve.
Output clearing/copying and host acquisition add overhead. Solver cpu_time and
whole-task turnaround have different scopes. Record this instrumentation in the
fingerprint; do not mix its task timing with an uninstrumented build.

## Source and checks
- Generation: `scripts/build/build_scalexio.m`.
- Ports/extraction: `dependencies/acados_v054_compat/templates/matlab_templates/acados_solver_sfun.in.c`.
- Raw decoder: `ecu.scalexio_analysis.decodeIterateHistory`, called by
  `decodeDirectSolver`.
- Canonical import: `ecu.offline_analysis.read_logged_iterates`, called by
  `import_scalexio`.
- Synthetic checks: `runtests('tests/automation/test_iterate_telemetry.m')`.

2026-12-17 validation: seven synthetic tests passed; a temporary template
fixture rendered with 33 outputs and passed GCC -fsyntax-only against installed
headers. These checks ran no solver and created no binary. Existing generated
build files and raw recordings were not regenerated. Target execution, bandwidth,
actual captured histories and iteration-by-iteration replay remain to be verified
after the user's build and new acquisition.


### SCALEXIO system math header collision
DSRT/ConfigurationDesk can add acados/utils as a flat include directory. Its math.h then shadows the compiler system header, causing undeclared sin/cos/floor/isfinite/NAN errors even where math.h is included. build_scalexio now calls scripts/build/ensure_scalexio_math_header.m after installing the Linux libraries. The helper adds a GCC/Linux include_next forwarding include to the installed acados header, preserving its declarations and also exposing the system math API. The source checkout and Windows headers are unchanged. Regenerate/reimport the controller SIC after applying this change so packaged headers are refreshed. Verified with the dSPACE Linux compiler using the conflicting include order, both a math API probe and the generated ODE source. Full ConfigurationDesk build still requires verification.

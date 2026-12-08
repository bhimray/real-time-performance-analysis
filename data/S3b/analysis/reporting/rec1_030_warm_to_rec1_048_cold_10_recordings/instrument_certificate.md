# S3b instrument certificate - observational one-family report

Observed F1 study: 10 recordings, 115 selected frozen records. Five-state/N40 physical-input baseline; ASM conversion for check 11. Report date: 2026-12-08.

This records saved observations, including failures and missing evidence. It does not freeze a campaign or certify the full four-family assignment pilot.
ObservedStatus preserves saved outcomes; Status also applies coverage/provenance gates. Current source hashes do not supply missing historical build identity.

| Check | Observed | Verification status | Reports | Measurements | Reason |
| --- | --- | --- | ---: | --- | --- |
| 01 | passed | unverified | 2 | selected=115; HardRecords=34; input issues=0 / selected=115; HardRecords=35; input issues=0 | Require ten hard records at caps 1/3/10 and a converged control record. Recorded source/build provenance is incomplete or scope is unverified. |
| 02 | passed | passed | 20 | Status=7; Iterations=1; ElapsedTime_s=0.0066678; Overrun_s=0.0046678; SolverTime_s=0.0066219; SolverOverrun_s=0.0046219; usable=true / Status=7; Iterations=1; ElapsedTime_s=0.0067735; Overrun_s=0.0047735; SolverTime_s=0.0067311; SolverOverrun_s=0.0047311; usable=true; see all 20 individual observations below. | Dedicated 2 ms ZERO variant; usability is measured, not required to be true. |
| 03 | unverified | unverified | 0 |  | No saved report found; not run or evidence unavailable. |
| 04 | unverified | unverified | 0 |  | No saved report found; not run or evidence unavailable. |
| 05 | passed | unverified | 1 | selected=115; Identical=true; input issues=0 | Values, statuses and missing-value locations must be identical for the same explicitly selected records. Recorded source/build provenance is incomplete or scope is unverified. |
| 06 | unverified | unverified | 0 |  | No saved report found; not run or evidence unavailable. |
| 07 | unverified | unverified | 0 |  | No saved report found; not run or evidence unavailable. |
| 08 | passed | unverified | 2 | eligible=27; max relative error=9.7586e-08; input issues=74 | Only active-set-preserving central differences apply; excluded/kink records remain visible. Recorded source/build provenance is incomplete or scope is unverified. |
| 09 | passed | unverified | 2 | selected=115; MappingMatches true=115/115; Covered true=115/115; input issues=0 | Fixed diagnostic scales are independent of the stopping tolerances. Recorded source/build provenance is incomplete or scope is unverified. |
| 10 | unverified | unverified | 1 | selected=115; reference choice=not established; paired coverage complete=false; input issues=230 | Report all outcomes, including unresolved/unknown activity; no target resolution rate. Recorded source/build provenance is incomplete or scope is unverified. |
| 11 | passed | unverified | 10 | asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=233; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true / asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=235; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true; see all 10 individual observations below. | ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting. Recorded source/build provenance is incomplete or scope is unverified. |
| 12 | failed | failed | 2 | selected=115; eligible=80; >5 iterations=11; no saved tolerance hit=39; max iterations=32; input issues=1 / selected=115; eligible=80; >5 iterations=8; no saved tolerance hit=39; max iterations=32; input issues=1 | Refine from the converged online result; stop investigation on a >5 iteration result. Missing/invalid saved inputs: 1 selected records; see InputErrors. Required subcheck/start/recording coverage is missing. Recorded source/build provenance is incomplete or scope is unverified. |
| 13 | unverified | unverified | 0 |  | No saved report found; not run or evidence unavailable. |

## Individual saved observations

### 01 - cold
Saved status: **passed**. Provenance gate: false.

selected=115; HardRecords=35; input issues=0

Require ten hard records at caps 1/3/10 and a converged control record.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_01/cold/01.json>)

### 01 - warm
Saved status: **passed**. Provenance gate: false.

selected=115; HardRecords=34; input issues=0

Require ten hard records at caps 1/3/10 and a converged control record.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_01/warm/01.json>)

### 02 - rec1_030_warm cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.0086161; Overrun_s=0.0066161; SolverTime_s=0.0083837; SolverOverrun_s=0.0063837; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_030_warm/checks/check_02/sample_000036/cold/02.json>)

### 02 - rec1_030_warm warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.03647; Overrun_s=0.03447; SolverTime_s=0.021014; SolverOverrun_s=0.019014; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_030_warm/checks/check_02/sample_000036/warm/02.json>)

### 02 - rec1_032_warm cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.00945; Overrun_s=0.00745; SolverTime_s=0.0091954; SolverOverrun_s=0.0071954; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_032_warm/checks/check_02/sample_000032/cold/02.json>)

### 02 - rec1_032_warm warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.011776; Overrun_s=0.0097764; SolverTime_s=0.011319; SolverOverrun_s=0.0093187; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_032_warm/checks/check_02/sample_000032/warm/02.json>)

### 02 - rec1_035_warm cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.0097968; Overrun_s=0.0077968; SolverTime_s=0.0097594; SolverOverrun_s=0.0077594; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_035_warm/checks/check_02/sample_000031/cold/02.json>)

### 02 - rec1_035_warm warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.014528; Overrun_s=0.012528; SolverTime_s=0.0134; SolverOverrun_s=0.0114; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_035_warm/checks/check_02/sample_000031/warm/02.json>)

### 02 - rec1_037_warm cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.010872; Overrun_s=0.0088716; SolverTime_s=0.010817; SolverOverrun_s=0.0088168; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_037_warm/checks/check_02/sample_000032/cold/02.json>)

### 02 - rec1_037_warm warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.014558; Overrun_s=0.012558; SolverTime_s=0.014463; SolverOverrun_s=0.012463; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_037_warm/checks/check_02/sample_000032/warm/02.json>)

### 02 - rec1_038_warm cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.0094607; Overrun_s=0.0074607; SolverTime_s=0.0094339; SolverOverrun_s=0.0074339; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_038_warm/checks/check_02/sample_000032/cold/02.json>)

### 02 - rec1_038_warm warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.012818; Overrun_s=0.010818; SolverTime_s=0.012756; SolverOverrun_s=0.010756; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_038_warm/checks/check_02/sample_000032/warm/02.json>)

### 02 - rec1_039_cold cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.010229; Overrun_s=0.008229; SolverTime_s=0.010156; SolverOverrun_s=0.0081556; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_039_cold/checks/check_02/sample_000051/cold/02.json>)

### 02 - rec1_039_cold warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.0095975; Overrun_s=0.0075975; SolverTime_s=0.0095545; SolverOverrun_s=0.0075545; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_039_cold/checks/check_02/sample_000051/warm/02.json>)

### 02 - rec1_040_cold cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.0096302; Overrun_s=0.0076302; SolverTime_s=0.00958; SolverOverrun_s=0.00758; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_040_cold/checks/check_02/sample_000033/cold/02.json>)

### 02 - rec1_040_cold warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.013581; Overrun_s=0.011581; SolverTime_s=0.013503; SolverOverrun_s=0.011503; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_040_cold/checks/check_02/sample_000033/warm/02.json>)

### 02 - rec1_042_cold cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.0067735; Overrun_s=0.0047735; SolverTime_s=0.0067311; SolverOverrun_s=0.0047311; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_042_cold/checks/check_02/sample_000042/cold/02.json>)

### 02 - rec1_042_cold warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.0066678; Overrun_s=0.0046678; SolverTime_s=0.0066219; SolverOverrun_s=0.0046219; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_042_cold/checks/check_02/sample_000042/warm/02.json>)

### 02 - rec1_047_cold cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.010974; Overrun_s=0.0089738; SolverTime_s=0.010934; SolverOverrun_s=0.0089344; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_047_cold/checks/check_02/sample_000035/cold/02.json>)

### 02 - rec1_047_cold warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.017262; Overrun_s=0.015262; SolverTime_s=0.017209; SolverOverrun_s=0.015209; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_047_cold/checks/check_02/sample_000035/warm/02.json>)

### 02 - rec1_048_cold cold
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.0092006; Overrun_s=0.0072006; SolverTime_s=0.0091701; SolverOverrun_s=0.0071701; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_048_cold/checks/check_02/sample_000041/cold/02.json>)

### 02 - rec1_048_cold warm
Saved status: **passed**. Provenance gate: true.

Status=7; Iterations=1; ElapsedTime_s=0.0091677; Overrun_s=0.0071677; SolverTime_s=0.0091374; SolverOverrun_s=0.0071374; usable=true

Dedicated 2 ms ZERO variant; usability is measured, not required to be true.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_048_cold/checks/check_02/sample_000041/warm/02.json>)

### 05 - paired
Saved status: **passed**. Provenance gate: false.

selected=115; Identical=true; input issues=0

Values, statuses and missing-value locations must be identical for the same explicitly selected records.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_05/paired/05.json>)

### 08 - cold
Saved status: **passed**. Provenance gate: false.

eligible=27; max relative error=9.7586e-08; input issues=74

Only active-set-preserving central differences apply; excluded/kink records remain visible.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_08/cold/08.json>)

### 08 - warm
Saved status: **passed**. Provenance gate: false.

eligible=27; max relative error=9.7586e-08; input issues=74

Only active-set-preserving central differences apply; excluded/kink records remain visible.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_08/warm/08.json>)

### 09 - cold
Saved status: **passed**. Provenance gate: false.

selected=115; MappingMatches true=115/115; Covered true=115/115; input issues=0

Fixed diagnostic scales are independent of the stopping tolerances.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_09/cold/09.json>)

### 09 - warm
Saved status: **passed**. Provenance gate: false.

selected=115; MappingMatches true=115/115; Covered true=115/115; input issues=0

Fixed diagnostic scales are independent of the stopping tolerances.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_09/warm/09.json>)

### 10 - paired
Saved status: **unverified**. Provenance gate: false.

selected=115; reference choice=not established; paired coverage complete=false; input issues=230

Report all outcomes, including unresolved/unknown activity; no target resolution rate.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_10/paired/10.json>)

### 11 - rec1_030_warm
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=247; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_030_warm/checks/check_11/11.json>)

### 11 - rec1_032_warm
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=233; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_032_warm/checks/check_11/11.json>)

### 11 - rec1_035_warm
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=270; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_035_warm/checks/check_11/11.json>)

### 11 - rec1_037_warm
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=290; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_037_warm/checks/check_11/11.json>)

### 11 - rec1_038_warm
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=235; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_038_warm/checks/check_11/11.json>)

### 11 - rec1_039_cold
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=272; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_039_cold/checks/check_11/11.json>)

### 11 - rec1_040_cold
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=260; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_040_cold/checks/check_11/11.json>)

### 11 - rec1_042_cold
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=239; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_042_cold/checks/check_11/11.json>)

### 11 - rec1_047_cold
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=252; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_047_cold/checks/check_11/11.json>)

### 11 - rec1_048_cold
Saved status: **passed**. Provenance gate: false.

asm_speed_error_conversion; MaxConversionError_mps=1.7764e-15; ComparedSamples=248; NonfiniteSamples=0; ConversionTolerance_mps=1e-09; Covered=true

ASM adapter-output comparison using the A3 definition; tolerance is an explicit conversion-check setting.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/rec1_048_cold/checks/check_11/11.json>)

### 12a - cold
Saved status: **failed**. Provenance gate: false.

selected=115; eligible=80; >5 iterations=11; no saved tolerance hit=39; max iterations=32; input issues=1

Refine from the converged online result; stop investigation on a >5 iteration result. Missing/invalid saved inputs: 1 selected records; see InputErrors.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_12a/cold/12a.json>)

### 12a - warm
Saved status: **failed**. Provenance gate: false.

selected=115; eligible=80; >5 iterations=8; no saved tolerance hit=39; max iterations=32; input issues=1

Refine from the converged online result; stop investigation on a >5 iteration result. Missing/invalid saved inputs: 1 selected records; see InputErrors.

[Saved report](<C:/Users/rayyu/OneDrive/Desktop/UTD/dSPACE/Project/ECU_RealTime_Control_Performance/data/S3b/analysis/selected_checks/check_12a/warm/12a.json>)


# Technical debt tracker

Known assignment differences and their working-baseline status are maintained in the [baseline/deviation register](../references/implementation-baseline-and-deviations.md). They are not automatic remediation tasks; the user selected the current implementation for continued work.

Updated 2026-12-06. These items describe open work, not completed checks.

| Item | Evidence / next action | Completion criterion |
| --- | --- | --- |
| Mixed historical status claims | Reconcile STATUS.md against current source and dated validation | Current-state summary links applicable evidence |
| Context checks not yet automated | Existing reorganization check validates links once | Repeatable project entry point checks links and plan requirements |
| Model interface schema incomplete | Generated model schema records overview only | Ports, units, dimensions, rates, and parameter ownership verified |
| Baseline simulation pending in adoption workflow | Active adoption plan | Immutable run, validated logging, and applicable checks |

Unresolved research requirements remain in [OPEN_QUESTIONS](../policies/OPEN_QUESTIONS.md).

- Gate A target commissioning remains open: study IDs/arming/repetitions, timing instrumentation audit, load model/core mapping, acquisition/calibration and separate-day sessions. Convention check paused by user. See [completion plan](active/gate-a-completion-2026-12-17.md).

- [Gate B-prime](active/gate-b-prime-sustained-2026-12-29.md) requires an isolated reset-and-solve wrapper and on-target cadence verification.

# Returned-solution descriptor activity

## Purpose and plan

Implement the user-approved replacement of guess-based activity with direct returned
X/U and returned slacks. Preserve the five-state physical-input baseline, DEV-03/04
row definitions, controller equations, solver settings, selection and usability rules.

1. Verify direct-output schema, native timestamps and returned result job identities.
2. Reuse existing activity classification; returned source is default, proxy explicit.
3. Preserve full-history previous-usable matching and past-only activity changes.
4. Expose the source in S3b/S4 runners; document missing-data and regeneration rules.
5. Run only small synthetic tests and scoped static checks; no native solver/results.

## Progress

- Decoder inspected: direct_sfunction provides full X/U, returned slacks, result
  validity/job tick and native time. Legacy shifted channels are a separate path.
- Added verifyReturnedActivity; it rejects incomplete, stale, mismatched and
  non-direct outputs, with no interpolation or input substitution.
- Shared descriptor functions and S3b/S4 runners default to returned activity;
  initial_guess remains explicit for old records. S4 preparation requests returned.
- Six targeted synthetic tests passed, including full-history matching and changes.
- All eight scoped MATLAB files passed Code Analyzer without issues.
- Policy, data guide and baseline evidence-source note updated.

## Discoveries

Raw direct-output metadata exists in the readable horizon, while frozen records
alone do not prove returned-output provenance. Verification uses both. Neither
shifted predictions nor finite input guesses alone establish returned data.

## Decisions

Missing outputs leave activity unavailable; no automatic fallback. Reuse the same
margin/slack activity definitions and unknown multipliers. Preserve other history
features when activity is unavailable. Keep existing recorded shift as provenance.

## Outcomes and limits

Code and synthetic behavior validated; no actual recording batch, solver build/load,
analysis or derived artifact generation. Native data availability in every recording
is not certified by these synthetic tests. Existing results remain unchanged.

Next optional user action: run descriptors with returned mode on compatible direct
recordings, then regenerate dependent tables/artifacts as needed. No replay,
reference or label rerun is needed solely for this source change. Restore scoped
source files from the coordination backup/version control to reverse the change.

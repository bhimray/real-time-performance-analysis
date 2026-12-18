# S4 reference fallback helpers

| Function | Responsibility |
| --- | --- |
| inspectQpFailures | Read saved selected reference results and save QP diagnostics |
| collectResults | Validate saved record/start/config/route identities; retain missing cases |
| qpHistoryCounts | Count unique attempts and executed QP statuses |
| summarizeResults | Cohort resolution denominators and weighted QP fraction |
| runReferences | Enforce route order and reuse the existing reference runner |
| validateRouteOptions | Check actual solver settings against the requested route |
| chooseRoute | Pure campaign choice and conditional-route completeness logic |
| compareResults | Read saved routes and persist comparison/choice |
| snapshotInputs / validateSnapshot | Track and validate decision freshness |

See scripts/s4/analysis/fallback/README.md for inputs, outputs and execution order.

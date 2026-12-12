# Observed model schema

Observation date: 2026-12-06. Source:
[native model_overview output](agent-engineering/native-mcp-verification.json).
This is a summary of saved inspection evidence, not a new model extraction.

Model: nmpc_controller, under models/harnesses. The controller_subsys contains
acados_solver, assemble_problem, horizon_prep, input_prep, output_routing, and
warm_start. The acados S-function is acados_solver_sfunction_ecu_vehicle_nmpc.

Port semantics, units, dimensions, compiled rates, bus definitions, and parameter
ownership have not been validated by this overview. Consult [INTERFACES](../controller/INTERFACES.md)
and the signal contract before integration. There is no database schema in scope.

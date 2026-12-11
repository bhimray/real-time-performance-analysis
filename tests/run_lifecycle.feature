# --- front-matter:toml ---
model = "reset_controller_test.slx"
component = "reset_controller_test/launch_tick_function"
[inputs]
Clock = "clock_s"
Reset = "resetRequest"
Enable = "runEnable"
Ack = "solverResetAckPrev"
Valid = "resultValidPrev"
Epoch = "resultRunIdPrev"
[outputs]
Running = "solveEnable"
Resetting = "resetActive"
ResetDone = "resetApplied"
Candidate = "candidateValid"
RunId = "runId"
# --- end front-matter ---

Feature: Independent controller run lifecycle

Scenario: Disabled controller never solves
  Given inputs
    * Clock = const(0)
    * Reset = const(0)
    * Enable = const(0)
    * Ack = const(1)
    * Valid = const(1)
    * Epoch = const(1)
  When simulate for 300ms in Normal mode
  Then outputs
    * Idle: Running == 0
    * ClearsMemory: Resetting == 1
    * RejectsResults: Candidate == 0

Scenario: No acknowledgement prevents a solve
  Given inputs
    * Clock = const(0)
    * Reset = const(0)
    * Enable = const(1)
    * Ack = const(0)
    * Valid = const(0)
    * Epoch = const(1)
  When simulate for 300ms in Normal mode
  Then outputs
    * WaitsForReset: Running == 0
    * ClearsBeforeStart: Resetting == 1
    * NoCandidate: Candidate == 0

Scenario: Held reset prevents solving
  Given inputs
    * Clock = const(0)
    * Reset = const(1)
    * Enable = const(1)
    * Ack = const(1)
    * Valid = const(1)
    * Epoch = const(1)
  When simulate for 300ms in Normal mode
  Then outputs
    * NoSolveWhileReset: Running == 0
    * ResetRemainsActive: Resetting == 1
    * NoResultWhileReset: Candidate == 0

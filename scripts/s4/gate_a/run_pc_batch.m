%% Replay exported Gate A records on the PC and save MAT/CSV results
% Run startup_project first. This runs PC solves; no target download.
result = ecu.s4.gate_a.runPcBatch;
%% Inspect completion and per-record results
disp(result.Passed)
disp(result.Results)

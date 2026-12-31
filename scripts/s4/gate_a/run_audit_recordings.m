%% Inputs and options (run startup_project first)
recordingFolder = fullfile(ecu.io.dataRoot(),"Gate_A");
outputFolder = fullfile(ecu.io.dataRoot(),"S4","F1","gate_a","analysis","new_mat_exports");

%% Check calibration and fixed-cap dry runs from native recorded channels
% Produce nine-level calibration, per-file and per-solve tables; no target execution.
result = audit_recordings(recordingFolder,OutputFolder=outputFolder);
fprintf('\nMemory-load calibration: timings in microseconds\n');
disp(result.Presentation.Calibration);
fprintf('Controller-task turnaround by problem: w=0 versus w=100 (milliseconds)\n');
disp(result.Presentation.ControllerByRecord);
fprintf('Task turnaround summary for w=0 and w=100\n');
fprintf('Controller: unique solve-associated next-call timing; load: final 5 s of common coverage.\n');
disp(result.Presentation.TaskTiming);
fprintf('P05/P95 are observed percentiles, not confidence intervals.\n');
fprintf('MedianDifference_us = median(w=100) - median(w=0).\n');

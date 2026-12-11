function cfg = batch_config(projectRoot)
% Edit experiment definitions here; no invented bounds or road IDs.
cfg.ProjectRoot = projectRoot;
cfg.PythonExe = 'C:\Program Files\Python312\python.exe';
cfg.AppPath = 'C:\Users\zxw240006\Documents\bxr240009\Project_003\Application_001\Build Results\Application_001.sdf';
cfg.OutputFolder = fullfile(projectRoot,'results','SCALEXIO');
cfg.Duration_s = 12;
cfg.RequiredRuns = 2;
cfg.MaxAttempts = 2;
cfg.ApplicationRestartRetries = 1;
cfg.PollInterval_s = 0.1;
cfg.CommandHold_s = 0.2;
cfg.ResetTolerance_s = 0.01;
cfg.ResetTimeout_s = 10;
cfg.StartTimeout_s = 10;
cfg.RunTimeout_s = 30;
cfg.SaveTimeout_s = 15;
base = 'Platform()://nmpc_controller_updated_R2024b/Tunable Parameters/';
cfg.ControllerResetPath = [base 'resetPlanCmd'];
cfg.ControllerEnablePath = [base 'controllerEnableCmd'];
cfg.ResetAppliedPath = ['Platform()://nmpc_controller_updated_R2024b/Model Root/' ...
    'Subsystem/controller_subsys/warm_start/resetApplied'];
cfg.RoadIdPath = [base 'roadFamilyId'];


cfg.RoadDataPath = ...
    ['Platform()://nmpc_controller_updated_R2024b/' ...
     'Tunable Parameters/roadFamilyData'];

cfg.RoadDataSize = [6, 2];

cfg.RoadIds = 1;
cfg.RoadId = 1;
% Optional scalar tunable writes; supply exact ControlDesk paths and values.
cfg.Tuning = table(strings(0,1),zeros(0,1),zeros(0,1), ...
    'VariableNames',{'Path','Value','Tolerance'});
% Optional actual plant state checks (not merely parameter readbacks).
cfg.StateChecks = cfg.Tuning;
cfg.BenchSafe = true; % Set true only after verifying bench is safe.
end

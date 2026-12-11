function results = run_scalexio_batch()
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'src'));
cfg=automation.batch_config(root);
assert(cfg.BenchSafe,'Confirm bench safety in batch_config.m before running.');
assert(all(isnan(cfg.RoadIds)|isfinite(cfg.RoadIds)),'Invalid road IDs.');
batch=fullfile(cfg.OutputFolder,['batch_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))]);
mkdir(batch);
results=table();
for j=1:numel(cfg.RoadIds)
    cfg.RoadId=cfg.RoadIds(j);
    cfg.OutputFolder=fullfile(batch,sprintf('road_config_%03d',j));
    mkdir(cfg.OutputFolder);
    save(fullfile(cfg.OutputFolder,'configuration.mat'),'cfg');
    successes=0;
    for attempt=1:cfg.MaxAttempts
        % Fail closed before unloading if a recording or maneuver remains active.
        assertIdle();
        t=tic;
        output=automation.reload_application(cfg);
        reload_s=toc(t);
        fid=fopen(fullfile(cfg.OutputFolder,sprintf('reload_%03d.txt',attempt)),'w');
        assert(fid>=0,'Cannot open reload log.');
        fprintf(fid,'%s',output); fclose(fid);
        row=automation.run_single_experiment(cfg);
        row.ConfigurationIndex=j*ones(height(row),1);
        row.RoadId=cfg.RoadId*ones(height(row),1);
        row.BatchAttempt=attempt*ones(height(row),1);
        row.ReloadTime_s=reload_s*ones(height(row),1);
        if isempty(results), results=row; else, results=[results;row]; end
        writetable(results,fullfile(batch,'batch_log.csv'));
        if ~all(row.Success)
            error('Trial failed; batch halted. Inspect batch_log.csv before resuming.');
        end
        successes=successes+1;
        if successes>=cfg.RequiredRuns, break; end
    end
    assert(successes>=cfg.RequiredRuns,'Insufficient successful runs.');
end
end
function assertIdle()
a=actxGetRunningServer('ControlDeskNG.Application');
m=a.MeasurementDataManagement;
r=m.MainRecorder;
assert(strcmp(get(r,'State'),'RecordingState_Idling'),'Recorder is not idle.');
assert(logical(get(m,'IsMeasuring')),'ControlDesk measurement must be active.');
v=invoke(a.VariablesManagement,'FindVariable', ...
    'Platform()://ASM_Traffic/Model Root/Environment/Maneuver/UserInterface/DISP_Plant/ManeuverState[]/Out1');
state=double(get(v,'ValueConverted'));
assert(isfinite(state)&&state~=3,'Maneuver active or state invalid.');
end

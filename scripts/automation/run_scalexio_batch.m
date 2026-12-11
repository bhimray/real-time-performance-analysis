function results = run_scalexio_batch()

root = 'C:\Users\zxw240006\Documents\bxr240009\real-time-performance-analysis-R2024b';
addpath(fullfile(root, 'src'));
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
        if ~any(row.Success)
            error('No successful run after recovery retries. Inspect batch_log.csv before resuming.');
        end
        successes=successes+1;
        if successes>=cfg.RequiredRuns, break; end
    end
    assert(successes>=cfg.RequiredRuns,'Insufficient successful runs.');
end
end

function assertIdle()

    app = actxGetRunningServer('ControlDeskNG.Application');

    measurement = app.MeasurementDataManagement;
    recorder = measurement.MainRecorder;
    calibration = app.CalibrationManagement;

    % Verify recorder is idle.
    assert(strcmp(get(recorder, 'State'), ...
        'RecordingState_Idling'), ...
        'Recorder is not idle.');

    % Start measurement if necessary.
    if ~logical(get(measurement, 'IsMeasuring'))

        invoke(measurement, 'Start');

        t0 = tic;

        while ~logical(get(measurement, 'IsMeasuring'))

            assert(toc(t0) < 10, ...
                'Measurement startup timed out.');

            pause(0.1);

        end

    end

    % Verify maneuver is not running.
    variablePath = ...
        ['Platform()://ASM_Traffic/Model Root/Environment/' ...
         'Maneuver/UserInterface/DISP_Plant/ManeuverState[]/Out1'];

    v = invoke(app.VariablesManagement, ...
        'FindVariable', variablePath);

    state = double(get(v, 'ValueConverted'));

    fprintf('Current maneuver state: %g\n', state);

    assert(isscalar(state) && isfinite(state) && state ~= 3, ...
        'Maneuver is running or state is invalid.');

    % Stop measurement.
    fprintf('Stopping ControlDesk measurement...\n');

    invoke(measurement, 'Stop');

    t0 = tic;

    while logical(get(measurement, 'IsMeasuring'))

        assert(toc(t0) < 10, ...
            'Measurement shutdown timed out.');

        pause(0.1);

    end

    % Take ControlDesk offline.
    fprintf('Stopping online calibration...\n');

    if ~strcmp(get(calibration, 'State'), ...
            'OnlineCalibrationState_Stopped')

        invoke(calibration, 'StopOnlineCalibration');

    end

    t0 = tic;

    while ~strcmp(get(calibration, 'State'), ...
            'OnlineCalibrationState_Stopped')

        assert(toc(t0) < 15, ...
            'ControlDesk offline transition timed out.');

        pause(0.1);

    end

    fprintf('ControlDesk is offline.\n');

    % Release local COM references.
    clear v recorder measurement calibration app;

    fprintf('Ready for application reload.\n');

end
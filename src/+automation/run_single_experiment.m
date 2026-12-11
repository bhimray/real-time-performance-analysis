function results = run_single_experiment(cfg)
%RUN_SINGLE_EXPERIMENT Execute one attempt using fresh ControlDesk handles.
%
% Run:
%   results = automation.run_single_experiment(cfg);
%
% Requirements:
%   - ControlDesk project open, platform connected, application running.
%   - Existing recorder signal selection configured.
%   - resetPlan parameter and resetApplied measurement available.
%   - Controller reset clears previous-run plan validity/delayed state.
%   - Controller executes while the maneuver is stopped.
%
% Success:
%   Maneuver reaches Duration_s, recorder stays running, and the new
%   recording is finalized and exists on disk.
%
% Solver status and overrun counts do not determine success.
%
% Ctrl+C interrupts the batch; cleanup attempts to stop the maneuver
% and recorder. Attempt logs are saved after every completed attempt.

%% Configuration supplied by batch driver
cfg.RequiredRuns = 1;
if ~isfield(cfg, 'ApplicationRestartRetries')
    cfg.ApplicationRestartRetries = 0;
end
assert(isnumeric(cfg.ApplicationRestartRetries) && ...
    isscalar(cfg.ApplicationRestartRetries) && ...
    isfinite(cfg.ApplicationRestartRetries) && ...
    cfg.ApplicationRestartRetries >= 0 && ...
    cfg.ApplicationRestartRetries == fix(cfg.ApplicationRestartRetries), ...
    'ApplicationRestartRetries must be a nonnegative integer.');
maxAttempts = 1 + cfg.ApplicationRestartRetries;

%% Resolve the two controller-specific paths
if isempty(cfg.ControllerResetPath)
    cfg.ControllerResetPath = strtrim(input( ...
        'Paste resetPlan connection path (without quotes): ', 's'));
end

if isempty(cfg.ResetAppliedPath)
    cfg.ResetAppliedPath = strtrim(input( ...
        'Paste resetApplied connection path (without quotes): ', 's'));
end

assert(~isempty(cfg.ControllerResetPath), ...
    'A controller reset parameter path is required.');

assert(~isempty(cfg.ResetAppliedPath), ...
    'A resetApplied measurement path is required.');

if ~isfolder(cfg.OutputFolder)
    mkdir(cfg.OutputFolder);
end

batchID = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss_SSS'));
logFile = fullfile(cfg.OutputFolder, ...
    ['batch_' batchID '_attempts.csv']);

%% Connect to the existing ControlDesk session

app = actxGetRunningServer('ControlDeskNG.Application');

calibration = app.CalibrationManagement;

%% Bring ControlDesk online

fprintf('Starting ControlDesk online calibration...\n');

if ~strcmp(get(calibration, 'State'), ...
        'OnlineCalibrationState_Started')

    result = invoke(calibration, 'StartOnlineCalibration');

    disp(result);

end

t0 = tic;

while ~strcmp(get(calibration, 'State'), ...
        'OnlineCalibrationState_Started')

    assert(toc(t0) < 15, ...
        'ControlDesk online transition timed out.');

    pause(0.1);

end

fprintf('ControlDesk is online.\n');

%% Obtain fresh COM references

variables = app.VariablesManagement;
measurement = app.MeasurementDataManagement;
recorder = measurement.MainRecorder;

%% Start measurement

if ~logical(get(measurement, 'IsMeasuring'))

    fprintf('Starting ControlDesk measurement...\n');

    invoke(measurement, 'Start');

end

t0 = tic;

while ~logical(get(measurement, 'IsMeasuring'))

    assert(toc(t0) < 10, ...
        'Measurement startup timed out.');

    pause(0.1);

end

fprintf('ControlDesk measurement started.\n');

plantBase = ...
    'Platform()://ASM_Traffic/Model Root/Environment/Maneuver/UserInterface/';

controlBase = [plantBase 'PAR_Plant/ManeuverControl/'];

v.start = findVariable( ...
    [controlBase 'MANEUVER_START/MDLDCtrl_ManeuverStart']);

v.stop = findVariable( ...
    [controlBase 'MANEUVER_STOP/MDLDCtrl_ManeuverStop']);

v.reset = findVariable( ...
    [controlBase 'RESET/MDLDCtrl_Reset']);

v.time = findVariable( ...
    [plantBase 'DISP_Plant/ManeuverTime[s]/Out1']);

v.state = findVariable( ...
    [plantBase 'DISP_Plant/ManeuverState[]/Out1']);

if ~isfield(cfg,'ControllerEnablePath')
    cfg.ControllerEnablePath = ...
        'Platform()://nmpc_controller_updated_R2024b/Tunable Parameters/controllerEnableCmd';
end
v.controllerEnable = findVariable(cfg.ControllerEnablePath);
assert(logical(get(v.controllerEnable,'IsWritable')), ...
    'Controller enable parameter is not writable. Rebuild/reload the application.');
controllerEnableGuard = createEnableGuard(v.controllerEnable); %#ok<NASGU>
writeCommand(v.controllerEnable,0);
v.controllerReset = findVariable(cfg.ControllerResetPath);
v.resetApplied = findVariable(cfg.ResetAppliedPath);

assert(logical(get(v.controllerReset, 'IsWritable')), ...
    'The controller reset parameter is not writable.');

% Runs when the function exits, including most errors and Ctrl+C.
% Capture COM handles and settings by value. The cleanup helper below is
% a separate function and does not depend on an exiting nested workspace.
cleanupGuard = createCleanupGuard( ...
    v.start, v.stop, v.state, v.controllerReset, v.controllerEnable, recorder, ...
    cfg.CommandHold_s, cfg.PollInterval_s, ...
    cfg.StartTimeout_s, cfg.SaveTimeout_s);

%% Establish a stopped, measuring condition
if ~logical(get(measurement, 'IsMeasuring'))
    invoke(measurement, 'Start');
end

waitUntil(@() logical(get(measurement, 'IsMeasuring')), ...
    cfg.StartTimeout_s, 'Measurement did not start.');

stopManeuver();
invoke(recorder, 'Stop');
waitUntil(@() strcmp(get(recorder, 'State'), ...
    'RecordingState_Idling'), cfg.SaveTimeout_s, ...
    'Recorder did not become idle.');

%% Configure file recording
% Preserve the existing recording signal selection.
set(recorder, 'Active', true);
set(recorder, 'WriteToFileEnabled', true);
set(recorder, 'AutomaticNamingEnabled', false);
set(recorder, 'AutomaticSaveDialogEnabled', false);

startCondition = recorder.StartCondition;
stopCondition = recorder.StopCondition;

set(startCondition, 'Enabled', false);
set(stopCondition, 'Enabled', false);

results = table('Size', [0 7], ...
    'VariableTypes', ...
    {'double','logical','double','double','string','string','double'}, ...
    'VariableNames', ...
    {'Attempt','Success','FinalManeuverTime_s','FinalState', ...
     'RecordingFile','Reason','WallTime_s'});

successful = 0;

fprintf('\nTarget: %d successful runs, %.3f s each.\n', ...
    cfg.RequiredRuns, cfg.Duration_s);
fprintf('Output: %s\n\n', cfg.OutputFolder);

%% Repeat complete runs
for attempt = 1:maxAttempts
    if successful >= cfg.RequiredRuns
        break;
    end

    fileName = sprintf('batch_%s_attempt_%03d.mf4', ...
        batchID, attempt);

    recordingFile = fullfile(cfg.OutputFolder, fileName);

    passed = false;
    reason = "";
    finalTime = NaN;
    finalState = NaN;
    attemptClock = tic;
    stoppedCleanly = true;
    retryAllowed = true;

    fprintf('Attempt %d: %d/%d successful so far.\n', ...
        attempt, successful, cfg.RequiredRuns);

    try
        %% Prepare a fresh run
        stopManeuver();

        invoke(recorder, 'Stop');
        waitUntil(@() strcmp(get(recorder, 'State'), ...
            'RecordingState_Idling'), cfg.SaveTimeout_s, ...
            'Previous recording did not become idle.');

        requireMeasuring();

        % Verify a fresh reset acknowledgement transition.
        writeCommand(v.controllerReset, 0);

        waitUntil(@() ~logical(readValue(v.resetApplied)), ...
            cfg.ResetTimeout_s, ...
            'resetApplied did not clear. Check acquisition/controller execution.');

        writeCommand(v.controllerReset, 1);

        waitUntil(@() logical(readValue(v.resetApplied)), ...
            cfg.ResetTimeout_s, ...
            'Controller did not acknowledge reset while stopped.');

        % Apply road selection and optional scalar tuning before ASM reset.
        automation.configure_initial_conditions(variables, cfg);

        % Reset ASM while controller reset remains active.
        pulse(v.reset);

        waitUntil(@plantIsReset, cfg.ResetTimeout_s, ...
            'ASM did not return to time zero and state 5.');

        automation.verify_initial_conditions(variables, cfg);

        % Confirm time remains at zero.
        pause(0.3);
        assert(plantIsReset(), ...
            'Maneuver did not remain reset.');

        % Release controller reset before launching.
        writeCommand(v.controllerReset, 0);

        waitUntil(@() ~logical(readValue(v.resetApplied)), ...
            cfg.ResetTimeout_s, ...
            'Controller did not acknowledge reset release.');

        assert(plantIsReset(), ...
            'Maneuver left its reset condition before recording.');
        automation.verify_initial_conditions(variables, cfg);

        %% Start a uniquely named recording
        assert(~isfile(recordingFile), ...
            'Recording filename already exists.');

        set(recorder, 'BaseFileName', recordingFile);

        % Arguments: triggered recording=false, overwrite=false.
        invoke(recorder, 'Start', false, false);

        waitUntil(@recorderIsRunning, cfg.StartTimeout_s, ...
            'Recorder did not start.');

        %% Start the maneuver
        writeCommand(v.start,0);
        pause(cfg.CommandHold_s);
        writeCommand(v.start,1);
        writeCommand(v.controllerEnable,1);
        pause(cfg.CommandHold_s);
        writeCommand(v.start,0);

        waitUntil(@maneuverHasStarted, cfg.StartTimeout_s, ...
            'Maneuver failed to start.');

        %% Monitor the full maneuver duration
        runClock = tic;
        previousTime = readValue(v.time);

        while true
            requireMeasuring();

            assert(recorderIsRunning(), ...
                'Recorder stopped before run completion.');

            finalTime = readValue(v.time);
            finalState = readValue(v.state);

            assert(isfinite(finalTime), ...
                'Maneuver time is not finite.');

            assert(finalTime >= previousTime - cfg.ResetTolerance_s, ...
                'Maneuver time moved backwards during the run.');

            % Check duration before checking stopped state:
            % a normal end at the requested boundary can change state.
            if finalTime >= cfg.Duration_s
                break;
            end

            assert(finalState == 3, ...
                'Maneuver stopped before the requested duration.');

            assert(toc(runClock) <= cfg.RunTimeout_s, ...
                'Run timed out before reaching the requested duration.');

            previousTime = finalTime;
            pause(cfg.PollInterval_s);
        end

        %% Stop and finalize the recording
        stopManeuver();
        invoke(recorder, 'Stop');

        waitUntil(@() strcmp(get(recorder, 'State'), ...
            'RecordingState_Idling'), cfg.SaveTimeout_s, ...
            'Recorder did not finish stopping.');

        waitUntil(@() recordingWasSaved(recordingFile), ...
            cfg.SaveTimeout_s, ...
            'The expected recording was not reported and saved.');

        passed = true;
        successful = successful + 1;
        reason = "Completed duration and saved recording";

        fprintf('  SUCCESS: %.3f s; %d/%d complete.\n', ...
            finalTime, successful, cfg.RequiredRuns);

    catch ME
        reason = string(getReport(ME, 'extended', 'hyperlinks', 'off'));
        fprintf('  FAILED: %s\n', char(reason));
        % An invalid parameter write needs correction rather than retries.
        retryAllowed = false;

        % Check and recover the SCALEXIO application before discarding this attempt.
        try
            appState = automation.ensure_application_running(cfg);
            fprintf('  SCALEXIO application: %s (%d).\n', ...
                char(appState.InitialState), appState.InitialStateCode);
            if appState.Restarted
                retryAllowed = attempt < maxAttempts;
                reason = reason + ...
                    " | SCALEXIO application was stopped and restarted.";
            end
        catch appError
            retryAllowed = false;
            reason = reason + " | Application state recovery failed: " + ...
                string(appError.message);
            fprintf('  Application recovery warning: %s\n', ...
                appError.message);
        end

        % Preserve the failed attempt after application-state recovery.
        stoppedCleanly = stopAttempt();

        if ~stoppedCleanly
            reason = reason + ...
                " | Cleanup failed; batch stopped for inspection.";
        end
    end

    results(end+1,:) = {attempt, passed, finalTime, finalState, ...
        string(recordingFile), reason, toc(attemptClock)};

    writetable(results, logFile);

    % A connection/control failure may prevent a reliable automatic retry.
    if ~passed && (~stoppedCleanly || ~retryAllowed)
        break;
    end
end

fprintf('\nFinished: %d/%d successful runs.\n', ...
    successful, cfg.RequiredRuns);
fprintf('Attempt log: %s\n', logFile);

if successful < cfg.RequiredRuns
    warning('Batch ended before collecting all required successful runs.');
end

% Execute normal-exit cleanup before returning the results.
clear cleanupGuard

%% Local helpers
    function variable = findVariable(path)
        variable = invoke(variables, 'FindVariable', path);
        assert(~isempty(variable), ...
            'Could not resolve variable: %s', path);
    end

    function value = readValue(variable)
        value = double(get(variable, 'ValueConverted'));
        assert(isscalar(value), ...
            'Expected a scalar ControlDesk variable.');
    end

    function pulse(variable)
        % Establish a new command edge and then release the command.
        writeCommand(variable, 0);
        pause(cfg.CommandHold_s);
        writeCommand(variable, 1);
        pause(cfg.CommandHold_s);
        writeCommand(variable, 0);
    end

    function stopManeuver()
        writeCommand(v.controllerEnable,0);
        writeCommand(v.start, 0);
        pulse(v.stop);

        waitUntil(@() readValue(v.state) ~= 3, ...
            cfg.StartTimeout_s, ...
            'Maneuver did not leave running state after Stop.');
    end

    function yes = plantIsReset()
        requireMeasuring();
        yes = abs(readValue(v.time)) <= cfg.ResetTolerance_s && ...
            readValue(v.state) == 5;
    end

    function yes = recorderIsRunning()
        yes = strcmp(get(recorder, 'State'), ...
            'RecordingState_Running');
    end

    function yes = maneuverHasStarted()
        requireMeasuring();

        assert(recorderIsRunning(), ...
            'Recorder stopped while waiting for maneuver start.');

        yes = readValue(v.state) == 3 && ...
            readValue(v.time) > cfg.ResetTolerance_s;
    end

    function requireMeasuring()
        assert(logical(get(measurement, 'IsMeasuring')), ...
            'Measurement stopped or disconnected.');
    end

    function waitUntil(test, timeout_s, message)
        clock = tic;

        while ~test()
            if toc(clock) >= timeout_s
                error('%s', message);
            end
            pause(cfg.PollInterval_s);
        end
    end

    function yes = recordingWasSaved(expectedFile)
        yes = false;
        expectedFile = char(expectedFile);
        files = string(get(recorder, 'LastRecordedFiles'));

        if isempty(files)
            return;
        end

        [~, expectedName, expectedExtension] = fileparts(expectedFile);
        expectedName = [expectedName expectedExtension];
        expectedNormalized = replace(string(expectedFile), "/", "\");

        for fileIndex = 1:numel(files)
            sourceFile = char(replace(files(fileIndex), "/", "\"));
            [~, sourceName, sourceExtension] = fileparts(sourceFile);
            if ~strcmpi([sourceName sourceExtension], expectedName)
                continue;
            end

            if ~isfile(sourceFile)
                return;
            end
            sourceInfo = dir(sourceFile);
            if isempty(sourceInfo) || sourceInfo(1).bytes == 0
                return;
            end

            sourceNormalized = replace(string(sourceFile), "/", "\");
            if ~strcmpi(sourceNormalized, expectedNormalized)
                [copied, copyMessage] = copyfile(sourceFile, expectedFile, 'f');
                assert(copied, ...
                    'Cannot copy finalized recording to batch folder: %s', ...
                    copyMessage);
            end

            expectedInfo = dir(expectedFile);
            yes = ~isempty(expectedInfo) && ...
                expectedInfo(1).bytes == sourceInfo(1).bytes && ...
                expectedInfo(1).bytes > 0;
            return;
        end
    end

    function okay = stopAttempt()
        okay = true;

        try
            stopManeuver();
        catch stopError
            okay = false;
            fprintf('  Stop warning: %s\n', stopError.message);
        end

        try
            invoke(recorder, 'Stop');

            waitUntil(@() strcmp(get(recorder, 'State'), ...
                'RecordingState_Idling'), cfg.SaveTimeout_s, ...
                'Recorder cleanup timed out.');
        catch recorderError
            okay = false;
            fprintf('  Recorder warning: %s\n', recorderError.message);
        end
    end

end

function writeCommand(variable, value)
% ValueConverted takes a numeric 0/1, not a COM Boolean VARIANT.
try
    set(variable, 'ValueConverted', double(value));
catch ME
    name = '<unknown variable>';
    try
        name = char(get(variable, 'Name'));
    catch
    end
    wrapped = MException('ControlDesk:CommandWriteFailed', ...
        'Cannot write numeric %g to %s.ValueConverted: %s', ...
        double(value), name, ME.message);
    wrapped = addCause(wrapped, ME);
    throw(wrapped);
end
end

function guard = createCleanupGuard(startVar, stopVar, stateVar, resetVar, enableVar, ...
        recorder, hold_s, poll_s, stopTimeout_s, saveTimeout_s)
% Construct the callback outside the main function's shared workspace.
guard = onCleanup(@() cleanupControlDesk( ...
    startVar, stopVar, stateVar, resetVar, enableVar, recorder, ...
    hold_s, poll_s, stopTimeout_s, saveTimeout_s));
end

function cleanupControlDesk(startVar, stopVar, stateVar, resetVar, enableVar, ...
        recorder, hold_s, poll_s, stopTimeout_s, saveTimeout_s)
% Standalone cleanup: arguments stay alive even when the caller exits.
disableController(enableVar);
try
    writeCommand(startVar, 0);
    writeCommand(stopVar, 0);
    pause(hold_s);
    writeCommand(stopVar, 1);
    pause(hold_s);
    writeCommand(stopVar, 0);
    stopClock = tic;
    while double(get(stateVar, 'ValueConverted')) == 3
        if toc(stopClock) >= stopTimeout_s
            error('ControlDesk:CleanupStopTimeout', ...
                'Maneuver did not leave running state during cleanup.');
        end
        pause(poll_s);
    end
catch ME
    fprintf('  Stop warning: %s\n', ME.message);
end

try
    invoke(recorder, 'Stop');
    saveClock = tic;
    while ~strcmp(get(recorder, 'State'), 'RecordingState_Idling')
        if toc(saveClock) >= saveTimeout_s
            error('ControlDesk:CleanupRecorderTimeout', ...
                'Recorder cleanup timed out.');
        end
        pause(poll_s);
    end
catch ME
    fprintf('  Recorder warning: %s\n', ME.message);
end

try
    writeCommand(resetVar, 1);
catch ME
    fprintf('Cleanup reset warning: %s\n', ME.message);
end
end


function guard = createEnableGuard(enableVar)
guard = onCleanup(@() disableController(enableVar));
end

function disableController(enableVar)
try
    writeCommand(enableVar,0);
catch ME
    fprintf('Cleanup controller disable warning: %s\n',ME.message);
end
end

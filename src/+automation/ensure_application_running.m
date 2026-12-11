function report = ensure_application_running(cfg)
%ENSURE_APPLICATION_RUNNING Check SCALEXIO state and start it if stopped.

assert(cfg.BenchSafe, ...
    'Bench safety must be confirmed before application recovery.');

script = fullfile(cfg.ProjectRoot, 'src', '+automation', ...
    'platform_manager.py');
assert(isfile(cfg.PythonExe), 'Missing Python executable.');
assert(isfile(script), 'Python manager missing.');

statusCommand = sprintf('"%s" -u "%s" status --app "%s"', ...
    cfg.PythonExe, script, cfg.AppPath);
[stateCode, stateName, output] = queryApplicationState(statusCommand);
initialCode = stateCode;
initialName = stateName;
restarted = false;

if stateCode == 2
    fprintf('SCALEXIO application is stopped; starting it before attempt cleanup.\n');
    startCommand = sprintf( ...
        '"%s" -u "%s" start --app "%s" --confirm-bench-safe', ...
        cfg.PythonExe, script, cfg.AppPath);
    [startStatus, startOutput] = system(startCommand, '-echo');
    assert(startStatus == 0, ...
        'SCALEXIO application start failed: %s', startOutput);
    restarted = true;
    [stateCode, stateName, output] = queryApplicationState(statusCommand);
end

assert(stateCode == 1, ...
    'Expected SCALEXIO application to be running after recovery; state is %s (%d). Status output: %s', ...
    stateName, stateCode, output);

report = struct('InitialState', string(initialName), ...
    'InitialStateCode', initialCode, 'FinalState', string(stateName), ...
    'FinalStateCode', stateCode, 'Restarted', restarted);
end

function [stateCode, stateName, output] = queryApplicationState(command)
[status, output] = system(command, '-echo');
assert(status == 0, ...
    'SCALEXIO application status query failed: %s', output);

tokens = regexp(output, ...
    'Application state:\s*([A-Za-z]+)\s*\((\d+)\)', 'tokens');
assert(isscalar(tokens), ...
    'Could not identify a single SCALEXIO application state: %s', output);
stateName = tokens{1}{1};
stateCode = str2double(tokens{1}{2});
assert(isfinite(stateCode), ...
    'SCALEXIO application state code is invalid: %s', output);
end
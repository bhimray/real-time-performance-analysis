function output = reload_application(cfg)
assert(cfg.BenchSafe,'Bench safety must be confirmed in batch_config.');
assert(isfile(cfg.AppPath),'Missing SDF file.');
assert(isfile(cfg.PythonExe),'Missing Python executable.');
script=fullfile(cfg.ProjectRoot,'src','+automation','platform_manager.py');
assert(isfile(script),'Python manager missing.');
cmd = sprintf( ...
    '"%s" -u "%s" reload --app "%s" --confirm-bench-safe', ...
    cfg.PythonExe, script, cfg.AppPath);

fprintf('Reloading SCALEXIO application...\n');

[status, output] = system(cmd, '-echo');

assert(status == 0, ...
    'SCALEXIO application reload failed.');
end

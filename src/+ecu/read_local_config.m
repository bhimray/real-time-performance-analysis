function [config, configFile] = read_local_config(projectRoot, required)
%READ_LOCAL_CONFIG Read this computer's profile and resolve project paths.
if nargin < 2
    required = true;
end

config = struct();
configFolder = fullfile(projectRoot, 'config');
computerName = lower(strtrim(getenv('COMPUTERNAME')));
configFile = fullfile(configFolder, ['local.' computerName '.json']);

% An account profile also works when the computer name is unavailable.
account = lower(strtrim(getenv('USERNAME')));
accountFile = fullfile(configFolder, ['local.account.' account '.json']);
if ~isfile(configFile) && ~isempty(account) && isfile(accountFile)
    configFile = accountFile;
end

% Keep existing checkouts with only local.json working.
profiles = dir(fullfile(configFolder, 'local.*.json'));
if isempty(setdiff({profiles(~[profiles.isdir]).name}, {'local.example.json'}))
    configFile = fullfile(configFolder, 'local.json');
end

if ~isfile(configFile)
    if required
        error('ecu:LocalConfig', 'Local settings for "%s" are missing. Expected %s.', ...
            computerName, configFile);
    end
    configFile = '';
    return
end

config = jsondecode(fileread(configFile));
pathFields = {'acados_root', 'casadi_root', 'mingw_root', ...
    'external_build_root', 'external_results_root', 'data_root', 'cmake_executable'};
for index = 1:numel(pathFields)
    field = pathFields{index};
    if isfield(config, field)
        config.(field) = resolve_path(projectRoot, config.(field));
    end
end

if isfield(config, 'tool_paths')
    toolPaths = cellstr(string(config.tool_paths));
    config.tool_paths = cellfun(@(value) resolve_path(projectRoot, value), ...
        toolPaths, 'UniformOutput', false);
end
end

function value = resolve_path(projectRoot, value)
value = char(value);
absolute = ~isempty(regexp(value, '^(?:[A-Za-z]:[/\\]|[/\\]{2})', 'once')) ...
    || (~ispc && startsWith(value, '/'));
if ~isempty(value) && ~absolute
    value = fullfile(projectRoot, value);
end
end

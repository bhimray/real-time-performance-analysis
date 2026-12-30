function makeInfo = rtwmakecfg()
%RTWMAKECFG Register only the dedicated Gate A solver and Linux dependencies.
folder = fileparts(mfilename('fullpath'));
manifestFile = fullfile(folder, 'gate_target_registration.json');
assert(isfile(manifestFile), 'ecu:s4:GateRegistration', ...
    'Gate target registration is missing.');
registration = jsondecode(fileread(manifestFile));
assert(strcmp(registration.target, 'SCALEXIO_LNX64'), ...
    'ecu:s4:GateRegistration', 'Expected SCALEXIO Linux registration.');
sources = cellstr(string(registration.sources));
headers = cellstr(string(registration.headers));
destinations = string(registration.header_destinations);
libraries = cellstr(string(registration.libraries));
assert(numel(libraries) == 3 && all(endsWith(string(libraries), '.a')) && ...
    all(cellfun(@isfile, [sources(:); headers(:); libraries(:)])), ...
    'ecu:s4:GateDependencies', 'Missing or invalid Linux target dependencies.');
makeInfo.includePath = cellstr(string(registration.include_dirs)).';
makeInfo.sourcePath = unique(cellfun(@fileparts, sources, ...
    'UniformOutput', false), 'stable').';
[~, names, extensions] = cellfun(@fileparts, sources, 'UniformOutput', false);
makeInfo.sources = strcat(names, extensions).';
makeInfo.linkLibsObjs = {};
assert(exist('dsrt_addfiles', 'file') ~= 0, 'ecu:s4:GateDSRT', ...
    'Use this hook for dSPACE target code generation only.');
for index = 1:numel(headers)
    % Avoid shadowing the standard math.h, following the existing SCALEXIO hook.
    if endsWith(replace(string(headers{index}), '\', '/'), '/acados/utils/math.h')
        continue
    end
    if destinations(index) == ""
        dsrt_addfiles(headers(index), 'FileType', 'HeaderFile');
    else
        dsrt_addfiles(headers(index), 'Destination', char(destinations(index)));
    end
end
dsrt_addfiles(libraries, 'FileType', 'Binary', 'Platform', 'SCALEXIO_LNX64');
end


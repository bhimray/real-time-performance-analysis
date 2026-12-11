function makeInfo = rtwmakecfg_scalexio()
%RTWMAKECFG_SCALEXIO Register the generated controller for SCALEXIO Linux.
% build_scalexio installs this as c_generated_code/rtwmakecfg.m.
% Simulink discovers that installed entry point beside the Windows MEX.
% Call the installed hook during DSRT/SIC code generation.

output = fileparts(fileparts(mfilename('fullpath')));
% Recheck at hook execution time: model callbacks may have changed the path.
select_controller_target('SCALEXIO',Root=fileparts(output),CheckOnly=true);
manifestFile = fullfile(output, 'registration_manifest.json');
assert(isfile(manifestFile), 'ecu:SCALEXIORegistration', ...
    'Registration is missing or the build failed. Run build_scalexio.');
registration = jsondecode(fileread(manifestFile));
assert(registration.schema_version == 1 && strcmp(registration.target, 'SCALEXIO_LNX64'), ...
    'ecu:SCALEXIORegistration', 'Expected a SCALEXIO_LNX64 registration manifest.');
sources = cellstr(string(registration.sources));
headers = cellstr(string(registration.headers));
destinations = cellstr(string(registration.header_destinations));
libraries = cellstr(string(registration.libraries));
assert(numel(libraries) == 3 && all(endsWith(string(libraries),'.a')) && ...
    ~any(contains(lower(string(libraries)),["buildveos","/host/","\host\"]),'all'), ...
    'ecu:SCALEXIOTargetLibraries','Only the three SCALEXIO Linux archives may be registered.');
includeDirs = cellstr(string(registration.include_dirs));
assert(all(cellfun(@isfile, [sources(:); headers(:); libraries(:)])) && ...
    all(cellfun(@isfolder, includeDirs)), 'ecu:SCALEXIORegistration', ...
    'A registered dependency is missing. Run build_scalexio.');
assert(numel(headers) == numel(destinations), 'ecu:SCALEXIORegistration', ...
    'Each header needs its package destination.');
assert(~any(contains(sources, 'sfunction')), 'ecu:SCALEXIORegistration', ...
    'Simulink owns the S-function wrapper registration.');
[~, headerNames] = cellfun(@fileparts, headers, 'UniformOutput', false);
assert(numel(unique(lower(string(headerNames)))) == numel(headers), ...
    'ecu:SCALEXIORegistration', 'Duplicate physical header basenames require review.');

%% Supply solver sources exactly once through the Simulink dependency API
makeInfo.includePath = includeDirs(:).';
makeInfo.sourcePath = unique(cellfun(@fileparts, sources, 'UniformOutput', false), 'stable').';
[~, names, extensions] = cellfun(@fileparts, sources, 'UniformOutput', false);
makeInfo.sources = strcat(names, extensions).';
% Target libraries are registered below with an explicit DSRT platform.
% This prevents Linux archives from entering Windows host simulation links.
makeInfo.linkLibsObjs = {};
assert(exist('dsrt_addfiles', 'file') ~= 0, 'ecu:SCALEXIODSRT', ...
    'The SCALEXIO hook requires the installed dSPACE DSRT interface.');

%% Register headers while preserving package destinations

headerPaths = replace(string(headers(:)), "\", "/");
headerDestinations = string(destinations(:));

% Exclude acados/utils/math.h from direct registration
isAcadosMath = endsWith( ...
    lower(headerPaths), "/acados/utils/math.h");

safeHeaders = headers(~isAcadosMath);
safeDestinations = headerDestinations(~isAcadosMath);

uniqueDestinations = unique(safeDestinations, 'stable');

for k = 1:numel(uniqueDestinations)

    destination = uniqueDestinations(k);
    selectedHeaders = safeHeaders( ...
        safeDestinations == destination);

    if destination == ""

        dsrt_addfiles( ...
            selectedHeaders, ...
            'FileType', 'HeaderFile');

    else

        % Destination must not be combined with FileType
        dsrt_addfiles( ...
            selectedHeaders, ...
            'Destination', char(destination));

    end
end
dsrt_addfiles(libraries, 'FileType', 'Binary', 'Platform', 'SCALEXIO_LNX64');
fprintf('[SCALEXIO] Registered %d solver sources, %d headers, and %d Linux libraries.\n', ...
    numel(sources), numel(headers), numel(libraries));
end

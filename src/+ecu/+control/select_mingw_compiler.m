function fingerprint = select_mingw_compiler(localConfig, requiredVersion)
%SELECT_MINGW_COMPILER Find and explicitly select the project's Windows tools.
%
% An explicit localConfig.mingw_root is authoritative.
% Otherwise inspect MATLAB's environment, current-release
% support package and detected tools.
%
% Supports MATLAB-installed MinGW and dSPACE MinGW.
%
% The compiler version must match the existing native
% acados library build.
%
% Never fall back to Microsoft Visual C++ or an
% unverified GCC version.

assert(ispc, 'ecu:CompilerPlatform', ...
    'This compiler policy requires Windows MinGW.');

requiredVersion = char(requiredVersion);

%% 1. Discover compiler installations

roots = {};

explicitRoot = isfield(localConfig, 'mingw_root') ...
    && strlength(string(localConfig.mingw_root)) > 0;

if explicitRoot

    roots = {char(localConfig.mingw_root)};

else

    roots{end + 1} = getenv('MW_MINGW64_LOC');

    roots{end + 1} = fullfile( ...
        getenv('ProgramData'), ...
        'MATLAB', ...
        'SupportPackages', ...
        ['R', version('-release')], ...
        '3P.instrset', ...
        'mingw_w64.instrset');

    try

        available = mex.getCompilerConfigurations( ...
            'C', 'Installed');

    catch

        % A stale MATLAB detection cache must not
        % hide a runnable compiler installation.

        available = [];

    end

    for index = 1:numel(available)

        if contains(available(index).Name, ...
                'MinGW', IgnoreCase=true)

            roots{end + 1} = ...
                char(available(index).Location); %#ok<AGROW>

        end

    end

end

roots = unique( ...
    roots(~cellfun(@isempty, roots)), ...
    'stable');

attempts = {};

selectedRoot = '';

%% 2. Validate candidate compiler installations

for index = 1:numel(roots)

    root = roots{index};

    try

        assert(~contains(root, '"') ...
            && ~contains(root, newline), ...
            'Compiler path contains unsupported characters.');

        gcc = fullfile(root, 'bin', 'gcc.exe');

        gpp = fullfile(root, 'bin', 'g++.exe');

        assert(isfile(gcc) && isfile(gpp), ...
            'Both bin/gcc.exe and bin/g++.exe must exist.');

        %% Verify GCC and G++ versions

        gccVersion = query_tool(gcc, '-dumpfullversion');

        gppVersion = query_tool(gpp, '-dumpfullversion');

        assert(strcmp(gccVersion, requiredVersion) ...
            && strcmp(gppVersion, requiredVersion), ...
            ['Required GCC/G++ %s; ' ...
             'found GCC %s and G++ %s.'], ...
            requiredVersion, ...
            gccVersion, ...
            gppVersion);

        %% Verify target architecture

        target = query_tool(gcc, '-dumpmachine');

        cppTarget = query_tool(gpp, '-dumpmachine');

        assert(strcmp(target, 'x86_64-w64-mingw32') ...
            && strcmp(target, cppTarget), ...
            'Both tools must target x86_64-w64-mingw32.');

        %% Record canonical compiler installation path

        selectedRoot = char( ...
            java.io.File(root).getCanonicalPath());

        break;

    catch failure

        attempts{end + 1} = sprintf( ...
            '%s: %s', root, failure.message); %#ok<AGROW>

    end

end

assert(~isempty(selectedRoot), ...
    'ecu:MinGWUnavailable', ...
    ['Required MinGW GCC/G++ %s was not found ' ...
     'or could not run.\n' ...
     'Install the supported compiler or set ' ...
     'mingw_root in config/local.json.\n%s'], ...
    requiredVersion, ...
    strjoin(attempts, newline));

%% 3. Resolve Windows short path for MATLAB MEX detection

% MATLAB R2024b may fail to detect the dSPACE compiler
% when MW_MINGW64_LOC contains a long path with spaces.
%
% Keep selectedRoot as the canonical compiler identity.
% Use detectionRoot specifically for MEX detection.

[status, detectionRoot] = system(sprintf( ...
    'for %%I in ("%s") do @echo %%~sI', ...
    selectedRoot));

assert(status == 0, ...
    'ecu:MinGWShortPathFailed', ...
    'Could not resolve compiler short path: %s', ...
    selectedRoot);

detectionRoot = strtrim(detectionRoot);

assert(isfolder(detectionRoot), ...
    'ecu:MinGWShortPathFailed', ...
    'Invalid compiler detection directory: %s', ...
    detectionRoot);

assert(isfile(fullfile(detectionRoot, 'bin', 'gcc.exe')) ...
    && isfile(fullfile(detectionRoot, 'bin', 'g++.exe')), ...
    'ecu:MinGWShortPathFailed', ...
    'Compiler executables are missing from detection path.');

% Confirm that the short path and canonical path
% identify the same compiler installation.

assert(strcmpi( ...
    char(java.io.File(detectionRoot).getCanonicalPath()), ...
    selectedRoot), ...
    'ecu:MinGWPathMismatch', ...
    'Compiler detection path does not match selected compiler.');

%% 4. Configure MATLAB compiler detection

setenv('MW_MINGW64_LOC', detectionRoot);

% Prioritize the selected compiler in PATH.
% Remove duplicate PATH entries.

entries = [ ...
    string(fullfile(detectionRoot, 'bin')); ...
    split(string(getenv('PATH')), pathsep)];

entries = entries(strlength(entries) > 0);

[~, first] = unique(lower(entries), 'stable');

setenv('PATH', char(strjoin(entries(first), pathsep)));

fprintf('\n========================================\n');
fprintf('MinGW compiler configuration\n');
fprintf('========================================\n');
fprintf('Required version: %s\n', requiredVersion);
fprintf('GCC version:      %s\n', gccVersion);
fprintf('G++ version:      %s\n', gppVersion);
fprintf('Target:           %s\n', target);
fprintf('Canonical root:   %s\n', selectedRoot);
fprintf('Detection root:   %s\n', detectionRoot);
fprintf('========================================\n');

%% 5. Locate MATLAB MEX options

optionsFolder = fullfile( ...
    matlabroot, ...
    'bin', ...
    'win64', ...
    'mexopts');

assert(isfile(fullfile(optionsFolder, 'mingw64.xml')), ...
    'ecu:MinGWMexOptionsMissing', ...
    'MATLAB MinGW C options file not found.');

assert(isfile(fullfile(optionsFolder, 'mingw64_g++.xml')), ...
    'ecu:MinGWMexOptionsMissing', ...
    'MATLAB MinGW C++ options file not found.');

%% 6. Select C and C++ compiler configurations

select_language( ...
    'C', ...
    'mingw64.xml', ...
    selectedRoot, ...
    optionsFolder, ...
    requiredVersion);

select_language( ...
    'C++', ...
    'mingw64_g++.xml', ...
    selectedRoot, ...
    optionsFolder, ...
    requiredVersion);

%% 7. Retrieve selected MATLAB compilers

c = mex.getCompilerConfigurations( ...
    'C', 'Selected');

cpp = mex.getCompilerConfigurations( ...
    'C++', 'Selected');

assert(compiler_matches(c, selectedRoot, requiredVersion), ...
    'ecu:MinGWSelectionFailed', ...
    'Selected MATLAB C compiler does not match required GCC.');

assert(compiler_matches(cpp, selectedRoot, requiredVersion), ...
    'ecu:MinGWSelectionFailed', ...
    'Selected MATLAB C++ compiler does not match required G++.');

%% 8. Record compiler fingerprint

fingerprint = struct();

fingerprint.family = 'MinGW-w64';

fingerprint.version = gccVersion;

fingerprint.root = selectedRoot;

fingerprint.detection_root = detectionRoot;

fingerprint.target = target;

fingerprint.c = describe_compiler( ...
    c, ...
    fullfile(selectedRoot, 'bin', 'gcc.exe'));

fingerprint.cpp = describe_compiler( ...
    cpp, ...
    fullfile(selectedRoot, 'bin', 'g++.exe'));

fingerprint.selection_policy = ...
    'Explicit MinGW C and C++; no MSVC fallback';

fingerprint.checked_utc = char( ...
    datetime('now', 'TimeZone', 'UTC'));

%% 9. Display successful configuration

fprintf('\nMATLAB compiler selection successful.\n');

fprintf('C compiler:   %s (%s)\n', ...
    c.Name, c.Version);

fprintf('C++ compiler: %s (%s)\n', ...
    cpp.Name, cpp.Version);

fprintf('MW_MINGW64_LOC: %s\n\n', ...
    getenv('MW_MINGW64_LOC'));

end


%% LOCAL FUNCTION 1: Execute compiler command

function output = query_tool(executable, option)
%QUERY_TOOL Execute the exact compiler executable.

[status, output] = system(sprintf( ...
    '"%s" %s', executable, option));

assert(status == 0, ...
    'Compiler command failed: %s %s', ...
    executable, option);

output = strtrim(output);

end


%% LOCAL FUNCTION 2: Select MATLAB language compiler

function select_language( ...
    language, ...
    optionsName, ...
    root, ...
    optionsFolder, ...
    requiredVersion)

%SELECT_LANGUAGE Change the language default only
% when the currently selected compiler is incorrect.

selected = mex.getCompilerConfigurations( ...
    language, 'Selected');

matches = compiler_matches( ...
    selected, root, requiredVersion);

if ~matches

    fprintf('Selecting MinGW compiler for %s...\n', ...
        language);

    try

        mex( ...
            ['-setup:', ...
            fullfile(optionsFolder, optionsName)], ...
            language);

    catch failure

        error('ecu:MinGWSelectionFailed', ...
            ['Could not select MinGW for %s.\n' ...
             'Compiler root: %s\n' ...
             'Detection root: %s\n' ...
             'MATLAB error: %s'], ...
            language, ...
            root, ...
            getenv('MW_MINGW64_LOC'), ...
            failure.message);

    end

else

    fprintf('Correct MinGW compiler already selected for %s.\n', ...
        language);

end

selected = mex.getCompilerConfigurations( ...
    language, 'Selected');

assert(compiler_matches( ...
    selected, root, requiredVersion), ...
    'ecu:MinGWSelectionFailed', ...
    'MinGW selection did not take effect for %s.', ...
    language);

end


%% LOCAL FUNCTION 3: Verify selected compiler identity

function matches = compiler_matches( ...
    selected, root, requiredVersion)

%COMPILER_MATCHES Verify compiler family, version
% and canonical installation path.

matches = false;

if numel(selected) ~= 1

    return

end

if ~contains(selected.Name, ...
        'MinGW', IgnoreCase=true)

    return

end

if ~strcmp(char(selected.Version), requiredVersion)

    return

end

if isempty(selected.Location)

    return

end

try

    actualRoot = char( ...
        java.io.File( ...
            selected.Location).getCanonicalPath());

    expectedRoot = char( ...
        java.io.File(root).getCanonicalPath());

    matches = strcmpi(actualRoot, expectedRoot);

catch

    matches = false;

end

end


%% LOCAL FUNCTION 4: Record compiler details

function record = describe_compiler(compiler, executable)
%DESCRIBE_COMPILER Retain actual MEX flags required by A9.

record = struct();

record.name = compiler.Name;

record.version = compiler.Version;

record.location = compiler.Location;

record.executable = executable;

record.executable_sha256 = ...
    ecu.logging.file_sha256(executable);

record.mex_options_file = compiler.MexOpt;

record.mex_options_sha256 = ...
    ecu.logging.file_sha256(compiler.MexOpt);

record.compiler_flags = ...
    compiler.Details.CompilerFlags;

record.optimization_flags = ...
    compiler.Details.OptimizationFlags;

record.linker_flags = ...
    compiler.Details.LinkerFlags;

record.linker_optimization_flags = ...
    compiler.Details.LinkerOptimizationFlags;

end
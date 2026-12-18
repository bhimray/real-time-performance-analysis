function record = check_acados_toolchain(acadosRoot, compiler, options)
%CHECK_ACADOS_TOOLCHAIN Validate existing native acados libraries.
%
% Supports:
%   1. Standard acados source/build/install layout.
%   2. Separate CMake build and installation directories.
%
% Existing calls remain supported:
%
%   record = ecu.control.check_acados_toolchain(acadosRoot);
%
%   record = ecu.control.check_acados_toolchain( ...
%       acadosRoot, compiler);
%
% Separate build layout:
%
%   record = ecu.control.check_acados_toolchain( ...
%       acadosRoot, [], ...
%       BuildRoot=hostBuild, ...
%       InstallRoot=hostInstall);

arguments
    acadosRoot (1,1) string

    compiler = []

    options.BuildRoot (1,1) string = ""

    options.InstallRoot (1,1) string = ""
end

%% 1. Resolve directories

acadosRoot = char(acadosRoot);

if strlength(options.BuildRoot) == 0

    buildRoot = fullfile(acadosRoot, 'build');

else

    buildRoot = char(options.BuildRoot);

end

if strlength(options.InstallRoot) == 0

    installRoot = acadosRoot;

else

    installRoot = char(options.InstallRoot);

end

libraryRoot = fullfile(installRoot, 'lib');

includeRoot = fullfile(installRoot, 'include');

cacheFile = fullfile(buildRoot, 'CMakeCache.txt');

%% 2. Validate directories

assert(isfolder(acadosRoot), ...
    'ecu:AcadosSourceMissing', ...
    'Missing acados source directory: %s', acadosRoot);

assert(isfolder(buildRoot), ...
    'ecu:AcadosBuildMissing', ...
    'Missing acados build directory: %s', buildRoot);

assert(isfolder(libraryRoot), ...
    'ecu:AcadosLibraryMissing', ...
    'Missing acados library directory: %s', libraryRoot);

assert(isfolder(includeRoot), ...
    'ecu:AcadosIncludeMissing', ...
    'Missing acados include directory: %s', includeRoot);

assert(isfile(cacheFile), ...
    'ecu:AcadosToolchainUnknown', ...
    'Missing acados CMake cache: %s', cacheFile);

%% 3. Read CMake cache

cache = fileread(cacheFile);

record = struct();

record.acados_root = acadosRoot;

record.build_root = buildRoot;

record.install_root = installRoot;

record.library_root = libraryRoot;

record.include_root = includeRoot;

record.cache_file = cacheFile;

record.cache_sha256 = ...
    ecu.logging.file_sha256(cacheFile);

record.generator = cache_value( ...
    cache, 'CMAKE_GENERATOR', true);

record.c_compiler = cache_value( ...
    cache, 'CMAKE_C_COMPILER', false);

record.cpp_compiler = cache_value( ...
    cache, 'CMAKE_CXX_COMPILER', false);

record.build_type = cache_value( ...
    cache, 'CMAKE_BUILD_TYPE', false);

record.c_flags = cache_value( ...
    cache, 'CMAKE_C_FLAGS', false);

record.release_c_flags = cache_value( ...
    cache, 'CMAKE_C_FLAGS_RELEASE', false);

record.blasfeo_target = cache_value( ...
    cache, 'BLASFEO_TARGET', false);

record.hpipm_target = cache_value( ...
    cache, 'HPIPM_TARGET', false);

record.openmp = cache_value( ...
    cache, 'ACADOS_WITH_OPENMP', false);

record.cmake_source_root = cache_value( ...
    cache, 'CMAKE_HOME_DIRECTORY', true);

record.cmake_install_root = cache_value( ...
    cache, 'CMAKE_INSTALL_PREFIX', false);

%% 4. Validate source and installation provenance

assert(strcmpi( ...
    normalize_path(record.cmake_source_root), ...
    normalize_path(acadosRoot)), ...
    'ecu:AcadosSourceMismatch', ...
    ['Existing CMake build belongs to a different ' ...
     'acados source directory.\n' ...
     'Configured source: %s\n' ...
     'CMake source:      %s'], ...
    acadosRoot, record.cmake_source_root);

if ~isempty(record.cmake_install_root)

    assert(strcmpi( ...
        normalize_path(record.cmake_install_root), ...
        normalize_path(installRoot)), ...
        'ecu:AcadosInstallMismatch', ...
        ['CMake installation directory differs from ' ...
         'the requested installation.\n' ...
         'Requested: %s\n' ...
         'CMake:     %s'], ...
        installRoot, record.cmake_install_root);

end

%% 5. Validate generator

assert(contains(record.generator, 'MinGW'), ...
    'ecu:AcadosCompilerMismatch', ...
    ['Existing acados cache uses %s; ' ...
     'this project requires MinGW.'], ...
    record.generator);

%% 6. Read C compiler metadata

compilerFiles = dir(fullfile( ...
    buildRoot, ...
    'CMakeFiles', ...
    '**', ...
    'CMakeCCompiler.cmake'));

assert(~isempty(compilerFiles), ...
    'ecu:AcadosToolchainUnknown', ...
    'No CMake C compiler metadata found in: %s', ...
    buildRoot);

versions = {};

compilerPaths = {};

compilerIDs = {};

for index = 1:numel(compilerFiles)

    metadataFile = fullfile( ...
        compilerFiles(index).folder, ...
        compilerFiles(index).name);

    metadata = fileread(metadataFile);

    token = regexp( ...
        metadata, ...
        'set\(CMAKE_C_COMPILER_VERSION "([^"]+)"\)', ...
        'tokens', 'once');

    if ~isempty(token)

        versions{end + 1} = token{1}; %#ok<AGROW>

    end

    token = regexp( ...
        metadata, ...
        'set\(CMAKE_C_COMPILER "([^"]+)"\)', ...
        'tokens', 'once');

    if ~isempty(token)

        compilerPaths{end + 1} = ...
            normalize_path(token{1}); %#ok<AGROW>

    end

    token = regexp( ...
        metadata, ...
        'set\(CMAKE_C_COMPILER_ID "([^"]+)"\)', ...
        'tokens', 'once');

    if ~isempty(token)

        compilerIDs{end + 1} = token{1}; %#ok<AGROW>

    end

    record.compiler_metadata(index).file = metadataFile;

    record.compiler_metadata(index).sha256 = ...
        ecu.logging.file_sha256(metadataFile);

end

versions = unique(versions);

compilerPaths = unique(compilerPaths);

compilerIDs = unique(compilerIDs);

assert(numel(versions) == 1, ...
    'ecu:AcadosToolchainUnknown', ...
    ['No unique compiler version found in the ' ...
     'existing acados CMake metadata.']);

assert(numel(compilerPaths) == 1, ...
    'ecu:AcadosToolchainUnknown', ...
    'No unique C compiler path found in CMake metadata.');

assert(numel(compilerIDs) == 1 && ...
    strcmp(compilerIDs{1}, 'GNU'), ...
    'ecu:AcadosCompilerMismatch', ...
    'Existing CMake metadata does not identify GNU GCC.');

record.compiler_version = versions{1};

record.compiler_id = compilerIDs{1};

%% 7. Resolve actual compiler path

% Some toolchain files define CMAKE_C_COMPILER directly
% without storing it in CMakeCache.txt.

if isempty(record.c_compiler)

    record.c_compiler = compilerPaths{1};

else

    assert(strcmpi( ...
        normalize_path(record.c_compiler), ...
        compilerPaths{1}), ...
        'ecu:AcadosCompilerMismatch', ...
        'CMake cache and compiler metadata disagree.');

end

record.compiler_root = fileparts( ...
    fileparts(record.c_compiler));

%% 8. Read C++ compiler metadata if available

cppFiles = dir(fullfile( ...
    buildRoot, ...
    'CMakeFiles', ...
    '**', ...
    'CMakeCXXCompiler.cmake'));

cppVersions = {};

cppPaths = {};

for index = 1:numel(cppFiles)

    metadataFile = fullfile( ...
        cppFiles(index).folder, ...
        cppFiles(index).name);

    metadata = fileread(metadataFile);

    token = regexp( ...
        metadata, ...
        'set\(CMAKE_CXX_COMPILER_VERSION "([^"]+)"\)', ...
        'tokens', 'once');

    if ~isempty(token)

        cppVersions{end + 1} = token{1}; %#ok<AGROW>

    end

    token = regexp( ...
        metadata, ...
        'set\(CMAKE_CXX_COMPILER "([^"]+)"\)', ...
        'tokens', 'once');

    if ~isempty(token)

        cppPaths{end + 1} = ...
            normalize_path(token{1}); %#ok<AGROW>

    end

end

cppVersions = unique(cppVersions);

cppPaths = unique(cppPaths);

record.cpp_compiler_version = '';

if ~isempty(cppVersions)

    assert(numel(cppVersions) == 1, ...
        'ecu:AcadosToolchainUnknown', ...
        'Multiple C++ compiler versions found.');

    record.cpp_compiler_version = cppVersions{1};

end

if ~isempty(cppPaths)

    assert(numel(cppPaths) == 1, ...
        'ecu:AcadosToolchainUnknown', ...
        'Multiple C++ compiler paths found.');

    if isempty(record.cpp_compiler)

        record.cpp_compiler = cppPaths{1};

    else

        assert(strcmpi( ...
            normalize_path(record.cpp_compiler), ...
            cppPaths{1}), ...
            'ecu:AcadosCompilerMismatch', ...
            'CMake C++ compiler metadata disagrees.');

    end

end

%% 9. Validate selected compiler if supplied

if ~isempty(compiler)

    assert(strcmp( ...
        record.compiler_version, ...
        compiler.version), ...
        'ecu:AcadosCompilerMismatch', ...
        'Selected GCC %s does not match native acados GCC %s.', ...
        compiler.version, record.compiler_version);

    if ~isempty(record.cpp_compiler_version)

        assert(strcmp( ...
            record.cpp_compiler_version, ...
            compiler.version), ...
            'ecu:AcadosCompilerMismatch', ...
            'Selected G++ does not match CMake C++ version.');

    end

end

%% 10. Validate installed native libraries

names = { ...
    'acados.lib', ...
    'hpipm.lib', ...
    'blasfeo.lib'};

for index = 1:numel(names)

    file = fullfile(libraryRoot, names{index});

    assert(isfile(file), ...
        'ecu:AcadosLibraryMissing', ...
        'Missing native library: %s', file);

    info = dir(file);

    assert(info.bytes > 0, ...
        'ecu:AcadosLibraryMissing', ...
        'Native library is empty: %s', file);

    record.libraries(index).name = names{index};

    record.libraries(index).file = file;

    record.libraries(index).bytes = info.bytes;

    record.libraries(index).sha256 = ...
        ecu.logging.file_sha256(file);

end

%% 11. Record provenance limitations

record.evidence_note = [ ...
    'CMake provenance checked; installed library bytes hashed. ' ...
    'CMake metadata alone does not prove binary build identity.'];

end


%% LOCAL FUNCTION 1: Read CMake cache entry

function value = cache_value(cache, name, required)
%CACHE_VALUE Read a named CMake cache entry.

if nargin < 3

    required = true;

end

entry = regexp( ...
    cache, ...
    ['(?m)^', name, ':[^=\r\n]*=[^\r\n]*'], ...
    'match', 'once');

if isempty(entry)

    assert(~required, ...
        'ecu:AcadosToolchainUnknown', ...
        'Missing CMake entry: %s', name);

    value = '';

    return

end

separator = find(entry == '=', 1, 'first');

value = entry(separator + 1:end);

end


%% LOCAL FUNCTION 2: Normalize Windows paths

function value = normalize_path(value)

value = char(value);

value = strtrim(value);

value = strrep(value, '\', '/');

value = regexprep(value, '/+$', '');

end
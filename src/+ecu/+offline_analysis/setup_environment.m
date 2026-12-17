function environment = setup_environment(projectRoot, config)
%SETUP_ENVIRONMENT Activate installed tools without changing local settings.
% Prefer valid configured paths; fall back to this machine's SDV installation.
local = ecu.read_local_config(projectRoot);
acadosRoot = char(local.acados_root);
if ~isfile(fullfile(acadosRoot,'interfaces','acados_matlab_octave','AcadosOcp.m'))
    acadosRoot = fullfile(getenv('LOCALAPPDATA'),'SDV','dependencies','acados','v0.5.4');
end
casadiRoot = char(local.casadi_root);
if ~isfolder(fullfile(casadiRoot,'+casadi'))
    casadiRoot = fullfile(acadosRoot,'external','casadi-matlab');
end
assert(isfolder(fullfile(casadiRoot,'+casadi')),'CasADi installation not found.');
% A batch can call setup once per recording. Remove duplicate entries before
% invoking external tools so PATH does not grow with every recording.
set_unique_path(strings(0, 1));
gitExecutable = fullfile(getenv('ProgramFiles'), 'Git', 'cmd', 'git.exe');
if ~isfile(gitExecutable)
    gitExecutable = 'git';
end
[status, commit] = system(sprintf('"%s" -C "%s" rev-parse HEAD 2>&1', gitExecutable, acadosRoot));
commit = strtrim(commit);
assert(status == 0, 'Could not verify the acados checkout at %s with Git. %s', acadosRoot, commit);
assert(strcmp(commit, config.required_acados_commit), ...
    'acados source at %s is %s. The capture configuration requires %s.', ...
    acadosRoot, commit, config.required_acados_commit);
libraryCommit = strtrim(fileread(fullfile(acadosRoot,'lib','git_commit_hash')));
assert(startsWith(config.required_acados_commit,libraryCommit), ...
    'Installed acados library has a different commit.');

policy = jsondecode(fileread(fullfile(projectRoot,'dependencies','toolchain.json')));
% Select the approved compiler that matches the existing native library.
libraryToolchain = ecu.control.check_acados_toolchain(acadosRoot);
allowedVersions = string(policy.compiler_policy.allowed_versions);
requiredVersion = string(libraryToolchain.compiler_version);
assert(ismember(requiredVersion,allowedVersions), ...
    'ecu:AcadosCompilerMismatch', ...
    'Native acados GCC %s is not approved. Allowed versions: %s.', ...
    requiredVersion,strjoin(allowedVersions,", "));
compilerConfig = struct();
if isfield(local,'mingw_root') && strlength(string(local.mingw_root)) > 0
    compilerConfig.mingw_root = local.mingw_root;
end
compiler = ecu.control.select_mingw_compiler(compilerConfig,char(requiredVersion));
assert(strcmp(libraryToolchain.compiler_version,compiler.version), ...
    'Native library and selected compiler versions differ.');
fprintf('Offline toolchain: GCC/G++ %s (%s)\n',compiler.version,compiler.root);
addpath(fullfile(acadosRoot,'interfaces','acados_matlab_octave'), ...
    fullfile(acadosRoot,'external','jsonlab'),casadiRoot);
addpath(fullfile(projectRoot,'dependencies','acados_v054_compat'),'-begin');
setenv('ACADOS_INSTALL_DIR',acadosRoot);
setenv('ACADOS_SOURCE_DIR',acadosRoot);
setenv('ENV_RUN','true');
set_unique_path([string(fullfile(compiler.root, 'bin')); ...
    string(fullfile(acadosRoot, 'bin')); string(fullfile(acadosRoot, 'lib'))]);
setenv('CC',compiler.c.executable);
setenv('CXX',compiler.cpp.executable);
environment = struct('acados_root',acadosRoot,'acados_commit',strtrim(commit), ...
    'casadi_version',char(casadi.CasadiMeta.version()), ...
    'compiler_name',compiler.c.name,'matlab',version,'compiler',compiler, ...
    'acados_build_toolchain',libraryToolchain);
end

function set_unique_path(prepend)
entries = [prepend; split(string(getenv('PATH')), pathsep)];
[~, first] = unique(lower(entries), 'stable');
setenv('PATH', char(strjoin(entries(first), pathsep)));
end

function [solver, settings] = load_compiled_solver(solverFolder, projectRoot, config)
%LOAD_COMPILED_SOLVER Open an existing desktop solver for the saved configuration.
solverJson = fullfile(solverFolder, 'ocp.json');
buildRecord = fullfile(solverFolder, 'offline_build.mat');
assert(isfile(solverJson) && isfile(buildRecord), ...
    'The compiled desktop solver is missing from %s.', solverFolder);

build = load(buildRecord, 'config');
assert(isequaln(orderfields(build.config), orderfields(config)), ...
    'The solver build at %s differs from the saved controller configuration.', solverFolder);

description = jsondecode(fileread(solverJson));
settings = description.solver_options;
ecu.offline_analysis.setup_environment(projectRoot, config);
mexFolder = fullfile(solverFolder, 'mex_interface');
addpath(fullfile(solverFolder, 'c_generated_code'), mexFolder);
options = struct('json_file', solverJson, 'output_dir', mexFolder, ...
    'generate', false, 'build', false, ...
    'compile_mex_wrapper', false, 'compile_interface', false);
solver = AcadosOcpSolver([], options);
end

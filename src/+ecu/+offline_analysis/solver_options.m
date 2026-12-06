function options = solver_options(solver)
%SOLVER_OPTIONS Read actual generated options, including a cached JSON build.
if ~isempty(solver.ocp)
    file=solver.ocp.code_gen_opts.json_file;
else
    file=solver.solver_creation_opts.json_file;
end
description=jsondecode(fileread(file));
options=description.solver_options;
end

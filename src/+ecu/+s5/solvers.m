function handles = solvers(options)
%SOLVERS Load the dedicated desktop pair. Keep the reference profile fixed.
cfg = controller_config();
root = ecu.project.root();
handles.Config = cfg;
handles.Online = ecu.offline_analysis.create_solver(cfg, root, "online", [], options.AllowBuild, "s5");
handles.Reference = ecu.offline_analysis.create_solver(cfg, root, options.Profile, [], options.AllowBuild, "s5");
end

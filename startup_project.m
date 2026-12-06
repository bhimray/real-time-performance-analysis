function paths = startup_project()
    %STARTUP_PROJECT Configure maintained code paths without initializing a model.
    % Run this once after cloning or adding source folders. No solver is built.
    root = string(fileparts(mfilename("fullpath")));
    addpath(fullfile(root, "src"));
    paths = ecu.project.setupPaths(root);
end

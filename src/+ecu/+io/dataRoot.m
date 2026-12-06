function folder = dataRoot(projectRoot)
    %DATAROOT Resolve the sole scientific-data root (local data_root or project/data).
    % Resolution does not create folders. Legacy external_results_root is superseded.
    arguments
        projectRoot (1,1) string = ecu.project.root()
    end
    settings = ecu.read_local_config(char(projectRoot), false);
    folder = fullfile(projectRoot, "data");
    if isfield(settings, "data_root") && strlength(string(settings.data_root)) > 0
        folder = string(settings.data_root);
    end
    folder = string(java.io.File(char(folder)).getCanonicalPath());
end

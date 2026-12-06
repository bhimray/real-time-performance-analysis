function paths = setupPaths(root)
    %SETUPPATHS Discover maintained folders, including folders added after checkout.
    % Package/private/class folders are resolved through their parent, not added.
    arguments
        root (1,1) string = ecu.project.root()
    end
    paths = root;
    for name = ["src", "config", "scripts", "workflows", "experiments", "models", "tests"]
        folder = fullfile(root, name);
        if isfolder(folder)
            paths = [paths; collectPaths(folder)]; %#ok<AGROW>
        end
    end
    % Existing AURELION model references require only these two integration paths.
    simulation = fullfile(root, "integrations", "aurelion", "project_2", "Simulation");
    for folder = [simulation, fullfile(simulation, "Models")]
        if isfolder(folder)
            paths(end+1,1) = folder; %#ok<AGROW>
        end
    end
    paths = unique(paths, "stable");
    addpath(char(strjoin(paths, pathsep)), "-begin");
end

function paths = collectPaths(folder)
    [~, folderName] = fileparts(folder);
    paths = strings(0,1);
    if ~startsWith(folderName,"+")
        paths = folder;
    end
    children = dir(folder);
    excluded = ["private", "archive", "archives", "data", "results", "generated", ...
        "vendor", "third_party", "slprj", "buildVEOS", "buildSCALEXIO", "tmp"];
    for child = children([children.isdir]).'
        name = string(child.name);
        if startsWith(name, [".", "@"]) || any(strcmpi(name, excluded)) || ...
                endsWith(name, ["_ert_rtw", "_grt_rtw", "_rti_rtw"])
            continue
        end
        paths = [paths; collectPaths(fullfile(folder, name))]; %#ok<AGROW>
    end
end

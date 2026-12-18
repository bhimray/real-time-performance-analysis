function report = reconcileFiles(root)
%RECONCILEFILES Remove missing registrations and register maintained source/docs.
% Requires this checkout's project to be open. Does not delete physical files.
    arguments
        root (1,1) string = ecu.project.root()
    end
    root = string(java.io.File(char(root)).getCanonicalPath());
    project = currentProject();
    assert(string(project.RootFolder) == root, 'ecu:ProjectMismatch', ...
        'Open the source checkout project before reconciling its files.');
    files = project.Files;
    names = string({files.Path});
    missing = names(~isfile(names) & ~isfolder(names));
    if ~isempty(missing)
        removeFile(project,missing);
    end
    names = string({project.Files.Path});
    added = strings(0,1);
    for base = ["src","scripts","workflows","experiments","tests","config","models","docs","refactor"]
        entries = dir(fullfile(root,base,"**","*"));
        for item = entries(~[entries.isdir]).'
            file = string(fullfile(item.folder,item.name));
            [~,~,extension] = fileparts(file);
            if ~ismember(lower(extension),[".m",".md",".slx",".sldd"]) || ismember(file,names)
                continue
            end
            added(end+1,1) = file; %#ok<AGROW>
        end
    end
    if ~isempty(added)
        addFile(project,added);
    end
    names = string({project.Files.Path});
    remaining = names(~isfile(names) & ~isfolder(names));
    report = struct('removed',missing,'added',added,'missing',remaining);
    assert(isempty(remaining),'ecu:MissingEntries','Project still has missing registered entries.');
end

function ensureReadmeMap(folder)
%ENSUREREADMEMAP Maintain parent-child maps for newly produced S4 data folders.
root = string(java.io.File(char(fullfile(ecu.io.dataRoot(),"S4"))).getCanonicalPath());
folder = string(java.io.File(char(folder)).getCanonicalPath());

assert(folder == root || startsWith(folder,root+filesep,IgnoreCase=ispc), ...
    'ecu:s4:OutputRoot', 'S4 scientific artifacts must remain under the configured data root/S4.');

current = folder;
while true
    if ~isfolder(current)
        mkdir(current);
    end
    guide = fullfile(current,'README.md');
    if ~isfile(guide)
        [~,name] = fileparts(current);
        fid = fopen(guide,'w','n','UTF-8');

        assert(fid >= 0, 'ecu:s4:README', 'Cannot create the S4 data map.');

        cleanup = onCleanup(@() fclose(fid));
        fprintf(fid,'# %s — S4 data map\n\n',name);
        fprintf(fid,'Producer: scripts/s4 and src/+ecu/+s4. MAT variable: artifact. Read input identities, configuration, statuses and exclusions in the saved objective.\n\n');
        fprintf(fid,'Reproduction: follow scripts/s4/HOWTO_regenerate_v1.md in the matching GitHub revision. Solver tasks require explicitly enabled execution; saved-data processing does not solve. Derived files overwrite their own objective only.\n\n');
        fprintf(fid,'[Source and workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) | [Parent map](../README.md)\n');
        clear cleanup
    end
    children = dir(current);
    names = string({children([children.isdir]).name});
    names = names(~startsWith(names,"."));
    existing = string(fileread(guide));
    for name = names
        entry = "["+name+"]("+name+"/README.md)";
        if ~contains(existing,entry)
            fid = fopen(guide,'a','n','UTF-8');

            assert(fid >= 0, 'ecu:s4:README', 'Cannot append a child map.');

            cleanup = onCleanup(@() fclose(fid));
            fprintf(fid,'\n- %s\n',entry);
            clear cleanup
        end
    end
    if current == root
        break
    end
    current = string(fileparts(current));
end
end

function path = dataPath(file, options)
%DATAPATH Resolve saved data-root-relative references on the current computer.
arguments
    file (1,1) string
    options.Relative (1,1) logical = false
end
if ismissing(file) || strlength(file) == 0
    path = "";
    return
end
root = replace(ecu.io.dataRoot(), "\", "/");
file = replace(file, "\", "/");
% Older S4 manifests embedded a machine prefix before data/S4/.
marker = strfind(file, "/data/S4/");
if ~isempty(marker)
    file = extractAfter(file, marker(end) + strlength("/data/" ) - 1);
elseif startsWith(file, "data/S4/")
    file = extractAfter(file, strlength("data/"));
end
absolute = java.io.File(char(file)).isAbsolute();
if ~absolute
    file = fullfile(root, file);
end
path = string(java.io.File(char(file)).getCanonicalPath());
normalized = replace(path, "\", "/");
if options.Relative && startsWith(normalized, root + "/", IgnoreCase=ispc)
    path = extractAfter(normalized, strlength(root) + 1);
end
end

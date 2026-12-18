function file = resolveInput(file, root)
    %RESOLVEINPUT Relocate a preserved results/scenarios path after copying a checkout.
    % Existing paths win. Only an exact legacy suffix is mapped; no basename guessing.
    arguments
        file (1,1) string
        root (1,1) string = ecu.project.root()
    end
    if isfile(file)
        return
    end
    normalized = replace(file, "\", "/");
    mappings = ["/results/", "legacy/results"; "/scenarios/", "shared/scenarios"];
    for k = 1:size(mappings,1)
        positions = strfind(normalized, mappings(k,1));
        if isempty(positions)
            continue
        end
        suffix = extractAfter(normalized, positions(end) + strlength(mappings(k,1)) - 1);
        candidate = fullfile(ecu.io.dataRoot(root), mappings(k,2), suffix);
        if isfile(candidate)
            file = candidate;
            return
        end
    end
    error('ecu:InputMissing', 'Input missing; restore the preserved data tree: %s', file);
end

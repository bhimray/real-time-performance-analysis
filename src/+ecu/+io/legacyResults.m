function folder = legacyResults(root)
    %LEGACYRESULTS Locate preserved pre-refactor outputs for read-only reproduction.
    arguments
        root (1,1) string = ecu.project.root()
    end
    folder = fullfile(ecu.io.dataRoot(root), "legacy", "results");
end

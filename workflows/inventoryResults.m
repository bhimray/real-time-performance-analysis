function inventory = inventoryResults(options)
    %INVENTORYRESULTS Locate preserved runs and stage artifacts without loading data.
    arguments
        options.Root (1,1) string = ecu.project.root()
    end
    files = dir(fullfile(ecu.io.dataRoot(options.Root), "**", "*.mat"));
    count = numel(files);
    paths = strings(count,1);
    bytes = zeros(count,1);
    kind = strings(count,1);
    for k = 1:count
        paths(k) = string(fullfile(files(k).folder, files(k).name));
        bytes(k) = files(k).bytes;
        name = string(files(k).name);
        kind(k) = "data";
        if startsWith(name,"reference_")
            kind(k) = "S3b-reference";
        end
        if startsWith(name,"labels_")
            kind(k) = "S3b-labels";
        end
        if name == "run.mat" || endsWith(name,"__run.mat")
            kind(k) = "closed-loop-run";
        end
        if endsWith(name,"_readable.mat") || name == "record_readable.mat"
            kind(k) = "readable-recording";
        end
    end
    inventory = table(paths,bytes,kind, 'VariableNames', {'File','Bytes','Kind'});
    inventory = sortrows(inventory,"File");
end

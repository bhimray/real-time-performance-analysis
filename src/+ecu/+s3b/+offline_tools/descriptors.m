function result = descriptors(scene, launch, history, columnSets, options)
    %DESCRIPTORS Assemble configured A16 descriptor sets from explicit measured tables without guessing missing telemetry.
    arguments
        scene table
        launch table
        history table
        columnSets (1,1) struct
        options.OutputFolder (1,1) string = ""
    end
    keys = {'family','instance','k'};
    required = ["DS0","DS1","DS2","ObstacleCountColumn"];
    result = ecu.s3b.support.newResult("descriptors", columnSets, required);
    if result.Status == "blocked"
        return
    end
    tables = {scene, launch, history};
    combined = scene;
    for j = 1:numel(tables)
        t = tables{j};

        assert(all(ismember(keys, t.Properties.VariableNames)) && ...
            height(unique(t(:, keys))) == height(t), 'ecu:s3b:DescriptorKeys', ...
            'Descriptor inputs require unique family/instance/k keys.');

        if j > 1
            combined = outerjoin(combined, t, 'Keys', keys, 'MergeKeys', true, 'Type', 'full');
        end
    end
    columns = unique([reshape(string(columnSets.DS0),1,[]), ...
        reshape(string(columnSets.DS1),1,[]), reshape(string(columnSets.DS2),1,[]), ...
        string(columnSets.ObstacleCountColumn)], 'stable');
    missing = columns(~ismember(columns, string(combined.Properties.VariableNames)));
    result.Measurements = struct('Table', combined, 'ColumnSets', columnSets, 'MissingColumns', missing);
    result.Status = "inspected";
    result.Reason = "Explicit measured scene/launch/history columns joined by keys; no station state invented.";
    if ~isempty(missing)
        result.Status = "blocked";
        result.Reason = "Missing descriptor columns: " + strjoin(missing, ", ");
    end
    result = ecu.s3b.support.publish(result, options.OutputFolder);
end

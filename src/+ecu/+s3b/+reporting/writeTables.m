function result = writeTables(labels, descriptors, columnSets, options)
    %WRITETABLES Write exact A8 label columns and descriptor contracts only on an explicit export request.
    arguments
        labels table
        descriptors table
        columnSets (1,1) struct
        options.OutputFolder (1,1) string = ""
    end
    fixed = ["family","instance","split","k","t","start","status_online", ...
        "n_iter_online","converged_online","ref_status","ref_route","refine_moved", ...
        "branch","eps_kind","l_needed","l_needed_status","l_needed_plus", ...
        "l_needed_plus_status","no_hit_reason","no_hit_reason_plus","basin_flag", ...
        "side_1","side_2","branch_id","weakly_active","J_ref","uref_1","uref_2","uref_3"];
    columns = [fixed, "eps_" + string(0:60), "rdiag_" + string(0:60), "obs_" + string(0:60)];
    result = ecu.s3b.support.newResult("tables", struct(), strings(0,1));
    missing = columns(~ismember(columns, string(labels.Properties.VariableNames)));
    if ~isempty(missing) || ~all(ismember({'family','instance','k'}, descriptors.Properties.VariableNames))
        result.Status = "blocked";
        result.Reason = "Missing A8 keys/columns: " + strjoin(missing, ", ");
        return
    end
    ordered = labels(:, cellstr(columns));
    result.Measurements = struct('LabelRows', height(labels), 'DescriptorRows', height(descriptors), ...
        'ColumnSets', columnSets);
    result.Status = "inspected";
    result.Reason = "A8 column order validated; writing is opt-in.";
    result = ecu.s3b.support.publish(result, options.OutputFolder);
    if strlength(options.OutputFolder) > 0
        writetable(ordered, fullfile(options.OutputFolder, 'labels.csv'));
        writetable(descriptors, fullfile(options.OutputFolder, 'descriptors.csv'));
        file = fullfile(options.OutputFolder, 'descriptor_columns.json');
        fid = fopen(file, 'w', 'n', 'UTF-8');

        assert(fid >= 0, 'ecu:s3b:OutputFile', 'Cannot write descriptor column contract.');

        cleanup = onCleanup(@() fclose(fid));
        fprintf(fid, '%s\n', jsonencode(columnSets, PrettyPrint=true));
    end
end

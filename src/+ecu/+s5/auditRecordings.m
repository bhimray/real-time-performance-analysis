function audit = auditRecordings(options)
%AUDITRECORDINGS Inspect warm training file coverage and configuration identity.
config = controller_config();
rows = {};
for f = options.Families
    folder = fullfile(ecu.io.dataRoot(), "S4", "F"+f, "dataset");
    manifest = fullfile(folder, "recordings.csv");
    if ~isfile(manifest)
        rows(end+1,:) = {f, "", NaN, NaN, false, "missing manifest"}; %#ok<AGROW>
        continue
    end
    runs = readtable(manifest, TextType="string");
    runs = runs(runs.Split == "training" & ismember(runs.Instance, options.Instances) & ...
        contains(runs.Recording, "_warm_"), :);
    if isempty(runs)
        rows(end+1,:) = {f, "", NaN, NaN, false, "no warm training rows"}; %#ok<AGROW>
    end
    for i = 1:height(runs)
        nx = NaN;
        horizon = NaN;
        present = isfile(ecu.s4.support.dataPath(runs.ReadableFile(i)));
        try
            saved = load(ecu.s4.support.dataPath(runs.ConfigFile(i)), 'config');
            nx = saved.config.nx;
            horizon = saved.config.N;
            reason = "requires full replay verification";
            if ~isequaln(saved.config, config)
                reason = "incompatible configuration";
            elseif ~present
                reason = "missing readable";
            end
        catch err
            reason = string(err.message);
        end
        rows(end+1,:) = {f, runs.Recording(i), nx, horizon, present, reason}; %#ok<AGROW>
    end
end
audit = cell2table(rows, VariableNames=["Family","Recording","States","Horizon","Present","Decision"]);
ecu.s5.writeTable(audit, options.Root, "selection", "recording_audit");
end

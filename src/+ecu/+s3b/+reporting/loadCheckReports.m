function checks = loadCheckReports(folder, cohort)
%LOADCHECKREPORTS Snapshot existing objective JSONs without running any checks.
template = struct( ...
    'CheckId', ...
    "", ...
    'Status', ...
    "unverified", ...
    'Reason', ...
    "", ...
    'Measurements', ...
    struct(), ...
    'Provenance', ...
    struct(), ...
    'ReportFile', ...
    "", ...
    'Sha256', ...
    "", ...
    'Start', ...
    "", ...
    'Recording', ...
    "", ...
    'ScopeVerified', ...
    false, ...
    'LoadError', ...
    "");
checks = repmat(template,0,1);
files = dir(fullfile(folder,'**','*.json'));
recordings = unique(string(cohort.Metadata.Recording));
for index = 1:numel(files)
    id = string(erase(files(index).name,'.json'));
    if isempty(regexp(id,'^(0[1-9]|10|11|12a|12b|13)$','once'))
        continue
    end
    entry = template;
    entry.CheckId = id;
    entry.ReportFile = string(fullfile(files(index).folder,files(index).name));
    try
        saved = jsondecode(fileread(entry.ReportFile));

        assert(all(isfield(saved,{'CheckId','Status','Reason','Measurements','Provenance'})) && ...
            string(saved.CheckId) == id,'ecu:s3b:ReportSchema','Objective report schema/filename differs.');

        entry.Status = string(saved.Status);
        entry.Reason = string(saved.Reason);
        entry.Measurements = saved.Measurements;
        entry.Provenance = saved.Provenance;
        p = saved.Provenance;
        m = saved.Measurements;
        if isfield(p,'Start')
            entry.Start = string(p.Start);
        elseif isfield(m,'Start')
            entry.Start = string(m.Start);
        else
            [~,parent] = fileparts(files(index).folder);
            if ismember(string(parent),["warm","cold","paired"])
                entry.Start = string(parent);
            end
        end
        if isfield(p,'Recording')
            entry.Recording = string(p.Recording);
        else
            pieces = split(replace(entry.ReportFile,'\','/'),'/');
            found = recordings(ismember(recordings,pieces));
            if isscalar(found)
                entry.Recording = found;
            end
        end
        ids = strings(0,1);
        if isfield(m,'TestedRecordIds')
            ids = string(m.TestedRecordIds(:));
        elseif isfield(m,'RecordIds')
            ids = string(m.RecordIds(:));
        elseif isfield(m,'RecordIndex') && strlength(entry.Recording) > 0
            ids = entry.Recording+":"+string(m.RecordIndex);
        end
        entry.ScopeVerified = (~isempty(ids) && all(ismember(ids,cohort.Policy.RecordIds))) || ...
            (strlength(entry.Recording) > 0 && ismember(entry.Recording,recordings));
        if isfield(p,'Cohort') && isfield(p.Cohort,'RecordIds')
            entry.ScopeVerified = all(ismember(string(p.Cohort.RecordIds),cohort.Policy.RecordIds));
        end
        entry.Sha256 = string(ecu.simulation.file_hash(entry.ReportFile));
        after = dir(entry.ReportFile);

        assert(isscalar(after) && after.bytes == files(index).bytes && ...
            after.datenum == files(index).datenum,'ecu:s3b:ReportChanged', ...
            'Report changed while being read; regenerate the reporting snapshot after the running job finishes.');
    catch exception
        entry.LoadError = string(exception.identifier)+": "+string(exception.message);
        entry.Status = "unverified";
        entry.Reason = entry.LoadError;
    end
    checks(end+1,1) = entry; %#ok<AGROW>
end
end

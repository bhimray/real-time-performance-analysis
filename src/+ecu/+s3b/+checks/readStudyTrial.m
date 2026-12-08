function trial = readStudyTrial(study, record, config, start, cap)
%READSTUDYTRIAL Match one saved trial by original sample, start and optional cap.
arguments
    study (1,1) struct
    record (1,1) struct
    config (1,1) struct
    start (1,1) string
    cap (1,1) double = NaN
end
m = study.Measurements;
assert(all(isfield(m,{'RecordIndices','Starts','Outputs','Errors'})), ...
    'ecu:s3b:StudySchema','Saved study has no indexed output/error grid.');
ids = m.RecordIndices(:);
starts = string(m.Starts(:));
assert(numel(unique(ids)) == numel(ids) && numel(unique(starts)) == numel(starts) && ...
    isequal(size(m.Outputs),size(m.Errors)), ...
    'ecu:s3b:StudyIdentity','Saved trial identities or error dimensions are inconsistent.');
row = find(ids == record.Index);
column = find(starts == start);
assert(isscalar(row) && isscalar(column),'ecu:s3b:StudyTrialMissing','Selected sample/start is missing.');
if study.CheckId == "cap_study"
    assert(isfield(m,'Caps') && numel(unique(m.Caps)) == numel(m.Caps) && ...
        size(m.Outputs,1) == numel(ids) && size(m.Outputs,2) == numel(m.Caps) && ...
        size(m.Outputs,3) == numel(starts), 'ecu:s3b:StudyShape','Cap-study output grid is inconsistent.');
    capColumn = find(m.Caps == cap);
    assert(isscalar(capColumn),'ecu:s3b:StudyCapMissing','Requested cap is missing.');
    failure = string(m.Errors(row,capColumn,column));
    trial = m.Outputs{row,capColumn,column};
else
    assert(ismember(string(study.CheckId),["online_replay","references"]) && ...
        size(m.Outputs,1) == numel(ids) && size(m.Outputs,2) == numel(starts), ...
        'ecu:s3b:StudyShape','Saved output grid or study type is inconsistent.');
    failure = string(m.Errors(row,column));
    trial = m.Outputs{row,column};
end
assert( ...
    strlength(failure) == 0, ...
    'ecu:s3b:StudyTrialError', ...
    'Saved trial failed: %s', ...
    failure);
online = trial;
if study.CheckId == "references"
    assert(isstruct(trial) && isfield(trial,'Online'),'ecu:s3b:StudySchema','Saved reference has no online result.');
    online = trial.Online;
end
assert(isstruct(online) && all(isfield(online,{'Record','Config','Initialization'})) && ...
    isequaln(online.Record,record) && isequaln(online.Config,config) && ...
    string(online.Initialization.Start) == start, ...
    'ecu:s3b:StudyMismatch','Saved problem, configuration or start differs from the selection.');
end

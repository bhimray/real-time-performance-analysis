function data = load_data(input, config, replayResults)
%LOAD_DATA Keep native sample times and raw multipliers; no resampling.
data=ecu.offline_analysis.import_data(input,config);
strict=isfield(data,'RequireRecordedInitialization') && data.RequireRecordedInitialization;
if strict, ecu.offline_analysis.require_recorded_initialization(data); end
records=data.Records;
data.Time=[records.Time_s].';
assert(numel(records)>1 && all(diff(data.Time)>0),'Need increasing recorded times.');
assert(all(arrayfun(@(r)numel(r.RecordedLam0)==36,records)), ...
    'This dashboard requires raw 36-component stage-zero lam for every sample.');
data.Lam=cat(2,records.RecordedLam0).';
data.States=cat(2,records.X0).';
data.Map=ecu.offline_analysis.multiplier_dashboard.component_map();
data.Replay=[];
if ~isempty(replayResults)
    if ischar(replayResults) || isstring(replayResults)
        saved=load(replayResults,'results'); replayResults=saved.results;
    end
    assert(source_identity(replayResults.Source)==source_identity(data.Source), ...
        'Offline result Source does not match this recording.');
    if strict
        assert(isfield(replayResults,'RecordedInitializationEnforced') && replayResults.RecordedInitializationEnforced, ...
            'Offline overlay must use recorded incoming pi/lam/sl/su, not the old primal-only replay.');
    end
    % Match both recorded index and exact native timestamp, never nearest time.
    for k=1:numel(replayResults.Records)
        r=replayResults.Records(k);
        row=find([records.Index]==r.Index,1);
        assert(~isempty(row) && isequal(records(row).Time_s,r.Time_s), ...
            'Offline result sample index/time does not match recording.');
        if strict
            assert(isequaln(records(row).InitialIterate,r.InitialIterate), ...
                'Offline overlay incoming initialization differs from this recording.');
        end
    end
    data.Replay=replayResults;
end
end

function identity=source_identity(source)
identity=string(source);
if isfile(identity)
    identity=string(char(java.io.File(char(identity)).getCanonicalPath()));
    if ispc, identity=lower(identity); end
end
end

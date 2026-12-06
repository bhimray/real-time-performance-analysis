function require_recorded_initialization(data)
%REQUIRE_RECORDED_INITIALIZATION Reject missing/truncated incoming snapshots.
% Presence and shape are checked before any solver is created or run. Raw
% nonfinite values are retained; restore_iterate will flag those trials as errors.
assert(~isempty(data.Records),'The recording contains no solver samples.');
assert(data.Config.nx==5 && data.Config.nu==3 && data.Config.N==40, ...
    'Recorded snapshot layout currently supports the five-state N=40 solver.');
fields={'x','u','pi','lam','sl','su'};
counts=[41 40 40 41 41 41];
widths={repmat(5,1,41),repmat(3,1,40),repmat(5,1,40), ...
    [36 repmat(26,1,39) 0],[repmat(5,1,40) 0],[repmat(5,1,40) 0]};
for k=1:numel(data.Records)
    record=data.Records(k);
    assert(isfield(record,'InitialIterate') && isstruct(record.InitialIterate) && ...
        isscalar(record.InitialIterate) && all(isfield(record.InitialIterate,fields)), ...
        'Sample %d is missing recorded incoming initialization. Reconvert rec1_013 with all Out17-Out21 channels.',record.Index);
    for field=1:numel(fields)
        values=record.InitialIterate.(fields{field});
        assert(iscell(values) && numel(values)==counts(field), ...
            'Sample %d has an incomplete incoming %s trajectory.',record.Index,fields{field});
        assert(isequal(cellfun(@numel,values(:)).',widths{field}), ...
            'Sample %d has incorrect incoming %s stage widths.',record.Index,fields{field});
    end
end
end

function verifyReturnedActivity(record, config, readable, jobTick)
%VERIFYRETURNEDACTIVITY Require complete direct outputs for the same native job.
% No interpolation, unshifting, reconstructed node zero or input substitution.
arguments
    record (1,1) struct
    config (1,1) struct
    readable (1,1) struct
    jobTick (1,1) double
end
required = {'Available','OutputSource','ReturnedX0Available','U0Available', ...
    'Time_s','ResultValid','ResultJobTick','X','U','LowerSlack','UpperSlack'};

assert(isfield(readable,'horizon') && isstruct(readable.horizon) && ...
    isscalar(readable.horizon) && all(isfield(readable.horizon,required)), ...
    'ecu:s3b:ReturnedActivity', 'Verified direct returned-output metadata is unavailable.');

horizon = readable.horizon;

assert(isequal(horizon.Available,true) && ...
    string(horizon.OutputSource) == "direct_sfunction" && ...
    isequal(horizon.ReturnedX0Available,true) && isequal(horizon.U0Available,true), ...
    'ecu:s3b:ReturnedActivity', 'Activity requires unshifted direct returned X/U, including X0/U0.');

row = find(horizon.Time_s == record.Time_s);

assert(isscalar(row) && isfinite(jobTick) && ...
    horizon.ResultValid(row) == 1 && horizon.ResultJobTick(row) == jobTick, ...
    'ecu:s3b:ReturnedActivity', 'Returned output timestamp/job tick is missing, invalid or stale.');

names = {'RecordedX','RecordedU','RecordedLowerSlack','RecordedUpperSlack'};
rawNames = {'X','U','LowerSlack','UpperSlack'};
dimensions = {[config.nx,config.N+1],[config.nu,config.N], ...
    [5,config.N],[5,config.N]};
for index = 1:numel(names)
    name = names{index};

    expected = horizon.(rawNames{index})(:,:,row);
    if index == 2
        expected = config.input_scale .* expected; % Raw S-function U is normalized.
    end
    assert(isfield(record,name) && isequal(size(record.(name)),dimensions{index}) && ...
        all(isfinite(record.(name)),'all') && ...
        isequal(record.(name),expected), ...
        'ecu:s3b:ReturnedActivity', ...
        'Returned %s is incomplete or differs from the direct output at this native timestamp.', name);
end
end

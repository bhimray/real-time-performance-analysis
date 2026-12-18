function usability = assessTimeoutCandidate(iterate, status, record, config)
%ASSESSTIMEOUTCANDIDATE Evaluate returned-plan A6 criteria for the desktop experiment.
% This is a measured-plan assessment, not a claim about a live target wrapper.
fields = {'x','u','z','sl','su','lam','pi'};
counts = [config.N+1,config.N,config.N,config.N+1,config.N+1,config.N+1,config.N];
exists = isstruct(iterate) && isscalar(iterate) && all(isfield(iterate,fields));
finite = exists;
for fieldIndex = 1:numel(fields)
    if ~exists
        break
    end
    values = iterate.(fields{fieldIndex});
    exists = iscell(values) && numel(values) == counts(fieldIndex);
    finite = finite && exists;
    if exists
        finite = finite && all(cellfun(@(value) isnumeric(value) && isreal(value) && ...
            all(isfinite(value(:))),values));
    end
end
if exists
    exists = all(cellfun(@(value) isequal(size(value),[config.nx,1]),iterate.x)) && ...
        all(cellfun(@(value) isequal(size(value),[config.nu,1]),iterate.u));
    finite = finite && exists;
end
box = false;
if exists && all(cellfun(@(value) isequal(size(value),[config.nu,1]),iterate.u))
    inputs = cat(2,iterate.u{:});
    lower = repmat(config.lbu(:),1,config.N);
    upper = repmat(config.ubu(:),1,config.N);
    if isfield(record,'InputLowerBounds') && ~isempty(record.InputLowerBounds)
        lower = record.InputLowerBounds;
    end
    if isfield(record,'InputUpperBounds') && ~isempty(record.InputUpperBounds)
        upper = record.InputUpperBounds;
    end
    assert(isequal(size(lower),[config.nu,config.N]) && isequal(size(upper),size(lower)) && ...
        all(isfinite([lower(:);upper(:)])) && all(lower <= upper,'all'), ...
        'ecu:s3b:TimeoutBounds','Invalid frozen input bounds.');
    tolerance = 1e-6*[9000;9000;6000]; % Current baseline uses physical decision inputs.
    box = isreal(inputs) && all(isfinite(inputs),'all') && ...
        all(inputs >= lower-tolerance & inputs <= upper+tolerance,'all');
end
reason = "unmapped";
statusOk = isscalar(status) && isfinite(status) && ismember(status,[0 2 3 7]);
if isscalar(status) && isfinite(status)
    switch status
        case 0
            reason = "converged";
        case 2
            reason = "cap";
        case 3
            reason = "min_step";
        case 7
            reason = "timeout";
        case {1,4,6,8,9}
            reason = "numerical_failure";
    end
end
usability = struct( ...
    'Called', ...
    true, ...
    'CandidateExists', ...
    exists, ...
    'FiniteOk', ...
    finite, ...
    'BoxOk', ...
    box, ...
    'StatusOk', ...
    statusOk, ...
    'NormalizedReason', ...
    reason, ...
    'Usable', ...
    exists && finite && box && statusOk, ...
    'PolicyIdentity', ...
    "desktop_A6_returned_plan_assessment", ...
    'TargetWrapperObserved', ...
    false);
end

function counts = qpHistoryCounts(trial)
%QPHISTORYCOUNTS Count nonzero QP statuses over executed reference SQP rows.
% A Reference may alias FromStart/Continuation; count each distinct attempt once.
counts = struct( ...
    'Iterations', ...
    0, ...
    'Nonzero', ...
    0, ...
    'Known', ...
    true);
seen = {};
for name = ["Reference","FromStart","Continuation"]
    if ~isfield(trial,name) || isempty(trial.(name))
        continue
    end
    attempt = trial.(name);
    if any(cellfun(@(value) isequaln(value,attempt),seen))
        continue
    end
    seen{end+1} = attempt; %#ok<AGROW> % At most three reference attempts.
    if ~all(isfield(attempt,{'Statistics','Iterations'})) || ...
            ~isscalar(attempt.Iterations) || ~isfinite(attempt.Iterations) || ...
            attempt.Iterations < 0 || attempt.Iterations ~= fix(attempt.Iterations)
        counts.Known = false;
        continue
    end
    stat = attempt.Statistics;
    if attempt.Iterations == 0
        continue
    end
    if ~isnumeric(stat) || size(stat,2) < 6
        counts.Known = false;
        continue
    end
    valid = stat(:,1) >= 1 & stat(:,1) <= attempt.Iterations;
    index = stat(valid,1);
    status = stat(valid,6); % acados SQP stat column 6: qp_stat.
    if ~isequal(index(:),(1:attempt.Iterations).') || any(~isfinite(status))
        counts.Known = false;
        continue
    end
    counts.Iterations = counts.Iterations + numel(status);
    counts.Nonzero = counts.Nonzero + nnz(status ~= 0);
end
if isempty(seen)
    counts.Known = false;
end
end

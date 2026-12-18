function reportRunSummary(name, result, elapsed)
%REPORTRUNSUMMARY Print status counts and retained errors without dumping data.
arguments
    name (1,1) string
    result
    elapsed (1,1) double {mustBeNonnegative}
end
statuses = strings(0,1);
if istable(result)
    count = height(result);
    if ismember('Status',result.Properties.VariableNames)
        statuses = string(result.Status);
    end
elseif isstruct(result)
    count = numel(result);
    if isfield(result,'Status') && all(arrayfun(@(item) ischar(item.Status) || isstring(item.Status),result))
        statuses = string({result.Status}).';
    end
else
    count = numel(result);
end
fprintf( ...
    '[%s] returned in %.1f s | %d result rows/items\n', ...
    name, ...
    elapsed, ...
    count);
for status = reshape(unique(statuses),1,[])
    fprintf('  %s: %d\n',status,nnz(statuses == status));
end
if istable(result) && all(ismember({'Status2','Status4','Status0','Shortage'},result.Properties.VariableNames))
    fprintf( ...
        '  Selected samples: status 2=%d, status 4=%d, status 0=%d; success shortage=%d\n', ...
        sum(result.Status2), ...
        sum(result.Status4), ...
        sum(result.Status0), ...
        sum(result.Shortage));
end
% Visit result containers, not numeric trajectories/iterates. Show nested error
% counts while keeping batch return values and scientific pass/fail untouched.
pending = {result};
errors = 0;
blocked = 0;
while ~isempty(pending)
    item = pending{end};
    pending(end) = [];
    if iscell(item)
        pending = [pending(:);item(:)]; %#ok<AGROW>
        continue
    end
    if istable(item)
        names = string(item.Properties.VariableNames);
        for field = ["Error","Errors"]
            if any(names == field)
                errors = errors+nnz(strlength(string(item.(field))) > 0);
            end
        end
        if any(names == "Result")
            pending{end+1,1} = item.Result;
        end
    elseif isstruct(item)
        for row = 1:numel(item)
            value = item(row);
            for field = ["Error","Errors"]
                if isfield(value,field)
                    errors = errors+nnz(strlength(string(value.(field))) > 0);
                end
            end
            if isfield(value,'Measurements') && isstruct(value.Measurements) && ...
                    isfield(value.Measurements,'Errors')
                errors = errors+nnz(strlength(string(value.Measurements.Errors)) > 0);
            end
            if isfield(value,'Results')
                pending{end+1,1} = value.Results;
            elseif isfield(value,'Status') && (ischar(value.Status) || isstring(value.Status))
                blocked = blocked+double(string(value.Status) == "blocked");
            end
        end
    end
end
fprintf('  Retained errors: %d | blocked objective results: %d\n',errors,blocked);
end

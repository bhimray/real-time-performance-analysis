function restore_iterate(solver, iterate)
%RESTORE_ITERATE Restore available stage arrays of an explicitly supplied iterate.
% Generated offline iterates include pi. Missing recorded fields are NOT inferred.
fields={'x','u','z','sl','su','lam','pi'};
for k=1:numel(fields)
    name=fields{k};
    if ~isfield(iterate,name), continue; end
    values=iterate.(name);
    if ~iscell(values), values=num2cell(values,1); end
    for stage=1:numel(values)
        if ~isempty(values{stage})
            validateattributes(values{stage},{'double'},{'finite','real'});
            solver.set(name,values{stage},stage-1);
        end
    end
end
end

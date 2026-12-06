function iterate = capture_iterate(solver, N, iteration)
%CAPTURE_ITERATE Capture a complete offline iterate, including computed pi.
% An omitted iteration requests the current returned iterate.
fields={'x','u','z','sl','su','lam','pi'};
iterate=struct();
for k=1:numel(fields)
    name=fields{k}; count=N+1;
    if ismember(name,{'u','z','pi'}), count=N; end
    values=cell(count,1);
    for stage=0:count-1
        if nargin<3, values{stage+1}=solver.get(name,stage);
        else, values{stage+1}=solver.get(name,stage,iteration);
        end
    end
    iterate.(name)=values;
end
end

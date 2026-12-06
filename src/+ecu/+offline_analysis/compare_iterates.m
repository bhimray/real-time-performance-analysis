function comparison = compare_iterates(left, right)
%COMPARE_ITERATES A9.1 elementwise equality for this physical-unit five-state OCP.
% States/inputs are scaled; duals and slacks are compared as stored.
fields={'x','u','z','sl','su','lam','pi'};
comparison=struct('Equal',true,'MaxScaledDifference',0,'FailedFields',strings(0,1));
for k=1:numel(fields)
    field=fields{k}; equal=true;
    if ~isfield(left,field) || ~isfield(right,field) || numel(left.(field))~=numel(right.(field))
        equal=false;
    else
        for stage=1:numel(left.(field))
            a=left.(field){stage}; b=right.(field){stage};
            if ~isequal(size(a),size(b)), equal=false; continue; end
            if isempty(a), continue; end
            if strcmp(field,'x'), a=a./[1;.1;5;1;.5]; b=b./[1;.1;5;1;.5]; end
            if strcmp(field,'u'), a=a./[9000;9000;6000]; b=b./[9000;9000;6000]; end
            difference=abs(a-b);
            if any(~isfinite([a(:);b(:)])), equal=false; end
            equal=equal && all(difference<=1e-9+1e-9*max(abs(a),abs(b)),'all');
            comparison.MaxScaledDifference=max(comparison.MaxScaledDifference,max(difference,[],'all'));
        end
    end
    if ~equal, comparison.Equal=false; comparison.FailedFields(end+1)=string(field); end
end
end

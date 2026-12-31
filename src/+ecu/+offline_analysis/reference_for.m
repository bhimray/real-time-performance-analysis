function result = reference_for(record, start, onlineSolver, referenceSolver, config, online)
%REFERENCE_FOR A9.2 routes for the five-state archived OCP in physical units.
% Both solvers must be dedicated offline handles. Reference variant is chosen
% by caller/campaign, never by this function based on an individual record.
% A paired reference comparison can reuse the original online result.
if nargin < 6 % if online problem is not solved; solve it
    online = ecu.offline_analysis.online_run(record, start, onlineSolver, config);
else
    assert(isequaln(online.Record, record) && isequaln(online.Config, config) && ...
        online.Initialization.Start == string(start), ...
        'The saved online result must match the record, configuration and starting guess.');
end
result=struct( ...
    'Online',online, ...
    'Reference',[], 'Continuation',[], ...
    'FromStart',[],'ReferenceStatus', ...
    "unresolved",'Route',"none", ...
    'Branch',"not_established", ...
    'RefineMoved',false);
z=struct('Record',record, ...
    'Config',config, ...
    'Iterate',online.Iterates{end} ...
    );
finite = all(isfinite([online.X(:); online.U(:)]));
continuation=[];
if online.Status==0 && finite
    continuation=ecu.offline_analysis.refine(z,referenceSolver);
    if accepted(continuation)
        distance=norm((continuation.FirstInput-online.U(:,1))./[9000;9000;6000]);
        result.RefineMoved=distance>1e-4;
        if ~result.RefineMoved
            result.Reference=continuation; 
            result.Route="online_refined"; 
            result.Branch="same";
        end
    end
end

if isempty(result.Reference)
    candidate=ecu.offline_analysis.reference_solve(record,start,referenceSolver,config);
    result.FromStart=candidate;
    if finite && isempty(continuation)
        continuation=ecu.offline_analysis.refine(z,referenceSolver);
    end
    if accepted(candidate)
        result.Reference=candidate; result.Route="from_start";
        if ~isempty(continuation) && accepted(continuation) && ...
                norm((candidate.FirstInput-continuation.FirstInput)./[9000;9000;6000])<=1e-6
            result.Branch="by_continuation";
        end
    elseif ~isempty(continuation) && accepted(continuation)
        result.Reference=continuation; result.Route="online_refined"; result.Branch="same";
    end
end

result.Continuation=continuation;
if ~isempty(result.Reference), result.ReferenceStatus=result.Reference.ReferenceStatus; end
result.Scope="Five-state physical-input OCP; incomplete recorded dual initialization is explicitly flagged. No campaign coverage selection is inferred.";
end

function value=accepted(result)
value=ismember(result.ReferenceStatus,["resolved","ref_loose"]);
end

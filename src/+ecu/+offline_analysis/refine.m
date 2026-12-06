function result = refine(z, solver)
%REFINE Run the fixed reference configuration from a complete offline iterate.
% z.Record and z.Config freeze the problem; z.Iterate supplies its initialization.
% Example: z=struct('Record',record,'Config',config,'Iterate',online.Iterates{end});
assert(isstruct(z) && all(isfield(z,{'Record','Config','Iterate'})), ...
    'z needs Record, Config and a complete offline Iterate.');
required={'x','u','z','sl','su','lam','pi'};
assert(all(isfield(z.Iterate,required)),'Refinement requires a full offline iterate.');
result=ecu.offline_analysis.reference_solve(z.Record,"warm",solver,z.Config,z.Iterate);
end

function data = import_matlab_run(run)
%IMPORT_MATLAB_RUN Read logged frozen problems; deliberately omit pi.
config = run.config;
records = repmat(ecu.offline_analysis.empty_record(),numel(run.instances),1);
for k=1:numel(records)
    instance = run.instances(k);
    r = records(k); r.Index=k; r.Time_s=instance.t;
    r.InputTimeEstimate_s=instance.t;
    r.X0=instance.x0; r.P=instance.P;
    r.WarmX=instance.init_x; r.WarmU=instance.init_u;
    if isfield(instance,'nlp_initialization')
        r.InitialIterate=instance.nlp_initialization;
        % User requested omission of recorded pi. Offline-computed pi can
        % still be captured and restored for full-iterate continuation.
        if isfield(r.InitialIterate,'pi'), r.InitialIterate=rmfield(r.InitialIterate,'pi'); end
    end
    r.LowerBounds=zeros(5,config.N); r.UpperBounds=zeros(5,config.N);
    for stage=1:config.N
        [r.LowerBounds(:,stage),r.UpperBounds(:,stage)] = ...
            ecu.control.constraint_bounds(r.P(:,stage),instance.mu,config);
    end
    r.BoundsOrigin="reconstructed with ecu.control.constraint_bounds and saved mu/config";
    r.RecordedX=log_value(run.log,'x_prediction',k);
    r.RecordedU=log_value(run.log,'u_prediction',k);
    r.RecordedStatus=log_value(run.log,'status',k);
    r.RecordedCost=log_value(run.log,'cost',k);
    r.RecordedIterations=log_value(run.log,'sqp_iter',k);
    r.RecordedTime_s=log_value(run.log,'time_tot',k);
    r.RecordedQpTime_s=log_value(run.log,'time_qp',k);
    statistics=log_value(run.log,'statistics',k);
    if size(statistics,2)>=5, r.RecordedResiduals=statistics(:,2:5); end
    if size(statistics,2)>=7, r.RecordedQpIterations=statistics(:,7); end
    r.Notes=["Bounds reconstructed with the current helper; verify against archived source.";
        "Available recorded initialization is restored; incoming pi stays omitted as requested.";
        "Legacy signed lam0 is not a raw stage-zero multiplier vector."];
    records(k)=r;
end
data=struct('SchemaVersion',1,'Source',"",'Config',config, ...
    'Records',records,'ImportKind',"MATLAB run");
end

function value = log_value(log, field, index)
if ~isfield(log,field), value=[]; return; end
values=log.(field);
if iscell(values), value=values{index};
elseif isvector(values), value=values(index);
else, value=values(index,:);
end
end

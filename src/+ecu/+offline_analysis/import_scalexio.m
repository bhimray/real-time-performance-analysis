function data = import_scalexio(raw, config)
%IMPORT_SCALEXIO Preserve native times, parameters, bounds and recorded outputs.
h = raw.horizon;
assert(size(h.X, 1) == 6, 'ecu:offline:RecordingSchema', ...
    'The legacy five-state readable converter is incompatible with this solver. Recommission six-state acquisition first.');
inputOnly=~h.Available; % is raw data available, ~1 means yes
if inputOnly
    h=ecu.offline_analysis.read_frozen_inputs(raw,config);
end
N = config.N;
%% get the state and time for the given variable/base from the raw data for given dimension
[warmX, tx] = ecu.offline_analysis.read_recorded_grid(raw,"solverInputs.x_init",config.nx,N+1);
[warmU, tu] = ecu.offline_analysis.read_recorded_grid(raw,"solverInputs.u_init",config.nu,N);
assert(isequal(tx,h.Time_s(:)) && isequal(tu,tx), ...
    'Input and output native clocks differ; alignment must be inspected first.');
records = repmat(ecu.offline_analysis.empty_record(),numel(tx),1);
initialization=ecu.scalexio_analysis.read_initialization_snapshots(raw);
if initialization.Available
    assert(isequal(initialization.Time_s,tx),'Incoming initialization clock differs from solver inputs.');
end
for k = 1:numel(tx)
    r = records(k);
    r.Index = k; r.Time_s = tx(k);
    if isfield(raw,'selection')
        clockRow=find(startsWith(string(raw.channelDictionary.OriginalName),"solverInputs.x_init["),1);
        tag=string(raw.channelDictionary.Timetable(clockRow));
        r.Index=raw.selection.SourceRows.(tag)(k);
    end
    r.InputTimeEstimate_s = h.EstimatedInputTime_s(k);
    r.X0 = h.X0(:,k); r.P = h.P(:,:,k);
    r.WarmX = warmX(:,:,k); r.WarmU = config.input_scale .* warmU(:,:,k);
    if initialization.Available
        incoming=struct();
        incoming.x=num2cell(r.WarmX,1).';
        incoming.u=num2cell(warmU(:,:,k),1).'; % Full iterate retains normalized solver units.
        incoming.z=repmat({zeros(0,1)},N,1); % Current model has nz=0.
        incoming.pi=num2cell(initialization.PiBefore(:,:,k),1).';
        incoming.sl=[num2cell(initialization.SlBefore(:,:,k),1).';{zeros(0,1)}];
        incoming.su=[num2cell(initialization.SuBefore(:,:,k),1).';{zeros(0,1)}];
        incoming.lam=cell(N+1,1); offset=0;
        for stage=1:N+1
            width=initialization.LamStageWidths(stage);
            incoming.lam{stage}=initialization.lam_before_solve(offset+(1:width),k);
            offset=offset+width;
        end
        r.InitialIterate=incoming;
    end
    r.LowerBounds = h.ConstraintLower(:,:,k);
    r.UpperBounds = h.ConstraintUpper(:,:,k);
    r.BoundsOrigin = "recorded solver input";
    r.RecordedX = h.X(:,:,k);
    % Node zero is reconstructed from the input, not a returned solver output.
    returnedX0 = isfield(h,'ReturnedX0Available') && h.ReturnedX0Available;
    if ~returnedX0
        r.RecordedX(:,1) = NaN;
    end
    r.RecordedU = config.input_scale .* h.U(:,:,k); % Unrecorded returned U0 stays NaN.
    r.RecordedLowerSlack = h.LowerSlack(:,:,k);
    r.RecordedUpperSlack = h.UpperSlack(:,:,k);
    r.RecordedStatus = h.SolverStatus(k); r.RecordedCost = h.SolverCost(k);
    r.RecordedIterations = raw.solver.solver_sqp_iterations(k);
    r.RecordedTime_s = raw.solver.solver_time_s(k);
    r.RecordedQpTime_s = raw.solver.solver_qp_time_s(k);
    if isfield(raw,'solverHistory') && raw.solverHistory.Available
        count = min(size(raw.solverHistory.Residuals,2),raw.solverHistory.Length(k));
        r.RecordedResiduals = raw.solverHistory.Residuals(:,1:count,k).';
        r.RecordedQpIterations = raw.solverHistory.QpIterations(1:count,k);
    end
    if isfield(h,'LamStage0')
        r.RecordedLam0 = h.LamStage0(:,k);
    end
    r.Notes = ["Input time is recording time minus logged solve duration, an estimate.";
        "Returned X0 and U0 are unavailable; output comparison excludes them.";
        "Recorded slacks and lam0 are outputs, not incoming warm-start values."];
    %% it is important because it is crucial part of our research.
    if returnedX0 && isfield(h,'U0Available') && h.U0Available
        r.Notes(2) = "Direct returned X0/U0 are available and preserved; outputs are not warm-start guesses.";
    end
    if inputOnly
        r.Notes(end+1)="Imported actual frozen inputs. Returned X/U are not decoded; their comparisons remain NaN. Input boxes/references follow the supplied matching config and existing replay policy.";
    end
    if initialization.Available
        r.Notes(end+1)="Separate actual incoming pi/lam/sl/su snapshots are available and restored; returned values are not substituted.";
    end
    if any(r.LowerBounds>r.UpperBounds,'all')
        r.Notes(end+1)="Recorded constraint lower bound exceeds upper bound; preserved without repair.";
    end
    records(k) = r;
end
% lam_stage0 is a raw 36-element output, not the signed five-element costate.
d = raw.channelDictionary;
selection = find(endsWith(string(d.OriginalPath),"/lam_stage0"));
if ~isempty(selection)
    requested = "Out1["+string((0:35).')+"]";
    [found,pos] = ismember(requested,string(d.OriginalName(selection)));
    if all(found) && numel(selection)==36
        entries = selection(pos);
        clocks = unique(d.XIndex(entries)); names = unique(string(d.Timetable(entries)));
        assert(isscalar(clocks) && isscalar(names),'lam0 spans clocks.');
        assert(isequal(double(raw.metadata.TimeBases(clocks).Data(:)),tx),'lam0 clock differs.');
        tt = raw.signals.(names);
        lam = tt{:,cellstr(d.SignalName(entries))}.';
        for k=1:numel(records), records(k).RecordedLam0=lam(:,k); end
    end
end
data = struct('SchemaVersion',1,'Source',"",'Config',config, ...
    'Records',records,'ImportKind',"SCALEXIO readable");
end

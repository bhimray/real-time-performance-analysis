function evidence = plantInvariantEvidence(readable, options)
%PLANTINVARIANTEVIDENCE Extract full native plant histories without interpolation.
arguments
    readable (1,1) struct
    options.SignalMap (1,1) struct = struct()
    options.PlantKind (1,1) string {mustBeMember(options.PlantKind,["nominal_A3","asm","unknown"])} = "unknown"
    options.SpeedErrorIndependent (1,1) logical = false
    options.LowSpeedPolicy (1,1) string {mustBeMember(options.LowSpeedPolicy,["recorded","not_applied"])} = "recorded"
end
signalMap = options.SignalMap;
if isempty(fieldnames(signalMap))
    signalMap = ecu.s3b.checks.plantInvariantSignalMap(options.PlantKind);
end
if options.PlantKind == "asm"
    evidence = ecu.s3b.checks.asmSpeedErrorEvidence(readable,signalMap);
    return
end
fields = ["Vx","Vy","Theta","ReferenceSpeed","SpeedError","AfterLowSpeedRule"];
run = struct();
clock = [];
for name = fields
    if name == "AfterLowSpeedRule" && options.LowSpeedPolicy == "not_applied"
        continue
    end

    assert( ...
        isfield(signalMap,name), ...
        'ecu:s3b:PlantSignal', ...
        'Configure the %s plant identity.', ...
        name);

    identity = signalMap.(name);
    signal = ecu.s3b.offline_tools.descriptorSignal(readable,identity);

    assert( ...
        signal.Available, ...
        'ecu:s3b:PlantSignal', ...
        '%s: %s', ...
        name, ...
        signal.Reason);
    assert( ...
        isfield(identity,'Scale') && isscalar(identity.Scale) && isfinite(identity.Scale), ...
        'ecu:s3b:PlantUnits', ...
        'Specify the recorded-to-SI scale for %s.', ...
        name);

    values = signal.Values*identity.Scale;
    if name == "Vx"
        clock = signal.Time_s;
    elseif isscalar(values)

        assert(isfield(identity,'Constant') && identity.Constant, ...
            'ecu:s3b:PlantClock','Only explicitly declared constants may be broadcast.');

        values = repmat(values,numel(clock),1);
    else

        assert(isequal(signal.Time_s,clock),'ecu:s3b:PlantClock', ...
            'Plant channels must share exact native timestamps; no rounding or interpolation.');
    end
    run.(name) = values(:);
end
if options.LowSpeedPolicy == "not_applied"
    run.AfterLowSpeedRule = false(numel(clock),1);
else

    assert(all(ismember(run.AfterLowSpeedRule,[0 1])), ...
        'ecu:s3b:PlantLowSpeed','Low-speed history must contain only known logical flags.');

    run.AfterLowSpeedRule = logical(cummax(run.AfterLowSpeedRule));
end
run.Time_s = clock;
run.PlantKind = options.PlantKind;
run.SpeedErrorIndependent = options.SpeedErrorIndependent;
run.LowSpeedPolicy = options.LowSpeedPolicy;
evidence = struct( ...
    'Runs', ...
    run, ...
    'SignalMap', ...
    signalMap);
end

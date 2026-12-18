function result = checkPlantInvariant(evidence, options)
%CHECKPLANTINVARIANT Evaluate full-run A3 drift with independent plant provenance.
arguments
    evidence (1,1) struct = struct()
    options.OutputFolder (1,1) string = ""
    options.ConversionTolerance_mps (1,1) double {mustBePositive,mustBeFinite} = 1e-9
end
result = ecu.s3b.support.newResult("11",evidence,"Runs");
if result.Status == "blocked"
    result = ecu.s3b.support.publish(result,options.OutputFolder);
    return
end
runs = evidence.Runs;
asm = arrayfun(@(run) isfield(run,'PlantKind') && string(run.PlantKind) == "asm",runs);

assert(~any(asm) || all(asm),'ecu:s3b:MixedPlantKind', ...
    'Report ASM conversion and nominal-plant invariants separately.');

if ~isempty(runs) && all(asm)
    result = ecu.s3b.checks.checkAsmSpeedError( ...
        evidence, ...
        Tolerance_mps=options.ConversionTolerance_mps, ...
        OutputFolder=options.OutputFolder);
    return
end
drift = NaN(numel(runs),1);
covered = false(size(drift));
independent = false(size(drift));
for index = 1:numel(runs)
    run = runs(index);
    fields = {'Vx','Vy','Theta','ReferenceSpeed','SpeedError','AfterLowSpeedRule'};

    assert(all(isfield(run,fields)),'ecu:s3b:PlantSignals','Missing full plant histories.');

    count = numel(run.Vx);
    for field = fields

        assert(isnumeric(run.(field{1})) || islogical(run.(field{1})), ...
            'ecu:s3b:PlantSignals','Plant histories must be numeric or logical.');
        assert(numel(run.(field{1})) == count && isvector(run.(field{1})), ...
            'ecu:s3b:PlantSignals','Plant histories must have equal nonempty vector lengths.');
    end

    assert(all(ismember(run.AfterLowSpeedRule(:),[0 1])), ...
        'ecu:s3b:PlantLowSpeed','Low-speed flags are missing or invalid.');

    c = run.Vx(:).*cos(run.Theta(:))-run.Vy(:).*sin(run.Theta(:))- ...
        run.ReferenceSpeed(:)-run.SpeedError(:);
    keep = ~logical(cummax(run.AfterLowSpeedRule(:)));
    if ~isempty(c) && keep(1) && any(keep) && all(isfinite(c(keep)))
        drift(index) = max(abs(c(keep)-c(1)));
        covered(index) = true;
    end
    independent(index) = isfield(run,'PlantKind') && string(run.PlantKind) == "nominal_A3" && ...
        isfield(run,'SpeedErrorIndependent') && isequal(run.SpeedErrorIndependent,true) && ...
        isfield(run,'LowSpeedPolicy') && ismember(string(run.LowSpeedPolicy),["recorded","not_applied"]);
end
result.Measurements = struct( ...
    'MaxDrift_mps', ...
    drift, ...
    'Covered', ...
    covered, ...
    'IndependentNominalPlant', ...
    independent);
passed = all(drift(covered & independent) <= 1e-9);
complete = ~isempty(runs) && all(covered & independent);
result = ecu.s3b.support.verdict( ...
    result, ...
    passed, ...
    complete, ...
    'A3 invariant against its initial value; exclude samples after the low-speed rule.');
if any(~independent)
    result.Reason = result.Reason+" ASM/derived/unknown data do not certify the independent nominal-plant invariant.";
end
result = ecu.s3b.support.publish(result,options.OutputFolder);
end

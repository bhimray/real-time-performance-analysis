function artifact = runExpansion(manifest, firstProcessingFile, options)
%RUNEXPANSION Resume A7 development rounds against available future recordings.
arguments
    manifest table
    firstProcessingFile (1,1) string
    options.OutputFolder (1,1) string
    options.ReferenceProfile (1,1) string = "reference_mirror"
    options.AllowExecution (1,1) logical = false
    options.AllowBuild (1,1) logical = false
    options.MaximumHours (1,1) double = 24
end

assert(options.AllowExecution && options.MaximumHours > 0 && options.MaximumHours <= 24, ...
    'ecu:s4:ExpansionExecution', 'Enable execution explicitly with a maximum of 24 machine-hours.');

first = ecu.s4.support.readArtifact(firstProcessingFile);

assert(isfield(first,'LabelSummary') && ~isempty(first.LabelSummary), ...
    'ecu:s4:FirstBatch', 'First-batch v1_process must have completed before expansion.');

clock = tic;
roundStatus = strings(10,1);
errors = strings(10,1);
for round = 1:10
    remaining = options.MaximumHours-toc(clock)/3600;
    if remaining <= 0
        roundStatus(round:end) = "budget_not_started";
        break
    end
    cohort = ecu.s4.preparation.cohortIds(round);
    rows = ismember(manifest.Instance,cohort.Instance);
    if ~all(ismember(cohort.Instance,manifest.Instance(rows)))
        roundStatus(round) = "recordings_missing";
        continue
    end
    target = fullfile(options.OutputFolder,"round_"+string(round));
    try
        prepared = ecu.s4.preparation.prepareDataset(manifest(rows,:),OutputFolder=target);
        result = ecu.s4.preparation.runStudies( ...
            prepared, ...
            OutputFolder=fullfile(target,"studies"), ...
            ReferenceProfile=options.ReferenceProfile, ...
            AllowExecution=true, ...
            AllowBuild=options.AllowBuild, ...
            MaximumHours=remaining);
        roundStatus(round) = "study_batch_returned";
        ecu.s4.support.saveArtifact(target,"expansion_progress",result);
    catch exception
        roundStatus(round) = "error";
        errors(round) = string(exception.identifier)+": "+string(exception.message);
    end
end
artifact = struct( ...
    'Rounds', ...
    table( ...
        (1:10).', ...
        roundStatus, ...
        errors, ...
        VariableNames={'Round','Status','Error'}), ...
    'ElapsedHours', ...
    toc(clock)/3600, ...
    'Note', ...
    "Only available recordings are processed; missing acquisition is not fabricated. Check per-sample progress for completion.");
ecu.s4.support.saveArtifact(options.OutputFolder,"expansion",artifact);
end

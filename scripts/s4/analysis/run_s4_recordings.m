function summary = run_s4_recordings(folder, objective, runner, defaults, options)
%RUN_S3B_RECORDINGS Apply one objective to every recording and supplied input case.
arguments
    folder (1,1) string
    objective (1,1) string
    runner (1,1) function_handle
    defaults (1,1) struct
    options.ImportReadable (1,1) logical = false
    options.UseSelection (1,1) logical = true
    options.ExpectedConfig (1,1) struct = struct()
    options.SampleField (1,1) string = ""
    options.AllTrials (1,1) logical = false
end
ecu.s4.analysis.requireSelections(folder);
files = dir(fullfile( ...
    folder, ...
    '*', ...
    'selection', ...
    '*_selected_records.mat'));

assert(~isempty(files),'ecu:s4:SelectionMissing','For historical inspection selections run run_s4_collect_time_window; official S4 uses run_prepare_dataset.');

template = struct( ...
    'Recording', ...
    "", ...
    'Status', ...
    "blocked", ...
    'InputFile', ...
    "", ...
    'Results', ...
    {{}}, ...
    'Errors', ...
    strings(0,1));
summary = repmat(template,numel(files),1);
for recordingIndex = 1:numel(files)
    recordingPath = string(fileparts(files(recordingIndex).folder));
    [~,recordingName] = fileparts(recordingPath);
    inputFile = fullfile(recordingPath,'inputs',objective + ".mat");
    summary(recordingIndex).Recording = recordingName;
    summary(recordingIndex).InputFile = inputFile;
    ecu.s3b.support.reportProgress( ...
        objective, ...
        recordingIndex-1, ...
        numel(files), ...
        Message="recording " + recordingName);
    try
        selectedStudy = struct();
        if options.UseSelection
            selectedStudy = ecu.s3b.preparation.loadStudySelection(recordingPath);
        end
        if isfile(inputFile)
            saved = load(inputFile,'inputs');

            assert( ...
                isfield(saved,'inputs') && isstruct(saved.inputs) &&  ~isempty(saved.inputs), ...
                'ecu:s3b:BatchInputs', ...
                'Expected a nonempty inputs struct array in %s.', ...
                inputFile);

            cases = saved.inputs;
        elseif options.ImportReadable
            cases = struct();
        else
            summary(recordingIndex).Errors = "Missing objective inputs: " + inputFile;
            continue
        end
        if options.UseSelection && ~options.ImportReadable
            for selectedCase = 1:numel(cases)
                cases(selectedCase) = ecu.s3b.preparation.restrictStudyInputs(cases(selectedCase),selectedStudy);
            end
        end
        if strlength(options.SampleField) > 0 && isscalar(cases) && ...
                isfield(cases,options.SampleField)
            samples = cases.(options.SampleField);
            cases = repmat(cases,numel(samples),1);
            for sampleIndex = 1:numel(samples)
                cases(sampleIndex).(options.SampleField) = samples(sampleIndex);
            end
        end
        if options.AllTrials
            expanded = cell(numel(cases),1);
            for inputIndex = 1:numel(cases)
                trials = cases(inputIndex).results.Trials;
                trialCases = repmat(cases(inputIndex),numel(trials),1);
                for trialIndex = 1:numel(trials)
                    trialCases(trialIndex).sampleIndex = trials(trialIndex).SampleIndex;
                    trialCases(trialIndex).cap = trials(trialIndex).Cap;
                    trialCases(trialIndex).start = string(trials(trialIndex).Start);
                end
                expanded{inputIndex} = trialCases;
            end
            cases = vertcat(expanded{:});
        end
        assert(~isempty(cases),'ecu:s3b:BatchInputs','No sample inputs supplied.');
        outputs = cell(numel(cases),1);
        errors = strings(numel(cases),1);
        for caseIndex = 1:numel(cases)
            ecu.s3b.support.reportProgress( ...
                objective + "/" + recordingName, ...
                caseIndex-1, ...
                numel(cases), ...
                Message="input case " + caseIndex);
            try
                input = defaults;
                names = fieldnames(cases(caseIndex));
                for fieldIndex = 1:numel(names)
                    input.(names{fieldIndex}) = cases(caseIndex).(names{fieldIndex});
                end
                if options.ImportReadable
                    assert(options.UseSelection,'ecu:s3b:SelectionRequired', ...
                        'Frozen study inputs must come from the persisted selection.');
                    if isfield(input,'configSource')
                        studyConfig = ecu.s3b.offline_tools.loadStudyConfig(input.configSource);
                        assert(isequaln(selectedStudy.Config,studyConfig), ...
                            'ecu:s3b:SelectionConfig','Selected records use a different configuration.');
                    end
                    if ~isempty(fieldnames(options.ExpectedConfig))
                        assert(isequaln(selectedStudy.Config,options.ExpectedConfig), ...
                            'ecu:s3b:SolverConfigMismatch','Online solver configuration differs from selected records.');
                    end
                    study = selectedStudy;
                    if isfield(input,'sampleIndices') && ~isempty(input.sampleIndices)
                        study = ecu.s3b.preparation.loadStudySelection( ...
                            recordingPath, ...
                            SampleIndices=input.sampleIndices);
                    end
                    if isfield(input,'timeMode')
                        assert(string(input.timeMode) == study.TimeMode, ...
                            'ecu:s3b:SelectionTimeMode','Prepare selections again for the requested time mode.');
                    end
                    input.records = study.Records;
                    input.config = study.Config;
                    input.preparation = study.Preparation;
                    input.selection = study;
                elseif options.UseSelection
                    input.selection = selectedStudy;
                    input.records = selectedStudy.Records;
                end
                if isfield(defaults,'outputFolder')
                    input.outputFolder = defaults.outputFolder;
                end
                if isfield(input,'outputFolder') && strlength(input.outputFolder) > 0
                    input.outputFolder = fullfile( ...
                        input.outputFolder, ...
                        recordingName, ...
                        objective, ...
                        sprintf('sample_%06d',caseIndex));
                end
                outputs{caseIndex} = runner(input);
            catch exception
                errors(caseIndex) = string(exception.identifier) + ": " + string(exception.message);
            end
        end
        ecu.s3b.support.reportProgress( ...
            objective + "/" + recordingName, ...
            numel(cases), ...
            numel(cases), ...
            Message="input cases complete");
        summary(recordingIndex).Results = outputs;
        summary(recordingIndex).Errors = errors;
        summary(recordingIndex).Status = "processed";
        if any(strlength(errors) > 0)
            summary(recordingIndex).Status = "error";
        end
    catch exception
        summary(recordingIndex).Status = "error";
        summary(recordingIndex).Errors = string(exception.identifier) + ": " + string(exception.message);
    end
end
ecu.s3b.support.reportProgress( ...
    objective, ...
    numel(files), ...
    numel(files), ...
    Message="recordings complete");
end

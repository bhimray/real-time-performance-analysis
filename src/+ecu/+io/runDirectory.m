function folder = runDirectory(block, experiment, options)
    %RUNDIRECTORY Replace the recording-specific derived run bundle under the central data root.
    % Callers save raw inputs first, then derived outputs. Raw input files cannot be inside the replaced bundle.
    arguments
        block (1,1) string {mustBeMember(block, ...
            ["S3a","S3b","S4","S5","S6","S7","S8a","S8b"])}
        experiment (1,1) string
        options.Root (1,1) string = ecu.project.root()
        options.Inputs string = strings(0,1)
    end
    assert(~isempty(regexp(experiment, '^[A-Za-z0-9][A-Za-z0-9_-]*$', 'once')), ...
        'ecu:ExperimentName', 'Use a simple experiment name without path separators.');
    stamp = string(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd_HHmmssSSS'));
    names = strings(numel(options.Inputs),1);
    for k = 1:numel(options.Inputs)
        matches = regexpi(options.Inputs(k),'rec\d+_\d+(?:_(?:warm|cold))?','match');
        if ~isempty(matches)
            names(k) = lower(string(matches(end)));
        else
            [~, names(k)] = fileparts(options.Inputs(k));
            names(k) = regexprep(names(k),'_readable$','');
        end
    end
    names = sort(unique(names(strlength(names)>0)));
    identifier = experiment;
    if isscalar(names)
        identifier = names(1);
    elseif numel(names) > 1
        identifier = names(1) + "_to_" + names(end) + "_" + numel(names) + "_recordings";
    end
    identifier = regexprep(identifier,'[^A-Za-z0-9_.-]','_');
    candidate = fullfile(ecu.io.dataRoot(options.Root),block,experiment,identifier);
    previousManifest = fullfile(candidate,"manifest.json");
    if isfile(previousManifest)
        previous = jsondecode(fileread(previousManifest));
        if isfield(previous,"recordings")
            previousNames = string(previous.recordings);
            assert(isequal(names(:),sort(previousNames(:))), ...
                'ecu:RecordingCollision','This output belongs to different recordings.');
        end
    end
    folder = ecu.io.namedDirectory(fullfile(ecu.io.dataRoot(options.Root),block,experiment), ...
        identifier, Inputs=options.Inputs);
    for name = ["raw", "processed", "tables", "figures", "reports", "logs"]
        mkdir(fullfile(folder, name));
    end
    manifest = struct('schemaVersion', 1, 'block', block, 'experiment', experiment, ...
        'runId', identifier, 'createdUtc', stamp, 'projectRoot', options.Root, ...
        'inputs', options.Inputs, 'matlabVersion', string(version), 'status', "created");
    manifest.recordings = names;
    manifest.inputFiles = inputIdentities(options.Inputs);
    manifest.controllerConfigSha256 = string(ecu.simulation.file_hash( ...
        fullfile(ecu.project.root(), "config", "controller_config.m")));
    manifest.baselineRegisterSha256 = string(ecu.simulation.file_hash( ...
        fullfile(ecu.project.root(), "docs", "references", "implementation-baseline-and-deviations.md")));
    ecu.simulation.write_json(fullfile(folder, "manifest.json"), manifest);
end

function identities = inputIdentities(inputs)
    identities = repmat(struct('path',"",'bytes',NaN,'sha256',""),numel(inputs),1);
    for k = 1:numel(inputs)
        identities(k).path = inputs(k);
        if isfile(inputs(k))
            info = dir(inputs(k));
            identities(k).bytes = info.bytes;
            identities(k).sha256 = string(ecu.simulation.file_hash(inputs(k)));
        end
    end
end

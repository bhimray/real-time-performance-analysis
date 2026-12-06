function folder = runDirectory(block, experiment, options)
    %RUNDIRECTORY Allocate a unique immutable run bundle under the central data root.
    % Callers save raw inputs first, then derived outputs. Never reuse a prior bundle.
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
    identifier = stamp + "_" + string(java.util.UUID.randomUUID());
    folder = fullfile(ecu.io.dataRoot(options.Root), block, experiment, identifier);
    assert(~isfolder(folder), 'ecu:RunCollision', 'Run already exists: %s', folder);
    [ok, message] = mkdir(folder);
    assert(ok, 'ecu:RunCreate', '%s', message);
    for name = ["raw", "processed", "tables", "figures", "reports", "logs"]
        mkdir(fullfile(folder, name));
    end
    manifest = struct('schemaVersion', 1, 'block', block, 'experiment', experiment, ...
        'runId', identifier, 'createdUtc', stamp, 'projectRoot', options.Root, ...
        'inputs', options.Inputs, 'matlabVersion', string(version), 'status', "created");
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

function instance = readInstanceDefinition(file, instanceId)
%READINSTANCEDEFINITION Read an individual instance or select its saved library row.
% The generator is never called; prior draws and scenario identities are retained.
arguments
    file (1,1) string
    instanceId (1,1) double {mustBeInteger,mustBePositive}
end
saved = load(file);
if isfield(saved,'instance')
    instance = saved.instance;
else
    assert(isfield(saved,'artifact') && all(isfield(saved.artifact,{'Cohort','Instances'})), ...
        'ecu:s4:InstanceLibrary', 'Expected an instance or the existing instance library.');

    row = find(saved.artifact.Cohort.Instance == instanceId);

    assert(isscalar(row), 'ecu:s4:InstanceLibrary', 'Requested instance is missing or duplicated.');

    instance = saved.artifact.Instances{row};
end

assert(instance.family_id == 1 && instance.instance_id == instanceId, ...
    'ecu:s4:ScenarioIdentity', 'Saved instance definition disagrees with the manifest.');
end

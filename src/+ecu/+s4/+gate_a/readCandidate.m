function trial = readCandidate(candidates, index)
%READCANDIDATE Read prepared inputs or a legacy saved trial.
if all(ismember({'Record', 'Config'}, candidates.Properties.VariableNames))
    trial = struct( ...
        'Record', candidates.Record{index}, ...
        'Config', candidates.Config{index});
else
    saved = load(candidates.File(index), 'artifact');
    trial = saved.artifact;
end
end

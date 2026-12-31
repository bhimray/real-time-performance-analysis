function evidence = readCurrentActivity(labels, manifest, studyRoot, profile)
%READCURRENTACTIVITY Count noninactive rows in each labelled start's archived return.
% Reads saved trials only. Missing/nonfinite activity remains NaN with a reason;
% trial identity conflicts stop preparation instead of substituting another solve.
keys = {'instance', 'recording', 'k'};
problems = unique(labels(:, keys), 'rows', 'stable');
evidence = labels(:, [keys, {'start'}]);
evidence.NoninactiveRows = NaN(height(labels), 1);
evidence.ActivityReason = repmat("Not an exact label; excluded from Figure 2.", height(labels), 1);
evidence.TrialFile = strings(height(labels), 1);
for problem = 1:height(problems)
    selected = labels.instance == problems.instance(problem) & ...
        string(labels.recording) == string(problems.recording(problem)) & labels.k == problems.k(problem);
    exact = selected & string(labels.l_needed_status) == "exact";
    if ~any(exact)
        continue
    end
    if problem == 1 || mod(problem, 50) == 0 || problem == height(problems)
        fprintf('[Figure 2 activity] %d/%d archived problems\n', problem, height(problems));
    end
    file = fullfile(studyRoot, string(problems.recording(problem)), profile, ...
        "sample_" + compose("%06d", problems.k(problem)), "trial.mat");
    evidence.TrialFile(selected) = ecu.s4.support.dataPath(file, Relative=true);
    if ~isfile(file)
        evidence.ActivityReason(exact) = "Archived trial missing; no history substitution.";
        continue
    end
    saved = load(file, 'artifact');
    trial = saved.artifact;
    manifestRow = find(string(manifest.Recording) == string(problems.recording(problem)));
    assert(isscalar(manifestRow) && trial.Instance == problems.instance(problem) && ...
        string(trial.Recording) == string(problems.recording(problem)) && ...
        trial.k == problems.k(problem) && string(trial.Profile) == profile && ...
        string(trial.BuildIdentity) == string(manifest.BuildIdentity(manifestRow)), ...
        'ecu:s4:SituationTrialIdentity', 'Trial profile/build/problem identity does not match the dataset.');
    for row = reshape(find(exact), 1, [])
        start = string(labels.start(row));
        matches = cellfun(@(pair) string(pair.Online.Initialization.Start) == start, trial.Pairs);
        assert(nnz(matches) == 1, 'ecu:s4:SituationStart', 'Require one archived return for this start.');
        online = trial.Pairs{find(matches, 1)}.Online;
        archived = trial.Labels(string(trial.Labels.start) == start, :);
        assert(height(archived) == 1 && archived.l_needed == labels.l_needed(row) && ...
            string(archived.l_needed_status) == string(labels.l_needed_status(row)) && ...
            online.Record.Time_s == labels.t(row) && ...
            isequaln(online.Record, trial.Record) && isequaln(online.Config, trial.Config), ...
            'ecu:s4:SituationLabelIdentity', 'Archived return belongs to a different frozen label/problem.');
        arrays = [online.X(:); online.U(:); online.LowerSlack(:); online.UpperSlack(:)];
        if any(~isfinite(arrays)) || isempty(online.Iterates) || isempty(online.Iterates{end})
            evidence.ActivityReason(row) = "Returned arrays or final iterate unavailable/nonfinite.";
            continue
        end
        online.FinalIterate = online.Iterates{end};
        % Reuse A9.8 scaled-margin/slack classification on current returned X/U/slacks.
        metadata = ecu.offline_analysis.reference_metadata(online, online.Record, online.Config);
        states = string(metadata.Rows.State);
        if isempty(states) || any(~ismember(states, ["inactive", "at_bound", "violated"]))
            evidence.ActivityReason(row) = "Returned constraint rows have unavailable activity.";
            continue
        end
        evidence.NoninactiveRows(row) = nnz(ismember(states, ["at_bound", "violated"]));
        evidence.ActivityReason(row) = "";
    end
end
end

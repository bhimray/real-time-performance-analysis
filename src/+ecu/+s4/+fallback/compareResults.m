function artifact = compareResults(analysisRoot, options)
%COMPARERESULTS Read baseline/fallback outcomes and save one campaign decision.
arguments
    analysisRoot (1,1) string
    options.OutputFolder (1,1) string = fullfile(analysisRoot,'fallback','comparison')
end
ecu.s4.analysis.requireSelections(analysisRoot);
baselineFile = fullfile(analysisRoot,'reference_comparison','reference_choice.mat');
baselineChoice = ecu.s4.support.readArtifact(baselineFile);
ecu.s4.fallback.validateSnapshot(baselineChoice.InputFiles);
primary = string(baselineChoice.RecommendedProfile);

assert(ismember(primary,["reference_mirror","reference_project"]), ...
    'ecu:s4:FallbackChoice','A valid baseline recommendation is required.');

profiles = ["reference_mirror","reference_project",primary];
routes = ["baseline","baseline","funnel"];
roots = [analysisRoot,analysisRoot,fullfile(analysisRoot,'fallback',primary+"_funnel")];
for route = ["funnel_robust","funnel_robust_qp200"]
    folder = fullfile(analysisRoot,'fallback',primary+"_"+route);
    if isfolder(folder)
        profiles(end+1) = primary; %#ok<AGROW> % At most two conditional routes.
        routes(end+1) = route; %#ok<AGROW>
        roots(end+1) = folder; %#ok<AGROW>
    end
end
scores = table();
trials = table();
files = [string(baselineChoice.InputFiles.File);string(baselineFile)];
for index = 1:numel(profiles)
    [part,sourceFiles] = ecu.s4.fallback.collectResults( ...
        analysisRoot, ...
        roots(index), ...
        profiles(index), ...
        routes(index));
    score = ecu.s4.fallback.summarizeResults( ...
        part, ...
        profiles(index), ...
        routes(index), ...
        roots(index));
    scores = [scores;score]; %#ok<AGROW> % Bounded campaign route table.
    part.Profile = repmat(profiles(index),height(part),1);
    part.Route = repmat(routes(index),height(part),1);
    trials = [trials;part]; %#ok<AGROW>
    files = [files;sourceFiles]; %#ok<AGROW>
end
choice = ecu.s4.fallback.chooseRoute(scores,primary);
choice.InputFiles = ecu.s4.fallback.snapshotInputs(files);
choice.Rule = "Campaign-wide choice; never switch configurations per record.";
artifact = struct( ...
    'Scores', ...
    scores, ...
    'Trials', ...
    trials, ...
    'Choice', ...
    choice);
ecu.s4.support.saveArtifact(options.OutputFolder,"fallback_comparison",artifact);
disp(scores)
fprintf('Fallback decision: %s | %s | %s\n',choice.Status,choice.ReferenceRoute,choice.Reason);
end

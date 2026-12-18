function [profile, referenceRoot, route] = readReferenceProfile(analysisRoot)
%READREFERENCEPROFILE Require current baseline and applicable fallback decisions.
ecu.s4.analysis.requireSelections(analysisRoot);
file = fullfile(analysisRoot,'reference_comparison','reference_choice.mat');

assert(isfile(file), 'ecu:s4:ReferenceChoice', ...
    'Run both reference variants, then run_s4_compare_references before labels.');

choice = ecu.s4.support.readArtifact(file);
ecu.s4.fallback.validateSnapshot(choice.InputFiles);
referenceRoot = analysisRoot;
route = "baseline";
if choice.Status == "review_required"
    fallbackFile = fullfile(analysisRoot,'fallback','comparison','fallback_comparison.mat');

    assert(isfile(fallbackFile), 'ecu:s4:ReferenceChoice', ...
        'Run the separate fallback workflow and compare its saved results before labels.');

    comparison = ecu.s4.support.readArtifact(fallbackFile);
    choice = comparison.Choice;

    assert(choice.Status == "selected", 'ecu:s4:ReferenceChoice', ...
        'Fallback comparison still requires work: %s', choice.Reason);

    ecu.s4.fallback.validateSnapshot(choice.InputFiles);
    referenceRoot = string(choice.ReferenceRoot);
    route = string(choice.ReferenceRoute);
end

assert(choice.Status == "selected" && ...
    ismember(choice.Profile,["reference_mirror","reference_project"]), ...
    'ecu:s4:ReferenceChoice', 'Reference comparison is incomplete or requires fallback work.');

profile = string(choice.Profile);
end

function artifact = analyzeStateDependence(dataset, options)
%ANALYZESTATEDEPENDENCE Produce separate Family 1 H-T and H-F evidence.
arguments
    dataset (1,1) struct
    options.OutputFolder (1,1) string = ""
end
artifact = struct( ...
    'HT', ...
    ecu.s4.statistics.compareHT(dataset), ...
    'HF', ...
    ecu.s4.statistics.compareHF(dataset), ...
    'Source', ...
    dataset.SourceFile, ...
    'Scope', ...
    "Family 1 development only; no pooled or evaluation claim");
ecu.s4.support.saveArtifact(options.OutputFolder, "htf_analysis", artifact);
ecu.s4.support.saveArtifact(options.OutputFolder, "ht_tables", artifact.HT);

% Partition the completed H-T artifact; do not repeat fits or bootstrap draws.
primary = ecu.s4.processing.selectHTTarget(artifact.HT,"l_needed","F1");
secondary = ecu.s4.processing.selectHTTarget(artifact.HT,"l_needed_plus","F1");
primary.Source = dataset.SourceFile;
secondary.Source = dataset.SourceFile;

ecu.s4.support.saveArtifact(options.OutputFolder, "ht_primary", primary);

ecu.s4.support.saveArtifact(options.OutputFolder, "ht_secondary", secondary);
ecu.s4.support.saveArtifact(options.OutputFolder, "hf_tables", artifact.HF);
end

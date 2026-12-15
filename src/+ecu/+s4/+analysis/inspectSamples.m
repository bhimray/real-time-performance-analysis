function inspectSamples(analysisRoot, options)
%INSPECTSAMPLES Display selected recorded inputs/diagnostics without any solve.
arguments
    analysisRoot (1,1) string
    options.InstanceIds (1,:) double = 1
    options.SourceModes (1,:) string = ["warm","cold"]
    options.SampleIndices double = []
end
index = ecu.s4.analysis.requireSelections(analysisRoot);
index = index(ismember(index.Instance,options.InstanceIds) & ...
    ismember(index.SourceMode,options.SourceModes),:);
for row = 1:height(index)
    folder = fullfile(analysisRoot,index.Recording(row));
    selection = ecu.s3b.preparation.loadStudySelection(folder);
    ids = options.SampleIndices;
    if isempty(ids)
        ids = selection.Samples.RecordIndex;
    end
    disp(selection.Samples)
    for id = reshape(ids,1,[])
        sample = ecu.s3b.sample_analysis.loadSample(folder,id);
        ecu.s3b.sample_analysis.plotSample(sample);
    end
end
end

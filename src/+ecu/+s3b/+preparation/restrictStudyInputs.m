function input = restrictStudyInputs(input, selection)
%RESTRICTSTUDYINPUTS Restrict saved sample-wise inputs and validate cohort provenance.
ids = selection.Samples.RecordIndex;
if isfield(input,'z') && ~isempty(input.z)
    indices = arrayfun(@(z) z.Record.Index,input.z);
    input.z = input.z(ismember(indices,ids));
    assert(~isempty(input.z),'ecu:s3b:SelectedInputs','No selected refinement inputs.');
elseif isfield(input,'pairs') && ~isempty(input.pairs)
    indices = arrayfun(@(pair) pair.Warm.Online.Record.Index,input.pairs);
    cold = arrayfun(@(pair) pair.Cold.Online.Record.Index,input.pairs);
    assert(isequal(indices,cold),'ecu:s3b:PairIdentity','Warm/cold pairs refer to different samples.');
    input.pairs = input.pairs(ismember(indices,ids));
    assert(~isempty(input.pairs),'ecu:s3b:SelectedInputs','No selected reference pairs.');
elseif isfield(input,'results') && isfield(input.results,'Trials')
    keep = ismember([input.results.Trials.SampleIndex],ids);
    input.results.Trials = input.results.Trials(keep);
    input.results.Records = input.results.Records(ismember([input.results.Records.Index],ids));
    assert(any(keep),'ecu:s3b:SelectedInputs','No saved trials belong to the selection.');
elseif isfield(input,'RecordIndices')
    assert(~isempty(input.RecordIndices) && all(ismember(input.RecordIndices,ids)), ...
        'ecu:s3b:SelectedInputs','Saved cohort contains samples outside the selection.');
else
    error('ecu:s3b:SelectionProvenance', ...
        'Saved objective inputs need RecordIndices identifying the selected source samples.');
end
end

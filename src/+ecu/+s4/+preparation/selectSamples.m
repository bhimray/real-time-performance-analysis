function selected = selectSamples(indices)
%SELECTSAMPLES Keep actual original controller IDs 1,9,...,153; never renumber.
arguments
    indices (:,1) double {mustBeInteger,mustBePositive}
end

assert(numel(unique(indices)) == numel(indices), ...
    'ecu:s4:SampleIdentity', 'Duplicate original sample IDs.');

selected = ismember(indices, (1:8:153).');
end

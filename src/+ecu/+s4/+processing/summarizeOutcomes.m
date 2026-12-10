function summary = summarizeOutcomes(outcomes)
%SUMMARIZEOUTCOMES A9.11 event rates retain failed runs in every denominator.
names = ["Completed","Collision","Stopped","RunOff","SoftwareFailure"];
counts = zeros(numel(names),1);
fractions = nan(numel(names),1);
for index = 1:numel(names)
    values = outcomes.(names(index));

    assert(all(ismember(values,[0 1])), 'ecu:s4:OutcomeFlag', 'Outcome flags must be observed logical values.');

    counts(index) = nnz(values == 1);
    fractions(index) = counts(index)/max(1,height(outcomes));
end
summary = table( ...
    names.', ...
    counts, ...
    fractions, ...
    VariableNames={'Outcome','Count','Fraction'});
end

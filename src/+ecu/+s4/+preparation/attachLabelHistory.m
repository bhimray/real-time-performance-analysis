function labels = attachLabelHistory(labels, histories)
%ATTACHLABELHISTORY Copy saved SQP histories into the A8 wide-column schema.
% Missing observed entries remain NaN. No labels/errors/iterates are recomputed.
arguments
    labels table
    histories (1,1) struct
end
for row = 1:height(labels)
    start = string(labels.start(row));

    assert(isfield(histories,start) && istable(histories.(start)), ...
        'ecu:s4:AssemblyHistory', 'Saved %s label history is unavailable.', start);

    history = histories.(start);

    assert(all(ismember({'sqp_iter','epsilon','rdiag','obs'}, ...
        history.Properties.VariableNames)) && ...
        all(isfinite(history.sqp_iter) & history.sqp_iter >= 0 & ...
        history.sqp_iter <= 60 & history.sqp_iter == fix(history.sqp_iter)) && ...
        numel(unique(history.sqp_iter)) == height(history), ...
        'ecu:s4:AssemblyHistory', 'History SQP indices must be unique integers in 0:60.');

    for prefix = ["eps","rdiag","obs"]
        source = prefix;
        if prefix == "eps"
            source = "epsilon";
        end
        for iteration = 0:60
            column = prefix+"_"+iteration;
            if ~ismember(column,string(labels.Properties.VariableNames))
                labels.(column) = nan(height(labels),1);
            end
            position = find(history.sqp_iter == iteration);
            value = NaN;
            if isscalar(position)
                value = history.(source)(position);
            end
            if isfinite(labels.(column)(row))

                assert(isequaln(labels.(column)(row),value), ...
                    'ecu:s4:AssemblyHistory', 'Existing wide history differs from the saved history.');
            end
            labels.(column)(row) = value;
        end
    end
end
end

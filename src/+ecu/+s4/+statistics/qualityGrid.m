function [quality, charged] = qualityGrid(labels, counts)
%QUALITYGRID Apply A16 returned-iterate charging beyond actual executed L.
quality = nan(height(labels),numel(counts));
charged = nan(size(quality));
for row = 1:height(labels)
    last = labels.n_iter_online(row);
    if labels.status_online(row) == 4
        last = max(0,last-1);
    end
    for column = 1:numel(counts)
        executed = min(counts(column),last); % number of successful executed iterations
        charged(row,column) = executed;
        quality(row,column) = labels.("eps_"+string(executed))(row);
    end
end
end

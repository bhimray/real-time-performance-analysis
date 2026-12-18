function plotInitialization(values, label, symbols)
%PLOTINITIALIZATION Display saved stage vectors without filling missing data.
if nargin < 3
    symbols = strings(0, 1);
end
if isempty(values)
    axis off
    text(0.05, 0.5, label + ": not recorded", "Interpreter", "none");
    return
end
if iscell(values)
    widths = cellfun(@numel, values);
    matrix = nan(max(widths), numel(values));
    for stage = 1:numel(values)
        matrix(1:widths(stage), stage) = values{stage}(:);
    end
else
    matrix = double(values);
end
imagesc(0:size(matrix, 2)-1, 1:size(matrix, 1), matrix);
colorbar
xlabel("");
if isempty(symbols)
    symbols = compose("\\lambda_{%d}", 1:size(matrix, 1));
end
assert(numel(symbols) == size(matrix, 1), "Symbol count differs from plotted rows.");
tickRows = 1:size(matrix, 1);
if numel(tickRows) > 12
    tickRows = unique([1:4:size(matrix, 1), size(matrix, 1)]);
end
yticks(tickRows);
yticklabels("$" + symbols(tickRows) + "$");
set(gca, "TickLabelInterpreter", "latex");
ylabel("Variable");
title(label, "Interpreter", "none");
end

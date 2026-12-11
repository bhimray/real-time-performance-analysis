function plot_residual_history(ax, residuals, status)
%PLOT_RESIDUAL_HISTORY Draw four recorded outer-SQP residual components.
% Rows are SQP iterations, beginning with iteration zero. Columns follow
% the recorded stationarity/equality/inequality/complementarity ordering.
assert(isnumeric(residuals) && size(residuals, 2) == 4, ...
    "Residual history must have four component columns.");

% Reuse the existing failed-QP history policy: omit an unevaluated last row.
if status == 4 && size(residuals, 1) > 1
    residuals = residuals(1:end-1, :);
end
hold(ax, 'on');
grid(ax, 'on');
names = ["Stationarity", "Equality", "Inequality", "Complementarity"];
for component = 1:4
    values = abs(residuals(:, component));
    values(values == 0) = eps;
    values(~isfinite(values)) = NaN;
    semilogy(ax, 0:numel(values)-1, values, '.-', ...
        'DisplayName', names(component));
end
set(ax, 'YScale', 'log');
xlabel(ax, 'SQP iteration (0 = initial iterate)');
ylabel(ax, 'Absolute KKT residual');
legend(ax, 'Location', 'best');
title(ax, {'Recorded outer-SQP residual history', ...
    'Zeros shown at eps; status 4 last row omitted'}, 'FontSize', 10);
end

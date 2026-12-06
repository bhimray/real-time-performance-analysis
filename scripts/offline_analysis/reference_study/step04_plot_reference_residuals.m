% Step 4. Plot the saved reference solve's residuals at each SQP iteration.
studyFolder = fileparts(mfilename('fullpath'));
referenceFile = fullfile(studyFolder, 'reference_robust_200.mat');
assert(isfile(referenceFile), 'Run Step 3 first to create reference.mat.');

saved = load(referenceFile, 'reference');
reference = saved.reference;

% The first statistics column is the iteration number. Iteration 0 is
% the initial guess. The next four columns are the saved KKT residuals.
iterations = reference.Statistics(:, 1);
residuals = abs(reference.Statistics(:, 2:5));
residuals(residuals == 0) = NaN; % A log axis cannot show exact zeros.

figure('Name', 'Reference solve residuals', 'Color', 'w');
ax = axes();
curves = semilogy(ax, iterations, residuals, 'LineWidth', 1.25);
names = {'Stationarity', 'Equality', 'Inequality', 'Complementarity'};
for k = 1:numel(curves)
    curves(k).DisplayName = names{k};
end
hold(ax, 'on');
yline(ax, 1e-8, '--k', 'DisplayName', 'Loose reference limit (10^{-8})');
yline(ax, 1e-10, ':k', 'DisplayName', 'Tight reference limit (10^{-10})');
grid(ax, 'on');
xlabel(ax, 'SQP iteration (0 = initial guess)');
ylabel(ax, 'Absolute residual (log scale)');
title(ax, sprintf('Sample %d | %g SQP iterations | %s', ...
    reference.Record.Index, reference.Iterations, char(reference.ReferenceStatus)));
legend(ax, 'Location', 'best');

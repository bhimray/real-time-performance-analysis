function [fig, report] = plot_rate_fits(rateFile, options)
%PLOT_RATE_FITS Plot saved rate fits;
% Call plot_rate_fits after startup_project and the rate_fits runner.
% Optional first argument: a different saved rate_fits.mat path.
arguments
    rateFile (1,1) string = fullfile(ecu.io.dataRoot(), ...
        "S4","F1","rate_fits","rate_fits.mat")
    options.Title (1,1) string = "Warm-start convergence-rate comparisons"
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
    options.MarkerSize (1,1) double {mustBePositive,mustBeFinite} = 24
end
assert(isfile(rateFile),'ecu:s4:RatePlotMissing', ...
    'Saved rate fits do not exist: %s. Run rate_fits first.',rateFile);

% Load saved per-solve values; marginal summary percentiles cannot form pairs.
artifact = ecu.s4.support.readArtifact(rateFile);
assert(isfield(artifact,'Fits') && istable(artifact.Fits), ...
    'ecu:s4:RatePlotArtifact','Expected artifact.Fits in %s.',rateFile);

% Reuse the modular plotting function and return its per-row inclusion report.
[fig, report] = ecu.s4.plotting.plotRateFits(artifact.Fits, ...
    Title=options.Title,Visible=options.Visible,MarkerSize=options.MarkerSize);
end

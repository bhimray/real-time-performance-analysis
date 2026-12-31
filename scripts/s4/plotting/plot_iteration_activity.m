function [fig, artifact] = plot_iteration_activity(file, options)
%PLOT_ITERATION_ACTIVITY Plot saved full-run activity evidence without recomputing.
arguments
    file (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "processing", "activity_timeline.mat")
    options.Title (1,1) string = "SQP iterations over time and constraint activity changes"
    options.Visible (1,1) string {mustBeMember(options.Visible, ["on", "off"])} = "on"
    options.TimeLimits double = []
    options.IterationLimits double = []
    options.ExportFile (1,1) string = ""
end
artifact = ecu.s4.support.readArtifact(file);
% Compare five warm/cold pairs: X is time [s], Y is SQP count; inset colour bands mark activity changes.
fig = ecu.s4.plotting.plotIterationActivity(artifact, Title=options.Title, ...
    Visible=options.Visible, TimeLimits=options.TimeLimits, IterationLimits=options.IterationLimits);
if strlength(options.ExportFile) > 0
    exportgraphics(fig, options.ExportFile, Resolution=300);
end
end

function [fig, result] = plot_situation_iterations(file, options)
%PLOT_SITUATION_ITERATIONS Plot saved evidence without rereading trials (figure2 from s4).
arguments
    file (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "processing", "situation_iterations_development.mat")
    options.Title (1,1) string = "Required SQP iterations versus vehicle situation"
    options.Visible (1,1) string {mustBeMember(options.Visible, ["on", "off"])} = "on"
    options.IterationLimits double = []
    options.XLimits (1,1) struct = struct()
    options.PanelTitles (1,4) string = ["Longitudinal speed", "Distance to obstacle 1", ...
        "Constraint activity at return", "State prediction error"]
    options.XLabels (1,4) string = ["Longitudinal speed [m/s]", "Normalized obstacle distance, d_1 [-]", ...
        "At-bound or violated constraint rows", "Scaled prediction-error norm [-]"]
    options.YLabel (1,1) string = "Required SQP iterations"
    options.ExportFile (1,1) string = ""
end
result = ecu.s4.support.readArtifact(file);
% X: speed/distance/activity/prediction error; Y: exact l_needed, with warm/cold medians.
fig = ecu.s4.plotting.plotSituationIterations(result, Title=options.Title, ...
    Visible=options.Visible, IterationLimits=options.IterationLimits, XLimits=options.XLimits, ...
    PanelTitles=options.PanelTitles, XLabels=options.XLabels, YLabel=options.YLabel);
if strlength(options.ExportFile) > 0
    exportgraphics(fig, options.ExportFile, Resolution=300);
end
end

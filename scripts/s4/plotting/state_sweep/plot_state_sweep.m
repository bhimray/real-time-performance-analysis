function [figures, report] = plot_state_sweep(resultFile, options)
%PLOT_STATE_SWEEP Display saved 5x5 state-sweep maps and a summary-table figure.
arguments
    resultFile (1,1) string = fullfile(ecu.io.dataRoot(), ...
        "S4","F1","state_sweep","state_sweep.mat")
    options.Visible (1,1) string = "on"
    options.OutputFolder (1,1) string = ""
    options.ExportFormat (1,1) string {mustBeMember(options.ExportFormat,["pdf","png"])} = "pdf"
end
% Load recorded perturbation results; no new optimization solves are executed.
saved = ecu.s4.support.readArtifact(resultFile);
assert(isfield(saved,'Points') && istable(saved.Points), ...
    'ecu:s4:SweepPlotArtifact','Expected the saved state_sweep artifact.Points table.');
% X: speed-error offset; Y: lateral offset; cell color/text: SQP count and sides.
[figures, report] = ecu.s4.plotting.plotStateSweep(saved.Points,Visible=options.Visible);
report.SourceFile = resultFile;
disp(report.Summary);
if strlength(options.OutputFolder) == 0
    return
end
if ~isfolder(options.OutputFolder)
    mkdir(options.OutputFolder);
end
fields = fieldnames(figures);
for index = 1:numel(fields)
    file = fullfile(options.OutputFolder,"state_sweep_"+fields{index}+"."+options.ExportFormat);
    if options.ExportFormat == "pdf"
        exportgraphics(figures.(fields{index}),file,ContentType='vector');
    else
        exportgraphics(figures.(fields{index}),file,Resolution=300);
    end
end
writetable(report.Summary,fullfile(options.OutputFolder,'state_sweep_plot_summary.csv'));
end

function [fig, report] = plot_warm_vs_cold(datasetFile, options)
%PLOT_WARM_VS_COLD Plot exact warm/cold distributions and report all label counts.
arguments
    datasetFile (1,1) string = fullfile(ecu.io.dataRoot(),"S4","F1","dataset","dataset_v1.mat")
    options.Target (1,1) string {mustBeMember(options.Target,["l_needed","l_needed_plus"])} = "l_needed"
    options.Title (1,1) string = "Warm versus cold: required SQP iteration counts"
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
    options.DisplayCounts (1,1) logical = true
    options.OutputFolder (1,1) string = ""
    options.ExportFormat (1,1) string {mustBeMember(options.ExportFormat,["pdf","png"])} = "pdf"
end
% Load the saved development labels; no solver or statistical model is executed.
dataset = ecu.s4.processing.loadDataset(datasetFile);
% X: warm/cold initialization; Y: exact SQP counts, with standard outliers.
[fig, report] = ecu.s4.plotting.plotWarmVsCold(dataset.Labels, ...
    Target=options.Target,Title=options.Title,Visible=options.Visible,DisplayCounts=options.DisplayCounts);
report.SourceFile = datasetFile;
if strlength(options.OutputFolder) == 0
    return
end
if ~isfolder(options.OutputFolder)
    mkdir(options.OutputFolder);
end
name = "warm_vs_cold_"+options.Target;
file = fullfile(options.OutputFolder,name+"."+options.ExportFormat);
if options.ExportFormat == "pdf"
    exportgraphics(fig,file,ContentType='vector');
else
    exportgraphics(fig,file,Resolution=300);
end
writetable(report.Counts,fullfile(options.OutputFolder,name+"_counts.csv"));
writetable(report.PlottedRows,fullfile(options.OutputFolder,name+"_plotted_rows.csv"));
end

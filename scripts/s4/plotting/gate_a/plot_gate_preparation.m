function [figures, report] = plot_gate_preparation(auditFile, options)
%PLOT_GATE_PREPARATION Create figures from saved recording audit tables.
arguments
    auditFile (1,1) string = fullfile(ecu.io.dataRoot(),"S4","F1","gate_a", ...
        "analysis","new_mat_exports","gate_recording_audit.mat")
    options.Visible (1,1) string = "on"
    options.OutputFolder (1,1) string = ""
    options.ExportFormat (1,1) string {mustBeMember(options.ExportFormat,["pdf","png"])} = "pdf"
end
% X: nominal level; Y: load turnaround (microseconds), with measured percentiles.
[figures.Calibration,report.Calibration] = plot_gate_calibration(auditFile,Visible=options.Visible);
% X: problem ID; Y: controller turnaround (ms), comparing w=0/w=100 and overruns.
[figures.DryRun,report.DryRun,report.DryRunDifference] = plot_gate_dry_run(auditFile,Visible=options.Visible);
report.SourceFile = auditFile;
if strlength(options.OutputFolder) == 0
    return
end
if ~isfolder(options.OutputFolder)
    mkdir(options.OutputFolder);
end
fields = fieldnames(figures);
for index = 1:numel(fields)
    file = fullfile(options.OutputFolder,"gate_preparation_"+fields{index}+"."+options.ExportFormat);
    if options.ExportFormat == "pdf"
        exportgraphics(figures.(fields{index}),file,ContentType='vector');
    else
        exportgraphics(figures.(fields{index}),file,Resolution=300);
    end
end
end

function [figures, report] = plot_htf_results(resultFile, options)
%PLOT_HTF_RESULTS Create three presentation figures from saved A16 results.
% Optional export is explicit; default is display only, with no fitting/solves.
arguments
    resultFile (1,1) string = fullfile(ecu.io.dataRoot(), ...
        "S4","F1","state_dependence","htf_analysis.mat")
    options.AccuracyStyle (1,1) string {mustBeMember(options.AccuracyStyle,["bar","box"])} = "box"
    options.ErrorType (1,1) string {mustBeMember(options.ErrorType,["absolute","signed"])} = "signed"
    options.ShowPenaltySelection (1,1) logical = false
    options.Target (1,1) string {mustBeMember(options.Target,["l_needed","l_needed_plus"])} = "l_needed"
    options.HardSubset (1,1) logical = false
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
    options.OutputFolder (1,1) string = ""
    options.ExportFormat (1,1) string {mustBeMember(options.ExportFormat,["pdf","png"])} = "pdf"
    options.ShowIntervals (1,1) logical = true
end
assert(isfile(resultFile),'ecu:s4:HTFPlotMissing', ...
    'Saved results missing: %s. Run htf_analyze first.',resultFile);

% Load the exact saved analysis; do not refit from the dataset or other files.
result = ecu.s4.support.readArtifact(resultFile);
assert(all(isfield(result,{'HT','HF'})), ...
    'ecu:s4:HTFPlotArtifact','Expected HT and HF results in the analysis artifact.');

predictions = table();
if options.AccuracyStyle == "box"
    assert(isfield(result.HT,'Predictions'),'ecu:s4:HTPredictionsMissing', ...
        'Per-solve predictions are missing. Rerun htf_analyze with the updated code.');
    predictions = result.HT.Predictions;
end
% Compare warm/cold accuracy by model (X); Y: MAE for bars or per-solve errors
% for boxes, in SQP iterations (absolute or signed).
[figures.HTAccuracy,accuracyRows] = plot_ht_accuracy(result.HT.Scores, ...
    Target=options.Target,HardSubset=options.HardSubset,Visible=options.Visible, ...
    PlotStyle=options.AccuracyStyle,ErrorType=options.ErrorType,Predictions=predictions);

if options.AccuracyStyle == "box"
    report.HTPredictions = accuracyRows;
    report.HTScores = result.HT.Scores(string(result.HT.Scores.Target) == options.Target & ...
        result.HT.Scores.RestrictToLNeededPlusGE2 == options.HardSubset,:);
else
    report.HTScores = accuracyRows;
end
% Plot warm/cold MAE reductions (X, iterations) for added information (Y),
% with paired 95% bootstrap intervals and practical-effect thresholds.
[figures.HTImprovements,report.HTComparisons] = plot_ht_improvements(result.HT.Comparisons, ...
    Target=options.Target,HardSubset=options.HardSubset,Visible=options.Visible);

% Plot iteration price (X) against extra decision cost and choice mismatch (%)
% (Y), with separate warm/cold panels and saved uncertainty intervals.
[figures.HFDecisions,report.HFScores] = plot_hf_decisions(result.HF.Scores, ...
    ShowIntervals=options.ShowIntervals,Visible=options.Visible);
if options.ShowPenaltySelection
    % Plot ridge penalty (X) against training CV MSE (Y, iterations squared),
    % showing fold/pooled errors and selected penalties for each start/model.
    [figures.HTPenaltySelection,report.HTPenaltyLogs] = plot_ht_penalty_selection( ...
        result.HT.Models,Target=options.Target,HardSubset=options.HardSubset,Visible=options.Visible);
end
report.SourceFile = resultFile;
if strlength(options.OutputFolder) == 0
    return
end

% Export only when requested; target/subset identify distinct H-T figures.
if ~isfolder(options.OutputFolder)
    mkdir(options.OutputFolder);
end
suffix = options.Target+"_hard"+string(double(options.HardSubset));
names = ["ht_accuracy_"+options.AccuracyStyle+"_"+options.ErrorType+"_"+suffix, ...
    "ht_improvements_"+suffix,"hf_decisions"];
if options.ShowPenaltySelection
    names(end+1) = "ht_penalty_selection_"+suffix;
end
fields = fieldnames(figures);
for index = 1:numel(fields)
    file = fullfile(options.OutputFolder,names(index)+"."+options.ExportFormat);
    if options.ExportFormat == "pdf"
        exportgraphics(figures.(fields{index}),file,ContentType='vector');
    else
        exportgraphics(figures.(fields{index}),file,Resolution=300);
    end
end
end

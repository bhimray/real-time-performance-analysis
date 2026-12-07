% Existing static prediction analysis plus a per-snapshot diagnostic CSV.
projectRoot=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot,'src'),'-begin');
recordingFile=fullfile(ecu.io.legacyResults(string(projectRoot)),'SCALEXIO','rec1_012_readable','record_readable.mat');
loaded=load(recordingFile,'record'); record=loaded.record;
outputFolder=fullfile(ecu.io.runDirectory("S3b", "scalexio-prediction-analysis"), "processed");
if ~isfolder(outputFolder), mkdir(outputFolder); end
h=record.horizon;
maxSlack=reshape(max(max(h.ObstacleSlack,[],1),[],2),[],1);
summary=table(h.Time_s,h.EstimatedInputTime_s,h.SolverStatus,h.SolverCost, ...
    h.SolverSuccess,h.TrafficActive,maxSlack, ...
    'VariableNames',{'RecordedTime_s','EstimatedInputTime_s','SolverStatus','SolverCost', ...
    'SolverSuccess','TwoTrafficSlotsActive','MaxObstacleSlack'});
writetable(summary,fullfile(outputFolder,"prediction_summary.csv"));
predictionFigures=ecu.scalexio_analysis.plot_prediction_horizons(record);
for j=1:numel(predictionFigures)
    set(predictionFigures(j),'Position',[60 60 1250 900]);
    set(findall(predictionFigures(j),'Type','axes'),'Color','w','XColor','k','YColor','k');
    set(findall(predictionFigures(j),'Type','text'),'Color','k');
    set(findall(predictionFigures(j),'Type','legend'),'Color','w','TextColor','k');
    exportgraphics(predictionFigures(j),fullfile(outputFolder,"prediction_snapshot_"+j+".png"),'Resolution',160);
end
fprintf('Saved %d snapshot rows; %d successful solves; %d updates with two active traffic slots.\n', ...
    height(summary),nnz(h.SolverSuccess),nnz(h.TrafficActive));
disp(summary(1:min(8,height(summary)),:));

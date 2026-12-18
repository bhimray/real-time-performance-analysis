analysisRoot = fullfile(ecu.io.dataRoot(), "S3b", "analysis");
replaySummary = ecu.s3b.summary.summaryOnlineReplay(analysisRoot);

disp(replaySummary)
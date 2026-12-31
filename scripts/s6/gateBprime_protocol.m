function [result,fig,boxFig] = gateBprime_protocol(options)
% Analyze the three formal Gate B prime recordings after startup_project.
arguments
    options.InputFolder (1,1) string = fullfile(ecu.io.dataRoot(),"GATE_B")
    options.OutputFolder (1,1) string = fullfile(ecu.io.dataRoot(),"S6","gateBprime")
    options.Visible (1,1) string = "on"
end
solves = cell(3,1);
audit = cell(3,1);
summary = cell(3,1);
windows = cell(3,1);
for run = 1:3
    file = fullfile(options.InputFolder,compose("gateBprime_run%02d.mf4",run));
    % Validate the replay and pair every solve with its native task duration.
    [solves{run},audit{run}] = ecu.s6.readSustainedRun(file,run);
    % Compare early and late throughput and estimate per-iteration latency.
    [summary{run},windows{run}] = ecu.s6.summarizeSustained(solves{run});
end
result.Audit = vertcat(audit{:});
result.Solves = vertcat(solves{:});
result.Windows = vertcat(windows{:});
result.Summary = vertcat(summary{:});
result.Temperature = "unavailable";
result.Period_ms = 121;
result.Overall = "Inconclusive";
for reading = unique(result.Summary.Reading)'
    if nnz(result.Summary.Reading==reading)>=2
        result.Overall = reading;
    end
end

disp("Gate B prime | 121 ms period | latency in ms per SQP iteration")
disp(result.Summary(:,1:7))
disp("Early versus late | throughput in iterations per second of task time")
disp(result.Summary(:,[1 8:end]))
disp("Overall: "+result.Overall+". Processor temperature unavailable.")

% Plot elapsed minutes against iterations/s and P99 latency in ms/iteration.
fig = ecu.s6.plotSustained(result.Windows,options.Visible);
% Compare runs by early and late throughput (iterations/s) and latency (ms/iteration).
boxFig = ecu.s6.plotSustainedBoxplot(result,options.Visible);
folder = options.OutputFolder;
if ~isfolder(folder)
    mkdir(folder);
end
for name = ["Summary","Audit","Windows","Solves"]
    writetable(result.(name),fullfile(folder,name+".csv"));
end
save(fullfile(folder,"gateBprime.mat"),"result");
exportgraphics(fig,fullfile(folder,"gateBprime.png"),Resolution=200);
exportgraphics(fig,fullfile(folder,"gateBprime.pdf"),ContentType="vector");
exportgraphics(boxFig,fullfile(folder,"gateBprime_boxplot.png"),Resolution=200);
exportgraphics(boxFig,fullfile(folder,"gateBprime_boxplot.pdf"),ContentType="vector");
% Save a portable report alongside the plot and the per-solve evidence.
writeReport(result,fullfile(folder,"gateBprime_SCALEXIO_report.md"));
disp("Saved S6 results in "+folder)
end

function writeReport(result,file)
fid = fopen(file,"w");
assert(fid>=0,"Could not create %s",file);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,"# SCALEXIO sustained solver execution\n\n");
fprintf(fid,"Three 25-minute replays at 121 ms, with ten SQP iterations per solve. ");
fprintf(fid,"Each run excludes 496 idle and 496 warm-up samples. ");
fprintf(fid,"The next native task sample supplies turnaround. See Audit.csv for clock and counter checks.\n\n");
fprintf(fid,"| Run | Solves | Missed deadlines | Overruns | Median | P95 | P99 |\n");
fprintf(fid,"|---|---|---|---|---|---|---|\n");
s = result.Summary;
for i = 1:height(s)
    fprintf(fid,"| %d | %d | %d | %d | %.4f | %.4f | %.4f |\n", ...
        s.Run(i),s.Solves(i),result.Audit.DeadlineMisses(i),s.Overruns(i),s.Median_ms(i),s.P95_ms(i),s.P99_ms(i));
end
fprintf(fid,"\nLatency is task turnaround in ms divided by executed iterations. ");
fprintf(fid,"Throughput divides total iterations by total task seconds in each 10 s window. ");
fprintf(fid,"Compare median window throughput and pooled per-solve P99 over [1,3) and [20,25) elapsed model minutes.\n\n");
fprintf(fid,"| Run | Early iter/s | Late iter/s | Late/early | Early P99 | Late P99 | Absolute change (%%) | Reading |\n");
fprintf(fid,"|---|---|---|---|---|---|---|---|\n");
for i = 1:height(s)
    fprintf(fid,"| %d | %.4f | %.4f | %.6f | %.4f | %.4f | %.4f | %s |\n", ...
        s.Run(i),s.EarlyIterPerSec(i),s.LateIterPerSec(i),s.Ratio(i), ...
        s.EarlyP99_ms(i),s.LateP99_ms(i),s.AbsP99Change_pct(i),s.Reading(i));
end
fprintf(fid,"\n**Overall (two of three required)** %s. Processor temperature unavailable. ",result.Overall);
fprintf(fid,"Only early and late performance can be compared.\n\n![Sustained execution](gateBprime.png)\n\n![Early and late distributions](gateBprime_boxplot.png)\n");
end



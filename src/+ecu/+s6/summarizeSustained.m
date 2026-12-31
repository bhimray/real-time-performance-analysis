function [summary,windows] = summarizeSustained(s)
% S6 uses summed task time, excluding the idle time between activations.
bin = floor(s.Model_s/10)+1;
assert(isequal(unique(bin),(1:150)'),"Expected 150 complete time windows.");
start = (0:149)'*10;
count = accumarray(bin,1);
throughput = accumarray(bin,s.Iterations)./accumarray(bin,s.Turnaround_ms/1000);
latency = splitapply(@(x) prctile(x,[50 95 99]),s.Latency_ms,bin);
windows = table(repmat(s.Run(1),150,1),start,count,throughput, ...
    latency(:,1),latency(:,2),latency(:,3),VariableNames=["Run","Start_s", ...
    "Solves","IterationsPerSecond","Median_ms","P95_ms","P99_ms"]);

% Use elapsed minutes [1,3) and [20,25). Pool individual solves for tail latency.
early = start>=60 & start<180;
late = start>=1200 & start<1500;
first = median(throughput(early));
last = median(throughput(late));
ratio = last/first;
p99Early = prctile(s.Latency_ms(early(bin)),99);
p99Late = prctile(s.Latency_ms(late(bin)),99);
change = 100*abs(p99Late/p99Early-1);
q = prctile(s.Latency_ms,[50 95 99]);

reading = "Inconclusive";
if ratio<=0.90
    reading = "Notify PI immediately";
    warning("S6:ThroughputDrop","Run %d ratio %.5f. Notify PI immediately.",s.Run(1),ratio);
elseif ratio>=0.97
    reading = "Stable throughput";
    if change>=5
        reading = "Stable throughput, P99 changed >=5%";
    end
end
summary = table(s.Run(1),height(s),sum(s.Iterations),sum(s.Overruns), ...
    q(1),q(2),q(3),first,last,ratio,p99Early,p99Late,change,reading, ...
    VariableNames=["Run","Solves","Iterations","Overruns","Median_ms","P95_ms", ...
    "P99_ms","EarlyIterPerSec","LateIterPerSec","Ratio","EarlyP99_ms", ...
    "LateP99_ms","AbsP99Change_pct","Reading"]);
end

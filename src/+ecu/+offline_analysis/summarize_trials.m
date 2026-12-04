function summary = summarize_trials(results)
%SUMMARIZE_TRIALS Numeric columns keep failures as NaN, with separate messages.
trials=results.Trials; count=numel(trials);
SampleIndex=zeros(count,1); Time_s=NaN(count,1); Cap=zeros(count,1);
Start=strings(count,1); Status=NaN(count,1); Iterations=Status;
SolveTime_ms=Status; QpTime_ms=Status; HostCallTime_ms=Status; Cost=Status;
XMaxAbsDifference=Status; UMaxAbsDifference=Status; Error=strings(count,1);
for k=1:count
    t=trials(k); SampleIndex(k)=t.SampleIndex; Cap(k)=t.Cap; Start(k)=t.Start;
    r=results.Records(find([results.Records.Index]==t.SampleIndex,1));
    Time_s(k)=r.Time_s; Error(k)=t.Error;
    if strlength(t.Error)>0, continue; end
    o=t.Output;
    Status(k)=o.Status; Iterations(k)=o.Iterations; Cost(k)=o.Cost;
    SolveTime_ms(k)=1000*o.Time_s; QpTime_ms(k)=1000*o.QpTime_s;
    HostCallTime_ms(k)=1000*o.CallTime_s;
    XMaxAbsDifference(k)=t.Comparison.XMaxAbsDifference;
    UMaxAbsDifference(k)=t.Comparison.UMaxAbsDifference;
end
summary=table(SampleIndex,Time_s,Cap,Start,Status,Iterations,SolveTime_ms, ...
    QpTime_ms,HostCallTime_ms,Cost,XMaxAbsDifference,UMaxAbsDifference,Error);
end

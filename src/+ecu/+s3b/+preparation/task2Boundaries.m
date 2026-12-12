function [boundaries, counter] = task2Boundaries(raw, intervals, device)
    %TASK2BOUNDARIES Describe recorded Task 2 observations around each maneuver.
    q=ecu.s3b.preparation.readChannel(raw,"/Periodic Task 2", ...
        Name="Task Call Counter",Device=device);
    advance=[NaN;diff(q.Values)];
    counter=timetable(seconds(q.Time_s),q.RawValues,q.SourceRows,advance, ...
        'VariableNames',{'TaskCallCounter','SourceRow','RecordedCounterAdvance'});
    counter.Properties.DimensionNames{1}='Time';
    n=height(intervals); before=NaN(n,1); first=before; last=before;
    beforeTime=before; firstTime=before; lastTime=before; beforeCount=before; firstCount=before;
    for k=1:n
        a=find(q.Time_s<intervals.RunningStart_s(k),1,'last');
        b=find(q.Time_s>=intervals.RunningStart_s(k) & q.Time_s<=intervals.StoppingEnd_s(k),1);
        c=find(q.Time_s>=intervals.RunningStart_s(k) & q.Time_s<=intervals.StoppingEnd_s(k),1,'last');
        if ~isempty(a)
            before(k)=a; beforeTime(k)=q.Time_s(a); beforeCount(k)=q.Values(a);
        end
        if ~isempty(b)
            first(k)=b; firstTime(k)=q.Time_s(b); firstCount(k)=q.Values(b);
            last(k)=c; lastTime(k)=q.Time_s(c);
        end
    end
    boundaries=table(intervals.ManeuverIndex,before,first,last,beforeTime,firstTime,lastTime, ...
        beforeCount,firstCount,firstTime-intervals.RunningStart_s,firstCount-beforeCount, ...
        'VariableNames',{'ManeuverIndex','BeforeSourceRow','FirstSourceRow','LastSourceRow', ...
        'BeforeTime_s','FirstTime_s','LastTime_s','BeforeCounter','FirstCounter', ...
        'FirstObservationDelay_s','CounterAdvanceAcrossStart'});
end

function view = sliceNativeRecord(record, bounds, origin)
    %SLICENATIVERECORD Filter native tables and rebuild decoded views consistently.
    view=record;
    sourceRows=struct(); relativeTime=struct();
    for k=1:height(record.timeBases)
        tag=string(record.timeBases.Timetable(k));
        tt=record.signals.(tag);
        time=seconds(tt.Properties.RowTimes);
        keep=time>=bounds(1) & time<=bounds(2);
        sourceRows.(tag)=find(keep);
        relativeTime.(tag)=time(keep)-origin;
        view.signals.(tag)=tt(keep,:);
        view.metadata.TimeBases(k).Data=record.metadata.TimeBases(k).Data(keep);
        view.timeBases.SampleCount(k)=nnz(keep);
        view.timeBases{k,{'FirstTime_s','LastTime_s','MinStep_s','MedianStep_s','MaxStep_s'}}=NaN;
        if any(keep)
            selected=time(keep); delta=diff(selected);
            view.timeBases.FirstTime_s(k)=selected(1);
            view.timeBases.LastTime_s(k)=selected(end);
            if ~isempty(delta)
                view.timeBases.MinStep_s(k)=min(delta);
                view.timeBases.MedianStep_s(k)=median(delta);
                view.timeBases.MaxStep_s(k)=max(delta);
            end
        end
    end
    fields=fieldnames(record);
    for k=1:numel(fields)
        value=record.(fields{k});
        if istimetable(value) && height(value)>0
            time=seconds(value.Properties.RowTimes);
            view.(fields{k})=value(time>=bounds(1) & time<=bounds(2),:);
        end
    end
    for row=1:height(view.channelDictionary)
        d=view.channelDictionary(row,:);
        v=view.signals.(string(d.Timetable)).(string(d.SignalName));
        view.channelDictionary.SampleCount(row)=numel(v);
        view.channelDictionary.NonfiniteCount(row)=nnz(~isfinite(double(v)));
    end
    view=ecu.scalexio_analysis.decode_recorded_arrays(view,record.metadata.PredictionStep_s);
    view.outputFile="";
    view.selection=struct('NativeBounds_s',bounds,'Origin_s',origin, ...
        'SourceRows',sourceRows,'RelativeTime_s',relativeTime, ...
        'Note',"In-memory selection only. OriginalShape and preparation boundaries describe the full source record.");
end

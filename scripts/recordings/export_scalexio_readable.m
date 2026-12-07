function record = export_scalexio_readable(inputFile, outputFolder, options)
% Preserve native clocks; export readable MAT, one CSV per clock, and RTOS views.
% Requires the source project's scripts/recordings/convert_scalexio_recording.m.
% Overwrite=true refreshes the named exports in an existing folder.
arguments
    inputFile (1,1) string
    outputFolder (1,1) string
    options.Overwrite (1,1) logical = false
end
assert(~isfile(outputFolder) && (options.Overwrite || ~isfolder(outputFolder)), ...
    'Choose a new output folder or enable Overwrite.');
projectRoot=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot,'scripts'),'-begin');
if ~isfolder(outputFolder), mkdir(outputFolder); end
record=convert_scalexio_recording(inputFile,fullfile(outputFolder,'record_readable.mat'), ...
    Overwrite=options.Overwrite);
d=record.channelDictionary;
record.rtos=struct();
isRtos=contains(d.OriginalPath,'Simulation and RTOS/');
summary=table();
for tag=reshape(unique(d.Timetable(isRtos)),1,[])
    rows=find(isRtos & d.Timetable==tag);
    tt=record.signals.(tag)(:,cellstr(d.SignalName(rows)));
    labels=strings(numel(rows),1);
    for j=1:numel(rows)
        i=rows(j);
        task=regexp(char(d.OriginalPath(i)),'Periodic Task (\d+)','tokens','once');
        prefix=d.Device(i)+"_";
        if ~isempty(task), prefix=prefix+"task"+string(task{1})+"_"; end
        labels(j)=prefix+d.OriginalName(i);
        if contains(d.OriginalPath(i),'/nmpc_controller_new')
            labels(j)=prefix+"nmpc_runnable_"+d.OriginalName(i);
        end
    end
    labels=string(matlab.lang.makeUniqueStrings(matlab.lang.makeValidName(cellstr(labels))));
    tt.Properties.VariableNames=cellstr(labels);
    record.rtos.(tag)=tt;
    for j=1:width(tt)
        v=double(tt{:,j}); finite=v(isfinite(v));
        if isempty(finite), stats=NaN(1,5);
        else, stats=[min(finite),median(finite),prctile(finite,95),prctile(finite,99),max(finite)]; end
        row=table(tag,labels(j),d.Unit(rows(j)),v(1),v(end),stats(1),stats(2),stats(3),stats(4),stats(5), ...
            'VariableNames',{'Clock','Signal','Unit','First','Last','Min','Median','P95','P99','Max'});
        summary=[summary;row]; %#ok<AGROW>
    end
    export_clock(tt,fullfile(outputFolder,'rtos_'+tag+'.csv'));
end
record.rtosSummary=summary;
record.exportNote="Native clocks preserved. Counter differences are observed interval changes, not proof of missed executions. RTOS time fields with empty source units need platform-unit confirmation. Prediction grid spacing is not a verified RTOS task period.";
for tag=reshape(string(fieldnames(record.signals)),1,[])
    export_clock(record.signals.(tag),fullfile(outputFolder,'signals_'+tag+'.csv'));
end
writetable(d,fullfile(outputFolder,'channel_dictionary.csv'));
writetable(record.timeBases,fullfile(outputFolder,'time_bases.csv'));
writetable(summary,fullfile(outputFolder,'rtos_summary.csv'));
save(fullfile(outputFolder,'record_readable.mat'),'record','-v7.3');
fprintf('Exported native-clock MAT and CSV data to %s\n',outputFolder);
end

function export_clock(tt,path)
data=timetable2table(tt);
data.(data.Properties.VariableNames{1})=seconds(tt.Time);
data.Properties.VariableNames{1}='recorded_time_s';
writetable(data,path);
end

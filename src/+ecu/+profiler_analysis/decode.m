function profile=decode(inputFile,outputFolder,options)
%DECODE Lossless structural extraction of this observed 44-byte profiler format.
% Field semantics/time scale remain provisional until checked in native Profiler.
arguments
    inputFile (1,1) string
    outputFolder (1,1) string
    options.TickSeconds (1,1) double {mustBePositive,mustBeFinite}=1e-9
    options.ExportAllEventsCSV (1,1) logical=false
    options.Overwrite (1,1) logical=false
end
assert(isfile(inputFile),'Input file does not exist.');
assert(~isfile(outputFolder) && (options.Overwrite || ~isfolder(outputFolder)), ...
    'Choose a new output folder or enable Overwrite.');
info=dir(inputFile);
assert(info.bytes>0 && mod(info.bytes,44)==0,'Unsupported format: size must be a multiple of 44.');
fid=fopen(inputFile,'rb'); assert(fid>=0,'Cannot open input.');
cleanup=onCleanup(@() fclose(fid));
bytes=fread(fid,[44 Inf],'*uint8');
assert(numel(bytes)==info.bytes,'Incomplete file read.');
% Observed byte layout, little endian. Unknown fields retain neutral names.
startTick=field(1,8,'uint64'); endTick=field(9,8,'uint64');
payload=field(17,8,'uint64'); sequence=field(25,4,'uint32');
headerWord=field(29,4,'uint32'); streamID=field(33,4,'uint32');
sourceID=field(37,2,'uint16'); userID=field(39,2,'uint16');
cpuID=field(41,2,'uint16'); eventCode=field(43,2,'uint16');
assert(all(endTick>=startTick),'Unsupported layout: end ticks precede start ticks.');
startTime_s=double(startTick)*options.TickSeconds;
endTime_s=double(endTick)*options.TickSeconds;
events=table(uint64((1:numel(startTick)).'),startTick,endTick,startTime_s,endTime_s, ...
    payload,sequence,headerWord,streamID,sourceID,userID,cpuID,eventCode, ...
    'VariableNames',{'RecordIndex','StartTick','EndTick','StartTime_s','EndTime_s', ...
    'Payload','Sequence','HeaderWord','StreamID','SourceID','UserID','CpuID','EventCode'});
clear bytes;
profile=struct();
profile.metadata=struct('SourceFile',inputFile,'SourceBytes',info.bytes, ...
    'RecordBytes',44,'TickSeconds',options.TickSeconds, ...
    'FormatStatus',"Observed layout; native Profiler validation pending", ...
    'TimeScaleStatus',"Configured scale; default inferred from MAT durations and periodic events", ...
    'IdentityStatus',"Stream/source/CPU field meanings and task names need native validation", ...
    'TimeOriginNote',"Original tick origin preserved; no MAT offset applied", ...
    'CreatedUTC',string(datetime('now','TimeZone','UTC')));
profile.events=events;
profile.eventDictionary=table(uint16([10;11;20;21;22;23;100;106;203]), ...
    ["ISR start candidate";"ISR end candidate";"Activation candidate"; ...
    "Task start candidate";"Task end candidate";"Overrun candidate"; ...
    "User event candidate";"Unknown event 106";"Unknown event 203"], ...
    ["Legacy installed header";"Legacy installed header";"Observed periodic pattern; legacy header differs"; ...
    "Legacy header plus exact end-tick matching";"Legacy header plus exact end-tick matching"; ...
    "Legacy header plus MAT overrun count agreement";"Legacy installed header";"Unresolved";"Unresolved"], ...
    false(9,1),'VariableNames',{'EventCode','ProvisionalMeaning','Evidence','NativeValidated'});
unknown=setdiff(unique(eventCode),profile.eventDictionary.EventCode);
for code=reshape(unknown,1,[])
    profile.eventDictionary=[profile.eventDictionary; ...
        table(code,"Unknown event "+code,"Unresolved",false, ...
        'VariableNames',profile.eventDictionary.Properties.VariableNames)];
end
[profile.executions,profile.unmatchedEnds,profile.streamSummary]= ...
    ecu.profiler_analysis.reconstruct_executions(events,options.TickSeconds);
profile.overrunEvents=events(eventCode==23,:);
profile.quality=table(height(events),nnz(diff(double(sequence))~=1), ...
    nnz(diff(startTime_s)<0),height(profile.executions), ...
    nnz(profile.executions.PairingStatus=="Exact endpoint match"),height(profile.unmatchedEnds), ...
    'VariableNames',{'RecordCount','SequenceDiscontinuities','FileOrderTimeReversals', ...
    'CandidateStartCount','ExactEndpointPairs','UnmatchedEndCount'});
profile.qualityNote="Sequence continuity does not prove target capture completeness. File-order time reversals may reflect buffered streams. Durations are elapsed spans, not established CPU execution time or WCET.";
if ~isfolder(outputFolder), mkdir(outputFolder); end
save(fullfile(outputFolder,'profiler_readable.mat'),'profile','-v7.3');
writetable(profile.executions,fullfile(outputFolder,'task_executions.csv'));
writetable(profile.unmatchedEnds,fullfile(outputFolder,'unmatched_end_events.csv'));
writetable(profile.overrunEvents,fullfile(outputFolder,'overrun_events.csv'));
writetable(profile.eventDictionary,fullfile(outputFolder,'event_dictionary.csv'));
writetable(profile.streamSummary,fullfile(outputFolder,'stream_summary.csv'));
writetable(profile.quality,fullfile(outputFolder,'decoding_summary.csv'));
if options.ExportAllEventsCSV, writetable(events,fullfile(outputFolder,'all_events.csv')); end
fidNote=fopen(fullfile(outputFolder,'VALIDATION_STATUS.txt'),'w');
assert(fidNote>=0,'Cannot write validation note.');
noteCleanup=onCleanup(@() fclose(fidNote));
fprintf(fidNote,'%s\n%s\n%s\n%s\n%s\n',profile.metadata.FormatStatus, ...
    profile.metadata.TimeScaleStatus,profile.metadata.IdentityStatus, ...
    profile.metadata.TimeOriginNote,profile.qualityNote);
fprintf('Saved profiler extraction: %s\n',outputFolder); disp(profile.quality);

    function v=field(first,width,type)
        raw=bytes(first:first+width-1,:); v=typecast(raw(:),type);
        [~,~,endian]=computer;
        if endian=='B', v=swapbytes(v); end
        v=v(:);
    end
end

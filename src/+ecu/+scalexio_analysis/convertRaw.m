function record = convertRaw(source, options)
%CONVERTRAW Convert one already loaded ControlDesk recording without saving.
% This is the shared original converter implementation, including round-trip checks.
arguments
    source (1,1) struct
    options.SourceFile (1,1) string = ""
    options.SourceVariable (1,1) string = ""
    options.PredictionStep_s (1,1) double {mustBePositive,mustBeFinite} = 0.05
end

assert(all(isfield(source,{'X','Y','Info','Description'})), ...
    'ecu:RecordingSchema','Expected the complete ControlDesk source structure.');

inputFile = options.SourceFile;
outputFile = "";
sourceName = options.SourceVariable;

assert(~isempty(source.X) && ~isempty(source.Y),'ecu:RecordingEmpty','The recording has no clock or channel data.');
clockCount = numel(source.X);
channelCount = numel(source.Y);
times = cell(clockCount,1);
clockStats = NaN(clockCount,6);
for k = 1:clockCount
    t = source.X(k).Data;
    assert(isnumeric(t) && isreal(t) && isvector(t) && all(isfinite(t(:))), ...
        'ecu:RecordingClock','X(%d) needs finite numeric timestamps.',k);
    unit = lower(strtrim(string(source.X(k).Unit)));
    assert(ismember(unit,["","s","sec","seconds","second"]), ...
        'ecu:RecordingClockUnit','X(%d) uses unsupported time units: %s.',k,unit);
    times{k} = double(t(:));
    dt = diff(times{k});
    assert(all(dt>0),'ecu:RecordingClockOrder', ...
        'X(%d) has repeated or backward timestamps. Inspect it before conversion.',k);
    clockStats(k,1:3) = [numel(t),t(1),t(end)];
    if ~isempty(dt), clockStats(k,4:6) = [min(dt),median(dt),max(dt)]; end
end
clockIndex = double(reshape([source.Y.XIndex],[],1));
assert(numel(clockIndex)==channelCount && all(isfinite(clockIndex)) && ...
    all(clockIndex==fix(clockIndex) & clockIndex>=1 & clockIndex<=clockCount), ...
    'ecu:RecordingClockIndex','A channel refers to an invalid XIndex.');

%% 2. Assign semantic names; retain every original channel and alias
names = strings(channelCount,1); groups = names; units = names;
rawNames = names; rawPaths = names; rawUnits = names;
sampleCount = zeros(channelCount,1); nonfinite = sampleCount;
sourceShape = strings(channelCount,1);
for k = 1:channelCount
    y = source.Y(k);
    rawNames(k) = string(y.Name); rawPaths(k) = string(y.Path); rawUnits(k) = string(y.Unit);
    [names(k),groups(k),units(k)] = ecu.scalexio_analysis.describe_channel(rawNames(k),rawPaths(k));
    v = y.Data;
    assert((isnumeric(v)||islogical(v)) && isreal(v) && isvector(v) && ...
        numel(v)==numel(times{clockIndex(k)}),'ecu:RecordingChannel', ...
        'Y(%d), %s at %s, must have one real value per native timestamp.',k,rawNames(k),rawPaths(k));
    sampleCount(k)=numel(v); nonfinite(k)=nnz(~isfinite(v)); sourceShape(k)=string(mat2str(size(v)));
end
names = string(matlab.lang.makeUniqueStrings( ...
    matlab.lang.makeValidName(cellstr(names)),{'Time'},namelengthmax));
unitSource = repmat("Project signal definition",channelCount,1);
unitSource(units=="")="Unknown";
units(rawUnits~="")=rawUnits(rawUnits~="");
unitSource(rawUnits~="")="Recorded Unit field";

%% 3. Build one timetable PER CLOCK, never a sparse union of all clocks
tags = strings(clockCount,1);
for k=1:clockCount
    p=rawPaths(clockIndex==k);
    if any(contains(p,"/controller_subsys") | contains(p,"/telemetry_unwrapped/"))
        tags(k)="controller";
    elseif ~isempty(p) && all(p=="Tunable Parameters")
        tags(k)="parameters";
    elseif any(contains(p,"/DISP_Plant/"))
        tags(k)="plant";
    else
        tags(k)="raster_" + compose('%02d',k);
    end
end
tags=string(matlab.lang.makeUniqueStrings(cellstr(tags)));
record=struct('schema_version',1,'sourceFile',inputFile,'outputFile',outputFile);
record.signals=struct();
for k=1:clockCount
    indices=find(clockIndex==k);
    columns=arrayfun(@(i) source.Y(i).Data(:),indices,'UniformOutput',false);
    tt=timetable(seconds(times{k}),columns{:},'VariableNames',cellstr(names(indices)));
    tt.Properties.DimensionNames{1}='Time';
    tt.Properties.VariableUnits=cellstr(units(indices).');
    tt.Properties.VariableDescriptions=cellstr((rawPaths(indices)+" :: "+rawNames(indices)).');
    record.signals.(tags(k))=tt;
end
record.channelDictionary=table((1:channelCount).',tags(clockIndex),names,groups,rawNames,rawPaths, ...
    rawUnits,units,unitSource,clockIndex,sampleCount,sourceShape,nonfinite, ...
    reshape(string({source.Y.Raster}),[],1),reshape(string({source.Y.Device}),[],1), ...
    double(reshape([source.Y.DownSampling],[],1)),reshape(string({source.Y.Description}),[],1), ...
    'VariableNames',{'YIndex','Timetable','SignalName','Group','OriginalName','OriginalPath', ...
    'RecordedUnit','Unit','UnitSource','XIndex','SampleCount','OriginalShape','NonfiniteCount', ...
    'Raster','Device','DownSampling','Description'});
record.timeBases=array2table(clockStats,'VariableNames', ...
    {'SampleCount','FirstTime_s','LastTime_s','MinStep_s','MedianStep_s','MaxStep_s'});
record.timeBases=addvars(record.timeBases,(1:clockCount).',tags, ...
    reshape(string({source.X.Raster}),[],1),'Before',1,'NewVariableNames',{'XIndex','Timetable','Raster'});

%% 4. Preserve source metadata and verify an exact round trip
record.metadata=rmfield(source,{'X','Y'});
record.metadata.TimeBases=source.X;
record.metadata.Channels=rmfield(source.Y,'Data');
record.metadata.SourceVariable=string(sourceName);
record.metadata.ConvertedUTC=string(datetime('now','TimeZone','UTC','Format','yyyy-MM-dd HH:mm:ss'));
record.metadata.PredictionStep_s=options.PredictionStep_s;
record.metadata.TimeNote="Empty clock Unit fields are interpreted as seconds; clocks retain their original offsets.";
record.metadata.TimestampNote="Controller inputs and outputs can describe different physical instants despite sharing a recorder timestamp.";
for k=1:channelCount
    tt=record.signals.(tags(clockIndex(k)));
    assert(isequal(tt.Time,seconds(times{clockIndex(k)})) && ...
        isequaln(tt.(names(k)),source.Y(k).Data(:)), ...
        'ecu:RecordingVerification','Exact sample/time verification failed for Y(%d).',k);
end
record.states=ecu.scalexio_analysis.groupView(record,"Measured state");
record.commands=ecu.scalexio_analysis.groupView(record,["Controller wrench request","Actuator command"]);
record.solver=ecu.scalexio_analysis.groupView(record,["Solver diagnostics","KKT residuals"]);
record=ecu.scalexio_analysis.decode_recorded_arrays(record,options.PredictionStep_s);

%% 5. Write a new file only after all checks succeeded
record.verification=struct('AllOriginalSamplesVerified',true,'ChannelCount',channelCount, ...
    'ClockCount',clockCount,'NonfiniteValueCount',sum(nonfinite), ...
    'UnknownChannelCount',nnz(groups=="Other recorded channels"));
end

function snapshot = read_initialization_snapshots(record)
%READ_INITIALIZATION_SNAPSHOTS Decode read-only telemetry in the five-state OCP.
% No time shift or substitution of returned multipliers for incoming values.
d=record.channelDictionary;
names=["pi_before_solve","lam_before_solve","sl_before_solve","su_before_solve","pi_after_solve","lam_after_solve"];
widths=[200 1050 200 200 200 1050];
snapshot=struct('Available',false,'Time_s',[]);
logicalField=strings(height(d),1); element=NaN(height(d),1); source=strings(height(d),1);
for row=1:height(d)
    [logicalField(row),element(row),source(row)]=ecu.scalexio_analysis.initialization_channel( ...
        d.OriginalName(row),d.OriginalPath(row));
end
present=ismember(names,logicalField);
if ~any(present), return; end % Older recordings remain supported.
% Out22 was added after the original five snapshots and is optional.
assert(all(present(1:5)),'Record all five initialization telemetry vectors; one or more are missing.');
for k=find(present)
    selection=find(logicalField==names(k));
    % Prefer the established named copy if both it and direct ports were logged.
    named=selection(source(selection)=="named telemetry");
    if ~isempty(named), selection=named; end
    requested=(0:widths(k)-1).';
    [found,pos]=ismember(requested,element(selection));
    assert(all(found) && numel(selection)==widths(k),'Incomplete/ambiguous %s array.',names(k));
    indices=selection(pos); clocks=unique(d.XIndex(indices));
    tables=unique(string(d.Timetable(indices)));
    assert(isscalar(clocks) && isscalar(tables),'Snapshot spans clocks.');
    time=double(record.metadata.TimeBases(clocks).Data(:));
    if k==1, snapshot.Time_s=time; else, assert(isequal(time,snapshot.Time_s),'Snapshot timestamps differ.'); end
    tt=record.signals.(tables);
    snapshot.(names(k))=tt{:,cellstr(d.SignalName(indices))}.';
end
snapshot.Available=true;
snapshot.PiBefore=reshape(snapshot.pi_before_solve,5,40,[]);
snapshot.PiAfter=reshape(snapshot.pi_after_solve,5,40,[]);
snapshot.SlBefore=reshape(snapshot.sl_before_solve,5,40,[]);
snapshot.SuBefore=reshape(snapshot.su_before_solve,5,40,[]);
snapshot.LamStageWidths=[36 repmat(26,1,39) 0];
snapshot.Note="Incoming arrays captured after initialization and before solve; Returned pi and optional returned lam are separate outputs. All are unshifted stage-major arrays.";
end

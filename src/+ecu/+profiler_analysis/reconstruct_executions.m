function [executions,unmatchedEnds,summary]=reconstruct_executions(events,tickSeconds)
% Match only exact endpoints within a stream/source/CPU; no guessed pairing.
starts=events(events.EventCode==21,:); ends=events(events.EventCode==22,:);
executions=starts(:,{'RecordIndex','StreamID','SourceID','CpuID','StartTick','EndTick','StartTime_s','EndTime_s'});
executions.Properties.VariableNames{1}='StartRecordIndex';
executions.EndRecordIndex=zeros(height(starts),1,'uint64');
executions.Elapsed_s=double(starts.EndTick-starts.StartTick)*tickSeconds;
executions.PairingStatus=repmat("No exact endpoint match",height(starts),1);
used=false(height(ends),1);
keys=unique([starts(:,{'StreamID','SourceID','CpuID'});ends(:,{'StreamID','SourceID','CpuID'})]);
summary=table();
for k=1:height(keys)
    a=starts.StreamID==keys.StreamID(k)&starts.SourceID==keys.SourceID(k)&starts.CpuID==keys.CpuID(k);
    b=ends.StreamID==keys.StreamID(k)&ends.SourceID==keys.SourceID(k)&ends.CpuID==keys.CpuID(k);
    ai=find(a); bi=find(b);
    [found,pos]=ismember(starts.EndTick(ai),ends.StartTick(bi));
    % Reject duplicate endpoints on either side rather than assigning arbitrarily.
    [~,~,g]=unique(starts.EndTick(ai)); counts=accumarray(g,1);
    duplicateStart=counts(g)>1;
    [~,~,h]=unique(ends.StartTick(bi)); endCounts=accumarray(h,1);
    duplicateEnd=false(size(found));
    duplicateEnd(found)=endCounts(h(pos(found)))>1;
    ambiguous=duplicateStart|duplicateEnd;
    executions.PairingStatus(ai(ambiguous))="Ambiguous endpoint";
    good=found&~ambiguous;
    executions.PairingStatus(ai(good))="Exact endpoint match";
    executions.EndRecordIndex(ai(good))=ends.RecordIndex(bi(pos(good)));
    used(bi(pos(good)))=true;
    % Unpaired records retain raw span endpoints, but no accepted duration.
    executions.Elapsed_s(ai(~good))=NaN;
    v=executions.Elapsed_s(ai(good));
    stats=NaN(1,5);
    if ~isempty(v), stats=[median(v),prctile(v,95),prctile(v,99),max(v),min(v)]; end
    row=[keys(k,:),table(nnz(a),nnz(b),nnz(good),nnz(b)-nnz(good), ...
        stats(1),stats(2),stats(3),stats(4),stats(5), ...
        'VariableNames',{'StartCount','EndCount','ExactPairs','UnmatchedEnds', ...
        'MedianElapsed_s','P95Elapsed_s','P99Elapsed_s','ObservedMaxElapsed_s','MinElapsed_s'})];
    summary=[summary;row]; %#ok<AGROW>
end
unmatchedEnds=ends(~used,:);
end

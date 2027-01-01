function progress = runBatch(options, handles)
%RUNBATCH Resume frozen records serially and retain per-record failures.
selection = ecu.s5.readSelection(options);
rows = selection.Records;
progress = rows(:,["RecordID","Family"]);
progress.Status = repmat("pending",height(rows),1);
progress.Error = strings(height(rows),1);
started = 0;
verified = strings(0,1);
sourceName = "";
for i = 1:height(rows)
    row = rows(i,:);
    file = fullfile(options.Root,"records","F"+row.Family,row.RecordID+".mat");
    record = [];
    try
        source = fullfile(options.Root,"training",row.Trajectory+".mat");
        if ~ismember(row.Hash,verified)
            assert(string(ecu.io.fileSha256(source)) == row.Hash,'Training file changed.');
            verified(end+1) = row.Hash; %#ok<AGROW>
        end
        if isfile(file)
            saved = load(file,'artifact');
            record = saved.artifact;
            assert(isequaln(record.Identity,row),'Stale record checkpoint.');
            progress.Status(i) = record.ExecutionStatus;
        end
        if ismember(progress.Status(i),["pending","partial"]) && started < options.MaximumRecords
            started = started + 1;
            fprintf('[S5 %d/%d] %s\n',i,height(rows),row.RecordID);
            if sourceName ~= source
                training = load(source,'artifact');
                sourceName = source;
            end
            record = ecu.s5.experiment(row,training.artifact,handles,file,record);
            ecu.s5.checkpoint(file,record);
            progress.Status(i) = record.ExecutionStatus;
        end
    catch err
        progress.Status(i) = "failed";
        progress.Error(i) = string(getReport(err,'basic','hyperlinks','off'));
        fprintf(2,'%s\n',progress.Error(i));
    end
    ecu.s5.writeTable(progress,options.Root,"tables","progress");
end
end

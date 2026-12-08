function manifest = preflightRecordings(files, options)
    %PREFLIGHTRECORDINGS Detect missing stopping intervals before any batch output.
    arguments
        files
        options.RunningState (1,1) double = 3
        options.StoppingState (1,1) double = 4
        options.Reader = @ecu.s3b.preparation.readRecording
    end
    manifest=repmat(struct('Recording',"",'SourceFile',"",'StartLabel',"unknown", ...
        'Status',"pending",'OutputFile',"",'Error',""),numel(files),1);
    for k=1:numel(files)
        ecu.s3b.support.reportProgress( ...
            "recording preflight", ...
            k-1, ...
            numel(files), ...
            Message=string(files(k).name));
        manifest(k).Recording=string(files(k).name);
        manifest(k).SourceFile=fullfile(files(k).folder,files(k).name);
        token=regexp(files(k).name,'_(warm|cold)(?:_|\.)','tokens','once');
        if ~isempty(token), manifest(k).StartLabel=string(token{1}); end
        try
            raw=options.Reader(manifest(k).SourceFile);
            m=ecu.s3b.preparation.readChannel(raw,"/ManeuverState[]");
            ecu.s3b.preparation.maneuverIntervals(m.Time_s,m.Values,options.RunningState,options.StoppingState);
        catch exception
            if strcmp(exception.identifier,'ecu:s3b:MissingStopping')
                error('ecu:s3b:MissingStopping','%s: %s No outputs written by this batch.', ...
                    files(k).name,exception.message);
            end
            manifest(k).Status="error";
            manifest(k).Error=string(exception.identifier)+": "+string(exception.message);
        end
    end
    ecu.s3b.support.reportProgress( ...
        "recording preflight", ...
        numel(files), ...
        numel(files), ...
        Message="preflight complete");
end

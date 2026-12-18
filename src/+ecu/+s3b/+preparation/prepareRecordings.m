function results = prepareRecordings(folder, options)
    %PREPARERECORDINGS Prepare and save complete readable recordings.
    arguments
        folder (1,1) string
        options.Files string = strings(0,1)
        options.OutputRoot (1,1) string = fullfile(ecu.io.dataRoot(),"S3b","analysis")
        options.SaveOutput (1,1) logical = true
        options.RunningState (1,1) double = 3
        options.StoppingState (1,1) double = 4
        options.ControllerPeriod_s (1,1) double {mustBePositive,mustBeFinite} = 0.05
        options.ControllerDevice (1,1) string = "Platform_3"
    end

    assert(isfolder(folder),'ecu:s3b:InputFolder','Recording folder is missing.');

    files=dir(fullfile(folder,'*.mat'));
    if ~isempty(options.Files)
        files=files(ismember(string({files.name}),options.Files));
    end

    assert(~isempty(files),'ecu:s3b:InputFiles','No eligible MAT recordings found.');

    results=ecu.s3b.preparation.preflightRecordings(files,RunningState=options.RunningState, ...
        StoppingState=options.StoppingState);
    for k=1:numel(results)
        ecu.s3b.support.reportProgress( ...
            "readable preparation", ...
            k-1, ...
            numel(results), ...
            Message=string(files(k).name));
        if results(k).Status=="error", continue; end
        try
            record=ecu.s3b.preparation.prepareRecording( ...
                results(k).SourceFile, ...
                RunningState=options.RunningState, ...
                StoppingState=options.StoppingState, ...
                ControllerPeriod_s=options.ControllerPeriod_s, ...
                ControllerDevice=options.ControllerDevice);
            if options.SaveOutput
                results(k).OutputFile=ecu.s3b.preparation.saveReadableRecord(record,options.OutputRoot);
                results(k).Status="saved";
            else
                results(k).Status="verified_in_memory";
            end
        catch exception
            if strcmp(exception.identifier,'ecu:s3b:MissingStopping'), rethrow(exception); end
            results(k).Status="error";
            results(k).Error=string(exception.identifier)+": "+string(exception.message);
        end
    end
    ecu.s3b.support.reportProgress( ...
        "readable preparation", ...
        numel(results), ...
        numel(results), ...
        Message="recordings complete");
end

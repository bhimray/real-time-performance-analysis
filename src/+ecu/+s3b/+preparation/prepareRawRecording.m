function result = prepareRawRecording(inputFile, configSource, options)
    %PREPARERAWRECORDING Import frozen solver records from one full readable preparation.
    arguments
        inputFile (1,1) string
        configSource
        options.RunningState (1,1) double = 3
        options.StoppingState (1,1) double = 4
        options.ControllerPeriod_s (1,1) double {mustBePositive,mustBeFinite} = 0.05
    end
    record=ecu.s3b.preparation.prepareRecording(inputFile,RunningState=options.RunningState, ...
        StoppingState=options.StoppingState,ControllerPeriod_s=options.ControllerPeriod_s);
    config=configSource;
    if ~isstruct(config)
        manifest=jsondecode(fileread(configSource));
        config=manifest.config;
    end
    result=ecu.s3b.preparation.prepareFrozenRecords(record,config,record.preparation);
end

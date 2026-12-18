function [profile, run] = run_decode_scalexio_profiler(inputFile)
%RUN_DECODE_SCALEXIO_PROFILER Decode an explicit native profiler file into a new run.
% Tick/field semantics remain provisional; this is not native target certification.
    arguments
        inputFile (1,1) string
    end
    assert(isfile(inputFile), 'Pass a native profiler file.');
    run = ecu.io.runDirectory("S3b", "scalexio-profiler", Inputs=inputFile);
    profile = ecu.profiler_analysis.decode(inputFile, fullfile(run,"processed","decoded"), ...
        TickSeconds=1e-9, ExportAllEventsCSV=false, Overwrite=false);
end

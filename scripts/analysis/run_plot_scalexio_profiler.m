function run = run_plot_scalexio_profiler(decodedFile)
%RUN_PLOT_SCALEXIO_PROFILER Plot an explicit decoded profile into a separate new run.
    arguments
        decodedFile (1,1) string
    end
    assert(isfile(decodedFile), 'Pass a saved profiler_readable.mat file.');
    saved = load(decodedFile,"profile");
    run = ecu.io.runDirectory("S3b", "scalexio-profiler-plots", Inputs=decodedFile);
    ecu.profiler_analysis.plot_results(saved.profile,fullfile(run,"figures"));
end

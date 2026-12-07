function run = run_convert_veo_readable(inputFiles)
%RUN_CONVERT_VEO_READABLE Convert explicit VEOS recordings into a new S3b bundle.
    arguments
        inputFiles (:,1) string
    end
    assert(~isempty(inputFiles) && all(isfile(inputFiles)), 'Pass existing raw VEOS MAT files.');
    [~, names] = arrayfun(@(file) fileparts(file), inputFiles, UniformOutput=false);
    assert(numel(unique(string(names))) == numel(inputFiles), 'Recording names must be unique.');
    run = ecu.io.runDirectory("S3b", "veos-readable", Inputs=inputFiles);
    for input = inputFiles.'
        [~, name] = fileparts(input);
        convert_veos_recording(input, fullfile(run, "processed", name + "_readable.mat"));
    end
end

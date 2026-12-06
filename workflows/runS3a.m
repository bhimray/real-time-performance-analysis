function run = runS3a(options)
    %RUNS3A Reproduce all four existing closed-loop figure groups from a saved run.
    % Numerical pilot execution remains in experiments/week02; this does not certify V5.
    arguments
        options.Root (1,1) string = ecu.project.root()
        options.RunFile (1,1) string
    end
    assert(isfile(options.RunFile), 'ecu:RunFile', 'Pass a saved closed-loop run MAT file.');
    run = ecu.io.runDirectory("S3a", "saved-run-figures", Root=options.Root, Inputs=options.RunFile);
    artifacts = plot_matlab_run(options.RunFile, ...
        OutputDirectory=fullfile(run,"figures"), Visible="off");
    save(fullfile(run,"processed","artifacts.mat"), "artifacts");
    manifestFile = fullfile(run,"manifest.json");
    manifest = jsondecode(fileread(manifestFile));
    manifest.status = "completed";
    ecu.simulation.write_json(manifestFile,manifest);
end

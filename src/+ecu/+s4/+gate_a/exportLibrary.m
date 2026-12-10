function artifact = exportLibrary(library, options)
%EXPORTLIBRARY Pack exact frozen port payloads for the target replay driver.
arguments
    library (1,1) struct
    options.OutputFolder (1,1) string = ""
end
payloads = cell(numel(library.Library),1);
for index = 1:numel(payloads)
    item = library.Library{index};
    record = item.Record;
    guess = record.InitialIterate;
    payload = struct();
    payload.Recording = item.Recording;
    payload.k = item.k;
    payload.reset_solver = 1;
    payload.iteration_cap = 5;
    payload.x_init = vertcat(guess.x{:});
    payload.u_init = vertcat(guess.u{:});
    payload.pi_init = vertcat(guess.pi{:});
    slack = cell(2*numel(guess.sl),1);
    for stage = 1:numel(guess.sl)
        slack{2*stage-1} = guess.sl{stage};
        slack{2*stage} = guess.su{stage};
    end
    payload.slacks_init = vertcat(slack{:});
    payload.parameter_traj = record.P(:);
    payload.lbx_0 = record.X0;
    payload.ubx_0 = record.X0;
    payload.LowerBounds = record.LowerBounds;
    payload.UpperBounds = record.UpperBounds;
    payload.StageReferences = record.StageReferences;
    payload.TerminalReference = record.TerminalReference;
    payload.InputLowerBounds = record.InputLowerBounds;
    payload.InputUpperBounds = record.InputUpperBounds;
    payload.Configuration = item.Config;
    payloads{index} = payload;
end
artifact = struct( ...
    'Payloads', ...
    {payloads}, ...
    'Convention', ...
    "Reset before installing all fields; inequality multipliers zero; verify generated port ordering and dimensions.");
ecu.s4.support.saveArtifact(options.OutputFolder,"gate_target_library",artifact);
end

function test_initialization_channel_names()
%TEST_INITIALIZATION_CHANNEL_NAMES Pure label-mapping checks; no solver run.
fields=["pi_before_solve","lam_before_solve","sl_before_solve","su_before_solve","pi_after_solve"];
for port=17:21
    [field,index]=ecu.scalexio_analysis.initialization_channel( ...
        "Out"+port+"[12]","Model Root/acados-solver/S-Function");
    assert(field==fields(port-16) && index==12);
    [field,index]=ecu.scalexio_analysis.initialization_channel( ...
        "Out1[12]","Model Root/acados-solver/s-function/out"+port);
    assert(field==fields(port-16) && index==12);
    [name,group]=ecu.scalexio_analysis.describe_channel( ...
        "Out"+port+"[12]","Model Root/acados_solver/S-Function");
    assert(name=="solver_"+fields(port-16)+"_i0012" && group=="NLP initialization snapshots");
end
[field,~]=ecu.scalexio_analysis.initialization_channel("Out17[0]","Model Root/unrelated/S-Function");
assert(field=="");
[field,~]=ecu.scalexio_analysis.initialization_channel("Out1[0]","Model Root/telemetry_unwrapped/pi_before_solve");
assert(field=="pi_before_solve");
fprintf('PASS: raw-port and named-telemetry channel mappings.\n');
end

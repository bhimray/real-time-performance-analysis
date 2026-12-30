function report = build_gate_b_prime_target(period_s,options)
%BUILD_GATE_B_PRIME_TARGET Rebuild isolated host MEX and optionally package SIC.
arguments
    period_s (1,1) double {mustBePositive,mustBeFinite} = 0.1
    options.GenerateSIC (1,1) logical = false
end
model = 'gateB_sustained_replay';
file = fullfile(ecu.project.root(),'models','components',[model '.slx']);
load_system(file);
assert(strcmpi(get_param(model,'FileName'),file) && strcmp(get_param(model,'Dirty'),'off') && ...
    strcmp(get_param(model,'SimulationStatus'),'stopped'), ...
    'Use the clean, stopped project Gate B model.');
a = ecu.s4.gate_a.solverVariantInfo("no_iterates");
addpath(a.SourceFolder);
report = ecu.s6.gate_b_prime.createSustainedSolver();
assert(strcmp(get_param([model '/SolverExecution/TimingSolver'],'FunctionName'),report.SFunction));
ecu.s6.gate_b_prime.verifySustainedSolver();
w = get_param(model,'ModelWorkspace');
prior = w.getVariable('gateBPeriod');
w.assignin('gateBPeriod',period_s);
try
    set_param(model,'SimulationCommand','update');
    assert(strcmp(get_param(model,'FixedStep'),'gateBPeriod'));
    if options.GenerateSIC
        save_system(model);
        slbuild(model);
    end
catch err
    if ~options.GenerateSIC
        w.assignin('gateBPeriod',prior);
        set_param(model,'Dirty','off');
    end
    rethrow(err);
end
if ~options.GenerateSIC
    w.assignin('gateBPeriod',prior);
    set_param(model,'Dirty','off');
end
report.Period_s = period_s;
report.SICRequested = options.GenerateSIC;
end

function dashboard = animate_multipliers(input, options)
%ANIMATE_MULTIPLIERS Recorded stage-zero multiplier dashboard; no solver run.
arguments
    input
    options.Config struct = struct()
    options.Results = []
    options.Visible string = "on"
end
data=ecu.offline_analysis.multiplier_dashboard.load_data(input,options.Config,options.Results);
dashboard=ecu.offline_analysis.multiplier_dashboard.Dashboard(data,options.Visible);
end

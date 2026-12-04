function figures = plot(input, options)
%PLOT Separate overview, horizon and outer-SQP residual figures.
arguments
    input
    options.SampleIndex double = NaN
    options.Cap double = NaN
    options.Start string = "warm"
    options.Visible string = "on"
end
if ischar(input) || isstring(input)
    loaded=load(input,'results'); results=loaded.results;
else
    results=input;
end
figures.Overview=ecu.offline_analysis.plot_overview(results,options.Visible);
index=options.SampleIndex; cap=options.Cap;
if isnan(index), index=results.Trials(1).SampleIndex; end
if isnan(cap), cap=results.Trials(1).Cap; end
selection=find([results.Trials.SampleIndex]==index & [results.Trials.Cap]==cap & ...
    string({results.Trials.Start})==options.Start,1);
assert(~isempty(selection),'Requested sample/cap/start was not run.');
trial=results.Trials(selection);
assert(strlength(trial.Error)==0,'Requested trial failed: %s',trial.Error);
record=results.Records(find([results.Records.Index]==index,1));
figures.Prediction=ecu.offline_analysis.plot_prediction(record,trial,results.Config,options.Visible);
figures.Residuals=ecu.offline_analysis.plot_residuals(record,trial,options.Visible);
figures.Slacks=ecu.offline_analysis.plot_slacks(record,trial,options.Visible);
figures.Multipliers=ecu.offline_analysis.plot_multipliers(record,trial,options.Visible);
end

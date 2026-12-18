function figures = plot_offline_analysis(input, options)
%PLOT_OFFLINE_ANALYSIS Public plotting entry; input is results or saved MAT file.
arguments
    input
    options.SampleIndex double = NaN
    options.Cap double = NaN
    options.Start string = "warm"
    options.Visible string = "on"
end
figures=ecu.offline_analysis.plot(input,SampleIndex=options.SampleIndex, ...
    Cap=options.Cap,Start=options.Start,Visible=options.Visible);
end

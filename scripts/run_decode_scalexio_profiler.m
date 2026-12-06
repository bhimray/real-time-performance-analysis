% Separate profiler extraction; native validation remains explicit in outputs.
projectRoot=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot,'src'),'-begin');
inputFile=fullfile(projectRoot,'results','SCALEXIO','Profile_2026_11_24_23_25_03');
outputFolder=inputFile+"_decoded";
profile=ecu.profiler_analysis.decode(inputFile,outputFolder, ...
    TickSeconds=1e-9,ExportAllEventsCSV=false,Overwrite=true);
% Run run_plot_scalexio_profiler next

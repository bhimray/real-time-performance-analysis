function artifact = plot_signals(runFile,ids,options)
%PLOT_SIGNALS Save a named channel plot and its analysis manifest.
arguments
    runFile (1,1) string
    ids (1,:) string
    options.TimeWindow (1,2) double = [-Inf Inf]
    options.Scale (1,1) double {mustBeFinite} = 1
    options.DisplayUnit (1,1) string = ""
    options.PlotId (1,1) string = "signals"
    options.OutputRoot (1,1) string = ""
end
assert(options.TimeWindow(1) < options.TimeWindow(2),'Invalid time window.');
assert(~isempty(ids),'Select at least one signal.');
data = load(runFile,'run');
run = data.run;
series = cell(size(ids));
for index = 1:numel(ids)
    series{index} = ecu.analysis.get_signal(run,ids(index));
    assert(size(series{index}.values,1) == 1,'Select a scalar signal ID.');
    assert(series{index}.unit == series{1}.unit,'Use separate plots for different units.');
end
unit = series{1}.unit;
if strlength(options.DisplayUnit) > 0
    unit = options.DisplayUnit;
elseif options.Scale ~= 1
    unit = "scaled " + unit;
end
root = options.OutputRoot;
if strlength(root) == 0
    root = fullfile(fileparts(fileparts(runFile)),'analysis');
end
folder = fullfile(root, matlab.lang.makeValidName(char(options.PlotId)));
if ~isfolder(folder), mkdir(folder); end
figureHandle = figure('Visible','off');
cleanup = onCleanup(@() close(figureHandle)); %#ok<NASGU>
axesHandle = axes(figureHandle);
hold(axesHandle,'on');
for index = 1:numel(ids)
    s = series{index};
    keep = s.time_s >= options.TimeWindow(1) & s.time_s <= options.TimeWindow(2);
    plot(axesHandle,s.time_s(keep),options.Scale*s.values(keep), ...
        'DisplayName',char(ids(index)));
end
xlabel(axesHandle,'Time [s]');
ylabel(axesHandle,char(unit));
legend(axesHandle,'Interpreter','none','Location','best');
grid(axesHandle,'on');
name = matlab.lang.makeValidName(char(options.PlotId));
imageFile = fullfile(folder,[name,'.png']);
exportgraphics(figureHandle,imageFile,Resolution=180);
savefig(figureHandle,fullfile(folder,[name,'.fig']));
manifest.run_id = run.id;
manifest.plot_id = options.PlotId;
manifest.source_mat = runFile;
manifest.source_sha256 = ecu.simulation.file_hash(char(runFile));
manifest.signal_ids = ids;
manifest.time_window = string(options.TimeWindow); % Preserve +/-Inf explicitly.
manifest.scale = options.Scale;
manifest.display_unit = unit;
manifest.resampling = 'none';
manifest.filtering = 'none';
manifest.created_utc = char(datetime('now',TimeZone='UTC'));
manifest.plot_source_sha256 = ecu.simulation.file_hash(mfilename('fullpath') + ".m");
manifest.accessor_source_sha256 = ecu.simulation.file_hash(which('ecu.analysis.get_signal'));
ecu.simulation.write_json(fullfile(folder,'plot_manifest.json'),manifest);
artifact = struct('directory',string(folder),'image',string(imageFile));
end

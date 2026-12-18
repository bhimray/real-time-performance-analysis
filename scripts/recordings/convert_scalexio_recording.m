function record = convert_scalexio_recording(inputFile, outputFile, options)
%CONVERT_SCALEXIO_RECORDING Read a ControlDesk X/Y export without resampling.
% Saves the record structure in a readable MAT file.
%
% Main outputs:
%   record.signals.plant       Native plant-clock timetable (all channels).
%   record.signals.controller  Native controller-clock timetable (all channels).
%   record.signals.parameters  Native parameter-snapshot timetable.
%   record.states             Five measured/controller initial states.
%   record.commands           Requested wrench, steering and wheel torques.
%   record.solver             Scalar solver diagnostics and KKT residuals.
%   record.horizon            Decoded P, shifted predictions, bounds and slack.
%   record.traffic            All 30 recorded traffic slots.
%   record.solverHistory      Iteration histories and their valid lengths.
%   record.timing             Native timing data and explicitly named estimates.
%   record.channelDictionary  Links every column to its original Y channel.
%   record.metadata           Original recording/channel/clock metadata.
%
% No interpolation, clock rebasing, failed-solve deletion or unit conversion
% is applied to the native timetables. Unknown channels are retained by name.
% SaveOutput=false returns the same record in memory without exports/path changes.
% PredictionStep_s describes the model grid, NOT the irregular recorder clock.
arguments
    inputFile (1,1) string
    outputFile (1,1) string = ""
    options.Overwrite (1,1) logical = false
    options.SaveOutput (1,1) logical = true
    options.PredictionStep_s (1,1) double {mustBePositive,mustBeFinite} = 0.05
end
assert(isfile(inputFile),'ecu:RecordingMissing','Missing recording: %s.',inputFile);
inputFile = string(java.io.File(char(inputFile)).getCanonicalPath());
if options.SaveOutput
    if outputFile == ""
        [~,name] = fileparts(inputFile);
        run = ecu.io.runDirectory("S3b", "scalexio-readable", Inputs=inputFile);
        outputFile = fullfile(run,"processed",name + "_readable.mat");
    end
    outputFile = string(java.io.File(char(outputFile)).getCanonicalPath());
    assert(~strcmpi(inputFile, outputFile), 'Output must differ from the raw recording.');
    assert(~isfolder(outputFile) && (options.Overwrite || ~isfile(outputFile)), ...
        'ecu:RecordingOutputExists', 'Choose a new output file or enable Overwrite: %s.', outputFile);
    [outputFolder,~,extension] = fileparts(outputFile);
    assert(strcmpi(extension,'.mat') && isfolder(outputFolder), ...
        'ecu:RecordingOutput','Choose a .mat filename in an existing folder.');
end
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if options.SaveOutput
    addpath(fullfile(projectRoot,'src'),'-begin');
end

%% 1. Locate the recording and validate every native time base
loaded = load(inputFile);
variables = fieldnames(loaded);
matches = structfun(@(x) isstruct(x) && isscalar(x) && ...
    all(isfield(x,{'X','Y','Info','Description'})),loaded);
assert(nnz(matches)==1,'ecu:RecordingSchema', ...
    'Expected one scalar ControlDesk structure containing X, Y, Info and Description.');
sourceName = variables{matches};
source = loaded.(sourceName);
record = ecu.scalexio_analysis.convertRaw(source, SourceFile=inputFile, ...
    SourceVariable=string(sourceName), PredictionStep_s=options.PredictionStep_s);
record.outputFile = outputFile;

if options.SaveOutput
    save(outputFile,'record','-v7.3');
    fprintf('Saved readable SCALEXIO recording: %s\n',outputFile);
    fprintf('Verified %d channels on %d native clocks; %d unclassified channels retained.\n', ...
        channelCount,clockCount,record.verification.UnknownChannelCount);
    disp(record.timeBases);
end
end

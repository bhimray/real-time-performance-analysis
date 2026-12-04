% Convert a SCALEXIO recording; change only the input filename for another run.
% Saves readable MAT, per-clock CSVs, RTOS CSVs and a channel dictionary
% beside the original recording, in the <recording>_readable folder.
projectRoot=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot,'scripts'),'-begin');
inputFile=fullfile(projectRoot,'results','SCALEXIO','rec1_013.mat');
[inputFolder,recordingName]=fileparts(inputFile);
outputFolder=fullfile(inputFolder,string(recordingName)+"_readable");
record=export_scalexio_readable(inputFile,outputFolder,Overwrite=true);

% Native controller timestamps; no interpolation across recording gaps.
figure('Name','Measured lateral error');
plot(seconds(record.states.Time),record.states.lateral_error_m,'.');
xlabel('Recorded time [s]'); ylabel('Lateral error [m]'); grid on;

% All recorded RTOS fields, including task/runnable maximum turnaround:
disp(record.rtosSummary);
% record.rtos.controller         % readable device/task names, native times
% record.rtos.plant              % plant RTOS on its own native clock
% record.timing                  % solver and counter timing diagnostics
% record.channelDictionary       % original names, paths, clocks and units
% record.horizon.X(:,:,k)         % reconstructed states for snapshot k
% Counter jumps indicate observation gaps, not proven skipped executions.
% Confirm the RTOS period separately; prediction grid spacing is not a deadline.

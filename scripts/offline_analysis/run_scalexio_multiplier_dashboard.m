%RUN_SCALEXIO_MULTIPLIER_DASHBOARD Recorded replay; no compilation or solves.
projectRoot=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot,'src'),fullfile(projectRoot,'scripts','offline_analysis'));
file=fullfile(ecu.io.legacyResults(string(projectRoot)),'SCALEXIO','rec1_013_readable','record_readable.mat');
manifest=jsondecode(fileread(fullfile(projectRoot,'buildSCALEXIO','build_manifest.json')));
config=manifest.config;
data=ecu.offline_analysis.import_data(file,config);
ecu.offline_analysis.require_recorded_initialization(data);
data.RequireRecordedInitialization=true;

% Empty means recorded data only. Select a saved offline_results.mat to overlay.
% The latest matching result from this recording is loaded automatically below.
offlineResults=[];
saved=dir(fullfile(ecu.io.legacyResults(string(projectRoot)),'offline_analysis','offline_*','offline_results.mat'));
[~,order]=sort([saved.datenum],'descend');
for index=order
    candidate=load(fullfile(saved(index).folder,saved(index).name),'results');
    r=candidate.results;
    sameFile=strcmpi(char(java.io.File(char(r.Source)).getCanonicalPath()), ...
        char(java.io.File(char(file)).getCanonicalPath()));
    complete=false;
    if sameFile && isfield(r,'RecordedInitializationEnforced') && r.RecordedInitializationEnforced
        wanted=[data.Records.Index];
        warm200=[r.Trials.Cap]==200 & string({r.Trials.Start})=="warm";
        complete=isequal(sort(unique([r.Trials(warm200).SampleIndex])),sort(wanted));
    end
    if complete
        offlineResults=candidate.results;
        fprintf('Offline overlay: %s\n',fullfile(saved(index).folder,saved(index).name));
        break
    end
end
if isempty(offlineResults)
    fprintf('No all-sample, recorded-initialization warm replay for rec1_013 found. Showing recorded data only.\n');
end
multiplierDashboard=ecu.offline_analysis.animate_multipliers(data, ...
    Config=config,Results=offlineResults);

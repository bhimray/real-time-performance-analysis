% Plot extracted profiler data separately from ControlDesk signals.
projectRoot=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot,'src'),'-begin');
if ~exist('profile','var')||~isstruct(profile)||~isfield(profile,'executions')
    outputFolder=fullfile(projectRoot,'results','SCALEXIO','Profile_2026_11_24_23_25_03_decoded');
    loadedProfile=load(fullfile(outputFolder,'profiler_readable.mat'),'profile');
    profile=loadedProfile.profile;
end
assert(exist('outputFolder','var')==1,'Set outputFolder to the decoded profile folder.');
profilerFigures=ecu.profiler_analysis.plot_results(profile,fullfile(outputFolder,'figures'));

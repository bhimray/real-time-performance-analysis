function test_offline_analysis(projectRoot)
%TEST_OFFLINE_ANALYSIS Import real records and verify independent replay wiring.
addpath(fullfile(projectRoot,'src'),fullfile(projectRoot,'config'), ...
    fullfile(projectRoot,'scripts','offline_analysis'), ...
    fullfile(projectRoot,'tests','offline_analysis'));
config=controller_config();
file=fullfile(ecu.io.legacyResults(string(projectRoot)),'SCALEXIO','rec1_012_readable','record_readable.mat');
data=ecu.offline_analysis.import_data(file,config);
assert(numel(data.Records)==395);
assert(all(isnan(data.Records(1).RecordedU(:,1))));
assert(isequal(size(data.Records(1).RecordedLowerSlack),[5 40]));
assert(numel(data.Records(1).RecordedLam0)==36,'Raw output lam0 was not imported.');
solver=MockOfflineSolver();
results=run_offline_analysis(data,solver,SampleIndices=[41 42],Caps=[3 10],Starts=["warm","cold"]);
assert(solver.ResetCount==8 && height(results.Summary)==8);
assert(isequal(solver.SolvedCaps,[3 3 10 10 3 3 10 10]));
assert(results.Source==string(file));
assert(all(strlength(results.Summary.Error)==0));
assert(isequal(solver.Parameters,data.Records(42).P));
assert(isequal(solver.LowerBounds,data.Records(42).LowerBounds));
assert(isequal(solver.UpperBounds,data.Records(42).UpperBounds));
assert(isequal(solver.InitialState,data.Records(42).X0));
assert(results.Trials(1).Comparison.UCount==117);
assert(results.Trials(1).Comparison.XCount==200);
assert(results.Trials(1).Comparison.Lam0Count==36);
figures=plot_offline_analysis(results,SampleIndex=42,Cap=10,Visible="off");
names=fieldnames(figures);
for k=1:numel(names), close(figures.(names{k})); end
parent=string(tempname); mkdir(parent);
cleanup=onCleanup(@()cleanup_output(parent));
folder=ecu.offline_analysis.save_results(results,parent);
saved=load(fullfile(folder,'offline_results.mat'));
assert(isequaln(saved.results.Trials,results.Trials));
assert(isfile(fullfile(folder,'summary.csv')));
legacyFile=fullfile(ecu.io.legacyResults(string(projectRoot)),'week02','F1_0001_dcf642a4','data','F1_0001_dcf642a4__run.mat');
legacy=ecu.offline_analysis.import_data(legacyFile);
assert(numel(legacy.Records)==160);
assert(isequal(size(legacy.Records(1).RecordedX),[5 41]));
assert(isequal(size(legacy.Records(1).RecordedU),[3 40]));
assert(isempty(legacy.Records(1).RecordedLam0));
warnings=warning('off','ecu:offline:TrialFailed');
restore=onCleanup(@()warning(warnings));
failed=run_offline_analysis(data,solver,SampleIndices=1,Caps=[13 3]);
assert(strlength(failed.Trials(1).Error)>0 && isnan(failed.Summary.Status(1)));
assert(strlength(failed.Trials(2).Error)==0 && failed.Summary.Status(2)==2);
fprintf('PASS: 395 SCALEXIO + 160 MATLAB records, reset/cap/start contracts, comparison masks, plots, save/load.\n');
end

function cleanup_output(folder)
% Only this test's freshly allocated temporary directory is removed.
if isfolder(folder), rmdir(folder,'s'); end
end

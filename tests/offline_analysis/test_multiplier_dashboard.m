function test_multiplier_dashboard(projectRoot)
%TEST_MULTIPLIER_DASHBOARD Verify native sample replay and sparse overlay rules.
addpath(fullfile(projectRoot,'src'));
manifest=jsondecode(fileread(fullfile(projectRoot,'buildSCALEXIO','build_manifest.json')));
file=fullfile(projectRoot,'results','SCALEXIO','rec1_012_readable','record_readable.mat');
app=ecu.offline_analysis.animate_multipliers(file,Config=manifest.config,Visible="off");
cleanup=onCleanup(@()delete(app)); %#ok<NASGU>
assert(numel(app.Data.Time)==395 && height(app.Data.Map)==36);
assert(app.Data.Map.Name(18)=="Upper x0: heading error");
assert(strcmp(app.UI.HistoryGrid.Scrollable,'on'));
app.seek(app.Data.Time(42));
assert(app.Index==42 && isequal(app.UI.Bar(1).YData(:),app.Data.Lam(42,:).'));
assert(isequaln(str2double(string(app.UI.RawTable.Data(:,4))),app.Data.Lam(42,:).'));
app.seek(mean(app.Data.Time(41:42))); assert(app.Index==41);
app.step(1); assert(app.Index==42);
app.UI.Component.Value=app.UI.Component.Items{27}; app.changeComponent();
assert(app.Component==27);
app.UI.Window.Value='Full'; app.UI.Scale.Value='Log > 0'; app.update();
app.UI.Scale.Value='Linear'; app.update();
assert(isequal(app.UI.Bar(1).YData(:),app.Data.Lam(42,:).'));
app.seek(app.Data.Time(291)); assert(app.Data.Records(291).RecordedStatus==4);
app.play(-1); pause(0.3); app.pause(); assert(app.Cursor<app.Data.Time(291));
saved=dir(fullfile(projectRoot,'results','offline_analysis','offline_*','offline_results.mat'));
if ~isempty(saved)
    [~,latest]=max([saved.datenum]);
    other=ecu.offline_analysis.animate_multipliers(app.Data, ...
        Results=fullfile(saved(latest).folder,saved(latest).name),Visible="off");
    otherCleanup=onCleanup(@()delete(other)); %#ok<NASGU>
    other.seek(other.Data.Time(42)); [value,trial]=other.offlineAt(42);
    assert(~isempty(trial) && isequaln(value,trial.Output.Lam0));
    assert(string(other.UI.Start.Value)=="warm");
    other.seek(other.Data.Time(41)); assert(all(isnan(other.UI.Bar(2).YData)));
    other.close();
end
app.close(); assert(~isvalid(app.Timer));
fprintf('PASS: 395 samples, mapping, seek/step/reverse, gap hold, scroll, sparse overlays, timer cleanup.\n');
end

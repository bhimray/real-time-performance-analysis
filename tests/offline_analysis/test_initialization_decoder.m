function test_initialization_decoder(p)
%TEST_INITIALIZATION_DECODER Synthetic snapshot ordering plus old-record support.
addpath(fullfile(p,'src'),fullfile(p,'config'));
loaded=load(fullfile(p,'results/SCALEXIO/rec1_012_readable.mat'),'record'); r=loaded.record;
old=ecu.scalexio_analysis.read_initialization_snapshots(r); assert(~old.Available);
names=["pi_before_solve","lam_before_solve","sl_before_solve","su_before_solve","pi_after_solve"];
widths=[200 1050 200 200 200]; n=height(r.signals.controller);
prototype=r.channelDictionary(find(string(r.channelDictionary.Timetable)=="controller",1),:);
for k=1:numel(names)
    rows=repmat(prototype,widths(k),1);
    rows.OriginalName="Out1["+string((0:widths(k)-1).')+"]";
    rows.OriginalPath(:)="Model Root/telemetry_unwrapped/"+names(k);
    rows.SignalName="solver_"+names(k)+"_i"+compose('%04d',(0:widths(k)-1).');
    values=(1:widths(k)).'+10000*(1:n)+1e7*k;
    tt=array2timetable(values.','RowTimes',r.signals.controller.Properties.RowTimes, ...
        'VariableNames',cellstr(rows.SignalName));
    r.signals.controller=[r.signals.controller tt];
    r.channelDictionary=[r.channelDictionary;rows];
end
snapshot=ecu.scalexio_analysis.read_initialization_snapshots(r);
assert(snapshot.Available && isequal(size(snapshot.PiBefore),[5 40 n]));
converted=ecu.scalexio_analysis.decode_recorded_arrays(r,0.05);
assert(converted.initialization.Available);
assert(isequal(snapshot.PiBefore(:,:,2),reshape(snapshot.pi_before_solve(:,2),5,40)));
data=ecu.offline_analysis.import_data(r,controller_config());
incoming=data.Records(2).InitialIterate;
assert(isequal(incoming.pi{40},snapshot.pi_before_solve(196:200,2)));
assert(isequal(incoming.lam{1},snapshot.lam_before_solve(1:36,2)));
assert(isequal(incoming.lam{2},snapshot.lam_before_solve(37:62,2)));
assert(isequal(incoming.lam{40},snapshot.lam_before_solve(1025:1050,2)));
assert(isempty(incoming.lam{41}) && isempty(incoming.sl{41}));
assert(~isequal(incoming.pi{1},snapshot.pi_after_solve(1:5,2)));
missing=r;
row=find(endsWith(string(missing.channelDictionary.OriginalPath),'/telemetry_unwrapped/pi_after_solve'),1);
missing.channelDictionary(row,:)=[];
rejected=false;
try
    ecu.scalexio_analysis.read_initialization_snapshots(missing);
catch exception
    rejected=contains(exception.message,'Incomplete/ambiguous');
end
assert(rejected,'Partial telemetry must not be accepted as complete initialization.');
fprintf('PASS: old-record compatibility, 1850 snapshot channels, native clocks, stage-major decoding, actual incoming replay data.\n');

end

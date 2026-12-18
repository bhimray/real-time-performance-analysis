function d=load_data(input)
% Accept a readable MAT containing record, or the record structure itself.
if isstruct(input)
    r=input;
else
    loaded=load(string(input),'record');
    assert(isfield(loaded,'record'),'Use a readable SCALEXIO MAT containing record.');
    r=loaded.record;
end
assert(isfield(r,'horizon')&&r.horizon.Available,'Complete decoded horizons are required.');
h=r.horizon; p=ecu.control.parameter_layout();
assert(numel(h.Time_s)==size(h.X,3)&&all(diff(h.Time_s)>0),'Invalid horizon timestamps.');
d=struct('Record',r,'Horizon',h,'Layout',p);
d.Time=h.Time_s(:);
d.Station=reshape(h.P(p.s,1,:),[],1);
d.Offset=reshape(h.X(1,1,:),[],1);
d.WarmStart=struct('Available',false);
dictionary=r.channelDictionary;
[wx,xt]=read_guess("solverInputs.x_init",5,41);
[wu,ut]=read_guess("solverInputs.u_init",3,40);
if ~isempty(wx)&&~isempty(wu)
    assert(isequal(xt,d.Time)&&isequal(ut,d.Time),'Warm-start clocks must match horizon timestamps.');
    d.WarmStart=struct('Available',true,'X',wx,'U',wu);
end
d.WorldTime=[]; d.WorldX=[]; d.WorldY=[];
if isfield(r.signals,'plant')
    tt=r.signals.plant;
    if all(ismember({'ego_x_m','ego_y_m'},tt.Properties.VariableNames))
        d.WorldTime=seconds(tt.Time); d.WorldX=tt.ego_x_m; d.WorldY=tt.ego_y_m;
    end
end
    function [values,t]=read_guess(base,nrow,ncol)
        values=[]; t=[];
        selection=find(startsWith(dictionary.OriginalName,base+"[")&endsWith(dictionary.OriginalPath,'/assemble_problem'));
        if isempty(selection), return; end
        requested=base+"["+string((0:nrow*ncol-1).')+"]";
        [found,pos]=ismember(requested,dictionary.OriginalName(selection));
        assert(all(found)&&numel(selection)==numel(requested),'Incomplete warm-start input grid.');
        entries=selection(pos); clocks=unique(dictionary.Timetable(entries));
        assert(isscalar(clocks),'Warm-start grid spans multiple clocks.');
        tt=r.signals.(clocks);
        sourceClock=unique(dictionary.XIndex(entries));
        assert(isscalar(sourceClock),'Warm-start inputs span native clocks.');
        % Compare original doubles, avoiding duration conversion roundoff.
        t=double(r.metadata.TimeBases(sourceClock).Data(:));
        values=reshape(tt{:,cellstr(dictionary.SignalName(entries))}.',nrow,ncol,[]);
    end
end

function update_frame(app)
%UPDATE_FRAME All views read the same last recorded sample at/before cursor.
k=app.Index; data=app.Data; r=data.Records(k); component=app.Component;
[offline,trial]=app.offlineAt(k);
recorded=data.Lam(k,:).';
incomingLam=NaN(36,1); incomingPi=NaN(5,1); incomingSl=NaN(5,1); incomingSu=NaN(5,1);
if isfield(r,'InitialIterate') && isstruct(r.InitialIterate)
    initial=r.InitialIterate;
    if isfield(initial,'lam') && ~isempty(initial.lam), incomingLam=initial.lam{1}; end
    if isfield(initial,'pi') && ~isempty(initial.pi), incomingPi=initial.pi{1}; end
    if isfield(initial,'sl') && ~isempty(initial.sl), incomingSl=initial.sl{1}; end
    if isfield(initial,'su') && ~isempty(initial.su), incomingSu=initial.su{1}; end
end
app.UI.Bar(1).YData=recorded; app.UI.Bar(2).YData=offline;
title(app.UI.BarAxes,sprintf('Sample %d | t %.6f s | status %g',r.Index,r.Time_s,r.RecordedStatus));
app.UI.BarAxes.YScale='linear';
if strcmp(app.UI.Scale.Value,'Log > 0')
    a=recorded; b=offline; a(a<=0)=NaN; b(b<=0)=NaN;
    app.UI.Bar(1).YData=a; app.UI.Bar(2).YData=b; app.UI.BarAxes.YScale='log';
end
% Explicit strings prevent uitable from rounding small values to four decimals.
% Seventeen significant digits preserve round-trip precision of raw doubles.
app.UI.RawTable.Data=[cellstr(string(data.Map.Component)),cellstr(data.Map.Name), ...
    cellstr(compose('%.17g',incomingLam)),cellstr(compose('%.17g',recorded)),cellstr(compose('%.17g',offline))];
app.UI.Sample.Value=k; app.UI.Slider.Value=app.Cursor;
next=NaN; if k<numel(data.Time), next=1000*(data.Time(k+1)-r.Time_s); end
app.UI.Header.Value={char("Source: "+string(data.Source)), ...
    sprintf('Recorded playback | sample %d/%d | cursor %.6f s | recorded sample %.6f s | age %.3f ms | next record interval %.3f ms', ...
    k,numel(data.Time),app.Cursor,r.Time_s,1000*(app.Cursor-r.Time_s),next), ...
    sprintf('Status %g | SQP %g | solver %.3f ms | QP %.3f ms | component %d: %s = %.17g', ...
    r.RecordedStatus,r.RecordedIterations,1000*r.RecordedTime_s,1000*r.RecordedQpTime_s, ...
    component-1,data.Map.Name(component),recorded(component)), ...
    'Stage zero = first horizon node at EACH solve. Between samples the display holds the last record; no interpolated states/multipliers.'};
stateNames=["x0 lateral error","x0 heading error","x0 speed error","x0 lateral velocity","x0 yaw rate"];
layout=ecu.control.parameter_layout();
parameterNames=string(layout.names(:));
units=["m","rad","m/s","m/s","rad/s"];
app.UI.StateTable.Data=[cellstr([stateNames.';"P0 "+parameterNames;"incoming pi0: "+erase(stateNames.',"x0 ")]), ...
    cellstr(compose('%.17g',[r.X0;r.P(:,1);incomingPi])), ...
    cellstr([units.';repmat("stage-zero parameter",numel(parameterNames),1);repmat("dynamics multiplier",5,1)])];
names=["lateral velocity","yaw rate","road offset","obstacle 1","obstacle 2"];
sl=NaN(5,1); su=sl;
if ~isempty(r.RecordedLowerSlack), sl=r.RecordedLowerSlack(:,1); su=r.RecordedUpperSlack(:,1); end
app.UI.BoundsTable.Data=[cellstr(names.'),cellstr(compose('%.17g',r.LowerBounds(:,1))), ...
    cellstr(compose('%.17g',r.UpperBounds(:,1))),cellstr(compose('%.17g',incomingSl)), ...
    cellstr(compose('%.17g',incomingSu)),cellstr(compose('%.17g',sl)),cellstr(compose('%.17g',su))];
notes=["Bars and time histories compare returned multipliers. Tables label incoming snapshots separately.";
    "State values are recorded incoming x0, not reconstructed returned X0.";
    "Large slack-bound multipliers can reflect the 1e6 penalty, not violation.";
    "Failed/capped solves do not establish optimal sensitivity values.";r.Notes];
if isempty(trial)
    notes(end+1)="Offline overlay unavailable at this exact sample/cap/start (not held from another sample).";
elseif strlength(trial.Error)>0
    notes(end+1)="Offline trial error: "+trial.Error;
else
    notes(end+1)=sprintf('Offline status %g | SQP %g | solve %.3f ms | cost %.12g', ...
        trial.Output.Status,trial.Output.Iterations,1000*trial.Output.Time_s,trial.Output.Cost);
    if isfield(trial,'Setup') && isfield(trial.Setup,'RecordedInitializationComplete') && ...
            trial.Setup.RecordedInitializationComplete
        notes(end+1)="Offline warm replay restores recorded incoming X/U/pi/lam/sl/su; no returned multipliers substituted.";
    else
        notes(end+1)="Offline initialization is incomplete or cold; see the saved trial Setup details.";
    end
end
if any(r.LowerBounds(:,1)>r.UpperBounds(:,1)), notes(end+1)="WARNING: recorded stage-zero lower bound exceeds upper bound; unchanged."; end
app.UI.Details.Value=cellstr(notes);
app.Lines{1}.YData=data.Lam(:,component);
title(app.Axes(1),sprintf('%d: %s',component-1,data.Map.Name(component)));
overlay=NaN(numel(data.Time),1);
if ~isempty(data.Replay)
    for index=1:numel(data.Time)
        value=app.offlineAt(index); overlay(index)=value(component);
    end
end
app.OverlayLines.XData=data.Time; 
app.OverlayLines.YData=overlay;
if strcmp(app.UI.Window.Value,'Full')
    limits=[data.Time(1),data.Time(end)];
else
    width=str2double(erase(app.UI.Window.Value,' s'));
    first=max(data.Time(1),min(app.Cursor-width/2,data.Time(end)-width));
    limits=[first,first+width];
end
for panel=1:numel(app.Panels)
    ax=app.Axes(panel); ax.XLim=limits; app.Cursors(panel).Value=app.Cursor;
    values=app.Panels(panel).Values; if panel==1, values=data.Lam(:,component); end
    if panel==numel(app.Panels)
        % Only display zeros at eps on this log chart; stored values stay raw.
        ax.YScale='log'; values(values==0)=eps;
        for column=1:size(values,2), app.Lines{panel}(column).YData=values(:,column); end
    end
    app.Markers{panel}.XData=repmat(r.Time_s,1,size(values,2));
    app.Markers{panel}.YData=values(k,:);
    inWindow=data.Time>=limits(1) & data.Time<=limits(2);
    visible=values(inWindow,:);
    if panel==1, visible=[visible(:);overlay(inWindow)]; end
    visible=visible(isfinite(visible));
    if ~isempty(visible)
        if strcmp(ax.YScale,'log')
            visible=visible(visible>0);
            if ~isempty(visible), ax.YLim=[max(realmin,min(visible)/2),max(visible)*2]; end
        else
            low=min(visible); high=max(visible); padding=max((high-low)*0.08,max(abs([low high]))*0.02);
            if padding==0, padding=1; end
            ax.YLim=[low-padding,high+padding];
        end
    end
end
% Final two panels are iteration-domain histories for THIS selected solve.
res=r.RecordedResiduals;
if r.RecordedStatus==4 && size(res,1)>1, res=res(1:end-1,:); end
panel=numel(app.Panels)+1; ax=app.Axes(panel);
for col=1:4
    y=abs(res(:,col)); y(y==0)=eps; y(~isfinite(y))=NaN;
    app.Lines{panel}(col).XData=0:numel(y)-1; app.Lines{panel}(col).YData=y;
end
ax.YScale='log'; title(ax,'Selected solve: outer-SQP KKT residuals (zeros at eps; status 4 last row omitted)');
xlabel(ax,'SQP iteration; 0 = initial iterate'); ylabel(ax,'Absolute residual');
legend(ax,{'Stationarity','Equality','Inequality','Complementarity'},'Location','northwest');
qp=r.RecordedQpIterations; panel=panel+1; ax=app.Axes(panel);
for col=1:4, app.Lines{panel}(col).XData=[]; app.Lines{panel}(col).YData=[]; end
if numel(qp)>1
    app.Lines{panel}(1).XData=1:numel(qp)-1; app.Lines{panel}(1).YData=qp(2:end);
end
title(ax,'Selected solve: inner-QP iteration counts per SQP iteration (not inner residuals)');
xlabel(ax,'SQP iteration'); ylabel(ax,'QP iterations');
drawnow limitrate nocallbacks;
end

function fig=animate_prediction_horizon(input,options)
% Interactive SCALEXIO replay on irregular native timestamps; no resampling.
arguments
    input
    options.Panels (1,:) string=["lateral","fx","fy","mz","margin","slack"]
    options.TimeWindow_s (1,2) double=[-Inf Inf]
    options.HistorySeconds (1,1) double {mustBePositive,mustBeFinite}=4
    options.PlaybackSpeed (1,1) double {mustBePositive,mustBeFinite}=1
    options.AutoPlay (1,1) logical=false
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])}="on"
    options.OutputFolder (1,1) string=""
    options.VehicleLengthWidth_m (1,2) double {mustBePositive,mustBeFinite}=[4.88 2.05]
    options.VehicleCenterOffset_m (1,2) double {mustBeFinite}=[-1.56 0]
    options.FocusWindow_s (1,1) double {mustBePositive,mustBeFinite}=1
    options.ZoomToCursor (1,1) logical=true
    options.RoadWindow_m (1,1) double {mustBePositive,mustBeFinite}=35
    options.ProfilerFolder (1,1) string=""
    options.VisiblePanelCount (1,1) double {mustBePositive,mustBeInteger}=6
end
d=ecu.scalexio_analysis.prediction_horizon.load_data(input);
d.Profiler=ecu.scalexio_analysis.prediction_horizon.load_profiler(options.ProfilerFolder);
h=d.Horizon; p=d.Layout;
assert(diff(options.TimeWindow_s)>0,'TimeWindow_s must increase.');
rows=find(d.Time>=options.TimeWindow_s(1)&d.Time<=options.TimeWindow_s(2));
assert(~isempty(rows),'No snapshots in selected time window.');
available=["lateral","heading","speed_error","lateral_velocity","yaw_rate","fx","fy","mz","margin","slack","timing","qp_time","runnable_time","task_time", ...
    "sqp_iterations","residual_history","warm_lateral","warm_heading","warm_speed_error", ...
    "warm_lateral_velocity","warm_yaw_rate","warm_fx","warm_fy","warm_mz","profiler_tasks","profiler_overruns","distance_step","distance_total"];
assert(~isempty(options.Panels)&&all(ismember(options.Panels,available))&& ...
    numel(unique(options.Panels))==numel(options.Panels),'Choose distinct supported panels.');
screen=get(groot,'ScreenSize');
windowSize=[min(1550,screen(3)-80),min(950,screen(4)-100)];
fig=figure('Name','SCALEXIO trajectory and prediction replay','Color','w', ...
    'WindowStyle','normal','MenuBar','none','ToolBar','none','Units','pixels', ...
    'Position',[40 40 windowSize],'Visible',options.Visible);
playing=false; looping=false; exporting=false; frame=1; speed=options.PlaybackSpeed;
rendering=false;
origin=0; wall=[];
cursorTime=d.Time(rows(1)); followSnapshot=true; focusWindow=options.FocusWindow_s;
roadWindow=options.RoadWindow_m;
panelAxes=gobjects(numel(options.Panels),1); cursors=gobjects(numel(options.Panels),1);
timePanel=false(numel(options.Panels),1); scrollFraction=0; rowHeight=120;
fig.CloseRequestFcn=@close_replay;
play=control('pushbutton','Play',[.015 .953 .055 .032],@(~,~) toggle());
control('pushbutton','Replay',[.075 .953 .055 .032],@(~,~) replay());
control('pushbutton','Previous',[.135 .953 .055 .032],@(~,~) step(-1));
control('pushbutton','Next',[.195 .953 .05 .032],@(~,~) step(1));
control('text','Speed',[.25 .953 .04 .025],[]);
speeds=unique([.1 .25 .5 1 2 4 speed]); [~,speedChoice]=min(abs(speeds-speed));
speedMenu=control('popupmenu',cellstr(string(speeds)+"x"),[.29 .953 .06 .032],@change_speed);
speedMenu.Value=speedChoice;
rawBox=control('checkbox','Show failed-solve raw horizons',[.36 .953 .20 .032],@(~,~) draw_frame());
control('pushbutton','Save PNG',[.57 .953 .075 .032],@(~,~) save_png());
control('pushbutton','Export MP4',[.65 .953 .075 .032],@(~,~) export_video());
status=control('text','',[.015 .915 .61 .029],[]); status.HorizontalAlignment='left';
roadWidths=unique([20 35 50 75 options.RoadWindow_m]);
roadMenu=control('popupmenu',cellstr(string(roadWidths)+" m road view"),[.63 .915 .10 .029],@change_road_zoom);
roadMenu.Value=find(roadWidths==roadWindow,1);
zoomBox=control('checkbox','Zoom to cursor',[.74 .915 .11 .029],@(~,~) draw_frame());
zoomBox.Value=options.ZoomToCursor;
zoomWidths=unique([.2 .5 1 2 4 options.FocusWindow_s]);
zoomMenu=control('popupmenu',cellstr(string(zoomWidths)+" s window"),[.86 .915 .12 .029],@change_zoom);
zoomMenu.Value=find(zoomWidths==options.FocusWindow_s,1);
slider=control('slider','',[.735 .953 .245 .032],@seek_slider);
slider.Min=1; slider.Max=max(2,numel(rows)); slider.Value=1;
slider.SliderStep=[1/max(1,numel(rows)-1),min(1,10/max(1,numel(rows)-1))];
if numel(rows)==1, slider.Enable='off'; end
outer=uipanel(fig,'Units','normalized','Position',[.005 .005 .99 .90],'BorderType','none','BackgroundColor','w');
leftPane=uipanel(outer,'Units','normalized','Position',[0 0 .34 1],'BorderType','none','BackgroundColor','w');
rightPane=uipanel(outer,'Units','normalized','Position',[.35 0 .65 1],'BorderType','none','BackgroundColor','w');
viewport=uipanel(rightPane,'Units','normalized','Position',[0 0 .975 1],'BorderType','none','BackgroundColor','w');
content=uipanel(viewport,'Units','pixels','Position',[0 0 800 800],'BorderType','none','BackgroundColor','w');
scrollbar=uicontrol(rightPane,'Style','slider','Units','normalized','Position',[.978 0 .022 1], ...
    'Min',0,'Max',1,'Value',1,'Callback',@(~,~) scroll_to(1-scrollbar.Value));
leftLayout=tiledlayout(leftPane,1,1,'TileSpacing','compact','Padding','compact');
road=nexttile(leftLayout); hold(road,'on'); grid(road,'on');
daspect(road,[1 1 1]); % One meter has the same visual scale on both axes.
xlabel(road,'Lateral offset [m]'); ylabel(road,'Road station [m]');
title(road,'Local trajectory and prediction','FontSize',12);
history=plot(road,NaN,NaN,'-','Color',[0 .35 .65],'DisplayName','Recorded input snapshots');
ego=plot(road,NaN,NaN,'o--','Color',[0 .35 .65],'MarkerSize',3,'DisplayName','Ego horizon');
current=plot(road,NaN,NaN,'ko','MarkerFaceColor','k','DisplayName','Selected input snapshot');
vehicleBoxes=gobjects(3,1);
bodyColors=[0 .35 .65;.8 .25 .08;.05 .5 .3];
bodyLabels=["Ego body","Obstacle 1 body","Obstacle 2 body"];
for body=1:3
    vehicleBoxes(body)=patch(road,NaN,NaN,bodyColors(body,:), ...
        'FaceAlpha',.22,'EdgeColor',bodyColors(body,:),'LineWidth',1.5, ...
        'DisplayName',bodyLabels(body));
end
obstacles=gobjects(2,1); ellipses=obstacles;
for j=1:2
    colors=[.8 .25 .08;.05 .5 .3];
    obstacles(j)=plot(road,NaN,NaN,'--','Color',colors(j,:),'DisplayName',"Obstacle "+j+" parameters");
    ellipses(j)=plot(road,NaN,NaN,':','Color',obstacles(j).Color,'HandleVisibility','off');
end
lower=xline(road,0,':','HandleVisibility','off'); upper=xline(road,0,':','HandleVisibility','off');
subtitle(road,'Ego blue | obstacles orange / green | dotted safety envelopes','FontSize',8);
panels=cell(numel(options.Panels),1);
for j=1:numel(panels)
    ax=axes('Parent',content,'Units','pixels','PositionConstraint','outerposition', ...
        'OuterPosition',[0 0 800 140]);
    panelAxes(j)=ax;
    q=ecu.scalexio_analysis.prediction_horizon.panel_data(d,options.Panels(j));
    timePanel(j)=q.AxisKind=="time"||startsWith(q.AxisKind,"profiler_");
    if q.AxisKind=="time"
        panels{j}=build_panel(ax,q);
    else
        panels{j}=build_diagnostic(ax,q);
    end
    ax.ButtonDownFcn=@inspect_click;
    menu=uicontextmenu(fig);
    uimenu(menu,'Label','Open enlarged plot','Callback',@(~,~) pop_out(ax));
    ax.UIContextMenu=menu;
end
linkaxes(panelAxes(timePanel),'x');
set(findall(fig,'Type','axes'),'Color',[.985 .99 1],'XColor',[.25 .3 .36], ...
    'YColor',[.25 .3 .36],'FontSize',9,'Box','off','GridAlpha',.13,'LineWidth',.8,'TickDir','out');
set(findall(fig,'Type','text'),'Color','k');
set(findall(fig,'Type','legend'),'Color','w','TextColor','k');
fig.UserData=struct('Frame',1,'SnapshotIndex',rows(1),'RecordedTime_s',d.Time(rows(1)), ...
    'VehicleGeometry',struct('LengthWidth_m',options.VehicleLengthWidth_m, ...
    'CenterOffset_m',options.VehicleCenterOffset_m,'Height_m',1.37, ...
    'HeadingNote',"Ego uses heading error in local road plane; obstacles assumed road-aligned; object-origin equivalence is unverified"), ...
    'VehicleBoxes',vehicleBoxes, ...
    'RoadAxes',road,'PanelAxes',panelAxes,'TimeAxes',panelAxes(timePanel),'Cursors',cursors(timePanel), ...
    'Profiler',d.Profiler,'ScrollViewport',viewport,'ScrollContent',content, ...
    'Controls',struct('Play',play,'Slider',slider,'Speed',speedMenu,'Raw',rawBox,'Zoom',zoomBox,'ZoomWindow',zoomMenu,'RoadWindow',roadMenu,'Scroll',scrollbar), ...
    'Api',struct('Seek',@seek,'Step',@step,'Play',@start_play,'Pause',@stop_play, ...
    'SavePNG',@save_png,'ExportMP4',@export_video,'InspectTime',@inspect_time,'ScrollTo',@scroll_to,'PopOut',@pop_out));
fig.WindowScrollWheelFcn=@scroll_wheel;
fig.SizeChangedFcn=@(~,~) resize_scroll();
resize_scroll();
draw_frame();
if options.AutoPlay, start_play(); end

    function c=control(style,label,pos,callback)
        c=uicontrol(fig,'Style',style,'String',label,'Units','normalized', ...
            'Position',pos,'BackgroundColor','w','ForegroundColor','k','Callback',callback);
    end
    function seek_slider(~,~), seek(round(slider.Value)); end
    function resize_scroll()
        if ~isgraphics(viewport), return; end
        pos=getpixelposition(viewport);
        % Preserve the original plot area, allowing extra room for each row's
        % own time/iteration labels. Pixel placement avoids tall tiled-layout
        % padding squeezing the plots when dozens of rows are added.
        rowHeight=max(125,pos(4)/options.VisiblePanelCount+16);
        totalHeight=max(pos(4),numel(panels)*rowHeight);
        set(content,'Position',[0 -(totalHeight-pos(4))*(1-scrollFraction) pos(3) totalHeight]);
        for row=1:numel(panelAxes)
            if isgraphics(panelAxes(row))
                panelAxes(row).OuterPosition=[8 (numel(panelAxes)-row)*rowHeight max(1,pos(3)-16) rowHeight];
            end
        end
        scrollbar.Value=1-scrollFraction;
        scrollbar.SliderStep=[min(1,rowHeight/max(1,totalHeight-pos(4))),min(1,pos(4)/max(1,totalHeight-pos(4)))];
        if totalHeight<=pos(4), scrollbar.Enable='off'; else, scrollbar.Enable='on'; end
        if isstruct(fig.UserData)
            fig.UserData.ScrollState=struct('Fraction',scrollFraction,'RowHeight_px',rowHeight, ...
                'ViewportHeight_px',pos(4),'ContentHeight_px',totalHeight);
        end
    end
    function scroll_to(value)
        scrollFraction=min(1,max(0,value)); resize_scroll(); drawnow limitrate nocallbacks;
    end
    function scroll_wheel(~,event)
        pointer=fig.CurrentPoint; bounds=getpixelposition(rightPane,true);
        if pointer(1)<bounds(1)||pointer(1)>bounds(1)+bounds(3)|| ...
                pointer(2)<bounds(2)||pointer(2)>bounds(2)+bounds(4), return; end
        view=getpixelposition(viewport); full=getpixelposition(content);
        scroll_to(scrollFraction+event.VerticalScrollCount*rowHeight*.5/max(1,full(4)-view(4)));
    end
    function seek(value)
        if exporting, return; end
        stop_play(); followSnapshot=true; frame=min(numel(rows),max(1,round(value))); draw_frame();
    end
    function inspect_time(value)
        if exporting, return; end
        validateattributes(value,{'numeric'},{'scalar','real','finite'});
        stop_play(); cursorTime=double(value); followSnapshot=false; draw_frame();
    end
    function inspect_click(ax,~)
        if strcmp(fig.SelectionType,'open')
            pop_out(ax);
        elseif any(panelAxes(timePanel)==ax)&&strcmp(fig.SelectionType,'normal')
            point=ax.CurrentPoint; inspect_time(point(1,1));
        end
    end
    function detail=pop_out(which)
        stop_play();
        if isnumeric(which)&&isscalar(which)
            validateattributes(which,{'numeric'},{'integer','>=',1,'<=',numel(panelAxes)});
            source=panelAxes(which);
        else
            source=which;
        end
        detail=ecu.scalexio_analysis.prediction_horizon.pop_out_plot( ...
            source,rows(frame),d.Time(rows(frame)));
    end
    function change_zoom(~,~)
        focusWindow=zoomWidths(zoomMenu.Value); draw_frame();
    end
    function change_road_zoom(~,~)
        roadWindow=roadWidths(roadMenu.Value); draw_frame();
    end
    function step(direction), seek(frame+direction); end
    function change_speed(~,~)
        if exporting, return; end
        speed=speeds(speedMenu.Value);
        if playing, origin=d.Time(rows(frame)); wall=tic; end
    end
    function toggle()
        if exporting, return; end
        if playing, stop_play(); else, start_play(); end
    end
    function stop_play()
        playing=false;
        if isgraphics(play), play.String='Play'; end
    end
    function replay()
        if exporting, return; end
        seek(1); start_play();
    end
    function start_play()
        if exporting||looping||frame==numel(rows), return; end
        playing=true; looping=true; play.String='Pause';
        followSnapshot=true;
        origin=d.Time(rows(frame)); wall=tic;
        try
        while isgraphics(fig)&&playing&&frame<numel(rows)
            target=(d.Time(rows(frame+1))-origin)/speed;
            if toc(wall)>=target
                frame=frame+1; draw_frame();
            else
                pause(.01);
            end
            drawnow;
        end
        catch err
            finish_loop(); rethrow(err);
        end
        finish_loop();
    end
    function finish_loop(), looping=false; stop_play(); end
    function close_replay(~,~), playing=false; delete(fig); end
    function draw_frame()
        if ~isgraphics(fig), return; end
        if rendering, return; end
        rendering=true;
        try
        k=rows(frame); now=d.Time(k); past=d.Time>=now-options.HistorySeconds&d.Time<=now;
        if followSnapshot, cursorTime=now; end
        inspected=cursorTime; following=followSnapshot; bounds=time_bounds(now,inspected);
        set(history,'XData',d.Offset(past),'YData',d.Station(past));
        set(current,'XData',d.Offset(k),'YData',d.Station(k));
        valid=h.SolverSuccess(k)||rawBox.Value;
        P=h.P(:,:,k); X=h.X(:,:,k);
        update_body(1,[P(p.s,1) X(1,1)],X(2,1));
        if valid, set(ego,'XData',X(1,:),'YData',P(p.s,:));
        else, set(ego,'XData',NaN,'YData',NaN); end
        theta=linspace(0,2*pi,81);
        for ob=1:2
            g=P(p.("obstacle"+ob),:);
            if h.TrafficActive(k)
                update_body(ob+1,[g(1,1) g(2,1)],0);
            else
                set(vehicleBoxes(ob+1),'XData',NaN,'YData',NaN);
            end
            if valid&&h.TrafficActive(k)
                set(obstacles(ob),'XData',g(2,:),'YData',g(1,:));
                set(ellipses(ob),'XData',g(2,1)+g(3,1)*sin(theta),'YData',g(1,1)+g(4,1)*cos(theta));
            else
                set(obstacles(ob),'XData',NaN,'YData',NaN); set(ellipses(ob),'XData',NaN,'YData',NaN);
            end
        end
        lower.Value=P(p.emin,1); upper.Value=P(p.emax,1);
        % Follow the ego locally; expand only for current active vehicle bodies
        % and safety envelopes. Distant prediction nodes do not force zoom-out.
        station=d.Station(k)+[-roadWindow/2;roadWindow/2];
        for body=1:3
            station=[station;vehicleBoxes(body).YData(:)]; %#ok<AGROW>
        end
        for ob=1:2
            station=[station;ellipses(ob).YData(:)]; %#ok<AGROW>
        end
        station=station(isfinite(station));
        if ~isempty(station), ylim(road,[min(station)-2,max(station)+2]); end
        offsets=[P(p.emin,1);P(p.emax,1);d.Offset(k)];
        for body=1:3
            offsets=[offsets;vehicleBoxes(body).XData(:)]; %#ok<AGROW>
        end
        for ob=1:2
            offsets=[offsets;ellipses(ob).XData(:)]; %#ok<AGROW>
        end
        offsets=offsets(isfinite(offsets));
        if ~isempty(offsets), xlim(road,[min(offsets)-1,max(offsets)+1]); end
        for pn=1:numel(panels), panels{pn}(k,now,valid,inspected,following,bounds); end
        set(panelAxes(timePanel),'XLim',bounds);
        msg=sprintf('Snapshot %d/%d | recorded %.6f s | input estimate %.6f s | solver status %g | cost %.4g | %gx', ...
            frame,numel(rows),now,h.EstimatedInputTime_s(k),h.SolverStatus(k),h.SolverCost(k),speed);
        if ~h.SolverSuccess(k)
            if rawBox.Value, msg=[msg ' | FAILED-SOLVE RAW FORECAST'];
            else, msg=[msg ' | failed-solve forecast hidden']; end
        end
        status.String=sprintf('%s | cursor %.6f s',msg,cursorTime); slider.Value=frame;
        fig.UserData.Frame=frame; fig.UserData.SnapshotIndex=k;
        fig.UserData.RecordedTime_s=now; fig.UserData.ForecastShown=logical(valid);
        fig.UserData.CursorTime_s=cursorTime;
        drawnow limitrate nocallbacks;
        catch err
            finish_render(); rethrow(err);
        end
        finish_render();
    end
    function finish_render(), rendering=false; end
    function bounds=time_bounds(now,inspected)
        if zoomBox.Value, bounds=inspected+[-.5 .5]*focusWindow;
        else, bounds=[now-options.HistorySeconds,max(now+.1,h.EstimatedInputTime_s(rows(frame))+h.StateStageTime_s(end))]; end
    end
    function update_body(body,reference,heading)
        corners=ecu.scalexio_analysis.prediction_horizon.vehicle_footprint( ...
            reference,heading,options.VehicleLengthWidth_m,options.VehicleCenterOffset_m);
        set(vehicleBoxes(body),'XData',corners(:,2),'YData',corners(:,1));
    end
    function update=build_diagnostic(ax,q)
        hold(ax,'on'); grid(ax,'on');
        title(ax,q.Title,'Interpreter','none','FontSize',10,'FontWeight','normal'); ylabel(ax,q.Unit);
        palette=[.04 .33 .58;.76 .28 .09;.03 .45 .37;.48 .24 .66];
        series=gobjects(0); marker=[];
        if q.AxisKind=="iteration"
            ax.YScale='log'; xlabel(ax,'Solver iteration (0 = initial iterate)','FontSize',8);
            for s=1:4
                series(s)=plot(ax,NaN,NaN,'.-','Color',palette(s,:),'LineWidth',1.2,'MarkerSize',7);
            end
            legend(ax,series,q.Labels,'Location','northwest','NumColumns',2,'FontSize',7,'Box','off');
        elseif q.AxisKind=="warm_start"
            xlabel(ax,'Recorded input-array column (zero-based)','FontSize',8);
            series=plot(ax,NaN,NaN,'o-','Color',palette(4,:),'MarkerSize',3,'LineWidth',1.2);
        else
            xlabel(ax,'Estimated MAT-aligned profiler time [s]','FontSize',8);
            marker=xline(ax,0,'-','Color',[.85 .05 .05],'LineWidth',1.6,'HandleVisibility','off');
            cursors(find(panelAxes==ax,1))=marker; ax.ButtonDownFcn=@inspect_click;
            if q.AxisKind=="profiler_tasks"
                series(1)=plot(ax,NaN,NaN,'-','LineWidth',3,'Color',palette(1,:));
                series(2)=plot(ax,NaN,NaN,'^','MarkerSize',5,'Color',palette(3,:),'MarkerFaceColor',palette(3,:));
                series(3)=plot(ax,NaN,NaN,'v','MarkerSize',5,'Color',palette(2,:),'MarkerFaceColor',palette(2,:));
                series(4)=plot(ax,NaN,NaN,'x','MarkerSize',5,'Color',[.5 .5 .5]);
                legend(ax,series,{'Paired span','Start','End','Unpaired end'},'Location','northwest','NumColumns',4,'FontSize',7,'Box','off');
                ylim(ax,[.5 1.5]); yticks(ax,1); yticklabels(ax,'Controller');
            else
                series=stem(ax,NaN,NaN,'filled','Color',palette(2,:),'MarkerSize',4);
                ylim(ax,[0 1.4]); yticks(ax,[0 1]);
            end
        end
        set(series,'HitTest','off','PickableParts','none');
        if ~isempty(marker), set(marker,'HitTest','off','PickableParts','none'); end
        update=@render_diagnostic;
        function render_diagnostic(k,now,valid,inspected,following,bounds) %#ok<INUSD>
            if q.AxisKind=="iteration"
                length=d.Record.solverHistory.Length(k);
                residual=d.Record.solverHistory.Residuals(:,1:length,k);
                residual=abs(residual); residual(residual==0)=eps;
                for s=1:4, set(series(s),'XData',0:length-1,'YData',residual(s,:)); end
                xlim(ax,[0 max(1,length-1)]); ylim(ax,'auto');
                title(ax,sprintf('Residual history (log) | snapshot %d | status %g | %d valid iterates',k,h.SolverStatus(k),length),'FontSize',9,'FontWeight','normal');
            elseif q.AxisKind=="warm_start"
                v=q.SnapshotValues(:,k);
                set(series,'XData',0:numel(v)-1,'YData',v); xlim(ax,[0 numel(v)-1]); ylim(ax,'auto');
                title(ax,sprintf('%s | snapshot %d',q.Title,k),'Interpreter','none','FontSize',9,'FontWeight','normal');
            else
                a=bounds(1); b=bounds(2);
                if following, b=min(b,now); end
                if q.AxisKind=="profiler_tasks"
                    use=d.Profiler.Start_s<=b&d.Profiler.End_s>=a;
                    starts=d.Profiler.Start_s(use); ends=d.Profiler.End_s(use);
                    % Clip drawn spans at the replay boundary: do not reveal
                    % future completion while replay history is still running.
                    clippedEnd=min(ends,b);
                    set(series(1),'XData',reshape([starts clippedEnd NaN(size(starts))].',[],1), ...
                        'YData',reshape([ones(numel(starts),2) NaN(size(starts))].',[],1));
                    set(series(2),'XData',starts(starts>=a),'YData',ones(nnz(starts>=a),1));
                    set(series(3),'XData',ends(ends<=b),'YData',ones(nnz(ends<=b),1));
                    unpaired=d.Profiler.UnmatchedEnd_s;
                    unpaired=unpaired(unpaired>=a&unpaired<=b);
                    set(series(4),'XData',unpaired,'YData',ones(size(unpaired)));
                else
                    t=d.Profiler.Overrun_s; use=t>=a&t<=b;
                    set(series,'XData',t(use),'YData',ones(nnz(use),1));
                end
                marker.Value=inspected;
            end
        end
    end
    function update=build_panel(ax,q)
        hold(ax,'on'); grid(ax,'on'); title(ax,q.Title,'Interpreter','none','FontSize',10,'FontWeight','normal');
        ylabel(ax,q.Unit); xlabel(ax,'Recorded / estimated horizon time [s]','FontSize',8);
        count=size(q.History,2); pastLines=gobjects(count,1); futureLines=pastLines;
        shade=patch(ax,NaN(1,4),NaN(1,4),[.88 .93 .98], ...
            'EdgeColor','none','FaceAlpha',.5,'HandleVisibility','off', ...
            'HitTest','off','PickableParts','none');
        palette=[.04 .33 .58;.76 .28 .09;.03 .45 .37];
        for c=1:count
            if q.PlotStyle=="bar"
                pastLines(c)=bar(ax,NaN,NaN,1,'FaceColor',palette(mod(c-1,3)+1,:), ...
                    'EdgeColor','none','DisplayName',q.Labels{c});
            else
                pastLines(c)=plot(ax,NaN,NaN,'.-','Color',palette(mod(c-1,3)+1,:), ...
                    'LineWidth',1.35,'DisplayName',q.Labels{c}+" recorded",'MarkerSize',7);
            end
            color=palette(mod(c-1,3)+1,:);
            futureLines(c)=plot(ax,NaN,NaN,'o--','Color',color,'MarkerSize',3, ...
                'DisplayName',q.Labels{c}+" forecast");
        end
        marker=xline(ax,0,'-','Color',[.85 .05 .05],'LineWidth',1.6,'HandleVisibility','off');
        cursors(find(panelAxes==ax,1))=marker;
        ax.ButtonDownFcn=@inspect_click;
        set([pastLines;futureLines;marker],'HitTest','off','PickableParts','none');
        if q.Name=="margin", yline(ax,0,'k:','HandleVisibility','off'); end
        for reset=reshape(q.ResetTimes,1,[])
            xline(ax,reset,'--','Counter decrease/reset','Color',[.65 .3 .08], ...
                'FontSize',7,'HandleVisibility','off','HitTest','off');
        end
        if count>1
            legend(ax,pastLines,q.Labels,'Location','northwest','FontSize',8,'NumColumns',count,'Box','off');
        end
        update=@render_panel;
        function render_panel(k,now,valid,inspected,following,bounds)
            a=bounds(1); b=bounds(2);
            % Replay history stops at now; paused inspection exposes recorded data
            % around the cursor without moving the selected prediction snapshot.
            use=q.Time>=a&q.Time<=min(now,b);
            if ~following, use=q.Time>=a&q.Time<=b; end
            for c=1:count
                set(pastLines(c),'XData',q.Time(use),'YData',q.History(use,c));
                show=valid&&~isempty(q.Forecast);
                if ismember(q.Name,["margin","slack"]), show=show&&h.TrafficActive(k); end
                if show
                    set(futureLines(c),'XData',h.EstimatedInputTime_s(k)+q.StageTime, ...
                        'YData',q.Forecast(:,k,c));
                else, set(futureLines(c),'XData',NaN,'YData',NaN); end
            end
            marker.Value=inspected;
            values=q.History(use,:); values=values(:); values=values(isfinite(values));
            if valid&&~isempty(q.Forecast)
                ft=h.EstimatedInputTime_s(k)+q.StageTime;
                fv=q.Forecast(ft>=a&ft<=b,k,:); fv=fv(:);
                values=[values;fv(isfinite(fv))];
            end
            if ~isempty(values)
                span=max(values)-min(values); pad=max(.08*span,max(abs(values))*.02+1e-9);
                if q.PlotStyle=="bar", ylim(ax,[0 max(max(values)+pad,1e-9)]);
                else, ylim(ax,[min(values)-pad max(values)+pad]); end
            end
            if valid&&~isempty(q.Forecast)
                yl=ylim(ax);
                set(shade,'XData',h.EstimatedInputTime_s(k)+q.StageTime([1 end end 1]), ...
                    'YData',yl([1 1 2 2]));
            else
                set(shade,'XData',NaN(1,4),'YData',NaN(1,4));
            end
        end
    end
    function path=new_output(extension)
        folder=options.OutputFolder;
        if folder=="", folder=string(pwd); end
        if ~isfolder(folder), mkdir(folder); end
        path=fullfile(folder,"scalexio_horizon"+extension);
    end
    function save_png(varargin)
        stop_play(); path=new_output('.png');
        exportapp(fig,path);
        fprintf('Saved replay snapshot: %s\n',path);
    end
    function export_video(varargin)
        if exporting, return; end
        stop_play(); exporting=true; previous=frame;
        path=new_output('.mp4'); writer=VideoWriter(path,'MPEG-4');
        writer.FrameRate=20; opened=false;
        try
            open(writer); opened=true;
            elapsed=(d.Time(rows)-d.Time(rows(1)))/speed;
            lastCaptured=0;
            for instant=0:1/writer.FrameRate:elapsed(end)+1/writer.FrameRate
                if ~isgraphics(fig), break; end
                frame=find(elapsed<=min(instant,elapsed(end)),1,'last');
                if frame~=lastCaptured
                    draw_frame(); drawnow; captured=getframe(fig); lastCaptured=frame;
                end
                writeVideo(writer,captured);
            end
            close(writer); opened=false;
        catch err
            if opened, close(writer); end
            exporting=false; frame=previous;
            if isgraphics(fig), draw_frame(); end
            rethrow(err);
        end
        exporting=false; frame=previous;
        if isgraphics(fig), draw_frame(); end
        fprintf('Saved replay video: %s\n',path);
    end
end

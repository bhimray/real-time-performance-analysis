classdef Dashboard < handle
    %DASHBOARD Synchronized recorded-sample replay, not a live plant simulation.
    properties
        Data
        Figure
        Timer
        Index=1
        Cursor
        Component=18 % MATLAB index 18 = raw component 17 (heading upper x0).
        Direction=1
        Speed=1
        AnchorTime
        WallClock
        UI=struct()
        Axes
        Lines
        Cursors
        Markers
        OverlayLines
        Panels
        Closing=false
    end
    methods
        function obj=Dashboard(data,visible)
            obj.Data=data; obj.Cursor=data.Time(1);
            obj.Panels=ecu.offline_analysis.multiplier_dashboard.history_panels(data);
            obj.build(visible);
            obj.Timer=timer('ExecutionMode','fixedSpacing','Period',0.05, ...
                'BusyMode','drop','TimerFcn',@(~,~)obj.tick(), ...
                'ErrorFcn',@(~,~)obj.pause());
            obj.Figure.CloseRequestFcn=@(~,~)obj.close();
            obj.update();
        end
        function build(obj,visible)
            obj.Figure=uifigure('Name','SCALEXIO stage-zero multiplier replay', ...
                'Position',[60 60 1500 900],'Visible',visible);
            main=uigridlayout(obj.Figure,[3 1]);
            main.RowHeight={42,70,'1x'};
            controls=uigridlayout(main,[1 10]);
            controls.ColumnWidth={65,65,60,60,90,85,85,'1x',80,80};
            uibutton(controls,'Text','Play >','ButtonPushedFcn',@(~,~)obj.play(1));
            uibutton(controls,'Text','Pause','ButtonPushedFcn',@(~,~)obj.pause());
            uibutton(controls,'Text','<< Play','ButtonPushedFcn',@(~,~)obj.play(-1));
            uibutton(controls,'Text','Restart','ButtonPushedFcn',@(~,~)obj.seek(obj.Data.Time(1)));
            uibutton(controls,'Text','< Sample','ButtonPushedFcn',@(~,~)obj.step(-1));
            uibutton(controls,'Text','Sample >','ButtonPushedFcn',@(~,~)obj.step(1));
            obj.UI.Speed=uidropdown(controls,'Items',{'0.1x','0.25x','0.5x','1x','2x','5x'}, ...
                'Value','1x','ValueChangedFcn',@(~,~)obj.changeSpeed());
            obj.UI.Slider=uislider(controls,'Limits',[obj.Data.Time(1),obj.Data.Time(end)], ...
                'Value',obj.Cursor,'MajorTicks',[], ...
                'ValueChangingFcn',@(~,event)obj.seek(event.Value), ...
                'ValueChangedFcn',@(~,event)obj.seek(event.Value));
            obj.UI.Sample=uieditfield(controls,'numeric','Limits',[1 numel(obj.Data.Time)], ...
                'RoundFractionalValues','on','Value',1, ...
                'ValueChangedFcn',@(~,event)obj.seek(obj.Data.Time(event.Value)));
            obj.UI.Sample.Tooltip='Jump to recorded sample (one based).';
            obj.UI.Slider.Tooltip='Recording-time cursor; holds the previous record inside a gap.';
            uibutton(controls,'Text','Next fail','ButtonPushedFcn',@(~,~)obj.nextFailure());
            obj.UI.Header=uitextarea(main,'Editable','off','FontName','Consolas');
            body=uigridlayout(main,[1 2]); body.ColumnWidth={'0.38x','0.62x'};
            left=uigridlayout(body,[3 1]); left.RowHeight={40,'0.55x','0.45x'};
            options=uigridlayout(left,[1 3]); options.ColumnWidth={'1x',90,100};
            labels=string(obj.Data.Map.Component)+": "+obj.Data.Map.Name;
            obj.UI.Component=uidropdown(options,'Items',cellstr(labels), ...
                'Value',char(labels(obj.Component)),'ValueChangedFcn',@(~,~)obj.changeComponent());
            obj.UI.Window=uidropdown(options,'Items',{'0.2 s','1 s','2 s','4 s','Full'}, ...
                'Value','2 s','ValueChangedFcn',@(~,~)obj.update());
            obj.UI.Scale=uidropdown(options,'Items',{'Linear','Log > 0'}, ...
                'Value','Linear','ValueChangedFcn',@(~,~)obj.update());
            obj.UI.BarAxes=uiaxes(left); obj.UI.Bar=bar(obj.UI.BarAxes,0:35,NaN(36,2),'grouped');
            xlabel(obj.UI.BarAxes,'Raw multiplier component (zero based)');
            ylabel(obj.UI.BarAxes,'lam'); grid(obj.UI.BarAxes,'on');
            legend(obj.UI.BarAxes,{'Recorded','Offline (if recomputed)'},'Location','northoutside');
            obj.UI.BarAxes.XLim=[-1 36];
            tabs=uitabgroup(left);
            raw=uitab(tabs,'Title','36 multipliers');
            obj.UI.RawTable=uitable(raw,'Units','normalized','Position',[0 0 1 1], ...
                'ColumnName',{'Index','Meaning','Incoming lam','Recorded output','Offline output'}, ...
                'ColumnWidth',{45,220,200,200,200},'RowName',{}, ...
                'ColumnFormat',{'char','char','char','char','char'});
            state=uitab(tabs,'Title','State / parameters');
            obj.UI.StateTable=uitable(state,'Units','normalized','Position',[0 0 1 1], ...
                'ColumnName',{'Recorded input','Value','Unit / meaning'},'ColumnWidth',{180,210,200}, ...
                'RowName',{},'ColumnFormat',{'char','char','char'});
            bounds=uitab(tabs,'Title','Bounds / slacks');
            obj.UI.BoundsTable=uitable(bounds,'Units','normalized','Position',[0 0 1 1], ...
                'ColumnName',{'Constraint','Lower','Upper','Incoming sl','Incoming su','Returned sl','Returned su'}, ...
                'ColumnWidth',{120,200,200,200,200,200,200},'RowName',{}, ...
                'ColumnFormat',{'char','char','char','char','char','char','char'});
            details=uitab(tabs,'Title','Solve / overlay');
            detailGrid=uigridlayout(details,[3 2]); detailGrid.RowHeight={30,30,'1x'};
            uilabel(detailGrid,'Text','Offline cap');
            caps="Unavailable"; starts="Unavailable";
            if ~isempty(obj.Data.Replay)
                caps=string(unique([obj.Data.Replay.Trials.Cap]));
                starts=unique(string({obj.Data.Replay.Trials.Start}));
            end
            selectedStart=starts(1);
            if ismember("warm",starts), selectedStart="warm"; end
            obj.UI.Cap=uidropdown(detailGrid,'Items',cellstr(caps),'Value',char(caps(end)), ...
                'ValueChangedFcn',@(~,~)obj.update());
            uilabel(detailGrid,'Text','Offline start');
            obj.UI.Start=uidropdown(detailGrid,'Items',cellstr(starts),'Value',char(selectedStart), ...
                'ValueChangedFcn',@(~,~)obj.update());
            obj.UI.Details=uitextarea(detailGrid,'Editable','off'); obj.UI.Details.Layout.Column=[1 2];
            scroll=uipanel(body,'Scrollable','on','BorderType','none');
            count=numel(obj.Panels)+2;
            plots=uigridlayout(scroll,[count 1]); plots.RowHeight=repmat({165},1,count);
            plots.ColumnWidth={'1x'};
            plots.Scrollable='on';
            obj.UI.HistoryGrid=plots;
            obj.Axes=gobjects(count,1); obj.Lines=cell(count,1);
            obj.Cursors=gobjects(count,1); obj.Markers=cell(count,1);
            for panel=1:count
                ax=uiaxes(plots); obj.Axes(panel)=ax; hold(ax,'on'); grid(ax,'on');
                if panel<=numel(obj.Panels)
                    p=obj.Panels(panel);
                    obj.Lines{panel}=plot(ax,obj.Data.Time,p.Values,'.','MarkerSize',7);
                    title(ax,p.Title); ylabel(ax,p.Unit);
                    legend(ax,cellstr(p.Labels),'Location','northwest','Orientation','horizontal');
                    obj.Markers{panel}=plot(ax,NaN,NaN,'ko','MarkerFaceColor','y','HandleVisibility','off');
                    obj.Cursors(panel)=xline(ax,obj.Cursor,'r-','LineWidth',1.5,'HandleVisibility','off');
                    xlabel(ax,'Native recording time [s]');
                else
                    obj.Lines{panel}=plot(ax,NaN(2,4),'.-');
                end
            end
            obj.OverlayLines=plot(obj.Axes(1),NaN,NaN,'mo','DisplayName','Offline recomputed');
            obj.Figure.DeleteFcn=@(~,~)obj.close();
        end
        function seek(obj,time)
            obj.pause(); obj.Cursor=max(obj.Data.Time(1),min(obj.Data.Time(end),time));
            obj.Index=find(obj.Data.Time<=obj.Cursor,1,'last'); obj.update();
        end
        function step(obj,direction)
            index=max(1,min(numel(obj.Data.Time),obj.Index+direction));
            obj.seek(obj.Data.Time(index));
        end
        function play(obj,direction)
            obj.pause(); obj.Direction=direction;
            obj.AnchorTime=obj.Cursor; obj.WallClock=tic; start(obj.Timer);
        end
        function pause(obj)
            if ~isempty(obj.Timer) && isvalid(obj.Timer), stop(obj.Timer); end
        end
        function tick(obj)
            if obj.Closing || ~isvalid(obj.Figure), return; end
            time=obj.AnchorTime+obj.Direction*obj.Speed*toc(obj.WallClock);
            obj.Cursor=max(obj.Data.Time(1),min(obj.Data.Time(end),time));
            obj.Index=find(obj.Data.Time<=obj.Cursor,1,'last');
            obj.update();
            if time<=obj.Data.Time(1) || time>=obj.Data.Time(end), obj.pause(); end
        end
        function changeSpeed(obj)
            playing=strcmp(obj.Timer.Running,'on'); obj.pause();
            obj.Speed=str2double(erase(obj.UI.Speed.Value,'x'));
            if playing, obj.play(obj.Direction); end
        end
        function changeComponent(obj)
            obj.Component=find(string(obj.UI.Component.Items)==string(obj.UI.Component.Value));
            obj.update();
        end
        function nextFailure(obj)
            status=[obj.Data.Records.RecordedStatus];
            index=find((1:numel(status))>obj.Index & status~=0,1);
            if ~isempty(index), obj.seek(obj.Data.Time(index)); end
        end
        function [lam,trial]=offlineAt(obj,index)
            lam=NaN(36,1); trial=[];
            if isempty(obj.Data.Replay), return; end
            trials=obj.Data.Replay.Trials;
            match=find([trials.SampleIndex]==obj.Data.Records(index).Index & ...
                [trials.Cap]==str2double(obj.UI.Cap.Value) & ...
                string({trials.Start})==string(obj.UI.Start.Value),1);
            if isempty(match), return; end
            trial=trials(match);
            if strlength(trial.Error)==0 && numel(trial.Output.Lam0)==36, lam=trial.Output.Lam0; end
        end
        function update(obj)
            if obj.Closing, return; end
            ecu.offline_analysis.multiplier_dashboard.update_frame(obj);
        end
        function close(obj)
            if obj.Closing, return; end
            obj.Closing=true;
            if ~isempty(obj.Timer) && isvalid(obj.Timer), stop(obj.Timer); delete(obj.Timer); end
            if ~isempty(obj.Figure) && isvalid(obj.Figure) && strcmp(obj.Figure.BeingDeleted,'off')
                delete(obj.Figure);
            end
        end
        function delete(obj), obj.close(); end
    end
end

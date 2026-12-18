function detail=pop_out_plot(source,snapshot,time)
% Frozen copy: zooming/panning here must not change the replay's linked axes.
screen=get(groot,'ScreenSize');
detail=figure('Name',sprintf('Plot detail | snapshot %d | recorded %.6f s',snapshot,time), ...
    'NumberTitle','off','Color','w','Units','pixels','WindowStyle','normal', ...
    'Position',[60 60 min(1250,screen(3)-120) min(750,screen(4)-140)], ...
    'ToolBar','figure','MenuBar','figure');
if isempty(source.Legend)
    copyobj(source,detail);
else
    copyobj([source.Legend source],detail);
end
ax=findobj(detail,'Type','axes');
assert(isscalar(ax),'Expected one copied diagnostic plot.');
set(ax,'Units','normalized','PositionConstraint','outerposition', ...
    'OuterPosition',[.025 .025 .95 .95],'FontSize',11,'ButtonDownFcn',[], ...
    'UIContextMenu',[]);
set(findall(detail,'-property','ButtonDownFcn'),'ButtonDownFcn',[]);
if ~isempty(ax.Legend), ax.Legend.FontSize=10; end
detail.UserData=struct('SnapshotIndex',snapshot,'RecordedTime_s',time, ...
    'Note',"Frozen copy of the selected replay view. Independent zoom/pan.");
zoom(detail,'on');
end

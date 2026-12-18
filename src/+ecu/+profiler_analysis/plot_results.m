function figures=plot_results(profile,outputFolder,options)
% Plot profiler data separately, without shifting to the MAT recording clock.
arguments
    profile (1,1) struct
    outputFolder (1,1) string
    options.Visible (1,1) string="on"
end
if ~isfolder(outputFolder), mkdir(outputFolder); end
e=profile.executions; s=profile.streamSummary;
figures=gobjects(4,1);
labels="Stream "+s.StreamID+" / source "+s.SourceID+" / CPU field "+s.CpuID;
figures(1)=figure('Name','Profiler candidate task timeline','Visible',options.Visible,'Color','w');
ax=axes(figures(1)); hold(ax,'on');
for k=1:height(s)
    q=e.StreamID==s.StreamID(k)&e.SourceID==s.SourceID(k)&e.CpuID==s.CpuID(k);
    valid=q&e.PairingStatus=="Exact endpoint match";
    a=e.StartTime_s(valid); b=e.EndTime_s(valid);
    plot(ax,reshape([a b NaN(size(a))].',[],1), ...
        reshape([k*ones(numel(a),2) NaN(size(a))].',[],1),'-','LineWidth',2);
    bad=q&~valid; plot(ax,e.StartTime_s(bad),k*ones(nnz(bad),1),'rx');
end
yticks(ax,1:height(s)); yticklabels(ax,labels); xlabel(ax,'Profiler time [s; inferred scale]');
ylim(ax,[0.5 height(s)+0.5]);
title(ax,{'Candidate task spans; red x = unpaired/ambiguous start','Stream identities and event interpretation await native validation'}); grid(ax,'on');
figures(2)=figure('Name','Profiler elapsed durations','Visible',options.Visible,'Color','w');
layout=tiledlayout(figures(2),height(s),1);
for k=1:height(s)
    ax=nexttile(layout); q=e.StreamID==s.StreamID(k)&e.SourceID==s.SourceID(k)&e.CpuID==s.CpuID(k);
    plot(ax,e.StartTime_s(q),1000*e.Elapsed_s(q),'.');
    title(ax,labels(k)); xlabel(ax,'Profiler task start time [s; inferred scale]'); ylabel(ax,'Elapsed [ms]'); grid(ax,'on');
end
figures(3)=figure('Name','Profiler overrun candidate events','Visible',options.Visible,'Color','w');
layout=tiledlayout(figures(3),2,1); o=profile.overrunEvents;
ax=nexttile(layout); scatter(ax,o.StartTime_s,ones(height(o),1),12,'filled');
ylabel(ax,'Event occurrence'); xlabel(ax,'Profiler time [s; inferred scale]'); grid(ax,'on');
title(ax,'Code 23 events: overrun interpretation pending native validation');
ax=nexttile(layout); t=sort(o.StartTime_s); stairs(ax,t,(1:numel(t)).');
ylabel(ax,'Cumulative recorded events'); xlabel(ax,'Profiler time [s; inferred scale]'); grid(ax,'on');
figures(4)=figure('Name','Profiler durations and capture quality','Visible',options.Visible,'Color','w');
layout=tiledlayout(figures(4),height(s)+1,1);
for k=1:height(s)
    ax=nexttile(layout); q=e.StreamID==s.StreamID(k)&e.SourceID==s.SourceID(k)&e.CpuID==s.CpuID(k);
    histogram(ax,1000*e.Elapsed_s(q)); title(ax,labels(k)); xlabel(ax,'Observed elapsed [ms]'); ylabel(ax,'Paired spans'); grid(ax,'on');
end
ax=nexttile(layout); bar(ax,[s.ExactPairs,s.UnmatchedEnds,s.StartCount-s.ExactPairs]);
xticks(ax,1:height(s)); xticklabels(ax,labels); ylabel(ax,'Records/pairs');
legend(ax,{'Exact pairs','Unmatched ends','Unpaired starts'},'Location','best'); grid(ax,'on');
names=["task_timeline","task_durations","overrun_events","duration_and_quality"];
for k=1:numel(figures)
    set(figures(k),'Position',[80 60 1400 900],'Color','w');
    allAxes=findall(figures(k),'Type','axes');
    set(allAxes,'Color','w','XColor','k','YColor','k','GridColor',[0.6 0.6 0.6],'FontSize',10);
    set(findall(figures(k),'Type','text'),'Color','k');
    set(findall(figures(k),'Type','legend'),'Color','w','TextColor','k');
    savefig(figures(k),fullfile(outputFolder,names(k)+".fig"));
    exportgraphics(figures(k),fullfile(outputFolder,names(k)+".png"),'Resolution',160);
end
end

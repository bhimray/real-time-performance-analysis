function fig = plotResult(data, kind, options, settings)
%PLOTRESULT Draw one saved-data panel. No solver or replay files are required.
arguments
    data struct
    kind (1,1) string
    options struct
    settings.Title string = ""
    settings.XLabel string = ""
    settings.YLabel string = ""
    settings.RecordID string = ""
    settings.Cap double = NaN
    settings.Variant string = "joint"
    settings.Offset double = 1
    settings.Length double = 1
end
fig = figure('Color','w','Visible',options.Visible,'Position',[80 80 950 520]);
ax = axes(fig);
hold(ax,'on');
grid(ax,'on');
variants = ["optimizer","plant","joint"];
s = data.Summary;
s = s(s.Family == 0 & s.Stratum == "all" & s.Cohort == "binding_same" & s.Label == "primary",:);
d = data.Differences;
d = d(d.Offset == 1 & d.Binding & d.Reference == "same",:);
switch kind
    case "binding"
        b = data.Binding;
        for group = unique(b.Stratum)'
            t = b(b.Family == 0 & b.Stratum == group & b.PriorCap < 200,:);
            plot(ax,t.PriorCap,t.Fraction,'-o','DisplayName',group);
        end
        labels = ["Binding fraction by stratum","Prior SQP cap","Fraction of eligible pairs"];
        ylim(ax,[0 1.05]);
    case "magnitude"
        for v = variants
            t = s(s.Variant == v & s.Offset == 1,:);
            errorbar(ax,t.PriorCap,t.MedianAbs,t.MedianAbs-t.CI_low,t.CI_high-t.MedianAbs, ...
                '-o','DisplayName',v);
        end
        labels = ["Median absolute change with 95% trajectory intervals","Prior SQP cap","SQP iterations"];
    case "signed"
        for v = variants
            t = d(d.Variant == v,:);
            scatter(ax,t.PriorCap,t.Delta,30,'filled','DisplayName',v);
        end
        yline(ax,0,':','HandleVisibility','off');
        labels = ["Signed change in required iterations","Prior SQP cap","Change in SQP iterations"];
    case {"input","speed","distance"}
        names = ["InputDistance","Speed","Distance1"];
        units = ["Scaled input distance","Frozen speed (m/s)","Normalized obstacle distance"];
        j = find(kind == ["input","speed","distance"]);
        delete(ax);
        layout = tiledlayout(fig,2,1);
        for metric = ["DeltaEps0","DeltaIterations"]
            ax = nexttile(layout);
            hold(ax,'on');
            grid(ax,'on');
            for v = variants
                t = d(d.Variant == v,:);
                scatter(ax,t.(names(j)),t.(metric),24,'filled','DisplayName',v);
            end
            if metric == "DeltaEps0"
                ylabel(ax,'Change in initial error');
                title(ax,'Warm-start quality and convergence effort');
                legend(ax,'Location','best');
            end
        end
        labels = ["",units(j),"Change in iterations to convergence"];
    case {"propagation","sustained"}
        if kind == "propagation"
            t = s(s.Length == 1 & s.Variant ~= "plant",:);
            labels = ["Propagation of a single cap intervention","Job offset","Median absolute change"];
        else
            t = s(s.Length > 1 & s.Variant == "joint",:);
            labels = ["Repeated joint interventions","Consecutive capped jobs","Median absolute change"];
        end
        for v = unique(t.Variant)'
            for c = unique(t.PriorCap)'
                part = sortrows(t(t.Variant == v & t.PriorCap == c,:),"Offset");
                plot(ax,part.Offset,part.MedianAbs,'-o','DisplayName',v+" c="+c);
            end
        end
    case "references"
        t = data.Differences;
        t = t(t.Offset == 1 & t.Binding,:);
        for v = variants
            subset = t(t.Variant == v,:);
            caps = unique(subset.PriorCap);
            fraction = arrayfun(@(c) mean(subset.Reference(subset.PriorCap == c & ...
                subset.Reference ~= "unresolved") == "different"),caps);
            plot(ax,caps,fraction,'-o','DisplayName',v);
        end
        labels = ["Changed references among resolved binding comparisons","Prior SQP cap","Fraction"];
    case "curves"
        t = data.Curves;
        t = t(t.RecordID == settings.RecordID & t.Variant == settings.Variant & ...
            t.Offset == settings.Offset & t.Length == settings.Length,:);
        assert(~isempty(t),'Requested curve key is absent.');
        delete(ax);
        layout = tiledlayout(fig,2,1);
        for metric = ["Epsilon","Rdiag"]
            ax = nexttile(layout);
            hold(ax,'on');
            grid(ax,'on');
            for c = unique(t.PriorCap)'
                if isnan(settings.Cap) || ismember(c,[settings.Cap 200])
                    part = t(t.PriorCap == c,:);
                    plot(ax,part.Iteration,part.(metric),'-o','DisplayName',"c="+c);
                end
            end
            if metric == "Epsilon"
                yline(ax,0.01,'--','Target','HandleVisibility','off');
                title(ax,settings.RecordID+" "+settings.Variant+" at k+"+settings.Offset,'Interpreter','none');
                ylabel(ax,'Scaled input error');
            end
        end
        labels = ["","SQP iteration","Maximum residual"];
    otherwise
        error('Unknown S5 plot %s.',kind);
end
custom = [settings.Title settings.XLabel settings.YLabel];
labels(custom ~= "") = custom(custom ~= "");
title(ax,labels(1));
xlabel(ax,labels(2));
ylabel(ax,labels(3));
if ~isempty(ax.Children)
    legend(ax,'Location','best');
else
    text(ax,0.5,0.5,'No eligible pairs','HorizontalAlignment','center');
end
set(findall(fig,'Type','axes'),'FontSize',11,'LineWidth',1);
end

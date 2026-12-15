function figures = plotProcessing(dataset, options)
%PLOTPROCESSING Plot S4 figures from saved data only; no automatic solver/saves.
arguments
    dataset (1,1) struct
    options.Seed (1,1) double = 20261116
end
labels = dataset.Labels;
stream = RandStream('mt19937ar',Seed=options.Seed);
figures = gobjects(0);

%% plot for the accuracy in warm and cold with SQP iterations
for start = ["warm","cold"]
    data = labels(string(labels.start) == start,:);
    chosen = randperm(stream,height(data),min(20,height(data)));
    figures(end+1) = figure(Name="S4 accuracy: "+start); %#ok<AGROW>
    hold on
    for row = chosen
        values = data{row,cellstr("eps_"+string(0:60))};
        positive = isfinite(values) & values > 0;
        semilogy(find(positive)-1,values(positive));
        zerosAt = find(values == 0)-1;
        if ~isempty(zerosAt)
            scatter( ...
                zerosAt, ...
                repmat(1e-12,size(zerosAt)), ...
                20, ...
                'v');
        end
    end
    yline(0.01,'--','target 0.01');
    xlabel('SQP iteration'); 
    ylabel('Scaled first-input error'); grid on
    title("Family 1 "+start+"; zero points marked at 10^{-12}");
    if start == "cold"
        subtitle('Provisional cold-start curves');
    end
end
combined = ecu.s4.processing.joinDescriptors(dataset);
fields = ["vx_mps","obstacle1_distance","current_noninactive_count","prediction_error_norm"];
figures(end+1) = figure(Name="S4 effort versus situation");
tiledlayout(2,2);
for field = fields
    nexttile
    if ~ismember(field,string(combined.Properties.VariableNames))
        text(0.1,0.5,"Missing verified feature: "+field,Interpreter="none");
        axis off
        continue
    end
    valid = isfinite(combined.(field)) & ...
        string(combined.l_needed_status) == "exact" & isfinite(combined.l_needed);
    x = combined.(field)(valid);
    y = combined.l_needed(valid);
    [x,order] = sort(x);
    y = y(order);
    scatter( ...
        x, ...
        y, ...
        12, ...
        'filled'); hold on
    if ~isempty(x)
        plot( ...
            x, ...
            movmedian(y,min(21,numel(y))), ...
            'LineWidth', ...
            1.5);
    end
    xlabel(field,Interpreter="none"); ylabel('Required SQP iterations'); grid on
end
warm = labels(string(labels.start) == "warm",:);
cold = labels(string(labels.start) == "cold",:);
keys = {'instance','recording','k'};
[found,order] = ismember(warm(:,keys),cold(:,keys),'rows');
figures(end+1) = figure(Name="S4 cold versus warm");
scatter( ...
    warm.l_needed(found), ...
    cold.l_needed(order(found)), ...
    18, ...
    'filled');
xlabel('Warm required iterations'); ylabel('Cold required iterations'); grid on
if isfield(dataset,'Traces') && ~isempty(dataset.Traces)
    figures(end+1) = figure(Name="S4 online effort over time");
    traces = dataset.Traces;
    tiledlayout(ceil(min(10,numel(traces))/2),2);
    for index = 1:min(10,numel(traces))
        nexttile
        trace = traces{index};
        [valid, reason] = ecu.s4.plotting.validateRunTrace(trace);
        if ~valid
            text( ...
                0.1, ...
                0.5, ...
                reason, ...
                Interpreter="none");
            axis off
            continue
        end
        plot(trace.Time_s,trace.Iterations); hold on
        changed = [false; any(diff(trace.ActivityState,1,1) ~= 0,2)];
        scatter( ...
            trace.Time_s(changed), ...
            trace.Iterations(changed), ...
            18, ...
            'filled');
        xlabel('Native time (s)'); ylabel('Online SQP iterations'); grid on
    end
end
end

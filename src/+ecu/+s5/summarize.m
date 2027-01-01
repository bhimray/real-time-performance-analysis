function [summary, bootstrap] = summarize(data)
%SUMMARIZE Pair by trajectory, keeping offsets, patterns and both labels separate.
rows = {};
bootstrap = {};
groups = ["PriorCap","Variant","Offset","Length"];
for family = [0 unique(data.Family)']
    for stratum = ["all",unique(data.Stratum)']
        if family ~= 0 && stratum ~= "all"
            continue
        end
        subset = data((family == 0 | data.Family == family) & ...
            (stratum == "all" | data.Stratum == stratum),:);
        [index,keys] = findgroups(subset(:,groups));
        for j = 1:height(keys)
            pairs = subset(index == j,:);
            masks = [true(height(pairs),1),pairs.Binding,pairs.Binding & pairs.Reference == "same"];
            cohorts = ["eligible","binding","binding_same"];
            for c = 1:3
                sample = pairs(masks(:,c),:);
                for suffix = ["","Plus"]
                    status = sample.("Status"+suffix);
                    exact = status == "resolved";
                    d = sample.("Delta"+suffix)(exact);
                    trajectories = sample.Trajectory(exact);
                    [ci,draws] = ecu.s5.bootstrapMedian(abs(d),trajectories);
                    label = "primary";
                    if suffix == "Plus"
                        label = "secondary";
                    end
                    rows(end+1,:) = {family,stratum,keys.PriorCap(j),keys.Variant(j), ...
                        keys.Offset(j),keys.Length(j),cohorts(c),label,height(sample), ...
                        numel(unique(trajectories)),numel(d),nnz(status == "bounded"), ...
                        nnz(status == "unresolved"),nnz(d ~= 0),mean(d < 0), ...
                        middle(abs(d)),ci(1),ci(2),middle(sample.("MinAbs"+suffix)), ...
                        middle(sample.("MaxAbs"+suffix)),nnz(sample.Reference == "different")}; %#ok<AGROW>
                    bootstrap{end+1,1} = draws; %#ok<AGROW>
                end
            end
        end
    end
end
summary = cell2table(rows,VariableNames=["Family","Stratum","PriorCap","Variant","Offset", ...
    "Length","Cohort","Label","Pairs","Trajectories","Resolved","Bounded","Unresolved", ...
    "Nonzero","NegativeFraction","MedianAbs","CI_low","CI_high","LowerMedian","UpperMedian","Different"]);
end

function value = middle(x)
value = NaN;
if ~isempty(x)
    x = sort(x);
    value = x(ceil(numel(x)/2));
end
end

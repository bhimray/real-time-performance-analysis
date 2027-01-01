function [chosen, summary] = selectRecords(candidates, seed)
%SELECTRECORDS Freeze the 8/8/4 draw independently within each family.
assert(numel(unique(candidates.RecordID)) == height(candidates));
stream = RandStream('mt19937ar','Seed',seed);
groups = ["engaged","inactive","control"];
targets = [8 8 4];
chosen = candidates([],:);
counts = {};
for f = unique(candidates.Family)'
    subset = candidates(candidates.Family == f,:);
    picked = subset([],:);
    for j = 1:3
        pool = find(subset.Stratum == groups(j) & subset.Eligible);
        n = min(targets(j),numel(pool));
        if n > 0
            rows = pool(randperm(stream,numel(pool),n));
            picked = [picked; subset(rows,:)]; %#ok<AGROW>
        end
        counts(end+1,:) = {f,groups(j),numel(pool),n,targets(j)-n}; %#ok<AGROW>
    end
    picked.Sustained = false(height(picked),1);
    if height(picked) > 1
        picked.Sustained(randperm(stream,height(picked),floor(height(picked)/2))) = true;
    end
    if isempty(chosen)
        chosen = picked;
    else
        chosen = [chosen; picked]; %#ok<AGROW>
    end
end
summary = cell2table(counts,VariableNames=["Family","Stratum","Available","Selected","Shortfall"]);
end

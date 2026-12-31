function selected = selectRecords(candidates, seed)
%SELECTRECORDS Up to five eligible seeded Family 1 training records, no replacements.
eligible = candidates.Split == "training" & candidates.Instance <= 20 & ...
    candidates.ColdReferenceActive & ... % obstacle/constraints active
    ismember(candidates.ColdReferenceStatus,["resolved","ref_loose"]); % residual: resolved, ref_loose
pool = sortrows(candidates(eligible,:),{'Instance','Recording','k'});
stream = RandStream('mt19937ar',Seed=seed);
order = randperm(stream,height(pool),min(5,height(pool))); % only 5 candidate is selected
selected = pool(order,:); % select the candidate in given order
end

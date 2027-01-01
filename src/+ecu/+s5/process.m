function data = process(options)
%PROCESS Assemble tables using saved evidence only. No solver is loaded.
selection = ecu.s5.readSelection(options);
priorRows = {};
results = {};
curves = {};
issues = {};
anchors = {};
verified = strings(0,1);
progressFile = fullfile(options.Root,"tables","progress.csv");
failed = strings(0,1);
if isfile(progressFile)
    progress = readtable(progressFile,TextType="string");
    failed = progress.RecordID(progress.Status == "failed");
end
for row = 1:height(selection.Records)
    key = selection.Records(row,:);
    file = fullfile(options.Root,"records","F"+key.Family,key.RecordID+".mat");
    if ismember(key.RecordID,failed)
        issues(end+1,:) = {key.RecordID,NaN,"failed (see progress.csv)"}; %#ok<AGROW>
        continue
    end
    if ~isfile(file)
        issues(end+1,:) = {key.RecordID,NaN,"pending"}; %#ok<AGROW>
        continue
    end
    if ~ismember(key.Hash,verified)
        source = fullfile(options.Root,"training",key.Trajectory+".mat");
        assert(string(ecu.io.fileSha256(source)) == key.Hash,'Training evidence changed.');
        verified(end+1) = key.Hash; %#ok<AGROW>
    end
    saved = load(file,'artifact');
    record = saved.artifact;
    assert(isequaln(record.Identity,key),'Record selection mismatch.');
    if record.ExecutionStatus == "cap200 anchor"
        a = record.PriorCaps{1};
        anchors(end+1,:) = {key.RecordID,a.Status,a.Iterations,a.Usable}; %#ok<AGROW>
    end
    if record.ExecutionStatus ~= "complete"
        issues(end+1,:) = {key.RecordID,NaN,record.ExecutionStatus}; %#ok<AGROW>
        continue
    end
    anchor = record.PriorCaps{1};
    common = key(:,["RecordID","Trajectory","Family","Instance","k","Stratum"]);
    common.k = [];
    common.SourceK = key.k;
    for j = 1:numel(record.PriorCaps)
        prior = record.PriorCaps{j};
        distance = norm((prior.Input-anchor.Input)./[9000;9000;6000]);
        base = common;
        base.PriorCap = prior.Cap;
        base.Binding = prior.Binding;
        base.InputDistance = distance;
        detail = table(prior.Iterations,prior.Status,prior.Usable,prior.Input(1), ...
            prior.Input(2),prior.Input(3),anchor.Iterations,VariableNames= ...
            ["Iterations","Status","Usable","Fx","Fy","Mz","AnchorIterations"]);
        priorRows{end+1,1} = [base detail]; %#ok<AGROW>
        if ~prior.Usable
            issues(end+1,:) = {key.RecordID,prior.Cap,"unusable prior"}; %#ok<AGROW>
            continue
        end
        for p = 1:numel(record.Paths{j})
            path = record.Paths{j}{p};
            if path.Termination ~= "running"
                issues(end+1,:) = {key.RecordID,prior.Cap,path.Variant+" length "+path.Length+ ...
                    " ended after "+numel(path.Steps)+" "+path.Termination}; %#ok<AGROW>
            end
            for offset = path.Length:numel(path.Steps)
                step = path.Steps{offset};
                tags = base;
                tags.Variant = path.Variant;
                tags.Length = path.Length;
                tags.Offset = offset;
                tags.PostFailure = step.PostFailure;
                tags.Usable = step.Usable;
                tags.Eps0 = step.Curve.epsilon(1);
                tags.Speed = prior.Job.P(1,1);
                ob = prior.Job.P(10:13,1);
                tags.Distance1 = hypot((prior.Job.X0(1)-ob(2))/ob(3), ...
                    (prior.Job.X0(6)-ob(1))/ob(4));
                results{end+1,1} = [tags step.Label]; %#ok<AGROW>
                trace = step.Curve;
                trace.Properties.VariableNames = ["Iteration","Epsilon","Rdiag","ObstacleState"];
                curves{end+1,1} = [repmat(tags,height(trace),1) trace]; %#ok<AGROW>
            end
        end
    end
end
if isempty(issues)
    issues = cell(0,3);
end
if isempty(anchors)
    anchors = cell(0,4);
end
data.AnchorFailures = cell2table(anchors,VariableNames=["RecordID","Status","Iterations","Usable"]);
ecu.s5.writeTable(data.AnchorFailures,options.Root,"tables","anchor_failures");
data.Exclusions = cell2table(issues,VariableNames=["RecordID","PriorCap","Reason"]);
ecu.s5.writeTable(data.Exclusions, options.Root,"tables","exclusions");
assert(~isempty(results),'No completed evaluations. Check exclusions.csv and progress.csv.');
data.PriorCaps = vertcat(priorRows{:});
data.Interventions = vertcat(results{:});
data.Curves = vertcat(curves{:});
d = ecu.s5.compare(data.Interventions);
data.Differences = d;
data.Propagation = d(d.Length == 1 & d.Variant ~= "plant",:);
data.Sustained = d(d.Length > 1,:);
data.Mismatches = d(d.Reference == "different",:);
data.Negative = d(d.Delta < 0 | d.DeltaPlus < 0,:);
names = ["PriorCaps","Interventions","Curves","Differences","Propagation","Sustained","Mismatches","Negative"];
files = ["prior_cap_results","intervention_results","iteration_curves","paired_differences", ...
    "propagation_results","sustained_results","reference_mismatches","negative_cases"];
for j = 1:numel(names)
    ecu.s5.writeTable(data.(names(j)),options.Root,"tables",files(j));
end
assert(~isempty(d),'No eligible non-anchor pairs.');
[data.Summary, draws] = ecu.s5.summarize(d);
data.Binding = bindingSummary(data.PriorCaps);
ecu.s5.writeTable(data.Binding,options.Root,"statistics","binding_summary");
ecu.s5.writeTable(data.Summary,options.Root,"statistics","coupling_summary");
ecu.s5.writeTable(data.Summary(:,["Family","Stratum","PriorCap","Variant","Offset","Length", ...
    "Cohort","Label","LowerMedian","UpperMedian"]),options.Root,"statistics","conservative_bounds");
bootstrap = struct('Seed',20261116,'Resamples',2000,'Summary',data.Summary,'Draws',{draws});
ecu.s5.checkpoint(fullfile(options.Root,"statistics","bootstrap_results.mat"),bootstrap);
data.Selection = selection;
ecu.s5.checkpoint(fullfile(options.Root,"configuration","campaign.mat"),selection.Identity);
save(fullfile(options.Root,"tables","coupling_dataset.mat"),'-struct','data','-v7.3');
ecu.s5.report(data,options.Root);
end

function out = bindingSummary(t)
% Count unique prior solves before expanding them into repeated variants.
out = table();
for family = [0 unique(t.Family)']
    for stratum = ["all" unique(t.Stratum)']
        if family ~= 0 && stratum ~= "all"
            continue
        end
        for cap = unique(t.PriorCap)'
            mask = t.PriorCap == cap & (family == 0 | t.Family == family) & ...
                (stratum == "all" | t.Stratum == stratum);
            eligible = mask & t.Usable;
            row = table(family,stratum,cap,nnz(mask),nnz(eligible),nnz(t.Binding(eligible)), ...
                mean(t.Binding(eligible)),VariableNames=["Family","Stratum","PriorCap", ...
                "Attempted","Eligible","Binding","Fraction"]);
            out = [out;row]; %#ok<AGROW>
        end
    end
end
end

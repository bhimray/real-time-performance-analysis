function selection = prepare(options)
%PREPARE Enumerate all scheduled snapshots, including missing and terminated jobs.
id = ecu.s5.identity(options);
rows = {};
for f = options.Families
    for r = options.Instances
        name = compose("F%d_%04d",f,r);
        file = fullfile(options.Root,"training",name+".mat");
        hash = "";
        reason = "missing training file";
        steps = {};
        if isfile(file)
            saved = load(file,'artifact');
            assert(isequaln(saved.artifact.Identity,id) && saved.artifact.Name == name, ...
                'Incompatible training snapshot %s.',file);
            steps = saved.artifact.Steps;
            hash = string(ecu.io.fileSha256(file));
            reason = saved.artifact.EndReason;
        end
        for k = 8:8:144
            why = reason;
            group = "unavailable";
            iterations = NaN;
            activity = NaN;
            if numel(steps) >= k+2
                prior = steps{k+1};
                assert(prior.Job.Index == k && steps{k+2}.Job.Index == k+1);
                iterations = prior.Iterations;
                activity = prior.Activity;
                why = "";
                if isempty(prior.Job.InitialIterate)
                    why = "missing warm initialization";
                elseif iterations <= 2
                    group = "control";
                elseif activity == 0
                    group = "inactive";
                elseif ismember(activity,[1 2])
                    group = "engaged";
                else
                    why = "invalid activity";
                end
            end
            rows(end+1,:) = {name+compose("_k%03d",k),f,r,name,k,k*id.Config.Ts, ...
                iterations,activity,group,why == "",why,hash}; %#ok<AGROW>
        end
    end
end
pool = cell2table(rows,VariableNames=["RecordID","Family","Instance","Trajectory","k", ...
    "Time_s","LoggedIterations","ObstacleState","Stratum","Eligible","Reason","Hash"]);
[chosen, summary] = ecu.s5.selectRecords(pool,options.Seed);
selection = struct('Identity',id,'Records',chosen);
file = fullfile(options.Root,"selection","selected_records.mat");
if isfile(file)
    previous = load(file,'artifact');
    assert(isequaln(previous.artifact,selection),'Selection changed. Use a separate campaign folder.');
elseif ~isempty(chosen)
    ecu.s5.checkpoint(file,selection);
end
ecu.s5.writeTable(pool,options.Root,"selection","candidate_records");
ecu.s5.writeTable(chosen,options.Root,"selection","selected_records");
ecu.s5.writeTable(summary,options.Root,"selection","selection_summary");
disp(summary);
end

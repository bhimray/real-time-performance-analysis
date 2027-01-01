function id = identity(options)
%IDENTITY Invalidate checkpoints when experiment, solver or label sources change.
id.Config = controller_config();
id.Scenario = scenario_config();
id.Profile = options.Profile;
id.Seed = options.Seed;
id.Families = options.Families;
id.Instances = options.Instances;
id.Files = strings(0,2);
for group = ["s5","offline_analysis","control","model","scenario"]
    folder = fullfile(ecu.project.root(), "src", "+ecu", "+"+group);
    files = dir(fullfile(folder,"*.m"));
    for i = 1:numel(files)
        name = string(files(i).name);
        if group == "s5" && ~ismember(name,["acquire.m","advance.m","buildJob.m", ...
                "checkPlan.m","experiment.m","prepare.m","propagate.m","selectRecords.m", ...
                "shiftPlan.m","solve.m","solvers.m","variant.m"])
            continue
        end
        id.Files(end+1,:) = [group+"/"+name, ecu.io.fileSha256(fullfile(folder,name))];
    end
end
end

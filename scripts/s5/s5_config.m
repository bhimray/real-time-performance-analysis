function options = s5_config()
%S5_CONFIG Choose one reproducible experiment and its data directory.
options.Root = fullfile(string(ecu.io.dataRoot()), "S5", "paired_interventions");
options.Families = 1;
options.Instances = 1:20;
options.Seed = 20261116;
options.Profile = "reference_mirror";
options.AllowBuild = false;
options.MaximumRecords = Inf;
options.Export = ["pdf","png","fig"];
options.Visible = "off";
end

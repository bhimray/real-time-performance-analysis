function run = load_run(root,runId)
%LOAD_RUN Locate a run by ID and verify its normalized MAT checksum.
arguments
    root (1,1) string
    runId (1,1) string
end
entries = ecu.simulation.catalog(root);
match = find(string(entries.run_id) == runId);
assert(numel(match) == 1,'Run ID missing or duplicated: %s',runId);
folder = string(entries.directory(match));
manifest = jsondecode(fileread(fullfile(folder,'metadata','manifest.json')));
file = fullfile(folder,'data','run.mat');
assert(isfile(file),'Run has no normalized data; inspect its failure manifest.');
assert(strcmp(ecu.simulation.file_hash(char(file)),manifest.mat_sha256), ...
    'Run archive checksum mismatch.');
data = load(file,'run');
run = data.run;
end

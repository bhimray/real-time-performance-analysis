function writeTable(data, root, group, name)
%WRITETABLE Publish a scalar table under the selected experiment.
folder = fullfile(root, group);
if ~isfolder(folder)
    mkdir(folder);
end
writetable(data, fullfile(folder, name+".csv"));
end

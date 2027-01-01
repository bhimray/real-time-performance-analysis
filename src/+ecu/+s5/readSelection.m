function selection = readSelection(options)
%READSELECTION Validate the frozen selection before replay or processing.
saved = load(fullfile(options.Root,"selection","selected_records.mat"),'artifact');
selection = saved.artifact;
assert(isequaln(selection.Identity,ecu.s5.identity(options)), ...
    'S5 source or configuration changed. Use a separate experiment directory.');
end

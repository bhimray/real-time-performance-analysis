function writeCampaignJson(file, value)
%WRITECAMPAIGNJSON Preserve existing requested definitions unless identical.
text = jsonencode(value,PrettyPrint=true);
if isfile(file)
    existing = jsondecode(fileread(file));

    assert(isequaln(existing,jsondecode(text)), ...
        'ecu:automation:ChangedDefinition', 'Existing campaign/instance differs; use a separate named campaign folder.');

    return
end
fid = fopen( ...
    file, ...
    'w', ...
    'n', ...
    'UTF-8');

assert(fid >= 0, 'ecu:automation:JSON', 'Cannot write campaign definition.');

cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',text);
end

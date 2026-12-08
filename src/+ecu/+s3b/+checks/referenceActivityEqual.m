function equal = referenceActivityEqual(left, right)
%REFERENCEACTIVITYEQUAL Compare every actual row identity/state without reclassification.
keys = {'Stage','Name','Side'};
names = [keys {'State'}];
tables = {left,right};
for index = 1:2
    rows = tables{index};

    assert(istable(rows) && ~isempty(rows) && all(ismember(names,rows.Properties.VariableNames)), ...
        'ecu:s3b:CostateActivity','Actual reference row identities and activity states are required.');
    assert(all(ismember(string(rows.State),["inactive","at_bound","violated"])) && ...
        height(unique(rows(:,keys),'rows')) == height(rows), ...
        'ecu:s3b:CostateActivity','Activity rows are unknown or duplicated.');

    rows.Name = string(rows.Name);
    rows.Side = string(rows.Side);
    rows.State = string(rows.State);
    tables{index} = sortrows(rows(:,names),keys);
end
equal = isequaln(tables{1},tables{2});
end

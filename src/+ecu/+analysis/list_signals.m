function available = list_signals(run)
%LIST_SIGNALS Discover signal IDs, units and dimensions without guessing rows.
contract = ecu.simulation.signal_contract(run.config);
ids = string(contract.id);
if isfield(run,'signals')
    ids = string({run.signals.id});
end
rows = struct('id',{},'unit',{},'components',{},'samples',{},'source',{});
for index = 1:numel(ids)
    try
        s = ecu.analysis.get_signal(run,ids(index));
        rows(end+1) = struct('id',s.id,'unit',s.unit, ...
            'components',size(s.values,1),'samples',numel(s.time_s), ...
            'source',s.source); %#ok<AGROW>
    catch
        % list_signals lists available channels, not required/missing ones.
    end
end
available = struct2table(rows);
end

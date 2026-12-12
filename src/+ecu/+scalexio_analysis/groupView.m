function tt = groupView(record,groups)
% Convenience views retain the source clock, names and units.
d=record.channelDictionary;
rows=ismember(d.Group,groups);
if ~any(rows), tt=timetable(); return; end
tags=unique(d.Timetable(rows));
assert(isscalar(tags),'ecu:RecordingGroupClocks', ...
    'The %s view spans multiple clocks. Use the native timetables explicitly.',strjoin(groups,', '));
tt=record.signals.(tags)(:,cellstr(d.SignalName(rows)));
end

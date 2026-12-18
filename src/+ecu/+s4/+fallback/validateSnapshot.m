function validateSnapshot(snapshot)
%VALIDATESNAPSHOT Reject decisions whose recorded evidence changed or vanished.
for row = 1:height(snapshot)
    entry = dir(snapshot.File(row));

    assert(isscalar(entry) && entry.bytes == snapshot.Bytes(row) && ...
        entry.datenum == snapshot.Modified(row), 'ecu:s4:ReferenceChoiceStale', ...
        'Selection/reference/comparison inputs changed; compare the saved results again.');
end
end

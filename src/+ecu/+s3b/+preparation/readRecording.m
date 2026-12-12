function [raw, sourceVariable] = readRecording(input)
    %READRECORDING Load one raw X/Y recording, or accept an already loaded struct.
    sourceVariable = "";
    if isstruct(input)
        raw = input;
    else
        loaded = load(input);
        names = fieldnames(loaded);
        matches = structfun(@(v) isstruct(v) && isscalar(v) && ...
            all(isfield(v, {'X','Y'})), loaded);

        assert(nnz(matches) == 1, 'ecu:s3b:RecordingSchema', ...
            'Expected exactly one scalar ControlDesk X/Y recording.');

        sourceVariable = string(names{matches});
        raw = loaded.(sourceVariable);
    end

    assert(isscalar(raw) && all(isfield(raw, {'X','Y'})), ...
        'ecu:s3b:RecordingSchema', 'Expected a scalar X/Y recording.');
end

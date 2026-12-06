function assertNewFile(file)
    %ASSERTNEWFILE Refuse replacement of an existing scientific output.
    arguments
        file (1,1) string
    end
    assert(~isfile(file), 'ecu:ImmutableOutput', 'Output already exists; create a new run: %s', file);
end

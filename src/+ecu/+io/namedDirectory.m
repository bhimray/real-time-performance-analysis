function folder = namedDirectory(parent, name, options)
%NAMEDDIRECTORY Replace a derived-output folder with a readable recording name.
    arguments
        parent (1,1) string
        name (1,1) string
        options.Inputs string = strings(0,1)
    end
    assert(~isempty(regexp(name,'^[A-Za-z0-9][A-Za-z0-9_.-]*$','once')) && ...
        ~contains(name,".."), 'ecu:OutputName','Invalid output folder name.');
    parent = string(java.io.File(char(parent)).getCanonicalPath());
    folder = fullfile(parent,name);
    resolved = string(java.io.File(char(folder)).getCanonicalPath());
    sameLocation = resolved == folder || (ispc && strcmpi(resolved,folder));
    insideParent = startsWith(resolved,parent + filesep,IgnoreCase=ispc);
    assert(sameLocation && insideParent, ...
        'ecu:UnsafeOutput','Output resolves outside its expected parent.');
    for inputFile = reshape(options.Inputs,1,[])
        source = string(java.io.File(char(inputFile)).getCanonicalPath());
        sameInput = source == resolved || (ispc && strcmpi(source,resolved));
        containsInput = startsWith(source,resolved + filesep,IgnoreCase=ispc);
        assert(~sameInput && ~containsInput, ...
            'ecu:InputInsideOutput','Refusing to replace an output containing an input: %s',source);
    end
    if isfolder(folder)
        rmdir(folder,'s');
    end
    mkdir(folder);
end

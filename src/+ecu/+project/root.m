function folder = root()
    %ROOT Return the source checkout containing this package.
    folder = string(fileparts(fileparts(fileparts(fileparts(mfilename("fullpath"))))));
end

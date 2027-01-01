function data = coupling_process(options)
%COUPLING_PROCESS Assemble saved evidence and compute paired A9.1 statistics.
arguments
    options struct = s5_config()
end
data = runS5("process",options);
end

function progress = coupling_protocol(options)
%COUPLING_PROTOCOL Run prior caps, three variants and both follow-up schedules.
arguments
    options struct = s5_config()
end
progress = runS5("protocol",options);
end

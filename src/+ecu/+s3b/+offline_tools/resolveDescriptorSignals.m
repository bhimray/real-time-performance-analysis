function signals = resolveDescriptorSignals(readable, signals)
%RESOLVEDESCRIPTORSIGNALS Select direct bindings only for the verified direct layout.
% Preserve explicit user maps;
direct = isfield(readable,'horizon') && isfield(readable.horizon,'OutputSource') && ...
    string(readable.horizon.OutputSource) == "direct_sfunction";
if direct && isequaln(signals,ecu.s3b.offline_tools.descriptorSignalMap())
    signals = ecu.s3b.offline_tools.descriptorSignalMap("direct");
end
end

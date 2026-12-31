function validate_record(record, config)
%VALIDATE_RECORD Reject incompatible or incomplete frozen problem inputs.
assert(config.nx==6 && config.nu==3, 'ecu:offline:Formulation', ...
    'This branch requires six-state records. Use the preserved baseline branch for five-state archives.');
validateattributes(record.X0,{'double'},{'size',[config.nx 1],'finite','real'});
validateattributes(record.P,{'double'},{'size',[config.np config.N+1],'finite','real'});
validateattributes(record.WarmX,{'double'},{'size',[config.nx config.N+1],'finite','real'});
validateattributes(record.WarmU,{'double'},{'size',[3 config.N],'finite','real'});
validateattributes(record.LowerBounds,{'double'},{'size',[5 config.N],'finite','real'});
validateattributes(record.UpperBounds,{'double'},{'size',[5 config.N],'finite','real'});
% Preserve inverted recorded bounds: these can be the very failure under study.
% The importer flags them; do not silently clip, swap, or discard the sample.
validateattributes(record.Time_s,{'numeric'},{'scalar','finite','real'});
end

function data = import_data(input, config)
%IMPORT_DATA Import a READABLE SCALEXIO record (NOT RAW BUT PROCESSSED),
% legacy run, or canonical data.
% input may be a MAT filename or an already loaded scalar structure.
% SCALEXIO needs the configuration used to generate its solver, explicitly.
arguments
    input
    config struct = struct()
end
source = "in-memory structure";
if isstruct(input) && isfield(input,'sourceFile') && strlength(string(input.sourceFile))>0
    source=string(input.sourceFile);
end
% to get data from the table, and table name can be :- record, run, data so
% it identifies and get the input data
if ischar(input) || isstring(input)
    source = string(input);
    loaded = load(source);
    if isfield(loaded,'record')
        input = loaded.record;
    elseif isfield(loaded,'run')
        input = loaded.run;
    elseif isfield(loaded,'data')
        input = loaded.data;
    else
        error('ecu:offline:Input','Expected record, run, or data in MAT file.');
    end
end
assert(isstruct(input) && isscalar(input),'Input must be a scalar structure.');
% if input doesn't have Records table it will import the raw data.
if isfield(input,'Records') && isfield(input,'Config')
    data = input;
    if isfield(input,'Source'), source=string(input.Source); end
elseif isfield(input,'horizon') % horizon is the fields inside the readable table
    assert(~isempty(fieldnames(config)), ...
        'Pass Config from the five-state solver used for this capture.');
    %% that means, input: is raw data and it will process the raw data and return it
    data = ecu.offline_analysis.import_scalexio(input,config);
elseif isfield(input,'instances') && isfield(input,'log')
    data = ecu.offline_analysis.import_matlab_run(input);
else
    error('ecu:offline:Input','Unsupported input structure.');
end
data.Source = source;
assert(data.Config.nx==6, 'ecu:offline:Formulation', ...
    'Six-state normalized formulation required; historical five-state data stays on the baseline branch.');
for k = 1:numel(data.Records) % after processing the data, it is recorded in Records table
    ecu.offline_analysis.validate_record(data.Records(k),data.Config); % validate data matches config file
end
end

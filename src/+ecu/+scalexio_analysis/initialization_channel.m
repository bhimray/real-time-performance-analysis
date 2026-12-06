function [field, element, source] = initialization_channel(rawName, rawPath)
%INITIALIZATION_CHANNEL Identify initialization telemetry without renaming raw data.
% Handles named telemetry blocks and direct acados-solver/S-Function Out17..22.
% Recorder array-element indices are zero based; no flattening order is changed.
fields=["pi_before_solve","lam_before_solve","sl_before_solve","su_before_solve","pi_after_solve","lam_after_solve"];
field=""; element=NaN; source="";
path=lower(replace(string(rawPath),string(char(92)),"/"));
raw=lower(string(rawName));
index=regexp(char(raw),'\[(\d+)\]$','tokens','once');
if isempty(index), return; end
element=str2double(index{1});
for k=1:numel(fields)
    if endsWith(path,"/telemetry_unwrapped/"+fields(k)) && startsWith(raw,"out1[")
        field=fields(k); source="named telemetry"; return;
    end
end
% Restrict port-number interpretation to the solver S-function block.
block=regexp(char(path),'(?:^|/)acados[-_]solver/s[-_ ]?function(?:/out(17|18|19|20|21|22))?$','tokens','once');
if isempty(block)
    % A group with an optional capture can return empty tokens despite matching.
    if isempty(regexp(char(path),'(?:^|/)acados[-_]solver/s[-_ ]?function$','once')), return; end
    port=[];
else
    port=str2double(block{1});
end
if isempty(port) || isnan(port)
    label=regexp(char(raw),'^out(17|18|19|20|21|22)\[','tokens','once');
    if isempty(label), return; end
    port=str2double(label{1});
end
field=fields(port-16); source="S-function output";
end

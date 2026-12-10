function patchCap(file)
%PATCHCAP Apply A14 rounding/clamping only to a dedicated generated Gate file.
text = fileread(file);

assert(contains(text,'eo_gate_timing'), 'ecu:s4:CapScope', 'Only patch dedicated generated Gate timing code.');

pattern = 'if \(!isfinite\(ecu_requested_cap\)[\s\S]*?int ecu_iteration_cap = \(int\) ecu_requested_cap;';
replacement = sprintf(['if (!isfinite(ecu_requested_cap)) {\n' ...
    '    ssSetErrorStatus(S, "Gate cap must be finite."); return;\n}\n' ...
    'double gate_cap = round(ecu_requested_cap);\n' ...
    'if (gate_cap < 1.0) gate_cap = 1.0;\n' ...
    'if (gate_cap > 200.0) gate_cap = 200.0;\n' ...
    'int ecu_iteration_cap = (int) gate_cap;']);
if contains(text,'double gate_cap = round(ecu_requested_cap);')
    return
end

assert(isscalar(regexp(text,pattern,'match')), ...
    'ecu:s4:CapTemplate', 'Expected current maintained cap template exactly once; no blind patch applied.');

text = regexprep(text,pattern,replacement);
fid = fopen(file,'w');

assert(fid >= 0, 'ecu:s4:CapWrite', 'Cannot write dedicated generated cap file.');

cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s',text);
end

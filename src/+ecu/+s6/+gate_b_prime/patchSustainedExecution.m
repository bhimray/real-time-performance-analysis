function code = patchSustainedExecution(code)
%PATCHSUSTAINEDEXECUTION Transform only a renamed timing wrapper in memory.
name = 'eo_gate_sustained_min_target';
assert(contains(code, ['#define S_FUNCTION_NAME acados_solver_sfunction_' name]) && ...
    contains(code, 'ssSetNumInputPorts(S, 17)') && contains(code, 'ssSetNumOutputPorts(S, 27)'));
reset = [name '_acados_reset(capsule, 1)'];
assert(count(code, reset) == 2 && count(code, [name '_acados_solve(capsule)']) == 1);
% Remove the stock second reset. Reset before loading any record fields.
stock = ['// reset_solver\s+in_sign = ssGetInputPortRealSignalPtrs\(S, 7\);' ...
    '\s+double reset = \(double\)\(\*in_sign\[0\]\);\s+if \(reset\)\s*\{\s*' ...
    regexptranslate('escape',reset) ';\s*\}'];
assert(isscalar(regexp(code, stock, 'start')), 'Unexpected stock reset block.');
code = regexprep(code, stock, '/* Reset already completed before record load. */');
guard = 'if (run_reset != 0.0 || run_enable == 0.0)';
assert(count(code, guard) == 1);
code = strrep(code, guard, '/* Gate B: reset every enabled hit, including reset-only commands. */');
tail = 'return;\s*\}\s*/\* go through inputs \*/';
assert(isscalar(regexp(code, tail, 'start')));
code = regexprep(code, tail, ['if (run_enable == 0.0) return;' newline '    }' newline]);
code = strrep(code, 'Reset/ready never calls the NLP solver', 'Reset-only mode never calls the NLP solver');
assert(count(code, '#define SAMPLINGTIME 0.05') == 1);
code = strrep(code, '#define SAMPLINGTIME 0.05', '#define SAMPLINGTIME INHERITED_SAMPLE_TIME');
assert(count(code, reset) == 1 && ~contains(code,'eo_gate_timing_min_target'));
end

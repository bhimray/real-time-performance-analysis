function result = testVariant(kind)
    %TESTVARIANT Specify isolated test variants without mutating the online or reference configuration.
    result = struct('Kind', string(kind), 'Options', struct(), 'ConfigOverrides', struct());
    switch string(kind)
        case "timeout"
            result.Options = struct('timeout_max_time', 0.002, 'timeout_heuristic', 'ZERO');
        case "cost"
            result.Options = struct('qp_solver_cond_N', 1);
            result.ConfigOverrides = struct('N', 1, 'cond_N', 1, 'ZeroTerminalWeight', true);
        case "no_regularize"
            result.Options = struct('regularize_method', 'NO_REGULARIZE');
        otherwise
            error('ecu:s3b:Variant', 'Unknown isolated test variant.');
    end
    result.ExecutionNote = "Apply to a separate generated test solver only; verify installed API before building.";
end

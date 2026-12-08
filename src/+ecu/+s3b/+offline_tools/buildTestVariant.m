function result = buildTestVariant(kind, factory, options)
    %BUILDTESTVARIANT Invoke an explicit installed-version builder; never guess unsupported acados properties.
    arguments
        kind (1,1) string
        factory
        options.AllowBuild (1,1) logical = false
        options.Config (1,1) struct = struct()
        options.ProjectRoot (1,1) string = ecu.project.root()
    end
    result = ecu.s3b.support.newResult("test_variant", struct(), strings(0,1));
    result.Measurements = ecu.s3b.offline_tools.testVariant(kind);
    result.Status = "blocked";
    result.Reason = "Explicitly authorize a dedicated build with matching archived config or a verified custom factory.";
    if options.AllowBuild

        if isempty(factory)

            assert(~isempty(fieldnames(options.Config)), 'ecu:s3b:VariantConfig', ...
                'Pass the archived matching config for a dedicated build.');

            result.Solver = ecu.offline_analysis.create_solver(options.Config, ...
                options.ProjectRoot, "test_" + kind);
        else

            assert(isa(factory, 'function_handle'), 'ecu:s3b:Factory', 'Supply a verified test-solver factory.');

            result.Solver = factory(result.Measurements);
        end
        result.Status = "inspected";
        result.Reason = "Dedicated factory invoked; test measurements are still required.";
    end
end

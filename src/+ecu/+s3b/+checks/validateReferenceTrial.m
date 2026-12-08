function candidate = validateReferenceTrial(trial, profile)
%VALIDATEREFERENCETRIAL Verify actual settings across every saved reference attempt.
candidate = [];
settings = [];
for name = ["Reference","FromStart","Continuation"]
    if isfield(trial,name) && isstruct(trial.(name)) && isscalar(trial.(name))
        attempt = trial.(name);

        assert(isfield(attempt,'SolverOptions'),'ecu:s3b:ReferenceOptions', ...
            'A saved reference attempt has no actual solver options.');

        ecu.s3b.offline_tools.validateReferenceOptions(attempt.SolverOptions,profile);
        if ~isempty(settings)

            assert(isequaln(settings,attempt.SolverOptions),'ecu:s3b:ReferenceOptions', ...
                'Attempts in one reference result use different settings.');
        end
        settings = attempt.SolverOptions;
        if isempty(candidate)
            candidate = attempt;
        end
    end
end

assert(~isempty(candidate),'ecu:s3b:ReferenceAttempt', ...
    'No saved attempted reference with verified options is available.');
end

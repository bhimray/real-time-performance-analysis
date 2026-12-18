function result = runCase(scenario, driver, options)
    %RUNCASE Execute one injected scenario against the supplied wrapper and retain its actual trace.
    arguments
        scenario (1,1) struct
        driver
        options.AllowExecution (1,1) logical = false
        options.OutputFolder (1,1) string = ""
    end
    result = ecu.s3b.support.newResult("failure_" + scenario.CaseId, struct(), strings(0,1));
    result.CaseId = scenario.CaseId;
    result.Status = "blocked";
    result.Reason = "A real-wrapper driver, observed policy identity and explicit execution are required.";
    if ~options.AllowExecution
        return
    end

    assert(isa(driver, 'function_handle'), 'ecu:s3b:FailureDriver', 'Pass the actual wrapper harness.');

    try
        observed = driver(scenario, @(candidate, job) ecu.s3b.failure_tests.injectCandidate(candidate, job, scenario));
    catch exception
        result.Status = "blocked";
        result.Reason = "Wrapper driver failed: " + string(exception.identifier) + ": " + string(exception.message);
        result.Measurements.Error = result.Reason;
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end
    required = {'Trace','PolicyIdentity','Kind'};

    assert(all(isfield(observed, required)), 'ecu:s3b:FailureTrace', 'Driver must identify policy and trace kind.');

    t = observed.Trace;
    columns = {'Job','RawStatus','Called','CandidateExists','FiniteOk','BoxOk', ...
        'Usable','AppliedInput','InputSource','PostFailure'};

    assert(istable(t) && all(ismember(columns, t.Properties.VariableNames)), ...
        'ecu:s3b:FailureTrace', 'Missing per-job trace columns.');

    selected = ismember(t.Job, scenario.InjectedJobs);
    complete = nnz(selected) == numel(scenario.InjectedJobs) && strlength(string(observed.PolicyIdentity)) > 0;
    passed = true;
    switch scenario.Expectation
        case "accept"
            passed = all(t.Usable(selected) & t.Called(selected) & t.CandidateExists(selected) & ...
                t.FiniteOk(selected) & t.BoxOk(selected));
        case "initial"
            row = find(t.Job == 1, 1);
            passed = ~isempty(row) && isequaln(t.AppliedInput(row,:), scenario.InitialInput(:).') && ...
                all(~t.Usable(selected)) && all(string(t.InputSource(row)) == "initial");
        case "sequence"
            needed = {'WarmStartBaseJob','ShiftStages'};
            complete = complete && all(ismember(needed, t.Properties.VariableNames));
            base = find(t.Job == 40, 1); next = find(t.Job == 43, 1); resume = find(t.Job == 44, 1);
            if complete && ~isempty(base) && ~isempty(next) && ~isempty(resume)
                held = ismember(t.Job, [41 42 43]);
                passed = nnz(held) == 3 && all(~t.Usable(selected)) && ...
                    all(t.AppliedInput(held,:) == t.AppliedInput(base,:), 'all') && ...
                    t.WarmStartBaseJob(next) == 39 && t.ShiftStages(next) == 4 && ...
                    string(t.InputSource(resume)) == "usable";
            else
                complete = false;
            end
        otherwise
            passed = all(~t.Usable(selected));
    end
    if scenario.CaseId == "04"
        passed = passed && all(~t.FiniteOk(selected));
    elseif scenario.CaseId == "05"
        passed = passed && all(~t.BoxOk(selected));
    end
    if scenario.Expectation == "reject"
        before = find(t.Job == scenario.InjectedJobs(1), 1);
        after = find(t.Job == scenario.InjectedJobs(1) + 1, 1);
        complete = complete && ~isempty(before) && ~isempty(after);
        if complete
            passed = passed && isequaln(t.AppliedInput(before,:), t.AppliedInput(after,:)) && ...
                ismember(string(t.InputSource(after)), ["held","initial"]);
        end
    end
    if scenario.CaseId == "06"
        passed = passed && all(~t.Called(selected) & ~t.CandidateExists(selected));
    else
        passed = passed && all(t.RawStatus(selected) == scenario.RawStatus);
    end
    if ~ismember(scenario.Expectation, "accept") && any(selected)
        first = min(t.Job(selected));
        passed = passed && all(t.PostFailure(t.Job > first));
    end
    if scenario.CaseId == "03"
        complete = complete && ismember('Overrun_s', t.Properties.VariableNames);
        if complete
            passed = passed && all(isfinite(t.Overrun_s(selected)) & t.Overrun_s(selected) >= 0);
        end
    end
    result.Measurements = observed;
    complete = complete && string(observed.Kind) == "target_wrapper_trace";
    result = ecu.s3b.support.verdict(result, passed, complete, ...
        'The recorded wrapper, not a replacement policy, is assessed; synthetic traces cannot certify the target.');
    result = ecu.s3b.support.publish(result, options.OutputFolder);
end

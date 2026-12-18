function result = injectCandidate(candidate, job, scenario)
    %INJECTCANDIDATE Apply a declared test hook to a real wrapper candidate, not to its acceptance verdict.
    result = candidate;
    if ~ismember(job, scenario.InjectedJobs)
        return
    end
    result.RawStatus = scenario.RawStatus;
    if scenario.CaseId == "06"
        result.Called = false;
        result.CandidateExists = false;
    elseif scenario.CaseId == "04"
        result.Plan(1) = NaN;
    elseif scenario.CaseId == "05"
        result.FirstInput(1) = scenario.InputUpperBounds(1) + ...
            max(1, abs(scenario.InputUpperBounds(1)));
        result.Plan(1) = result.FirstInput(1);
    end
end

function result = newResult(id, evidence, required)
    %NEWRESULT Initialize an evidence-bearing objective result, never a default pass.
    result = struct('CheckId', string(id), 'Status', "blocked", ...
        'Reason', "Missing measurement evidence.", 'Measurements', struct(), ...
        'Provenance', struct(), 'OutputFile', "");
    if isstruct(evidence) && isscalar(evidence)
        if isfield(evidence, 'Provenance')
            result.Provenance = evidence.Provenance;
        end
        missing = required(~isfield(evidence, required));
        if isempty(missing)
            result.Status = "unverified";
            result.Reason = "Measurements present; evaluation pending.";
        else
            result.Reason = "Missing: " + strjoin(missing, ", ");
        end
    end
end

function result = requirePrepared(preparation, records)
    %REQUIREPREPARED Require explicit prepared boundaries, without a clock-alignment gate.
    result=false;
    if ~isstruct(preparation) || ~all(isfield(preparation,{'Status','Boundaries'})) || ...
            preparation.Status~="prepared" || isempty(preparation.Boundaries) || isempty(records)
        return
    end
    w=preparation.Boundaries;
    result=true;
    for k=1:numel(records)
        time=records(k).Time_s;
        result=result && isfinite(time) && any(time>=w.RunningStart_s & time<=w.StoppingEnd_s);
    end
end

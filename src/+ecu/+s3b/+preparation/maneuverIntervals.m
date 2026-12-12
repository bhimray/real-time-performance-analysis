function intervals = maneuverIntervals(time, state, runningState, stoppingState)
    %MANEUVERINTERVALS Include Running and its following complete recorded Stopping segment.
    time = time(:); state = state(:);

    assert(~isempty(time) && numel(time)==numel(state) && ...
        all(isfinite(time)) && all(diff(time)>0) && all(isfinite(state)), ...
        'ecu:s3b:ManeuverClock','State samples require finite, increasing timestamps.');

    active = state == runningState;
    first = find(diff([false;active]) == 1);
    last = find(diff([active;false]) == -1);

    assert(~isempty(first), 'ecu:s3b:MissingRunning', 'No Running state was recorded.');

    stopFirst = last + 1; stopLast = zeros(size(last)); exitObserved = false(size(last));
    for k=1:numel(first)

        assert(stopFirst(k)<=numel(state) && state(stopFirst(k))==stoppingState, ...
            'ecu:s3b:MissingStopping', ...
            'Running event %d has no following Stopping state. Abort preparation and revise the plan.',k);

        next = find(state(stopFirst(k):end)~=stoppingState,1);
        if isempty(next)
            stopLast(k)=numel(state);
        else
            stopLast(k)=stopFirst(k)+next-2;
            exitObserved(k)=true;
        end
    end
    intervals=table((1:numel(first)).',first,last,stopFirst,stopLast, ...
        time(first),time(stopFirst),time(stopLast),first==1,exitObserved, ...
        'VariableNames',{'ManeuverIndex','FirstRunningSourceRow','LastRunningSourceRow', ...
        'FirstStoppingSourceRow','LastStoppingSourceRow','RunningStart_s', ...
        'StoppingStart_s','StoppingEnd_s','RunningAtCaptureStart','StoppingExitObserved'});
end

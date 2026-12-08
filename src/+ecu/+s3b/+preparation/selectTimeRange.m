function view = selectTimeRange(input, options)
    %SELECTTIMERANGE Select all/maneuver/task2/custom data without altering the full file.
    arguments
        input
        options.TimeMode (1,1) string {mustBeMember(options.TimeMode,["all","maneuver","task2","custom"])} = "all"
        options.ManeuverIndex (1,1) double {mustBeInteger,mustBePositive} = 1
        options.TimeRange_s (1,2) double = [-Inf Inf]
    end
    record=input;
    if ~isstruct(record)
        saved=load(input,'record');

        assert(isfield(saved,'record'),'ecu:s3b:ReadableFile','Expected a saved readable record.');

        record=saved.record;
    end

    assert(~isfield(record,'selection'),'ecu:s3b:NestedSelection', ...
        'Select from the full prepared record, not from an already selected view.');

    switch options.TimeMode
        case "all"
            view=record;
            return
        case "custom"
            bounds=options.TimeRange_s;

            assert(all(isfinite(bounds)) && bounds(1)<=bounds(2), ...
                'ecu:s3b:TimeRange','Custom native-time bounds must be finite and ordered.');

        case "maneuver"
            windows=record.preparation.Boundaries;

            assert(options.ManeuverIndex<=height(windows),'ecu:s3b:ManeuverIndex','Maneuver does not exist.');

            w=windows(options.ManeuverIndex,:);
            bounds=[w.RunningStart_s w.StoppingEnd_s];
        case "task2"
            task=record.preparation.Task2Boundaries;

            assert(options.ManeuverIndex<=height(task),'ecu:s3b:ManeuverIndex','Maneuver does not exist.');

            t=task(options.ManeuverIndex,:);
            bounds=[t.FirstTime_s t.LastTime_s];

            assert(all(isfinite(bounds)),'ecu:s3b:Task2Coverage','No Task 2 samples exist in this maneuver.');
    end
    view=ecu.s3b.preparation.sliceNativeRecord(record,bounds,bounds(1));
    view.selection.TimeMode=options.TimeMode;
    view.selection.ManeuverIndex=options.ManeuverIndex;
end

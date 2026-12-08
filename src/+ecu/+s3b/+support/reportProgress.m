function reportProgress(label, completed, total, options)
%REPORTPROGRESS Print bounded updates at startup, completion and roughly 5% steps.
arguments
    label (1,1) string
    completed (1,1) double {mustBeNonnegative}
    total (1,1) double {mustBeNonnegative}
    options.Message (1,1) string = ""
end
interval = max(1,ceil(total/20));
if completed ~= 0 && completed ~= total && mod(completed,interval) ~= 0
    return
end
percent = 100*completed/max(total,1);
fprintf( ...
    '[%s] %d/%d (%.0f%%) | %s\n', ...
    label, ...
    completed, ...
    total, ...
    percent, ...
    options.Message);
end

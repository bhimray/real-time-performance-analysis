function result = runWithProgress(name, operation)
%RUNWITHPROGRESS Announce one run and delegate its compact completion summary.
arguments
    name (1,1) string
    operation (1,1) function_handle
end
fprintf('\n=== %s: starting ===\n',name);
started = tic;
try
    result = operation();
catch exception
    fprintf( ...
        2, ...
        '[%s] stopped after %.1f s: %s\n', ...
        name, ...
        toc(started), ...
        exception.message);
    rethrow(exception)
end
ecu.s3b.support.reportRunSummary(name,result,toc(started));
end

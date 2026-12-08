function result = refinement(z, solver, options)
    %REFINEMENT Refine one complete offline iterate using the existing pinned reference routine.
    arguments
        z (1,1) struct
        solver
        options.AllowSolverExecution (1,1) logical = false
        options.OutputFolder (1,1) string = ""
    end
    result = ecu.s3b.support.newResult("refinement", struct(), strings(0,1));
    result.Status = "blocked";
    result.Reason = "Enable execution only for an already verified frozen problem and dedicated reference solver.";
    if options.AllowSolverExecution
        result.Measurements = ecu.offline_analysis.refine(z, solver);
        result.Status = "inspected";
        result.Reason = "Existing refinement result retained without changing acceptance calculations.";
    end
    result = ecu.s3b.support.saveStudy(result, options.OutputFolder);
end

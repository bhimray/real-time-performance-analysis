function record = experiment(row, training, handles, file, record)
%EXPERIMENT Evaluate a frozen sample, resuming at completed cap boundaries.
previous = training.Steps{row.k+1};
next = training.Steps{row.k+2};
cfg = handles.Config;
if isempty(record)
    record.Identity = row;
    record.ExecutionStatus = "partial";
    record.PriorCaps = {};
    record.Paths = {};
end
caps = [200 1 2 4 8 16];
for i = numel(record.PriorCaps)+1:numel(caps)
    prior = ecu.s5.solve(previous.Job,caps(i),false,handles);
    paths = {};
    if i == 1
        anchor = prior;
        if anchor.Status ~= 0 || ~anchor.Usable
            record.PriorCaps = {anchor};
            record.ExecutionStatus = "cap200 anchor";
            return
        end
        ecu.s5.checkPlan(anchor.Plan,previous.Plan,cfg);
        assert(anchor.Iterations == previous.Iterations,'Anchor iteration count changed.');
    else
        anchor = record.PriorCaps{1};
    end
    prior.Binding = anchor.Iterations > prior.Cap;
    if prior.Usable
        if ~prior.Binding
            ecu.s5.checkPlan(prior.Plan,anchor.Plan,cfg);
        end
        for v = ["optimizer","plant","joint"]
            path = ecu.s5.propagate(next,prior,anchor,v,1,handles);
            if i == 1 && v == "joint"
                baseline = path.Steps{1};
                assert(isequaln(baseline.Job,next.Job) && isequaln(baseline.Label,next.Label), ...
                    'Joint anchor did not reproduce the independent k+1 label.');
                ecu.s5.checkPlan(baseline.Plan,next.Plan,cfg);
            end
            paths{end+1} = path; %#ok<AGROW>
        end
        if row.Sustained
            for count = 2:3
                paths{end+1} = ecu.s5.propagate(next,prior,anchor,"joint",count,handles); %#ok<AGROW>
            end
        end
    end
    record.PriorCaps{i} = prior;
    record.Paths{i} = paths;
    ecu.s5.checkpoint(file,record);
end
record.ExecutionStatus = "complete";
end

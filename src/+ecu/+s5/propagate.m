function path = propagate(next, prior, anchor, variant, lengthCapped, handles)
%PROPAGATE Restore logged k+1 once, then evolve this variant independently.
[scene, memory] = ecu.s5.variant(next.Scene,prior,anchor,variant);
path.Variant = variant;
path.Length = lengthCapped;
path.Steps = {};
path.Termination = "running";
path.Held = false;
last = 3;
if variant == "plant"
    last = 1;
elseif lengthCapped > 1
    last = lengthCapped;
end
for offset = 1:last
    job = ecu.s5.buildJob(scene,memory,handles.Config);
    if offset == 1
        assert(isequaln(job.P([1 10:17],:),next.Job.P([1 10:17],:)) && ...
            isequaln(job.LowerBounds,next.Job.LowerBounds) && ...
            isequaln(job.UpperBounds,next.Job.UpperBounds), 'Immediate scene changed.');
    end
    evaluate = offset >= lengthCapped;
    cap = prior.Cap;
    if evaluate
        cap = 200;
    end
    step = ecu.s5.solve(job,cap,evaluate,handles);
    step.Scene = scene;
    step.PostFailure = path.Held;
    path.Steps{offset} = step;
    path.Held = path.Held || ~step.Usable;
    if offset == last
        break
    end
    % Apply this job's result only after advancing the current interval.
    [scene,path.Termination] = ecu.s5.advance(scene,handles.Config);
    if path.Termination ~= "running"
        break
    end
    if step.Usable
        scene.Applied = step.Input;
        memory = struct('Base',job.Index,'Plan',step.Plan);
    end
end
end

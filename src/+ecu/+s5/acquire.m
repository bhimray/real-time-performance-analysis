function acquire(options, handles)
%ACQUIRE Collect fresh delayed desktop training histories, one MAT per trajectory.
% Every saved step contains the frozen job, plant sample and returned plan.
id = ecu.s5.identity(options);
cfg = handles.Config;
assert(isequaln(cfg,id.Config));
for f = options.Families
    for r = options.Instances
        name = compose("F%d_%04d", f, r);
        file = fullfile(options.Root,"training",name+".mat");
        if isfile(file)
            saved = load(file,'artifact');
            assert(isequaln(saved.artifact.Identity,id), 'Incompatible training file %s.', file);
            continue
        end
        fprintf('Collecting %s\n', name);
        instance = ecu.scenario.gen_instance(f,r);
        scene.Instance = instance;
        scene.State = [instance.ego.initial_state; instance.ego.initial_longitudinal_speed_mps; ...
            instance.ego.initial_station_m];
        scene.K = 0;
        p = ecu.scenario.prepare_horizon(instance,0,scene.State(7),scene.State(6),[],cfg);
        scene.Applied = ecu.control.feedforward(p(:,1),cfg);
        assert(all(isfinite(scene.Applied) & scene.Applied >= cfg.lbu & scene.Applied <= cfg.ubu));
        memory = [];
        run.Identity = id;
        run.Name = name;
        run.Steps = {};
        run.EndReason = "running";
        postFailure = false;
        while scene.K < 160 && run.EndReason == "running"
            job = ecu.s5.buildJob(scene, memory, cfg);
            % Independently label baseline jobs that will validate k+1 replays.
            label = ismember(scene.K,9:8:145);
            step = ecu.s5.solve(job,200,label,handles);
            step.Scene = scene;
            step.PostFailure = postFailure;
            run.Steps{end+1} = step;
            [scene, run.EndReason] = ecu.s5.advance(scene,cfg);
            if step.Usable
                memory = struct('Plan',step.Plan,'Base',job.Index);
                scene.Applied = step.Input;
            else
                postFailure = true;
            end
        end
        ecu.s5.checkpoint(file, run);
    end
end
end

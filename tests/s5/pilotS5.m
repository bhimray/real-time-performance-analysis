function [options, progress] = pilotS5(handles)
%PILOTS5 Run one real ten-sample desktop fixture in a fresh temporary folder.
options = s5_config();
options.Root = string(tempname);
options.Instances = 1;
cfg = handles.Config;
instance = ecu.scenario.gen_instance(1,1);
scene.Instance = instance;
scene.State = [instance.ego.initial_state;instance.ego.initial_longitudinal_speed_mps;0];
scene.K = 0;
scene.Applied = zeros(3,1);
memory = [];
training.Name = "F1_0001";
training.Identity = ecu.s5.identity(options);
training.EndReason = "pilot cutoff";
for k = 0:9
    job = ecu.s5.buildJob(scene,memory,cfg);
    step = ecu.s5.solve(job,200,k == 9,handles);
    step.Scene = scene;
    training.Steps{k+1} = step;
    [scene,reason] = ecu.s5.advance(scene,cfg);
    assert(reason == "running" && step.Usable);
    scene.Applied = step.Input;
    memory = struct('Plan',step.Plan,'Base',k);
end
ecu.s5.checkpoint(fullfile(options.Root,"training","F1_0001.mat"),training);
selection = ecu.s5.prepare(options);
assert(height(selection.Records) == 1);
progress = ecu.s5.runBatch(options,handles);
disp(progress);
end

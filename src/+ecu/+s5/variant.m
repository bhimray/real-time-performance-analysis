function [scene, memory] = variant(scene, prior, anchor, variant)
%VARIANT Intervene separately on the physical input and inherited plan.
assert(ismember(variant,["optimizer","plant","joint"]));
scene.Applied = prior.Input;
if variant == "optimizer"
    scene.Applied = anchor.Input;
end
memory.Base = scene.K-1;
memory.Plan = prior.Plan;
if variant == "plant"
    memory.Plan = anchor.Plan;
end
end

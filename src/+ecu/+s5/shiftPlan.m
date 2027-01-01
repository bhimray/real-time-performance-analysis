function plan = shiftPlan(plan, age, launch)
%SHIFTPLAN Shift complete stage cells in solver units using A6 block layouts.
validateattributes(age, {'double'}, {'scalar','integer','positive','finite'});
n = numel(plan.u);
for step = 1:age
    plan.x(1:n) = plan.x(2:n+1);
    plan.u(1:n-1) = plan.u(2:n);
    plan.pi(1:n-1) = plan.pi(2:n);
    % acados orders lower then upper multipliers, with input bounds first.
    % Each half has inputs, state equalities (stage 0 only), h and soft bounds.
    m0 = numel(plan.lam{1}) / 2;
    m1 = numel(plan.lam{2}) / 2;
    assert(m0 == 19 && m1 == 13, 'Unexpected six-state multiplier layout.');
    plan.lam{1}([1:3,m0+(1:3)]) = plan.lam{2}([1:3,m1+(1:3)]);
    for field = ["lam","sl","su"]
        plan.(field)(2:n-1) = plan.(field)(3:n);
    end
end
plan.x{1} = launch;
end

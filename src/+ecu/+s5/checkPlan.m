function checkPlan(a, b, cfg)
%CHECKPLAN A9.1 elementwise equality, with inputs already normalized.
for field = ["x","u","z","pi","lam","sl","su"]
    for i = 1:numel(a.(field))
        left = a.(field){i};
        right = b.(field){i};
        if field == "x"
            left = left ./ cfg.state_scale;
            right = right ./ cfg.state_scale;
        end
        assert(isequal(size(left),size(right)) && ...
            all(abs(left-right) <= 1e-9*(1+max(abs(left),abs(right))), 'all'), ...
            'ecu:s5:Replay','Replay mismatch in %s at stage %d.',field,i-1);
    end
end
end

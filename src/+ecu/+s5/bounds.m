function [delta,status,lo,hi] = bounds(a,sa,b,sb,minimum)
%BOUNDS Subtract possible integer hitting-count intervals without imputation.
delta = NaN;
status = "unresolved";
if sa == "exact" && sb == "exact"
    delta = a-b;
    status = "resolved";
elseif (sa == "exact" && sb == "lower_bound") || (sb == "exact" && sa == "lower_bound")
    status = "bounded";
end
[al,au] = interval(a,sa,minimum);
[bl,bu] = interval(b,sb,minimum);
lo = max([0,al-bu,bl-au]);
hi = max(abs([al-bu,au-bl]));
end

function [lo,hi] = interval(value,status,minimum)
lo = minimum;
hi = Inf;
if status == "exact"
    lo = value;
    hi = value;
elseif status == "lower_bound"
    lo = value+1;
end
end

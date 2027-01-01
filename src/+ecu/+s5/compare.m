function differences = compare(results)
%COMPARE Match each intervention to its own cap-200 row and retain censoring.
keys = ["RecordID","Variant","Offset","Length"];
anchor = results(results.PriorCap == 200,:);
differences = results(results.PriorCap ~= 200,:);
assert(height(unique(anchor(:,keys))) == height(anchor),'Duplicate anchor key.');
[matched,loc] = ismember(differences(:,keys),anchor(:,keys));
differences.Matched = matched;
differences.Reference = repmat("unresolved",height(differences),1);
for name = ["RefDistance","CostChange","DeltaEps0","DeltaIterations"]
    differences.(name) = nan(height(differences),1);
end
for suffix = ["","Plus"]
    differences.("Delta"+suffix) = nan(height(differences),1);
    differences.("Status"+suffix) = repmat("unresolved",height(differences),1);
    differences.("MinAbs"+suffix) = zeros(height(differences),1);
    differences.("MaxAbs"+suffix) = inf(height(differences),1);
end
for i = find(matched)'
    a = differences(i,:);
    b = anchor(loc(i),:);
    u = ["uref_1","uref_2","uref_3"];
    sides = ["side_1","side_2"];
    distance = norm((a{1,u}-b{1,u})./[9000 9000 6000]);
    differences.RefDistance(i) = distance;
    differences.CostChange(i) = a.J_ref-b.J_ref;
    differences.DeltaEps0(i) = a.Eps0-b.Eps0;
    if a.status_online == 0 && b.status_online == 0
        differences.DeltaIterations(i) = a.n_iter_online-b.n_iter_online;
    end
    if isfinite(distance) && all(isfinite([a{1,sides},b{1,sides}]))
        differences.Reference(i) = "different";
        if distance <= 1e-6 && isequal(a{1,sides},b{1,sides})
            differences.Reference(i) = "same";
        end
    end
    for suffix = ["","Plus"]
        field = "l_needed";
        if suffix == "Plus"
            field = field+"_plus";
        end
        [delta,status,lo,hi] = ecu.s5.bounds(a.(field),a.(field+"_status"), ...
            b.(field),b.(field+"_status"),double(suffix == "Plus"));
        differences.("Delta"+suffix)(i) = delta;
        differences.("Status"+suffix)(i) = status;
        differences.("MinAbs"+suffix)(i) = lo;
        differences.("MaxAbs"+suffix)(i) = hi;
    end
end
end

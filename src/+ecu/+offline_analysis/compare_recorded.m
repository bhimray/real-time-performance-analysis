function comparison = compare_recorded(output, record)
%COMPARE_RECORDED Compare only finite recorded entries; never invent missing U0.
comparison=struct();
pairs={"X","RecordedX";"U","RecordedU"; ...
    "LowerSlack","RecordedLowerSlack";"UpperSlack","RecordedUpperSlack"; ...
    "Lam0","RecordedLam0"};
for k=1:size(pairs,1)
    name=pairs{k,1}; observed=record.(pairs{k,2}); actual=output.(name);
    count=0; difference=NaN;
    if isequal(size(observed),size(actual))
        known=isfinite(observed); count=nnz(known);
        if count>0
            if all(isfinite(actual(known)))
                difference=max(abs(actual(known)-observed(known)));
            else
                difference=Inf;
            end
        end
    end
    comparison.(name+"Count")=count;
    comparison.(name+"MaxAbsDifference")=difference;
end
comparison.Scope="Available incoming fields restored; missing fields reset. Differences are not an exact-replay certificate.";
end

function panels = history_panels(data)
%HISTORY_PANELS All scalar histories use their original recorded sample times.
r=data.Records; n=numel(r);
panels=struct('Title',{},'Unit',{},'Values',{},'Labels',{});
add('Selected stage-zero multiplier','lam',data.Lam(:,1),"Recorded");
add('Solver and QP durations','ms',1000*[[r.RecordedTime_s].' [r.RecordedQpTime_s].'],["Solver","QP"]);
add('Solver status','code',[r.RecordedStatus].',"Recorded status");
add('SQP iterations','iterations',[r.RecordedIterations].',"Recorded iterations");
add('Actual interval between recorded samples','ms',1000*[NaN;diff(data.Time)],"Recorded interval");
names=["Lateral error","Heading error","Speed error","Lateral velocity","Yaw rate"];
units=["m","rad","m/s","m/s","rad/s"];
for k=1:5, add(names(k)+" (recorded input state)",units(k),data.States(:,k),names(k)); end
add('Recorded solver cost (not a feasibility certificate)','cost',[r.RecordedCost].',"Cost");
lower=NaN(n,5); upper=lower; residual=NaN(n,4);
for k=1:n
    if ~isempty(r(k).RecordedLowerSlack), lower(k,:)=r(k).RecordedLowerSlack(:,1).'; end
    if ~isempty(r(k).RecordedUpperSlack), upper(k,:)=r(k).RecordedUpperSlack(:,1).'; end
    h=r(k).RecordedResiduals;
    if r(k).RecordedStatus==4 && size(h,1)>1, h=h(1:end-1,:); end
    if ~isempty(h), residual(k,:)=h(end,:); end
end
constraint=["vy","yaw rate","road offset","obstacle 1","obstacle 2"];
add('Returned lower slacks at stage zero','constraint units',lower,constraint);
add('Returned upper slacks at stage zero','constraint units',upper,constraint);
add('Last evaluated outer-SQP residual row','absolute residual',abs(residual), ...
    ["Stationarity","Equality","Inequality","Complementarity"]);
    function add(title,unit,values,labels)
        panels(end+1)=struct('Title',title,'Unit',unit,'Values',values,'Labels',labels);
    end
end

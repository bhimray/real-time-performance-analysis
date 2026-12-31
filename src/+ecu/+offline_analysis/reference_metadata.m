function metadata = reference_metadata(result, record, config)
%REFERENCE_METADATA A9 row diagnostics for physical-unit input/nonlinear rows.
% Fixed launch equalities and slack-positivity rows are excluded from this
% inequality table. A4 row scales convert margins/slacks and multipliers.
Stage=[]; Name=strings(0,1); Side=strings(0,1); Margin=[]; Slack=[]; Multiplier=[];
inputNames=["Fx","Fy","Mz"]; nonlinear=["vy","yaw rate","road","obstacle 1","obstacle 2"];
for stage=0:config.N-1
    x=result.X(:,stage+1); u=result.U(:,stage+1);
    h=ecu.control.constraint_expressions(x,record.P(:,stage+1));
    lam=result.FinalIterate.lam{stage+1}; nbx=0; if stage==0, nbx=config.nx; end
    m=3+nbx+5;
    lower=config.lbu; upper=config.ubu;
    if isfield(record,'InputLowerBounds') && ~isempty(record.InputLowerBounds), lower=record.InputLowerBounds(:,stage+1); end
    if isfield(record,'InputUpperBounds') && ~isempty(record.InputUpperBounds), upper=record.InputUpperBounds(:,stage+1); end
    append(inputNames,"lower",(u-lower)./config.input_scale,zeros(3,1),lam(1:3),ones(3,1));
    append(inputNames,"upper",(upper-u)./config.input_scale,zeros(3,1),lam(m+(1:3)),ones(3,1));
    append(nonlinear,"lower",h-record.LowerBounds(:,stage+1),result.LowerSlack(:,stage+1), ...
        lam(3+nbx+(1:5)),[1;.5;1;1;1]);
    % Numerical-infinity sides are not meaningful inactive constraints.
    mask=record.UpperBounds(:,stage+1)<1e14;
    upper=record.UpperBounds(:,stage+1)-h;
    mu=lam(m+3+nbx+(1:5)); scales=[1;.5;1;1;1];
    slack=result.UpperSlack(:,stage+1);
    append(nonlinear(mask),"upper",upper(mask),slack(mask),mu(mask),scales(mask));
end
State=repmat("invalid",numel(Margin),1);
State(isfinite(Margin) & isfinite(Slack))="inactive";
State(abs(Margin)<=1e-4 & Slack<=1e-6)="at_bound";
State(Margin< -1e-4 | Slack>1e-6)="violated";
rows=table(Stage,Name,Side,Margin,Slack,Multiplier,State);
bound=State=="at_bound"; inactive=State=="inactive";
metadata=struct('Rows',rows,'RowsAtBound',nnz(bound), ...
    'SmallestBoundMultiplier',minimum(Multiplier(bound)), ...
    'SmallestInactiveMargin',minimum(Margin(inactive)), ...
    'WeaklyActive',any(Multiplier(bound)<1e-6*max(1,result.Cost)), ...
    'PassingSides',zeros(1,2),'Scope',"Input/nonlinear rows only; launch equality and slack positivity excluded.");
for obstacle=1:2
    position=10+4*(obstacle-1);
    first=find(result.X(6,:)>=record.P(position,:),1);
    if ~isempty(first)
        metadata.PassingSides(obstacle)=2*(result.X(1,first)>record.P(position+1,first))-1;
    end
end
    function append(names,side,margin,slack,multiplier,scales)
        count=numel(margin);
        Stage=[Stage;repmat(stage,count,1)]; Name=[Name;names(:)];
        Side=[Side;repmat(side,count,1)]; Margin=[Margin;margin(:)./scales(:)];
        Slack=[Slack;slack(:)./scales(:)]; Multiplier=[Multiplier;multiplier(:).*scales(:)];
    end
end

function value=minimum(values)
if isempty(values), value=NaN; else, value=min(values); end
end

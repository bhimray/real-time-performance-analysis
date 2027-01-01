function tests = testS5
%TESTS5 Numerical contracts independent of native solver availability.
tests = functiontests(localfunctions);
end

function testStrata(test)
t = table("id"+(1:40)',ones(40,1),repelem(["engaged";"inactive";"control"],[15;15;10]), ...
    true(40,1),VariableNames=["RecordID","Family","Stratum","Eligible"]);
before = rng;
[a,counts] = ecu.s5.selectRecords(t,17);
verifyEqual(test,counts.Selected,[8;8;4]);
verifyEqual(test,sum(a.Sustained),10);
verifyEqual(test,ecu.s5.selectRecords(t,17),a);
verifyEqual(test,rng,before);
end

function testCensoring(test)
[d,status,lo,hi] = ecu.s5.bounds(60,"lower_bound",4,"exact",0);
verifyTrue(test,isnan(d));
verifyEqual(test,status,"bounded");
verifyEqual(test,[lo hi],[57 Inf]);
[~,status,lo,hi] = ecu.s5.bounds(8,"lower_bound",10,"lower_bound",0);
verifyEqual(test,status,"unresolved");
verifyEqual(test,[lo hi],[0 Inf]);
end

function testShift(test)
z.x = num2cell(1:5);
z.u = num2cell(11:14);
z.pi = num2cell(21:24);
z.lam = {zeros(38,1);(1:26)';(101:126)';(201:226)';[]};
z.sl = num2cell(31:35);
z.su = num2cell(41:45);
out = ecu.s5.shiftPlan(z,2,80);
verifyEqual(test,[out.x{:}],[80 4 5 5 5]);
verifyEqual(test,[out.u{:}],[13 14 14 14]);
verifyEqual(test,out.lam{1}([1 4 20]),[101;0;114]);
verifyEqual(test,[out.sl{:}],[31 34 34 34 35]);
end

function testTrajectoryBootstrap(test)
[ci,samples] = ecu.s5.bootstrapMedian([1;1;7],["a";"a";"b"]);
verifyEqual(test,ci,[1 7]);
verifyGreaterThan(test,nnz(samples == 7),400);
verifyLessThan(test,nnz(samples == 7),600);
end

function testReferenceAndPairing(test)
t = table(repmat("A",4,1),repmat("joint",4,1),ones(4,1),ones(4,1),[200;1;2;4], ...
    VariableNames=["RecordID","Variant","Offset","Length","PriorCap"]);
for field = ["uref_1","uref_2","uref_3","side_1","side_2","J_ref","Eps0","status_online","n_iter_online"]
    t.(field) = zeros(4,1);
end
t.uref_1 = [0;0.008;0;0.010];
t.side_2(3) = 1;
t.l_needed = [3;5;2;4];
t.l_needed_plus = t.l_needed;
t.l_needed_status = repmat("exact",4,1);
t.l_needed_plus_status = t.l_needed_status;
d = ecu.s5.compare(t);
verifyEqual(test,d.Reference,["same";"different";"different"]);
verifyEqual(test,d.Delta,[2;-1;1]);
end

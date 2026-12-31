function tests = testHTTargetTables
%TESTHTTARGETTABLES Partition fixtures only; no regression, bootstrap or files.
tests = functiontests(localfunctions);
end

function testTargetsRowsModelsAndMetadata(testCase)
source = fixture();
original = source;
primary = ecu.s4.processing.selectHTTarget(source,"l_needed","F1");
secondary = ecu.s4.processing.selectHTTarget(source,"l_needed_plus","F1");
verifyEqual(testCase, source, original);
verifyEqual(testCase, height(primary.Scores)+height(secondary.Scores), height(source.Scores));
verifyEqual(testCase, height(primary.Comparisons)+height(secondary.Comparisons), ...
    height(source.Comparisons));
verifyTrue(testCase, all(primary.Scores.Target == "l_needed"));
verifyTrue(testCase, all(secondary.Comparisons.Target == "l_needed_plus"));
verifyEqual(testCase, primary.Models, source.Models([1 3]));
verifyEqual(testCase, secondary.Models, source.Models([2 4]));
verifyEqual(testCase, primary.BootstrapSeed, source.BootstrapSeed);
verifyEqual(testCase, secondary.BootstrapResamples, source.BootstrapResamples);
verifyEqual(testCase, primary.Scores.MAE, source.Scores.MAE([1 3]));
verifyEqual(testCase, secondary.Scores.MAE, source.Scores.MAE([2 4]));
verifyEqual(testCase, primary.FitSet, "F1");
verifyTrue(testCase, all(secondary.Scores.FitSet == "F1"));
verifyEqual(testCase, primary.Comparisons.MAEReduction, source.Comparisons.MAEReduction([1 3]));
end

function testFitSetIdentifierAndEmptySelection(testCase)
source = fixture();
selected = ecu.s4.processing.selectHTTarget(source,"l_needed","F2");
verifyTrue(testCase, all(selected.Comparisons.FitSet == "F2"));
source.Scores = source.Scores([],:);
source.Comparisons = source.Comparisons([],:);
source.Models = cell(0,1);
selected = ecu.s4.processing.selectHTTarget(source,"l_needed","F1");
verifyEqual(testCase, height(selected.Scores), 0);
verifyEmpty(testCase, selected.Models);
end

function testRejectMissingModelIdentity(testCase)
source = fixture();
source.Models{1} = rmfield(source.Models{1},'Target');
verifyError(testCase, @() ecu.s4.processing.selectHTTarget(source,"l_needed"), ...
    'ecu:s4:HTModelTarget');
end

function artifact = fixture()
targets = ["l_needed";"l_needed_plus";"l_needed";"l_needed_plus"];
starts = ["warm";"warm";"cold";"cold"];
hard = [false;false;true;true];
scores = table(targets,starts,hard,(1:4).', ...
    'VariableNames',{'Target','Start','RestrictToLNeededPlusGE2','MAE'});
comparisons = table(targets,starts,hard,(1:4).'/10, ...
    'VariableNames',{'Target','Start','RestrictToLNeededPlusGE2','MAEReduction'});
models = cell(4,1);
for index = 1:4
    models{index} = struct('Target',targets(index),'Start',starts(index), ...
        'RestrictToLNeededPlusGE2',hard(index),'Set',"DS1", ...
        'Model',struct('Coefficient',index,'Mean',2,'Std',3, ...
        'RidgeLambda',0.01,'Kept',true));
end
artifact = struct('Scores',scores,'Comparisons',comparisons, ...
    'Models',{models},'BootstrapSeed',20261116,'BootstrapResamples',2000);
end

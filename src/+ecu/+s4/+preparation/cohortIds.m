function cohort = cohortIds(roundNumber)
%COHORTIDS First batch (0) or one prescribed unattended expansion round (1:10).
arguments
    roundNumber (1,1) double {mustBeInteger,mustBeGreaterThanOrEqual(roundNumber,0),mustBeLessThanOrEqual(roundNumber,10)} = 0
end
if roundNumber == 0
    training = (1:20).';
    calibration = (151:160).';
else
    training = (21+13*(roundNumber-1):20+13*roundNumber).';
    calibration = (161+4*(roundNumber-1):160+4*roundNumber).';
end
instance = [training; calibration];
split = [repmat("training", numel(training), 1); repmat("calibration", numel(calibration), 1)];
cohort = table( ...
    instance, ...
    split, ...
    'VariableNames', ...
    {'Instance','Split'});
end

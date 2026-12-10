function prediction = predictRidge(model, features)
%PREDICTRIDGE Apply training-only centering/scales without rounding predictions.
scaled = (features(:,model.Kept)-model.Mean(model.Kept))./model.Std(model.Kept);
prediction = model.Intercept + scaled*model.Coefficient;
end

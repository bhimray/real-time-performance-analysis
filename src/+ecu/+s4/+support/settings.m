function settings = settings()
%SETTINGS Prescribed Family 1 S4 development defaults and fixed scales.
settings = struct();
settings.Family = 1;
settings.TrainingIds = 1:20;
settings.CalibrationIds = 151:160;
settings.SampleIndices = 1:8:153;
settings.CountGrid = [0 1 2 4 8 16 32 60];
settings.Prices = [1e-5 1e-4 1e-3 1e-2];
settings.Penalties = 10.^(-4:3);
settings.Seed = 20261116;
settings.BootstrapCount = 2000;
settings.InputScale = [9000; 9000; 6000];
settings.StateScale = [1; 0.1; 5; 1; 0.5];
settings.ReferenceProfile = "reference_mirror";
settings.Scope = "Family 1; retained five-state N40 physical-input baseline";
end

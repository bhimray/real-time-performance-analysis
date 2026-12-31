%% Inputs and options (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
datasetFile = fullfile(dataRoot, "dataset", "dataset_v1.mat");

%ensure loaded data is accurate: training, calibration, family and split
dataset = ecu.s4.processing.loadDataset(datasetFile);
outputFolder = fullfile(dataRoot, "processing");

%% It will process all the data and create a individual csv file for l_needed 
% for warm/cold and pair w/c cold comparison csv file along with .mat file
% for all data.
%Pass dataset which contains labels, descriptor
result = ecu.s4.processing.processDataset(dataset, OutputFolder=outputFolder);

% Log Table 1A-C: compare warm/cold iteration labels and their availability/evidence.
table1 = ecu.s4.processing.summarizeTable1(dataset.Labels, OutputFolder=outputFolder);

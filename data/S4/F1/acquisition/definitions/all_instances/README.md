# Complete saved Family 1 campaign

campaign.json exports all existing instance_library_v1.mat definitions through
ecu.s4.preparation.exportCampaign, with InstanceIds=[], AcquisitionStarts=["warm","cold"],
Repetitions=1. No instance regeneration or device execution. Thirty existing instances:
20 training (1-20), 10 calibration (151-160); 60 warm/cold job definitions. Preserve
cohort labels; these calibration instances have not been relabelled evaluation.
Source: data/S4/F1/dataset/instances/instance_library_v1.mat. JSON uses SI units.
Read with Python json.load or MATLAB jsondecode. The pilot first_batch is unchanged.
Producer: src/+ecu/+s4/+preparation/exportCampaign.m.
Consumer: automation_isolated_run/family_instances_loop_simulation.py --family 1 --preview.
Source: https://github.com/bhimray/real-time-performance-analysis/tree/scalexio_model_lab/automation_isolated_run
This derived export may be replaced by an explicit export of the same saved library;
never regenerate source instances implicitly. No acquisition completed by this export.

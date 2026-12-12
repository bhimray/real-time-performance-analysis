# Acquisition contract checks

Python: python -m unittest discover -s tests/automation -p test_campaign.py -v
MATLAB: runtests('tests/automation/testExportCampaign.m')

Only temporary mock files or in-memory instance structures are used. No app is
launched, project activated, maneuver started, target application downloaded or
solver executed. These tests establish software contracts, not lab readiness.

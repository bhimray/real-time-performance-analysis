"""Hardware-free regression checks for the imported lab completion behavior."""
import importlib.util
import json
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src" / "+automation"))
from scalexio_automation.waiting import observe_maneuver

spec = importlib.util.spec_from_file_location("family1_entry", ROOT / "scripts/automation/run_family1_campaign.py")
entry = importlib.util.module_from_spec(spec)
spec.loader.exec_module(entry)


class Clock:
    def __init__(self):
        self.time = 0
    def now(self):
        return self.time
    def sleep(self, interval):
        self.time += interval


class Samples:
    def __init__(self, values):
        self.values = iter(values)
        self.last = None
    def check_recording(self):
        pass
    def maneuver_sample(self):
        self.last = next(self.values, self.last)
        return self.last


class LabWaitingTests(unittest.TestCase):
    def observe(self, values):
        clock = Clock()
        return observe_maneuver(Samples(values), {"start": 1, "run": 2, "poll": 0.1, "terminal_reset": 0.3},
                                lambda *a, **k: None, clock=clock.now, sleep=clock.sleep)

    def test_terminal_clock_reset_is_logged(self):
        result = self.observe([(3, 0.2), (4, 1), (4, 0), (5, 0)])
        self.assertTrue(result["terminal_clock_reset_observed"])
        self.assertTrue(result["stopping_observed"])
        self.assertEqual(result["last_native_time_before_waiting_s"], 1)

    def test_unobserved_stopping_is_not_fabricated(self):
        result = self.observe([(3, 0.2), (5, 0), (5, 0)])
        self.assertFalse(result["stopping_observed"])
        self.assertEqual(result["waiting_confirmations"], 2)

    def test_running_clock_regression_still_fails(self):
        with self.assertRaisesRegex(RuntimeError, "backwards"):
            self.observe([(3, 0.2), (3, 0)])

    def test_reset_must_reach_waiting(self):
        with self.assertRaisesRegex(RuntimeError, "not confirmed"):
            self.observe([(3, 0.2), (4, 1), (4, 0)])

    def test_old_build_is_blocked(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "manifest.json"
            path.write_text(json.dumps({"target": "SCALEXIO_LNX64", "config": {"nx": 5}}))
            campaign = {"controller_contract": {"state_dimension": 6, "solver_input_units": "normalized",
                         "formulation_id": "six_state_normalized_inputs_v2", "physical_input_scale": [9000, 9000, 6000],
                         "horizon": 40, "sample_time_s": 0.05, "condensing_horizon": 15}}
            issues = entry.formulation_issues(campaign, {"six_state_ports_verified": False}, path)
            self.assertTrue(any("Build nx" in issue for issue in issues))
            self.assertTrue(any("ports" in issue for issue in issues))

if __name__ == "__main__":
    unittest.main()

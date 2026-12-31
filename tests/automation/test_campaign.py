"""Hardware-free tests. Only temporary mock files are created."""

import copy
import importlib
import json
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src" / "+automation"))
from scalexio_automation.definitions import (
    REQUIRED_SOURCES,
    parameter_plan,
    validate_campaign,
)
from scalexio_automation.runner import run_campaign
from scalexio_automation.storage import read_json, campaign_lock, validate_resume
from scalexio_automation.modeldesk import assert_equal
from scalexio_automation.waiting import observe_maneuver


def example_campaign(root):
    instance = {
        "family_id": 1,
        "instance_id": 1,
        "seed": 1001,
        "ego": {
            "initial_longitudinal_speed_mps": 25,
            "initial_state": [0, 0, 0, 0, 0],
            "initial_station_m": 0,
        },
        "reference": {"speed_mps": 25},
        "friction_coefficient": 0.9,
        "road": {"curvature_per_m": 0, "lane_width_m": 3.75, "bounds_m": [-1.75, 5.25]},
        "timing": {"duration_s": 0.05},
        "obstacles": [
            {
                "initial_station_m": 30,
                "lateral_position_m": 0,
                "initial_speed_mps": 25,
                "acceleration_mps2": -4,
                "braking_start_s": 1,
            },
            {
                "initial_station_m": 20,
                "lateral_position_m": 3.75,
                "initial_speed_mps": 18,
            },
        ],
    }
    return {
        "schema_version": 1,
        "family": 1,
        "data_root": str(root),
        "jobs": [
            {
                "recording": "F1_0001_warm_run01",
                "split": "training",
                "acquisition_start": "warm",
                "run_number": 1,
                "instance": instance,
            }
        ],
    }


def example_profile():
    bindings = []
    for source in REQUIRED_SOURCES:
        binding = {
            "source": source,
            "owner": "controller",
            "variable_path": "FAKE/" + source,
            "verified": True,
        }
        if source == "acquisition_start":
            binding["values"] = {"warm": 1, "cold": 0}
        bindings.append(binding)
    return {
        "modeldesk_project": "FAKE_ONLY",
        "experiment_name": "FAKE",
        "experiment_index": 0,
        "road_name": "FAKE_ROAD",
        "scenario_name": "FAKE_SCENE",
        "application_build_identity": "FAKE_BUILD",
        "application_identity_confirmed": True,
        "controller_scene_mapping_verified": True,
        "coordinate_mapping_verified": True,
        "download_resources_verified": True,
        "recorder_selection_verified": True,
        "recorder_states": {"idle": "idle", "running": "running"},
        "controls": {
            k: "FAKE/" + k
            for k in [
                "reset",
                "reset_applied",
                "enable",
                "maneuver_stop",
                "maneuver_time",
                "maneuver_state",
            ]
        },
        "required_signal_paths": ["FAKE/task2"],
        "calibration_started_state": "calibrating",
        "command_hold_s": 0.2,
        "reset_tolerance_s": 1e-9,
        "timeouts": {"reset": 1, "start": 1, "run": 2, "save": 1, "poll": 0.1},
        "bindings": bindings,
    }


class Clock:
    def __init__(self):
        self.value = 0.0

    def now(self):
        return self.value

    def sleep(self, seconds):
        self.value += seconds


class FakeBackend:
    def __init__(self, profile, states=None, fail_start=False):
        self.calls = []
        self.states = list(states or [3, 3, 4, 4, 5])
        self.index = 0
        self.native = 0.0
        self.path = None
        self.fail_start = fail_start
        self.start_intent_verified = False

    def connect(self):
        self.calls.append("connect")

    def apply(self, writes):
        self.calls.append("apply")
        return [{"requested": w["value"], "actual": w["value"]} for w in writes]

    def readback(self, writes):
        self.calls.append("readback")
        return [{"requested": w["value"], "actual": w["value"]} for w in writes]

    def download_and_synchronize(self):
        self.calls.append("download_sync")

    def reset(self):
        self.calls.append("reset")

    def start_recording(self, path):
        self.calls.append("record")
        self.path = Path(path)
        self.path.write_bytes(b"MOCK PARTIAL ACQUISITION ONLY")

    def start(self):
        self.calls.append("start")
        state = read_json(self.path.parent.parent / "run_manifest.json")
        self.start_intent_verified = state["phase"] == "starting_maneuver"
        if self.fail_start:
            raise RuntimeError("MOCK ambiguous start failure; must not retry")

    def check_recording(self):
        self.calls.append("check")

    def maneuver_sample(self):
        state = self.states[min(self.index, len(self.states) - 1)]
        self.index += 1
        self.native += 0.05
        return state, self.native

    def finish(self, path):
        self.calls.append("finish")
        Path(path).write_bytes(b"MOCK FINALIZED ACQUISITION ONLY")
        return Path(path)

    def cleanup(self):
        self.calls.append("cleanup")


class CampaignTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.campaign = example_campaign(self.root)
        self.profile = example_profile()
        self.clock = Clock()

    def execute(self, backend, **kwargs):
        return run_campaign(
            self.campaign,
            self.profile,
            mode="acquire",
            backend_factory=lambda _: backend,
            clock=self.clock.now,
            sleep=self.clock.sleep,
            **kwargs
        )

    def test_preview_has_no_device_calls_or_files(self):
        result = run_campaign(
            self.campaign,
            self.profile,
            backend_factory=lambda _: self.fail("Device accessed"),
        )
        self.assertEqual(result["device_calls"], 0)
        self.assertEqual(result["plans"][0]["issues"], [])
        self.assertEqual(list(self.root.iterdir()), [])

    def test_missing_mapping_fails_before_device_or_files(self):
        self.profile["bindings"] = []
        with self.assertRaises(ValueError):
            self.execute(FakeBackend(self.profile))
        self.assertEqual(list(self.root.iterdir()), [])

    def test_named_campaign_keeps_old_acquisitions_separate(self):
        self.campaign["acquisition_subfolder"] = "six_state_20train_30cal"
        result = self.execute(FakeBackend(self.profile))
        self.assertEqual(Path(result["acquisition_root"]).name, "six_state_20train_30cal")
        self.assertTrue(Path(result["runs"][0]["native_recording"]["path"]).is_relative_to(Path(result["acquisition_root"])))

    def test_campaign_folder_cannot_escape_data_root(self):
        self.campaign["acquisition_subfolder"] = "../old_data"
        with self.assertRaisesRegex(ValueError, "simple campaign name"):
            validate_campaign(self.campaign)

    def test_stopping_tail_and_native_identity_are_preserved(self):
        backend = FakeBackend(self.profile)
        result = self.execute(backend)
        run = result["runs"][0]
        self.assertEqual(run["phase"], "capture_complete")
        self.assertEqual(run["s4_validation"], "pending_native_channel_validation")
        self.assertGreater(
            run["maneuver_observations"]["last_native_maneuver_time_s"], 0.05
        )
        self.assertTrue(backend.start_intent_verified)
        self.assertEqual(backend.calls.count("start"), 1)
        self.assertTrue(Path(run["native_recording"]["path"]).is_file())
        self.assertTrue(
            (Path(result["acquisition_root"]) / "acquisitions.csv").is_file()
        )

    def test_missing_stopping_preserves_partial_and_halts(self):
        backend = FakeBackend(self.profile, states=[3, 5])
        with self.assertRaisesRegex(RuntimeError, "Stopping"):
            self.execute(backend)
        self.assertIn("cleanup", backend.calls)
        manifests = list(self.root.rglob("run_manifest.json"))
        self.assertEqual(read_json(manifests[0])["phase"], "failed")
        self.assertTrue(list(self.root.rglob("*.mf4")))

    def test_missing_running_is_not_accepted(self):
        with self.assertRaisesRegex(RuntimeError, "Running"):
            self.execute(FakeBackend(self.profile, states=[4, 5]))

    def test_overall_deadline_does_not_loop_forever(self):
        with self.assertRaises(TimeoutError):
            self.execute(FakeBackend(self.profile, states=[3]))
        self.assertLessEqual(self.clock.value, 2.1)

    def test_ambiguous_start_is_not_retried(self):
        backend = FakeBackend(self.profile, fail_start=True)
        with self.assertRaisesRegex(RuntimeError, "ambiguous"):
            self.execute(backend)
        self.assertEqual(backend.calls.count("start"), 1)

    def test_completed_resume_does_not_connect(self):
        self.execute(FakeBackend(self.profile))
        result = run_campaign(
            self.campaign,
            self.profile,
            mode="acquire",
            resume=True,
            backend_factory=lambda _: self.fail("Resume connected to hardware"),
        )
        self.assertEqual(result["runs"][0]["phase"], "capture_complete")

    def test_changed_definition_refuses_resume(self):
        self.execute(FakeBackend(self.profile))
        self.campaign["jobs"][0]["instance"]["ego"][
            "initial_longitudinal_speed_mps"
        ] = 26
        with self.assertRaisesRegex(RuntimeError, "different instance"):
            self.execute(FakeBackend(self.profile), resume=True)

    def test_changed_profile_refuses_resume(self):
        self.execute(FakeBackend(self.profile))
        self.profile["bindings"][0]["scale"] = 2
        with self.assertRaisesRegex(RuntimeError, "different machine"):
            self.execute(FakeBackend(self.profile), resume=True)

    def test_changed_native_bytes_refuse_resume(self):
        result = self.execute(FakeBackend(self.profile))
        Path(result["runs"][0]["native_recording"]["path"]).write_bytes(b"CHANGED")
        with self.assertRaisesRegex(RuntimeError, "missing or changed"):
            self.execute(FakeBackend(self.profile), resume=True)

    def test_failed_attempt_requires_explicit_new_number(self):
        with self.assertRaises(RuntimeError):
            self.execute(FakeBackend(self.profile, states=[3, 5]))
        with self.assertRaisesRegex(RuntimeError, "Interrupted/failed"):
            self.execute(FakeBackend(self.profile), resume=True)
        result = self.execute(FakeBackend(self.profile), attempt=2)
        self.assertEqual(result["runs"][0]["attempt"], 2)
        self.assertEqual(len(list(self.root.rglob("*.mf4"))), 2)

    def test_existing_attempt_is_never_overwritten(self):
        self.execute(FakeBackend(self.profile))
        with self.assertRaises(FileExistsError):
            self.execute(FakeBackend(self.profile))

    def test_apply_does_not_download_or_start(self):
        backend = FakeBackend(self.profile)
        run_campaign(
            self.campaign,
            self.profile,
            mode="apply",
            backend_factory=lambda _: backend,
        )
        self.assertNotIn("download_sync", backend.calls)
        self.assertNotIn("start", backend.calls)
        self.assertFalse(list(self.root.rglob("*.mf4")))

    def test_wrong_split_and_duplicate_names_are_rejected(self):
        self.campaign["jobs"][0]["split"] = "calibration"
        with self.assertRaises(ValueError):
            validate_campaign(self.campaign)
        self.campaign["jobs"][0]["split"] = "training"
        self.campaign["jobs"] *= 2
        with self.assertRaises(ValueError):
            validate_campaign(self.campaign)

    def test_readback_tolerance_and_mismatch(self):
        binding = {
            "source": "speed",
            "absolute_tolerance": 1e-6,
            "relative_tolerance": 0,
        }
        assert_equal(25.0000001, 25, binding)
        with self.assertRaises(RuntimeError):
            assert_equal(26, 25, binding)

    def test_lock_does_not_auto_remove_an_existing_owner(self):
        with campaign_lock(self.root):
            with self.assertRaises(RuntimeError):
                with campaign_lock(self.root):
                    self.fail("Second coordinator entered")
        self.assertFalse((self.root / "campaign.lock").exists())

    def test_filename_identity_mismatch_is_rejected(self):
        self.campaign["jobs"][0]["recording"] = "F1_0151_warm_run01"
        with self.assertRaises(ValueError):
            validate_campaign(self.campaign)

    def test_invalid_tolerance_is_rejected_before_device_access(self):
        self.profile["bindings"][0]["absolute_tolerance"] = -1
        with self.assertRaises(ValueError):
            self.execute(FakeBackend(self.profile))
        self.assertEqual(list(self.root.iterdir()), [])

    def test_textual_false_does_not_enable_a_contract(self):
        self.profile["application_identity_confirmed"] = "false"
        with self.assertRaises(ValueError):
            self.execute(FakeBackend(self.profile))
        self.assertEqual(list(self.root.iterdir()), [])

    def test_supervisor_timeout_uses_lab_data_root(self):
        from unittest.mock import patch
        import subprocess
        from scalexio_automation.cli import main

        campaign_file = self.root / "campaign.json"
        profile_file = self.root / "profile.json"
        campaign = example_campaign(self.root / "original")
        profile = example_profile()
        profile["data_root_override"] = str(self.root / "lab")
        campaign_file.write_text(json.dumps(campaign), encoding="utf-8")
        profile_file.write_text(json.dumps(profile), encoding="utf-8")
        with patch(
            "scalexio_automation.cli.subprocess.run",
            side_effect=subprocess.TimeoutExpired("worker", 1),
        ):
            with self.assertRaises(RuntimeError):
                main([str(campaign_file), str(profile_file), "--mode", "acquire"])
        interruption = (
            self.root
            / "lab"
            / "S4"
            / "F1"
            / "acquisition"
            / "supervisor_interruption.json"
        )
        self.assertEqual(read_json(interruption)["target_state"], "unknown")
        self.assertFalse((self.root / "original").exists())

    def test_modules_import_without_constructing_a_device(self):
        for name in (
            "backend",
            "modeldesk",
            "controldesk",
            "aurelion",
            "cli",
            "inspect_com",
        ):
            importlib.import_module("scalexio_automation." + name)


if __name__ == "__main__":
    unittest.main()

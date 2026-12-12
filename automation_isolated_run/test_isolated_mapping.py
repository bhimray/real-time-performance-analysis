"""Hardware-free coordinate, identity, native-edit and stop-guard tests."""
import copy
import math
import json
from pathlib import Path
import tempfile
import contextlib
import io
from unittest.mock import Mock, patch
from types import SimpleNamespace as NS
import unittest
from isolated_mapping import plan_instance, apply_modeldesk, controller_road_values, load_job
from run_single_isolated_run import require_commissioning
import run_single_isolated_run as single_run


def job():
    return {"recording": "F1_0001_warm_run01", "instance": {
        "family_id": 1, "instance_id": 1,
        "road": {"curvature_per_m": 0, "lane_width_m": 3.75, "bounds_m": [-1.75, 5.25]},
        "friction_coefficient": 0.9, "reference": {"speed_mps": 20.0},
        "timing": {"duration_s": 8.0},
        "ego": {"initial_station_m": 0, "initial_longitudinal_speed_mps": 20.0,
                "initial_state": [-0.1, math.pi / 180, 0, 0, 0]},
        "obstacles": [
            {"initial_station_m": 30, "lateral_position_m": 0, "initial_speed_mps": 20,
             "acceleration_mps2": -5, "braking_start_s": 1},
            {"initial_station_m": 18, "lateral_position_m": 3.75, "initial_speed_mps": 12,
             "acceleration_mps2": 0, "braking_start_s": 0}],
        "obstacle_geometry": {"safety_semi_axes_m": [3.2, 6.71]}}}


class Collection:
    def __init__(self, items): self.items = items
    @property
    def Count(self): return len(self.items)
    def Item(self, i): return self.items[i]
    def Remove(self, i): self.items.pop(i)
    def Add(self, kind):
        value = NS(Type=kind, Duration=0)
        self.items.append(value)
        return value
    def Append(self):
        segment = make_segment(len(self.items))
        self.items[-1].Successor = segment
        self.items.append(segment)


class SimpleConstant:
    __slots__ = ("Name", "Constant")
    def __init__(self):
        self.Name = "SimpleConstant"
        self.Constant = 2.0


class Manager:
    def __init__(self, profile=False):
        names = ["Position", "Velocity", "Acceleration", "LaneSelection"] if profile else ["Constant", "YawAngleConstant"]
        self.AvailableElements = names
        self.elements = {n: NS(Name=n, Constant=0, YawAngle=0, FellowDynamics=True) for n in names}
        if profile:
            for el in self.elements.values():
                el.SourceType = Manager()
                if el.Name == "Acceleration":
                    el.SourceType.AvailableElements = ["SimpleConstant", "Ramp", "Table"]
                    el.SourceType.elements = {"SimpleConstant": SimpleConstant()}
                    el.SourceType.ActiveElement = el.SourceType.elements["SimpleConstant"]
        self.ActiveElement = self.elements[names[0]]
    def Activate(self, name): self.ActiveElement = self.elements[name]


def make_segment(i):
    return NS(Name=f"Segment{i+1}", Successor=None,
              Transition=NS(Conditions=Collection([NS(Type=2), NS(Type=0, Duration=12)])),
              Activity=NS(LongitudinalType=Manager(True), LateralType=Manager(True)))


def sequence(n):
    segments = [make_segment(i) for i in range(n)]
    for i in range(n-1): segments[i].Successor = segments[i+1]
    return NS(Segments=Collection(segments))


def experiment():
    ego, lead, target = sequence(1), sequence(3), sequence(2)
    scenario = NS(Maneuver=Collection([NS(Sequences=Collection([ego]))]),
                  Fellows=Collection([NS(Name="Fellow1", Sequences=Collection([lead])),
                                      NS(Name="Fellow2", Sequences=Collection([target]))]))
    sections = [NS(CenterLane=NS(Width=3.5), Lanes=Collection([NS(Width=3.75)])) for _ in range(2)]
    road = NS(RoadSurface=NS(Friction=1.0), LaneSections=Collection(sections))
    return NS(ManeuverControl=NS(ManeuverState=5), TrafficScenario=scenario,
              Road=NS(Roads=Collection([road])))


class IsolatedTests(unittest.TestCase):
    def test_single_run_records_once_and_finalizes_with_fake_devices(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            source = root / "campaign.json"; source.write_text("{}")
            selected = job(); selected.update(acquisition_start="warm", run_number=1, split="training")
            e = experiment()
            e.Road.Download = Mock(); e.TrafficScenario.Download = Mock()
            e.ManeuverControl.Reset = Mock(return_value=True)
            e.ManeuverControl.Start = Mock(return_value=True)
            p = {key: True for key in ["application_identity_confirmed", "coordinate_mapping_verified",
                 "controller_scene_mapping_verified", "download_resources_verified", "recorder_selection_verified"]}
            p.update(data_root_override=str(root / "data"), application_build_identity="mock-build",
                     modeldesk_project=str(source), experiment_name="Experiment_001", experiment_index=0,
                     road_name="Family1", scenario_name="Family1", required_signal_paths=["mock-signal"],
                     isolated_controller_station_frame="absolute_road", isolated_fixed_start_mode="warm",
                     isolated_fixed_start_mode_verified=True, calibration_started_state="online",
                     command_hold_s=0.2, reset_tolerance_s=1e-9,
                     controls={k:k for k in ["reset", "reset_applied", "enable", "maneuver_stop", "maneuver_time", "maneuver_state"]},
                     recorder_states={"idle":"idle", "running":"running"},
                     timeouts={"reset":1, "start":1, "run":1, "save":1, "poll":0.001})
            class FakeControl:
                def __init__(self):
                    self.recorder = NS(State="idle")
                    self.variables = {"roadFamilyData": NS(IsWritable=True, ValueConverted=((0,0),(25,25),(-1.75,-1.75),(5.25,5.25),(3.2,3.2),(6.71,6.71))),
                                      "roadFamilyId": NS(IsWritable=True, ValueConverted=1),
                                      "mu": NS(IsWritable=True, ValueConverted=.9)}
                    self.samples = iter([(3,0.0),(4,8.0),(5,8.2)])
                    self.starts = 0; self.finishes = 0
                def connect(self): pass
                def begin_measurement(self): pass
                def stop_measurement(self): pass
                def require_idle(self): pass
                def find(self, path): return self.variables[path.rsplit("/",1)[-1]]
                def write(self, key, value): pass
                def reset_controller(self): pass
                def verify_plant_reset(self): pass
                def release_reset(self): pass
                def start_recording(self, path):
                    self.starts += 1; self.recorder.State = "running"
                    path.write_bytes(b"MOCK ACQUISITION; NOT MEASURED DATA")
                def check_recording(self):
                    if self.recorder.State != "running": raise AssertionError("Recorder not active")
                def read(self, key):
                    if key == "enable": return 0
                    if key == "maneuver_state": self.current = next(self.samples); return self.current[0]
                    return self.current[1]
                def finish_recording(self, path):
                    self.finishes += 1; self.recorder.State = "idle"; return path
            control = FakeControl()
            args = NS(run=True, family=1, instance=1, origin_m=25, attempt=1, instance_json=None, campaign=source)
            def fake_export(source, destination, inventory):
                destination.write_bytes(b"MOCK MAT; NOT MEASURED DATA")
                return {"method":"mock", "channel_verification":"complete"}
            with patch.object(single_run, "recorder_inventory", return_value={"signals":[{"connection_path":"mock-signal"}]}), \
                 patch.object(single_run, "arguments", return_value=args), \
                 patch.object(single_run, "selected", return_value=(selected, plan_instance(selected))), \
                 patch.object(single_run, "profile_data", return_value=p), \
                 patch.object(single_run, "attach_modeldesk", return_value=(object(), e)), \
                 patch("scalexio_automation.controldesk.ControlDesk", return_value=control), \
                 contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(single_run.main(), 0)
            self.assertEqual(control.starts, 1); self.assertEqual(control.finishes, 1)
            e.ManeuverControl.Start.assert_called_once_with(False)
            manifests = list((root / "data").rglob("run_manifest.json"))
            self.assertEqual(len(manifests), 1)
            self.assertEqual(json.loads(manifests[0].read_text())["phase"], "complete")
            self.assertEqual(source.read_text(), "{}")
            self.assertEqual(len(list((root / "data/S4/F1/MeasurementData/training/warm").glob("*.mf4"))), 1)
            self.assertEqual(list((root / "data").rglob("*.mat")), [])

    def test_single_selection_does_not_change_campaign_file(self):
        with tempfile.TemporaryDirectory() as folder:
            file = Path(folder) / "campaign.json"
            warm = job(); warm.update(acquisition_start="warm", run_number=1)
            cold = copy.deepcopy(warm); cold.update(acquisition_start="cold", recording="F1_0001_cold_run01")
            file.write_text(json.dumps({"jobs": [warm, cold]}))
            before = file.read_bytes()
            selected = load_job(file)
            self.assertEqual(selected["recording"], warm["recording"])
            selected["instance"]["ego"]["initial_station_m"] = 99
            self.assertEqual(file.read_bytes(), before)

    def test_run_refuses_unverified_profile_before_device_calls(self):
        with self.assertRaisesRegex(ValueError, "Live run blocked"):
            require_commissioning({}, {"acquisition_start": "warm"})

    def test_fixed_warm_confirmation_does_not_authorize_cold(self):
        profile = {key: True for key in ["application_identity_confirmed", "coordinate_mapping_verified",
                   "controller_scene_mapping_verified", "download_resources_verified", "recorder_selection_verified"]}
        profile.update(application_build_identity="verified-test-build", required_signal_paths=["signal"],
                       isolated_controller_station_frame="absolute_road", isolated_fixed_start_mode="warm",
                       isolated_fixed_start_mode_verified=True)
        self.assertIsNone(require_commissioning(profile, {"acquisition_start": "warm"}))
        with self.assertRaisesRegex(ValueError, "warm/cold"):
            require_commissioning(profile, {"acquisition_start": "cold"})

    def test_origin_and_gaps_and_source_are_preserved(self):
        source = job(); original = copy.deepcopy(source); p = plan_instance(source)
        self.assertEqual(p["ego"]["station_m"], 25)
        self.assertEqual(p["lead"]["station_m"] - p["ego"]["station_m"], 30)
        self.assertEqual(p["target"]["station_m"] - p["ego"]["station_m"], 18)
        self.assertEqual(source, original)

    def test_speed_angle_and_stop_time(self):
        p = plan_instance(job())
        self.assertEqual(p["ego"]["speed_kmh"], 72)
        self.assertAlmostEqual(p["ego"]["orientation_deg"], 1)
        self.assertEqual(p["lead"]["braking_duration_s"], 4)

    def test_apply_verifies_values_and_removes_conflicting_conditions(self):
        e = experiment(); result = apply_modeldesk(e, plan_instance(job()))
        ego = e.TrafficScenario.Maneuver.Item(0).Sequences.Item(0)
        lead = e.TrafficScenario.Fellows.Item(0).Sequences.Item(0)
        self.assertEqual(ego.StartPosition, 25)
        self.assertEqual(ego.InitialLongitudinalVelocity, 72)
        self.assertEqual(ego.Segments.Item(0).Activity.LongitudinalType.ActiveElement.SourceType.ActiveElement.Constant, 72)
        self.assertEqual(ego.Segments.Item(0).Transition.Conditions.Item(0).Duration, 8)
        self.assertEqual(lead.Segments.Count, 4)
        self.assertEqual(lead.Segments.Item(1).Transition.Conditions.Count, 1)
        self.assertEqual(lead.Segments.Item(1).Transition.Conditions.Item(0).Duration, 1)
        braking = lead.Segments.Item(2).Activity.LongitudinalType.ActiveElement
        self.assertEqual(braking.Name, "Acceleration")
        self.assertEqual(braking.SourceType.ActiveElement.Name, "SimpleConstant")
        self.assertEqual(braking.SourceType.ActiveElement.Constant, -5)
        self.assertEqual(lead.Segments.Item(3).Activity.LongitudinalType.ActiveElement.SourceType.ActiveElement.Constant, 0)
        self.assertEqual(e.Road.Roads.Item(0).LaneSections.Item(0).CenterLane.Width, 3.75)
        self.assertGreater(len(result["readbacks"]), 20)
        apply_modeldesk(e, plan_instance(job()))
        self.assertEqual(lead.Segments.Count, 4, "Repeated mapping must not append another stop segment")

    def test_running_maneuver_refuses_all_edits(self):
        e = experiment(); e.ManeuverControl.ManeuverState = 3
        with self.assertRaisesRegex(RuntimeError, "Waiting"): apply_modeldesk(e, plan_instance(job()))
        self.assertEqual(e.TrafficScenario.Fellows.Item(0).Sequences.Item(0).Segments.Count, 3)

    def test_unsupported_family_refuses_mapping(self):
        x = job(); x["instance"]["family_id"] = 2
        with self.assertRaises(ValueError): plan_instance(x)

    def test_controller_update_preserves_other_family_and_safety_geometry(self):
        original = [[0, .01], [25, 22], [-1.75, -2], [5.25, 2], [3.2, 3.2], [6.71, 6.71]]
        updated = controller_road_values(original, job())
        self.assertEqual(updated[1][0], 20)
        self.assertEqual(original[1][0], 25)
        self.assertEqual([r[1] for r in updated], [r[1] for r in original])
        self.assertEqual(updated[4:], original[4:])

    def test_geometry_mismatch_is_not_silently_repaired(self):
        with self.assertRaisesRegex(RuntimeError, "geometry"):
            controller_road_values([[0, 0], [25, 25], [-1, -1], [5, 5], [2, 2], [7, 7]], job())


if __name__ == "__main__": unittest.main()

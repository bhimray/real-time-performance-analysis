"""ModelDesk operations verified by the support script; parameter paths are explicit."""

import math
from pathlib import Path


def read_member(root, steps):
    value = root
    for step in steps:
        if "attr" in step:
            value = getattr(value, step["attr"])
        else:
            value = value.Item(step["item"])
    return value


def assert_equal(actual, expected, binding):
    if isinstance(expected, (list, tuple)):
        if len(actual) != len(expected):
            raise RuntimeError(
                "Parameter read-back has a different shape: " + binding["source"]
            )
        for left, right in zip(actual, expected):
            assert_equal(left, right, binding)
    elif isinstance(expected, (int, float)) and not isinstance(expected, bool):
        if not math.isfinite(float(actual)) or not math.isclose(
            float(actual),
            float(expected),
            abs_tol=binding.get("absolute_tolerance", 1e-9),
            rel_tol=binding.get("relative_tolerance", 1e-9),
        ):
            raise RuntimeError("Parameter read-back mismatch: " + binding["source"])
    elif actual != expected:
        raise RuntimeError("Parameter read-back mismatch: " + binding["source"])


class ModelDesk:
    """One existing, named lab experiment; never starts or reloads a target application."""

    def __init__(self, profile):
        self.profile = profile
        self.application = None
        self.project = None
        self.experiment = None

    def connect(self):
        from win32com.client import GetActiveObject, Dispatch

        connection = self.profile.get("modeldesk_connection", "active_object")
        if connection not in ("active_object", "com_activation"):
            raise ValueError("Unknown ModelDesk connection method.")
        path = Path(self.profile["modeldesk_project"])
        if not path.is_file():
            raise FileNotFoundError(path)
        # Explicit opt-in: COM activation may launch ModelDesk if it is closed.
        # Some running ModelDesk versions do not register an active ROT object.
        if connection == "com_activation":
            self.application = Dispatch("ModelDesk.Application")
        else:
            self.application = GetActiveObject("ModelDesk.Application")
        self.project = self.application.OpenProject(str(path))
        candidate = self.project.Experiments.Item(self.profile["experiment_index"])
        if str(candidate.Name) != self.profile["experiment_name"]:
            raise RuntimeError(
                "Experiment name/index mismatch. No experiment was activated."
            )
        self.experiment = candidate.Activate(False)

    def activate_scene(self):
        self.experiment.ActivateRoad(self.profile["road_name"])
        self.experiment.ActivateTrafficScenario(self.profile["scenario_name"])
        self.experiment.TrafficScenario.Road = self.profile["road_name"]

    def write(self, binding, value):
        root = self.project if binding["owner"] == "project" else self.experiment
        owner = read_member(root, binding["path"][:-1])
        setattr(owner, binding["path"][-1]["attr"], value)

    def read(self, binding):
        root = self.project if binding["owner"] == "project" else self.experiment
        return read_member(root, binding["path"])

    def download_scene(self):
        # Support sequence: SDF/application already loaded. No Download All here.
        self.experiment.Road.Download()
        self.experiment.TrafficScenario.Download()
        for resource in self.profile.get("additional_downloads", []):
            read_member(self.experiment, resource["path"]).Download()

    def reset(self):
        if not self.experiment.ManeuverControl.Reset():
            raise RuntimeError("ModelDesk maneuver reset failed.")

    def start(self):
        if not self.experiment.ManeuverControl.Start(False):
            raise RuntimeError("ModelDesk maneuver start failed.")

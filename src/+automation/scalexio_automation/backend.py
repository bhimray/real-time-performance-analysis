"""Single owner for lab adapters; no implicit application reload or background loop."""

from .modeldesk import ModelDesk, assert_equal
from .controldesk import ControlDesk
from .aurelion import Aurelion


class LabBackend:
    def __init__(self, profile):
        self.profile = profile
        self.control = ControlDesk(profile)
        self.model = ModelDesk(profile)
        self.owned = False

    def connect(self):
        self.control.connect()
        if self.control.recorder.State != self.profile["recorder_states"]["idle"]:
            raise RuntimeError(
                "Recorder already active; do not change calibration/measurement state."
            )
        self.control.begin_measurement()
        self.control.require_idle()
        self.model.connect()

    def apply(self, writes):
        self.control.require_idle()
        self.owned = True
        self.control.write("enable", 0)
        self.model.activate_scene()
        for planned in writes:
            binding = planned["binding"]
            if binding["owner"] == "controller":
                self.control.write_binding(binding, planned["value"])
            else:
                self.model.write(binding, planned["value"])
        return self.readback(writes)

    def readback(self, writes):
        verified = []
        for planned in writes:
            binding = planned["binding"]
            value = (
                self.control.read_binding(binding)
                if binding["owner"] == "controller"
                else self.model.read(binding)
            )
            assert_equal(value, planned["value"], binding)
            verified.append(
                {
                    "source": binding["source"],
                    "owner": binding["owner"],
                    "requested": planned["value"],
                    "actual": list(value) if isinstance(value, tuple) else value,
                    "evidence": (
                        "ControlDesk target parameter read-back"
                        if binding["owner"] == "controller"
                        else "ModelDesk property read-back"
                    ),
                }
            )
        return verified

    def download_and_synchronize(self):
        self.control.begin_measurement()
        self.control.require_idle()
        self.control.write("enable", 0)
        self.model.download_scene()
        if self.profile.get("aurelion", {}).get("enabled", False):
            Aurelion(self.profile["aurelion"]).synchronize()
        # No application Download All/reload after AURELION synchronization.

    def reset(self):
        self.owned = True
        self.control.reset_controller()
        self.model.reset()
        self.control.verify_plant_reset()
        self.control.release_reset()
        self.control.verify_plant_reset()

    def start_recording(self, path):
        self.control.start_recording(path)

    def start(self):
        self.model.start()
        self.control.write("enable", 1)

    def check_recording(self):
        self.control.check_recording()

    def maneuver_sample(self):
        state = self.control.read("maneuver_state")
        if state != int(state):
            raise RuntimeError("Noninteger maneuver state; no rounding applied.")
        return int(state), self.control.read("maneuver_time")

    def finish(self, path):
        self.control.write("enable", 0)
        file = self.control.finish_recording(path)
        self.owned = False
        return file

    def cleanup(self):
        if self.owned:
            self.control.stop_owned_run()
            self.owned = False

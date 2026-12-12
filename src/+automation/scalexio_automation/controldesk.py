"""Recorder/reset adapter following scalexio_model_lab and the supplied MATLAB loop."""

import math
from pathlib import Path
import time
from .waiting import wait_until


class ControlDesk:
    def __init__(self, profile):
        self.profile = profile
        self.variables = {}
        self.application = None
        self.measurement = None
        self.recorder = None

    def connect(self):
        from win32com.client import GetActiveObject

        self.application = GetActiveObject("ControlDeskNG.Application")
        self.measurement = self.application.MeasurementDataManagement
        self.recorder = self.measurement.MainRecorder
        for key, path in self.profile["controls"].items():
            if path:
                self.variables[key] = self.find(path)
        for path in self.profile["required_signal_paths"]:
            self.find(
                path
            )  # Existence is not proof that recorder selection includes it.
        for key in ("reset", "enable", "maneuver_stop"):
            if not self.variables[key].IsWritable:
                raise RuntimeError("Control is not writable: " + key)

    def find(self, path):
        variable = self.application.VariablesManagement.FindVariable(path)
        if variable is None:
            raise RuntimeError("ControlDesk variable was not found: " + path)
        return variable

    def read(self, key):
        value = float(self.variables[key].ValueConverted)
        if not math.isfinite(value):
            raise RuntimeError("Nonfinite native control measurement: " + key)
        return value

    def write(self, key, value):
        self.variables[key].ValueConverted = value

    def pulse(self, key):
        self.write(key, 0)
        time.sleep(self.profile["command_hold_s"])
        self.write(key, 1)
        time.sleep(self.profile["command_hold_s"])
        self.write(key, 0)

    def wait(self, predicate, kind, label):
        timeouts = self.profile["timeouts"]
        wait_until(
            predicate,
            timeouts[kind],
            timeouts["poll"],
            label,
        )

    def require_idle(self):
        if self.recorder.State != self.profile["recorder_states"]["idle"]:
            raise RuntimeError(
                "Recorder is not idle; an existing acquisition must not be interrupted."
            )
        if self.read("maneuver_state") != 5:
            raise RuntimeError(
                "Maneuver is not Waiting (5). Stop and inspect the existing experiment first."
            )

    def begin_measurement(self):
        calibration = self.application.CalibrationManagement
        if calibration.State != self.profile["calibration_started_state"]:
            calibration.StartOnlineCalibration()
            self.wait(
                lambda: calibration.State == self.profile["calibration_started_state"],
                "start",
                "Online calibration did not start.",
            )
        if not self.measurement.IsMeasuring:
            self.measurement.Start()
            self.wait(
                lambda: bool(self.measurement.IsMeasuring),
                "start",
                "Measurement did not start.",
            )

    def reset_controller(self):
        self.write("enable", 0)
        self.write("reset", 0)
        self.wait(
            lambda: self.read("reset_applied") == 0,
            "reset",
            "resetApplied did not clear.",
        )
        self.write("reset", 1)
        self.wait(
            lambda: self.read("reset_applied") == 1,
            "reset",
            "Controller did not acknowledge reset.",
        )

    def verify_plant_reset(self):
        self.wait(
            lambda: self.read("maneuver_state") == 5
            and abs(self.read("maneuver_time")) <= self.profile["reset_tolerance_s"],
            "reset",
            "Plant did not return to Waiting and native time zero.",
        )

    def release_reset(self):
        self.write("reset", 0)
        self.wait(
            lambda: self.read("reset_applied") == 0,
            "reset",
            "Controller reset release not acknowledged.",
        )

    def write_binding(self, binding, value):
        variable = self.find(binding["variable_path"])
        if not variable.IsWritable:
            raise RuntimeError(
                "Mapped variable is read-only: " + binding["variable_path"]
            )
        variable.ValueConverted = value

    def read_binding(self, binding):
        return self.find(binding["variable_path"]).ValueConverted

    def start_recording(self, path):
        path = Path(path)
        if path.exists():
            raise FileExistsError("Native recording already exists: " + str(path))
        self.recorder.Active = True
        self.recorder.WriteToFileEnabled = True
        self.recorder.AutomaticNamingEnabled = False
        self.recorder.AutomaticSaveDialogEnabled = False
        self.recorder.StartCondition.Enabled = False
        self.recorder.StopCondition.Enabled = False
        # Absolute BaseFileName is used by the lab branch's run_single_experiment.
        self.recorder.BaseFileName = str(path)
        self.recorder.Start(False, False)
        self.wait(
            lambda: self.recorder.State == self.profile["recorder_states"]["running"],
            "start",
            "Recorder did not start.",
        )

    def check_recording(self):
        if (
            not self.measurement.IsMeasuring
            or self.recorder.State != self.profile["recorder_states"]["running"]
        ):
            raise RuntimeError("Measurement or recording stopped during the maneuver.")

    def finish_recording(self, path):
        self.recorder.Stop()
        self.wait(
            lambda: self.recorder.State == self.profile["recorder_states"]["idle"],
            "save",
            "Recorder did not finalize.",
        )
        expected = Path(path)
        found = None

        def finalized():
            nonlocal found
            files = self.recorder.LastRecordedFiles
            files = [files] if isinstance(files, str) else list(files)
            for filename in files:
                candidate = Path(filename)
                if (
                    candidate.name.casefold() == expected.name.casefold()
                    and candidate.is_file()
                    and candidate.stat().st_size
                ):
                    found = candidate
                    return True
            return False

        self.wait(
            finalized,
            "save",
            "Expected finalized native file was not reported by ControlDesk.",
        )
        return found

    def stop_owned_run(self):
        self.write("enable", 0)
        if self.read("maneuver_state") != 5:
            self.pulse("maneuver_stop")
        self.wait(
            lambda: self.read("maneuver_state") == 5,
            "reset",
            "Owned maneuver did not stop.",
        )
        self.recorder.Stop()
        self.wait(
            lambda: self.recorder.State == self.profile["recorder_states"]["idle"],
            "save",
            "Owned recorder did not finalize during cleanup.",
        )
        self.write("reset", 0)

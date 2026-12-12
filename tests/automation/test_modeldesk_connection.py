"""Hardware-free verification of explicit ModelDesk COM connection selection."""
from pathlib import Path
import sys
import tempfile
import types
import unittest
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src" / "+automation"))
from scalexio_automation.modeldesk import ModelDesk
from scalexio_automation.definitions import check_live_profile


class ModelDeskConnectionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        project_file = Path(self.temp.name) / "test.CDP"
        project_file.touch()
        self.profile = {
            "modeldesk_project": str(project_file),
            "experiment_index": 0,
            "experiment_name": "Experiment_001",
        }
        selected = types.SimpleNamespace(Name="Experiment_001", Activate=Mock())
        project = types.SimpleNamespace(Experiments=types.SimpleNamespace(Item=Mock(return_value=selected)))
        self.app = types.SimpleNamespace(OpenProject=Mock(return_value=project))
        self.client = types.ModuleType("win32com.client")
        self.client.GetActiveObject = Mock(return_value=self.app)
        self.client.Dispatch = Mock(return_value=self.app)
        parent = types.ModuleType("win32com")
        parent.client = self.client
        fake_modules = patch.dict(sys.modules, {"win32com": parent, "win32com.client": self.client})
        fake_modules.start()
        self.addCleanup(fake_modules.stop)

    def test_default_attaches_only_to_active_object(self):
        ModelDesk(self.profile).connect()
        self.client.GetActiveObject.assert_called_once_with("ModelDesk.Application")
        self.client.Dispatch.assert_not_called()

    def test_explicit_com_activation_uses_verified_factory(self):
        self.profile["modeldesk_connection"] = "com_activation"
        self.client.GetActiveObject.side_effect = RuntimeError("No ROT object")
        ModelDesk(self.profile).connect()
        self.client.Dispatch.assert_called_once_with("ModelDesk.Application")
        self.client.GetActiveObject.assert_not_called()

    def test_active_object_failure_does_not_launch_implicitly(self):
        self.client.GetActiveObject.side_effect = RuntimeError("No ROT object")
        with self.assertRaisesRegex(RuntimeError, "No ROT object"):
            ModelDesk(self.profile).connect()
        self.client.Dispatch.assert_not_called()

    def test_invalid_mode_is_rejected_before_device_access(self):
        self.profile["modeldesk_connection"] = "unknown"
        with self.assertRaisesRegex(ValueError, "connection"):
            ModelDesk(self.profile).connect()
        with self.assertRaisesRegex(ValueError, "connection"):
            check_live_profile(self.profile)
        self.client.Dispatch.assert_not_called()
        self.client.GetActiveObject.assert_not_called()


if __name__ == "__main__":
    unittest.main()

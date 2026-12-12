"""Passive metadata must not interrupt a research run on overruns."""
import sys
from pathlib import Path
import unittest
from types import SimpleNamespace as NS
from unittest.mock import Mock
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"src/+automation"))
from scalexio_automation.task_health import TaskHealth
from scalexio_automation.controldesk import ControlDesk
from scalexio_automation.waiting import observe_maneuver

class PassiveTests(unittest.TestCase):
    def test_overruns_are_metadata(self):
        counts=iter([149,151])
        health=TaskHealth(lambda: next(counts))
        health.sample()
        result=health.sample()
        self.assertEqual(result["overrun_delta"],2)
        self.assertIsNone(result["fault"])
    def test_no_health_calls_in_observer(self):
        samples=iter([(3,0),(4,8),(5,0)])
        backend=NS(check_recording=lambda:None,maneuver_sample=lambda:next(samples),health_sample=Mock())
        observe_maneuver(backend,{"start":1,"run":1,"poll":0.01},lambda *a,**k:None,sleep=lambda _:None)
        backend.health_sample.assert_not_called()
    def test_unavailable_snapshot_does_not_abort(self):
        c=ControlDesk({})
        c.health_warning="unavailable"
        self.assertEqual(c.health_sample()["warning"],"unavailable")
    def test_failed_target_does_not_block_recorder_cleanup(self):
        c=ControlDesk({}); c.health_fault=True;c.health_warning=None
        c.native_path=Path("partial.mf4")
        c.finish_recording=Mock(return_value=c.native_path)
        c.stop_measurement=Mock()
        c.write=Mock(side_effect=AssertionError("No target commands allowed"))
        with self.assertRaises(RuntimeError): c.stop_owned_run()
        c.finish_recording.assert_called_once_with(c.native_path)
        c.write.assert_not_called()
        c.stop_measurement.assert_called_once()
        self.assertEqual(c.cleanup_evidence["partial_recording"],"partial.mf4")

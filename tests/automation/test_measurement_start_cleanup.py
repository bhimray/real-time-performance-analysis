import sys,unittest
from pathlib import Path
from types import SimpleNamespace as NS
from unittest.mock import Mock
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'src/+automation'))
from scalexio_automation.controldesk import ControlDesk
class StartupTests(unittest.TestCase):
 def test_original_exception_survives_failed_start_and_diagnostics(self):
  failure=RuntimeError('COM measurement refused')
  c=ControlDesk({'calibration_started_state':1});c.application=NS(CalibrationManagement=NS(State=1))
  c.measurement=NS(IsMeasuring=False,Start=Mock(side_effect=failure),Stop=Mock());c.recorder=NS(State=0)
  with self.assertRaises(RuntimeError) as caught:c.begin_measurement()
  self.assertIs(caught.exception,failure)
  self.assertIn('measurement-start diagnostics',failure.__notes__[0])
  c.stop_measurement();c.measurement.Start.assert_called_once();c.measurement.Stop.assert_not_called()
 def test_stop_measurement_is_idempotent(self):
  c=ControlDesk({});m=NS(IsMeasuring=True)
  def stop():m.IsMeasuring=False
  m.Stop=Mock(side_effect=stop);c.measurement=m
  c.wait=lambda predicate,*args:self.assertTrue(predicate())
  c.stop_measurement();c.stop_measurement();m.Stop.assert_called_once()
if __name__=='__main__':unittest.main()

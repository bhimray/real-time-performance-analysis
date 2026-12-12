import unittest
from types import SimpleNamespace as NS
from unittest.mock import Mock
from post_capture import reset_and_stop_measurement


class PostCaptureTests(unittest.TestCase):
    def setup_control(self):
        calls = []
        control = NS(
            write=lambda *a: calls.append('disable'),
            reset_controller=lambda: calls.append('controller_reset'),
            verify_plant_reset=lambda: calls.append('verify_asm'),
            release_reset=lambda: calls.append('release_reset'),
            read=lambda key: 0,
            stop_measurement=lambda: calls.append('measurement_stop'))
        experiment = NS(ManeuverControl=NS(Reset=lambda: calls.append('asm_reset')))
        return control, experiment, calls

    def test_reset_order_and_disabled_result(self):
        c, e, calls = self.setup_control()
        result = reset_and_stop_measurement(c, e)
        self.assertEqual(calls, ['disable','controller_reset','asm_reset','verify_asm',
                                 'release_reset','verify_asm','measurement_stop'])
        self.assertTrue(result['measurement_stopped'])
        self.assertTrue(result['controller_disabled'])

    def test_measurement_stops_when_reset_fails(self):
        c, e, calls = self.setup_control()
        e.ManeuverControl.Reset = Mock(return_value=False)
        with self.assertRaisesRegex(RuntimeError, 'reset was rejected'):
            reset_and_stop_measurement(c, e)
        self.assertEqual(calls[-1], 'measurement_stop')
        self.assertNotIn('release_reset', calls)

    def test_measurement_failure_preserves_reset_error(self):
        c, e, calls = self.setup_control()
        e.ManeuverControl.Reset = Mock(return_value=False)
        c.stop_measurement = Mock(side_effect=RuntimeError('measurement error'))
        with self.assertRaisesRegex(RuntimeError, 'reset was rejected.*measurement error'):
            reset_and_stop_measurement(c, e)
        c.stop_measurement.assert_called_once()


if __name__ == '__main__': unittest.main()

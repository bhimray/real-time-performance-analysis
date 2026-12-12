"""Synthetic regression tests for ModelDesk terminal clock reset."""
import sys
from pathlib import Path
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "src/+automation"))
from scalexio_automation.waiting import observe_maneuver

class WaitingTests(unittest.TestCase):
    def observe(self, samples):
        class Backend:
            def __init__(self): self.samples = iter(samples)
            def check_recording(self): pass
            def maneuver_sample(self): return next(self.samples)
        return observe_maneuver(Backend(), {"start":1,"run":1,"poll":0.001},
                                lambda *a, **k: None, sleep=lambda _:None)
    def test_terminal_reset(self):
        result=self.observe([(3,0.1),(3,7.9),(4,8.0),(5,0.0)])
        self.assertTrue(result["terminal_clock_reset_observed"])
        self.assertEqual(result["last_native_time_before_waiting_s"],8.0)
        self.assertEqual(result["last_native_maneuver_time_s"],0.0)
    def test_monotonic_terminal(self):
        self.assertFalse(self.observe([(3,0.1),(4,8),(5,8.2)])["terminal_clock_reset_observed"])
    def test_running_regression(self):
        with self.assertRaisesRegex(RuntimeError,"backwards"):
            self.observe([(3,2),(3,0)])
    def test_stopping_nonzero_regression(self):
        with self.assertRaisesRegex(RuntimeError,"backwards"):
            self.observe([(3,2),(4,1)])
    def test_clock_reset_precedes_waiting_sample(self):
        result=self.observe([(3,2),(4,8),(4,0),(5,0)])
        self.assertTrue(result["terminal_clock_reset_observed"])
        self.assertEqual(result["last_native_time_before_waiting_s"],8)
    def test_clock_resets_on_first_stopping_sample(self):
        result=self.observe([(3,7.9),(4,0),(5,0)])
        self.assertTrue(result["stopping_observed"])
        self.assertEqual(result["last_native_time_before_waiting_s"],7.9)
    def test_pending_reset_does_not_accept_running(self):
        with self.assertRaisesRegex(RuntimeError,"nonterminal"):
            self.observe([(3,2),(4,8),(4,0),(3,9)])
    def test_unconfirmed_terminal_reset_times_out(self):
        ticks=iter([0,0,0,0,0,0,0,0,2,2,2,2,2])
        class Backend:
            samples=iter([(3,2),(4,0),(4,0)])
            def check_recording(self): pass
            def maneuver_sample(self): return next(self.samples)
        # Deterministic host-clock timeout, without a live target or sleeping.
        current=[0]
        def clock(): return current[0]
        def sleep(_): current[0]+=0.6
        with self.assertRaisesRegex(RuntimeError,"not confirmed"):
            observe_maneuver(Backend(),{"start":10,"run":10,"poll":0.1,"terminal_reset":0.5},
                             lambda *a,**k:None,clock=clock,sleep=sleep)
    def test_waiting_without_sampled_stopping_is_confirmed(self):
        result = self.observe([(3,7.662),(5,0),(5,0)])
        self.assertFalse(result["stopping_observed"])
        self.assertEqual(result["waiting_confirmations"], 2)
        self.assertEqual(result["last_native_time_before_waiting_s"], 7.662)
    def test_waiting_confirmation_rejects_restart(self):
        with self.assertRaisesRegex(RuntimeError, "nonterminal|backwards"):
            self.observe([(3,7.662),(5,0),(3,0.1)])
    def test_nonzero_waiting_regression_still_fails(self):
        with self.assertRaisesRegex(RuntimeError,"backwards"):
            self.observe([(3,2),(4,8),(5,1)])
if __name__ == "__main__": unittest.main()

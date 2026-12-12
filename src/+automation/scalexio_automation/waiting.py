"""Bounded host-state polling, with injectable clocks for hardware-free tests."""

import time
import math


def wait_until(
    predicate, timeout, interval, label, clock=time.monotonic, sleep=time.sleep
):
    deadline = clock() + timeout
    while not predicate():
        remaining = deadline - clock()
        if remaining <= 0:
            raise TimeoutError(label)
        sleep(min(interval, remaining))


def observe_maneuver(backend, timeouts, event, clock=time.monotonic, sleep=time.sleep):
    start_deadline = clock() + timeouts["start"]
    run_deadline = clock() + timeouts["run"]
    seen_running = False
    seen_stopping = False
    last_state = None
    previous_native = None
    waiting_confirmations = 0
    reset_pending_at = None
    last_before_reset = None
    reset_grace = timeouts.get("terminal_reset", 1.0)
    if not math.isfinite(reset_grace) or reset_grace <= 0:
        raise ValueError("terminal_reset must be finite and positive.")
    while True:
        backend.check_recording()
        state, native_time = backend.maneuver_sample()
        if state not in (1, 2, 3, 4, 5):
            raise RuntimeError("Unexpected maneuver state: " + str(state))
        if not math.isfinite(native_time) or native_time < 0:
            raise RuntimeError("Invalid native maneuver time.")
        # State and time are separate COM reads. A terminal clock reset can be
        # visible one sample before the Waiting state reaches the host.
        backwards = previous_native is not None and native_time < previous_native
        reset_candidate = (
            seen_running and (seen_stopping or state in (4, 5))
            and state in (4, 5) and native_time == 0
            and previous_native is not None and previous_native > 0
        )
        if backwards and reset_candidate and reset_pending_at is None:
            reset_pending_at = clock()
            last_before_reset = previous_native
            event("terminal_clock_reset_pending", state=state,
                  previous_native_time_s=previous_native, native_maneuver_time_s=native_time)
        elif backwards and not reset_candidate:
            event("native_clock_regression", state=state, previous_state=last_state,
                  previous_native_time_s=previous_native, native_maneuver_time_s=native_time)
            raise RuntimeError(
                f"Native maneuver clock moved backwards: state={state}, previous_state={last_state}, "
                f"previous_time={previous_native}, current_time={native_time}."
            )
        if reset_pending_at is not None:
            if state not in (4, 5) or native_time != 0:
                raise RuntimeError("Terminal clock reset was followed by a nonterminal sample; possible restart.")
            if state != 5 and clock() - reset_pending_at >= reset_grace:
                raise RuntimeError("Terminal clock reset was not confirmed by Waiting within "
                                   f"{reset_grace}s; last state={state}, time={native_time}.")
        terminal_clock_reset = reset_pending_at is not None and state == 5
        if reset_pending_at is None:
            last_before_reset = previous_native
            previous_native = native_time
        if state != last_state:
            event("maneuver_state", state=state, native_maneuver_time_s=native_time)
            last_state = state
        if state == 3:
            if seen_stopping:
                raise RuntimeError(
                    "Running resumed after Stopping; inspect the maneuver definition."
                )
            seen_running = True
        elif state == 4:
            if not seen_running:
                raise RuntimeError("Running was not observed before Stopping.")
            seen_stopping = True
        elif state == 5 and seen_running:
            if not seen_stopping:
                if native_time != 0:
                    raise RuntimeError("Waiting without Stopping requires native time zero.")
                waiting_confirmations += 1
                if waiting_confirmations < 2:
                    sleep(min(timeouts["poll"], max(0, run_deadline - clock())))
                    if clock() >= run_deadline:
                        raise TimeoutError("Waiting confirmation exceeded the overall run deadline.")
                    continue
                event("stopping_not_sampled", state=5, native_maneuver_time_s=0,
                      waiting_confirmations=waiting_confirmations)
            return {
                "running_observed": True,
                "stopping_observed": seen_stopping,
                "waiting_confirmations": waiting_confirmations,
                "final_state": 5,
                "last_native_maneuver_time_s": native_time,
                "terminal_clock_reset_observed": terminal_clock_reset,
                "last_native_time_before_waiting_s": last_before_reset,

            }
        if not seen_running and clock() >= start_deadline:
            raise TimeoutError(
                "Maneuver did not reach Running before the startup deadline."
            )
        if clock() >= run_deadline:
            raise TimeoutError(
                "Maneuver did not finish Stopping before the overall run deadline."
            )
        sleep(min(timeouts["poll"], max(0, run_deadline - clock())))

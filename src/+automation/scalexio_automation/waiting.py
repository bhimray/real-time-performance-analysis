"""Bounded host-state polling, with injectable clocks for hardware-free tests."""

import time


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
    while True:
        backend.check_recording()
        state, native_time = backend.maneuver_sample()
        if state not in (1, 2, 3, 4, 5):
            raise RuntimeError("Unexpected maneuver state: " + str(state))
        if previous_native is not None and native_time < previous_native:
            raise RuntimeError(
                "Native maneuver clock moved backwards; no rounding or renumbering applied."
            )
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
                raise RuntimeError(
                    "Stopping state 4 was not observed; retain the recording and review."
                )
            return {
                "running_observed": True,
                "stopping_observed": True,
                "final_state": 5,
                "last_native_maneuver_time_s": native_time,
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

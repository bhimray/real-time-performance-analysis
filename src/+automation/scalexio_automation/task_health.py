"""Read-only task counter monitoring; never starts or reloads a target."""
import math
import time

OVERRUN_PATH = ('Platform()://nmpc_controller_updated_R2024b/Simulation and RTOS/'
                'Task Information Variables/Periodic Task 2/Overrun Count')


class TaskHealth:
    def __init__(self, read_count, max_new_overruns=None, clock=time.monotonic):
        self.read_count = read_count
        self.clock = clock
        self.allowed = max_new_overruns
        if max_new_overruns is not None and (isinstance(max_new_overruns, bool) or not isinstance(max_new_overruns, int) or max_new_overruns < 0):
            raise ValueError('max_new_overruns must be a nonnegative integer.')
        self.baseline = None
        self.last = None
        self.fault = None

    def sample(self):
        count = float(self.read_count())
        if not math.isfinite(count) or count < 0 or count != int(count):
            self.fault = 'Invalid task overrun counter.'
            raise RuntimeError(self.fault)
        count = int(count)
        if self.baseline is None:
            self.baseline = count
        if self.last is not None and count < self.last:
            self.fault = 'Task overrun counter reset during acquisition; possible application restart.'
        self.last = count
        if self.allowed is not None and count - self.baseline > self.allowed:
            self.fault = f'Task overrun budget exceeded: start={self.baseline}, last={count}, new={count-self.baseline}.'
        result = self.snapshot()
        if self.fault:
            raise RuntimeError(self.fault)
        return result

    def snapshot(self):
        return dict(overrun_start=self.baseline, overrun_last=self.last,
                    overrun_delta=None if self.last is None else self.last-self.baseline,
                    max_new_overruns=self.allowed, fault=self.fault,
                    application_state='not_verified_by_this_counter')

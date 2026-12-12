"""AURELION synchronization using the dSPACE support template's REST sequence."""

import time
from pathlib import Path
from urllib.parse import quote
from .waiting import wait_until


class Aurelion:
    def __init__(self, profile):
        self.profile = profile

    def synchronize(self):
        import requests

        base = self.profile["url"].rstrip("/")
        project = Path(self.profile["project"])
        folder = project.parent if project.name.lower() == "project.json" else project
        if not (folder / "project.json").is_file():
            raise FileNotFoundError(folder / "project.json")
        response = requests.put(
            base + "/projects/openProject/" + quote(str(folder), safe=""),
            timeout=(5, 60),
        )
        response.raise_for_status()
        if response.status_code != 200:
            raise RuntimeError("Unexpected AURELION project-open response.")
        result = response.json()
        if (
            result.get("isOutdated")
            or result.get("error")
            or result.get("isCancelled") is not False
        ):
            raise RuntimeError("AURELION project opening failed or requires migration.")
        response = requests.put(
            base + "/simulation/synchronize",
            json={"autostart": False},
            timeout=(5, self.profile["sync_timeout_s"]),
        )
        response.raise_for_status()
        if response.status_code != 204:
            raise RuntimeError("Unexpected AURELION synchronization response.")
        deadline = time.monotonic() + self.profile["ready_timeout_s"]
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise TimeoutError("AURELION readiness timed out.")
            response = requests.get(
                base + "/simulation/state", timeout=(5, min(10, remaining))
            )
            response.raise_for_status()
            progress = response.json()["progress"]
            if progress is None:
                return
            if progress.get("error") is not None:
                raise RuntimeError(
                    "AURELION synchronization failed: " + str(progress["error"])
                )
            if progress.get("finished") is True:
                return
            if progress.get("finished") is not False:
                raise RuntimeError("Invalid AURELION progress.")
            time.sleep(min(0.5, max(0, deadline - time.monotonic())))

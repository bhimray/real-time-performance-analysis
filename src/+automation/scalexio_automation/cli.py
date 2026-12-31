"""Preview by default; explicit live worker with a hard outer wall-time bound."""

import argparse
import json
import math
import os
from pathlib import Path
import subprocess
import sys
from .storage import read_json, write_json
from .runner import run_campaign
from .definitions import validate_campaign


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("campaign", type=Path)
    parser.add_argument("profile", type=Path)
    parser.add_argument(
        "--mode", choices=["preview", "apply", "acquire"], default="preview"
    )
    parser.add_argument("--attempt", type=int, default=1)
    parser.add_argument("--resume", action="store_true")
    parser.add_argument("--worker", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    campaign = read_json(args.campaign)
    profile = read_json(args.profile)
    validate_campaign(campaign)
    if args.mode == "preview":
        result = run_campaign(campaign, profile, mode="preview")
        print(json.dumps(result, indent=2))
        return 0
    if not args.worker:
        command = [
            sys.executable,
            "-m",
            "scalexio_automation.cli",
            str(args.campaign.resolve()),
            str(args.profile.resolve()),
            "--mode",
            args.mode,
            "--attempt",
            str(args.attempt),
            "--worker",
        ]
        if args.resume:
            command.append("--resume")
        environment = os.environ.copy()
        source = str(Path(__file__).resolve().parent.parent)
        environment["PYTHONPATH"] = (
            source + os.pathsep + environment.get("PYTHONPATH", "")
        )
        timeout = profile.get("campaign_wall_timeout_s", 3600)
        if (
            isinstance(timeout, bool)
            or not isinstance(timeout, (int, float))
            or not math.isfinite(timeout)
            or timeout <= 0
        ):
            raise ValueError("Require a finite positive campaign wall-time bound.")
        try:
            return subprocess.run(
                command,
                env=environment,
                timeout=timeout,
                check=False,
            ).returncode
        except subprocess.TimeoutExpired:
            root = (
                Path(profile.get("data_root_override") or campaign["data_root"])
                / "S4"
                / "F1"
                / "acquisition"
            )
            if "acquisition_subfolder" in campaign:
                root = root / campaign["acquisition_subfolder"]
            write_json(
                root / "supervisor_interruption.json",
                {
                    "reason": "worker_wall_timeout",
                    "target_state": "unknown",
                    "next_action": "Inspect target and recorder on the lab computer. No automatic retry or stale-lock removal.",
                    "note": "Terminating a Python worker does not guarantee that the real-time target stopped.",
                },
            )
            raise RuntimeError(
                "Host worker exceeded its wall-time bound. Target state is unknown; inspect before resuming."
            )
    result = run_campaign(
        campaign,
        profile,
        mode=args.mode,
        attempt=args.attempt,
        resume=args.resume,
    )
    print(
        json.dumps(
            {"mode": result["mode"], "completed_transactions": len(result["runs"])},
            indent=2,
        )
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

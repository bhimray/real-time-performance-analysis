"""Variables-first entry point. Defaults to preview with no application calls/writes."""

from pathlib import Path
import sys

PROJECT_ROOT = Path(__file__).resolve().parents[2]
CAMPAIGN_FILE = (
    PROJECT_ROOT / "data/S4/F1/acquisition/definitions/first_batch/campaign.json"
)
MACHINE_PROFILE = PROJECT_ROOT / "config/automation/scalexio_lab.local.json"
MODE = "preview"  # preview, apply, acquire
ATTEMPT = 1
RESUME = False


def main():
    sys.path.insert(0, str(PROJECT_ROOT / "src" / "+automation"))
    from scalexio_automation.cli import main as run

    arguments = [
        str(CAMPAIGN_FILE),
        str(MACHINE_PROFILE),
        "--mode",
        MODE,
        "--attempt",
        str(ATTEMPT),
    ]
    if RESUME:
        arguments.append("--resume")
    return run(arguments)


if __name__ == "__main__":
    raise SystemExit(main())

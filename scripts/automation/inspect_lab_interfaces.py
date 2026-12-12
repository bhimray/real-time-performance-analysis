"""Run on the lab computer with existing applications open. No OpenProject/Start."""

from pathlib import Path
import json
import sys

PROJECT_ROOT = Path(__file__).resolve().parents[2]


def main():
    sys.path.insert(0, str(PROJECT_ROOT / "src" / "+automation"))
    from scalexio_automation.inspect_com import inspect_running_applications

    print(json.dumps(inspect_running_applications(), indent=2))


if __name__ == "__main__":
    main()

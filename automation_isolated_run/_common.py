"""Entry-point configuration and isolated evidence paths."""
import argparse
import json
from pathlib import Path
import sys

PROJECT_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(PROJECT_ROOT / "src" / "+automation"))


def arguments(description, run=False):
    p = argparse.ArgumentParser(description=description)
    p.add_argument("--family", type=int, default=1)
    p.add_argument("--instance", type=int, default=1)
    p.add_argument("--start", choices=["warm", "cold"], default="warm")
    p.add_argument("--repetition", type=int, default=1)
    p.add_argument("--origin-m", type=float, default=25.0)
    p.add_argument("--campaign", type=Path, default=PROJECT_ROOT / "data/S4/F1/acquisition/definitions/first_batch/campaign.json")
    p.add_argument("--instance-json", type=Path)
    p.add_argument("--profile", type=Path, default=PROJECT_ROOT / "config/automation/scalexio_lab.local.json")
    if run:
        mode = p.add_mutually_exclusive_group()
        mode.add_argument("--run", action="store_true", help="Apply, download, synchronize, reset and record exactly one maneuver.")
        mode.add_argument("--preview", action="store_true", help="Print the plan and readiness gaps without device calls.")
        p.add_argument("--attempt", type=int, default=1)
    else:
        p.add_argument("--preview", action="store_true", help="Print the conversion plan; do not connect or edit ModelDesk.")
    return p.parse_args()


def selected(args):
    from isolated_mapping import load_job, plan_instance
    job = load_job(args.instance_json or args.campaign, args.family, args.instance, args.start, args.repetition)
    return job, plan_instance(job, args.origin_m)


def profile_data(args):
    return json.loads(args.profile.read_text(encoding="utf-8-sig"))


def evidence_root(profile):
    configured = profile.get("data_root_override")
    if not configured or not Path(configured).is_absolute():
        raise ValueError("Set data_root_override to the configured scientific-data root.")
    return Path(configured).resolve() / "S4" / "F1" / "isolated_runs"


def initialize_evidence(profile):
    from scalexio_automation.storage import ensure_map
    root = evidence_root(profile)
    ensure_map(root, root)
    guide = root / "README.md"
    marker = "automation_isolated_run"
    if marker not in guide.read_text(encoding="utf-8"):
        with guide.open("a", encoding="utf-8") as f:
            f.write("\nIsolated producers: automation_isolated_run/map_instance_2_modeldesk.py and "
                    "run_single_isolated_run.py. Inputs: unchanged instance JSON and the verified local profile. "
                    "Mapping reports are derived UI readbacks; raw MF4 attempts are preserved and never overwritten. "
                    "Read JSON with json.load or MATLAB jsondecode. Capture completion is not S4 validation. "
                    "See [source and commands](https://github.com/bhimray/real-time-performance-analysis/tree/scalexio_model_lab/automation_isolated_run).\n")
    parent_guide = root.parent / "README.md"
    if not parent_guide.exists():
        parent_guide.write_text("# Family 1 data\n\nScenario definitions and acquisition evidence; inspect each child map for provenance.\n", encoding="utf-8")
    link = "[Isolated run tests](isolated_runs/README.md)"
    if link not in parent_guide.read_text(encoding="utf-8"):
        with parent_guide.open("a", encoding="utf-8") as f: f.write("\n- " + link + "\n")
    return root


def write_mapping_report(profile, job, result):
    from scalexio_automation.storage import ensure_map, write_json
    root = initialize_evidence(profile)
    folder = root / "mapping"
    ensure_map(folder, root)
    file = folder / (job["recording"] + ".json")
    write_json(file, result)
    return file

"""Preview or execute an explicit six-state Family 1 campaign; preview by default."""

import argparse
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src" / "+automation"))
from scalexio_automation.runner import run_campaign
from scalexio_automation.storage import read_json


def formulation_issues(campaign, profile, build_manifest):
    """Check the declared build and model contract before any application calls."""
    expected = campaign.get("controller_contract", {})
    issues = []
    if not campaign.get("acquisition_subfolder"):
        issues.append("Require a named acquisition subfolder to isolate new-formulation recordings.")
    if expected.get("state_dimension") != 6 or expected.get("solver_input_units") != "normalized":
        issues.append("Campaign must declare the six-state normalized-input formulation.")
    if not build_manifest.is_file():
        issues.append("SCALEXIO build manifest missing: " + str(build_manifest))
    else:
        saved = read_json(build_manifest)
        config = saved.get("config", {})
        comparisons = {
            "nx": expected.get("state_dimension"),
            "formulation_id": expected.get("formulation_id"),
            "input_scale": expected.get("physical_input_scale"),
            "N": expected.get("horizon"),
            "Ts": expected.get("sample_time_s"),
            "cond_N": expected.get("condensing_horizon"),
        }
        for field, value in comparisons.items():
            if config.get(field) != value:
                issues.append(f"Build {field} does not match the campaign: {config.get(field)!r} vs {value!r}.")
        if saved.get("target") != "SCALEXIO_LNX64":
            issues.append("Build manifest does not identify SCALEXIO_LNX64.")
    if profile.get("six_state_ports_verified") is not True:
        issues.append("Confirm six-state ports and normalized-to-physical output gains in the loaded model.")
    return issues


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--campaign", type=Path, default=ROOT / "data/S4/F1/acquisition/definitions/six_state_20train_30cal/campaign.json")
    parser.add_argument("--profile", type=Path, default=ROOT / "config/automation/scalexio_lab.example.json")
    parser.add_argument("--build-manifest", type=Path, default=ROOT / "buildSCALEXIO/build_manifest.json")
    parser.add_argument("--mode", choices=["preview", "apply", "acquire"], default="preview")
    parser.add_argument("--attempt", type=int, default=1)
    parser.add_argument("--resume", action="store_true")
    args = parser.parse_args(argv)
    campaign = read_json(args.campaign)
    profile = read_json(args.profile)
    # Preview validates every scene binding without COM, HTTP, target access or writes.
    preview = run_campaign(campaign, profile, mode="preview")
    issues = formulation_issues(campaign, profile, args.build_manifest)
    mappings = sorted({issue for plan in preview["plans"] for issue in plan["issues"]})
    summary = {
        "mode": args.mode,
        "jobs": preview["jobs"],
        "training_instances": sorted({job["instance"]["instance_id"] for job in campaign["jobs"] if job["split"] == "training"}),
        "calibration_instances": sorted({job["instance"]["instance_id"] for job in campaign["jobs"] if job["split"] == "calibration"}),
        "device_calls_in_preview": preview["device_calls"],
        "formulation_issues": issues,
        "mapping_issues": mappings,
    }
    print(json.dumps(summary, indent=2))
    if args.mode == "preview":
        return 0
    if issues or mappings:
        raise ValueError("Live run blocked by the reported build/model or parameter-mapping issues.")
    # Reuse the finite lab worker, recorder journaling and hard outer timeout.
    from scalexio_automation.cli import main as run_worker
    arguments = [str(args.campaign), str(args.profile), "--mode", args.mode, "--attempt", str(args.attempt)]
    if args.resume:
        arguments.append("--resume")
    return run_worker(arguments)


if __name__ == "__main__":
    raise SystemExit(main())

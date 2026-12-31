"""Validate portable instance/campaign data and construct explicit parameter writes."""

import math
import re
from pathlib import Path

REQUIRED_SOURCES = (
    "instance.ego.initial_longitudinal_speed_mps",
    "instance.ego.initial_state.0",
    "instance.ego.initial_state.1",
    "instance.ego.initial_station_m",
    "instance.reference.speed_mps",
    "instance.friction_coefficient",
    "instance.road.lane_width_m",
    "instance.road.bounds_m.0",
    "instance.road.bounds_m.1",
    "instance.timing.duration_s",
    "instance.obstacles.0.initial_station_m",
    "instance.obstacles.0.lateral_position_m",
    "instance.obstacles.0.initial_speed_mps",
    "instance.obstacles.0.acceleration_mps2",
    "instance.obstacles.0.braking_start_s",
    "instance.obstacles.1.initial_station_m",
    "instance.obstacles.1.lateral_position_m",
    "instance.obstacles.1.initial_speed_mps",
    "acquisition_start",
)


def source_value(job, path):
    value = job
    for component in path.split("."):
        value = value[int(component)] if isinstance(value, list) else value[component]
    return value


def finite_tree(value):
    if isinstance(value, dict):
        return all(finite_tree(item) for item in value.values())
    if isinstance(value, list):
        return all(finite_tree(item) for item in value)
    return not isinstance(value, float) or math.isfinite(value)


def validate_campaign(campaign):
    if campaign.get("schema_version") != 1 or campaign.get("family") != 1:
        raise ValueError("Expected a schema-1 Family 1 campaign.")
    root = Path(campaign["data_root"])
    if not root.is_absolute():
        raise ValueError(
            "data_root must be resolved by the MATLAB exporter on the execution computer."
        )
    if "acquisition_subfolder" in campaign:
        folder = campaign["acquisition_subfolder"]
        if not isinstance(folder, str) or not re.fullmatch(r"[A-Za-z0-9_-]+", folder):
            raise ValueError("acquisition_subfolder must be a simple campaign name.")
    jobs = campaign["jobs"]
    if isinstance(jobs, dict):
        jobs = [jobs]  # MATLAB jsonencode scalar-struct convention.
        campaign["jobs"] = jobs
    if not jobs:
        raise ValueError("The finite campaign contains no jobs.")
    recordings = set()
    for job in jobs:
        instance = job["instance"]
        instance_id = instance["instance_id"]
        if (
            isinstance(instance_id, bool)
            or int(instance_id) != instance_id
            or not 1 <= instance_id <= 200
        ):
            raise ValueError("Require numeric development instance IDs 1:200.")
        split = "training" if instance_id <= 150 else "calibration"
        if instance["family_id"] != 1 or job["split"] != split:
            raise ValueError(
                "Family/instance/split mismatch; never infer split from recording names."
            )
        if job["acquisition_start"] not in ("warm", "cold"):
            raise ValueError("Unknown acquisition initialization.")
        name = job["recording"]
        if (
            not re.fullmatch(r"F1_\d{4}_(warm|cold)_run\d{2,}", name)
            or name in recordings
        ):
            raise ValueError(
                "Recording names must be unique readable instance/start/run identities."
            )
        parsed = re.fullmatch(r"F1_(\d{4})_(warm|cold)_run(\d{2,})", name)
        run_number = job.get("run_number")
        if (
            int(parsed[1]) != instance_id
            or parsed[2] != job["acquisition_start"]
            or isinstance(run_number, bool)
            or not isinstance(run_number, (int, float))
            or int(run_number) != run_number
            or run_number < 1
            or int(parsed[3]) != run_number
        ):
            raise ValueError(
                "Recording filename disagrees with the declared instance/start/run."
            )
        if instance.get("seed") != 1000 + instance_id:
            raise ValueError(
                "Instance seed disagrees with the saved Family 1 generator identity."
            )
        recordings.add(name)
        if not finite_tree(instance):
            raise ValueError("Nonfinite instance values are not executable settings.")
        if instance["road"]["curvature_per_m"] != 0:
            raise ValueError("Family 1 requires the declared straight road.")
    return campaign


def parameter_plan(job, profile):
    writes = []
    issues = []
    covered = set()
    for binding in profile.get("bindings", []):
        source = binding["source"]
        if binding.get("verified") is not True:
            issues.append("Unverified parameter binding: " + source)
            continue
        if binding.get("owner") not in ("experiment", "project", "controller"):
            raise ValueError("Binding owner must be experiment, project or controller.")
        for tolerance in ("absolute_tolerance", "relative_tolerance"):
            value = binding.get(tolerance, 1e-9)
            if (
                isinstance(value, bool)
                or not isinstance(value, (int, float))
                or not math.isfinite(value)
                or value < 0
            ):
                raise ValueError("Binding tolerances must be finite and nonnegative.")
        value = source_value(job, source)
        if "values" in binding:
            value = binding["values"][str(value)]
        if isinstance(value, (int, float)) and not isinstance(value, bool):
            value = value * binding.get("scale", 1.0) + binding.get("offset", 0.0)
        if not finite_tree(value):
            raise ValueError("Nonfinite converted parameter: " + source)
        if binding["owner"] == "controller":
            if not binding.get("variable_path"):
                raise ValueError(
                    "Controller binding needs an exact ControlDesk variable path."
                )
        else:
            steps = binding.get("path", [])
            if not steps or set(steps[-1]) != {"attr"}:
                raise ValueError(
                    "COM binding must end at an explicitly verified property."
                )
            for step in steps:
                if len(step) != 1 or not set(step) <= {"attr", "item"}:
                    raise ValueError(
                        "Only property and Item selectors are supported; no executable expressions."
                    )
                if "attr" in step and not re.fullmatch(
                    r"[A-Za-z][A-Za-z0-9_]*", step["attr"]
                ):
                    raise ValueError("Invalid property name.")
        writes.append({"binding": binding, "value": value})
        covered.add(source)
    issues.extend(
        "Missing mapping: " + key for key in REQUIRED_SOURCES if key not in covered
    )
    if profile.get("controller_scene_mapping_verified") is not True:
        issues.append(
            "Verify that controller horizon/reference scene values match this same instance."
        )
    return writes, issues


def check_live_profile(profile):
    required = [
        "modeldesk_project",
        "experiment_name",
        "experiment_index",
        "road_name",
        "scenario_name",
        "application_build_identity",
        "controls",
        "recorder_states",
        "required_signal_paths",
    ]
    missing = [
        key for key in required if not profile.get(key) and key != "experiment_index"
    ]
    if missing or profile.get("experiment_index") is None:
        raise ValueError(
            "Incomplete lab profile: "
            + ", ".join(
                missing + ["experiment_index"]
                if profile.get("experiment_index") is None
                else missing
            )
        )
    if profile.get("application_identity_confirmed") is not True:
        raise ValueError(
            "Confirm the already-loaded SCALEXIO application identity on the lab computer."
        )
    for key in (
        "reset",
        "reset_applied",
        "enable",
        "maneuver_stop",
        "maneuver_time",
        "maneuver_state",
    ):
        if not profile["controls"].get(key):
            raise ValueError("Missing verified control path: " + key)
    for flag in (
        "download_resources_verified",
        "coordinate_mapping_verified",
        "recorder_selection_verified",
    ):
        if profile.get(flag) is not True:
            raise ValueError("Verify the lab-specific contract: " + flag)
    for resource in profile.get("additional_downloads", []):
        if resource.get("verified") is not True or not resource.get("path"):
            raise ValueError(
                "Additional ModelDesk downloads need verified object paths."
            )
    index = profile["experiment_index"]
    if isinstance(index, bool) or not isinstance(index, int) or index < 0:
        raise ValueError("Experiment index must be a verified nonnegative integer.")
    for timing in ("command_hold_s", "reset_tolerance_s"):
        value = profile.get(timing)
        if (
            isinstance(value, bool)
            or not isinstance(value, (int, float))
            or not math.isfinite(value)
            or value < 0
        ):
            raise ValueError("Require a finite nonnegative timing setting: " + timing)
    if not profile.get("calibration_started_state"):
        raise ValueError("Supply the installed online calibration state value.")
    timeouts = profile.get("timeouts", {})
    for key in ("reset", "start", "run", "save", "poll"):
        value = timeouts.get(key)
        if (
            isinstance(value, bool)
            or not isinstance(value, (int, float))
            or not math.isfinite(value)
            or value <= 0
        ):
            raise ValueError("Require a finite positive timeout: " + key)
    if not profile["required_signal_paths"]:
        raise ValueError("Declare the required acquisition signal paths.")

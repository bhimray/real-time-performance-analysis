"""Finite, serial acquisition transactions with explicit resume and failure evidence."""

import json
import time
from pathlib import Path
from .definitions import validate_campaign, parameter_plan, check_live_profile
from .storage import (
    read_json,
    write_json,
    ensure_map,
    campaign_lock,
    reserve_attempt,
    copy_native,
    validate_resume,
    write_capture_index,
)
from .waiting import observe_maneuver


def run_campaign(
    campaign,
    profile,
    *,
    mode="preview",
    attempt=1,
    resume=False,
    backend_factory=None,
    clock=time.monotonic,
    sleep=time.sleep,
):
    campaign = dict(campaign)
    if profile.get("data_root_override"):
        campaign["data_root"] = profile["data_root_override"]
    validate_campaign(campaign)
    if (
        mode not in ("preview", "apply", "acquire")
        or isinstance(attempt, bool)
        or int(attempt) != attempt
        or attempt < 1
    ):
        raise ValueError("Unknown mode or invalid explicit attempt number.")
    planned = []
    for job in campaign["jobs"]:
        writes, issues = parameter_plan(job, profile)
        planned.append({"job": job, "writes": writes, "issues": issues})
    if mode == "preview":
        return {
            "mode": "preview",
            "jobs": len(planned),
            "device_calls": 0,
            "plans": [
                {
                    "recording": row["job"]["recording"],
                    "writes": row["writes"],
                    "issues": row["issues"],
                }
                for row in planned
            ],
        }
    check_live_profile(profile)
    all_issues = [issue for row in planned for issue in row["issues"]]
    if all_issues:
        raise ValueError(
            "Resolve parameter mapping before device access: "
            + "; ".join(sorted(set(all_issues)))
        )
    if backend_factory is None:
        from .backend import LabBackend

        backend_factory = LabBackend
    root = Path(campaign["data_root"]) / "S4" / "F1" / "acquisition"
    if "acquisition_subfolder" in campaign:
        root = root / campaign["acquisition_subfolder"]
    root = root.resolve()
    results = []
    backend = None
    with campaign_lock(root):
        ensure_map(root, root)
        for row in planned:
            job = row["job"]
            if mode == "acquire":
                existing = (
                    root / "recordings" / job["recording"] / f"attempt_{attempt:02d}"
                )
                if existing.exists() and resume:
                    results.append(
                        validate_resume(
                            existing,
                            job,
                            profile["application_build_identity"],
                            profile,
                        )
                    )
                    continue
                folder = reserve_attempt(root, job["recording"], attempt)
            else:
                folder = (
                    root
                    / "configuration_checks"
                    / job["recording"]
                    / f"attempt_{attempt:02d}"
                )
                if folder.exists():
                    raise FileExistsError(
                        "Configuration evidence already exists; choose another attempt."
                    )
                ensure_map(folder, root)
            journal = {
                "recording": job["recording"],
                "instance_id": job["instance"]["instance_id"],
                "split": job["split"],
                "acquisition_start": job["acquisition_start"],
                "attempt": attempt,
                "mode": mode,
                "phase": "planned",
                "application_build_identity": profile["application_build_identity"],
                "application_identity_evidence": "operator-confirmed machine profile; not inferred from Git",
                "reference_branch": profile.get("reference_branch", ""),
                "reference_commit": profile.get("reference_commit", ""),
                "s4_validation": "pending_native_channel_validation",
                "scientific_outcome": "not_classified_by_host_orchestrator",
            }
            write_json(folder / "requested_instance.json", job)
            write_json(folder / "machine_profile.json", profile)
            write_json(folder / "run_manifest.json", journal)
            started = clock()

            def event(name, **values):
                entry = {"event": name, "host_elapsed_s": clock() - started, **values}
                with (folder / "events.jsonl").open("a", encoding="utf-8") as handle:
                    handle.write(json.dumps(entry, allow_nan=False) + "\n")

            def phase(name, **values):
                journal.update(phase=name, **values)
                write_json(folder / "run_manifest.json", journal)
                event(name)

            try:
                if backend is None:
                    backend = backend_factory(profile)
                    backend.connect()
                phase("configuring")  # Persist intent before an external mutation.
                applied = backend.apply(row["writes"])
                write_json(
                    folder / "applied_configuration.json",
                    {
                        "readbacks": applied,
                        "note": "ModelDesk properties are not proof of actual plant-state initialization.",
                    },
                )
                phase("configured")
                if mode == "apply":
                    phase("configuration_verified", s4_validation="not_acquired")
                    results.append(dict(journal))
                    continue
                phase("downloading_scene")
                backend.download_and_synchronize()
                phase("scene_ready")
                backend.reset()
                applied = backend.readback(row["writes"])
                write_json(
                    folder / "applied_configuration.json",
                    {
                        "readbacks": applied,
                        "reset_acknowledged": True,
                        "note": "Native recording must independently verify actual initial states.",
                    },
                )
                phase("reset_verified")
                native = folder / "raw" / f"{job['recording']}_attempt{attempt:02d}.mf4"
                phase("starting_recorder")
                backend.start_recording(native)
                phase("recorder_started")
                phase("starting_maneuver")
                backend.start()
                observed = observe_maneuver(
                    backend,
                    profile["timeouts"],
                    event,
                    clock=clock,
                    sleep=sleep,
                )
                phase("stopping_finished", maneuver_observations=observed)
                phase("finalizing_recorder")
                source = backend.finish(native)
                file_identity = copy_native(source, native)
                phase("capture_complete", native_recording=file_identity)
                # A collision/software failure can still have a complete acquisition.
                # Native outcome classification is deliberately not a retry criterion.
                results.append(dict(journal))
                write_capture_index(root)
            except BaseException as error:
                journal.update(
                    phase="failed",
                    failure_type=type(error).__name__,
                    failure=str(error),
                )
                try:
                    if backend is not None:
                        backend.cleanup()
                except BaseException as cleanup_error:
                    journal["cleanup_error"] = str(cleanup_error)
                write_json(folder / "run_manifest.json", journal)
                event("failed", failure=str(error))
                write_capture_index(root)
                raise
            finally:
                if backend is not None and mode == "apply":
                    backend.cleanup()
    return {"mode": mode, "runs": results, "acquisition_root": str(root)}

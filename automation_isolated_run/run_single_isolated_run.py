"""One JSON-defined, recorded isolated maneuver; preview unless --run is supplied."""
import json
import traceback
from post_capture import reset_and_stop_measurement
from recording_export import recorder_inventory, recording_stem
from measurement_storage import measurement_path, save_measurement
from pathlib import Path
from _common import arguments, selected, profile_data, evidence_root, initialize_evidence
from isolated_mapping import attach_modeldesk, apply_modeldesk, controller_road_values


def require_commissioning(profile, job):
    missing = [key for key in ["application_identity_confirmed", "coordinate_mapping_verified",
                               "controller_scene_mapping_verified", "download_resources_verified"]
               if profile.get(key) is not True]
    if not profile.get("application_build_identity"): missing.append("application_build_identity")
    if profile.get("isolated_controller_station_frame") != "absolute_road":
        missing.append("isolated_controller_station_frame=absolute_road (verify ego and fellows share road station)")
    mode_binding = next((b for b in profile.get("bindings", []) if b.get("source") == "acquisition_start"
                         and b.get("verified") is True and b.get("owner") == "controller"), None)
    fixed = (profile.get("isolated_fixed_start_mode_verified") is True
             and profile.get("isolated_fixed_start_mode") == job["acquisition_start"])
    if mode_binding is None and not fixed:
        missing.append("verified acquisition_start binding or verified fixed target warm/cold mode")
    if mode_binding and (not mode_binding.get("variable_path") or job["acquisition_start"] not in mode_binding.get("values", {})):
        missing.append("acquisition_start variable path and explicit mode value")
    if any(resource.get("verified") is not True for resource in profile.get("additional_downloads", [])):
        missing.append("verified additional download resources")
    if missing: raise ValueError("Live run blocked: " + "; ".join(missing))
    return mode_binding


def main():
    args = arguments(__doc__, run=True)
    job, plan = selected(args)
    profile = profile_data(args)
    print(json.dumps(plan, indent=2))
    if not args.run:
        try:
            require_commissioning(profile, job)
            print("Commissioning declarations present; native readback still required during execution.")
        except ValueError as error:
            print(error)
        print("PREVIEW: no application calls, output files or maneuver. Use --run only after commissioning.")
        return 0
    run_job(job, profile, attempt=args.attempt, origin_m=args.origin_m,
            source_file=args.instance_json or args.campaign)
    return 0


def run_job(job, profile, *, attempt, origin_m=25.0, source_file, lock_held=False):
    """Execute one job. A batch may hold the coordinator lock around this call."""
    import copy
    import hashlib
    from contextlib import nullcontext
    from types import SimpleNamespace
    from isolated_mapping import plan_instance
    job, profile = copy.deepcopy(job), copy.deepcopy(profile)
    plan = plan_instance(job, origin_m)
    requested_profile_sha256 = hashlib.sha256(json.dumps(profile, sort_keys=True,
        allow_nan=False, separators=(',', ':')).encode()).hexdigest()
    args = SimpleNamespace(attempt=attempt, instance=job["instance"]["instance_id"],
                           family=job["instance"]["family_id"], origin_m=origin_m,
                           instance_json=Path(source_file), campaign=None)
    if isinstance(args.attempt, bool) or not isinstance(args.attempt, int) or args.attempt < 1:
        raise ValueError("Attempt must be a positive integer.")
    mode_binding = require_commissioning(profile, job)
    stem = recording_stem(job, args.attempt)
    measurement_file = measurement_path(profile, job, stem)
    if measurement_file.exists():
        raise FileExistsError("Measurement already exists: " + str(measurement_file))
    from scalexio_automation.controldesk import ControlDesk
    from scalexio_automation.definitions import check_live_profile
    from scalexio_automation.aurelion import Aurelion
    from scalexio_automation.modeldesk import assert_equal, read_member
    from scalexio_automation.waiting import observe_maneuver
    from scalexio_automation.storage import campaign_lock, reserve_attempt, write_json, copy_native, checksum
    root = evidence_root(profile)
    lock_root = root.parent / "acquisition"  # Same coordinator lock as the main campaign.
    control = ControlDesk(profile)
    owned = False
    measurement_entered = False
    try:
        with (nullcontext() if lock_held else campaign_lock(lock_root)):
            # Refuse an existing attempt before starting calibration or measurement.
            existing = root / "recordings" / job["recording"] / f"attempt_{args.attempt:02d}"
            if existing.exists():
                raise FileExistsError("Attempt already exists: " + str(existing))
            app, experiment = attach_modeldesk(profile)
            control.connect()
            if control.recorder.State != profile["recorder_states"]["idle"]:
                raise RuntimeError("Recorder is already active; no acquisition was started.")
            inventory = recorder_inventory(control, profile)
            # Reuse shared validation with the verified native selection, without modifying the profile file.
            profile = dict(profile, recorder_selection_verified=True, required_signal_paths=[s["connection_path"] for s in inventory["signals"]])
            check_live_profile(profile)
            measurement_entered = True
            control.begin_measurement()
            control.require_idle()
            # Resolve all target calibration dependencies before changing either application.
            base = "Platform()://nmpc_controller_updated_R2024b/Tunable Parameters/"
            paths = profile.get("isolated_controller_paths", {})
            variables = {key: control.find(paths.get(key, base + key)) for key in ["roadFamilyData", "roadFamilyId", "mu"]}
            if not all(v.IsWritable for v in variables.values()):
                raise RuntimeError("Controller scene calibrations must be writable.")
            road = controller_road_values(variables["roadFamilyData"].ValueConverted, job)
            if mode_binding and not control.find(mode_binding["variable_path"]).IsWritable:
                raise RuntimeError("The selected warm/cold calibration is not writable.")
            initialize_evidence(profile)
            folder = reserve_attempt(root, job["recording"], args.attempt)
            manifest = {"recording": job["recording"], "instance_id": args.instance,
                        "family": args.family, "phase": "reserved", "station_origin_m": args.origin_m,
                        "station_frame": "native absolute road station; instance-local station = native - origin",
                        "application_build_identity": profile["application_build_identity"],
                        "source_file": str((args.instance_json or args.campaign).resolve()),
                        "source_sha256": checksum(args.instance_json or args.campaign),
                        "s4_validation": "pending_native_channel_validation",
                        "requested_profile_sha256": requested_profile_sha256}
            write_json(folder / "recorder_inventory.json", inventory)
            manifest.update(split=job["split"], output_stem=stem)
            write_json(folder / "requested_instance.json", job)
            write_json(folder / "machine_profile.json", profile)
            def phase(name, **data):
                if getattr(control, "task_health", None) is not None:
                    manifest["task_health"] = control.task_health.snapshot()
                manifest.update(phase=name, **data)
                write_json(folder / "run_manifest.json", manifest)
            try:
                phase("mapping")
                owned = True
                control.write("enable", 0)
                mapping = apply_modeldesk(experiment, plan)
                write_json(folder / "applied_configuration.json", mapping)
                values = {"roadFamilyData": tuple(tuple(row) for row in road),
                          "roadFamilyId": 1.0, "mu": job["instance"]["friction_coefficient"]}
                for key, value in values.items():
                    variables[key].ValueConverted = value
                    assert_equal(variables[key].ValueConverted, value,
                                 {"source": key, "absolute_tolerance": 1e-9, "relative_tolerance": 1e-9})
                if mode_binding:
                    modes = mode_binding.get("values", {})
                    if job["acquisition_start"] not in modes:
                        raise RuntimeError("Mode binding needs explicit warm/cold target values.")
                    mode = modes[job["acquisition_start"]]
                    control.write_binding(mode_binding, mode)
                    assert_equal(control.read_binding(mode_binding), mode, mode_binding)
                mode_evidence = {"requested": job["acquisition_start"],
                                 "verification": "fixed_mode_declaration"}
                if mode_binding:
                    mode_evidence.update(variable_path=mode_binding["variable_path"],
                                         target_value=mode, before_download=control.read_binding(mode_binding))
                phase("downloading_scene", mode_evidence=mode_evidence)
                experiment.Road.Download()
                experiment.TrafficScenario.Download()
                for resource in profile.get("additional_downloads", []):
                    if resource.get("verified") is not True: raise ValueError("Unverified additional download.")
                    read_member(experiment, resource["path"]).Download()
                if profile.get("aurelion", {}).get("enabled"):
                    Aurelion(profile["aurelion"]).synchronize()
                phase("resetting")
                control.reset_controller()
                if experiment.ManeuverControl.Reset() is False: raise RuntimeError("Maneuver reset failed.")
                control.verify_plant_reset()
                control.release_reset()
                control.verify_plant_reset()
                if mode_binding:
                    observed_mode = control.read_binding(mode_binding)
                    assert_equal(observed_mode, mode, mode_binding)
                    mode_evidence.update(after_reset=observed_mode, verified_before_start=True)
                phase("mode_checked", mode_evidence=mode_evidence)
                native = folder / "raw" / f"{stem}.mf4"
                phase("starting_recorder")
                control.start_recording(native)
                phase("starting_maneuver")
                if experiment.ManeuverControl.Start(False) is False: raise RuntimeError("Maneuver start failed.")
                control.write("enable", 1)
                observed = observe_maneuver(control_backend(control), profile["timeouts"],
                                            lambda name, **data: phase(name, **data))
                control.write("enable", 0)
                phase("finalizing")
                recorded = control.finish_recording(native)
                if Path(recorded).resolve() != native.resolve(): copy_native(recorded, native)
                owned = False
                phase("capture_complete", observation=observed,
                      native_recording={"path": str(native), "sha256": checksum(native)})
                identity = save_measurement(native, measurement_file)
                phase("measurement_saved", measurement_recording=identity, mat_export="manual_only")
                print(f"MF4 saved: {measurement_file}", flush=True)
                phase("resetting_after_capture", capture_complete=True)
                reset_result = reset_and_stop_measurement(control, experiment)
                phase("reset_complete", post_capture=reset_result, capture_complete=True)
                print("ASM and controller reset; controller disabled; measurement stopped.", flush=True)
                phase("complete", capture_complete=True, mat_export="manual_only")
                print("Acquisition complete. MAT conversion is manual.", flush=True)
            except BaseException as error:
                control.health_fault = True  # Acquisition already failed: skip target stop/reset commands.
                phase("export_failed" if manifest.get("phase") == "export_failed" else "failed", error=str(error), traceback=traceback.format_exc())
                if owned:
                    try: control.stop_owned_run()
                    except Exception as cleanup_error:
                        write_json(folder / "cleanup_failure.json", {"error": str(cleanup_error), "target_state": "unknown"})
                    finally:
                        evidence = getattr(control, "cleanup_evidence", {})
                        manifest["cleanup"] = evidence
                        if evidence.get("partial_recording"):
                            partial = Path(evidence["partial_recording"])
                            manifest["partial_recording"] = {"path": str(partial), "sha256": checksum(partial)}
                        write_json(folder / "run_manifest.json", manifest)
                else:
                    # Publishing/reset errors after raw finalization must not leave measurement active.
                    try:
                        control.stop_measurement()
                    except Exception as cleanup_error:
                        write_json(folder / "cleanup_failure.json", {"error": str(cleanup_error), "measurement_state": "unknown"})
                raise
        return manifest
    except BaseException as failure:
        if measurement_entered:
            try:
                control.stop_measurement()
            except Exception as cleanup_error:
                failure.add_note("Measurement stop after setup/run failure: " + str(cleanup_error))
        raise


def control_backend(control):
    class Observer:
        def check_recording(self): control.check_recording()
        def maneuver_sample(self):
            state = control.read("maneuver_state")
            if state != int(state): raise RuntimeError("Noninteger maneuver state.")
            return int(state), control.read("maneuver_time")
    return Observer()


if __name__ == "__main__":
    raise SystemExit(main())

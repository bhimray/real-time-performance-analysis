"""Map one existing JSON instance into the open ModelDesk UI. No simulation."""
import json
from _common import arguments, selected, profile_data, write_mapping_report, evidence_root
from isolated_mapping import attach_modeldesk, apply_modeldesk


def main():
    args = arguments(__doc__)
    job, plan = selected(args)
    print(json.dumps(plan, indent=2))
    if args.preview:
        print("PREVIEW: no application calls or writes.")
        return 0
    profile = profile_data(args)
    try:
        from scalexio_automation.storage import campaign_lock
        with campaign_lock(evidence_root(profile).parent / "acquisition"):
            app, experiment = attach_modeldesk(profile)
            result = apply_modeldesk(experiment, plan)
    except Exception as error:
        file = write_mapping_report(profile, job, {
            "status": "mapping_failed", "error": str(error), "requested": plan,
            "note": "ModelDesk may contain partial UI edits. Inspect/reload the template before retrying; no automatic rollback is claimed."})
        raise RuntimeError(f"Mapping failed; inspect ModelDesk and {file}") from error
    file = write_mapping_report(profile, job, {"status": "mapped_readback_verified", **result})
    print(f"Mapped {job['recording']}; {len(result['readbacks'])} property readbacks verified.")
    print(f"Report: {file}")
    print("Inspect the changes in ModelDesk. Nothing was saved, downloaded or started.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

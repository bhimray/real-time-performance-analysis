"""Atomic derived journals and append-only native recording identities."""

import csv
import hashlib
import json
import os
import shutil
from contextlib import contextmanager
from pathlib import Path


def read_json(path):
    with Path(path).open(encoding="utf-8-sig") as handle:
        return json.load(handle)


def write_json(path, value):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    pending = path.with_name(path.name + ".pending")
    with pending.open("w", encoding="utf-8", newline="\n") as handle:
        json.dump(
            value,
            handle,
            indent=2,
            allow_nan=False,
        )
        handle.write("\n")
        handle.flush()
        os.fsync(handle.fileno())
    os.replace(pending, path)


def checksum(path):
    digest = hashlib.sha256()
    with Path(path).open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def ensure_map(folder, boundary):
    folder, boundary = Path(folder).resolve(), Path(boundary).resolve()
    if folder != boundary and boundary not in folder.parents:
        raise ValueError("Output resolves outside acquisition root.")
    folder.mkdir(parents=True, exist_ok=True)
    current = folder
    while True:
        readme = current / "README.md"
        if not readme.exists():
            readme.write_text(
                "# " + current.name + "\n\n"
                "Family 1 SCALEXIO acquisition. requested_instance.json is the requested scene; "
                "applied_configuration.json contains read-back evidence. run_manifest.json "
                "distinguishes capture completion from pending S4 channel/data validation. "
                "raw/ is append-only. events.jsonl contains host-observed orchestration times, "
                "not solver-clock alignment.\n\n"
                "Producer: scripts/automation/run_scalexio_campaign.py; "
                "source: src/+automation/scalexio_automation. See the source README for reproduction.\n",
                encoding="utf-8",
            )
        existing = readme.read_text(encoding="utf-8")
        additions = []
        for child in sorted(current.iterdir()):
            if child.is_dir():
                entry = "[" + child.name + "](" + child.name + "/README.md)"
                if entry not in existing:
                    additions.append("- " + entry)
        if additions:
            with readme.open("a", encoding="utf-8") as handle:
                handle.write("\n" + "\n".join(additions) + "\n")
        if current == boundary:
            break
        current = current.parent


@contextmanager
def campaign_lock(root):
    root = Path(root)
    root.mkdir(parents=True, exist_ok=True)
    lock = root / "campaign.lock"
    try:
        descriptor = os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
    except FileExistsError as error:
        raise RuntimeError(
            "Campaign lock exists. Confirm target/recorder idle before manual recovery; no automatic stale-lock removal."
        ) from error
    with os.fdopen(descriptor, "w") as handle:
        handle.write(str(os.getpid()))
    try:
        yield
    finally:
        lock.unlink()


def reserve_attempt(root, recording, attempt):
    folder = Path(root) / "recordings" / recording / f"attempt_{attempt:02d}"
    if folder.exists():
        raise FileExistsError(
            "Attempt exists; resume it or choose a new explicit attempt number: "
            + str(folder)
        )
    folder.mkdir(parents=True, exist_ok=False)
    ensure_map(folder / "raw", root)
    return folder


def copy_native(source, destination):
    source, destination = Path(source), Path(destination)
    if not source.is_file() or source.stat().st_size == 0:
        raise RuntimeError("Recorder did not finalize a nonempty native file.")
    if source.resolve() == destination.resolve():
        return {
            "path": str(destination),
            "bytes": destination.stat().st_size,
            "sha256": checksum(destination),
        }
    with source.open("rb") as src, destination.open("xb") as dst:
        shutil.copyfileobj(src, dst)
        dst.flush()
        os.fsync(dst.fileno())
    if source.stat().st_size != destination.stat().st_size or checksum(
        source
    ) != checksum(destination):
        raise RuntimeError(
            "Finalized native recording copy differs from source; preserve both and inspect."
        )
    return {
        "path": str(destination),
        "bytes": destination.stat().st_size,
        "sha256": checksum(destination),
    }


def validate_resume(folder, job, build_identity, profile=None):
    folder = Path(folder)
    manifest = read_json(folder / "run_manifest.json")
    if profile is not None and read_json(folder / "machine_profile.json") != profile:
        raise RuntimeError(
            "Existing attempt has a different machine/mapping profile; inspect it before resuming."
        )
    if read_json(folder / "requested_instance.json") != job:
        raise RuntimeError("Existing attempt uses a different instance definition.")
    if manifest.get("application_build_identity") != build_identity:
        raise RuntimeError(
            "Existing attempt uses a different application build identity."
        )
    if manifest.get("phase") != "capture_complete":
        raise RuntimeError(
            "Interrupted/failed attempt requires inspection; do not automatically replay it."
        )
    native = manifest["native_recording"]
    path = folder / "raw" / Path(native["path"]).name
    if (
        not path.is_file()
        or path.stat().st_size != native["bytes"]
        or checksum(path) != native["sha256"]
    ):
        raise RuntimeError("Saved native recording is missing or changed.")
    return manifest


def write_capture_index(root):
    fields = [
        "Recording",
        "Instance",
        "Split",
        "AcquisitionStart",
        "Attempt",
        "CaptureStatus",
        "S4Validation",
        "NativeFile",
        "ManifestFile",
    ]
    rows = []
    for file in sorted(
        (Path(root) / "recordings").glob("*/attempt_*/run_manifest.json")
    ):
        value = read_json(file)
        rows.append(
            {
                "Recording": value["recording"],
                "Instance": value["instance_id"],
                "Split": value["split"],
                "AcquisitionStart": value["acquisition_start"],
                "Attempt": value["attempt"],
                "CaptureStatus": value["phase"],
                "S4Validation": value["s4_validation"],
                "NativeFile": value.get("native_recording", {}).get("path", ""),
                "ManifestFile": str(file),
            }
        )
    pending = Path(root) / "acquisitions.csv.pending"
    with pending.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)
    os.replace(pending, Path(root) / "acquisitions.csv")

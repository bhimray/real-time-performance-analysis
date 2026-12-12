"""Recorder inventory and lossless per-channel MF4 to MATLAB export."""
import json
import re
from pathlib import Path


def dependencies():
    try:
        from asammdf import MDF
        from scipy.io import savemat, whosmat
    except ImportError as error:
        raise RuntimeError('Install export dependencies: python -m pip install -r automation_isolated_run/requirements-export.txt') from error
    return MDF, savemat, whosmat


def recording_stem(job, attempt):
    split = job.get('split')
    if not isinstance(split, str) or not re.fullmatch(r'[A-Za-z0-9_-]+', split):
        raise ValueError('Job needs an explicit filename-safe split (training/evaluation/calibration).')
    recording = job['recording']
    if not re.fullmatch(r'[A-Za-z0-9_-]+', recording):
        raise ValueError('Unsafe recording name.')
    return f'{recording}_{split}_attempt{attempt:02d}'


def recorder_inventory(control, profile):
    signals = []
    for signal in control.recorder.Signals:
        if not bool(signal.RecordingEnabled) or not bool(signal.Active):
            continue
        path = f'{signal.PlatformName}({signal.RasterName})://{signal.VariableName}'
        if not path or '://' not in path:
            raise RuntimeError('Recorder signal has no usable connection path.')
        signals.append(dict(connection_path=path, variable_name=str(signal.VariableName),
                            platform_name=str(signal.PlatformName), raster_name=str(signal.RasterName)))
    if not signals:
        raise RuntimeError('No active recording-enabled signals in the main recorder.')
    required = set(profile.get('required_signal_paths', []))
    required.update(profile.get('essential_signal_paths', []))
    # Reset acknowledgement is mandatory even when the optional scientific list is empty.
    required.add(profile.get('recorder_reset_ack_path') or profile['controls']['reset_applied'])
    missing = required - {s['connection_path'] for s in signals}
    if missing:
        raise RuntimeError('Required signals absent from recorder: ' + '; '.join(sorted(missing)))
    return dict(recorder=str(control.recorder.Name), count=len(signals), signals=signals)


def export_recording(source, destination, inventory):
    """Preserve samples and native timestamps separately for every group/channel."""
    MDF, savemat, whosmat = dependencies()
    source, destination = Path(source), Path(destination)
    if destination.exists():
        raise FileExistsError(destination)
    temporary = destination.with_suffix('.partial.mat')
    if temporary.exists():
        raise FileExistsError(temporary)
    destination.parent.mkdir(parents=True, exist_ok=True)
    channels, payload = [], {}
    try:
        with MDF(source) as recording:
            for group_index, group in enumerate(recording.groups):
                for channel_index, channel in enumerate(group.channels):
                    signal = recording.get(group=group_index, index=channel_index, raw=True,
                                           ignore_invalidation_bits=True)
                    key = f'g{group_index:04d}_c{channel_index:05d}'
                    payload[key + '_samples'] = signal.samples
                    payload[key + '_time_s'] = signal.timestamps
                    if signal.invalidation_bits is not None:
                        payload[key + '_invalid'] = signal.invalidation_bits
                    conversion = signal.conversion
                    physical_key = None
                    if conversion is not None:
                        physical_key = key + '_physical'
                        payload[physical_key] = signal.physical().samples
                    channels.append(dict(group=group_index, channel=channel_index,
                                         name=str(channel.name), unit=str(signal.unit),
                                         samples_key=key + '_samples', time_key=key + '_time_s',
                                         physical_key=physical_key, sample_count=len(signal.timestamps)))
        if not channels or not any(c['sample_count'] for c in channels):
            raise RuntimeError('MF4 contains no sampled channels.')
        matches, issues = [], []
        for selected in inventory['signals']:
            candidates = [c for c in channels if c['name'] in
                          (selected['connection_path'], selected['variable_name'])]
            status = 'matched' if len(candidates) == 1 and candidates[0]['sample_count'] else (
                'ambiguous' if len(candidates) > 1 else 'missing_or_empty')
            matches.append(dict(**selected, status=status,
                                channels=[(c['group'], c['channel']) for c in candidates]))
            if status != 'matched':
                issues.append(selected['connection_path'])
        report = dict(method='asammdf raw + physical / scipy MAT v5', channels=channels,
                      selection_matches=matches, channel_verification='incomplete' if issues else 'complete')
        payload['channel_inventory_json'] = json.dumps(report)
        savemat(temporary, payload, appendmat=False, long_field_names=True, oned_as='column')
        saved = {name for name, shape, kind in whosmat(temporary)}
        expected = set(payload)
        if saved != expected:
            raise RuntimeError('MAT readback did not contain all exported variables.')
        temporary.rename(destination)
        return report
    finally:
        if temporary.exists():
            temporary.unlink()


if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser(description='Retry MAT export without running a maneuver.')
    parser.add_argument('attempt_folder', type=Path)
    args = parser.parse_args()
    folder = args.attempt_folder.resolve()
    manifest_path = folder / 'run_manifest.json'
    manifest = json.loads(manifest_path.read_text(encoding='utf-8'))
    inventory = json.loads((folder / 'recorder_inventory.json').read_text(encoding='utf-8'))
    source = Path(manifest['native_recording']['path'])
    from _common import PROJECT_ROOT
    from scalexio_automation.storage import checksum, write_json, ensure_map
    if checksum(source) != manifest['native_recording']['sha256']:
        raise RuntimeError('MF4 checksum no longer matches the captured recording.')
    destination = folder / 'processed' / (manifest['output_stem'] + '.mat')
    ensure_map(destination.parent, folder)
    report = export_recording(source, destination, inventory)
    write_json(folder / 'channel_verification.json', report)
    manifest.update(phase='complete', capture_complete=True,
                    mat_export=dict(path=str(destination), sha256=checksum(destination), method=report['method']),
                    channel_verification=report['channel_verification'])
    manifest.pop('export_error', None)
    write_json(manifest_path, manifest)
    print(destination)


"""Organized native measurement copies; no MAT conversion."""
import re
from pathlib import Path


def measurement_path(profile, job, stem):
    split, mode = job.get('split'), job.get('acquisition_start')
    if not isinstance(split, str) or not re.fullmatch(r'[A-Za-z0-9_-]+', split):
        raise ValueError('Job needs a filename-safe dataset split.')
    if mode not in ('warm', 'cold'):
        raise ValueError('Acquisition mode must be warm or cold.')
    family = job['instance']['family_id']
    if isinstance(family, bool) or not isinstance(family, int) or family < 1:
        raise ValueError('Invalid family ID.')
    if not re.fullmatch(r'[A-Za-z0-9_-]+', stem):
        raise ValueError('Invalid recording filename.')
    return (Path(profile['data_root_override']).resolve() / 'S4' / f'F{family}' /
            'MeasurementData' / split / mode / (stem + '.mf4'))


def save_measurement(source, destination):
    from scalexio_automation.storage import copy_native
    destination = Path(destination)
    root = destination.parents[2]
    for folder in [root, destination.parent.parent, destination.parent]:
        folder.mkdir(parents=True, exist_ok=True)
        guide = folder / 'README.md'
        if not guide.exists():
            guide.write_text('# Native measurement data\n\n'
                'MF4 copies from isolated acquisition; source instance JSON and verified lab profile '
                'define family, split and warm/cold mode. Files retain recording and attempt identity. '
                'Producer: automation_isolated_run/run_single_isolated_run.py. '
                'Open MF4 in ControlDesk or MATLAB MDF tools; MAT conversion is manual. '
                'Existing MF4 files are never overwritten. Attempt manifests and original raw recordings '
                'remain under ../../isolated_runs/recordings (relative to the family data folder).\n'
                'Source: https://github.com/bhimray/real-time-performance-analysis/tree/scalexio_model_lab/automation_isolated_run\n',
                encoding='utf-8')
        if folder != destination.parent:
            child = destination.relative_to(folder).parts[0]
            link = f'\n- [{child}]({child}/README.md)\n'
            if link.strip() not in guide.read_text(encoding='utf-8'):
                with guide.open('a', encoding='utf-8') as f: f.write(link)
    parent = root.parent / 'README.md'
    if not parent.exists():
        parent.write_text('# Family data\n', encoding='utf-8')
    link = '\n- [MeasurementData](MeasurementData/README.md)\n'
    if link.strip() not in parent.read_text(encoding='utf-8'):
        with parent.open('a', encoding='utf-8') as f: f.write(link)
    return copy_native(source, destination)

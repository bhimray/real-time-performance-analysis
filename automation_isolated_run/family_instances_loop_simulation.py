"""Sequential Family 1 acquisition through the verified single-run function."""
import argparse
import copy
import hashlib
import json
import re
from collections import Counter
from pathlib import Path

from _common import PROJECT_ROOT, evidence_root
from isolated_mapping import plan_instance
from measurement_storage import measurement_path
from recording_export import recording_stem
from run_single_isolated_run import require_commissioning, run_job
from scalexio_automation.storage import campaign_lock, checksum, ensure_map, read_json, write_json


def signature(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True, allow_nan=False,
                                    separators=(',', ':')).encode()).hexdigest()


def select_jobs(document, family=1, split='all', start='warm', repetitions=1, instances=None, order='by-instance'):
    if family != 1:
        raise ValueError('Only the verified Family 1 mapping can run; other families need commissioned adapters.')
    if isinstance(repetitions, bool) or not isinstance(repetitions, int) or repetitions < 1:
        raise ValueError('Repetitions must be a positive integer.')
    if order not in ('by-instance', 'by-mode'):
        raise ValueError('Select by-instance or by-mode ordering.')
    modes = ['warm', 'cold'] if start == 'both' else [start]
    if any(mode not in ('warm', 'cold') for mode in modes):
        raise ValueError('Select warm, cold or both.')
    records = document.get('jobs', [])
    if isinstance(records, dict): records = [records]
    canonical, identities = {}, set()
    for row in records:
        x = row['instance']
        if x['family_id'] != family: continue
        ident = (x['instance_id'], row['acquisition_start'], row['run_number'])
        if ident in identities: raise ValueError('Duplicate source job identity: ' + str(ident))
        identities.add(ident)
        identifier = x['instance_id']
        if isinstance(identifier, bool) or not isinstance(identifier, int) or identifier < 1:
            raise ValueError('Instance IDs must be positive integers.')
        if not re.fullmatch(r'[A-Za-z0-9_-]+', row.get('split', '')):
            raise ValueError('Every source job needs its explicit dataset split.')
        scene = dict(instance=x, split=row['split'])
        if identifier in canonical and signature(scene) != signature(canonical[identifier]):
            raise ValueError('Conflicting scene definitions for instance ' + str(identifier))
        canonical[identifier] = scene
    requested = set(instances) if instances is not None else set(canonical)
    missing = requested - set(canonical)
    if missing: raise ValueError('Requested instances absent from campaign: ' + str(sorted(missing)))
    selected = [i for i in sorted(requested) if split == 'all' or canonical[i]['split'] == split]
    if not selected: raise ValueError('No instances match the selection; cohort labels are preserved from JSON.')
    jobs = []
    for identifier in selected:
        for mode in modes:
            for repetition in range(1, repetitions + 1):
                row = copy.deepcopy(canonical[identifier])
                row.update(acquisition_start=mode, run_number=repetition,
                           recording=f'F{family}_{identifier:04d}_{mode}_run{repetition:02d}')
                jobs.append(row)
    if order == 'by-mode':
        jobs.sort(key=lambda j: (modes.index(j['acquisition_start']), j['instance']['instance_id'], j['run_number']))
    return jobs


def next_attempt(root, profile, job):
    parent = root / 'recordings' / job['recording']
    used = [int(p.name[8:]) for p in parent.glob('attempt_*')
            if p.is_dir() and re.fullmatch(r'attempt_[0-9]+', p.name)]
    attempt = max(used, default=0) + 1
    while measurement_path(profile, job, recording_stem(job, attempt)).exists():
        attempt += 1
    return attempt


def verified_completion(folder, job, profile):
    folder = Path(folder)
    manifest = read_json(folder / 'run_manifest.json')
    if manifest.get('phase') != 'complete' or manifest.get('capture_complete') is not True:
        raise RuntimeError('Attempt is not complete: ' + str(folder))
    if read_json(folder / 'requested_instance.json') != job:
        raise RuntimeError('Completed attempt has a different requested instance.')
    if manifest.get('requested_profile_sha256') != signature(profile):
        raise RuntimeError('Completed attempt has a different or unverifiable machine profile.')
    reset = manifest.get('post_capture', {})
    if not all(reset.get(key) is True for key in
               ('controller_disabled', 'controller_reset_verified', 'asm_reset_verified', 'measurement_stopped')):
        raise RuntimeError('Completed attempt lacks verified post-capture reset/measurement stop.')
    for key in ('native_recording', 'measurement_recording'):
        info = manifest[key]
        path = Path(info['path'])
        if not path.is_file() or path.stat().st_size == 0 or checksum(path) != info['sha256']:
            raise RuntimeError('Completed MF4 is missing or changed: ' + str(path))
    return manifest


def batch_name(jobs, start, repetitions, split):
    ids = sorted({job['instance']['instance_id'] for job in jobs})
    return f'F1_{ids[0]:04d}_to_{ids[-1]:04d}_{len(ids)}instances_{split}_{start}_r{repetitions:02d}'


def execute_batch(jobs, profile, source, origin, folder, *, resume=False, executor=None):
    """One coordinator lock; no target calls beyond the single-job executor."""
    executor = executor or run_job
    root = evidence_root(profile)
    folder = Path(folder)
    identity = dict(jobs_sha256=signature(jobs), profile_sha256=signature(profile),
                    source_sha256=checksum(source), station_origin_m=origin)
    # Validate every job before any bench connection, including unselected start modes.
    for job in jobs:
        plan_instance(job, origin)
        require_commissioning(profile, job)
        measurement_path(profile, job, recording_stem(job, 1))
    with campaign_lock(root.parent / 'acquisition'):
        path = folder / 'batch_manifest.json'
        if path.exists():
            if not resume: raise FileExistsError('Batch exists; use --resume or --batch-name: ' + str(folder))
            journal = read_json(path)
            if any(journal.get(k) != v for k, v in identity.items()):
                raise ValueError('Resume selection/profile/source changed; use a new batch name.')
            if len(journal['jobs']) != len(jobs): raise ValueError('Batch job count changed.')
        else:
            if resume: raise FileNotFoundError('No batch to resume: ' + str(folder))
            journal = dict(identity, phase='planned', source=str(Path(source).resolve()),
                           jobs=[dict(recording=j['recording'], split=j['split'], status='pending') for j in jobs])
            ensure_map(folder, root)
            guide = folder / 'README.md'
            with guide.open('a', encoding='utf-8') as handle:
                handle.write('\nProducer: automation_isolated_run/family_instances_loop_simulation.py. '
                             'batch_manifest.json holds ordered status, selection/profile/source hashes and attempt references. '
                             'Per-attempt evidence remains under isolated_runs/recordings; MF4 copies are in '
                             'MeasurementData/<split>/<mode>. Resume with the same selection and --resume. '
                             'Journals update atomically; raw attempts are never overwritten. No MAT export. '
                             'Source: https://github.com/bhimray/real-time-performance-analysis/tree/scalexio_model_lab/automation_isolated_run\n')
        # Verify all completed artifacts before beginning remaining jobs.
        for job, row in zip(jobs, journal['jobs']):
            if row['recording'] != job['recording']: raise ValueError('Batch job order changed.')
            if row['status'] == 'complete': verified_completion(row['attempt_folder'], job, profile)
        write_json(path, journal)
        for index, (job, row) in enumerate(zip(jobs, journal['jobs']), 1):
            if row['status'] == 'complete':
                print(f'[{index}/{len(jobs)}] verified; skipping {job["recording"]}', flush=True)
                continue
            attempt = next_attempt(root, profile, job)
            attempt_folder = root / 'recordings' / job['recording'] / f'attempt_{attempt:02d}'
            row.update(status='running', attempt=attempt, attempt_folder=str(attempt_folder))
            row.pop('error', None)
            journal['phase'] = 'running'
            write_json(path, journal)
            print(f'[{index}/{len(jobs)}] {job["recording"]} ({job["split"]}), attempt {attempt}', flush=True)
            try:
                executor(copy.deepcopy(job), copy.deepcopy(profile), attempt=attempt,
                         origin_m=origin, source_file=source, lock_held=True)
                verified_completion(attempt_folder, job, profile)
            except BaseException as error:
                row.update(status='failed', error=str(error), error_type=type(error).__name__)
                journal['phase'] = 'failed'
                write_json(path, journal)
                raise
            row['status'] = 'complete'
            write_json(path, journal)
        journal['phase'] = 'complete'
        write_json(path, journal)
    return journal


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--family', type=int, default=1)
    parser.add_argument('--split', choices=['all','training','calibration','evaluation'], default='all')
    parser.add_argument('--instances', type=int, nargs='+')
    parser.add_argument('--start', choices=['warm','cold','both'], default='warm')
    parser.add_argument('--order', choices=['by-instance','by-mode'], default='by-instance')
    parser.add_argument('--repetitions', type=int, default=1)
    parser.add_argument('--origin-m', type=float, default=25.0)
    parser.add_argument('--campaign', type=Path)
    parser.add_argument('--profile', type=Path, default=PROJECT_ROOT/'config/automation/scalexio_lab.local.json')
    parser.add_argument('--batch-name')
    parser.add_argument('--resume', action='store_true')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--run', action='store_true')
    mode.add_argument('--preview', action='store_true')
    args = parser.parse_args(argv)
    profile = read_json(args.profile)
    source = args.campaign or (Path(profile['data_root_override'])/'S4'/f'F{args.family}'/
                               'acquisition/definitions/all_instances/campaign.json')
    jobs = select_jobs(read_json(source), args.family, args.split, args.start,
                       args.repetitions, args.instances, args.order)
    issues = set()
    for job in jobs:
        plan_instance(job, args.origin_m)
        try: require_commissioning(profile, job)
        except ValueError as error: issues.add(str(error))
    name = args.batch_name or batch_name(jobs, args.start, args.repetitions, args.split)
    if args.order == 'by-mode': name += '_by-mode'
    if not re.fullmatch(r'[A-Za-z0-9_-]+', name): raise ValueError('Unsafe batch name.')
    folder = evidence_root(profile)/'family_loops'/name
    print(json.dumps(dict(mode='run' if args.run else 'preview', instances=len({j['instance']['instance_id'] for j in jobs}),
                          jobs=len(jobs), order=args.order, jobs_by_split=dict(Counter(j['split'] for j in jobs)),
                          ordered_recordings=[j['recording'] for j in jobs],
                          batch_folder=str(folder), commissioning_issues=sorted(issues)), indent=2))
    if not args.run: return 0
    if issues: raise ValueError('Live batch blocked: ' + '; '.join(sorted(issues)))
    result = execute_batch(jobs, profile, source, args.origin_m, folder, resume=args.resume)
    print(f'Batch {result["phase"]}: {len(jobs)} jobs. MF4 only; measurement stopped between jobs.')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())

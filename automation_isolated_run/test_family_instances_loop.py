import copy
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace as NS
from unittest.mock import Mock, patch
import run_single_isolated_run as single

from test_isolated_mapping import job as base_job
import family_instances_loop_simulation as loop
from scalexio_automation.storage import write_json, read_json, checksum, campaign_lock
from _common import evidence_root
from measurement_storage import measurement_path
from recording_export import recording_stem


class LoopTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.profile = {key: True for key in ['application_identity_confirmed',
            'coordinate_mapping_verified','controller_scene_mapping_verified','download_resources_verified']}
        self.profile.update(application_build_identity='MOCK build', data_root_override=str(self.root/'data'),
            isolated_controller_station_frame='absolute_road', isolated_fixed_start_mode='warm',
            isolated_fixed_start_mode_verified=True)
        records = []
        for identifier, split in [(1,'training'),(2,'training'),(151,'calibration')]:
            for mode in ['warm','cold']:
                row = base_job()
                row['instance']['instance_id'] = identifier
                row.update(split=split, acquisition_start=mode, run_number=1,
                           recording=f'F1_{identifier:04d}_{mode}_run01')
                records.append(row)
        self.document = dict(jobs=records)
        self.source = self.root/'campaign.json'
        write_json(self.source, self.document)
        self.jobs = loop.select_jobs(self.document)
        self.folder = evidence_root(self.profile)/'family_loops/test'
        self.calls = []

    def executor(self, job, profile, *, attempt, origin_m, source_file, lock_held):
        self.assertTrue(lock_held)
        self.assertTrue((evidence_root(profile).parent/'acquisition/campaign.lock').exists())
        self.calls.append((job['instance']['instance_id'], attempt))
        folder=evidence_root(profile)/'recordings'/job['recording']/f'attempt_{attempt:02d}'
        folder.mkdir(parents=True)
        raw=folder/'MOCK.mf4'; raw.write_bytes(b'SYNTHETIC TEST; NOT A REAL RECORDING')
        measurement=measurement_path(profile,job,recording_stem(job,attempt))
        measurement.parent.mkdir(parents=True,exist_ok=True)
        measurement.write_bytes(raw.read_bytes())
        write_json(folder/'requested_instance.json',job)
        write_json(folder/'run_manifest.json',dict(phase='complete',capture_complete=True,
            requested_profile_sha256=loop.signature(profile),
            post_capture={k:True for k in ['controller_disabled','controller_reset_verified',
                                          'asm_reset_verified','measurement_stopped']},
            native_recording=dict(path=str(raw),sha256=checksum(raw)),
            measurement_recording=dict(path=str(measurement),sha256=checksum(measurement))))
        # Modifications by an executor must not leak to following jobs or original selections.
        profile['application_build_identity']='changed local copy'
        job['instance']['ego']['initial_station_m']=999

    def run_batch(self, **kwargs):
        return loop.execute_batch(self.jobs,self.profile,self.source,25.0,self.folder,
                                  executor=kwargs.pop('executor',self.executor),**kwargs)

    def test_dynamic_selection_modes_and_split_labels(self):
        jobs=loop.select_jobs(self.document,start='both',repetitions=2)
        self.assertEqual(len(jobs),12)
        self.assertEqual(jobs[-1]['split'],'calibration')
        self.assertEqual(jobs[-1]['recording'],'F1_0151_cold_run02')
        self.assertEqual(len(loop.select_jobs(self.document,split='training')),2)
        self.assertEqual(len(loop.select_jobs(self.document,instances=[2])),1)
        with self.assertRaises(ValueError):loop.select_jobs(self.document,instances=[999])
        with self.assertRaises(ValueError):loop.select_jobs(self.document,split='evaluation')

    def test_conflicting_definitions_and_unsupported_family(self):
        doc=copy.deepcopy(self.document)
        doc['jobs'][1]['instance']['ego']['initial_station_m']=1
        with self.assertRaisesRegex(ValueError,'Conflicting'):loop.select_jobs(doc)
        with self.assertRaisesRegex(ValueError,'Family 1'):loop.select_jobs(self.document,family=2)

    def test_sequential_run_and_complete_resume(self):
        original=copy.deepcopy(self.jobs)
        result=self.run_batch()
        self.assertEqual(result['phase'],'complete')
        self.assertEqual(self.calls,[(1,1),(2,1),(151,1)])
        self.assertEqual(original,self.jobs)
        self.assertEqual(self.profile['application_build_identity'],'MOCK build')
        self.run_batch(resume=True)
        self.assertEqual(len(self.calls),3)
        self.assertFalse((evidence_root(self.profile).parent/'acquisition/campaign.lock').exists())

    def test_failure_stops_advancement_and_resume_uses_new_attempt(self):
        def fail_second(job,profile,**kwargs):
            if job['instance']['instance_id']==2:
                folder=evidence_root(profile)/'recordings'/job['recording']/'attempt_01'
                folder.mkdir(parents=True)
                raise RuntimeError('MOCK failure')
            self.executor(job,profile,**kwargs)
        with self.assertRaisesRegex(RuntimeError,'MOCK failure'):self.run_batch(executor=fail_second)
        result=read_json(self.folder/'batch_manifest.json')
        self.assertEqual([r['status'] for r in result['jobs']],['complete','failed','pending'])
        self.run_batch(resume=True)
        self.assertEqual(self.calls,[(1,1),(2,2),(151,1)])

    def test_resume_rejects_corrupt_recording(self):
        self.run_batch()
        info=read_json(self.folder/'batch_manifest.json')['jobs'][0]
        raw=Path(info['attempt_folder'])/'MOCK.mf4';raw.write_bytes(b'changed')
        with self.assertRaisesRegex(RuntimeError,'missing or changed'):self.run_batch(resume=True)
        self.assertEqual(len(self.calls),3)

    def test_resume_rejects_changed_profile_and_existing_batch(self):
        self.run_batch()
        with self.assertRaises(FileExistsError):self.run_batch()
        self.profile['application_build_identity']='different build'
        with self.assertRaisesRegex(ValueError,'changed'):self.run_batch(resume=True)

    def test_all_jobs_preflight_before_executor(self):
        self.jobs[-1]['acquisition_start']='cold'
        self.jobs[-1]['recording']='F1_0151_cold_run01'
        with self.assertRaisesRegex(ValueError,'Live run blocked'):self.run_batch()
        self.assertEqual(self.calls,[])

    def test_setup_failure_stops_measurement_without_starting_job(self):
        profile=dict(self.profile, recorder_states={"idle":0})
        control=NS(recorder=NS(State=0), connect=Mock(),
                   begin_measurement=Mock(side_effect=RuntimeError("MOCK calibration setup failure")),
                   stop_measurement=Mock())
        with patch.object(single,"attach_modeldesk",return_value=(None,None)), \
             patch.object(single,"recorder_inventory",return_value={"signals":[{"connection_path":"mock"}]}), \
             patch("scalexio_automation.definitions.check_live_profile"), \
             patch("scalexio_automation.controldesk.ControlDesk",return_value=control):
            with self.assertRaisesRegex(RuntimeError,"MOCK calibration"):
                with campaign_lock(evidence_root(profile).parent/"acquisition"):
                    single.run_job(self.jobs[0],profile,attempt=1,source_file=self.source,lock_held=True)
        control.stop_measurement.assert_called_once()
        self.assertFalse((evidence_root(profile)/"recordings").exists())

    def test_next_attempt_checks_existing_folder_and_destination(self):
        job=self.jobs[0]
        parent=evidence_root(self.profile)/'recordings'/job['recording']/'attempt_03'
        parent.mkdir(parents=True)
        destination=measurement_path(self.profile,job,recording_stem(job,4))
        destination.parent.mkdir(parents=True);destination.write_bytes(b'protected')
        self.assertEqual(loop.next_attempt(evidence_root(self.profile),self.profile,job),5)


if __name__=='__main__': unittest.main()

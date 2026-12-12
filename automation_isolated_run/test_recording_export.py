import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace as NS
import numpy as np
from asammdf import MDF, Signal
from scipy.io import loadmat
from recording_export import recorder_inventory, recording_stem, export_recording


class ExportTests(unittest.TestCase):
    def test_inventory_and_required_selection(self):
        signal = NS(RecordingEnabled=True, Active=True, PlatformName='P', RasterName='', VariableName='ack')
        control = NS(recorder=NS(Signals=[signal], Name='Main'))
        profile = {'controls': {'reset_applied': 'P()://ack'}}
        self.assertEqual(recorder_inventory(control, profile)['count'], 1)
        signal.RecordingEnabled = False
        with self.assertRaises(RuntimeError): recorder_inventory(control, profile)

    def test_naming(self):
        self.assertEqual(recording_stem({'recording':'F1_0001_warm_run01','split':'training'},1),
                         'F1_0001_warm_run01_training_attempt01')
        with self.assertRaises(ValueError): recording_stem({'recording':'x'},1)

    def test_genuine_export_preserves_samples_and_time(self):
        with tempfile.TemporaryDirectory() as folder:
            source, dest = Path(folder)/'test.mf4', Path(folder)/'test.mat'
            with MDF(version='4.10') as m:
                m.append([Signal(np.array([1.,2.,3.]), np.array([2.,2.1,2.2]), name='speed', unit='m/s')])
                m.save(source, overwrite=False)
            inventory = {'signals':[{'connection_path':'P()://speed','variable_name':'speed'}]}
            report = export_recording(source, dest, inventory)
            self.assertEqual(report['channel_verification'], 'complete')
            channel = next(c for c in report['channels'] if c['name']=='speed')
            loaded = loadmat(dest)
            np.testing.assert_array_equal(loaded[channel['samples_key']].ravel(), [1,2,3])
            np.testing.assert_allclose(loaded[channel['time_key']].ravel(), [2,2.1,2.2])
            with self.assertRaises(FileExistsError): export_recording(source,dest,inventory)
            report = export_recording(source, Path(folder)/'missing.mat', {'signals':[{'connection_path':'P()://absent','variable_name':'absent'}]})
            self.assertEqual(report['channel_verification'], 'incomplete')


if __name__ == '__main__': unittest.main()

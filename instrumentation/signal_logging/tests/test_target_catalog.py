"""Exercise the dSPACE syntax actually used by this project's variable description."""
import importlib.util
from pathlib import Path
import unittest

path=Path(__file__).resolve().parents[1]/'scripts/logging/check_target_channels.py'
spec=importlib.util.spec_from_file_location('target_catalog',path)
target=importlib.util.module_from_spec(spec);spec.loader.exec_module(target)

class TargetCatalogTests(unittest.TestCase):
    def test_nested_groups_and_out_port_alias(self):
        text='''group "Model Root"
group "Subsystem"
group "solver"
{ block: "S-Function" }
p_0_real_T[15]
{
 alias: "Out3"
 flags: OUTPUT|READONLY
 type: float(64,IEEE)*
}
endgroup
endgroup
endgroup
'''
        entries=target.read_trace(text)
        channel={'channel':'ctrl_solver_xtraj','block_path':'model/Subsystem/solver',
                 'semantic':'xtraj','source_port':3}
        matches,method=target.map_channel(channel,entries)
        self.assertEqual(len(matches),1)
        self.assertEqual(matches[0]['path'],'Model Root/Subsystem/solver/Out3')
        self.assertEqual(method,'block_and_port')

    def test_ambiguous_names_are_not_silently_selected(self):
        entries=[{'groups':['Model Root','solver'],'alias':'ctrl_solver_xtraj',
                  'flags':'OUTPUT','path':str(i)} for i in range(2)]
        channel={'channel':'ctrl_solver_xtraj','block_path':'model/solver',
                 'semantic':'xtraj','source_port':3}
        self.assertEqual(len(target.map_channel(channel,entries)[0]),2)

    def test_parameters_not_matched_as_measurements(self):
        entries=[{'groups':['Tunable Parameters'],'alias':'ctrl_solver_xtraj',
                  'flags':'PARAM','path':'parameter'}]
        channel={'channel':'ctrl_solver_xtraj','block_path':'model/solver',
                 'semantic':'xtraj','source_port':3}
        self.assertEqual(target.map_channel(channel,entries)[0],[])

if __name__=='__main__':unittest.main()

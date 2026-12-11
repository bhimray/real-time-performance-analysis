"""Create reviewable Simulink edit operations and an I/O channel catalog."""
import csv
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CAT = ROOT / 'catalogs'
blocks = json.loads((CAT / 'model_before.json').read_text())
by_sid = {b['SID']: b for b in blocks}
compiled = {(p['RelativePath'], p['Port']): p for p in json.loads((CAT / 'compiled_ports.json').read_text())}
MODEL = blocks[0]['SID'].split(':')[0]
prefix = MODEL + '/Subsystem/controller_subsys/'
roles = {'802003': 'solver', '802313': 'launch', '802082': 'warm',
         '802399': 'run', '802283': 'command', '802154': 'actuator',
         '802020': 'problem', '802021': 'horizon', '802374': 'measurement'}
renames = {'802402': 'previous_job_tick', '802443': 'previous_prediction',
           '802444': 'previous_telemetry', '802425': 'previous_applied_command',
           '802283': 'select_applied_command', '802060': 'split_command',
           '802323': 'split_applied_command'}
solver = ['u0','utraj','xtraj','slack_values','status','cost','kkt_residuals',
          'x1','cpu_time','cpu_time_qp','cpu_time_lin','sqp_iter','qp_iter_history',
          'residual_history','history_length','lam_stage0','pi_in','lam_in',
          'sl_in','su_in','pi_after','lam_after','reset_ack','result_valid',
          'result_run_id','result_job_tick']

def clean(value):
    value = re.sub(r'([a-z0-9])([A-Z])', r'\1_\2', value)
    return re.sub('[^a-z0-9]+', '_', value.lower()).strip('_') or 'value'

used = set()
def unique(value, key):
    name = clean(value)
    if len(name) > 63 or name in used:
        name = name[:55].rstrip('_') + '_' + key.split(':')[-2] + 'p' + key.split(':')[-1]
    assert name not in used, (name, key)
    used.add(name)
    return name

def semantic(b, o):
    sid = b['SID'].split(':')[-1]
    port = o['Port']
    if sid == '802003': return solver[port-1]
    if b['FunctionOutputs']: return b['FunctionOutputs'][port-1]
    if b['Type'] == 'BusSelector': return b['OutputSignals'].split(',')[port-1]
    if b['IsBusElement'] == 'on': return b['PortName'] + '_' + b['Element']
    if o['Name']: return o['Name']
    if b['Type'] == 'SubSystem':
        children = [c for c in blocks if c['ParentSID'] == b['SID'] and c['Type'] == 'Outport' and int(c['Port']) == port]
        if children:
            return children[0]['PortName'] if children[0]['IsBusElement'] == 'on' else children[0]['Name']
    return renames.get(sid, b['Name']) + (('_p' + str(port)) if len(b['Outputs']) > 1 else '')

groups = {}
signals = []
for b in blocks:
    sid = b['SID'].split(':')[-1]
    scope = 'root' if b['ParentSID'] == MODEL else 'blk_' + b['ParentSID'].split(':')[-1]
    ops = groups.setdefault(scope, [])
    if sid in renames:
        ops.append({'op':'configure','target':'blk_'+sid,'params':{'Name':renames[sid]}})
    for o in b['Outputs']:
        key = b['SID'] + ':' + str(o['Port'])
        meta = compiled.get((b['Path'].removeprefix(prefix), o['Port']), {})
        sem = semantic(b, o)
        short_roles = {'controller_subsys':'ctrl_io','result_handling':'result',
                       'command_hold':'applied','telemetry_unwrapped':'telemetry',
                       'acados_solver':'solver_io','input_prep':'inputs','Subsystem':'vehicle_io'}
        role = roles.get(sid, short_roles.get(b['Parent'].split('/')[-1], clean(b['Parent'].split('/')[-1])))
        if b['Type'] == 'SubSystem': role = 'if_' + short_roles.get(b['Name'],clean(b['Name']))
        if b['Type'] == 'Inport': role = 'in_' + role
        if b['Type'] == 'SignalConversion': role = 'copy_' + role
        if b['Type'] in ['Constant','UnitDelay','Delay','DataTypeConversion','Clock','Reference']:
            role = 'ctrl'
        name = unique('ctrl_' + role + '_' + sem if role != 'ctrl' else 'ctrl_' + sem, key)
        # CommandBus field identities are inferred from these three labels.
        protected = any(by_sid[d['SID']]['Type'] == 'BusCreator' for d in o['Destinations'])
        if protected: name = o['Name']
        virtual = meta.get('BusType') == 'VIRTUAL_BUS'
        producer = b['Type'] not in ['Inport','SubSystem','SignalConversion','BusCreator']
        connected = bool(o['Destinations'])
        # Labels on virtual boundaries describe aliases; record actual producing values.
        log = producer and connected
        testpoint = log and not virtual
        # Bus Selector output labels are inherited and cannot be renamed directly.
        # A custom logging name still provides an unambiguous recording channel.
        params = {} if b['Type'] == 'BusSelector' else {'Name':name}
        if log:
            params.update(DataLogging='on',DataLoggingNameMode='Custom',DataLoggingName=name,
                          DataLoggingDecimateData='off',DataLoggingLimitDataPoints='off')
        if testpoint: params['TestPoint'] = 'on'
        if connected:
            d = o['Destinations'][0]
            ops.append({'op':'configure','target':f"blk_{sid}.y{o['Port']} -> blk_{d['SID'].split(':')[-1]}.u{d['Port']}", 'params':params})
        signals.append({'channel':name,'source_sid':b['SID'],'source_port':o['Port'],
            'semantic':sem,'block_path':b['Path'],'block_type':b['Type'],
            'original_signal_name':o['Name'],'simulation_log':log,
            'target_testpoint':testpoint,'bus_type':meta.get('BusType','unknown'),
            'width':meta.get('Width',''),'data_type':meta.get('DataType','unknown'),
            'dimensions':json.dumps(meta.get('Dimensions',[])),
            'sample_time':json.dumps(meta.get('SampleTime',[])),
            'target_path':'','target_verification':'requires_fresh_target_build',
            'connected':connected})

groups = {k:v for k,v in groups.items() if v}
groups['root'].append({'op':'configure','target':'config:'+MODEL,
                       'params':{'SignalLogging':'on','SignalLoggingName':'ctrl_logs'}})
(CAT / 'edit_operations.json').write_text(json.dumps(groups,indent=2))
(CAT / 'signal_catalog.json').write_text(json.dumps(signals,indent=2))

def csv_write(name, rows):
    with (CAT / name).open('w',newline='',encoding='utf-8-sig') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
csv_write('signal_catalog.csv',signals)
source_lookup = {(s['source_sid'],s['source_port']):s['channel'] for s in signals}
inputs=[]
for b in blocks:
    for i in b['Inputs']:
        port=i['Port']
        semantic_name = b['FunctionInputs'][port-1] if b['FunctionInputs'] else ('input_'+str(port))
        inputs.append({'consumer_path':b['Path'],'consumer_sid':b['SID'],
                       'input_port':port,'input_name':semantic_name,
                       'source_sid':i['SourceSID'],'source_port':i['SourcePort'],
                       'source_channel':source_lookup.get((i['SourceSID'],i['SourcePort']), '')})
csv_write('input_catalog.csv', inputs)
csv_write('block_renames.csv',[{'sid':MODEL+':'+s,'before':by_sid[MODEL+':'+s]['Name'],'after':n} for s,n in renames.items()])
print(f'{len(signals)} channels; {sum(s["simulation_log"] for s in signals)} logged producers; {sum(s["target_testpoint"] for s in signals)} testpoints; {len(inputs)} input mappings; {len(groups)} scopes')

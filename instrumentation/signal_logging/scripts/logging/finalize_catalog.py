"""Validate instrumentation against the original model and refresh catalogs."""
import csv
import hashlib
import json
import math
import re
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
CAT=ROOT/'catalogs'
before=json.loads((CAT/'model_before.json').read_text())
after=json.loads((CAT/'model_after.json').read_text())
old={b['SID']:b for b in before}; blocks={b['SID']:b for b in after}
signals=json.loads((CAT/'signal_catalog.json').read_text())
lookup={(s['source_sid'],s['source_port']):s for s in signals}
assert old.keys()==blocks.keys(), 'Block identity changed'
for sid,b in blocks.items():
    for key in ['Inputs','Type','Value','Element','PortName','Port','FunctionInputs','FunctionOutputs','IsVirtual']:
        assert old[sid][key]==b[key], (sid,key)
    for x,y in zip(old[sid]['Outputs'],b['Outputs']):
        assert x['Destinations']==y['Destinations'], (sid,'output destinations')
for s in signals:
    b=blocks[s['source_sid']]; o=b['Outputs'][s['source_port']-1]
    s['block_path']=b['Path']; s['actual_signal_label']=o['Name']
    if s['simulation_log']: assert o['DataLogging']=='on',s['channel']
    if s['target_testpoint']: assert o['TestPoint']=='on',s['channel']
    if b['Type']!='BusSelector' and s['connected']:
        assert o['Name']==s['channel'], (s['channel'],o['Name'])

def resolve(sid,port,field='',seen=frozenset()):
    key=(sid,port,field)
    if key in seen or sid not in blocks: return set()
    seen=seen|{key}; b=blocks[sid]; s=lookup.get((sid,port))
    if s and s['simulation_log']: return {s['channel']+('.'+field if field else '')}
    def input_source(node,p,requested):
        src=next((i for i in node['Inputs'] if i['Port']==p),None)
        return resolve(src['SourceSID'],src['SourcePort'],requested,seen) if src else set()
    if b['Type']=='Inport':
        parent=blocks.get(b['ParentSID'])
        field='.'.join(x for x in [b['Element'],field] if x) if b['IsBusElement']=='on' else field
        return input_source(parent,int(b['Port']),field) if parent else set()
    if b['Type']=='SubSystem':
        ports=[c for c in after if c['ParentSID']==sid and c['Type']=='Outport' and int(c['Port'])==port]
        result=set()
        for p in ports:
            element=p['Element'] if p['IsBusElement']=='on' else ''
            requested=field
            if element and field:
                if field==element: requested=''
                elif field.startswith(element+'.'): requested=field[len(element)+1:]
                else: continue
            result |= input_source(p,1,requested)
        return result
    if b['Type']=='SignalConversion': return input_source(b,1,field)
    if b['Type']=='BusCreator':
        result=set()
        for i in b['Inputs']:
            source=lookup.get((i['SourceSID'],i['SourcePort']))
            if not field or source and source['actual_signal_label']==field:
                result |= input_source(b,i['Port'],'')
        return result
    return set()

for s in signals:
    s['recording_channels']=json.dumps(sorted(resolve(s['source_sid'],s['source_port'])))

def write_csv(name,rows):
    with (CAT/name).open('w',newline='',encoding='utf-8-sig') as f:
        writer=csv.DictWriter(f,fieldnames=list(rows[0])); writer.writeheader(); writer.writerows(rows)
write_csv('signal_catalog.csv',signals)
(CAT/'signal_catalog.json').write_text(json.dumps(signals,indent=2))
inputs=[]
for b in after:
    for i in b['Inputs']:
        source=lookup.get((i['SourceSID'],i['SourcePort']))
        name=b['FunctionInputs'][i['Port']-1] if b['FunctionInputs'] else 'input_'+str(i['Port'])
        inputs.append({'consumer_path':b['Path'],'consumer_sid':b['SID'],'input_port':i['Port'],
                       'input_name':name,'source_channel':source['channel'] if source else '',
                       'recording_channels':source['recording_channels'] if source else '[]'})
write_csv('input_catalog.csv',inputs)
constants=[{'block_path':b['Path'],'expression':b['Value'],
            'channel':lookup[(b['SID'],1)]['channel'],
            'kind':'calibration' if b['Value'] in ['resetPlanCmd','controllerEnableCmd'] else 'configuration_value',
            'note':'Signal measurement is read only; tune the underlying parameter if configured for calibration.'}
           for b in after if b['Type']=='Constant']
write_csv('constant_catalog.csv',constants)

sizes={'double':8,'single':4,'boolean':1,'int8':1,'uint8':1,'int16':2,'uint16':2,
       'int32':4,'uint32':4,'int64':8,'uint64':8}
buses={b['Name']:b for b in json.loads((CAT/'bus_definitions.json').read_text())}
def bus_bytes(dtype):
    dtype=dtype.removeprefix('Bus: ').strip()
    if dtype in sizes:return sizes[dtype]
    if dtype not in buses:return None
    total=0
    for e in buses[dtype]['Elements']:
        n=bus_bytes(e['DataType'])
        if n is None:return None
        dims=e['Dimensions']; dims=[dims] if isinstance(dims,int) else dims
        total+=n*math.prod(dims)
    return total
profiles=[]
for s in signals:
    if not s['target_testpoint']:continue
    width=s['width']; size=bus_bytes(s['data_type'])
    size=size*width if size is not None and isinstance(width,int) and s['bus_type']=='NOT_BUS' else size
    profile='configuration_snapshot' if s['block_type']=='Constant' else 'overview' if isinstance(width,int) and width<=16 and s['bus_type']=='NOT_BUS' else 'detail'
    profiles.append({'channel':s['channel'],'profile':profile,'payload_bytes_per_read':size if size is not None else '',
                     'example_rate_hz':20 if profile!='configuration_snapshot' else 0,
                     'example_payload_bytes_per_second':size*20 if size is not None and profile!='configuration_snapshot' else '',
                     'note':'Payload estimate excludes transport, alignment and recorder overhead; rate is a proposed acquisition setting.'})
write_csv('acquisition_profiles.csv',profiles)

# Compare persisted layout and all MATLAB Function source in the SLX archive.
model='nmpc_controller_updated_R2024b.slx'
with zipfile.ZipFile(ROOT/'before'/model) as left, zipfile.ZipFile(ROOT/'models'/'harnesses'/model) as right:
    positions=[]; scripts=[]
    for name in left.namelist():
        if name.startswith('simulink/systems/') and name.endswith('.xml'):
            def geometry(data):
                tree=ET.fromstring(data)
                return {(b.get('SID'),p.get('Name')):p.text for b in tree.iter('Block') for p in b.findall('P') if p.get('Name') in ['Position','Orientation','BlockMirror']}
            assert geometry(left.read(name))==geometry(right.read(name)), ('Layout changed',name)
            positions.append(name)
        if name.startswith('simulink/stateflow/') and name.endswith('.xml'):
            def code(data):
                # model_read wraps long MATLAB calls using continuation lines.
                # Compare tokens while preserving literal strings and comments.
                scripts=[p.text for p in ET.fromstring(data).iter('P') if p.get('Name')=='script']
                return [re.findall(r"'[^'\n]*(?:''[^'\n]*)*'|\"[^\"\n]*\"|%[^\n]*|[A-Za-z_]\w*|\d+(?:\.\d+)?|\S",re.sub(r'\.\.\.[ \t]*\r?\n',' ',s)) for s in scripts]
            assert code(left.read(name))==code(right.read(name)), ('Function code changed',name)
            scripts.append(name)
report={'blocks':len(after),'output_signals':len(signals),'input_mappings':len(inputs),
        'logged_producers':sum(s['simulation_log'] for s in signals),
        'target_testpoints':sum(s['target_testpoint'] for s in signals),
        'unchanged_connections':True,'unchanged_bus_interfaces':True,
        'unchanged_layout_files':len(positions),'unchanged_stateflow_files':len(scripts),
        'known_detail_payload_bytes_per_second_at_20Hz':sum(p['example_payload_bytes_per_second'] for p in profiles if isinstance(p['example_payload_bytes_per_second'],int) and p['profile']=='detail'),
        'unknown_payload_channels':[p['channel'] for p in profiles if p['payload_bytes_per_read']=='']}
(ROOT/'tests'/'instrumentation_checks.json').write_text(json.dumps(report,indent=2))
model_path=ROOT/'models'/'harnesses'/model
manifest={'instrumented_model_sha256':hashlib.sha256(model_path.read_bytes()).hexdigest(),
          'model_saved_unix_time':model_path.stat().st_mtime,
          'model_name':model_path.stem,'target_build_verified':False,
          'runtime_acquisition_verified':False}
(CAT/'instrumentation_manifest.json').write_text(json.dumps(manifest,indent=2))
bus_rows=[]
for bus in buses.values():
    for element in bus['Elements']:
        bus_rows.append({'bus':bus['Name'],'field':element['Name'],
                         'data_type':element['DataType'],'dimensions':json.dumps(element['Dimensions']),
                         'unit':element['Unit']})
write_csv('bus_field_catalog.csv',bus_rows)
print(json.dumps(report,indent=2))

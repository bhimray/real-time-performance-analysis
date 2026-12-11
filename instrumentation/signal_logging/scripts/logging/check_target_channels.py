"""Map named measurements to a newly built dSPACE TRC without touching ControlDesk.

python check_target_channels.py path/to/model.trc --model path/to/model.slx
Exit 0: all required testpoints uniquely mapped; 1: missing/ambiguous;
2: stale metadata or model mismatch. No target or recorder connection is made.
"""
import argparse
import csv
import hashlib
import json
import re
from datetime import datetime
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]

def read_trace(text):
    pattern=re.compile(r'^\s*group\s+"(?P<group>[^"\n]+)"[^\n]*|^\s*(?P<end>endgroup)\b|^\s*(?P<symbol>[\w.\[\]-]+)\s*\n\s*\{(?P<body>[^{}]*)\}',re.MULTILINE)
    stack=[]; entries=[]
    for m in pattern.finditer(text):
        if m['group'] is not None:stack.append(m['group'])
        elif m['end']:
            if not stack:raise ValueError('Unbalanced endgroup')
            stack.pop()
        else:
            body=m['body']; alias=re.search(r'\balias:\s*"([^"]+)"',body)
            flags=re.search(r'\bflags:\s*([^\r\n]+)',body)
            if alias and flags:
                entries.append({'groups':stack.copy(),'alias':alias[1],
                    'symbol':m['symbol'],'flags':flags[1].strip(),
                    'path':'/'.join(stack+[alias[1]])})
    if stack:raise ValueError('Unclosed TRC groups')
    return entries

def normalize(parts):return tuple(re.sub(r'\s+',' ',p).strip() for p in parts)

def map_channel(channel,entries):
    candidates=[e for e in entries if 'OUTPUT' in e['flags'] and e['alias']==channel['channel']]
    if len(candidates)==1:return candidates,'signal_label'
    expected=normalize(['Model Root']+channel['block_path'].split('/')[1:])
    candidates=[e for e in entries if 'OUTPUT' in e['flags'] and normalize(e['groups'])==expected
                and e['alias'] in [channel['channel'],channel['semantic'],
                                   channel.get('actual_signal_label','').strip('<>'),
                                   'Out'+str(channel['source_port'])]]
    # A single output block can expose its descriptive output variable name.
    return candidates,'block_and_port'

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('trace',type=Path); parser.add_argument('--model',type=Path,required=True)
    parser.add_argument('--output',type=Path,default=ROOT/'catalogs/target_channel_map.csv')
    args=parser.parse_args()
    manifest=json.loads((ROOT/'catalogs/instrumentation_manifest.json').read_text())
    digest=hashlib.sha256(args.model.read_bytes()).hexdigest()
    if digest!=manifest['instrumented_model_sha256']:
        print('MODEL_MISMATCH: regenerate the catalog from this model before verifying its trace.');return 2
    text=args.trace.read_text(encoding='utf-8',errors='replace')
    generated=re.search(r'Generated on (\d{2}/\d{2}/\d{4} \d{2}:\d{2}:\d{2})',text)
    if not generated:
        print('UNVERIFIED_TIMESTAMP: expected a VDFGenerator Generated on header.');return 2
    build_time=datetime.strptime(generated[1],'%m/%d/%Y %H:%M:%S')
    if build_time.timestamp()<manifest['model_saved_unix_time']:
        print('STALE_TRACE: this variable description predates the instrumented model. Rebuild first.');return 2
    entries=read_trace(text)
    channels=json.loads((ROOT/'catalogs/signal_catalog.json').read_text())
    rows=[]
    for channel in channels:
        if not channel['target_testpoint']:continue
        candidates,method=map_channel(channel,entries)
        status='mapped' if len(candidates)==1 else 'missing' if not candidates else 'ambiguous'
        rows.append({'channel':channel['channel'],'status':status,'match_method':method,
            'target_path':candidates[0]['path'] if status=='mapped' else '',
            'target_symbol':candidates[0]['symbol'] if status=='mapped' else '',
            'actual_display_name':candidates[0]['alias'] if status=='mapped' else '',
            'candidate_paths':json.dumps([e['path'] for e in candidates]),
            'source_path':channel['block_path'],'source_port':channel['source_port']})
    args.output.parent.mkdir(parents=True,exist_ok=True)
    with args.output.open('w',newline='',encoding='utf-8-sig') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    failed=[r for r in rows if r['status']!='mapped']
    report={'trace':str(args.trace.resolve()),'trace_sha256':hashlib.sha256(args.trace.read_bytes()).hexdigest(),
            'model_sha256':digest,'generated':generated[1],'mapped':len(rows)-len(failed),
            'required':len(rows),'unresolved_channels':[r['channel'] for r in failed],
            'runtime_acquisition_verified':False,
            'note':'Metadata matching alone does not prove runtime acquisition or confirm a target binary was built from this model.'}
    args.output.with_suffix('.json').write_text(json.dumps(report,indent=2))
    print(json.dumps(report,indent=2));return 1 if failed else 0

if __name__=='__main__':raise SystemExit(main())

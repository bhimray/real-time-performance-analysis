"""Read-only MCP smoke probe; never starts a new MATLAB session."""
import json
import os
import queue
import subprocess
import threading
from pathlib import Path

root = Path(os.environ['APPDATA']) / 'MathWorks/Agentic Toolkits/v1'
out = Path(__file__).resolve().parents[2] / 'docs/generated/agent-engineering'
out.mkdir(exist_ok=True)
args = [str(root / 'bin/matlab-mcp-server.exe'), '--matlab-session-mode=existing']
for extension in ['matlab-agentic-toolkit/tools-catalog/matlab-core/tools.json',
                  'simulink-agentic-toolkit/tools/tools.json']:
    args += ['--extension-file', str(root / 'toolkits' / extension)]
messages = queue.Queue()
stderr = open(out / 'mcp-probe-stderr.log', 'w', encoding='utf-8')
proc = subprocess.Popen(args, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                        stderr=stderr, text=True, encoding='utf-8',
                        creationflags=subprocess.CREATE_NO_WINDOW)
def reader():
    for line in proc.stdout:
        try:
            messages.put(json.loads(line))
        except json.JSONDecodeError:
            messages.put({'unparsed': line.rstrip()})
threading.Thread(target=reader, daemon=True).start()
counter = 0
evidence = []
def request(method, params):
    global counter
    counter += 1
    req = {'jsonrpc': '2.0', 'id': counter, 'method': method, 'params': params}
    proc.stdin.write(json.dumps(req) + '\n')
    proc.stdin.flush()
    while True:
        response = messages.get(timeout=50)
        if response.get('id') == counter:
            evidence.append({'request': req, 'response': response})
            (out / 'mcp-probe.json').write_text(json.dumps(evidence, indent=2), encoding='utf-8')
            return response
        if response.get('method') and 'id' in response:
            reply = {'jsonrpc': '2.0', 'id': response['id'], 'result': {}}
            proc.stdin.write(json.dumps(reply) + '\n')
            proc.stdin.flush()
try:
    print(json.dumps(request('initialize', {'protocolVersion': '2024-11-05',
          'capabilities': {}, 'clientInfo': {'name': 'dspace-readonly-probe', 'version': '1.0'}})), flush=True)
    proc.stdin.write(json.dumps({'jsonrpc': '2.0', 'method': 'notifications/initialized'}) + '\n')
    proc.stdin.flush()
    listed = request('tools/list', {})
    available = listed.get('result', {}).get('tools', [])
    print(json.dumps([{'name': t['name'], 'inputSchema': t.get('inputSchema')}
                      for t in available if t['name'] in ['evaluate_matlab_code', 'model_overview']]), flush=True)
    schema = next(t for t in available if t['name'] == 'evaluate_matlab_code')
    code = "disp(version); disp(pwd); disp(find_system('type','block_diagram')); disp(gcs); disp(bdroot);"
    call_args = {'code': code}
    if 'project_path' in schema.get('inputSchema', {}).get('required', []):
        call_args['project_path'] = str(Path.cwd())
    result = request('tools/call', {'name': 'evaluate_matlab_code', 'arguments': call_args})
    print(json.dumps(result), flush=True)
    if not result.get('result', {}).get('isError'):
        info = request('tools/call', {'name': 'evaluate_matlab_code', 'arguments': {
            'code': "disp(get_param('nmpc_controller','FileName')); disp(get_param('nmpc_controller','Dirty')); disp(get_param('nmpc_controller','SimulationStatus')); disp(get_param('nmpc_controller','SolverType')); disp(get_param('nmpc_controller','FixedStep')); disp(which('shareMATLABSession')); disp(which('satk_doctor'));"}})
        print(json.dumps(info), flush=True)
        overview = request('tools/call', {'name': 'model_overview', 'arguments': {
            'model': 'nmpc_controller', 'scope': 'root', 'detail': 'full'}})
        print(json.dumps(overview), flush=True)
        if overview.get('result', {}).get('isError'):
            fallback = request('tools/call', {'name': 'evaluate_matlab_code', 'arguments': {
                'code': "disp(matlab.addons.installedAddons); disp(find_system('nmpc_controller','SearchDepth',1,'Type','Block')); disp(find_system('nmpc_controller','SearchDepth',2,'BlockType','SubSystem'));"}})
            print(json.dumps(fallback), flush=True)
except Exception as exc:
    print(type(exc).__name__ + ': ' + str(exc), flush=True)
finally:
    proc.terminate()
    proc.wait(timeout=10)
    stderr.close()

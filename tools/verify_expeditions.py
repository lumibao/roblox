#!/usr/bin/env python3
"""Static integrity checks for the expedition catalogue and generated integration."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from regional_expeditions import ROUTES, write_registry

assert len(ROUTES) == 8
assert len({r['id'] for r in ROUTES}) == len(ROUTES)
world = (ROOT / 'src/ReplicatedStorage/Shared/WorldData.lua').read_text()
for route in ROUTES:
    assert re.search(r'\b' + re.escape(route['region']) + r'\s*=\s*{', world), route['region']
    assert len(route['steps']) == 3 and 0 < route['reward'] <= 1000
    assert all(len(s['position']) == 3 and s['title'] and s['text'] for s in route['steps'])
    assert len({tuple(s['position']) for s in route['steps']}) == len(route['steps'])
registry = ROOT / 'src/ReplicatedStorage/Shared/ExpeditionData.lua'
before = registry.read_bytes()
write_registry()
assert before == registry.read_bytes(), 'Generated registry was stale'
protocol = (ROOT / 'src/ReplicatedStorage/Shared/RemoteProtocol.lua').read_text()
server = (ROOT / 'src/ServerScriptService/MainServer.server.lua').read_text()
service = (ROOT / 'src/ServerScriptService/Services/ExpeditionService.lua').read_text()
client = (ROOT / 'src/StarterPlayer/StarterPlayerScripts/Controllers/InteractionAndPuzzleController.lua').read_text()
for text, required in [(protocol, 'ExpeditionAction'), (server, 'ExpeditionService.Inspect'),
                       (service, 'Rules.Evaluate'), (service, 'DataService.MarkDirty'),
                       (client, 'rfExpedition:InvokeServer')]:
    assert required in text
print('Expeditions: 8 unique routes, 24 ordered steps; catalogue and integration checks passed.')

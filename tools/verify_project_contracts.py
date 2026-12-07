#!/usr/bin/env python3
"""Cross-check generated project contracts. Static checks, not a Studio playtest."""
import json
import re
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
def read(path): return (ROOT / path).read_text(encoding='utf8')

protocol = read('src/ReplicatedStorage/Shared/RemoteProtocol.lua')
bootstrap = read('src/ServerScriptService/MainServer.server.lua')
fn_block = protocol.split('Functions = {', 1)[1].split('},', 1)[0]
ev_block = protocol.split('Events = {', 1)[1].split('},', 1)[0]
functions = set(re.findall(r'^\s*(\w+)\s*=\s*"\w+"', fn_block, re.M))
events = set(re.findall(r'^\s*(\w+)\s*=\s*"\w+"', ev_block, re.M))
for kind, names, text in [('RF', functions, bootstrap), ('RE', events, bootstrap)]:
    used = set(re.findall(r'\b' + kind + r'\.(\w+)', text))
    assert not (used - names), (kind, sorted(used - names))
assert 'function RemoteProtocol.IsFiniteNumber' in protocol
assert 'function RemoteProtocol.SanitizeString' in protocol
assert 'RateLimits = {' in protocol

registry = read('src/ReplicatedStorage/Shared/AnimationRegistry.lua')
clips = set(re.findall(r'^\s*(\w+)\s*=\s*\{ Id = "\w+", Category =', registry, re.M))
assets = {p.stem for p in (ROOT / 'assets/animations').glob('*.rbxmx')}
assert clips == assets, (sorted(clips - assets), sorted(assets - clips))
assert len(clips) == 64

catalogue = json.loads(read('tools/regional_discoveries.json'))
assert len(catalogue) == 8
assert len({x['id'] for x in catalogue}) == 8
world = read('src/ReplicatedStorage/Shared/WorldData.lua')
for entry in catalogue:
    assert re.search(r'^    ' + entry['region'] + r' = \{', world, re.M), entry['region']
registry = read('src/ReplicatedStorage/Shared/DiscoveryData.lua')
place = ET.parse(ROOT / 'Asteria_Final.rbxlx').getroot()
names = {p.text for p in place.iter('string') if p.get('name') == 'Name'}
for entry in catalogue:
    assert entry['id'] in registry and entry['id'] in names, entry['id']
for required in ['DiscoveryAction', 'ProposalAction', 'GetInitialPlayerState', 'StartOrContinueGame']:
    assert required in functions, required
assert 'PlaceBeyondTheStars' in world.split('WorldData.RegionOrder', 1)[1].split('}', 1)[0]
assert 'GardenPlot_1' in names and 'SoilBed' in names
print(f'Project contract checks passed: {len(functions)} remote functions, {len(events)} events, {len(clips)} animation assets, {len(catalogue)} discovery sites.')

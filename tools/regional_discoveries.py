"""Build interactive regional discovery sites and the matching shared Luau registry.

The JSON catalogue is the single source of truth for both geometry and gameplay.
"""
import json
from pathlib import Path
from rbxlx_core import cf_identity, cf_euler

ROOT = Path(__file__).resolve().parents[1]
SITES = json.loads((ROOT / 'tools/regional_discoveries.json').read_text(encoding='utf8'))

def q(value):
    return json.dumps(value, ensure_ascii=False)

def write_registry():
    lines = ['--!strict', '-- Generated from tools/regional_discoveries.json; do not edit by hand.', 'return {']
    for site in SITES:
        x, y, z = site['position']
        lines.append('    { Id = %s, RegionId = %s, Title = %s, Position = Vector3.new(%s, %s, %s), Body = %s, Reward = %d },' % (
            q(site['id']), q(site['region']), q(site['title']), x, y, z, q(site['text']), site['reward']))
    lines.append('}')
    (ROOT / 'src/ReplicatedStorage/Shared/DiscoveryData.lua').write_text('\n'.join(lines) + '\n', encoding='utf8')

def build_sites(df, world):
    root = df.folder(world, 'RegionalDiscoveries')
    for site in SITES:
        x, y, z = site['position']; color = tuple(site['color']); style = site['style']
        model = df.model(root, site['id'])
        def part(name, size, dx, dy, dz, col, material='Wood', **kw):
            return df.part(model, name, size, cf_identity(x+dx, y+dy, z+dz), col, material, **kw)
        # Each site is an authored, named object with its own interactable and lore.
        if style in ('garden', 'archive'):
            part('WritingTable', (5, .5, 3), 0, 3, 0, (104, 68, 64))
            for dx in (-2, 2):
                for dz in (-1, 1): part('TableLeg', (.4, 3, .4), dx, 1.5, dz, (83, 54, 46))
            obj = part('OpenLedger', (2.1, .25, 1.5), 0, 3.4, 0, (250, 240, 218), 'SmoothPlastic')
            part('Bookmark', (.15, .28, 1.3), 0, 3.5, 0, color, 'Fabric', can_collide=False)
        elif style == 'lantern':
            part('PressBase', (5, 1, 4), 0, .5, 0, (123, 80, 53))
            for dx in (-2,2): part('PressUpright', (.5, 5, .5), dx, 3.5, 0, (112, 68, 45))
            part('PressBeam', (5, .6, .6), 0, 6, 0, (112, 68, 45))
            obj = part('PaperLantern', (2, 2.4, 2), 0, 3.3, 0, color, 'Neon', can_collide=False)
            df.point_light(obj, color, .8, 12)
        elif style == 'chime':
            part('ListeningStone', (4, 3, 4), 0, 1.5, 0, (70, 110, 109), 'Slate')
            obj = part('ResonanceCrystal', (1.5, 2, 1.5), 0, 3.3, 0, color, 'Neon', can_collide=False)
            for dx in (-2, 2): part('ChimePost', (.3, 4, .3), dx, 2, -2, (95, 132, 113))
            part('ChimeCrossbar', (4.5, .3, .3), 0, 4, -2, (95, 132, 113))
        elif style == 'observatory':
            part('ChartPedestal', (3, 3, 3), 0, 1.5, 0, (224, 221, 237), 'Marble')
            obj = part('StarChart', (3.2, .3, 3.2), 0, 3.2, 0, color, 'Metal')
            part('ChartNeedle', (.2, .4, 2), 0, 3.5, 0, (250, 202, 91), 'Neon', can_collide=False)
        elif style == 'coast':
            part('DriftwoodBench', (5, .6, 2), 0, 1, 0, (130, 104, 78))
            for dx in (-2,2): part('BenchLeg', (.5, 1, 1.5), dx, .5, 0, (105, 82, 63))
            obj = part('SeaGlassBottle', (.8, 1.5, .8), 0, 2, 0, color, 'Glass', can_collide=False)
            part('BottleCork', (.45, .3, .45), 0, 2.85, 0, (135, 96, 60))
        elif style == 'highland':
            part('ShelterBack', (7, 6, .6), 0, 3, -2, (113, 93, 88))
            part('ShelterRoof', (8, .6, 5), 0, 6.3, 0, (220, 230, 241), 'Slate')
            for dx in (-3,3): part('ShelterPost', (.6, 6, .6), dx, 3, 2, (113, 93, 88))
            obj = part('HearthBrazier', (2, 1, 2), 0, 1, 0, color, 'Metal')
        else:
            part('ConstellationPlinth', (4, 1, 4), 0, .5, 0, (227, 222, 241), 'Marble')
            obj = part('TravelerStone', (2.5, 4, .8), 0, 3, 0, color, 'Marble')
            for dx in (-.7,0,.7): part('CarvedStar', (.25, .25, .2), dx, 3.4, -.5, (255, 216, 127), 'Neon', can_collide=False)
        df.prompt(obj, 'Inspect', site['title'], 'Discovery', site['id'], max_dist=12)

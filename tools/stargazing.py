"""Generate regional stargazing data and physical observation stations."""
import json
from pathlib import Path
from rbxlx_core import cf_identity

ROOT = Path(__file__).resolve().parents[1]
SITES = json.loads((ROOT / 'tools/stargazing_sites.json').read_text(encoding='utf8'))
q = lambda value: json.dumps(value, ensure_ascii=False)

def write_registry():
    out = ['--!strict', '-- Generated from tools/stargazing_sites.json.', 'return {']
    for site in SITES:
        x, y, z = site['position']
        options = ', '.join(q(option) for option in site['options'])
        out.append('    { Id = %s, RegionId = %s, Title = %s, Position = Vector3.new(%s, %s, %s), Clue = %s, Options = { %s }, Answer = %d, Story = %s, Reward = %d },' % (
            q(site['id']), q(site['region']), q(site['title']), x, y, z, q(site['clue']), options, site['answer'], q(site['story']), site['reward']))
    out.append('}')
    (ROOT / 'src/ReplicatedStorage/Shared/StargazingData.lua').write_text('\n'.join(out) + '\n', encoding='utf8')

def build_sites(df, world):
    folder = df.folder(world, 'StargazingStations')
    for site in SITES:
        x, y, z = site['position']
        color = tuple(site['color'])
        model = df.model(folder, site['id'])
        df.part(model, 'Platform', (5, .5, 5), cf_identity(x, y + .25, z), (101, 90, 120), 'Slate')
        df.part(model, 'Post', (.8, 3.3, .8), cf_identity(x, y + 1.9, z), (104, 79, 114), 'Wood')
        chart = df.part(model, 'StarChart', (4, 1.6, .35), cf_identity(x, y + 4, z), color, 'SmoothPlastic')
        df.surface_sign(chart, site['title'], text_color=(48, 36, 65), bg_color=color)
        df.prompt(chart, 'Study the constellation', site['title'], 'Stargazing', site['id'], max_dist=12)

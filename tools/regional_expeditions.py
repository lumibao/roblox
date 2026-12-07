"""Generate expedition definitions and their interactable world markers."""
import json
from pathlib import Path
from rbxlx_core import cf_identity

ROOT = Path(__file__).resolve().parents[1]
ROUTES = json.loads((ROOT / 'tools/regional_expeditions.json').read_text(encoding='utf8'))

def quote(text):
    return json.dumps(text, ensure_ascii=False)

def write_registry():
    out = ['--!strict', '-- Generated from tools/regional_expeditions.json.', 'return {']
    for route in ROUTES:
        out.append('    { Id = %s, RegionId = %s, Title = %s, Summary = %s, Reward = %d, Steps = {' % (
            quote(route['id']), quote(route['region']), quote(route['title']), quote(route['summary']), route['reward']))
        for step in route['steps']:
            x, y, z = step['position']
            out.append('        { Title = %s, Position = Vector3.new(%s, %s, %s), Text = %s },' % (
                quote(step['title']), x, y, z, quote(step['text'])))
        out.append('    } },')
    out.append('}')
    (ROOT / 'src/ReplicatedStorage/Shared/ExpeditionData.lua').write_text('\n'.join(out) + '\n', encoding='utf8')

def build_markers(df, world):
    root = df.folder(world, 'ExpeditionTrails')
    for route in ROUTES:
        group = df.folder(root, route['id'])
        color = tuple(route['color'])
        for index, step in enumerate(route['steps'], start=1):
            x, y, z = step['position']
            model = df.model(group, f"{route['id']}_Step{index}")
            df.part(model, 'MarkerFoot', (3, .5, 3), cf_identity(x, y + .25, z), (99, 83, 104), 'Slate')
            df.part(model, 'MarkerPost', (.55, 4, .55), cf_identity(x, y + 2.5, z), (103, 72, 62), 'Wood')
            plaque = df.part(model, 'TrailPlaque', (3.4, 2, .35), cf_identity(x, y + 4.5, z), color, 'SmoothPlastic')
            df.surface_sign(plaque, f"{route['title']}\n{index}. {step['title']}", face=5,
                            text_color=(43, 32, 58), bg_color=color)
            df.prompt(plaque, 'Read trail marker', route['title'], 'Expedition', route['id'], index, max_dist=12)

"""Prepare supported mesh-material variants from --particle-links output.

python3 tools/prepare_octopath_fx_library.py EXPORT_DIRECTORY LINKS_JSON NEW_PROPOSAL
Only source-linked missing slots are adapted. No particle behavior is inferred.
"""
import ast
from collections import defaultdict, Counter
from functools import lru_cache
import hashlib
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path(sys.argv[1]).resolve()
audit = json.loads(Path(sys.argv[2]).read_text())
output = Path(sys.argv[3]).resolve()
if output.exists() or not output.is_relative_to(ROOT / 'art_source/proposals'):
    raise ValueError('Choose a new proposal directory')
parser = ROOT / 'tools/import_octopath_library.py'
tree = ast.parse(parser.read_text())
tree.body = [n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name in {'resolve', 'native_path', 'parameter_blocks', 'properties'}]
materials = defaultdict(list)
for path in SOURCE.rglob('*.mat'):
    materials[path.stem].append(path)
ns = dict(re=re, SOURCE=SOURCE, RECOVER_MODELS=True, materials=materials)
exec(compile(tree, str(parser), 'exec'), ns)
properties = lru_cache(None)(ns['properties'])
entries = {e['source']: e for e in json.loads((ROOT / 'assets/octopath/recovered_models/manifest.json').read_text()) if e['missing_materials']}
links = defaultdict(list)
for link in audit['links']:
    if link['mesh'] in entries:
        links[link['mesh'], link['material']].append(link)
specs, models, pending = {}, [], []
for (mesh_source, mat_source), references in sorted(links.items()):
    try:
        native = properties(SOURCE / mat_source)
        params, scalars = native['TextureParameters'], native['ScalarParameters']
        blend = native.get('BlendMode', '')
        if not any(mode in blend for mode in ['Translucent', 'Additive']):
            raise ValueError('Blend mode requires separate adaptation')
        def texture(role):
            path = ROOT / 'assets/octopath' / ns['native_path'](params[role], '.png').relative_to(SOURCE)
            if not path.is_file():
                raise ValueError('Missing texture: ' + role)
            return 'res://' + path.relative_to(ROOT).as_posix()
        # Only the shared material family whose controls match mesh_fx.
        parent = (SOURCE / mat_source).with_suffix('.props.txt').read_text()
        parent_match = re.search(r"^Parent = \w+'([^']+)'", parent, re.M)
        family = parent_match[1].rsplit('.', 1)[-1] if parent_match else ''
        supported = {'FxMi_DpBasetexOpaDepfadeMdl_A', 'FxMi_DpBasetexMdl_A', 'FxMi_DpBasetex_A', 'FxMi_DpBasetex_B', 'FxMi_DpBasetexOpa_A', 'FxMi_DpBadetexOpaMdl_A', 'FxMi_DpBasetexDepfade_A', 'FxMi_DpBasetexDepfadeAdd_A', 'FxMi_DpBasetexDepfadeMdlAdd_A', 'FxMi_DpBasetexOpaDepfade_A'}
        if family not in supported:
            raise ValueError('Master family requires its own shader adaptation')
        key = Path(mat_source).stem + '_' + hashlib.sha256(mat_source.encode()).hexdigest()[:10]
        spec = {'kind': 'mesh_fx', 'base': texture('BaseTexture'), 'opacity': texture('OpacityTexture'), 'tile': [scalars['BaseTexTill_U'], scalars['BaseTexTill_V']], 'scroll': [scalars['BaseTexSpd_X'], scalars['BaseTexSpd_Y']], 'mask_tile': [scalars['OpacityTexTile_U'], scalars['OpacityTexTile_V']], 'mask_scroll': [scalars['OpacityTexSpd_X'], scalars['OpacityTexSpd_Y']], 'mask_turns': scalars['OpacityTexRotAngle'], 'opacity_power': scalars['OpacityPower'], 'source': mat_source}
        spec['base_turns'] = scalars.get('BaseTexRotAngle', 0)
        switch = native.get('StaticSwitches', {}).get('OpacityTexture_Switch')
        if switch is None:
            raise ValueError('Missing explicit opacity switch')
        spec['use_opacity_texture'] = switch
        spec['blend'] = 'add' if 'Additive' in blend else 'mix'
        if not switch:
            spec['opacity'] = spec['base']
        doc = json.loads((SOURCE / mesh_source).read_text())
        bindings = []
        for mesh in doc['meshes']:
            for surface, primitive in enumerate(mesh['primitives']):
                name = doc['materials'][primitive['material']]['name']
                if name != 'dummy_material_0':
                    raise ValueError('Mesh has existing material slots; override requires explicit slot mapping')
                bindings.append({'mesh': mesh['name'], 'surface': surface, 'expected_surfaces': len(mesh['primitives']), 'material': key, 'source_material': name})
        specs[key] = spec
        models.append({'source': str(Path(mesh_source).with_suffix('')) + '/' + key + '.gltf', 'original_mesh': mesh_source, 'model': 'res://assets/octopath/' + entries[mesh_source]['file'], 'bindings': bindings, 'unresolved': [], 'source_links': references})
    except (KeyError, ValueError, OSError) as error:
        pending.append({'mesh': mesh_source, 'material': mat_source, 'reason': str(error).replace(str(SOURCE) + '/', ''), 'source_links': references})
linked_meshes = {mesh for mesh, material in links}
output.mkdir(parents=True)
plan = {'status': 'TỰ DUYỆT THEO CHỈ THỊ NGƯỜI DÙNG', 'materials': specs, 'models': models, 'pending': pending, 'gallery_limit': 49, 'source_recovery_unchanged': True, 'audit': {'particle_sources_scanned': audit['scanned'], 'scan_failures': audit['failures'], 'total_source_links': len(audit['links']), 'unlinked_meshes': sorted(set(entries) - linked_meshes), 'unique_adapted_meshes': len({m['original_mesh'] for m in models})}, 'limitations': ['Godot mesh material variants, not recovered Unreal graphs', 'No depth fade, dynamic parameters, particle motion, timing or HDR intensity', 'One original mesh can have many material variants; these are not additional unique models']}
(output / 'plan.json').write_text(json.dumps(plan, ensure_ascii=False, indent=2) + '\n')
print('Mesh variants:', len(models), 'materials:', len(specs), 'unique meshes:', plan['audit']['unique_adapted_meshes'])
print('Deferred:', dict(Counter(p['reason'] for p in pending)))

import json, struct, sys
def info(path):
    with open(path,'rb') as f:
        magic, ver, length = struct.unpack('<4sII', f.read(12))
        clen, ctype = struct.unpack('<I4s', f.read(8))
        j = json.loads(f.read(clen))
    anims = [a.get('name') for a in j.get('animations', [])]
    skins = [(s.get('name'), len(s.get('joints', []))) for s in j.get('skins', [])]
    meshes = j.get('meshes', [])
    prims = sum(len(m['primitives']) for m in meshes)
    nodes = len(j.get('nodes', []))
    mats = len(j.get('materials', []))
    # animation durations
    durs = {}
    for a in j.get('animations', []):
        mx = 0
        for s in a['samplers']:
            acc = j['accessors'][s['input']]
            mx = max(mx, acc.get('max', [0])[0])
        durs[a.get('name')] = round(mx, 2)
    print(path.split('/')[-1], 'nodes', nodes, 'meshes', len(meshes), 'prims', prims, 'mats', mats, 'skins', skins)
    print('   anims', durs)
for p in sys.argv[1:]:
    info(p)

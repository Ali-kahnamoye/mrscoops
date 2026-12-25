import bpy
p = bpy.ops.export_scene.gltf.get_rna_type().properties
for k in p.keys():
    if 'anim' in k or 'skin' in k or 'armature' in k or 'bone' in k or 'action' in k:
        try:
            print(k, p[k].type, getattr(p[k],'default',None), [e.identifier for e in p[k].enum_items] if p[k].type=='ENUM' else '')
        except Exception as e:
            print(k, 'ERR', e)

"""Writes Godot .tscn files from Python tables, for work without the editor. Used by chapter_*_layout.py."""
class T:
    def __init__(s): s.ext={}; s.sub=[]; s.nodes=[]
    def e(s,path,kind="Script"):
        if path not in s.ext: s.ext[path]=(f"e{len(s.ext)+1}",kind)
        return f'ExtResource("{s.ext[path][0]}")'
    def r(s,kind,**p):
        i=f"s{len(s.sub)+1}"; s.sub.append((i,kind,p)); return f'SubResource("{i}")'
    def n(s,name,typ=None,parent=".",script=None,inst=None,unique=False,**p):
        if script: p={'script':s.e(script),**p}
        h=f'[node name="{name}"'+(f' type="{typ}"' if typ else '')
        if s.nodes: h+=f' parent="{parent}"'
        if inst: h+=f' instance={s.e(inst,"PackedScene")}'
        s.nodes.append((h+']',unique,p))
    def w(s,f):
        o=['[gd_scene format=3]\n']
        for p,(i,k) in s.ext.items(): o.append(f'[ext_resource type="{k}" path="{p}" id="{i}"]')
        o.append('')
        for i,k,p in s.sub: o.append(f'[sub_resource type="{k}" id="{i}"]\n'+''.join(f'{a} = {b}\n' for a,b in p.items()))
        for h,u,p in s.nodes: o.append(h+'\n'+('unique_name_in_owner = true\n' if u else '')+''.join(f'{a} = {b}\n' for a,b in p.items()))
        open(f,'w').write('\n'.join(o))
G = 'res://src/gameplay/'
C = 'res://src/world/'
RIG = G + 'rig/silhouette_rig.gd'
def v(x, y): return f'Vector2({x}, {y})'
def pts(*a): return 'PackedVector2Array(' + ', '.join(str(x) for p in a for x in p) + ')'

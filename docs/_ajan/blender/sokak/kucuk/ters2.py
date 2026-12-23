import sys, math; sys.path[0:0]=['/root/is/blender/sokak','/root/is/blender/garaj','/root/is/blender']
import bpy, bmesh, numpy as np; from mathutils import Vector; from collections import Counter; from kit import C4
def bak(g,kam_yerel,kutu):      # modül kendi koordinatında (Godot): kameradan kutudaki noktalara ışın
    with bpy.data.libraries.load(f"/root/is/blender/sokak/out/{g}.blend") as (a,b): b.meshes=[m for m in a.meshes if m==g]
    me=b.meshes[0]; bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); from mathutils.bvhtree import BVHTree; T=BVHTree.FromBMesh(bm); o=C4@Vector(kam_yerel); S={}
    X0,X1,Y0,Y1,Z=kutu
    for i in range(60):
        for j in range(30):
            h=C4@Vector((X0+(X1-X0)*i/59,Y0+(Y1-Y0)*j/29,Z)); d=(h-o).normalized(); q,n,f,_=T.ray_cast(o,d)
            if q is not None and n.dot(d)>0.02: S.setdefault(f,0); S[f]+=1
    gor=set(); C4i=C4.inverted(); ck=[]
    for f in sorted(S,key=lambda k:-S[k]):
        if f in gor: continue
        yig=[bm.faces[f]]; P={f}
        while yig:
            a=yig.pop()
            for e in a.edges:
                for b2 in e.link_faces:
                    if b2.index not in P: P.add(b2.index); yig.append(b2)
        gor|=P; V=[C4i@v.co for k in P for v in bm.faces[k].verts]; ck.append((sum(S.get(k,0) for k in P),len(P),[round(min(v[i] for v in V),2) for i in range(3)],[round(max(v[i] for v in V),2) for i in range(3)]))
    print(g,"parça:",*sorted(ck,key=lambda q:-q[0])[:7],sep="\n   ")
# bina1: yer (-3.9,17.5) yaw 180 → yerel = (-(x+3.9), y, -(z-17.5)); karsi kamera (0,1.6,7.5)
bak("bina1",(-3.9,1.6,10.0),(-5.6,-2.6,3.1,3.9,0.1))
bak("cephe",(-1.2,1.6,6.8),(-1.5,0.8,3.5,4.6,0.8))
bak("bina5",(-1.2-9.86,1.6,6.8),(-3.0,-1.0,3.5,4.6,0.8))

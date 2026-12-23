# yon.py : grupları kurar, açıklık pervazı ve büyük yan/arka yüzlerin yönünü denetler (doku pişirmeden)
import sys; sys.path[0:0]=['/root/is/blender/sokak','/root/is/blender']
import bpy, numpy as np; bpy.ops.wm.read_factory_settings(use_empty=True)
import sokak as S, sokak2, bina, esya, uzak; from kit import GRUP
for g in "bina1 bina1b bina2 bina2b bina3 bina4 bina5 cephe".split():
    S.BINA[g](); T=0; P=[]; kot=0; top=0
    for o in GRUP[g]:
        if not o.name.startswith(("cephe","yan","oda","govde")): continue
        me=o.data; M=o.matrix_world
        for p in me.polygons:
            if p.area<0.04: continue
            c=M@p.center; n=(M.to_3x3()@p.normal).normalized()
            if o.name.startswith("yan"):
                top+=1; kot+= (n.x*c.x<0 and abs(n.x)>0.9)
                if n.x*c.x<0 and abs(n.x)>0.9: P.append(("yan",round(c.x,1),round(-c.y,1),round(n.x,1)))
    # pervaz: ön yüzle paylaşılan kenarın iki yüzü aynı yönde mi (tutarlı yüzey)
    tut=ters=0
    for o in GRUP[g]:
        if not o.name.startswith("cephe"): continue
        import bmesh; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=1e-4)
        for e in bm.edges:
            if len(e.link_faces)==2 and abs(e.link_faces[0].normal.dot(e.link_faces[1].normal))<0.1: tut+=e.is_contiguous; ters+=not e.is_contiguous
        bm.free()
    print(f"{g:7s} pervaz kenarı tutarlı {tut} ters {ters} · yan duvar {top} ters {kot}",P[:4])

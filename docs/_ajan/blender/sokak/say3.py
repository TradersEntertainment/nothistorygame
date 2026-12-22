# say3.py <ad...> : kopuk parçaların yüz sayısına göre dökümü
import bpy, bmesh, sys, collections
for ad in sys.argv[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(f"/root/is/blender/sokak/out/{ad}.blend") as (a,b): b.meshes = list(a.meshes)
    me = max(b.meshes,key=lambda m: len(m.polygons)); bm = bmesh.new(); bm.from_mesh(me); gor = set(); H = collections.Counter(); T = collections.Counter()
    for v in bm.verts:
        if v in gor: continue
        y = [v]; gor.add(v); P = []
        while y:
            q = y.pop(); P.append(q)
            for e in q.link_edges:
                w = e.other_vert(q)
                if w not in gor: gor.add(w); y.append(w)
        F = {f for q in P for f in q.link_faces}; k = (len(P),len(F)); H[k] += 1; T[k] += sum(len(f.verts)-2 for f in F)
    print(ad,"toplam",sum(T.values()),"|",", ".join(f"{k[0]}n/{k[1]}y ×{H[k]} = {t}" for k,t in T.most_common(14)),flush=True)

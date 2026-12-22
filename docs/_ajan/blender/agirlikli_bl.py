# agirlikli_bl.uygula(o): Blender ağında alan × açı ağırlıklı köşe normali (hazır WEIGHTED_NORMAL değiştiricisi bpy 5.3.1'de sapmayı büyütüyor: 30,6° → 44,3°).
# Yumuşak küme = aynı köşede, keskin olmayan kenarlarla birbirine bağlı yüzler. Pişirmeden ÖNCE çağrılır: kabartma ve ışık da doğru normalle pişer.
import bmesh, math
from mathutils import Vector
def uygula(o, aci=50., serbest=()):
    """serbest: kumaş yüzlerinin kümesi; aralarındaki kenar açıya bakılmadan yumuşaktır (dar kıvrımda yüzler tek tek parlamasın)"""
    me = o.data; bm = bmesh.new(); bm.from_mesh(me); bm.normal_update(); bm.verts.ensure_lookup_table(); N = [None]*len(me.loops); lim = math.radians(aci); al = {f.index: f.calc_area() for f in bm.faces}; k = 0
    for f in bm.faces:
        for l in f.loops: l.index = k; k += 1          # from_mesh yüz sırasını korur: köşe sırası = me.loops
    for v in bm.verts:
        kalan = set(v.link_loops)
        while kalan:
            ilk = kalan.pop(); kume = [ilk]; yig = [ilk]
            while yig:
                l = yig.pop()
                for e in (l.edge, l.link_loop_prev.edge):
                    if not e.smooth or len(e.link_faces) != 2 or (e.calc_face_angle(0) > lim and not (e.link_faces[0].index in serbest and e.link_faces[1].index in serbest)): continue
                    for m in list(kalan):
                        if m.face is not l.face and e in m.face.edges: kalan.discard(m); kume.append(m); yig.append(m)
            t = Vector((0, 0, 0))
            for l in kume: t += l.face.normal * (al[l.face.index]*l.calc_angle())
            for l in kume:
                n = t.normalized() if t.length > 1e-16 and l.face.smooth else l.face.normal
                N[l.index] = n if n.dot(l.face.normal) > 0 or l.face.index in serbest else l.face.normal
    bm.free(); me.normals_split_custom_set([tuple(n) for n in N]); me.update()
def sapma(o):
    """alan ağırlıklı ortalama köşe–yüz sapması (derece)"""
    me = o.data; C = me.corner_normals; t = a = 0.
    for p in me.polygons: t += p.area*sum(math.degrees(C[i].vector.angle(p.normal, 0.)) for i in p.loop_indices)/p.loop_total; a += p.area
    return t/max(a, 1e-12)

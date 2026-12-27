#!/usr/bin/env python3
"""esya38.py <cikti-dizini> [ad ...]: G38'in Blender'da kodla yapılan el eşyaları (bpy 5.3.1; hazır model ve fotoğraf yok).
Her eşya: gerçek boyunda, dik ekseni +Y (glTF), 1.500-6.000 üçgen, tek boyanmış doku. Boya: her parçanın "boya" malzemesi
(taban + koyu + açık ton, fırça lekesi, damar, köşe aşınması, çukur gölgesi) Cycles'ta ışıma olarak dokuya pişirilir;
oyunda EsyaModel._malzeme toon çizer. Işıyan parça ayrı malzemedir (emissive). Tohum sabittir: aynı girdi aynı eşya."""
import sys, os, math, random
import bpy
import numpy as np, bmesh
from mathutils import Vector, Matrix, noise

TAU = math.tau


# ------------------------------------------------------------------ boya
def _hex(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return [(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in c] + [1.0]


def boya(ad, taban, koyu=None, acik=None, damar=None, leke=9.0, golge=0.55, kenar=0.45, kenar_renk=None, isik=0.0, cizgi=None, baski=None):
    """damar: (x, y, z) germe: küçük eksen boyunca uzayan çizgi (ahşap, kumaş). leke: fırça lekesinin sıklığı (eşya boyuna göre).
    cizgi: (renk, eksen, sıklık, kalınlık) boyalı yivler. isik > 0: ışıyan malzeme (pişmez)"""
    m = bpy.data.materials.new(ad)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    em = N("ShaderNodeEmission")
    L(em.outputs[0], out.inputs[0])
    koyu = koyu or taban
    acik = acik or taban
    tc = N("ShaderNodeTexCoord")
    mp = N("ShaderNodeMapping")
    L(tc.outputs["Object"], mp.inputs["Vector"])
    olc = m["olcek"] = 1.0
    n1 = N("ShaderNodeTexNoise")
    n1.inputs["Scale"].default_value = leke
    n1.inputs["Detail"].default_value = 3.0
    n1.inputs["Roughness"].default_value = 0.55
    L(mp.outputs[0], n1.inputs["Vector"])
    r1 = N("ShaderNodeValToRGB")
    r1.color_ramp.interpolation = "B_SPLINE"
    e = r1.color_ramp.elements
    e[0].position, e[0].color = 0.28, _hex(koyu)
    e[1].position, e[1].color = 0.74, _hex(acik)
    o = e.new(0.5)
    o.color = _hex(taban)
    L(n1.outputs[0], r1.inputs[0])
    renk = r1.outputs[0]
    if damar:
        m2 = N("ShaderNodeMapping")
        m2.inputs["Scale"].default_value = damar
        L(tc.outputs["Object"], m2.inputs["Vector"])
        n2 = N("ShaderNodeTexNoise")
        n2.inputs["Scale"].default_value = 1.0
        n2.inputs["Detail"].default_value = 4.0
        n2.inputs["Distortion"].default_value = 0.6
        L(m2.outputs[0], n2.inputs["Vector"])
        r2 = N("ShaderNodeValToRGB")
        r2.color_ramp.elements[0].position, r2.color_ramp.elements[0].color = 0.36, (0.42, 0.42, 0.42, 1)
        r2.color_ramp.elements[1].position, r2.color_ramp.elements[1].color = 0.62, (1.12, 1.12, 1.12, 1)
        L(n2.outputs[0], r2.inputs[0])
        renk = _karis(nt, "MULTIPLY", 0.75, renk, r2.outputs[0])
    if cizgi:
        cr, eks, sik, kal = cizgi
        sx = N("ShaderNodeSeparateXYZ")
        L(tc.outputs["Object"], sx.inputs[0])
        mu = _mat(nt, "MULTIPLY", sx.outputs["XYZ".index(eks)], sik)
        fr = _mat(nt, "FRACT", mu)
        ls = _mat(nt, "LESS_THAN", fr, kal)
        renk = _karis(nt, "MIX", ls, renk, _hex(cr))
    if baski:
        # Baskı: ön yüzde (Blender -Y) dikdörtgenler [(renk, x0, x1, z0, z1)], kenarı hafif düzensiz mürekkep
        sp = N("ShaderNodeSeparateXYZ")
        L(tc.outputs["Object"], sp.inputs[0])
        gn = N("ShaderNodeNewGeometry")
        sg = N("ShaderNodeSeparateXYZ")
        L(gn.outputs["Normal"], sg.inputs[0])
        on = _mat(nt, "LESS_THAN", sg.outputs[1], -0.5)
        for cr, x0, x1, z0, z1 in baski:
            k_ = _mat(nt, "MULTIPLY", _mat(nt, "GREATER_THAN", sp.outputs[0], x0), _mat(nt, "LESS_THAN", sp.outputs[0], x1))
            k_ = _mat(nt, "MULTIPLY", k_, _mat(nt, "MULTIPLY", _mat(nt, "GREATER_THAN", sp.outputs[2], z0), _mat(nt, "LESS_THAN", sp.outputs[2], z1)))
            k_ = _mat(nt, "MULTIPLY", k_, on)
            mr = _mat(nt, "MULTIPLY_ADD", n1.outputs[0], 0.12, 0.9)      # mürekkep: %4 dalga (iri leke bandı kirli gösteriyordu)
            renk = _karis(nt, "MIX", _mat(nt, "MULTIPLY", k_, _mat(nt, "MINIMUM", mr, 1.0)), renk, _hex(cr))
    # Işık: üstten yumuşak boyalı aydınlık
    ge = N("ShaderNodeNewGeometry")
    sn = N("ShaderNodeSeparateXYZ")
    L(ge.outputs["Normal"], sn.inputs[0])
    ny = _mat(nt, "MULTIPLY_ADD", sn.outputs[2], 0.5, 0.5)
    r3 = N("ShaderNodeValToRGB")
    r3.color_ramp.elements[0].color = (0.8, 0.8, 0.84, 1)
    r3.color_ramp.elements[1].color = (1.1, 1.08, 1.03, 1)
    L(ny, r3.inputs[0])
    renk = _karis(nt, "MULTIPLY", 1.0, renk, r3.outputs[0])
    # Köşe aşınması: pahlı normal ile yüz normalinin farkı
    bv = N("ShaderNodeBevel")
    bv.samples = 8
    bv.name = "pah"
    dp = N("ShaderNodeVectorMath")
    dp.operation = "DOT_PRODUCT"
    L(bv.outputs[0], dp.inputs[0])
    L(ge.outputs["Normal"], dp.inputs[1])
    ed = _mat(nt, "SUBTRACT", 1.0, dp.outputs["Value"])
    ed = _mat(nt, "MULTIPLY", ed, 7.0)
    n3 = N("ShaderNodeTexNoise")
    n3.inputs["Scale"].default_value = leke * 4.0
    L(mp.outputs[0], n3.inputs["Vector"])
    ed = _mat(nt, "MULTIPLY", ed, n3.outputs[0])
    ed = _mat(nt, "MINIMUM", ed, 1.0)
    ed = _mat(nt, "MULTIPLY", ed, kenar)
    renk = _karis(nt, "MIX", ed, renk, _hex(kenar_renk) if kenar_renk else _hex(acik))
    ao = N("ShaderNodeAmbientOcclusion")
    ao.samples = 16
    ao.name = "ao"
    r4 = N("ShaderNodeValToRGB")
    g = 1.0 - golge
    r4.color_ramp.elements[0].position, r4.color_ramp.elements[0].color = 0.15, (g * 0.92, g * 0.9, g, 1)
    r4.color_ramp.elements[1].position, r4.color_ramp.elements[1].color = 0.85, (1, 1, 1, 1)
    L(ao.outputs["AO"], r4.inputs[0])
    renk = _karis(nt, "MULTIPLY", 1.0, renk, r4.outputs[0])
    L(renk, em.inputs[0])
    m["isik"] = isik
    m["taban"] = taban
    return m


def _mat(nt, op, a, b=None, c=None):
    n = nt.nodes.new("ShaderNodeMath")
    n.operation = op
    for i, v in enumerate((a, b, c)):
        if v is None:
            continue
        if isinstance(v, (int, float)):
            n.inputs[i].default_value = v
        else:
            nt.links.new(v, n.inputs[i])
    return n.outputs[0]


def _karis(nt, tur, f, a, b):
    n = nt.nodes.new("ShaderNodeMix")
    n.data_type = "RGBA"
    n.blend_type = tur
    n.clamp_factor = True
    fi, ai, bi = n.inputs[0], n.inputs[6], n.inputs[7]
    for s, v in ((fi, f), (ai, a), (bi, b)):
        if isinstance(v, (int, float, list, tuple)):
            s.default_value = v
        else:
            nt.links.new(v, s)
    return n.outputs[2]


AHSAP = dict(taban="#7a5232", koyu="#4e3220", acik="#a5764a", damar=(55, 55, 5), kenar_renk="#c79a66")
ACIK_AHSAP = dict(taban="#a67c4c", koyu="#7a5632", acik="#caa06a", damar=(55, 55, 5), kenar_renk="#e2c08c")
DEMIR = dict(taban="#4b4e55", koyu="#2f3138", acik="#71767f", kenar_renk="#a7adb6", kenar=0.7)
ALTIN = dict(taban="#c8952e", koyu="#8a5a18", acik="#eac45e", kenar_renk="#ffe9a4", kenar=0.8)
PIRINC = dict(taban="#a87a34", koyu="#6b4718", acik="#cfa255", kenar_renk="#f0d48a", kenar=0.75)
BRONZ = dict(taban="#8a6128", koyu="#4c3212", acik="#b98a45", kenar_renk="#e6bd74", kenar=0.8)
KAGIT = dict(taban="#efe6cf", koyu="#dccfb0", acik="#f8f2e2", kenar_renk="#fffaf0", golge=0.35, kenar=0.3, leke=22)


# ------------------------------------------------------------------ biçim
class Parca:
    """Tek bmesh'te biriken parçalar; her yüz bir malzeme"""
    def __init__(s, ad):
        s.ad = ad
        s.bm = bmesh.new()
        # Önceki parçaların işareti katmanda durur (bevel/subdivide sonrası Python sarmalayıcısı değişiyor, küme üyeliği güvenilmez)
        s.lv = s.bm.verts.layers.int.new("eski")
        s.lf = s.bm.faces.layers.int.new("eski")
        s.malz = []

    def m(s, ad, **k):
        for i, x in enumerate(s.malz):
            if x.name.split(".")[0] == ad:
                return i
        s.malz.append(boya(ad, **k))
        return len(s.malz) - 1

    def _bit(s, once, mi, donusum=None, yumusak=True):
        yeni_v = [v for v in s.bm.verts if not v[s.lv]]
        yeni_f = [f for f in s.bm.faces if not f[s.lf]]
        if donusum:
            bmesh.ops.transform(s.bm, matrix=donusum, verts=yeni_v)
        for f in yeni_f:
            f.material_index = mi
            f.smooth = yumusak
        return yeni_v

    def _once(s):
        for v in s.bm.verts:
            v[s.lv] = 1
        for f in s.bm.faces:
            f[s.lf] = 1

    def torna(s, profil, mi, n=20, donusum=None, kapak=True, el=0.0, tohum=1):
        """profil: [(r, z)] alttan üste. el: el işi düzensizliği (m)"""
        o = s._once()
        hal = []
        for r, z in profil:
            hl = []
            for k in range(n):
                a = TAU * k / n
                rr = r
                if el:
                    rr += el * noise.noise(Vector((math.cos(a) * 1.7 + tohum * 7.1, math.sin(a) * 1.7, z * 40)))
                hl.append(s.bm.verts.new((rr * math.cos(a), rr * math.sin(a), z)))
            hal.append(hl)
        for i in range(len(hal) - 1):
            for k in range(n):
                s.bm.faces.new((hal[i][k], hal[i][(k + 1) % n], hal[i + 1][(k + 1) % n], hal[i + 1][k]))
        if kapak:
            for hl, z, ters in ((hal[0], profil[0][1], True), (hal[-1], profil[-1][1], False)):
                if (profil[0] if ters else profil[-1])[0] < 1e-5:
                    continue
                c = s.bm.verts.new((0, 0, z))
                for k in range(n):
                    a, b = hl[k], hl[(k + 1) % n]
                    s.bm.faces.new((c, b, a) if ters else (c, a, b))
        return s._bit(o, mi, donusum)

    def boru(s, yol, r, mi, n=8, donusum=None, el=0.0, basik=1.0, tohum=1):
        """yol: noktalar; r: sayı ya da liste. basik: kesitin ikinci ekseni"""
        o = s._once()
        yol = [Vector(p) for p in yol]
        rs = r if isinstance(r, (list, tuple)) else [r] * len(yol)
        hal = []
        u0 = None
        for i, p in enumerate(yol):
            t = (yol[min(i + 1, len(yol) - 1)] - yol[max(i - 1, 0)]).normalized()
            if u0 is None:
                u = t.orthogonal().normalized()
            else:
                u = (u0 - t * u0.dot(t)).normalized()
            u0 = u
            w = t.cross(u)
            hl = []
            for k in range(n):
                a = TAU * k / n
                rr = rs[i] * (1.0 + (el * noise.noise(p * 30 + Vector((a, tohum * 3.3, 0))) if el else 0.0))
                hl.append(s.bm.verts.new(p + u * math.cos(a) * rr + w * math.sin(a) * rr * basik))
            hal.append(hl)
        for i in range(len(hal) - 1):
            for k in range(n):
                s.bm.faces.new((hal[i][k], hal[i][(k + 1) % n], hal[i + 1][(k + 1) % n], hal[i + 1][k]))
        for hl, ters, p, d in ((hal[0], True, yol[0], yol[0] - yol[1]), (hal[-1], False, yol[-1], yol[-1] - yol[-2])):
            c = s.bm.verts.new(p + d.normalized() * rs[0 if ters else -1] * 0.35)
            for k in range(n):
                a, b = hl[k], hl[(k + 1) % n]
                s.bm.faces.new((c, b, a) if ters else (c, a, b))
        return s._bit(o, mi, donusum)

    def halka(s, R, r, mi, n=20, m=8, donusum=None, oval=1.0):
        o = s._once()
        hal = []
        for i in range(n):
            a = TAU * i / n
            c = Vector((math.cos(a) * R, math.sin(a) * R * oval, 0))
            d = Vector((math.cos(a), math.sin(a), 0))
            hal.append([s.bm.verts.new(c + d * r * math.cos(TAU * k / m) + Vector((0, 0, r * math.sin(TAU * k / m)))) for k in range(m)])
        for i in range(n):
            for k in range(m):
                a, b = hal[i], hal[(i + 1) % n]
                s.bm.faces.new((a[k], b[k], b[(k + 1) % m], a[(k + 1) % m]))
        return s._bit(o, mi, donusum)

    def levha(s, nokta, kal, mi, pah=0.0, donusum=None, seg=2):
        """2B çevre (x, z) -> y kalınlığında, pahlı levha"""
        o = s._once()
        v = [s.bm.verts.new((x, -kal / 2, z)) for x, z in nokta]
        f = s.bm.faces.new(v)
        r = bmesh.ops.extrude_face_region(s.bm, geom=[f])
        vv = [g for g in r["geom"] if isinstance(g, bmesh.types.BMVert)]
        bmesh.ops.translate(s.bm, vec=(0, kal, 0), verts=vv)
        yv = [q for q in s.bm.verts if not q[s.lv]]
        yf = [q for q in s.bm.faces if not q[s.lf]]
        bmesh.ops.recalc_face_normals(s.bm, faces=yf)
        if pah:
            ye = set(e for q in yf for e in q.edges)
            bmesh.ops.bevel(s.bm, geom=list(ye), offset=pah, segments=seg, profile=0.5, affect="EDGES", clamp_overlap=True)
        return s._bit(o, mi, donusum)

    def kutu(s, b, mi, pah=0.004, seg=3, donusum=None, el=0.0, bol=0):
        o = s._once()
        bmesh.ops.create_cube(s.bm, size=1.0, matrix=Matrix.Diagonal((b[0], b[1], b[2], 1)))
        yf = [q for q in s.bm.faces if not q[s.lf]]
        ye = list(set(e for q in yf for e in q.edges))
        if bol:
            bmesh.ops.subdivide_edges(s.bm, edges=ye, cuts=bol, use_grid_fill=True)
        kos = [e for e in s.bm.edges if e.is_manifold and all(not f[s.lf] for f in e.link_faces) and e.calc_face_angle(0) > 0.7]
        if pah:
            bmesh.ops.bevel(s.bm, geom=kos, offset=pah, segments=seg, profile=0.5, affect="EDGES", clamp_overlap=True)
        yv = [q for q in s.bm.verts if not q[s.lv]]
        if el:
            for v in yv:
                v.co += Vector((noise.noise(v.co * 25), noise.noise(v.co * 25 + Vector((9, 0, 0))), noise.noise(v.co * 25 + Vector((0, 9, 0))))) * el
        return s._bit(o, mi, donusum)

    def kure(s, r, mi, olcek=(1, 1, 1), n=16, donusum=None, el=0.0):
        o = s._once()
        bmesh.ops.create_uvsphere(s.bm, u_segments=n, v_segments=max(6, n * 5 // 8), radius=r)
        yv = [q for q in s.bm.verts if not q[s.lv]]
        for v in yv:
            if el:
                v.co *= 1.0 + el * noise.noise(v.co * (2.0 / r))
            v.co = Vector((v.co.x * olcek[0], v.co.y * olcek[1], v.co.z * olcek[2]))
        return s._bit(o, mi, donusum)

    def yuzey(s, f, nu, nv, mi, kal=0.0, donusum=None):
        """f(u, v) -> nokta, u, v 0..1; kal: kalınlık (iki yüzlü kabuk)"""
        o = s._once()
        g = [[s.bm.verts.new(f(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
        fs = []
        for i in range(nu):
            for j in range(nv):
                fs.append(s.bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1])))
        if kal:
            bmesh.ops.recalc_face_normals(s.bm, faces=fs)
            bmesh.ops.solidify(s.bm, geom=fs, thickness=kal)
        return s._bit(o, mi, donusum)

    def bitir(s, cikti, doku=512, aci=38.0, ornek=20):
        bm = s.bm
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        me = bpy.data.meshes.new(s.ad)
        bm.to_mesh(me)
        bm.free()
        for m in s.malz:
            me.materials.append(m)
        ob = bpy.data.objects.new(s.ad, me)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        me.set_sharp_from_angle(angle=math.radians(aci))
        boy = max(ob.dimensions)
        kisa = sorted(ob.dimensions)[1]
        for m in s.malz:
            for n in m.node_tree.nodes:
                if n.type == "TEX_NOISE" and not n.inputs["Vector"].links[0].from_node.inputs["Scale"].links and n.inputs["Scale"].default_value > 1.0:
                    n.inputs["Scale"].default_value = n.inputs["Scale"].default_value / max(boy * 0.35 + kisa * 0.65, 1e-3)
                elif n.name == "ao":
                    n.inputs["Distance"].default_value = kisa * 0.3
                elif n.name == "pah":
                    n.inputs["Radius"].default_value = max(kisa * 0.012, 0.0004)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(58), island_margin=0.006, area_weight=0.3, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        im = bpy.data.images.new(s.ad + "_boya", doku, doku)
        for m in s.malz:
            t = m.node_tree.nodes.new("ShaderNodeTexImage")
            t.image = im
            m.node_tree.nodes.active = t
        sc = bpy.context.scene
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.samples = ornek
        sc.cycles.use_denoising = False
        sc.view_settings.view_transform = "Standard"
        sc.render.threads_mode = "FIXED"
        sc.render.threads = 2
        bpy.ops.object.bake(type="EMIT", margin=6, use_clear=True)
        # Son malzemeler: boyalı doku ve (varsa) ışıyan parça
        def son(ad, isik, taban):
            m = bpy.data.materials.new(ad)
            m.use_nodes = True
            b = m.node_tree.nodes["Principled BSDF"]
            b.inputs["Roughness"].default_value = 0.9
            b.inputs["Metallic"].default_value = 0.0
            t = m.node_tree.nodes.new("ShaderNodeTexImage")
            t.image = im
            m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
            if isik:
                b.inputs["Emission Color"].default_value = _hex(taban)
                b.inputs["Emission Strength"].default_value = isik
            return m
        eski = [(m.get("isik", 0.0), m["taban"]) for m in s.malz]
        yeni = {}
        idx = [0] * len(me.polygons)
        me.polygons.foreach_get("material_index", idx)
        malz = []
        for i, (g, tb) in enumerate(eski):
            k = (g, tb if g else "")
            if k not in yeni:
                yeni[k] = len(malz)
                malz.append(son(s.ad + ("_isik%d" % len(malz) if g else ""), g, tb))
        me.materials.clear()
        for m in malz:
            me.materials.append(m)
        me.polygons.foreach_set("material_index", [yeni[(eski[i][0], eski[i][1] if eski[i][0] else "")] for i in idx])
        me.update()
        yol = os.path.join(cikti, "esya_%s.glb" % s.ad)
        bpy.ops.export_scene.gltf(filepath=yol, export_format="GLB", use_selection=True, export_image_format="JPEG",
                                  export_jpeg_quality=88, export_yup=True, export_apply=True, export_animations=False)
        me.calc_loop_triangles()
        print("ESYA38 %s üçgen=%d boy=%s bayt=%d" % (s.ad, len(me.loop_triangles), [round(q, 3) for q in ob.dimensions], os.path.getsize(yol)))


def T(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))


def R(eks, derece):
    return Matrix.Rotation(math.radians(derece), 4, eks)


def yuvarlak(w, h, r, n=5):
    """Köşesi yuvarlak dikdörtgen çevresi (x, z)"""
    p = []
    for cx, cz, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            p.append((cx + math.cos(a) * r, cz + math.sin(a) * r))
    return p


# ------------------------------------------------------------------ eşyalar
def kart_buro():
    """Düz kartvizit, 9 × 5,5 cm (katalogdaki esya_kartvizit bükük, üstüne yazı oturmuyor); mavi bant. Yazılar oyunda"""
    return _kart("kart_buro", [("#2a4a8a", -0.045, 0.045, 0.0175, 0.0275), ("#c9a13c", -0.045, 0.045, 0.0165, 0.0175)])


def kart_sigorta():
    return _kart("kart_sigorta", [("#b3262d", -0.045, -0.0385, -0.0275, 0.0275)])


def _kart(ad, baski):
    p = Parca(ad)
    k = p.m("karton", **dict(KAGIT, taban="#f8f4e9", koyu="#f1eadb", acik="#fdfbf4", leke=30, golge=0.2, kenar=0.15, baski=baski))
    r = 0.003
    def f(u, v):
        x, z = -0.045 + 0.09 * u, -0.0275 + 0.055 * v
        dx, dz = max(abs(x) - (0.045 - r), 0.0), max(abs(z) - (0.0275 - r), 0.0)
        d = math.hypot(dx, dz)
        if dx > 0 and dz > 0 and d > r:
            x = math.copysign(0.045 - r + dx * r / d, x)
            z = math.copysign(0.0275 - r + dz * r / d, z)
        return (x, -0.0012 * (1.0 - (x / 0.045) ** 2), z)
    p.yuzey(f, 30, 20, k, kal=0.0008)
    return p


def _sirik(p, z0, z1, r, mi, el=0.12, egri=0.004, tohum=3, n=10, adim=14):
    yol, rs = [], []
    for i in range(adim + 1):
        t = i / adim
        z = z0 + (z1 - z0) * t
        yol.append((egri * noise.noise(Vector((t * 3.1, tohum, 0))), egri * noise.noise(Vector((t * 3.1, tohum, 5))), z))
        rs.append(r * (1.0 + 0.07 * noise.noise(Vector((t * 6, tohum, 9)))))
    p.boru(yol, rs, mi, n=n, el=el, tohum=tohum)


def alay_haci():
    """Litani haçı: 2,4 m gürgen sırık, deri tutamak, yaldızlı kovan; uçları yoncalı, kabartma çerçeveli döküm haç, sarkan iki boncuk.
    Kök elde (z 0), sırık -0,4..2,0"""
    p = Parca("alay_haci")
    a, g, d, t = p.m("ahsap", **AHSAP), p.m("altin", **ALTIN), p.m("deri", taban="#5a3322", koyu="#3a2016", acik="#7c4c34", damar=(12, 12, 160)), p.m("tas", taban="#9a1f2c", koyu="#5c0f1a", acik="#d04a52", leke=5)
    _sirik(p, -0.4, 1.96, 0.02, a)
    p.torna([(0.0235, -0.12), (0.0245, -0.11), (0.0238, 0.0), (0.0245, 0.13), (0.0235, 0.14)], d, n=14, el=0.0012)
    for z in (-0.12, 0.14):
        p.halka(0.0238, 0.004, g, n=16, m=6, donusum=T(z=z))
    p.torna([(0.02, -0.42), (0.026, -0.41), (0.026, -0.36), (0.021, -0.35)], g, n=12)
    p.torna([(0.021, 1.86), (0.03, 1.875), (0.026, 1.9), (0.026, 1.96), (0.034, 1.975), (0.042, 2.0), (0.034, 2.025), (0.018, 2.04), (0.014, 2.05)], g, n=18)
    # Haç: kollar uca doğru genişler, uçta üç yuvarlak (yonca)
    def kol(boy, e0, e1, ac):
        cv = [(-e0, 0), (-e1, boy), (e1, boy), (e0, 0)]
        M = T(z=2.27) @ R("Y", ac)
        p.levha(cv, 0.022, g, pah=0.004, donusum=M)
        ic = [(-e0 * 0.5, 0.045), (-e1 * 0.62, boy - 0.014), (e1 * 0.62, boy - 0.014), (e0 * 0.5, 0.045)]
        p.levha(ic, 0.032, g, pah=0.004, donusum=M)
        for x, z in ((0, boy + 0.013), (-e1 * 0.95, boy + 0.002), (e1 * 0.95, boy + 0.002)):
            p.kure(0.0165, g, (1, 0.8, 1), n=12, donusum=M @ T(x, 0, z))
    kol(0.19, 0.016, 0.034, 0)
    kol(0.15, 0.016, 0.034, 90)
    kol(0.15, 0.016, 0.034, -90)
    kol(0.215, 0.016, 0.03, 180)
    for y in (-1, 1):
        p.torna([(0.0, -0.004), (0.036, -0.004), (0.04, 0.0), (0.036, 0.005), (0.026, 0.007), (0.024, 0.004), (0.0, 0.004)], g, n=20, donusum=T(y=y * 0.011, z=2.27) @ R("X", -90 * y), kapak=False)
        p.kure(0.02, t, (1, 1, 0.55), n=14, donusum=T(y=y * 0.015, z=2.27) @ R("X", -90 * y))
    p.halka(0.075, 0.0055, g, n=28, m=6, donusum=T(z=2.27) @ R("X", 90))
    for x in (-1, 1):
        p.boru([(x * 0.13, 0, 2.243), (x * 0.131, 0, 2.225), (x * 0.13, 0, 2.205)], 0.002, g, n=5)
        p.kure(0.0085, t, (1, 1, 1.5), n=10, donusum=T(x * 0.13, 0, 2.192))
    return p


def alay_feneri():
    """Alay feneri: 2,3 m sırık, ucunda sekiz yüzlü pirinç kafesli fener (cam ve alev oyunda ışıyan ağ olarak kalır)."""
    p = Parca("alay_feneri")
    a, g, k = p.m("ahsap", **AHSAP), p.m("pirinc", **PIRINC), p.m("demir", **DEMIR)
    _sirik(p, -0.4, 1.86, 0.019, a, tohum=8)
    p.torna([(0.02, -0.42), (0.025, -0.41), (0.025, -0.36), (0.02, -0.35)], k, n=12)
    c = 2.05
    p.torna([(0.02, c - 0.27), (0.028, c - 0.26), (0.024, c - 0.235), (0.03, c - 0.215), (0.07, c - 0.198), (0.128, c - 0.19), (0.134, c - 0.182), (0.134, c - 0.168), (0.122, c - 0.16), (0.1, c - 0.158)], g, n=16)
    # Tavan: kademeli kubbe, bacası, topuzu, küçük haç
    p.torna([(0.1, c + 0.165), (0.14, c + 0.17), (0.146, c + 0.18), (0.138, c + 0.195), (0.118, c + 0.21), (0.092, c + 0.245), (0.062, c + 0.285), (0.04, c + 0.3), (0.04, c + 0.325), (0.05, c + 0.332), (0.034, c + 0.36), (0.012, c + 0.38), (0.008, c + 0.392)], g, n=16)
    p.kure(0.014, g, n=12, donusum=T(z=c + 0.4))
    p.levha([(-0.004, 0), (-0.004, 0.022), (-0.014, 0.022), (-0.014, 0.03), (-0.004, 0.03), (-0.004, 0.042), (0.004, 0.042), (0.004, 0.03), (0.014, 0.03), (0.014, 0.022), (0.004, 0.022), (0.004, 0)], 0.007, g, pah=0.0012, donusum=T(z=c + 0.41))
    for i in range(8):
        aci = 360 / 8 * i
        M = R("Z", aci)
        p.boru([(0.119, 0, c - 0.165), (0.119, 0, c), (0.119, 0, c + 0.172)], 0.0062, k, n=6, donusum=M)
        p.kure(0.0095, g, n=8, donusum=M @ T(0.119, 0, c))
        p.boru([(0.112, -0.046, c + 0.13), (0.1195, 0, c + 0.165), (0.112, 0.046, c + 0.13)], 0.0035, k, n=5, donusum=M @ R("Z", 22.5))
    for z in (c - 0.07, c + 0.07):
        p.halka(0.119, 0.0032, k, n=24, m=5, donusum=T(z=z))
    return p


def buhurdan():
    """Buhurdan: üç zincirle asılı bronz kap (kök, elin kancası z 0; kabın ortası z -0,52), delikli kubbeli kapak, halka ayak."""
    p = Parca("buhurdan")
    b, i, z = p.m("bronz", **BRONZ), p.m("is", taban="#1c130a", koyu="#120b05", acik="#2c1d10"), p.m("zincir", **PIRINC)
    p.halka(0.014, 0.0028, z, n=16, m=6, donusum=T(z=-0.006) @ R("X", 90))
    p.torna([(0.004, -0.034), (0.02, -0.032), (0.026, -0.026), (0.018, -0.02), (0.005, -0.017)], b, n=16)
    p.torna([(0.03, -0.592), (0.034, -0.588), (0.03, -0.58), (0.02, -0.574), (0.03, -0.566), (0.056, -0.55), (0.072, -0.525), (0.073, -0.5), (0.066, -0.478), (0.07, -0.472), (0.07, -0.466), (0.062, -0.464), (0.05, -0.47)], b, n=20)
    p.halka(0.0745, 0.003, b, n=20, m=6, donusum=T(z=-0.513))
    p.torna([(0.064, -0.464), (0.066, -0.458), (0.058, -0.44), (0.044, -0.422), (0.026, -0.41), (0.015, -0.404), (0.012, -0.396), (0.017, -0.39), (0.012, -0.383), (0.004, -0.378)], b, n=20)
    p.levha([(-0.003, 0), (-0.003, 0.014), (-0.01, 0.014), (-0.01, 0.02), (-0.003, 0.02), (-0.003, 0.03), (0.003, 0.03), (0.003, 0.02), (0.01, 0.02), (0.01, 0.014), (0.003, 0.014), (0.003, 0)], 0.005, b, pah=0.001, donusum=T(z=-0.38))
    # Kapağın duman delikleri: isli küçük yıldız yuvaları
    for k in range(10):
        M = R("Z", 36 * k) @ T(0.053, 0, -0.432) @ R("Y", 48)
        p.kure(0.0055, i, (1.3, 1, 0.35), n=6, donusum=M)
    for k in range(12):
        M = R("Z", 30 * k) @ T(0.0735, 0, -0.513)
        p.kure(0.0042, b, n=6, donusum=M)
    # Zincirler: halkalar bir öncekine dik
    for k in range(3):
        a = TAU * k / 3
        A, B = Vector((math.cos(a) * 0.022, math.sin(a) * 0.022, -0.03)), Vector((math.cos(a) * 0.072, math.sin(a) * 0.072, -0.468))
        d = (B - A)
        n = 17
        q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        for i_ in range(n):
            M = Matrix.Translation(A + d * ((i_ + 0.5) / n)) @ q @ R("Z", 90 * (i_ % 2)) @ R("X", 90)
            p.halka(0.0088, 0.0017, z, n=7, m=3, donusum=M @ Matrix.Diagonal((0.72, 1.0, 1.0, 1)), oval=2.0)
        p.halka(0.008, 0.0025, b, n=10, m=5, donusum=Matrix.Translation(B + Vector((0, 0, 0.0))) @ R("X", 90))
    return p


def degnek():
    """Yontulmuş budaklı değnek (1,5 m; Sokrates): elde aşınmış, budaklı, hafif eğri, ucu demirli. Kök ortada"""
    p = Parca("degnek")
    a, d = p.m("ahsap", **dict(AHSAP, damar=(70, 70, 4))), p.m("demir", **DEMIR)
    yol, rs = [], []
    for i in range(31):
        t = i / 30
        z = -0.75 + 1.5 * t
        yol.append((0.012 * noise.noise(Vector((t * 4, 2.2, 0))), 0.012 * noise.noise(Vector((t * 4, 7.7, 0))), z))
        bud = sum(0.32 * math.exp(-((t - c) / 0.012) ** 2) for c in (0.18, 0.37, 0.55, 0.71, 0.86))
        rs.append(0.0165 * (0.86 + 0.25 * t) * (1 + bud))
    rs[-1], rs[-2] = 0.015, 0.024
    p.boru(yol, rs, a, n=22, el=0.22, tohum=4)
    p.torna([(0.005, -0.775), (0.011, -0.765), (0.0165, -0.72), (0.0165, -0.7), (0.0145, -0.695)], d, n=14)
    return p


def hoca_degnegi():
    """Hocanın değneği: ince kiraz dalı (1 m), tutamağında sicim sargı. Kök z 0,32'nin altında: -0,18..0,82"""
    p = Parca("hoca_degnegi")
    a, s = p.m("ahsap", taban="#8a5a34", koyu="#5a3820", acik="#b47c4c", damar=(140, 140, 7), kenar_renk="#d8a874"), p.m("sicim", taban="#c2a878", koyu="#8f7748", acik="#e0cba0", damar=(20, 20, 420))
    yol, rs = [], []
    for i in range(25):
        t = i / 24
        yol.append((0.005 * noise.noise(Vector((t * 4, 1.1, 0))), 0.005 * noise.noise(Vector((t * 4, 4.4, 0))), -0.18 + t))
        rs.append((0.0118 - 0.0052 * t) * (1 + sum(0.22 * math.exp(-((t - c) / 0.01) ** 2) for c in (0.33, 0.5, 0.68, 0.84))))
    p.boru(yol, rs, a, n=12, el=0.12, tohum=6)
    for k in range(26):
        p.halka(0.0117, 0.0019, s, n=12, m=5, donusum=T(z=-0.055 + k * 0.0036))
    p.torna([(0.004, -0.196), (0.0125, -0.19), (0.0145, -0.18), (0.012, -0.168)], a, n=12)
    return p


def tuy_kalem():
    """Kaz tüyü kalem (28 cm): kavisli saplı, iki yanda çentikli tüy yelesi, uçta mürekkepli yontma. Uç -Z(Blender), tüy yukarıda"""
    p = Parca("tuy_kalem")
    s, t, m = p.m("sap", taban="#e8d9b0", koyu="#c4ad78", acik="#f7eed2"), p.m("tuy", taban="#f3efe4", koyu="#cfc8b8", acik="#fffdf6", damar=(30, 30, 260), leke=8, golge=0.4), p.m("murekkep", taban="#1c1e2c", koyu="#101119", acik="#34384c")
    eg = lambda z: 0.05 * max(z + 0.02, 0.0) ** 1.4 * 4.5
    yol = [(eg(z), 0, z) for z in [-0.14 + 0.28 * i / 24 for i in range(25)]]
    p.boru(yol, [0.0026 * (1 - 0.72 * i / 24) + 0.0002 for i in range(25)], s, n=8)
    p.boru([(eg(-0.14), 0, -0.139), (eg(-0.14), 0, -0.152), (eg(-0.14) + 0.0008, 0, -0.163)], [0.0025, 0.0017, 0.0004], m, n=8)
    for yan in (-1, 1):
        def f(u, v, yan=yan):
            z = -0.055 + 0.2 * u
            g = (0.021 if yan > 0 else 0.014) * (math.sin(math.pi * min(u * 1.12 + 0.05, 1.0)) ** 0.55)
            kes = 1.0 - 0.34 * max(0.0, noise.noise(Vector((u * 13.0, yan * 5.0, 0)))) * (v ** 2)
            if abs((u * 17 + yan) % 1.0 - 0.5) < 0.06:
                kes *= 0.72
            y = yan * (g * v * kes + 0.0006)
            return (eg(z) - 0.35 * v * g - 0.006 * v * v, y, min(z + 0.62 * g * v, 0.148))
        p.yuzey(f, 46, 7, t, kal=0.0007)
    # Bebeğin eski kurgusunda tüyün geniş yüzü x'te
    return p


def kamis_kalem():
    """Hattat kamış kalemi (20 cm): boğumlu kamış, yontma ağız, mürekkepli uç aşağıda. Kök ortada"""
    p = Parca("kamis_kalem")
    k, m = p.m("kamis", taban="#a8743a", koyu="#6e4620", acik="#cf9c58", damar=(220, 220, 14), kenar_renk="#ecc88a"), p.m("murekkep", taban="#17171d", koyu="#0e0e12", acik="#33333e")
    zz = [-0.075, -0.05, -0.02, -0.012, -0.004, 0.03, 0.062, 0.07, 0.078, 0.1]
    rr = [0.0046, 0.0050, 0.0050, 0.0058, 0.0050, 0.0050, 0.0050, 0.0058, 0.0050, 0.0049]
    # Boğumlar arasında sık halka (yontma izi, hafif eğrilik): kalem oyuncunun gözüne 40 cm'de
    zk = [zz[0] + (zz[-1] - zz[0]) * j / 40 for j in range(41)]
    p.torna([(max(np.interp(z, zz, rr), 0.005 + 0.0009 * max(math.exp(-((z + 0.012) / 0.003) ** 2), math.exp(-((z - 0.07) / 0.003) ** 2))), z) for z in zk], k, n=20, el=0.0004)
    def agiz(u, v):
        a = TAU * v
        z = -0.075 - 0.026 * u
        r = 0.0046 * (1 - 0.15 * u)
        y = math.sin(a) * r
        return (math.cos(a) * r * (1 - 0.35 * u), max(y, -0.0046 + 0.0078 * u) if y < 0 else y, z)
    p.yuzey(agiz, 6, 16, k)
    p.levha([(-0.0024, 0), (0.0024, 0.0006), (0.0021, 0.007), (-0.0021, 0.007)], 0.0016, m, pah=0.0003, donusum=T(y=0.0036, z=-0.1032))
    p.torna([(0.0, 0.0985), (0.0036, 0.0988), (0.0048, 0.1)], m, n=24, kapak=False)
    return p


def dolma_kalem():
    """1970'lerin siyah dolma kalemi (14 cm): altın klips, bilezik ve uç. Ekseni Z (glTF Y), uç aşağıda"""
    p = Parca("dolma_kalem")
    s, a = p.m("bakalit", taban="#1d1d23", koyu="#101014", acik="#3a3a46", kenar_renk="#7c7c8c", leke=6), p.m("altin", **ALTIN)
    p.torna([(0.0, -0.056), (0.0045, -0.0555), (0.0058, -0.046), (0.0068, -0.02), (0.0072, 0.012), (0.0076, 0.0135)], s, n=29)
    p.torna([(0.0078, 0.0135), (0.0084, 0.0145), (0.0084, 0.018), (0.0078, 0.019)], a, n=29)
    p.torna([(0.0078, 0.019), (0.0081, 0.045), (0.0074, 0.066), (0.005, 0.0725), (0.0, 0.074)], s, n=29)
    p.levha([(-0.0019, -0.036), (-0.0024, -0.004), (-0.0015, 0.0), (0.0015, 0.0), (0.0024, -0.004), (0.0019, -0.036)], 0.0012, a, pah=0.0003, donusum=T(y=-0.0094, z=0.067))
    p.kure(0.0022, a, n=16, donusum=T(y=-0.0092, z=0.032))
    p.boru([(0, -0.0092, 0.066), (0, -0.007, 0.069), (0, -0.003, 0.0712)], 0.0011, a, n=10)
    p.levha([(0, -0.0205), (-0.0034, -0.008), (-0.003, 0), (0.003, 0), (0.0034, -0.008)], 0.0014, a, pah=0.0003, donusum=T(z=-0.0545))
    p.torna([(0.0, -0.062), (0.0038, -0.0615), (0.0045, -0.0555)], s, n=22, kapak=False)
    return p


def radyum_sisesi():
    """Radyum şişesi (Curie): kalın cam tüp, mantar tıpa, tel bağ, içinde yeşil ışıyan tuz. Kök z -0,25 değil; ortada (9 cm)"""
    p = Parca("radyum_sisesi")
    c, i, m, t = p.m("cam", taban="#a9d8bd", koyu="#7fb59c", acik="#e4fbee", kenar_renk="#ffffff", kenar=0.8, leke=5), p.m("isik", taban="#6cf58e", isik=1.0), p.m("mantar", taban="#a87c4c", koyu="#6f4c2a", acik="#cda06a", leke=26), p.m("tel", **PIRINC)
    p.torna([(0.0, -0.045), (0.022, -0.045), (0.0255, -0.042), (0.0262, -0.036), (0.0258, -0.0345)], c, n=28)
    p.torna([(0.0255, -0.0345), (0.0258, 0.012), (0.0252, 0.0135)], i, n=28, kapak=False)
    p.torna([(0.0258, 0.013), (0.0262, 0.0145), (0.0256, 0.028), (0.02, 0.037), (0.0148, 0.042), (0.0145, 0.05), (0.0175, 0.052), (0.0178, 0.0555), (0.0142, 0.0572), (0.0125, 0.056)], c, n=28)
    p.torna([(0.0128, 0.052), (0.0132, 0.058), (0.0142, 0.069), (0.0128, 0.0715), (0.0, 0.072)], m, n=20, el=0.0009)
    p.halka(0.0155, 0.0011, t, n=22, m=5, donusum=T(z=0.0465))
    p.halka(0.0155, 0.0011, t, n=22, m=5, donusum=T(z=0.0442))
    p.levha(yuvarlak(0.026, 0.02, 0.002), 0.0008, p.m("etiket", **KAGIT), donusum=T(y=-0.0262, z=-0.012))
    return p


def galileo_durbunu():
    """Galileo dürbünü: kırmızı-kahve deri kaplı ahşap boru, altın yaldız çizgiler, iki pirinç bilezik, geniş mercek ucu +Z'de"""
    p = Parca("galileo_durbunu")
    d, a, c = p.m("deri", taban="#7a3a22", koyu="#4c2014", acik="#a65c38", leke=20, cizgi=("#d8a94a", "Z", 24.0, 0.05)), p.m("pirinc", **PIRINC), p.m("mercek", taban="#7fa6b8", koyu="#4c6f84", acik="#cfe8f0", leke=3, kenar=0.0)
    p.torna([(0.0, -0.17), (0.019, -0.17), (0.0225, -0.168), (0.0225, -0.158), (0.0195, -0.154)], a, n=22)
    p.torna([(0.02, -0.155), (0.0205, -0.05), (0.0215, -0.045)], d, n=22, kapak=False)
    p.torna([(0.0215, -0.047), (0.026, -0.045), (0.0268, -0.04), (0.026, -0.034), (0.0238, -0.032)], a, n=22, kapak=False)
    p.torna([(0.0238, -0.034), (0.0252, 0.05), (0.027, 0.135)], d, n=22, kapak=False)
    p.torna([(0.027, 0.133), (0.031, 0.135), (0.032, 0.142), (0.03, 0.148), (0.0325, 0.16), (0.034, 0.168), (0.0325, 0.172), (0.027, 0.172), (0.026, 0.166)], a, n=22, kapak=False)
    p.kure(0.027, c, (1, 1, 0.16), n=20, donusum=T(z=0.1655))
    for z in (-0.12, 0.02, 0.09):
        p.halka(0.0208 + (z + 0.12) * 0.027, 0.0012, a, n=22, m=5, donusum=T(z=z))
    return p


def tesla_lambasi():
    """Tesla'nın kablosuz lambası: iri armut cam (çap 13 cm, ucu çekme memeli), içinde soğuk beyaz ışık ve ışıyan bobin teli, pirinç vidalı
    uzun duy, porselen bilezik. Cam +Z'de; kök duyda"""
    p = Parca("tesla_lambasi")
    i, c, a, s_, t = p.m("isik", taban="#c9d8ff", isik=0.66), p.m("cam", taban="#dfe6ff", koyu="#9fb0e6", acik="#f8faff", kenar=0.3), p.m("pirinc", **PIRINC), p.m("porselen", taban="#f1ece0", koyu="#cfc6b2", acik="#fffdf6", leke=12), p.m("tel", taban="#ffffff", isik=1.5)
    # duy (elde): vidalı pirinç gömlek, dip pulu
    vida = [(0.0, -0.062), (0.008, -0.061), (0.0105, -0.056), (0.0165, -0.05)]
    for k in range(9):
        z = -0.046 + k * 0.0078
        vida += [(0.0182, z), (0.0196, z + 0.0026), (0.0178, z + 0.0056)]
    vida += [(0.0186, 0.026), (0.0186, 0.03)]
    p.torna(vida, a, n=26, kapak=False)
    p.torna([(0.018, 0.028), (0.0255, 0.03), (0.0268, 0.035), (0.0255, 0.041), (0.021, 0.0445), (0.017, 0.045)], s_, n=28, kapak=False)
    pr = [(0.0185, 0.043), (0.0195, 0.052), (0.026, 0.066), (0.04, 0.084), (0.054, 0.104), (0.0625, 0.126), (0.0645, 0.146), (0.0605, 0.167), (0.049, 0.187), (0.031, 0.202), (0.012, 0.2085), (0.0055, 0.21)]
    p.torna(pr, i, n=30, kapak=False)
    p.torna([(0.0058, 0.2095), (0.0036, 0.215), (0.0022, 0.221), (0.0, 0.2225)], c, n=14, kapak=False)
    p.torna([(0.0192, 0.0425), (0.0206, 0.046), (0.0204, 0.052), (0.0198, 0.0535)], c, n=26, kapak=False)
    # camın yüzünde okunan bobin teli: üç kıvrım (ışık doygun, tel ondan parlak)
    for q in range(3):
        a0 = TAU * q / 3 + 0.5
        yol = []
        for w in range(19):
            u = w / 18
            z = 0.082 + 0.1 * u
            r = float(np.interp(z, [b for _, b in pr], [r_ for r_, _ in pr])) + 0.0004
            f = a0 + 0.36 * math.sin(u * math.pi * 5)
            yol.append((r * math.cos(f), r * math.sin(f), z))
        p.boru(yol, 0.0013, t, n=5)
    return p


def ampul():
    """Edison ampulü: armut cam, ucunda çekme memesi, içinde ışıyan sıcak cam, pirinç vidalı duy. Cam aşağıda (elde duy)"""
    p = Parca("ampul")
    i, c, a, s = p.m("isik", taban="#ffbe48", isik=0.62), p.m("cam", taban="#ffe9b0", koyu="#e8bf6c", acik="#fffbe6", kenar=0.3), p.m("pirinc", **PIRINC), p.m("yalitkan", taban="#1f1c1a", koyu="#121010", acik="#3c3632")
    pr = [(0.0125, 0.03), (0.0145, 0.018), (0.0215, 0.004), (0.033, -0.012), (0.0415, -0.031), (0.0435, -0.05), (0.0385, -0.07), (0.026, -0.086), (0.012, -0.0945), (0.005, -0.0965)]
    p.torna([(r, z) for r, z in reversed(pr)], i, n=29, kapak=False)
    p.torna([(0.0, -0.1085), (0.0022, -0.107), (0.0034, -0.102), (0.0058, -0.0966)], c, n=14, kapak=False)
    p.torna([(0.0148, 0.0185), (0.0156, 0.021), (0.0142, 0.03), (0.0138, 0.032)], c, n=24, kapak=False)
    vida = [(0.0142, 0.03)]
    for k in range(5):
        z = 0.033 + k * 0.0058
        vida += [(0.0158, z), (0.0168, z + 0.0018), (0.0152, z + 0.0042)]
    vida += [(0.0145, 0.063), (0.0118, 0.0665)]
    p.torna(vida, a, n=24, kapak=False)
    p.torna([(0.0118, 0.066), (0.0092, 0.0705), (0.006, 0.072)], s, n=19, kapak=False)
    p.torna([(0.0062, 0.0715), (0.0055, 0.0745), (0.0, 0.0758)], a, n=14, kapak=False)
    return p


def elma():
    """Newton'un elması: dipte ve sapta çukur, beş hafif dilim, kırmızı üstüne sarı benek, kahve sap, bir yaprak"""
    p = Parca("elma")
    k, s, y = p.m("kabuk", taban="#c3271f", koyu="#8c1218", acik="#e2622e", damar=(26, 26, 5), leke=4, golge=0.6, kenar=0.0), p.m("sap", taban="#5a3a20", koyu="#38220f", acik="#86603a"), p.m("yaprak", taban="#5a8a34", koyu="#36601f", acik="#8cb858", leke=6)
    o = p._once()
    n, h = 30, 20
    hal = []
    for i in range(h + 1):
        t = math.pi * i / h
        r = 0.0455 * math.sin(t) ** 0.86
        z = 0.043 * math.cos(t)
        cukur = 0.017 * math.exp(-(r / 0.0135) ** 2)
        z += -cukur if t < math.pi / 2 else cukur * 0.62
        hal.append([(r, z, k_) for k_ in range(n)])
    vv = []
    for i, hl in enumerate(hal):
        row = []
        for r, z, k_ in hl:
            a = TAU * k_ / n
            dil = 1.0 + 0.028 * math.cos(5 * a) * (0.35 + 0.65 * (1 - i / h) if i < h / 2 else 1.0)
            alt = 1.0 - 0.1 * max(0.0, (i / h - 0.5)) * 2
            row.append(p.bm.verts.new((r * dil * alt * math.cos(a), r * dil * alt * math.sin(a), z)))
        vv.append(row)
    for i in range(h):
        for k_ in range(n):
            try:
                p.bm.faces.new((vv[i][k_], vv[i + 1][k_], vv[i + 1][(k_ + 1) % n], vv[i][(k_ + 1) % n]))
            except ValueError:
                pass
    p._bit(o, k)
    bmesh.ops.remove_doubles(p.bm, verts=list(p.bm.verts), dist=1e-5)
    p.boru([(0, 0, 0.024), (0.001, 0, 0.036), (0.004, 0.001, 0.05), (0.009, 0.002, 0.06)], [0.0016, 0.0014, 0.0015, 0.0023], s, n=8)
    def yap(u, v):
        x = 0.004 + 0.036 * u
        g = 0.0125 * math.sin(math.pi * min(1.0, u ** 0.8)) ** 0.9
        yy = (v - 0.5) * 2 * g
        return (x, yy, 0.046 + 0.018 * u - 0.03 * u * u + abs(yy) * 0.35)
    p.yuzey(yap, 12, 6, y, kal=0.0008)
    return p


def fotograf():
    """Anında baskı (Z-0 makinesi): beyaz kalın çerçeve, altı geniş, ortası koyu film, hafif kavis. Yatık: ön yüz +Y(glTF)"""
    p = Parca("fotograf")
    k, f = p.m("karton", **dict(KAGIT, taban="#f3efe6", koyu="#e2dccd", acik="#fbf9f3", leke=30, golge=0.25)), p.m("film", taban="#3b352f", koyu="#25211d", acik="#5c5146", leke=5, golge=0.3, kenar=0.0)
    kv = lambda x, y: 0.0014 * (y / 0.053) ** 2
    def g(w, h, cy, kay):
        return lambda u, v: ((u - 0.5) * w, cy + (v - 0.5) * h, kv(0, cy + (v - 0.5) * h) + kay)
    p.yuzey(g(0.088, 0.106, 0.0, 0.0), 22, 26, k, kal=0.0012)
    p.yuzey(g(0.076, 0.076, 0.008, 0.0014), 18, 18, f)
    for x0, x1, y0, y1 in ((-0.0385, 0.0385, 0.046, 0.0472), (-0.0385, 0.0385, -0.0312, -0.03), (-0.0385, -0.0375, -0.03, 0.046), (0.0375, 0.0385, -0.03, 0.046)):
        p.yuzey(lambda u, v, a=(x0, x1, y0, y1): (a[0] + (a[1] - a[0]) * u, a[2] + (a[3] - a[2]) * v, kv(0, a[2] + (a[3] - a[2]) * v) + 0.0017), 10, 10, k)
    return p


def tahta_kasik():
    """Aşçının uzun tahta kaşığı (38 cm): tek parça şimşir, oval oyuk kâse aşağıda, sapı boğumlu. Kök sapın ortası"""
    p = Parca("tahta_kasik")
    a = p.m("simsir", taban="#b88650", koyu="#85592e", acik="#dcb27a", damar=(90, 90, 9), kenar_renk="#f0d2a0")
    ic = p.m("oyuk", taban="#a06c3a", koyu="#6e451f", acik="#c4945a", damar=(90, 90, 12))
    p.boru([(0, 0, z) for z in (-0.29, -0.24, -0.16, -0.06, 0.02, 0.028, 0.036, 0.05)], [0.0125, 0.0095, 0.0085, 0.0095, 0.0108, 0.0135, 0.0125, 0.007], a, n=14, el=0.05)
    def dis(u, v):
        t = math.pi * u
        f = TAU * v
        return (0.042 * math.sin(t) * math.cos(f), -0.024 * max(math.sin(f), -0.12) * math.sin(t), -0.336 + 0.058 * math.cos(t))
    p.yuzey(lambda u, v: (dis(u, v)[0], -dis(u, v)[1], dis(u, v)[2]), 18, 28, a)
    def oy(u, v):
        t = math.pi * u
        f = math.pi * v
        return (0.036 * math.sin(t) * math.cos(f), 0.0032 + 0.0145 * math.sin(f) * math.sin(t), -0.336 + 0.051 * math.cos(t))
    p.yuzey(oy, 16, 16, ic)
    return p


def kurek_tahta():
    """Karıştırma küreği (kazan, boyahane; 75 cm): tek parça kayın, yassı pala yukarıda. Kök elde (z 0), sap -0,06.., pala ucu 0,85"""
    p = Parca("karistirma_kuregi")
    a = p.m("kayin", **dict(ACIK_AHSAP, damar=(60, 60, 5)))
    p.boru([(0, 0, z) for z in (-0.06, -0.05, 0.1, 0.3, 0.5, 0.62, 0.7)], [0.0105, 0.0142, 0.0132, 0.013, 0.0132, 0.0145, 0.012], a, n=14, el=0.08)
    cv = [(-0.014, 0.0), (-0.034, 0.04), (-0.046, 0.1), (-0.047, 0.17), (-0.04, 0.205), (-0.02, 0.22), (0.0, 0.223), (0.02, 0.22), (0.04, 0.205), (0.047, 0.17), (0.046, 0.1), (0.034, 0.04), (0.014, 0.0)]
    p.levha(cv, 0.013, a, pah=0.005, seg=4, donusum=T(z=0.625))
    p.levha([(x * 0.16, z) for x, z in cv], 0.02, a, pah=0.005, seg=3, donusum=T(z=0.62))
    return p


def et_sinisi():
    """Yahni sinisi: geniş dövme bakır tabak, ortada sos içinde et parçaları, kenarda maydanoz (10Z: Sultan'a uzatılan tabak)"""
    p = Parca("yahni_tabagi")
    s, y, noh, m = p.m("sir", taban="#e6dfcf", koyu="#c6b99c", acik="#f8f4ea", leke=6, kenar_renk="#ffffff"), p.m("yahni", taban="#a4542a", koyu="#6c2c14", acik="#d08444", leke=16, golge=0.4), p.m("nohut", taban="#dfae5c", koyu="#b07c34", acik="#f4d190", leke=8), p.m("yesil", taban="#4c7c2c", koyu="#2e541a", acik="#7cac4c")
    p.torna([(0.0, -0.01), (0.07, -0.01), (0.075, -0.007), (0.082, 0.0), (0.12, 0.011), (0.13, 0.013), (0.131, 0.0165), (0.12, 0.0155), (0.084, 0.006), (0.07, 0.002), (0.0, 0.001)], s, n=36, kapak=False)
    p.halka(0.112, 0.0016, p.m("mavi", taban="#3a66a0", koyu="#28497a", acik="#5c8cc4"), n=36, m=5, donusum=T(z=0.0128))
    def sos(u, v):
        r, a = 0.084 * u, TAU * v
        return (r * math.cos(a), r * math.sin(a), 0.007 + 0.013 * (1 - u ** 2.4) + 0.002 * noise.noise(Vector((r * math.cos(a) * 60, r * math.sin(a) * 60, 0))) * (1 - u))
    p.yuzey(sos, 10, 32, y)
    rn = random.Random(5)
    for k in range(34):
        r, a = 0.074 * math.sqrt(rn.random()), rn.random() * TAU
        h = 0.0085 + 0.013 * (1 - (r / 0.084) ** 2.4)
        p.kure(0.0062 + rn.random() * 0.0012, noh, (1, 1, 0.9), n=8, donusum=T(r * math.cos(a), r * math.sin(a), h + 0.002), el=0.1)
    for k in range(7):
        r, a = 0.05 * math.sqrt(rn.random()), rn.random() * TAU
        p.kutu((0.024 + rn.random() * 0.01, 0.017, 0.014), y, pah=0.004, seg=2, el=0.003, bol=1, donusum=T(r * math.cos(a), r * math.sin(a), 0.0225) @ R("Z", rn.random() * 180) @ R("X", rn.random() * 20))
    for k in range(9):
        r, a = 0.06 * math.sqrt(rn.random()), rn.random() * TAU
        p.levha([(-0.004, 0), (-0.0055, 0.004), (0, 0.009), (0.0055, 0.004), (0.004, 0)], 0.001, m, donusum=T(r * math.cos(a), r * math.sin(a), 0.03 - r * 0.12) @ R("Z", rn.random() * 360) @ R("X", 70))
    return p


def _dosya(ad, renk):
    """Büro dosyası: karton kapaklar arasında sayfa bloğu, sırtta etiket ve halka, ipli. Kalınlık X, boy Z, en Y"""
    p = Parca(ad)
    k, s, e, d = p.m("kapak", taban=renk[0], koyu=renk[1], acik=renk[2], leke=5, damar=(90, 90, 260), kenar_renk="#f0e2c4", kenar=0.6), p.m("sayfa", **dict(KAGIT, damar=(420, 6, 6))), p.m("etiket", **KAGIT), p.m("demir", **PIRINC)
    for x in (-1, 1):
        p.kutu((0.004, 0.3, 0.222), k, pah=0.0016, seg=2, bol=3, el=0.0016, donusum=T(x=x * 0.0225))
    p.kutu((0.047, 0.005, 0.222), k, pah=0.002, seg=2, bol=2, el=0.001, donusum=T(y=0.149))
    p.kutu((0.038, 0.286, 0.208), s, pah=0.002, seg=1, bol=3, el=0.0022, donusum=T(y=-0.002, z=-0.002))
    p.levha(yuvarlak(0.034, 0.07, 0.003), 0.0012, e, donusum=T(y=0.1522, z=0.04))
    p.halka(0.0095, 0.0022, d, n=18, m=6, donusum=T(y=0.152, z=-0.06) @ R("X", 90))
    p.levha([(-0.0045, 0.0), (-0.0045, 0.03), (0.0045, 0.03), (0.0045, 0.0)], 0.0035, k, pah=0.001, donusum=T(x=-0.012, y=-0.147, z=0.108))
    return p


def dosya():
    return _dosya("dosya", ("#dcd5c4", "#cdc4b0", "#ebe5d6"))


def beyaz_bayrak():
    """Ateşkes bayrağı: kaba yontulmuş değnek, iki sicimle bağlı dalgalı beyaz bez (uçları saçaklı). Kök sapın elinde"""
    p = Parca("beyaz_bayrak")
    a, b, s = p.m("ahsap", **AHSAP), p.m("bez", taban="#ece7da", koyu="#c9c1ae", acik="#fbf8f0", damar=(8, 8, 90), leke=6, golge=0.5), p.m("sicim", taban="#b59a68", koyu="#806a40", acik="#d8c090")
    _sirik(p, -0.15, 0.75, 0.0125, a, tohum=12, egri=0.008)
    def f(u, v):
        x = 0.012 + 0.32 * u
        z = 0.505 + 0.225 * v - 0.03 * u * u + 0.006 * math.sin(9 * v + 3 * u)
        y = 0.026 * u * math.sin(5.2 * u * 2 + 1.3 * v) + 0.008 * math.sin(11 * u + 5 * v) * u
        if u > 0.95:
            z += 0.004 * math.sin(v * 60)
        return (x, y, z)
    p.yuzey(f, 34, 20, b, kal=0.0016)
    for z in (0.53, 0.705):
        for k in range(3):
            p.halka(0.0142, 0.0022, s, n=14, m=5, donusum=T(z=z + k * 0.0042))
        p.boru([(0.014, 0, z), (0.02, -0.008, z - 0.012), (0.021, -0.01, z - 0.034)], 0.0015, s, n=5)
    return p


def kumanda_dron():
    """Drone kumandası (43O): mat siyah gövde, iki tutamak, ekran, iki kol, katlanır anten. En X, boy -Z(ön), ekran +Y (glTF)"""
    p = Parca("dron_kumandasi")
    g, e, k, m, i = p.m("govde", taban="#35383f", koyu="#22242a", acik="#5a5f69", kenar_renk="#9aa1ad", leke=6), p.m("ekran", taban="#1b2f44", koyu="#101c2c", acik="#3d6488", leke=3, kenar=0.0), p.m("kol", taban="#1e1f24", koyu="#121317", acik="#44474f", kenar_renk="#8a909c"), p.m("metal", **dict(DEMIR, taban="#7c828c")), p.m("isik", taban="#58e08a", isik=1.2)
    p.kutu((0.176, 0.094, 0.024), g, pah=0.009, seg=4, bol=2)
    for x in (-1, 1):
        p.boru([(x * 0.074, 0.03, 0.0), (x * 0.083, -0.01, -0.004), (x * 0.087, -0.05, -0.012), (x * 0.086, -0.068, -0.018)], [0.012, 0.0165, 0.0165, 0.013], g, n=14)
        p.torna([(0.0135, 0.0), (0.0135, 0.003), (0.0105, 0.0045), (0.009, 0.0035)], k, n=20, donusum=T(x * 0.062, 0.004, 0.0115))
        p.torna([(0.0035, 0.0), (0.0032, 0.013), (0.0075, 0.0148), (0.008, 0.0178), (0.0055, 0.0186), (0.0, 0.0178)], k, n=14, kapak=False, donusum=T(x * 0.062, 0.004, 0.013) @ R("X", 6))
        p.kutu((0.026, 0.01, 0.009), k, pah=0.003, seg=2, donusum=T(x * 0.066, 0.047, 0.004))
    p.kutu((0.082, 0.062, 0.004), k, pah=0.0018, seg=2, donusum=T(y=0.006, z=0.0125))
    p.kutu((0.074, 0.053, 0.002), e, pah=0.0008, seg=1, donusum=T(y=0.006, z=0.0146))
    p.kure(0.0024, i, n=8, donusum=T(-0.012, -0.036, 0.0125))
    for j in range(3):
        p.torna([(0.004, 0), (0.004, 0.002), (0.0, 0.0026)], m, n=12, donusum=T(0.004 + j * 0.013, -0.036, 0.0118), kapak=False)
    p.boru([(-0.07, 0.044, 0.004), (-0.073, 0.06, 0.03), (-0.078, 0.082, 0.085), (-0.079, 0.086, 0.098)], [0.0042, 0.0034, 0.003, 0.0042], m, n=10)
    return p


def silah_cifte():
    """Hikmet'in babasının çiftesi: yan yana iki namlu, ceviz dipçik, horozlar, tetik köprüsü. Namlu +Z (Blender), 1,1 m"""
    p = Parca("cifte")
    a, d, b = p.m("ceviz", taban="#6a3f22", koyu="#3c2110", acik="#9a6438", damar=(60, 60, 6), kenar_renk="#c88f5a"), p.m("celik", taban="#3e434c", koyu="#24272d", acik="#6c7480", kenar_renk="#b4bcc8", kenar=0.7), p.m("pirinc", **PIRINC)
    for x in (-1, 1):
        p.torna([(0.0, 0.0), (0.0145, 0.0), (0.0145, 0.05), (0.0118, 0.25), (0.0105, 0.66), (0.0112, 0.67), (0.0112, 0.68), (0.0078, 0.68), (0.0075, 0.655)], d, n=16, donusum=T(x * 0.0125, 0, 0.0), kapak=False)
        p.boru([(x * 0.0125, -0.013, -0.02), (x * 0.0125, -0.031, -0.012), (x * 0.0125, -0.036, 0.004), (x * 0.0125, -0.026, 0.012)], [0.0052, 0.0045, 0.0036, 0.0046], d, n=8)
        p.boru([(x * 0.006, 0.02, -0.03), (x * 0.006, 0.032, -0.026), (x * 0.006, 0.038, -0.03)], 0.0022, d, n=6)
    p.levha([(-0.003, 0.0), (-0.0025, 0.67), (0.0025, 0.67), (0.003, 0.0)], 0.005, d, pah=0.001, donusum=T(y=-0.0095))
    p.kure(0.0032, b, n=8, donusum=T(0, -0.0135, 0.665))
    p.kutu((0.05, 0.042, 0.085), d, pah=0.009, seg=3, donusum=T(y=0.002, z=-0.03))
    p.boru([(0, 0.021, -0.062), (0, 0.045, -0.055), (0, 0.05, -0.03), (0, 0.04, -0.006), (0, 0.022, 0.0)], 0.0028, b, n=8)
    p.boru([(0, 0.02, 0.02), (0, 0.021, 0.1), (0, 0.018, 0.2), (0, 0.013, 0.26)], [0.0205, 0.021, 0.0185, 0.01], a, n=14, basik=0.62)
    def dip(u, v):
        t, f = u, TAU * v
        z = -0.06 - 0.36 * t
        y0 = 0.006 + 0.052 * t ** 1.3
        ry = 0.019 + 0.041 * max(t - 0.25, 0) ** 0.9 * 1.25
        rx = 0.0165 + 0.004 * t
        return (rx * math.cos(f), y0 + ry * math.sin(f), z)
    p.yuzey(dip, 20, 18, a)
    p.kutu((0.041, 0.122, 0.012), p.m("lastik", taban="#33221a", koyu="#1e130e", acik="#5a4034"), pah=0.005, seg=2, donusum=T(y=0.06, z=-0.424))
    return p


def _kagit(ad, w, h, baski, renk, kat=1, kvr=0.004, zimba=None, kose=0.0, seg=(22, 28)):
    """Dik kâğıt, ön yüz glTF +Z: hafif kavis, köşe kıvrığı, istenirse alttaki yapraklar birkaç mm kayık; baskı dokuda"""
    p = Parca(ad)
    k = p.m("kagit", **dict(renk, baski=baski, leke=26, golge=0.22, kenar=0.2))
    for j in range(kat):
        rn = random.Random(j * 7 + 1)
        dx, dz = (0.0, 0.0) if j == 0 else (rn.uniform(-0.0022, 0.0022), rn.uniform(-0.003, 0.0005))
        mi = k if j == 0 else p.m("alt", **dict(renk, leke=26, golge=0.3, kenar=0.2))
        def f(u, v, j=j, dx=dx, dz=dz):
            x, z = (u - 0.5) * w, (v - 0.5) * h
            y = kvr * (2 * v - 1) ** 2 + 0.0015 * math.sin(5 * u + 2 * v) + j * 0.0011
            # alt köşe kıvrığı
            t = max(0.0, (u + (1 - v)) - (2 - kose)) if kose else 0.0
            return (x + dx, y - 2.2 * t * t * w, z + dz + t * 0.25 * w)
        p.yuzey(f, seg[0], seg[1], mi, kal=0.0012)
    if zimba:
        p.boru([(zimba[0] - 0.006, -0.0022 + kvr * 0.7, zimba[1]), (zimba[0] - 0.0055, -0.003 + kvr * 0.7, zimba[1]), (zimba[0] + 0.0055, -0.003 + kvr * 0.7, zimba[1] + 0.002), (zimba[0] + 0.006, -0.0022 + kvr * 0.7, zimba[1] + 0.002)], 0.0005, p.m("tel", **dict(DEMIR, taban="#a9afb8")), n=6)
    return p


def form_z():
    """Büro formu (Z serisi, A4): gri başlık bandı, kutular, satırlar, imza yeri. Yazılar oyunda (Label3D)"""
    w, h = 0.21, 0.29
    b = [("#5a6470", -w / 2 + 0.008, w / 2 - 0.008, 0.103, 0.135)]
    for k in range(6):
        z = 0.074 - k * 0.026
        b.append(("#8a8f98", -0.092, -0.052, z, z + 0.004))
        b.append(("#b3b8c0", -0.046, 0.09 - 0.02 * (k % 3), z, z + 0.0016))
    for x0, x1, z0, z1 in ((-0.092, 0.092, -0.0745, -0.073), (-0.092, 0.092, -0.1245, -0.123), (-0.092, -0.0905, -0.1245, -0.073), (0.0905, 0.092, -0.1245, -0.073), (-0.0005, 0.001, -0.1245, -0.073)):
        b.append(("#6a7078", x0, x1, z0, z1))
    b.append(("#a83a34", 0.02, 0.07, -0.112, -0.086))
    b.append(("#efe6cf", 0.0225, 0.0675, -0.1095, -0.0885))
    b.append(("#a83a34", 0.028, 0.062, -0.1005, -0.0975))
    return _kagit("form_z", w, h, b, dict(KAGIT, taban="#f1ebdb", koyu="#ded4be", acik="#faf6eb"), kose=0.22)


def police():
    """Kale Kasko poliçesi: mavi başlık, teminat satırları, kırmızı madde; üç zımbalı yaprak. Yazılar oyunda"""
    w, h = 0.2, 0.27
    b = [("#2a4a8a", -w / 2, w / 2, 0.098, 0.135), ("#c9a13c", -w / 2, w / 2, 0.0945, 0.098)]
    for k in range(5):
        z = 0.012 - k * 0.013
        b.append(("#b4b9c4", -0.085, 0.085 - 0.025 * (k % 2), z, z + 0.0017))
    b.append(("#8a8f98", -0.085, 0.02, -0.1215, -0.12))
    return _kagit("police", w, h, b, dict(KAGIT, taban="#f6f2e8", koyu="#e3dccb", acik="#fdfbf5"), kat=3, zimba=(-0.088, 0.122), kose=0.16, seg=(18, 22))


def banknot():
    """2026'nın 200 lirası: mor-pembe zemin, kenar çerçevesi, filigran ve şerit; kırışık. Yazı oyunda"""
    w, h = 0.158, 0.078
    b = [("#8a6aa8", -0.075, 0.075, 0.032, 0.0345), ("#8a6aa8", -0.075, 0.075, -0.0345, -0.032), ("#8a6aa8", -0.075, -0.0725, -0.0345, 0.0345), ("#8a6aa8", 0.0725, 0.075, -0.0345, 0.0345),
         ("#b48cc0", -0.066, -0.03, -0.026, 0.026), ("#d9c4e6", -0.062, -0.034, -0.022, 0.022), ("#8a5a9c", -0.053, -0.043, -0.004, 0.014), ("#8a5a9c", -0.058, -0.038, -0.02, -0.006), ("#a7c4b0", 0.052, 0.0555, -0.039, 0.039), ("#9c78b4", 0.0, 0.045, -0.024, -0.0205), ("#9c78b4", 0.0, 0.036, -0.018, -0.0155)]
    return _kagit("banknot", w, h, b, dict(KAGIT, taban="#cdb9dd", koyu="#b39cc8", acik="#e4d6ec"), kvr=0.003, kose=0.0, seg=(28, 16))


def not_kagidi():
    """Eskisinin notu: defterden yırtılmış, kenarı tırtıklı, katlama izli küçük kâğıt. Yazı oyunda"""
    w, h = 0.16, 0.12
    b = [("#cfd8dc", -w / 2, w / 2, -0.045 + k * 0.014, -0.0444 + k * 0.014) for k in range(7)] + [("#dcb0a8", -0.063, -0.0622, -h / 2, h / 2), ("#ddd0b2", -0.0006, 0.0006, -h / 2, h / 2)]
    return _kagit("not_kagidi", w, h, b, dict(KAGIT, taban="#f3ead0", koyu="#ddcfa9", acik="#fbf6e6"), kvr=0.005, kose=0.25, seg=(26, 20))


def harita_rulosu():
    """Kolomb'un haritası: iki ucu açılmış parşömen rulo (45 cm), içinde deniz mavisi kıyılar, ortada kırmızı mühürlü kurdele"""
    p = Parca("harita_rulosu")
    k, i, r, m = p.m("parsomen", taban="#dcc792", koyu="#b0945a", acik="#f2e4b8", leke=12, kenar_renk="#8a6a3a", kenar=0.5), p.m("ic", taban="#c8b27c", koyu="#86a4a8", acik="#ead9a8", leke=9), p.m("kurdele", taban="#8a2430", koyu="#5a121c", acik="#b84450"), p.m("muhur", taban="#a01c26", koyu="#6a0e16", acik="#d0444c")
    def sar(R0, R1, tur, pay):
        def f(u, v):
            a = TAU * tur * v
            R = R0 + (R1 - R0) * v
            z = (u - 0.5) * (0.45 - pay * v)
            ucta = 0.003 * (abs(2 * u - 1) ** 6) * math.sin(3 * a)
            return ((R + ucta) * math.cos(a), (R + ucta) * math.sin(a), z + 0.003 * math.sin(4 * a) * abs(2 * u - 1))
        return f
    p.yuzey(sar(0.017, 0.0395, 2.6, 0.012), 14, 78, k, kal=0.0011)
    for z, s in ((-0.008, 1), (0.008, 1)):
        p.halka(0.0408, 0.0032, r, n=26, m=5, donusum=T(z=z) @ Matrix.Diagonal((1, 1, 1.9, 1)))
    p.boru([(0, -0.041, 0.0), (0.012, -0.047, -0.02), (0.018, -0.044, -0.05)], [0.004, 0.0045, 0.006], r, n=8, basik=0.4)
    p.torna([(0.0, 0.0045), (0.009, 0.0048), (0.0125, 0.0042), (0.0148, 0.002), (0.0148, 0.0)][::-1], m, n=20, kapak=False, donusum=T(y=-0.0425) @ R("X", 90), el=0.0012)
    return p


def et_sisi():
    """Kebap şişi (Edirne mangalı): demir şiş, halka başı, sırayla kuzu parçaları, soğan ve biber. Şiş +Y(glTF), etler ortada"""
    p = Parca("et_sisi")
    d, e, s, b = p.m("demir", **DEMIR), p.m("et", taban="#8a4426", koyu="#4a1e10", acik="#c07444", leke=16, kenar_renk="#2c120a", kenar=0.6), p.m("sogan", taban="#e6cfa0", koyu="#b08448", acik="#fbeecb", leke=9), p.m("biber", taban="#4c7a2a", koyu="#2c4c18", acik="#86ac48", leke=8)
    p.boru([(0, 0, z) for z in (-0.34, -0.2, 0.0, 0.2, 0.33, 0.4)], [0.0034, 0.0034, 0.0034, 0.0034, 0.003, 0.0006], d, n=8, basik=0.7)
    p.halka(0.014, 0.003, d, n=18, m=6, donusum=T(z=-0.354) @ R("X", 90))
    rn = random.Random(11)
    z = -0.16
    for j, tur in enumerate("esebeseb" + "e"):
        if tur == "e":
            p.kutu((0.043, 0.04, 0.042), e, pah=0.011, seg=3, bol=2, el=0.009, donusum=T(rn.uniform(-0.002, 0.002), 0, z + 0.021) @ R("Z", rn.random() * 90) @ R("X", rn.uniform(-9, 9)))
            z += 0.044
        elif tur == "s":
            p.torna([(0.006, 0.0), (0.02, 0.001), (0.024, 0.006), (0.021, 0.012), (0.006, 0.013)], s, n=16, donusum=T(z=z) @ R("Y", rn.uniform(-10, 10)), el=0.003, tohum=j)
            z += 0.0135
        else:
            p.torna([(0.005, 0.0), (0.019, 0.001), (0.022, 0.008), (0.018, 0.015), (0.005, 0.016)], b, n=14, donusum=T(z=z) @ R("Y", rn.uniform(-10, 10)), el=0.004, tohum=j)
            z += 0.0165
    return p


def kazik():
    """Vlad'ın sivri sopası (62 cm): kabuğu yer yer duran dal, ucu bıçakla beş yüzlü yontulmuş (açık odun). Uç aşağıda"""
    p = Parca("kazik")
    k, o = p.m("kabuk", taban="#7c5c3c", koyu="#4c3622", acik="#a8845a", damar=(70, 70, 8), leke=8), p.m("odun", taban="#e2c894", koyu="#bf9a60", acik="#f6e6bc", damar=(120, 120, 10))
    yol, rs = [], []
    for i in range(23):
        t = i / 22
        yol.append((0.006 * noise.noise(Vector((t * 4, 2.1, 0))), 0.006 * noise.noise(Vector((t * 4, 8.3, 0))), -0.29 + 0.6 * t))
        rs.append(0.0165 * (1 + 0.1 * noise.noise(Vector((t * 7, 5, 0))) + sum(0.3 * math.exp(-((t - c) / 0.018) ** 2) for c in (0.33, 0.72))))
    p.boru(yol, rs, k, n=16, el=0.18, tohum=9)
    p.torna([(0.0, 0.3105), (0.012, 0.311), (0.0158, 0.306)][::-1], o, n=16, kapak=False, donusum=T(yol[-1][0], yol[-1][1], 0.003))
    def uc(u, v):
        a = TAU * v
        kk = ((a + math.pi / 5) % (TAU / 5)) - math.pi / 5
        z = -0.285 - 0.13 * u
        r = 0.0172 * (1 - u) ** 0.82 * (math.cos(math.pi / 5) / math.cos(kk) * 0.6 + 0.45) + 0.0004
        return (yol[0][0] + r * math.cos(a), yol[0][1] + r * math.sin(a), z)
    p.yuzey(uc, 14, 30, o)
    return p


def onluk_katli():
    """Katlanmış aşçı önlüğü (28 × 20 cm): dört kat beyaz keten, yuvarlak kat yerleri, üstünde dolanmış bağcık, un lekesi"""
    p = Parca("onluk_katli")
    b, i = p.m("keten", taban="#f6f1e6", koyu="#ebe4d6", acik="#fffdf7", leke=9, golge=0.3, kenar=0.25), p.m("ip", taban="#d8cdb4", koyu="#a8997a", acik="#f0e8d4", damar=(200, 20, 20))
    for k in range(4):
        w, d = 0.28 - 0.004 * k, 0.2 - 0.005 * k
        def f(u, v, k=k, w=w, d=d):
            a = TAU * v
            # yassı süperelips kesit: ön kenar kat yeri (yuvarlak), arka kenar açık katlar
            c, s_ = math.cos(a), math.sin(a)
            y = d / 2 * math.copysign(abs(c) ** 0.32, c)
            z = 0.0088 * math.copysign(abs(s_) ** 0.75, s_)
            x = (u - 0.5) * w
            dal = 0.0022 * noise.noise(Vector((x * 22, y * 22, k * 3.7))) + 0.0016 * math.sin(x * 40 + k)
            uc = 1.0 - 0.45 * abs(2 * u - 1) ** 14
            return (x, y + 0.002 * noise.noise(Vector((x * 30, k, 0))), 0.0095 + 0.0148 * k + z * uc + dal * (0.4 + 0.2 * k))
        p.yuzey(f, 20, 20, b)
        for ux, ters in ((-1, 1), (1, 0)):
            p.kure(0.008, b, (0.45, 11.6 - 0.3 * k, 0.9), n=10, donusum=T(ux * (w / 2 - 0.0015), 0, 0.0095 + 0.0148 * k))
    for y0 in (-0.035, 0.03):
        p.boru([(-0.139 + 0.278 * t, y0 + 0.004 * math.sin(9 * t), 0.066 + 0.0015 * math.sin(14 * t)) for t in [j / 16 for j in range(17)]], 0.0042, i, n=8, basik=0.35)
    p.boru([(0.02, -0.033, 0.067), (0.05, -0.07, 0.066), (0.045, -0.104, 0.05), (0.04, -0.112, 0.02), (0.043, -0.114, -0.03)], 0.004, i, n=8, basik=0.35)
    return p


def _kase(ad, ic, ustu):
    p = Parca(ad)
    s, c = p.m("sir", taban="#d9cdb2", koyu="#a8946c", acik="#f3ead6", leke=6, kenar_renk="#fffaf0", kenar=0.5), p.m("ic", **ic)
    p.torna([(0.0, -0.034), (0.03, -0.034), (0.034, -0.032), (0.0335, -0.026), (0.05, -0.018), (0.068, 0.0), (0.077, 0.022), (0.0792, 0.034), (0.0775, 0.0365), (0.0745, 0.034), (0.071, 0.02)], s, n=30, kapak=False, el=0.0012)
    p.halka(0.0745, 0.0014, p.m("yesil", taban="#4f7a68", koyu="#345648", acik="#7aa892"), n=30, m=5, donusum=T(z=0.0165))
    def yuz(u, v):
        r, a = 0.0725 * u, TAU * v
        return (r * math.cos(a), r * math.sin(a), 0.0215 + 0.0016 * noise.noise(Vector((r * math.cos(a) * 50, r * math.sin(a) * 50, 1))) * (1 - u))
    p.yuzey(yuz, 8, 30, c)
    ustu(p, s)
    return p


def corba_kasesi():
    """Sırlı toprak çorba kâsesi (16 cm): içinde mercimek çorbası, yağ halkaları, birkaç nane yaprağı"""
    def ustu(p, s):
        y, m = p.m("yag", taban="#d86a24", koyu="#a8441a", acik="#f49a44"), p.m("nane", taban="#567c30", koyu="#36561c", acik="#84ac50")
        rn = random.Random(3)
        for k in range(11):
            r, a = 0.058 * math.sqrt(rn.random()), rn.random() * TAU
            p.kure(0.0035 + 0.004 * rn.random(), y, (1, 1, 0.12), n=10, donusum=T(r * math.cos(a), r * math.sin(a), 0.0222))
        for k in range(7):
            r, a = 0.05 * math.sqrt(rn.random()), rn.random() * TAU
            p.levha([(-0.0025, 0), (-0.004, 0.004), (0, 0.0095), (0.004, 0.004), (0.0025, 0)], 0.0008, m, donusum=T(r * math.cos(a), r * math.sin(a), 0.0232) @ R("Z", rn.random() * 360) @ R("X", 84))
    return _kase("corba_kasesi", dict(taban="#c98a34", koyu="#a0641e", acik="#e8b45c", leke=8, golge=0.35, kenar=0.0), ustu)


def leblebi_kasesi():
    """Aynı kâsede leblebi (Kadri'nin tepsisi)"""
    def ustu(p, s):
        n_ = p.m("leblebi", taban="#d9a850", koyu="#a87428", acik="#f2cd86", leke=14)
        rn = random.Random(8)
        for k in range(46):
            r, a = 0.064 * math.sqrt(rn.random()), rn.random() * TAU
            p.kure(0.0066 + 0.0012 * rn.random(), n_, (1, 1, 0.92), n=7, donusum=T(r * math.cos(a), r * math.sin(a), 0.023 + 0.02 * (1 - (r / 0.07) ** 2)), el=0.12)
    return _kase("leblebi_kasesi", dict(taban="#c08c3c", koyu="#8c5c20", acik="#e0b464", leke=14, golge=0.5), ustu)


def kil_bardak():
    """Toprak bardak (8 cm), içinde çay; elde yoğrulmuş, sırt halkaları"""
    p = Parca("kil_bardak")
    k, c = p.m("kil", taban="#b47850", koyu="#7c4c2e", acik="#d8a478", leke=8, damar=(6, 6, 180), kenar_renk="#ecc4a0"), p.m("cay", taban="#8a3a14", koyu="#64240a", acik="#b8602c", golge=0.3, kenar=0.0)
    p.torna([(0.0, -0.04), (0.026, -0.04), (0.03, -0.037), (0.031, -0.03), (0.0345, -0.022), (0.0338, -0.016), (0.0365, -0.008), (0.0358, -0.001), (0.0375, 0.008), (0.0368, 0.016), (0.0385, 0.028), (0.04, 0.038), (0.0388, 0.041), (0.0362, 0.039), (0.0345, 0.026)], k, n=30, kapak=False, el=0.0011)
    p.yuzey(lambda u, v: (0.0352 * u * math.cos(TAU * v), 0.0352 * u * math.sin(TAU * v), 0.0285 + 0.0008 * u * u), 5, 30, c)
    return p


def buro_kimligi():
    """Zaman Bürosu kimliği (21 × 14 cm açık cüzdan yüzü): dikişli meşin, içinde krem kart, mavi başlık, pirinç köşeler, balmumu altın
    mühür, vesikalık (gri fon, fötrlü adam). Yazılar oyunda"""
    p = Parca("buro_kimligi")
    d, dk, a = p.m("mesin", taban="#5a3826", koyu="#3a2217", acik="#7e5238", leke=12, kenar_renk="#a87850", kenar=0.6), p.m("dikis", taban="#c9a870", koyu="#9a7c48", acik="#e6cc9a"), p.m("altin", **ALTIN)
    k = p.m("kart", **dict(KAGIT, leke=24, golge=0.25, baski=[("#2a4a8a", -0.095, 0.095, 0.036, 0.0595), ("#c9a13c", -0.095, 0.095, 0.0342, 0.036), ("#b9beca", -0.024, 0.07, -0.0265, -0.0255), ("#b9beca", -0.024, 0.045, -0.0365, -0.0355), ("#b9beca", -0.024, 0.055, -0.0465, -0.0455)]))
    p.levha(yuvarlak(0.216, 0.146, 0.012), 0.011, d, pah=0.004, seg=3, donusum=T(y=0.0015))
    p.levha(yuvarlak(0.19, 0.12, 0.004), 0.002, k, pah=0.0005, seg=1, donusum=T(y=-0.0072))
    for j in range(46):
        t = j / 46 * 2 * (0.204 + 0.134)
        for (x, z, yatay) in [((-0.102 + t, 0.067, 1) if t < 0.204 else (0.102, 0.067 - (t - 0.204), 0) if t < 0.338 else (0.102 - (t - 0.338), -0.067, 1) if t < 0.542 else (-0.102, -0.067 + (t - 0.542), 0))]:
            if min(abs(abs(x) - 0.102), 1) < 0.006 and abs(abs(z) - 0.067) < 0.006:
                continue
            p.kutu((0.0085, 0.0016, 0.0016) if yatay else (0.0016, 0.0016, 0.0085), dk, pah=0.0006, seg=1, donusum=T(x, -0.0044, z))
    f, t_, s_, y_ = p.m("fon", taban="#9aa4b4", koyu="#76808f", acik="#bcc5d2", leke=5, kenar=0), p.m("ten", taban="#e0ac86", koyu="#b57e5a", acik="#f4cba8", leke=5), p.m("fotr", taban="#474a55", koyu="#2d2f38", acik="#686c7a"), p.m("biyik", taban="#3a2a1e")
    p.levha(yuvarlak(0.052, 0.062, 0.002), 0.0016, f, donusum=T(-0.062, -0.0088, -0.012))
    M = T(-0.062, -0.0098, -0.012)
    p.kure(0.0165, s_, (1.35, 0.14, 0.8), n=16, donusum=M @ T(z=-0.0285))
    p.kure(0.0125, t_, (0.95, 0.2, 1.2), n=16, donusum=M @ T(z=-0.004))
    p.kure(0.02, s_, (1.0, 0.14, 0.16), n=16, donusum=M @ T(z=0.0075) @ T(y=-0.0012))
    p.levha([(-0.0125, 0.0), (-0.0115, 0.012), (-0.006, 0.0145), (0, 0.0125), (0.006, 0.0145), (0.0115, 0.012), (0.0125, 0.0)], 0.0036, s_, pah=0.0012, donusum=M @ T(y=-0.0006, z=0.0085))
    p.levha([(-0.006, 0), (-0.003, 0.0024), (0, 0.0016), (0.003, 0.0024), (0.006, 0)], 0.0012, y_, donusum=M @ T(y=-0.0028, z=-0.0105))
    p.torna([(0.0, 0.0032), (0.008, 0.0034), (0.0095, 0.0026), (0.0112, 0.0036), (0.0138, 0.003), (0.0148, 0.0008), (0.0146, 0.0)][::-1], a, n=24, kapak=False, donusum=T(0.078, -0.0082, -0.036) @ R("X", 90), el=0.0006)
    for x in (-1, 1):
        for z in (-1, 1):
            p.levha([(0, 0), (0.016, 0), (0.012, -0.004), (0.004, -0.012), (0, -0.016)], 0.0125, a, pah=0.0012, donusum=T(x * 0.1085, 0.0015, z * 0.0735) @ Matrix.Diagonal((-x, 1, z, 1)))
    return p


def acik_defter():
    """Şehzadenin açık defteri (26 × 18 cm): meşin cilt, yaldız çerçeve, iki yanda yaprak yığını; sayfaların üstü oyunda (NotebookArt)"""
    p = Parca("acik_defter")
    d, y, a = p.m("mesin", taban="#6a2c1c", koyu="#431810", acik="#8f4630", leke=12, kenar_renk="#b87850"), p.m("yaprak", **dict(KAGIT, taban="#e8dab4", koyu="#c4b082", acik="#f6ecd0", damar=(6, 400, 6), golge=0.45)), p.m("altin", **ALTIN)
    for s_ in (-1, 1):
        p.levha(yuvarlak(0.129, 0.18, 0.005), 0.005, d, pah=0.0018, donusum=T(s_ * 0.0665, 0.0085, 0) @ R("Z", -s_ * 3))
        def f(u, v, s_=s_):
            x = s_ * (0.003 + 0.12 * u)
            kab = 0.0038 * math.sin(math.pi * min(1.0, u * 1.25 + 0.06)) ** 0.7 * (1 - 0.35 * u)
            return (x, 0.002 - kab * 0.75, (v - 0.5) * 0.166)
        p.yuzey(f, 14, 14, y, kal=0.004)
        for k in range(3):
            p.kutu((0.119 + 0.001 * k, 0.0011, 0.1665 + 0.0008 * k), y, pah=0.0004, seg=1, donusum=T(s_ * 0.0632, 0.003 + 0.0015 * k, 0) @ R("Z", -s_ * 2))
    p.boru([(0, 0.0098, -0.09), (0, 0.0105, 0), (0, 0.0098, 0.09)], 0.008, d, n=12, basik=0.7)
    for z in (-0.06, -0.02, 0.02, 0.06):
        p.halka(0.0085, 0.0014, a, n=12, m=5, donusum=T(y=0.0102, z=z) @ Matrix.Diagonal((1, 0.72, 1, 1)))
    p.boru([(0.004, -0.0035, 0.083), (0.005, -0.0045, 0.05), (0.004, -0.0046, -0.04), (0.007, -0.004, -0.088), (0.01, -0.001, -0.106)], 0.0022, p.m("serit", taban="#8a1f2a", koyu="#5a101a", acik="#b8444c"), n=6, basik=0.35)
    return p


def kurek():
    """İstihkâm küreği (1,15 m): elle yontulmuş dişbudak sap, topuzlu dip, dövme kovan ve hafif çukur yassı pala. Dip altta, pala +Z"""
    p = Parca("kurek")
    a, d, t = p.m("ahsap", **AHSAP), p.m("demir", **DEMIR), p.m("agiz", taban="#7d828b", koyu="#545861", acik="#aab0ba", kenar_renk="#d8dde4", kenar=0.8)
    p.boru([(0, 0.004 * math.sin(5 * z), z) for z in [-0.03 + 0.86 * j / 14 for j in range(15)]], [0.017 + 0.0012 * math.sin(j * 1.3) for j in range(15)], a, n=14, el=0.07)
    p.torna([(0.0, -0.05), (0.012, -0.048), (0.0195, -0.041), (0.021, -0.032), (0.0185, -0.022), (0.0165, -0.012)], a, n=14)
    p.torna([(0.0185, 0.7), (0.0205, 0.705), (0.0215, 0.74), (0.0225, 0.82), (0.021, 0.84), (0.012, 0.85)], d, n=16)
    for z in (0.725, 0.775):
        p.kure(0.0046, d, (1, 0.6, 1), n=8, donusum=T(0, -0.0222, z))
    def pala(u, v):
        # u: en (-1..1), v: boy (0..1); omuz üstte düz, uç yuvarlak sivri
        x = 2 * u - 1
        en = 0.104 * (1 - 0.1 * v) * (1 - max(0.0, (v - 0.62) / 0.38) ** 2.3 * 0.86)
        z = 0.835 + 0.275 * v
        cuk = 0.017 * (1 - x * x) * (1 - 0.75 * v)
        return (x * en, 0.0 + 0.012 * v * v + 0.012 * x * x * (1 - v) - cuk * 0.6, z)
    p.yuzey(pala, 20, 22, d, kal=0.0036)
    p.boru([(0, -0.012, 0.83), (0, -0.014, 0.9), (0, -0.0095, 0.99)], [0.017, 0.011, 0.002], d, n=12, basik=0.55)
    for s_ in (-1, 1):
        p.boru([(s_ * 0.02, 0.0, 0.838), (s_ * 0.06, 0.009, 0.836), (s_ * 0.105, 0.012, 0.838)], [0.0065, 0.0062, 0.005], d, n=8, basik=0.7)
    p.boru([pala((q + 0.5) / 12, 1.0 - 0.012 * abs(q - 5.5)) for q in range(12)], 0.0032, t, n=6, basik=0.5)
    return p


def yag_kovasi():
    """Kızak yağcısının kovası: aynı kova, içinde katı iç yağı (yüzeyi çöplü, kaşık izli)"""
    return kova("yag_kovasi", dict(taban="#ead9a0", koyu="#c4a964", acik="#fbf2cc", leke=16, golge=0.35))


def kova(ad="kova", icerik=None, seviye=-0.135):
    """Elde asılı su kovası: yirmi dört ahşap çıta, iki dövme çember, dik duran demir kulp (tahta tutamaklı), içinde su. Kök tutamakta (z 0)"""
    p = Parca(ad)
    a, a2, d, s_ = p.m("ahsap", **dict(AHSAP, damar=(60, 60, 6))), p.m("ahsap2", **dict(AHSAP, taban="#6c472b", koyu="#432b1a", acik="#93683f", damar=(60, 60, 6))), p.m("demir", **DEMIR), p.m("icerik", **(icerik or dict(taban="#4f87a0", koyu="#2f5f78", acik="#9fd0e0", leke=5, kenar=0.0, golge=0.3)))
    z0, z1, r0, r1, n = -0.325, -0.1, 0.098, 0.128, 24
    for k in range(n):
        A0, A1 = TAU * (k + 0.035) / n, TAU * (k + 0.965) / n
        ust = z1 + 0.0035 * noise.noise(Vector((k * 1.7, 0, 0)))
        def f(u, v, A0=A0, A1=A1, ust=ust):
            # çıta kesiti: dış yüz, üst ağız, iç yüz
            A = A0 + (A1 - A0) * v
            t = u * 3
            if t <= 1.0:
                z, kal = z0 + (ust - z0) * t, 0.0
            elif t <= 2.0:
                z, kal = ust + 0.0015 * math.sin(math.pi * (t - 1)), 0.0135 * (t - 1)
            else:
                z, kal = ust + (z0 + 0.03 - ust) * (t - 2), 0.0135
            r = r0 + (r1 - r0) * (z - z0) / (z1 - z0) + 0.0012 * math.sin(math.pi * v) - kal
            return (r * math.cos(A), r * math.sin(A), z)
        p.yuzey(f, 9, 3, a if k % 3 else a2)
    p.torna([(0.0, z0 + 0.004), (r0 - 0.002, z0 + 0.004)], a2, n=24, kapak=False, donusum=None)
    p.torna([(r0 - 0.0075, z0 + 0.002), (r1 - 0.0075, z1 - 0.006)], a2, n=24, kapak=False)      # çıta aralarından ışık sızmasın
    p.torna([(0.0, z0 + 0.0041), (r0 - 0.002, z0 + 0.0041)][::-1], a2, n=24, kapak=False)
    for z, h in ((-0.29, 0.022), (-0.145, 0.024)):
        r = r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        dr = (r1 - r0) / (z1 - z0) * h / 2
        p.torna([(r - dr + 0.0002, z - h / 2), (r - dr + 0.0042, z - h / 2 + 0.002), (r + dr + 0.0046, z + h / 2 - 0.002), (r + dr + 0.0006, z + h / 2)], d, n=30, kapak=False)
    sr = (0.098 + 0.03 * (seviye + 0.325) / 0.225) - 0.0135
    p.yuzey(lambda u, v: (sr * u * math.cos(TAU * v), sr * u * math.sin(TAU * v), seviye + 0.0014 * math.sin(16 * u + 3 * math.cos(TAU * v))), 6, 28, s_)
    # Kulp: iki kulakçık, kemer, ortada tahta tutamak (eksen X)
    for x in (-1, 1):
        p.levha([(-0.013, -0.04), (-0.013, 0.012), (-0.008, 0.022), (0.008, 0.022), (0.013, 0.012), (0.013, -0.04)], 0.0055, d, pah=0.0014, donusum=T(x * 0.1335, 0, -0.112) @ R("Z", 90))
        p.halka(0.0085, 0.0028, d, n=14, m=6, donusum=T(x * 0.139, 0, -0.1) @ R("Y", 90))
    yol = [(0.139 * math.cos(math.pi * t), 0, -0.1 + 0.1 * math.sin(math.pi * t) ** 0.72) for t in [j / 24 for j in range(25)]]
    p.boru(yol, 0.0036, d, n=8)
    p.boru([(x, 0, -0.0005) for x in (-0.05, -0.044, -0.02, 0.02, 0.044, 0.05)], [0.0075, 0.0102, 0.011, 0.011, 0.0102, 0.0075], a2, n=14, el=0.04)
    return p


def havlu_sirigi():
    """Beyaz havlunun sırığı (kök iki elin arası): elle yontulmuş mızrak sapı -0,42..1,62, elden kararmış dip, tepede topuz, iki ip sargısı"""
    p = Parca("havlu_sirigi")
    a, k, s_ = p.m("ahsap", **AHSAP), p.m("kararmis", **dict(AHSAP, taban="#5c4029", koyu="#3a2718", acik="#7c5a3c")), p.m("sicim", taban="#b89a6a", koyu="#836a42", acik="#d8c294", damar=(20, 20, 420))
    _sirik(p, -0.19, 1.61, 0.0172, a, egri=0.003, n=12, adim=20)
    _sirik(p, -0.42, -0.185, 0.0186, k, egri=0.0016, n=12, adim=6)
    p.torna([(0.0, 1.655), (0.012, 1.652), (0.0215, 1.638), (0.0245, 1.62), (0.0205, 1.602), (0.0165, 1.594)][::-1], a, n=16)
    p.torna([(0.0175, -0.425), (0.0205, -0.42), (0.0195, -0.4), (0.0185, -0.385)], k, n=14)
    for y in (1.57, 1.17):
        yol = [((0.0195 + 0.0018 * (j % 2 == 0) * 0) * math.cos(TAU * j / 12), 0.0195 * math.sin(TAU * j / 12), y + 0.006 - 0.046 * j / 72) for j in range(73)]
        p.boru(yol, 0.0042, s_, n=6)
        p.kure(0.0085, s_, (1.1, 0.9, 0.9), n=10, donusum=T(0.0255, -0.004, y - 0.02))
        p.boru([(0.026, -0.004, y - 0.022), (0.031, -0.008, y - 0.045), (0.028, -0.011, y - 0.082)], [0.0034, 0.0032, 0.0022], s_, n=6)
        p.boru([(0.026, -0.004, y - 0.022), (0.022, -0.011, y - 0.05), (0.0245, -0.014, y - 0.07)], [0.0034, 0.0032, 0.0022], s_, n=6)
    return p


def uvendire():
    """Öküz sürücüsünün üvendiresi (1,9 m): kızılcık sırık, boğumlu, dibinde deri tutamak, ucunda demir mıh. Kök elde, -0,4..1,57"""
    p = Parca("uvendire")
    a, d, m = p.m("ahsap", taban="#7d5432", koyu="#4e321d", acik="#a87a4c", damar=(110, 110, 6), kenar_renk="#cda06c"), p.m("deri", taban="#5a3322", koyu="#3a2016", acik="#7c4c34", damar=(12, 12, 160)), p.m("demir", **DEMIR)
    yol, rs = [], []
    for i in range(41):
        t = i / 40
        yol.append((0.012 * noise.noise(Vector((t * 3.3, 2.1, 0))), 0.012 * noise.noise(Vector((t * 3.3, 6.4, 0))), -0.4 + 1.9 * t))
        rs.append((0.0185 - 0.0065 * t) * (1 + sum(0.16 * math.exp(-((t - c) / 0.008) ** 2) for c in (0.12, 0.37, 0.52, 0.69, 0.83))))
    p.boru(yol, rs, a, n=16, el=0.1, tohum=9)
    p.torna([(0.0185, -0.1), (0.0205, -0.095), (0.0198, 0.0), (0.0202, 0.09), (0.0182, 0.1)], d, n=14, el=0.0012)
    x, y, z = yol[-1]
    p.torna([(0.0122, z - 0.05), (0.0142, z - 0.047), (0.0138, z - 0.006), (0.0095, z + 0.004), (0.0058, z + 0.02), (0.0042, z + 0.05), (0.0, z + 0.074)], m, n=14, kapak=False, donusum=T(x, y, 0))
    return p


def davul_tokmagi():
    """Davul tokmağı (çomak, 38 cm): torna gürgen sap, ucu keçe sarılı topuz, sırım bağ. Kök elde, topuz +Z"""
    p = Parca("davul_tokmagi")
    a, k, s_ = p.m("ahsap", **AHSAP), p.m("kece", taban="#d8c8a0", koyu="#a8946a", acik="#f0e6c8", leke=16), p.m("sirim", taban="#6a3a22", koyu="#432314", acik="#8e5636")
    p.torna([(0.0, -0.07), (0.013, -0.069), (0.0185, -0.06), (0.0165, -0.048), (0.0125, -0.04), (0.0135, -0.01), (0.0155, 0.04), (0.0135, 0.1), (0.0115, 0.17), (0.0125, 0.26), (0.0135, 0.29)], a, n=18, el=0.0006)
    p.torna([(0.0135, 0.272), (0.026, 0.279), (0.04, 0.296), (0.0465, 0.322), (0.044, 0.35), (0.033, 0.372), (0.016, 0.383), (0.0, 0.385)], k, n=24, el=0.0016)
    for j in range(5):
        p.halka(0.0152, 0.0024, s_, n=16, m=6, donusum=T(z=0.257 + j * 0.0042))
    for q in range(6):
        A = TAU * q / 6
        yy = [(0.0135, 0.274), (0.0415, 0.295), (0.0482, 0.322), (0.0455, 0.351), (0.034, 0.374), (0.006, 0.387)]
        p.boru([(r * math.cos(A), r * math.sin(A), z) for r, z in yy], 0.0016, s_, n=5)
    return p


def davul_cubugu():
    """Davulun ince çubuğu (40 cm): soyulmuş kızılcık dalı, hafif eğri, dibi sicimli. Kök elde, uç +Z"""
    p = Parca("davul_cubugu")
    a, s_ = p.m("ahsap", taban="#b48a56", koyu="#805a32", acik="#d8b480", damar=(180, 180, 8), kenar_renk="#ecd0a0"), p.m("sicim", taban="#8a3a2a", koyu="#5a2218", acik="#b45a44")
    yol = [(0.012 * math.sin(math.pi * t) + 0.002 * noise.noise(Vector((t * 5, 1, 0))), 0.002 * noise.noise(Vector((t * 5, 7, 0))), -0.05 + 0.43 * t) for t in [j / 30 for j in range(31)]]
    p.boru(yol, [(0.0062 - 0.0024 * j / 30) * (1 + 0.2 * sum(math.exp(-((j - c) / 0.7) ** 2) for c in (9, 17, 24))) for j in range(31)], a, n=12, el=0.1)
    for j in range(16):
        p.halka(0.0071, 0.0013, s_, n=12, m=5, donusum=T(yol[2][0], yol[2][1], -0.036 + j * 0.0024))
    p.kure(0.0072, a, (1, 1, 0.8), n=12, donusum=T(yol[0][0], yol[0][1], -0.051))
    return p


def testi():
    """Askerin su testisi (28 cm): çark izli kırmızı toprak, dar boyun, emzik ağız, kulp, omuzda iki açık kuşak, ıslak dip. Kök gövdenin ortası"""
    p = Parca("testi")
    t, k = p.m("toprak", taban="#b56a40", koyu="#7e4326", acik="#d99a6c", damar=(5, 5, 130), kenar_renk="#e8b890", kenar=0.5), p.m("kusak", taban="#e2c8a0", koyu="#b89468", acik="#f2e2c4")
    p.torna([(0.0, -0.106), (0.036, -0.11), (0.046, -0.107), (0.052, -0.098), (0.069, -0.07), (0.0845, -0.03), (0.0885, 0.005), (0.083, 0.04), (0.064, 0.074), (0.041, 0.096), (0.0275, 0.113), (0.0235, 0.135), (0.0245, 0.152), (0.032, 0.166), (0.0355, 0.171), (0.034, 0.1755), (0.028, 0.172), (0.0205, 0.152), (0.019, 0.13), (0.0, 0.125)], t, n=30, el=0.0006, kapak=False)
    for z, r in ((0.05, 0.0785), (0.062, 0.0718)):
        p.halka(r, 0.0024, k, n=30, m=5, donusum=T(z=z))
    p.boru([(0.0, 0.026, 0.158), (0.0, 0.05, 0.166), (0.0, 0.078, 0.148), (0.0, 0.0885, 0.11), (0.0, 0.082, 0.07), (0.0, 0.07, 0.052)], [0.0088, 0.0095, 0.0098, 0.0098, 0.0098, 0.0115], t, n=12, basik=0.75)
    p.boru([(0.0, -0.028, 0.169), (0.0, -0.037, 0.1725), (0.0, -0.043, 0.1715)], [0.011, 0.0085, 0.0055], t, n=10, basik=0.6)
    return p


def yontma_sopasi():
    """Vlad'ın yonttuğu dal (62 cm): kabuklu, alt yarısı elde kararmış, uca doğru soyulmuş açık odun, budak yerleri. Kök elde, -0,09..0,53"""
    p = Parca("yontma_sopasi")
    k, o = p.m("kabuk", taban="#7c5c3c", koyu="#4c3622", acik="#a8845a", damar=(70, 70, 8), leke=8), p.m("odun", taban="#dcc08a", koyu="#b48f58", acik="#f2e0b4", damar=(120, 120, 10))
    def f(j):
        t = j / 34
        return (0.007 * noise.noise(Vector((t * 2.6, 3, 0))), 0.007 * noise.noise(Vector((t * 2.6, 8, 0))), -0.09 + 0.62 * t)
    p.boru([f(j) for j in range(23)], [0.0165 * (1 + 0.1 * noise.noise(Vector((j * 0.5, 2, 0))) + 0.18 * math.exp(-((j - 14) / 0.9) ** 2)) for j in range(23)], k, n=14, el=0.12)
    p.boru([f(j) for j in range(21, 35)], [0.0152 * (1 + 0.05 * noise.noise(Vector((j * 1.7, 5, 0)))) for j in range(21, 35)], o, n=8, el=0.14)
    x, y, z = f(14)
    p.boru([(x, y, z), (x + 0.018, y + 0.004, z + 0.012), (x + 0.027, y + 0.006, z + 0.022)], [0.009, 0.0068, 0.0058], k, n=8)
    p.kure(0.0058, o, (1, 1, 0.4), n=8, donusum=T(x + 0.0275, y + 0.006, z + 0.0225))
    for q in range(5):
        A = 1.2 * q
        x, y, z = f(21.5 + 0.35 * q)
        p.levha([(-0.005, 0), (0.0, -0.022), (0.005, 0), (0.0035, 0.012), (-0.0035, 0.012)], 0.0022, k, pah=0.0006, donusum=T(x, y, z) @ R("Z", 57.3 * A) @ T(y=-0.0152))
    return p


def sopa_ucu():
    """Yontulan sopanın ucu: bıçakla altı yüzlü yontulmuş açık odun koni. Kök tabanda (z 0..0,1): oyun yontuldukça uzatır"""
    p = Parca("sopa_ucu")
    o = p.m("odun", taban="#e6cd9a", koyu="#c4a068", acik="#f8eac4", damar=(120, 120, 10))
    def f(u, v):
        A = TAU * v
        r = 0.0152 * (1 - u) ** 0.85 + 0.0006
        k = ((A + 0.4 * u) % (math.pi / 3)) - math.pi / 6
        r *= 0.86 + 0.14 * (math.cos(math.pi / 6) / math.cos(k)) - 0.05 * abs(math.sin(18 * u + 3 * A)) * u * (1 - u)
        return (r * math.cos(A), r * math.sin(A), 0.1 * u)
    p.yuzey(f, 26, 30, o)
    return p


def lokma():
    """Koparılmış somun parçası (5 cm): kızarmış kabuk, içi gözenekli"""
    p = Parca("lokma")
    k, i_ = p.m("kabuk", taban="#c48a4a", koyu="#8a5526", acik="#e6b878", leke=22), p.m("ic", taban="#f0dcb0", koyu="#cfae76", acik="#fdf2d4", leke=48)
    def f(u, v, ic=False):
        A, B = TAU * v, math.pi * (u if not ic else u)
        r = 0.026 * (1 + 0.16 * noise.noise(Vector((math.cos(A) * math.sin(B) * 1.6, math.sin(A) * math.sin(B) * 1.6, math.cos(B) * 1.6))) + 0.05 * noise.noise(Vector((A * 3, B * 5, 1))))
        z = r * 0.72 * math.cos(B)
        return (r * math.sin(B) * math.cos(A), r * 0.86 * math.sin(B) * math.sin(A), z)
    p.yuzey(lambda u, v: f(u * 0.62, v), 22, 32, k)
    p.yuzey(lambda u, v: tuple(c * (0.99 - 0.1 * abs(noise.noise(Vector((u * 14, v * 22, 3))))) for c in f(0.6 + 0.4 * u, v)), 16, 32, i_)
    return p


def olta_kamisi():
    """Balıkçının kamış oltası (3 m): boğumlu kargı, sicim sargılı dip, ucundan sarkan kıl misina ve mantar. Kök elde, -0,1..2,9"""
    p = Parca("olta_kamisi")
    a, s_, m, t = p.m("kargi", taban="#a8843e", koyu="#74571f", acik="#d2b064", damar=(160, 160, 5), kenar_renk="#ecd48e"), p.m("sicim", taban="#7a4a32", koyu="#4e2c1c", acik="#a06a4a", damar=(20, 20, 420)), p.m("misina", taban="#dcd4c2", koyu="#bdb4a0", acik="#f4eee0"), p.m("mantar", taban="#b8432e", koyu="#7e2a1c", acik="#dc6a50")
    yol = [(0.0, -0.16 * (j / 48) ** 2.4, -0.1 + 3.0 * j / 48) for j in range(49)]
    p.boru(yol, [(0.0158 - 0.0118 * j / 48) * (1 + 0.24 * (1 if j % 6 == 3 else 0)) for j in range(49)], a, n=10, el=0.05)
    for j in range(12):
        p.halka(0.0166, 0.003, s_, n=12, m=5, donusum=T(z=-0.055 + j * 0.0105))
    # Kök 62° öne yatık durur: dünya aşağısı yerelde -cos62 z, -sin62 y (önde): misina ona koşut
    c, d = math.cos(math.radians(62)), math.sin(math.radians(62))
    x0, y0, z0 = yol[-1]
    alt = [(0.0, y0 + d * 1.75 * q / 10, z0 - c * 1.75 * q / 10) for q in range(11)]
    p.boru(alt, 0.0016, m, n=5)
    p.kure(0.017, t, (1, 1, 1.35), n=14, donusum=T(*alt[8]))
    return p


def not_yapragi():
    """Elde uzatılan yazılı kâğıt (20 × 26 cm): hafif kıvrık, el yazısı satırlar"""
    return _kagit("not_yapragi", 0.2, 0.26, [("#4a4456", -0.075, 0.075 - 0.02 * ((q * 7) % 4), 0.092 - q * 0.0165, 0.0945 - q * 0.0165) for q in range(11)], dict(KAGIT, taban="#efe6cf", koyu="#dccfae", acik="#fbf5e4"))


def davul():
    """Askılı davul (çap 52, boy 36 cm, ekseni yana): ceviz kasnak, iki deri yüz (kenarı kıvrık, ortası dövülmekten açık), burma sicim
    gergi (zikzak), iki ağaç çember, kayış halkaları (kayışın kendisi davul_kayisi). Kök davulun ortası"""
    p = Parca("davul")
    k, d, c, i, s_ = p.m("kasnak", taban="#8a3a26", koyu="#5a2014", acik="#b25a3a", damar=(5, 60, 60), leke=7, kenar_renk="#c87a50"), p.m("deri", taban="#eadcb8", koyu="#c4ac7c", acik="#f8efd8", leke=8, kenar_renk="#b89a66"), p.m("cember", **dict(AHSAP, damar=(4, 50, 50))), p.m("ip", taban="#dccaa0", koyu="#a48c5c", acik="#f2e6c6", leke=60), p.m("kayis", taban="#5a3a24", koyu="#382214", acik="#7e5636", leke=20, kenar_renk="#a67a4e")
    yan = R("Y", 90)
    p.torna([(0.238, -0.15), (0.246, -0.1), (0.25, 0.0), (0.246, 0.1), (0.238, 0.15)], k, n=36, donusum=yan, kapak=False, el=0.001)
    for sx in (-1, 1):
        M = yan @ T(z=sx * 0.15) @ (R("X", 180) if sx < 0 else R("X", 0))
        p.torna([(0.243, -0.018), (0.252, -0.004), (0.25, 0.012), (0.238, 0.02), (0.16, 0.0225), (0.06, 0.021), (0.0, 0.0205)], d, n=36, donusum=M, el=0.0008, tohum=2 + sx)
        p.halka(0.257, 0.0105, c, n=36, m=8, donusum=yan @ T(z=sx * 0.147))
    n = 12
    for q in range(n):      # zikzak gergi: çemberden çembere, kasnağa yaslı
        for a0, a1 in ((q, q + 0.5), (q + 0.5, q + 1)):
            x0, x1 = (-0.147, 0.147) if a0 == q else (0.147, -0.147)
            y = []
            for j in range(7):
                t = j / 6
                A = TAU * (a0 + (a1 - a0) * t) / n
                r = 0.2645 if j in (0, 6) else 0.2545
                y.append((x0 + (x1 - x0) * t, r * math.cos(A), r * math.sin(A)))
            p.boru(y, 0.0042, i, n=6, el=0.08)
    for sx in (-1, 1):      # kayış halkası, kasnağa çakılı deri dille
        p.halka(0.026, 0.0042, p.m("demir", **DEMIR), n=20, m=6, donusum=R("X", -40) @ T(sx * 0.12, 0.012, 0.268) @ R("Z", 90) @ R("Y", 90))
        p.kutu((0.034, 0.05, 0.006), s_, donusum=R("X", -40) @ T(sx * 0.12, -0.004, 0.2515), pah=0.002)
    return p


def davul_kayisi():
    """Davulun boyun kayışı, düz şerit (1,7 m x 4,6 cm): iki kenarı dikişli sığır derisi, iki ucu halkaya kıvrık, toka. Boyu +Z (glTF +Y),
    eni X, dış yüzü -Y (glTF +Z). Oyunda giyenin göğsüne, omzuna ve ensesine bükülür (DrumBeat._kayis)"""
    p = Parca("davul_kayisi")
    s_, d = p.m("kayis", taban="#5a3a24", koyu="#382214", acik="#7e5636", leke=20, damar=(40, 40, 4), kenar_renk="#a67a4e"), p.m("dikis", taban="#d8c090", koyu="#a88c5c", acik="#f0e0b8", leke=30)
    n = 120
    p.boru([(0.0, 0.0, 1.7 * j / n) for j in range(n + 1)], 0.023, s_, n=12, basik=0.13, donusum=R("Z", -45))
    for sx in (-1, 1):
        for j in range(3, 168, 3):
            p.kutu((0.0012, 0.0012, 0.012), d, pah=0, donusum=T(sx * 0.0175, -0.0029, 0.01 * j + 0.005))
    for z in (0.09, 1.61):      # kıvrığın perçinleri
        for sx in (-1, 1):
            p.kure(0.0042, p.m("demir", **DEMIR), (1, 0.5, 1), n=10, donusum=T(sx * 0.008, -0.0032, z))
    return p


def _egri(n, adim):
    """Noktalardan yumuşak eğri (Catmull-Rom)"""
    out = []
    P = [Vector(q) for q in n]
    m = len(P) - 1
    for j in range(adim + 1):
        t = m * j / adim
        k = min(int(t), m - 1)
        f = t - k
        a, b, c, d = P[max(k - 1, 0)], P[k], P[k + 1], P[min(k + 2, m)]
        out.append(tuple(0.5 * ((2 * b) + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3)))
    return out


def tur_bayragi():
    """Rehberin tur bayrağı (2187; 1,2 m): teleskop metal çubuk, sap lastiği, tepe topuzu, dalgalı turuncu bez, iki dikiş. Kök elde, bez öne (glTF +Z)"""
    p = Parca("tur_bayragi")
    m, l, b, z = p.m("metal", taban="#aeb8c4", koyu="#7c8896", acik="#dce4ec", damar=(200, 200, 3), kenar_renk="#f4f8fc"), p.m("lastik", taban="#2c3440", koyu="#1a2028", acik="#46525f", leke=20), p.m("bez", taban="#f06a2c", koyu="#c64a16", acik="#ff9450", leke=7, damar=(3, 5, 30)), p.m("dikis", taban="#fff0dc")
    p.torna([(0.0, -0.09), (0.013, -0.089), (0.0165, -0.083), (0.0155, -0.06), (0.0172, -0.045), (0.0155, -0.03), (0.0172, -0.015), (0.0155, 0.0), (0.0172, 0.015), (0.0155, 0.03), (0.017, 0.05), (0.0125, 0.06), (0.0, 0.061)], l, n=20)
    for r, a, c in ((0.0098, 0.05, 0.42), (0.008, 0.41, 0.74), (0.0063, 0.73, 1.1)):
        p.torna([(r, a), (r, c - 0.012), (r + 0.0014, c - 0.01), (r + 0.0014, c - 0.001), (r - 0.001, c)], m, n=16)
    p.kure(0.0125, l, n=14, donusum=T(z=1.108))

    def f(u, v):
        x = 0.017 * math.sin(u * 7.0 + v * 0.8) * u ** 0.7
        return (x, -0.007 - 0.33 * u, 0.83 + 0.235 * v - 0.028 * u * u + 0.004 * math.sin(u * 9 + 1))
    p.yuzey(f, 26, 12, b, kal=0.0028)
    for v0 in (0.045, 0.94):
        p.yuzey(lambda u, v: tuple(Vector(f(0.02 + u * 0.96, v0 + 0.012 * v)) + Vector((0.0016, 0, 0))), 26, 1, z, kal=0.0054)
    for h in (0.845, 0.945, 1.045):
        p.halka(0.0098, 0.0022, z, n=14, m=6, donusum=T(z=h))
    return p


def arkeolog_fircasi():
    """Arkeoloğun kazı fırçası (24 cm): torna gürgen sap, pirinç bilezik, açık kıl; ucu topraklı. Kök elde, kıl +Z"""
    p = Parca("arkeolog_fircasi")
    a, m, k = p.m("ahsap", **AHSAP), p.m("pirinc", **PIRINC), p.m("kil", taban="#dcc490", koyu="#8a6a3c", acik="#f2e2ba", damar=(260, 260, 6), kenar=0.2)
    yassi = Matrix.Diagonal((1.7, 0.72, 1, 1))
    p.torna([(0.0, -0.075), (0.007, -0.074), (0.0105, -0.066), (0.0098, -0.05), (0.0075, -0.03), (0.0085, 0.0), (0.0105, 0.03), (0.0095, 0.052), (0.0115, 0.066)], a, n=20, donusum=Matrix.Diagonal((1.25, 0.9, 1, 1)), el=0.0004)
    p.torna([(0.0112, 0.06), (0.0125, 0.063), (0.0132, 0.07), (0.0128, 0.076), (0.0136, 0.083), (0.0136, 0.094), (0.0128, 0.096)], m, n=24, donusum=yassi)
    rn = random.Random(4)
    for q in range(64):      # tutam tutam kıl
        A, rr = rn.random() * TAU, 0.0118 * rn.random() ** 0.5
        x, y = rr * math.cos(A) * 1.7, rr * math.sin(A) * 0.72
        u = rn.uniform(0.047, 0.056) * (1 - 0.18 * (rr / 0.0118) ** 2)
        p.boru([(x, y, 0.09), (x * 1.12 + rn.uniform(-0.001, 0.001), y * 1.15, 0.09 + u * 0.5), (x * 1.16 + rn.uniform(-0.002, 0.002), y * 0.9 + rn.uniform(-0.0015, 0.0015), 0.09 + u)], [0.0025, 0.0023, 0.0006], k, n=5)
    return p


def zil():
    """Mehter zili (çap 22 cm): dövme pirinç, geniş kubbe, ezilmiş kenar, deri kayış. Kök merkezde, kubbe +Z"""
    p = Parca("zil")
    m, d = p.m("pirinc", **PIRINC), p.m("deri", taban="#6b3d22", koyu="#442312", acik="#96603a")
    ust = [(0.0, 0.034), (0.012, 0.0335), (0.028, 0.029), (0.040, 0.019), (0.047, 0.0105), (0.056, 0.0075), (0.064, 0.0078), (0.072, 0.0062), (0.080, 0.0066), (0.088, 0.0046), (0.096, 0.0048), (0.104, 0.0024), (0.1095, 0.0012), (0.111, -0.0002)]
    alt = [(r - 0.0004 if r > 0.1 else r, z - 0.0032) for r, z in ust]
    p.torna((ust + alt[::-1])[::-1], m, n=44, kapak=False, el=0.0009, tohum=3)
    # Kayış: kubbeden çıkan ilmek ve düğüm
    p.kure(0.0085, d, (1.2, 1.0, 0.7), n=12, donusum=T(0, 0, 0.036))
    p.boru([(-0.002, 0.004, 0.036), (-0.016, 0.006, 0.058), (-0.03, 0.002, 0.082), (-0.016, -0.004, 0.102), (0.012, -0.005, 0.1), (0.03, 0.002, 0.078), (0.017, 0.004, 0.055), (0.002, -0.003, 0.036)], 0.0085, d, n=8, basik=0.32)
    p.kure(0.007, d, (1.3, 0.8, 0.6), n=10, donusum=T(0.004, 0, -0.004))
    return p


def hasir_rulo():
    """Dürülmüş hasır (boy 1,1 m, çap 30 cm): sarmal kat kat, uçları saçaklı, iki ip bağı. Eksen Z, kök ortada"""
    p = Parca("hasir_rulo")
    h, h2, i_ = p.m("hasir", taban="#c4a566", koyu="#8f7138", acik="#e2c98c", damar=(9, 9, 190), leke=7, golge=0.7), p.m("hasirkoyu", taban="#a98648", koyu="#735626", acik="#cdac6c", damar=(9, 9, 190), golge=0.8), p.m("ip", taban="#8a6a42", koyu="#5c4326", acik="#b08e60", damar=(30, 30, 300))
    tur, R0, R1, B = 4.6, 0.035, 0.150, 0.55
    def f(u, v, ic=0.0):
        A = TAU * tur * u
        r = R0 + (R1 - R0) * u + ic
        z = (v - 0.5) * 2 * B
        s_ = 1.0 - 0.035 * sum(math.exp(-((z - c) / 0.05) ** 2) for c in (-0.27, 0.27)) * (u ** 2)
        z += 0.006 * noise.noise(Vector((A * 0.7, 3.1 * (1 if v > 0.5 else -1), 0))) * (abs(v - 0.5) * 2) ** 6
        return (r * s_ * math.cos(A), r * s_ * math.sin(A) * 0.94, z)
    p.yuzey(f, 92, 6, h, kal=0.011)
    # Dokuma sırtları: dış katta eksene dik ince kabarıklar yerine boyuna çözgü ipleri
    for z in (-0.5, -0.4, -0.1, 0.1, 0.4, 0.5):
        p.boru([((R1 + 0.0055) * math.cos(TAU * k / 30), (R1 + 0.0055) * 0.94 * math.sin(TAU * k / 30), z) for k in range(0, 31, 2)], 0.0032, h2, n=4)
    for z in (-0.27, 0.27):
        for dz in (-0.007, 0.007):
            p.boru([((R1 * 0.965 + 0.0065) * math.cos(TAU * k / 30), (R1 * 0.965 + 0.0065) * 0.94 * math.sin(TAU * k / 30), z + dz + 0.003 * math.sin(TAU * k / 30)) for k in range(31)], 0.0068, i_, n=5)
        p.kure(0.016, i_, (1.2, 0.9, 1.0), n=10, donusum=T(0, -(R1 * 0.965) * 0.94 - 0.008, z))
        for x in (-1, 1):
            p.boru([(0, -0.145, z), (x * 0.03, -0.152, z - 0.018), (x * 0.036, -0.148, z - 0.07)], [0.006, 0.0055, 0.003], i_, n=6)
    rn = random.Random(5)
    for uc in (-1, 1):
        for k in range(38):
            A, r = rn.random() * TAU, rn.uniform(R0, R1)
            x, y = r * math.cos(A), r * math.sin(A) * 0.94
            p.boru([(x, y, uc * (B - 0.01)), (x * 1.02, y * 1.02, uc * (B + rn.uniform(0.008, 0.03)))], [0.0022, 0.0009], h, n=3)
    return p


def _govde(ad, L, r0, r1, kabuk, odun, budak, egri, el, n=22, adim=26, tohum=2, capuc=0.004):
    """Yatık kütük / direk: eksen Z, uçları kesik (yaş halkası boyalı), budaklı"""
    p = Parca(ad)
    k = p.m("kabuk", **kabuk)
    o = p.m("odun", **odun)
    hal = p.m("halka", taban="#9c7444", koyu="#7a5830", acik="#b48c58", golge=0.2)
    def eks(t):
        return Vector((egri * noise.noise(Vector((t * 2.2, tohum * 3.1, 0))), egri * noise.noise(Vector((t * 2.2, tohum * 5.7, 1))), 0))
    def yr(t, A):
        r = r0 + (r1 - r0) * t
        r *= 1.0 + el * noise.noise(Vector((math.cos(A) * 1.5, math.sin(A) * 1.5, t * L * 3.2 + tohum)))
        r *= 1.0 + el * 0.75 * noise.noise(Vector((math.cos(A) * 5.5, math.sin(A) * 5.5, t * L * 1.6 + 4)))
        for bt, bA, bk in budak:
            da = math.atan2(math.sin(A - bA), math.cos(A - bA))
            r += r0 * bk * math.exp(-((t - bt) * L / (r0 * 0.42)) ** 2 - (da / 0.42) ** 2)
        return r
    def f(u, v):
        A = TAU * v
        c = eks(u)
        r = yr(u, A)
        return (c.x + r * math.cos(A), c.y + r * math.sin(A), (u - 0.5) * L)
    p.yuzey(f, adim, n, k)
    for u, isr in ((0.0, -1), (1.0, 1)):
        c = eks(u)
        def g(q, v, u=u, isr=isr, c=c):
            A = TAU * v * isr
            r = yr(u, A)
            rr = r * (1.0 - q)
            z = (u - 0.5) * L + isr * (capuc * min(1.0, q / 0.12) + 0.0012 * noise.noise(Vector((rr * 60 * math.cos(A), rr * 60 * math.sin(A), 1))))
            return (c.x + rr * math.cos(A), c.y + rr * math.sin(A), z)
        p.yuzey(g, 7, n, o)
        for q in (0.24, 0.42, 0.6, 0.76, 0.9):
            R_ = r0 + (r1 - r0) * u
            p.halka(R_ * q * 0.97, R_ * 0.009, hal, n=18, m=4, donusum=T(c.x, c.y, (u - 0.5) * L + isr * (capuc + 0.0004)), oval=0.96)
    return p


def kutuk():
    """Kızak kütüğü (1,6 m, çap 44 cm): kabuklu, budaklı, uçlarında yaş halkaları. Eksen Z, kök ortada"""
    return _govde("kutuk", 1.6, 0.218, 0.205, dict(taban="#7a5a3a", koyu="#46301d", acik="#a5825a", damar=(26, 26, 4), leke=7, golge=0.75),
                  dict(taban="#d0a467", koyu="#a87c44", acik="#e8c890", leke=16), [(0.24, 0.9, 0.22), (0.62, 3.7, 0.2), (0.8, 5.4, 0.16)], 0.02, 0.085, n=30, adim=30)


def direk():
    """Lağım direği (2 m, çap 16 cm): kabuğu soyulmuş, baltayla düzeltilmiş. Eksen Z, kök ortada"""
    return _govde("direk", 2.0, 0.082, 0.074, dict(taban="#a57c4c", koyu="#765330", acik="#c89f6b", damar=(60, 60, 5), leke=8, golge=0.6),
                  dict(taban="#d6b078", koyu="#b28a50", acik="#eccf98", leke=16), [(0.3, 2.2, 0.16), (0.7, 5.0, 0.14)], 0.014, 0.06, n=18, adim=30, tohum=6, capuc=0.003)


def catal_sirik():
    """Merdiven iten çatal sırık (2,5 m): elle yontulmuş sap, demir kovan, iki eğri çatal kolu. Kök elde (z 0), uç +Z"""
    p = Parca("catal_sirik")
    a, d, k = p.m("ahsap", **AHSAP), p.m("demir", **DEMIR), p.m("kararmis", **dict(AHSAP, taban="#5c4029", koyu="#3a2718", acik="#7c5a3c"))
    _sirik(p, 0.16, 2.08, 0.034, a, egri=0.006, n=14, adim=20)
    _sirik(p, -0.24, 0.165, 0.0355, k, egri=0.002, n=14, adim=6)
    p.torna([(0.0, -0.256), (0.02, -0.254), (0.034, -0.244), (0.0365, -0.23), (0.0352, -0.2)], k, n=16)
    p.torna([(0.0352, 1.94), (0.0385, 1.945), (0.0388, 2.05), (0.034, 2.1), (0.024, 2.125), (0.0, 2.13)], d, n=20)
    for z in (1.955, 2.04):
        p.halka(0.0385, 0.0048, d, n=22, m=6, donusum=T(0, 0, z))
    for x in (-1, 1):
        yol = [(x * q, 0, z) for q, z in ((0.0, 2.085), (0.035, 2.11), (0.075, 2.145), (0.1, 2.2), (0.108, 2.27), (0.104, 2.34), (0.094, 2.41))]
        p.boru(yol, [0.017, 0.018, 0.0175, 0.016, 0.0145, 0.011, 0.002], d, n=10, basik=0.72)
    for A in (0.6, 0.6 + math.pi):
        p.kure(0.0068, d, (1, 1, 1), n=8, donusum=T(0.0385 * math.cos(A), 0.0385 * math.sin(A), 1.998))
    return p


def mum_tabagi():
    """Pirinç tabaklı mum: kenarı kıvrık tabak, parmak halkası, yuva, akmış balmumu, kara fitil. Kök tabakta (z 0); alev oyunda"""
    p = Parca("mum_tabagi")
    m, w, f = p.m("pirinc", **PIRINC), p.m("balmumu", taban="#f0e2be", koyu="#d6bd86", acik="#fff6de", golge=0.35, kenar=0.25, leke=14), p.m("fitil", taban="#1d1815", koyu="#0c0a09", acik="#4a382c", golge=0.1)
    p.torna([(0.0, -0.007), (0.034, -0.007), (0.05, -0.005), (0.064, 0.001), (0.0712, 0.0095), (0.0735, 0.0125), (0.0722, 0.0142), (0.069, 0.012), (0.061, 0.0045), (0.049, 0.0), (0.03, -0.0012), (0.027, 0.0)], m, n=34, kapak=False)
    p.torna([(0.03, -0.0015), (0.0285, 0.003), (0.0268, 0.02), (0.0288, 0.0245), (0.0272, 0.0262), (0.0235, 0.025), (0.0, 0.0245)], m, n=26, kapak=False)
    p.halka(0.017, 0.0032, m, n=22, m=8, donusum=T(0.0855, 0, 0.006) @ R("X", 90) @ Matrix.Diagonal((1.0, 1.15, 1.2, 1)))
    p.levha([(0.055, 0.008), (0.062, 0.0145), (0.084, 0.0215), (0.098, 0.0215), (0.1, 0.0265), (0.082, 0.0275), (0.058, 0.0195)], 0.016, m, pah=0.0014)
    p.torna([(0.0225, 0.02), (0.0222, 0.06), (0.0216, 0.1), (0.0208, 0.118), (0.0185, 0.1238), (0.013, 0.1222), (0.006, 0.1205), (0.0, 0.1204)], w, n=26, kapak=False, el=0.0011, tohum=4)
    rn = random.Random(8)
    for k in range(9):      # akan damlalar
        A, z1 = TAU * k / 9 + rn.uniform(-0.2, 0.2), rn.uniform(0.028, 0.085)
        r = 0.0222
        yol = [(r * 0.9 * math.cos(A), r * 0.9 * math.sin(A), 0.121), (r * math.cos(A), r * math.sin(A), 0.112), (r * 1.03 * math.cos(A + 0.05), r * 1.03 * math.sin(A + 0.05), (z1 + 0.112) / 2), (r * 1.04 * math.cos(A + 0.03), r * 1.04 * math.sin(A + 0.03), z1)]
        p.boru(yol, [0.002, 0.0032, 0.0028, 0.0046], w, n=6)
        p.kure(0.0046, w, (1, 1, 1.25), n=8, donusum=T(r * 1.04 * math.cos(A + 0.03), r * 1.04 * math.sin(A + 0.03), z1))
    p.torna([(0.036, 0.0005), (0.034, 0.0035), (0.029, 0.0055)], w, n=20, kapak=False, el=0.003, tohum=9)
    p.boru([(0, 0, 0.119), (0.0006, 0, 0.127), (0.0018, 0.0004, 0.1345)], [0.0016, 0.0015, 0.0011], f, n=6)
    return p


def pranga():
    """Bilek prangası: iki dövme demir halka (kilit dili, perçin) ve aradaki dokuz baklalı sarkık zincir. Kök ortada, eksen X"""
    p = Parca("pranga")
    d, d2 = p.m("demir", **DEMIR), p.m("pasli", **dict(DEMIR, taban="#5b4a40", koyu="#38291f", acik="#80695a"))
    for x in (-1, 1):
        prof = [(0.047, -0.02), (0.0535, -0.021), (0.0565, -0.016), (0.0572, 0.0), (0.0565, 0.016), (0.0535, 0.021), (0.047, 0.02), (0.0462, 0.0), (0.047, -0.02)]
        p.torna(prof, d, n=30, kapak=False, donusum=T(x * 0.13, 0, 0) @ R("Y", 90), el=0.0012, tohum=3 + x)
        p.kutu((0.03, 0.02, 0.017), d2, pah=0.003, donusum=T(x * 0.13, 0, -0.062))       # kilit dili
        for q in (-0.009, 0.009):
            p.kure(0.0042, d, (1, 1, 1), n=8, donusum=T(x * 0.13 + q, -0.0105, -0.062))
        p.kutu((0.024, 0.012, 0.014), d2, pah=0.003, donusum=T(x * 0.13, 0, 0.0605))
        p.halka(0.0098, 0.003, d2, n=14, m=6, donusum=T(x * 0.104, 0, -0.012) @ R("X", 90))
    N = 9
    P = [Vector((-0.098 + 0.196 * k / (N - 1), 0, -0.018 - 0.05 * math.sin(math.pi * k / (N - 1)))) for k in range(N)]
    for k in range(N):
        t = (P[min(k + 1, N - 1)] - P[max(k - 1, 0)]).normalized()
        ac = math.degrees(math.atan2(-t.z, t.x))
        p.halka(0.0172, 0.0034, d2 if k % 2 else d, n=16, m=6, oval=0.58, donusum=T(*P[k]) @ R("Y", ac) @ R("X", 90 if k % 2 else 12))
    return p


def cali_demeti():
    """Hendek için çalı demeti (1,3 m): kırk kadar eğri dal, uçlarda ince çatallar ve kuru yaprak, iki söğüt bağı. Eksen Z, kök ortada"""
    p = Parca("cali_demeti")
    m = [p.m("dal", taban="#76552f", koyu="#452f1a", acik="#a37d4e", damar=(60, 60, 8)), p.m("dal2", taban="#8d6e40", koyu="#5a4224", acik="#b99762", damar=(60, 60, 8)), p.m("dal3", taban="#5d4a30", koyu="#36281a", acik="#836a48")]
    y, b_ = p.m("yaprak", taban="#8a7a3c", koyu="#5a4e22", acik="#b5a45c"), p.m("bag", taban="#a98d58", koyu="#725a32", acik="#ceb27c", damar=(20, 20, 200))
    rn = random.Random(38)
    for k in range(44):
        A, rr = TAU * k * 0.381966, 0.125 * math.sqrt((k + 0.5) / 44)
        L0, L1 = -0.62 + rn.uniform(-0.05, 0.07), 0.58 + rn.uniform(-0.12, 0.12)
        yol = []
        for i in range(6):
            t = i / 5
            z = L0 + (L1 - L0) * t
            ac = 1.0 + 0.55 * max(0.0, (abs(z) - 0.3) / 0.32) ** 1.4
            B = A + 0.35 * noise.noise(Vector((k * 1.3, t * 2.3, 0)))
            yol.append((rr * ac * math.cos(B) + 0.012 * noise.noise(Vector((k, t * 4, 2))), rr * ac * math.sin(B) + 0.012 * noise.noise(Vector((k, t * 4, 7))), z))
        r0 = rn.uniform(0.0085, 0.0165)
        if rn.random() < 0.35:
            yol.reverse()
        p.boru(yol, [r0 * q for q in (1.0, 0.97, 0.9, 0.8, 0.62, 0.3)], m[k % 3], n=6, el=0.15, tohum=k)
        if k % 2 == 0:
            q, e = Vector(yol[-2]), (Vector(yol[-1]) - Vector(yol[-2])).normalized()
            for s_ in (-1, 1):
                yan = Vector((rn.uniform(-1, 1), rn.uniform(-1, 1), 0)).normalized() * 0.05 * s_
                uc = q + e * rn.uniform(0.09, 0.17) + yan
                p.boru([q, (q + uc) / 2 + e * 0.02, uc], [r0 * 0.4, r0 * 0.3, r0 * 0.12], m[(k + 1) % 3], n=4)
                if k % 4 == 0:
                    M = Matrix.Translation(uc) @ Matrix.Rotation(rn.random() * TAU, 4, "Z") @ Matrix.Rotation(rn.uniform(0.3, 1.2), 4, "X")
                    p.yuzey(lambda u, v: ((v - 0.5) * 0.026 * math.sin(math.pi * min(1, u * 0.92 + 0.08)), 0.006 * math.sin(3 * u), 0.05 * u), 4, 2, y, kal=0.0008, donusum=M)
    for z in (-0.27, 0.27):
        for dz in (-0.012, 0.0, 0.012):
            p.boru([(0.137 * math.cos(TAU * j / 24) * (1 + 0.03 * noise.noise(Vector((j, z, 0)))), 0.137 * math.sin(TAU * j / 24), z + dz + 0.006 * math.sin(TAU * j / 24 + dz * 90)) for j in range(25)], 0.0065, b_, n=6)
        p.boru([(0.0, -0.139, z), (0.022, -0.158, z + 0.014), (0.05, -0.15, z + 0.036)], [0.007, 0.006, 0.0025], b_, n=6)
        p.boru([(0.0, -0.139, z), (-0.018, -0.159, z - 0.01), (-0.04, -0.156, z - 0.032)], [0.007, 0.006, 0.0025], b_, n=6)
    return p


def kum_kovasi():
    """Yangın kovası: kovanın içi kum"""
    return kova("kum_kovasi", dict(taban="#d2b476", koyu="#a98a4c", acik="#ecd6a2", leke=40, kenar=0.0, golge=0.4))


def bos_kova():
    """Boş kova: ıslak koyu dip"""
    return kova("bos_kova", dict(taban="#3b281a", koyu="#22160e", acik="#553c28", leke=6, kenar=0.0, golge=0.6), seviye=-0.312)


def _tahta_kilic(ad, egri, W, uz, balcak):
    """Talim kılıcı: tek parça gürgen; kabza deri sarılı, tahta balçak, köreltilmiş ağız. Kök kabzada, namlu +Z, ağız +/-Y"""
    p = Parca(ad)
    a, d, k = p.m("ahsap", **dict(AHSAP, taban="#a57a48", koyu="#74512c", acik="#cba36c", damar=(70, 70, 6))), p.m("deri", taban="#5e3a24", koyu="#3a2114", acik="#865a3a", damar=(20, 20, 240)), p.m("balcak", **dict(AHSAP, taban="#7d5732", koyu="#52371f", acik="#a57b4e"))
    def f(u, v):
        t = u
        z = 0.07 + uz * t
        y0 = -egri * t * t      # Godot +Z = Blender -Y: namlu eskisi gibi öne kıvrılır
        w = W * (1.0 - 0.12 * t) * (1.0 + (0.28 * math.exp(-((t - 0.8) / 0.12) ** 2) if egri else 0.0))
        uc = min(1.0, max(0.0, (1.0 - t) / 0.07))
        w *= math.sqrt(max(0.0, 1 - (1 - uc) ** 2)) * 0.92 + 0.08 * (uc > 0) + 1e-4
        A = TAU * v
        c, s_ = math.cos(A), math.sin(A)
        return (0.0085 * (1 - 0.25 * t) * math.copysign(abs(s_) ** 0.8, s_) * (0.35 + 0.65 * uc), y0 + w * 0.5 * math.copysign(abs(c) ** 0.85, c), z)
    p.yuzey(f, 34, 16, a)
    p.torna([(0.0, -0.105), (0.0185, -0.1), (0.0195, -0.06), (0.0175, -0.02), (0.0195, 0.03), (0.0185, 0.062), (0.0, 0.066)], d, n=16, kapak=False, donusum=Matrix.Diagonal((0.86, 1.12, 1, 1)))
    yol = [(0.0172 * math.cos(TAU * j / 10), 0.0222 * math.sin(TAU * j / 10), -0.093 + 0.145 * j / 90) for j in range(91)]
    p.boru(yol, 0.0024, d, n=4)
    p.kure(0.0285, k, (0.8, 1.0, 0.85), n=16, donusum=T(0, 0, -0.116))
    B = balcak / 2
    p.boru([(0, y * B, 0.072 + 0.008 * (y * y) * (1 if egri else -1)) for y in (-1, -0.94, -0.6, -0.2, 0.2, 0.6, 0.94, 1)], [0.007, 0.0125, 0.0112, 0.0135, 0.0135, 0.0112, 0.0125, 0.007], k, n=12)
    p.kutu((0.026, 0.05, 0.034), k, pah=0.006, donusum=T(0, 0, 0.074))
    return p


def tahta_kilic_egri():
    return _tahta_kilic("tahta_kilic_egri", 0.14, 0.046, 0.8, 0.16)


def tahta_kilic_duz():
    return _tahta_kilic("tahta_kilic_duz", 0.0, 0.05, 0.8, 0.24)


def halat_duz():
    """Gergin yelken halatı (1,8 m, çap 2,6 cm): üç bükümlü kendir, ucu bağlı. Kök elde (z 0), +Z"""
    p = Parca("halat_duz")
    k, b_ = p.m("kendir", taban="#bfa06a", koyu="#86683a", acik="#e2c994", damar=(40, 40, 160), golge=0.8), p.m("baglama", taban="#7a5c36", koyu="#50391e", acik="#a08054", damar=(20, 20, 300))
    for q in range(3):
        yol = [(0.0066 * math.cos(TAU * (q / 3 + z / 0.085)), 0.0066 * math.sin(TAU * (q / 3 + z / 0.085)), z) for z in [-0.12 + 1.92 * j / 150 for j in range(151)]]
        p.boru(yol, 0.0068, k, n=6, tohum=q)
    p.boru([(0.0138 * math.cos(TAU * j / 10), 0.0138 * math.sin(TAU * j / 10), -0.112 + 0.026 * j / 60) for j in range(61)], 0.0023, b_, n=4)
    rn = random.Random(3)
    for q in range(16):
        A, r = rn.random() * TAU, 0.009 * rn.random()
        p.boru([(r * math.cos(A), r * math.sin(A), -0.118), (r * 1.5 * math.cos(A), r * 1.5 * math.sin(A), -0.14), (r * 1.9 * math.cos(A), r * 1.9 * math.sin(A), -0.155 - rn.random() * 0.012)], [0.0026, 0.0022, 0.0006], k, n=4)
    return p


def balyoz_sap():
    """Kazık balyozunun sapı (1 m): kök ortada, eksen Z (oyunda boyu ayarlanır)"""
    p = Parca("balyoz_sap")
    a, k = p.m("ahsap", **AHSAP), p.m("kararmis", **dict(AHSAP, taban="#5c4029", koyu="#3a2718", acik="#7c5a3c"))
    _sirik(p, -0.2, 0.5, 0.0172, a, egri=0.002, n=14, adim=14)
    _sirik(p, -0.485, -0.195, 0.0182, k, egri=0.001, n=14, adim=6)
    p.torna([(0.0, -0.5), (0.013, -0.499), (0.0212, -0.492), (0.0215, -0.48), (0.0186, -0.465)], k, n=16)
    return p


def balyoz_bas():
    """Kazık balyozunun başı (18x12 cm): karaağaç takoz, iki demir çember, ezilmiş alınlar, sap ucunda kama. Eksen X, kök ortada"""
    p = Parca("balyoz_bas")
    a, o, d = p.m("ahsap", **dict(AHSAP, taban="#8f6c44", koyu="#5e4326", acik="#b8925f", damar=(5, 55, 55))), p.m("alin", taban="#b98f58", koyu="#8a6536", acik="#d8b27c", leke=22), p.m("demir", **DEMIR)
    Y = R("Y", 90)
    p.torna([(0.052, -0.088), (0.0575, -0.08), (0.0605, -0.05), (0.0612, 0.0), (0.0605, 0.05), (0.0575, 0.08), (0.052, 0.088)], a, n=28, kapak=False, donusum=Y, el=0.0016)
    for s_ in (-1, 1):
        prof = [(0.0523, 0.0875), (0.045, 0.0915), (0.03, 0.0925), (0.015, 0.0918), (0.0, 0.0922)]
        p.torna([(r, z * s_) for r, z in (prof if s_ > 0 else prof[::-1])], o, n=28, kapak=False, donusum=Y, el=0.0014, tohum=5 + s_)
        for j in range(18):
            A = TAU * j / 18
            p.boru([(s_ * 0.086, 0.0535 * math.cos(A), 0.0535 * math.sin(A)), (s_ * 0.0935, 0.0565 * math.cos(A + 0.05), 0.0565 * math.sin(A + 0.05))], [0.0045, 0.0018], o, n=4)
        p.torna([(0.0592, -0.011), (0.0632, -0.0105), (0.0642, 0.0), (0.0632, 0.0105), (0.0592, 0.011)], d, n=30, kapak=False, donusum=T(s_ * 0.062, 0, 0) @ Y)
    p.torna([(0.018, 0.045), (0.0178, 0.0685), (0.0145, 0.0725), (0.0, 0.0735)], o, n=16, kapak=False)
    p.kutu((0.006, 0.026, 0.01), d, pah=0.0015, donusum=T(0, 0, 0.0735))
    return p


def sancak_sarili():
    """Direğine sarılı küçük sancak (60 cm): yontma direk, kat kat kırmızı bez, altın saçak, iki şerit bağ, pirinç alem. Eksen Z, kök ortada"""
    p = Parca("sancak_sarili")
    a, k, k2, s_, m = p.m("ahsap", **AHSAP), p.m("bez", taban="#b3262d", koyu="#701318", acik="#d8484a", damar=(6, 6, 60)), p.m("bez2", taban="#8f1c23", koyu="#560e13", acik="#b5343a"), p.m("sirma", **ALTIN), p.m("alem", **PIRINC)
    _sirik(p, -0.3, 0.29, 0.0115, a, egri=0.0016, n=10, adim=12)
    def f(u, v):
        A = TAU * 3.2 * u
        z = 0.045 + 0.205 * v + 0.012 * u * math.sin(A * 0.5)
        r = 0.0125 + 0.0175 * u
        r *= 1 - 0.24 * math.exp(-((z - 0.1) / 0.017) ** 2) - 0.2 * math.exp(-((z - 0.2) / 0.017) ** 2)
        r += 0.0022 * noise.noise(Vector((A * 1.2, z * 26, 0)))
        return (r * math.cos(A), r * math.sin(A), z)
    p.yuzey(f, 74, 12, k, kal=0.0016)
    for z in (0.1, 0.2):
        for dz in (-0.004, 0.004):
            p.halka(0.0243, 0.0032, k2, n=18, m=5, donusum=T(0, 0, z + dz))
        p.boru([(0, -0.024, z), (0.008, -0.031, z - 0.02), (0.006, -0.029, z - 0.045)], [0.0045, 0.004, 0.002], k2, n=6)
    rn = random.Random(2)
    for j in range(40):
        A = TAU * j / 40
        r = 0.0285 + 0.001 * math.sin(3 * A)
        p.boru([(r * math.cos(A), r * math.sin(A), 0.05), (r * 1.06 * math.cos(A), r * 1.06 * math.sin(A), 0.05 - rn.uniform(0.014, 0.021))], [0.0021, 0.0011], s_, n=4)
    p.torna([(0.0128, 0.284), (0.0135, 0.29), (0.0105, 0.298), (0.0145, 0.307), (0.0165, 0.317), (0.0125, 0.328), (0.0062, 0.34), (0.0022, 0.358), (0.0, 0.362)], m, n=18)
    return p


def barut_boynuzu():
    """Barut boynuzu (birim boy: oyunda gerçek boya ölçeklenir): eğri sığır boynuzu, tahta kapak, pirinç bilezik ve oluk. Kök kapakta, uç +Z"""
    p = Parca("barut_boynuzu")
    b_, t_, m = p.m("boynuz", taban="#c9a873", koyu="#6b4a2a", acik="#ecd8ac", damar=(30, 30, 2), golge=0.35), p.m("tahta", **AHSAP), p.m("pirinc", **PIRINC)
    yol, rs = [], []
    for j in range(20):
        t = j / 19
        yol.append((0.0, 0.055 * math.sin(math.pi * t) - 0.0, 0.03 + 0.83 * t))
        rs.append(0.0405 * (1 - t) ** 0.8 + 0.0105)
    p.boru(yol, rs, b_, n=18, el=0.05)
    p.torna([(0.0, -0.05), (0.02, -0.045), (0.036, -0.02), (0.045, 0.02), (0.0465, 0.06), (0.044, 0.075)], t_, n=20)
    for z, r in ((0.075, 0.0475), (0.105, 0.0465)):
        p.halka(r, 0.0042, m, n=24, m=6, donusum=T(0, 0.004, z) @ Matrix.Diagonal((1, 1, 2.2, 1)))
    p.torna([(0.0125, 0.84), (0.0165, 0.85), (0.0165, 0.875), (0.0105, 0.89), (0.0095, 0.965), (0.0125, 0.98), (0.0118, 0.99), (0.0, 0.985)], m, n=16)
    for z, y in ((0.2, 0.076), (0.66, 0.062)):
        p.halka(0.014, 0.0038, m, n=14, m=6, donusum=T(0, y + 0.012, z) @ R("Y", 90) @ Matrix.Diagonal((2.0, 1, 1, 1)))
    return p


def tufek_harbisi():
    """Fitilli tüfeğin harbisi (50 cm): dişbudak çubuk, pirinç kovanlı demir baş. Kök ortada, baş +Z"""
    p = Parca("tufek_harbisi")
    a, d, m = p.m("ahsap", **dict(AHSAP, taban="#8f6a40", koyu="#5f4326", acik="#b98f5e")), p.m("demir", **DEMIR), p.m("pirinc", **PIRINC)
    _sirik(p, -0.247, 0.226, 0.0058, a, egri=0.0008, n=10, adim=12)
    p.torna([(0.0, -0.252), (0.0045, -0.251), (0.0066, -0.246), (0.006, -0.236)], a, n=12)
    p.torna([(0.0062, 0.206), (0.0072, 0.208), (0.0072, 0.224), (0.0064, 0.226)], m, n=16, kapak=False)
    p.torna([(0.0062, 0.224), (0.0086, 0.229), (0.0102, 0.238), (0.0104, 0.247), (0.0088, 0.2515), (0.005, 0.2505), (0.0, 0.249)], d, n=16)
    return p


def sarap_sisesi():
    """Cenevizlinin şarabı (30 cm): üflenmiş yeşil cam, yuvarlak gövdeye sepet örgüsü, uzun boyun, bez sarılı mantar, boyunda sicim.
    Kök boyunda (el orada), gövde altta"""
    p = Parca("sarap_sisesi")
    c, h, m, b, i = (p.m("cam", taban="#3f6236", koyu="#20391f", acik="#7fa862", kenar_renk="#cfe6b0", kenar=0.7, leke=5),
                     p.m("hasir", taban="#c39a58", koyu="#7f5c2c", acik="#e6c584", damar=(60, 60, 20), golge=0.85),
                     p.m("mantar", taban="#a87c4c", koyu="#6f4c2a", acik="#cda06a", leke=26),
                     p.m("bez", taban="#d8c9a6", koyu="#a8956c", acik="#f0e6cc", leke=18), p.m("sicim", taban="#8c6a3e", koyu="#5a4124", acik="#b8935c", leke=30))
    p.torna([(0.0, -0.205), (0.03, -0.207), (0.052, -0.2), (0.066, -0.178), (0.0705, -0.15), (0.066, -0.12), (0.052, -0.094), (0.034, -0.074), (0.021, -0.052), (0.0162, -0.028),
             (0.0148, 0.01), (0.0145, 0.045), (0.0162, 0.05), (0.0192, 0.053), (0.0192, 0.06), (0.0158, 0.063), (0.0135, 0.062)], c, n=30, el=0.0006, kapak=False)
    # örgü: dikey çubuklar arasından bir üstten bir alttan geçen yatay saz sıraları
    pz = [(0.05, -0.2035), (0.0665, -0.18), (0.0715, -0.15), (0.0675, -0.122), (0.055, -0.098)]
    ri = lambda z: float(np.interp(z, [q[1] for q in pz], [q[0] for q in pz]))
    n = 17
    for q in range(n):
        A = TAU * q / n
        p.boru([((ri(z) + 0.0022) * math.cos(A), (ri(z) + 0.0022) * math.sin(A), z) for z in np.linspace(-0.203, -0.099, 7)], 0.0021, h, n=5)
    for k in range(15):
        z = -0.2 + k * 0.0072
        yol = []
        for w in range(n * 2 + 1):
            A = TAU * w / (2 * n)
            r = ri(z) + 0.0024 + (0.0021 if (w // 2 + k) % 2 else -0.0008) * (1 if w % 2 == 0 else 0.35)
            yol.append((r * math.cos(A), r * math.sin(A), z + 0.0006 * math.sin(3 * A + k)))
        p.boru(yol, 0.0031, h, n=5, basik=0.8)
    p.halka(0.054, 0.0044, h, n=30, m=6, donusum=T(z=-0.095))
    p.halka(0.05, 0.005, h, n=30, m=6, donusum=T(z=-0.2045))
    p.torna([(0.0, 0.056), (0.0132, 0.057), (0.0136, 0.074), (0.0118, 0.08), (0.0, 0.081)], m, n=18, el=0.0008, kapak=False)
    def bez(u, v):
        A = TAU * v
        r = 0.0145 + 0.0062 * u + 0.0022 * u * math.sin(7 * A) + 0.0012 * u * math.sin(11 * A + 1)
        return (r * math.cos(A), r * math.sin(A), 0.082 - 0.044 * u + 0.003 * u * math.sin(4 * A))
    p.yuzey(bez, 8, 42, b, kal=0.0009)
    p.torna([(0.0148, 0.081), (0.0126, 0.0848), (0.007, 0.0868), (0.0, 0.0872)], b, n=26, el=0.0008, kapak=False)
    for z in (0.0605, 0.0628, 0.065):
        p.halka(0.0178, 0.0012, i, n=22, m=5, donusum=T(z=z))
    p.boru([(0.0178, 0.0, 0.0628), (0.024, 0.003, 0.058), (0.026, 0.005, 0.046), (0.0245, 0.006, 0.036)], 0.0011, i, n=5)
    p.boru([(0.0178, 0.0, 0.0628), (0.0235, -0.004, 0.0605), (0.0275, -0.007, 0.052), (0.028, -0.008, 0.043)], 0.0011, i, n=5)
    return p


def takoz():
    """Taşçının takozu (60 x 28 cm, 22 cm yüksek): baltayla yontulmuş meşe kama, uçta yıl halkası, sırtta demir kuşak, kenarları ezik.
    Kama ucu +X, taban -0,11, kök ortada"""
    p = Parca("takoz")
    o, d = p.m("odun", taban="#8a6138", koyu="#553920", acik="#b88a56", damar=(7, 60, 60), kenar_renk="#d8b07a", kenar=0.75, golge=0.7), p.m("demir", **DEMIR)
    def yan(u, v):
        # u: boy (geriden uca), v: çevre. Kesit yamuk: sırt yüksek, uç 2 cm
        x = -0.3 + 0.6 * u
        yk = 0.22 * (1 - u) ** 0.92 + 0.022 + 0.004 * noise.noise(Vector((u * 9, 1, 0)))
        en = 0.14 - 0.008 * u
        k = (v % 1.0) * 4
        q, t = int(k) % 4, k - int(k)
        kose = [(-1, 0), (1, 0), (1, 1), (-1, 1)]
        a, b = kose[q], kose[(q + 1) % 4]
        y, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        pah = 1 - 0.055 * (abs(2 * t - 1) ** 10)
        z = 0.5 + (z - 0.5) * pah
        n = noise.noise(Vector((x * 11, y * 2.1, z * 3.3 + q * 5))) * 0.0055 + 0.0035 * abs(math.sin(x * 34 + q * 2 + y)) * (0.4 if q == 0 else 1.0)
        return (x, y * pah * (en + n), -0.11 + max(0.0, z * (yk + (n if q != 0 else 0.0))))
    p.yuzey(yan, 34, 40, o)
    for u, yon in ((0.0, 1), (1.0, -1)):
        def kapak(r, v, u=u):
            q = Vector(yan(u, v))
            c = Vector((q.x, 0, -0.11 + (0.121 if u == 0 else 0.011)))
            f = c.lerp(q, r)
            f.x += (-0.004 if u == 0 else 0.004) * (1 - r * r) + (0.0022 * math.sin(r * 46) if u == 0 else 0)
            return f
        p.yuzey(kapak, 12, 40, o)
    for x in (-0.235, -0.19):
        u = (x + 0.3) / 0.6
        yol = [Vector(yan(u, j / 40)) for j in range(41)]
        c = Vector((x, 0, -0.11 + 0.5 * (0.22 * (1 - u) + 0.022)))
        p.boru([c + (q - c) * 1.018 for q in yol], 0.0042, d, n=6)
    for y in (-0.06, 0.05):
        p.kure(0.011, d, (1, 1, 0.45), n=12, donusum=T(-0.212, y, 0.106))
    return p


def _kablo(p, k=6):
    """Noktalardan geçen yumuşak eğri (Catmull-Rom)"""
    p = [Vector(q) for q in p]
    q = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    o = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for w in range(k):
            t = w / k
            o.append(0.5 * (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t ** 3))
    return o + [p[-1]]


ZAMAN_CELIK = dict(taban="#9aa3ad", koyu="#5f6873", acik="#cfd6dc", kenar_renk="#f2f6f8", kenar=0.8, leke=8)


def zaman_halkasi():
    """Zamanatör'ün halkası (çap 44 cm): çamaşır makinesi kazanından kesilmiş çelik çember, bakır sargılar, sarı bantlı ek kutusu, kopuk kablo
    ucu, vidalar. Düzlem XY; kök çemberin merkezinde"""
    p = Parca("zaman_halkasi")
    c, k, b, s, kr = (p.m("celik", **ZAMAN_CELIK), p.m("bakir", taban="#c0713a", koyu="#7a3f1c", acik="#e8a066", kenar=0.6, leke=20, cizgi=("#7a3f1c", "Z", 260.0, 0.3)),
                      p.m("bant", taban="#e0b53a", koyu="#a87f1c", acik="#f6d970", leke=14), p.m("siyah", taban="#26282e", koyu="#121318", acik="#4a4e58", leke=10),
                      p.m("kirmizi", taban="#b8342a", koyu="#7a1d18", acik="#e0685a"))
    # C kesitli çember
    RH = 0.2
    kes = [(-0.021, -0.017), (-0.018, -0.02), (0.018, -0.02), (0.021, -0.017), (0.021, -0.013), (0.016, -0.0125), (0.0155, -0.004), (0.0155, 0.004), (0.016, 0.0125), (0.021, 0.013), (0.021, 0.017), (0.018, 0.02), (-0.018, 0.02), (-0.021, 0.017)]
    n = len(kes)
    def cember(u, v):
        A = TAU * u
        q = v * n
        i = int(q) % n
        t = q - int(q)
        a, d = kes[i], kes[(i + 1) % n]
        r = RH + a[0] + (d[0] - a[0]) * t
        return (r * math.cos(A), r * math.sin(A), a[1] + (d[1] - a[1]) * t)
    p.yuzey(cember, 56, n, c)
    for q in range(6):                                   # bakır sargılar
        A0 = TAU * (q + 0.5) / 6
        for w in range(9):
            A = A0 + (w - 4) * 0.021
            M = Matrix.Rotation(A, 4, "Z") @ T(x=RH) @ R("X", 90)
            p.halka(0.0245, 0.0021, k, n=14, m=5, donusum=M)
    for q in range(66):                                  # tamburun delikleri (dış ve iç yüz)
        if abs(((q / 66 * 6) % 1.0) - 0.5) < 0.2 or q in (0, 1, 2, 64, 65):
            continue
        for yuz, rr in ((1, RH + 0.0156), (-1, RH - 0.0208)):
            for z in ((-0.006, 0.006) if yuz > 0 else (-0.009, 0.0, 0.009)):
                M = Matrix.Rotation(TAU * (q + (0.5 if z > 0.001 else 0)) / 66, 4, "Z") @ T(x=rr, z=z) @ R("Y", 90 * yuz)
                p.torna([(0.0029, -0.0004), (0.0027, 0.0005), (0.0, 0.0005)], s, n=7, donusum=M, kapak=False)
    for q in range(6):                                   # vida başları
        A = TAU * q / 6 + 0.16
        p.torna([(0.0, 0.0), (0.0062, 0.0), (0.006, 0.0032), (0.0, 0.0044)], s, n=6, donusum=T(RH * math.cos(A), RH * math.sin(A), 0.0198))
    M = T(RH, 0, 0)
    p.kutu((0.064, 0.085, 0.056), s, pah=0.006, donusum=M)
    p.kutu((0.067, 0.03, 0.059), b, pah=0.004, donusum=M @ T(y=-0.014))
    p.kutu((0.0665, 0.016, 0.0585), b, pah=0.004, donusum=M @ T(y=0.026) @ R("Z", 6))
    p.boru(_kablo([(RH + 0.03, 0.01, 0.006), (RH + 0.052, 0.018, 0.012), (RH + 0.062, 0.042, 0.004), (RH + 0.054, 0.066, -0.01)]), 0.0042, kr, n=8)
    p.boru(_kablo([(RH + 0.03, -0.004, -0.008), (RH + 0.05, -0.012, -0.012), (RH + 0.06, -0.034, -0.004), (RH + 0.049, -0.055, 0.006)]), 0.0042, s, n=8)
    for x, y, z, e in ((RH + 0.054, 0.066, -0.01, 1), (RH + 0.049, -0.055, 0.006, -1)):
        for w in range(4):
            p.boru([(x, y, z), (x - 0.003 + 0.003 * w, y + e * 0.012, z - 0.004 + 0.003 * (w % 2))], 0.0009, k, n=4)
    return p


def zaman_paneli():
    """Zamanatör'ün kumanda paneli (34 x 22 x 7 cm): pahlı boyalı sac kutu, çukur ekranda ışıyan rakamlar (14:53), sıra düğmeler, ayar düğmesi,
    anahtarlar, bant yaması, arkadan sarkan kablo. Yüz +Z, üst +Y (Blender), kök ortada"""
    p = Parca("zaman_paneli")
    g, s, e, i, b, c, kr, ye = (p.m("govde", taban="#4a5361", koyu="#2b313b", acik="#6f7a8a", kenar_renk="#b9c2cc", kenar=0.85, leke=9), p.m("siyah", taban="#1b1d22", koyu="#0c0d10", acik="#363a44"),
                         p.m("ekran", taban="#0f2019", koyu="#08120e", acik="#1c3a2d", kenar=0.0), p.m("isik", taban="#6ff2c8", isik=1.1), p.m("bant", taban="#e0b53a", koyu="#a87f1c", acik="#f6d970", leke=14),
                         p.m("celik", **ZAMAN_CELIK), p.m("kirmizi", taban="#c23b2e", koyu="#7a1d18", acik="#ea7564"), p.m("fildisi", taban="#e6dcc2", koyu="#b3a684", acik="#fbf5e4"))
    p.kutu((0.34, 0.22, 0.058), g, pah=0.012, seg=4, donusum=T(z=-0.006))
    p.kutu((0.322, 0.2, 0.008), g, pah=0.004, donusum=T(z=0.0262))
    # ekran çerçevesi ve ekran
    M = T(-0.055, 0.045, 0.03)
    for x, y, w, h in ((0, 0.0375, 0.19, 0.013), (0, -0.0375, 0.19, 0.013), (-0.0885, 0, 0.013, 0.088), (0.0885, 0, 0.013, 0.088)):
        p.kutu((w, h, 0.014), s, pah=0.003, donusum=M @ T(x, y, 0.003))
    p.kutu((0.17, 0.068, 0.006), e, pah=0.001, donusum=M)
    seg = {"1": "bc", "4": "fgbc", "5": "afgcd", "3": "abgcd"}
    yer = dict(a=(0, 0.022, 0), g=(0, 0, 0), d=(0, -0.022, 0), f=(-0.0115, 0.011, 1), b=(0.0115, 0.011, 1), e=(-0.0115, -0.011, 1), c=(0.0115, -0.011, 1))
    for ch, x0 in (("1", -0.063), ("4", -0.026), ("5", 0.026), ("3", 0.063)):
        for q in seg[ch]:
            x, y, dik = yer[q]
            p.kutu((0.0048, 0.0185, 0.0022) if dik else (0.0185, 0.0048, 0.0022), i, pah=0.0009, seg=1, donusum=M @ T(x0 + x, y, 0.0036))
    for y in (0.009, -0.009):
        p.kure(0.0033, i, (1, 1, 0.5), n=10, donusum=M @ T(0, y, 0.0036))
    # düğmeler
    for r in range(2):
        for k in range(5):
            p.kutu((0.026, 0.02, 0.012), kr if (r, k) == (1, 4) else ye, pah=0.0035, donusum=T(-0.135 + k * 0.037, -0.035 - r * 0.031, 0.034))
    # ayar düğmesi (tırtıklı) ve göstergesi
    M = T(0.112, 0.045, 0.029)
    p.torna([(0.0, 0.0), (0.036, 0.0), (0.0355, 0.003), (0.0, 0.0034)], c, n=30, donusum=M)
    p.torna([(0.0265, 0.003), (0.0262, 0.016), (0.0235, 0.0195), (0.0, 0.0205)], s, n=30, donusum=M, kapak=False)
    for k in range(18):
        A = TAU * k / 18
        p.kutu((0.0032, 0.0032, 0.0125), s, pah=0.001, seg=1, donusum=M @ T(0.0268 * math.cos(A), 0.0268 * math.sin(A), 0.0095) @ R("Z", math.degrees(A)))
    p.kutu((0.0035, 0.018, 0.0016), ye, pah=0.0005, seg=1, donusum=M @ R("Z", -35) @ T(y=0.0125, z=0.0207))
    # iki mandal anahtar
    for x in (0.09, 0.132):
        p.torna([(0.0, 0.0), (0.0098, 0.0), (0.0092, 0.005), (0.006, 0.0062), (0.0, 0.0062)], c, n=16, donusum=T(x, -0.045, 0.029))
        p.boru([(x, -0.045, 0.034), (x, -0.041 if x < 0.1 else -0.049, 0.046), (x, -0.038 if x < 0.1 else -0.052, 0.054)], [0.0032, 0.0036, 0.0046], c, n=10)
    for x in (-0.158, 0.158):
        for y in (-0.098, 0.098):
            p.torna([(0.0, 0.0), (0.0055, 0.0), (0.005, 0.0026), (0.0, 0.0034)], c, n=12, donusum=T(x, y, 0.0235))
    p.kutu((0.05, 0.226, 0.064), b, pah=0.012, seg=4, donusum=T(0.045, 0.0, -0.006) @ R("Z", 3))
    p.boru(_kablo([(-0.1, 0.1, -0.02), (-0.1, 0.128, -0.022), (-0.075, 0.146, -0.02), (-0.045, 0.14, -0.016), (-0.036, 0.122, -0.018)]), 0.0048, s, n=8)
    return p


def zaman_anteni():
    """Zamanatör'ün anten hunisi (44 cm): teneke mutfak hunisi, üç kademeli çubuk, bakır bobin, ortasında ışıyan kırmızı lamba, altında
    somunlu taban ve bant. Ekseni Z, kök çubukta (elin yeri), huninin ağzı +Z"""
    p = Parca("zaman_anteni")
    c, k, s, i, b = (p.m("celik", **ZAMAN_CELIK), p.m("bakir", taban="#c0713a", koyu="#7a3f1c", acik="#e8a066", kenar=0.6, leke=20), p.m("siyah", taban="#26282e", koyu="#121318", acik="#4a4e58", leke=10),
                     p.m("isik", taban="#ff5a4a", isik=1.2), p.m("bant", taban="#e0b53a", koyu="#a87f1c", acik="#f6d970", leke=14))
    p.torna([(0.0, -0.13), (0.03, -0.13), (0.0325, -0.127), (0.0325, -0.117), (0.029, -0.114), (0.017, -0.112), (0.0155, -0.1), (0.0, -0.1)], s, n=26)
    p.torna([(0.0125, -0.102), (0.0125, 0.055)], c, n=20, kapak=False)
    p.torna([(0.0135, -0.03), (0.0142, -0.029), (0.0142, 0.0), (0.0135, 0.001)], b, n=20, kapak=False, el=0.0006)
    p.torna([(0.0125, 0.055), (0.0155, 0.057), (0.0155, 0.066), (0.0095, 0.069), (0.0092, 0.14), (0.0118, 0.142), (0.0118, 0.149), (0.0062, 0.152), (0.006, 0.255)], c, n=20, kapak=False)
    yol = [(0.0132 * math.cos(w * TAU / 10), 0.0132 * math.sin(w * TAU / 10), 0.072 + 0.066 * w / 90) for w in range(91)]
    p.boru(yol, 0.0026, k, n=6)
    def huni(u, v):                                      # teneke huni: dik koni, ezik yerleri var
        A = TAU * v
        r = 0.0115 + 0.0985 * u ** 1.06
        d = 0.0045 * u * noise.noise(Vector((1.8 * math.cos(A), 1.8 * math.sin(A), u * 2.4)))
        return ((r + d) * math.cos(A), (r + d) * math.sin(A), 0.15 + 0.112 * u)
    p.yuzey(huni, 10, 40, c, kal=0.0018)
    p.boru([huni(1.0, w / 40) for w in range(41)], 0.0036, c, n=6)
    p.boru([huni(0.45, w / 40) for w in range(41)], 0.0019, c, n=5)
    p.levha([(-0.006, 0.0), (0.006, 0.0), (0.005, 0.1), (-0.005, 0.1)], 0.0016, c, pah=0.0004, donusum=T(y=-0.0125, z=0.152) @ R("X", 41.5))    # kıvrık dikiş
    p.halka(0.013, 0.0022, c, n=18, m=6, donusum=T(x=0.124, z=0.262) @ R("X", 90))                                                         # askı halkası
    p.torna([(0.0062, 0.242), (0.0135, 0.246), (0.014, 0.254), (0.0105, 0.257)], s, n=20)
    p.kure(0.0165, i, (1, 1, 1.15), n=18, donusum=T(z=0.271))
    p.boru(_kablo([(0.026, 0.0, -0.121), (0.045, 0.004, -0.122), (0.056, 0.014, -0.112), (0.05, 0.03, -0.1)]), 0.004, s, n=8)
    return p


def dokum_potasi():
    """Tunç dökülen pota, demir masasında: isli kil-grafit kap, +X yanında akıtma dudağı, iki demir çember ve askılar; çemberden geriye
    (Godot +Z) uzanan sap, ucunda iki elle çevrilen T kolu. Kök kabın ortasında, sapın ekseni kökten geçer. Metal yok (sahne koyar)"""
    p = Parca("dokum_potasi")
    k = p.m("kil", taban="#5c4a40", koyu="#231a17", acik="#9a8070", leke=9, damar=(5, 5, 26), kenar=0.6, kenar_renk="#b89a86")
    d = p.m("demir", taban="#3c3b40", koyu="#1a1a1e", acik="#77767e", leke=18, kenar=0.7)
    a = p.m("ahsap", taban="#7a5634", koyu="#3e2816", acik="#a97c50", leke=10, damar=(22, 3, 3), kenar=0.5)
    pr = [(0.0, -0.21), (0.10, -0.21), (0.150, -0.205), (0.168, -0.188), (0.182, -0.15), (0.204, -0.08), (0.219, 0.0), (0.226, 0.08), (0.227, 0.14), (0.231, 0.172), (0.238, 0.186), (0.239, 0.202),
          (0.231, 0.211), (0.219, 0.209), (0.211, 0.198), (0.206, 0.17), (0.204, 0.1), (0.198, 0.0), (0.184, -0.08), (0.160, -0.15), (0.12, -0.18), (0.0, -0.185)]
    boy = [0.0]
    for i in range(1, len(pr)):
        boy.append(boy[-1] + math.hypot(pr[i][0] - pr[i - 1][0], pr[i][1] - pr[i - 1][1]))
    def kap(u, v):
        q = u * boy[-1]
        i = max(1, next((j for j in range(1, len(pr)) if boy[j] >= q - 1e-9), len(pr) - 1))
        t = (q - boy[i - 1]) / max(boy[i] - boy[i - 1], 1e-9)
        r = pr[i - 1][0] + (pr[i][0] - pr[i - 1][0]) * t
        z = pr[i - 1][1] + (pr[i][1] - pr[i - 1][1]) * t
        A = TAU * v
        fark = math.atan2(math.sin(A), math.cos(A))
        g = math.exp(-(fark / 0.23) ** 2) * max(0.0, min(1.0, (z - 0.08) / 0.12)) ** 1.6
        r2 = r + 0.036 * g + (0.0016 * math.sin(3 * A + 9 * z) + 0.0012 * math.sin(7 * A - 14 * z)) * (1.0 if r > 0.05 else r / 0.05)
        return (r2 * math.cos(A), r2 * math.sin(A), z - 0.014 * g)
    p.yuzey(kap, 60, 60, k)
    # çemberler (kabın dışını izler), dört askı, perçinler
    for z, r in ((0.045, 0.2235), (-0.115, 0.1925)):
        e = 0.0135
        egim = 0.09 if z > 0 else 0.30
        p.torna([(r - 0.004 - e * egim, z - e), (r + 0.007 - e * egim, z - e), (r + 0.009, z), (r + 0.007 + e * egim, z + e), (r - 0.004 + e * egim, z + e)], d, n=48, kapak=False)
    for q in range(6):
        A = TAU * (q + 0.5) / 6
        c, w = math.cos(A), math.sin(A)
        p.boru([(r * c, r * w, z) for r, z in ((0.236, 0.05), (0.234, 0.02), (0.222, -0.05), (0.203, -0.112), (0.199, -0.122))], 0.0095, d, n=8, basik=0.55)
        p.kure(0.0085, d, (1, 1, 1), n=8, donusum=T(0.238 * c, 0.238 * w, 0.045))
    # sap: çemberden çıkan iki kol geride birleşir (Blender -Y = Godot +Z)
    for sx in (-1, 1):
        p.boru([(sx * 0.196, -0.122, 0.044), (sx * 0.168, -0.196, 0.034), (sx * 0.10, -0.285, 0.012), (sx * 0.035, -0.352, 0.002), (sx * 0.008, -0.395, 0.0)], 0.0105, d, n=10)
    p.boru([(0, -0.372, 0), (0, -0.55, 0), (0, -0.722, 0)], 0.0135, d, n=12)
    p.torna([(0.0, -0.022), (0.02, -0.022), (0.0225, -0.015), (0.0225, 0.015), (0.02, 0.022), (0.0, 0.022)], d, n=18, donusum=T(y=-0.392) @ R("X", 90))
    # karşı yandaki kısa kulak (askı kancası)
    p.boru([(0, 0.23, 0.045), (0, 0.262, 0.045), (0, 0.276, 0.062), (0, 0.262, 0.079), (0, 0.246, 0.068)], 0.0075, d, n=8)
    # T kolu: demir çubuk, iki ucunda ahşap tutamak, uçlarda demir topuz
    p.boru([(-0.285, -0.722, 0), (0, -0.722, 0), (0.285, -0.722, 0)], 0.0105, d, n=10)
    p.torna([(0.0, -0.024), (0.0205, -0.024), (0.0225, -0.016), (0.0225, 0.016), (0.0205, 0.024), (0.0, 0.024)], d, n=16, donusum=T(y=-0.722) @ R("Y", 90))
    for sx in (-1, 1):
        p.torna([(0.0118, 0.075), (0.0165, 0.079), (0.0182, 0.10), (0.0186, 0.165), (0.0184, 0.235), (0.0166, 0.262), (0.0118, 0.266)], a, n=16, donusum=T(y=-0.722) @ R("Y", 90 * sx), el=0.0005)
        p.kure(0.0165, d, (1, 1, 1), n=12, donusum=T(sx * 0.283, -0.722, 0))
    return p


def kum_torbasi():
    """Atılan kum torbası (38 x 22 x 27 cm, X boyunca yatık): kaba keten, ağzı urganla boğulmuş ve püsküllü, dibi dikişli, ortası çökük"""
    p = Parca("kum_torbasi")
    k = p.m("keten", taban="#b89a6a", koyu="#7c6140", acik="#dcc498", leke=7, damar=(95, 95, 95), kenar=0.35, kenar_renk="#e6d2a8")
    u = p.m("urgan", taban="#8a6a3c", koyu="#523c20", acik="#b8945c", leke=20)
    pr = [(-0.192, 0.0), (-0.190, 0.35), (-0.178, 0.72), (-0.15, 0.92), (-0.10, 1.0), (-0.03, 1.02), (0.04, 0.98), (0.09, 0.84), (0.125, 0.56), (0.142, 0.27), (0.150, 0.205), (0.158, 0.26), (0.178, 0.40), (0.194, 0.47)]
    def f(a, v):
        q = a * (len(pr) - 1)
        i = min(int(q), len(pr) - 2)
        t = q - i
        t2 = t * t * (3 - 2 * t)
        x = pr[i][0] + (pr[i + 1][0] - pr[i][0]) * t
        r = pr[i][1] + (pr[i + 1][1] - pr[i][1]) * t2
        A = TAU * v
        c, w = math.cos(A), math.sin(A)
        kare = (abs(c) ** 2.6 + abs(w) ** 2.6) ** (-1 / 2.6)
        kir = 1.0 + 0.022 * math.sin(3 * A + 11 * x) + 0.016 * math.sin(5 * A - 23 * x) + (0.10 * math.sin(9 * A) * max(0.0, (x - 0.10) / 0.09))
        y, z = 0.133 * r * c * kare * kir, 0.106 * r * w * kare * kir
        z -= 0.012 * math.exp(-(x / 0.07) ** 2) * max(0.0, w)
        return (x + 0.006 * math.sin(2 * A), y, z)
    p.yuzey(f, 44, 48, k)
    for w in range(3):
        p.halka(0.0285, 0.0052, u, n=22, m=7, donusum=T(x=0.142 + 0.008 * w) @ R("Y", 90) @ R("X", 6 * (w - 1)))
    p.boru(_kablo([(0.150, 0.026, 0.012), (0.158, 0.05, 0.016), (0.15, 0.066, -0.012), (0.158, 0.07, -0.042)]), 0.0042, u, n=7)
    p.boru(_kablo([(0.150, 0.028, 0.0), (0.142, 0.052, -0.004), (0.146, 0.056, -0.034)]), 0.0042, u, n=7)
    for q in range(4):                                   # dipteki kaba dikiş
        y = -0.044 + 0.022 * q
        p.boru([(-0.186, y, 0.016), (-0.195, y + 0.006, 0.0), (-0.186, y + 0.012, -0.016)], 0.0022, u, n=5)
    return p


def halat_kangali():
    """Elde taşınan halat kangalı: beş tur üç bükümlü kendir (dış yarıçap 21 cm), iki yanından bağlı, ucu sarkık. Kök ortada, halka XZ düzleminde (Godot'ta XY, yüzü -Z)"""
    p = Parca("halat_kangali")
    k, b_ = p.m("kendir", taban="#bfa06a", koyu="#7d6034", acik="#e2c994", damar=(60, 60, 60), golge=0.85), p.m("baglama", taban="#7a5c36", koyu="#50391e", acik="#a08054", damar=(20, 20, 300))
    rn = random.Random(11)
    N, tur = 300, 5
    faz = [rn.random() * TAU for _ in range(6)]
    def orta(t):
        A = TAU * t
        q = t % 1.0
        i = int(min(t, tur - 1e-6))
        ey = 0.5 - 0.5 * math.cos(math.pi * min(1.0, q * 1.0))
        kat = [(-0.013, 0.0), (0.013, 0.004), (0.0, 0.022), (-0.020, 0.024), (0.018, 0.028), (0.002, 0.044)]
        a, b = kat[i], kat[i + 1]
        yan = a[0] + (b[0] - a[0]) * ey
        dis = a[1] + (b[1] - a[1]) * ey
        # bağların arasında turlar hafif açılır, altta yer çekimiyle sarkar
        ac = abs(math.sin(A)) ** 2
        r = 0.186 - 0.022 + dis * (0.75 + 0.45 * ac) + 0.004 * math.sin(3 * A + faz[i])
        return Vector((r * math.cos(A), yan * (0.8 + 0.7 * ac) + 0.003 * math.sin(2 * A + faz[i]), r * math.sin(A) * (1.06 if math.sin(A) < 0 else 1.0)))
    M = [orta(tur * j / N) for j in range(N + 1)]
    son = M[-1]                                              # boştaki uç: sağ bağdan aşağı sarkar
    M += [son + Vector((0.004 * j, -0.004 * j, -0.0021 * j * j - 0.004 * j)) for j in range(1, 12)]
    for q in range(3):
        yol = []
        boy = 0.0
        for i, c in enumerate(M):
            t = (M[min(i + 1, len(M) - 1)] - M[max(i - 1, 0)]).normalized()
            u = Vector((0, 1, 0))
            u = (u - t * u.dot(t)).normalized()
            w = t.cross(u)
            if i: boy += (c - M[i - 1]).length
            A = TAU * (q / 3 + boy / 0.075)
            yol.append(c + u * 0.0050 * math.cos(A) + w * 0.0050 * math.sin(A))
        p.boru(yol, 0.0054, k, n=5, tohum=q)
    for A0 in (0.0, math.pi):                                # bağlar: demetin çevresine sarılı ince ip
        yol = []
        for j in range(73):
            a = TAU * j / 12
            A = A0 + (j / 72 - 0.5) * 0.16 + 0.35
            r = 0.186 + 0.031 * math.cos(a)
            yol.append((r * math.cos(A), 0.004 + 0.036 * math.sin(a), r * math.sin(A)))
        p.boru(yol, 0.0024, b_, n=4)
    return p


def kapi_surgusu():
    """Kale kapısının sürgüsü (5,6 m, X boyunca; kesit 20 x 16 cm): baltayla yontulmuş meşe kiriş, dört demir çember, iki uçta çatlak"""
    p = Parca("kapi_surgusu")
    a = p.m("mese", taban="#6f4e30", koyu="#3a2615", acik="#a07a50", leke=5, damar=(1.6, 26, 26), kenar=0.6, kenar_renk="#b8906a")
    d = p.m("demir", taban="#3a383b", koyu="#19181b", acik="#706e76", leke=16, kenar=0.7)
    L = 2.8
    def f(u, v):
        x = -L + 2 * L * u
        A = TAU * v
        c, w = math.cos(A), math.sin(A)
        k = (abs(c) ** 7 + abs(w) ** 7) ** (-1 / 7)
        uc = min(1.0, (L - abs(x)) / 0.03 + 0.80)
        yont = 1.0 + 0.012 * math.sin(7.3 * x + 2 * round(A / (TAU / 4))) + 0.010 * math.sin(19 * x + 5 * c) + 0.008 * math.sin(3.1 * x - 4 * w)
        return (x, 0.080 * c * k * uc * yont, 0.100 * w * k * uc * yont + 0.006 * math.sin(1.7 * x))
    p.yuzey(f, 90, 28, a)
    for sx in (-1, 1):
        def yuz(u, v, sx=sx):
            A = TAU * v
            c, w = math.cos(A), math.sin(A)
            k = (abs(c) ** 7 + abs(w) ** 7) ** (-1 / 7)
            return (sx * (L + 0.002), sx * 0.066 * c * k * u, 0.0825 * w * k * u + 0.006 * math.sin(1.7 * sx * L))
        p.yuzey(yuz, 4, 28, a)
    for x in (-2.55, -0.95, 0.95, 2.55):
        z0 = 0.006 * math.sin(1.7 * x)
        M = T(x=x, z=z0)
        for (b, t) in (((0.055, 0.012, 0.222), (0, 0.086, 0)), ((0.055, 0.012, 0.222), (0, -0.086, 0)), ((0.055, 0.184, 0.012), (0, 0, 0.106)), ((0.055, 0.184, 0.012), (0, 0, -0.106))):
            p.kutu(b, d, pah=0.003, donusum=M @ T(*t))
        for s in (-1, 1):
            for z in (-0.06, 0.06):
                p.kure(0.012, d, (1, 0.6, 1), n=9, donusum=M @ T(y=s * 0.093, z=z))
    return p


def kapi_tutamagi():
    """Kapı kanadının dövme demir çekme kolu (dikey, tutulan boy 36 cm). Kök iki plakanın arasında, tahtanın yüzünde; kol +Y'de (Godot -Z), 7 cm ileride"""
    p = Parca("kapi_tutamagi")
    d = p.m("demir", taban="#403e42", koyu="#1b1a1d", acik="#85828a", leke=16, kenar=0.75)
    Y = 0.07
    p.boru(_kablo([(0, 0.004, 0.235), (0, 0.045, 0.232), (0, Y - 0.004, 0.205), (0, Y, 0.16), (0, Y + 0.004, 0.0), (0, Y, -0.16), (0, Y - 0.004, -0.205), (0, 0.045, -0.232), (0, 0.004, -0.235)]), 0.0135, d, n=14)
    for z in (-0.235, 0.235):
        p.kutu((0.075, 0.010, 0.105), d, pah=0.003, donusum=T(y=0.004, z=z))
        for x, w in ((-0.024, -0.038), (0.024, -0.038), (-0.024, 0.038), (0.024, 0.038)):
            p.kure(0.0085, d, (1, 0.7, 1), n=9, donusum=T(x, 0.010, z + w))
    for z in (-0.150, 0.150):
        p.halka(0.0135, 0.0045, d, n=18, m=7, donusum=T(y=Y, z=z))
    return p


def dokum_kalibi():
    """Toprak döküm kalıbı (çap 90, boy 90 cm): elle sıvanmış samanlı kil gövde, üç demir çember, ağzında huni ve derin kuyu. Kök yerde"""
    p = Parca("dokum_kalibi")
    k = p.m("kil", taban="#9a7550", koyu="#5c4028", acik="#c6a078", leke=6, damar=(4, 4, 16), kenar=0.5, kenar_renk="#d8b890")
    i = p.m("ic", taban="#4a382a", koyu="#1e1510", acik="#7a604a", leke=8)
    d = p.m("demir", taban="#3f3d40", koyu="#1c1b1e", acik="#706e74", leke=16, kenar=0.7)
    n = p.m("urgan", taban="#a88a5c", koyu="#6a5232", acik="#d0b484", cizgi=("#5a4426", "Z", 230.0, 0.35))
    p.torna([(0.0, 0.0), (0.40, 0.0), (0.443, 0.012), (0.455, 0.05), (0.447, 0.16), (0.451, 0.27), (0.443, 0.40), (0.449, 0.52), (0.440, 0.64), (0.444, 0.76), (0.436, 0.84), (0.431, 0.875), (0.412, 0.894),
             (0.385, 0.899), (0.355, 0.893), (0.34, 0.878)], k, n=56, kapak=False, el=0.0065)
    p.torna([(0.341, 0.880), (0.328, 0.862), (0.325, 0.80), (0.325, 0.60), (0.31, 0.56), (0.0, 0.55)], i, n=48, kapak=False, el=0.002)
    for z in (0.17, 0.46, 0.745):
        p.torna([(0.440, z - 0.021), (0.4605, z - 0.021), (0.4635, z - 0.015), (0.4635, z + 0.015), (0.4605, z + 0.021), (0.438, z + 0.021)], d, n=56, kapak=False)
        A = 0.5 + z
        for w in (-0.045, 0.045):
            p.kutu((0.030, 0.012, 0.05), d, pah=0.003, donusum=T(0.476 * math.cos(A + w), 0.476 * math.sin(A + w), z) @ R("Z", math.degrees(A + w)))
        p.boru([(0.478 * math.cos(A - 0.08), 0.478 * math.sin(A - 0.08), z), (0.478 * math.cos(A + 0.08), 0.478 * math.sin(A + 0.08), z)], 0.0065, d, n=8)
    for w in range(3):                                   # kili tutan urgan sargısı
        p.halka(0.4565, 0.0085, n, n=56, m=7, donusum=T(z=0.318 + 0.0165 * w))
    return p


LISTE = {f.__name__: f for f in (kart_buro, kart_sigorta, alay_haci, alay_feneri, buhurdan, degnek, hoca_degnegi, tuy_kalem, kamis_kalem,
         dolma_kalem, radyum_sisesi, galileo_durbunu, tesla_lambasi, ampul, elma, fotograf, tahta_kasik, kurek_tahta, et_sinisi,
         dosya, beyaz_bayrak, kumanda_dron, silah_cifte, form_z, police, banknot, not_kagidi, harita_rulosu, et_sisi, kazik, onluk_katli, corba_kasesi, leblebi_kasesi,
         kil_bardak, buro_kimligi, acik_defter, kurek, kova, havlu_sirigi, yag_kovasi, uvendire,
         davul_tokmagi, davul_cubugu, testi, yontma_sopasi, sopa_ucu, lokma, olta_kamisi, not_yapragi,
         davul, davul_kayisi, tur_bayragi, arkeolog_fircasi, zil, hasir_rulo, kutuk, direk, catal_sirik, mum_tabagi, pranga, cali_demeti, kum_kovasi, bos_kova,
         tahta_kilic_egri, tahta_kilic_duz, halat_duz, balyoz_sap, balyoz_bas, sancak_sarili, barut_boynuzu, tufek_harbisi,
         sarap_sisesi, takoz, zaman_halkasi, zaman_paneli, zaman_anteni, dokum_potasi, dokum_kalibi, kum_torbasi, halat_kangali, kapi_surgusu, kapi_tutamagi)}
DOKU = {"kapi_surgusu": 1024, "dokum_potasi": 1024, "dokum_kalibi": 1024, "kutuk": 1024, "cali_demeti": 1024, "hasir_rulo": 1024, "davul": 1024, "alay_haci": 1024, "alay_feneri": 1024, "silah_cifte": 1024, "et_sinisi": 512, "buhurdan": 1024, "form_z": 1024, "police": 1024, "buro_kimligi": 1024, "zaman_paneli": 1024, "zaman_halkasi": 1024, "sarap_sisesi": 1024}


def main(argv):
    cikti = argv[0]
    os.makedirs(cikti, exist_ok=True)
    for ad in (argv[1:] or LISTE):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        random.seed(38)
        LISTE[ad]().bitir(cikti, doku=DOKU.get(ad, 512))


if __name__ == "__main__":
    main(sys.argv[1:])

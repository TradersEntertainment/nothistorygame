extends RefCounted
## G30 HAYVAN PİŞİRİCİ: uzak ve çoklu hayvanların ağları gerçek modelden pişer (g_deri_pisir kalıbı; o dosya dokunulmaz,
## derileme buraya kopyalandı — DÜZELTME 14).
##  - HayvanModel bir poza konur (dur / otla / yat / yürüyüşün iki karesi), kemik pozu iskeletsiz tek ağa ELLE derilenir:
##    köşe = Σ ağırlık × (kemik küresel pozu × Skin bağ pozu) × köşe; host uzayı (+Z ileri, ayak y = 0, gerçek boy).
##  - Katman (LOD) başına üçgen tavanı (DÜZELTME 13): 0 ≤ 1500, 1 ≤ 400, 2 ≤ 120. Basamaklar Godot'nun LOD üretiminden
##    (meshoptimizer; UV'siz kopyada, g_deri_pisir.lod_dizinleri gibi) tavanın altındaki en ayrıntılı basamak seçilir.
##  - ag(): dokulu (UV) ağ, malzeme her açılışta modelden (malzeme()) — örnek rengi (MultiMesh) post'u boyar.
##  - renkli(): doku köşe rengine pişer (CanliKit.Acc biçimi): köşe renkli birleşik ağlara (ordugâh Bld) katılır.
##  - Önbellek: user://crowd_cache (Crowd düzeni), anahtar tuzu: bu dosya + hayvan_model.gd + gölgelendirici + model baytı.

const KATMAN_TAVAN := [1500, 400, 120]
const CK := preload("res://scripts/world/ist/canli_kit.gd")
const GDeriPisir := preload("res://scripts/npc/g_deri_pisir.gd")

static var _tuz := ""
static var _malz := {}
static var _acc := {}


static func tuz() -> String:
	if _tuz == "":
		var s := ""
		for f in ["res://scripts/npc/hayvan_pisir.gd", "res://scripts/npc/hayvan_model.gd", "res://assets/shaders/hayvan_boya.gdshader",
				"res://assets/shaders/ist_hayvan.gdshader", "res://scripts/world/ist/canli_kit.gd"]:
			s += FileAccess.get_md5(f)
		var k := GModel.katalog()
		var adlar := HayvanModel.MODEL.values()
		adlar.sort()
		for a: String in adlar:
			s += "%s%d" % [a, int((k.get(a, {}) as Dictionary).get("bayt", 0))]
		_tuz = s.md5_text()
	return _tuz


static func _anahtar(tur: String, H: float, poz: String, katman: int) -> String:
	return "HV|%s|%d|%s|%d|%s" % [tur, roundi(H * 100.0), poz, katman, tuz()]


## Dokulu pişmiş ağ (tek yüzey, malzemesiz). poz: "dur" | "otla" | "yat" | "yuru0" | "yuru1"; katman 0..2.
static func ag(tur: String, H: float, poz := "dur", katman := 1) -> ArrayMesh:
	var key := _anahtar(tur, H, poz, katman)
	if Crowd._meshes.has(key) or Crowd._from_disk(key):
		return Crowd._meshes[key]
	var arr := _derile(tur, H, poz)
	var m := _katman_ag(arr, katman)
	Crowd._meshes[key] = m
	Crowd._to_disk(key)
	return m


## İki kareli ağ (İstanbul yaşam katmanı, ist_hayvan gölgelendiricisi): VERTEX = kare0, CUSTOM0.xyz = kare1 (aynı köşe
## sırası ve aynı LOD dizini: iki karede aynı üçgenler). kare: "dur" | "otla" | "yuru0" | "yuru1".
static func ag_kareli(tur: String, H: float, kare0: String, kare1: String, katman := 1) -> ArrayMesh:
	var key := _anahtar(tur, H, kare0 + "+" + kare1, katman)
	if Crowd._meshes.has(key) or Crowd._from_disk(key):
		return Crowd._meshes[key]
	var a0 := _derile(tur, H, kare0)
	var a1 := _derile(tur, H, kare1)
	var sec := _katman_dizin(a0, katman)
	var v0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
	var v1: PackedVector3Array = a1[Mesh.ARRAY_VERTEX]
	var n0: PackedVector3Array = a0[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a0[Mesh.ARRAY_TEX_UV]
	var esle := {}
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var uu := PackedVector2Array()
	var cc := PackedFloat32Array()
	var ix := PackedInt32Array()
	for i in sec:
		var j: int = esle.get(i, -1)
		if j < 0:
			j = vv.size()
			esle[i] = j
			vv.append(v0[i])
			nn.append(n0[i])
			uu.append(uv[i])
			cc.append(v1[i].x)
			cc.append(v1[i].y)
			cc.append(v1[i].z)
		ix.append(j)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_TEX_UV] = uu
	a[Mesh.ARRAY_CUSTOM0] = cc
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	print("HAYVANPISIR kareli tur=%s katman=%d ucgen=%d" % [tur, katman, ix.size() / 3])
	Crowd._meshes[key] = m
	Crowd._to_disk(key)
	return m


## Köşe renkli birikim (doku köşe rengine): Bld'ye (ordugâh) katılır. ton: örnek rengi çarpanı.
static func renkli(tur: String, H: float, poz: String, katman: int) -> CK.Acc:
	var key := _anahtar(tur, H, poz, katman) + "|r"
	if _acc.has(key):
		return _acc[key]
	var m: ArrayMesh
	var mk := key
	if Crowd._meshes.has(mk) or Crowd._from_disk(mk):
		m = Crowd._meshes[mk]
	else:
		var arr := _derile(tur, H, poz)
		var tam := _katman_ag(arr, katman)
		m = _renge_pisir(tam, tur)
		Crowd._meshes[mk] = m
		Crowd._to_disk(mk)
	var acc := CK.Acc.new()
	if m.get_surface_count() == 0:
		return acc
	var a := m.surface_get_arrays(0)
	# yarım yüklenmiş önbellek ağı (yük altında): boş birikim, önbelleğe alınmaz
	if a.size() <= Mesh.ARRAY_INDEX or not (a[Mesh.ARRAY_VERTEX] is PackedVector3Array) or not (a[Mesh.ARRAY_COLOR] is PackedColorArray) \
			or not (a[Mesh.ARRAY_INDEX] is PackedInt32Array):
		return acc
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in ix:
		acc.v.append(v[i])
		acc.n.append(n[i])
		acc.c.append(c[i])
	_acc[key] = acc
	return acc


## Pişmiş ağın malzemesi: modelin dokusu × örnek/köşe rengi, toon, gölge almaz değil (sahne ışığı), dış hat (katman 0)
static func malzeme(tur: String, dis_hat := false) -> Material:
	var ad: String = HayvanModel.MODEL.get(tur, tur)
	var key := "%s|%s|%s" % [ad, dis_hat, Props.outlines]
	if _malz.has(key):
		return _malz[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _doku(ad)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.9
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.rim_enabled = true
	m.rim = 0.18
	m.rim_tint = 0.5
	if dis_hat and Props.outlines:
		m.next_pass = CharKit._outline()
	_malz[key] = m
	return m


static func _doku(ad: String) -> Texture2D:
	var ps := load(HayvanModel.DIZIN % ad) as PackedScene
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	var t: Texture2D = null
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mat := (c as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if mat and mat.albedo_texture:
			t = mat.albedo_texture
			break
	inst.free()
	return t


## Çöken (devenin göğüs üstü yatışı) türler: ağ dinlenme pozundan çöktürülür (_cok)
const COKER := ["deve"]
const COK_BACAK := 0.14


## DEVE ÇÖKMESİ (G30b): karın çizgisinin (OLC karin, host metresi) altı (bacaklar) yüksekliğinin %14'üne ezilir, üstü
## (gövde, hörgüç, boyun, baş) karın yere değecek kadar iner: bacaklar gövdenin altında katlı, dizler ve tabanlar yanlardan
## görünür (devenin çöküşü), hiçbir köşe zemine gömülmez. İskeletin bacak zincirleri karışık (olcum.md): kemik pozuyla
## yatış bacakları gövdeden dışarı savuruyordu.
static func _cok(v: PackedVector3Array, n: PackedVector3Array, kb: float) -> void:
	if kb <= 0.05:
		return
	for i in v.size():
		var p := v[i]
		if p.y < kb:
			p.y = p.y * COK_BACAK
			if i < n.size():
				n[i] = Vector3(n[i].x, n[i].y / COK_BACAK, n[i].z).normalized()
		else:
			p.y = p.y - kb * (1.0 - COK_BACAK)
		v[i] = p


## Modeli poza koyup host uzayında derilenmiş yüzey dizileri (köşe, normal, uv, dizin)
static func _derile(tur: String, H: float, poz: String) -> Array:
	# ağaç dışında (sahne kurulurken kök meşgul olabilir): poz ve derileme ata dönüşümlerinin çarpımıyla
	var hm := HayvanModel.yeni(tur, H, {})
	# G30b: devenin bacak zincirleri karışık (kemikle yatırılamaz): yatışı dinlenme pozundan ağ üstünde (aşağıda) çöktürülür
	var cok := tur in COKER and poz == "yat"
	if cok:
		poz = "dur"
	match poz:
		"yuru0":
			hm.poz_hemen("yuru", 0.25)
		"yuru1":
			hm.poz_hemen("yuru", 0.75)
		_:
			hm.poz_hemen(poz)
	var skel := hm.skel
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	if skel:
		var sk_xf := HayvanModel.zincir_xf(skel, hm)
		var G := HayvanModel.kuresel(skel)
		for c in hm.model.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null:
				continue
			var skin := mi.skin
			var bx: Array[Transform3D] = []
			if skin:
				for b in skin.get_bind_count():
					var bi := skin.get_bind_bone(b)
					if bi < 0:
						bi = skel.find_bone(skin.get_bind_name(b))
					bx.append(sk_xf * G[maxi(bi, 0)] * skin.get_bind_pose(b))
			var mi_xf := HayvanModel.zincir_xf(mi, hm)
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
					continue
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
				var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
				var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES] if arr[Mesh.ARRAY_BONES] != null else PackedInt32Array()
				var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS] if arr[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
				var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var bpv := bo.size() / maxi(v.size(), 1)
				var base := verts.size()
				for k in v.size():
					var p := Vector3.ZERO
					var nn := Vector3.ZERO
					var top := 0.0
					if skin and bpv > 0:
						for j in bpv:
							var w := we[k * bpv + j]
							if w <= 0.0 or bo[k * bpv + j] >= bx.size():
								continue
							var t: Transform3D = bx[bo[k * bpv + j]]
							p += (t * v[k]) * w
							if nr.size() > k:
								nn += (t.basis * nr[k]) * w
							top += w
					if top <= 0.0:
						p = mi_xf * v[k]
						nn = mi_xf.basis * (nr[k] if nr.size() > k else Vector3.UP)
					elif absf(top - 1.0) > 0.001:
						p /= top
					verts.append(p)
					norms.append(nn.normalized() if nn.length_squared() > 1e-12 else Vector3.UP)
					uvs.append(uv[k] if uv.size() > k else Vector2.ZERO)
				if ix.is_empty():
					for k in v.size():
						idx.append(base + k)
				else:
					for k in ix:
						idx.append(base + k)
	if cok:
		_cok(verts, norms, float(hm.O.get("karin", 0.3)) * hm.olcek)
	hm.free()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = norms
	out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_INDEX] = idx
	return out


## Katmanın ağı: LOD basamaklarından tavanın altındaki en ayrıntılısı (ilk basamak tavanın altındaysa tam ağ);
## kullanılmayan köşeler atılır. Köşe rengi beyaz (MultiMesh örnek rengi çarpar).
static func _katman_ag(arr: Array, katman: int) -> ArrayMesh:
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var sec := _katman_dizin(arr, katman)
	var tavan: int = KATMAN_TAVAN[clampi(katman, 0, 2)]
	# sıkıştır
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var esle := {}
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var c2 := PackedColorArray()
	var ix2 := PackedInt32Array()
	for i in sec:
		var j: int = esle.get(i, -1)
		if j < 0:
			j = v2.size()
			esle[i] = j
			v2.append(v[i])
			n2.append(n[i])
			uv2.append(uv[i])
			c2.append(Color.WHITE)
		ix2.append(j)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v2
	a[Mesh.ARRAY_NORMAL] = n2
	a[Mesh.ARRAY_TEX_UV] = uv2
	a[Mesh.ARRAY_COLOR] = c2
	a[Mesh.ARRAY_INDEX] = ix2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	print("HAYVANPISIR katman=%d ucgen=%d tavan=%d tam=%d" % [katman, ix2.size() / 3, tavan, ix.size() / 3])
	return m


## Katmanın dizini: LOD basamaklarından tavanın altındaki en ayrıntılısı (ilk basamak tavanın altındaysa tam ağ)
static func _katman_dizin(arr: Array, katman: int) -> PackedInt32Array:
	var tavan: int = KATMAN_TAVAN[clampi(katman, 0, 2)]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var sec := ix
	if ix.size() / 3 > tavan:
		var lods := GDeriPisir.lod_dizinleri(arr)
		var en_iyi := -1
		for k in lods:
			var n: int = (lods[k] as PackedInt32Array).size() / 3
			if n <= tavan and n > en_iyi:
				en_iyi = n
				sec = lods[k]
		if en_iyi < 0:
			# basamaklar tavana inmedi: en küçük basamak (rapor: HAYVANPISIR satırı)
			var en_az := ix.size()
			for k in lods:
				if (lods[k] as PackedInt32Array).size() < en_az:
					en_az = (lods[k] as PackedInt32Array).size()
					sec = lods[k]
	return sec


## Dokuyu köşe rengine örnekler (UV'deki piksel; küçük üçgende doku ortalaması yeter). Yüzey: köşe, normal, renk, dizin.
static func _renge_pisir(m: ArrayMesh, tur: String) -> ArrayMesh:
	var ad: String = HayvanModel.MODEL.get(tur, tur)
	var t := _doku(ad)
	var im: Image = t.get_image().duplicate() if t else null
	if im:
		if im.is_compressed():
			im.decompress()
		im.resize(256, 256, Image.INTERPOLATE_BILINEAR)
	var a := m.surface_get_arrays(0)
	if not (a[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
		return m
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var c := PackedColorArray()
	for u in uv:
		if im:
			var px := im.get_pixel(clampi(int(fposmod(u.x, 1.0) * 256.0), 0, 255), clampi(int(fposmod(u.y, 1.0) * 256.0), 0, 255))
			c.append(px)
		else:
			c.append(Color(0.6, 0.55, 0.5))
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
	b[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
	b[Mesh.ARRAY_COLOR] = c
	b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return out

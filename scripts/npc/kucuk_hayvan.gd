extends RefCounted
## KÜÇÜK HAYVANLAR, PİŞMİŞ: ordugâh köpeği, sokak kedisi ve tavuğu (CanliKit.birikim) da gerçek modelden gelir; yordamsal gövde fareye
## benziyordu. HayvanPisir'in yolu: doku köşe rengine, katman tavanı aynı (1500 / 400 / 120 üçgen); sadeleşmiş ağ diskte önbellekli.
## Köpek ve keçi dort_ayak.gd'den, tavuk tavuk_model.gd'den (dönmüş, ortalanmış ağ + baş ağırlığı); kedi oturan modeldir.
## Uzak katman (2) tavukta ve eşekte yordamsal kalır (hayat_mesh renk koduna bağlı). KUCUKHAYVAN0=1: eski gövde.
const SahneAc := preload("res://scripts/level/sahne_ac.gd")
const DortAyak := preload("res://scripts/npc/dort_ayak.gd")
const Tavuk := preload("res://scripts/npc/tavuk_model.gd")
const Cesit := preload("res://scripts/npc/g_deri_cesit.gd")
const CK := preload("res://scripts/world/ist/canli_kit.gd")
const KEDI := "res://assets/models/g/hayvan/kedi.glb"
const KEDI_YON := 0.10        # yüzün modeldeki yönü (rad)
const KEDI_BOY := 1.45        # oturan kedinin kulağına kadar boyu / omuz yüksekliği (H)
## Post: çizgi ve kıvrım dokudan (parlaklık), renk istenen dondan; göz (yeşili kırmızısından çok) ve burun kalır. renk.a = 0: kendi tekiri
const KEDI_KOD := """shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 renk : source_color = vec4(0.0);
void fragment() {
	// Compatibility çizici doku ve rengi sRGB değeriyle verir (bkz. g_deri.gd): hesap doğrusalda, sonuç yine sRGB
	vec3 s = texture(doku, UV).rgb;
	vec3 c = pow(s, vec3(2.2));
	vec3 rl = pow(renk.rgb, vec3(2.2));
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float tuy = max(clamp((0.985 - c.g / max(c.r, 0.001)) / 0.07, 0.0, 1.0), 1.0 - smoothstep(0.02, 0.05, l)) * renk.a;
	// Çizgi koyu ve kızıl, tüy tek ton, göğüs ak. Tüyün en parlak kanalı 0,55'i geçmez (geçince turuncu güneşte neon oluyordu)
	float g = log2(max(l, 0.004));
	float a = smoothstep(-6.5, -4.5, g);
	vec3 r = rl * min(1.0, 0.69 / max(max(rl.r, rl.g), max(rl.b, 0.001)));
	vec3 b = r * (0.24 + 0.36 * a + 0.14 * clamp((g + 4.5) / 2.2, 0.0, 1.0)) * mix(vec3(1.0, 0.8, 0.7), vec3(1.0), a);
	b += max(l - 0.22, 0.0) * 0.7;
	ALBEDO = min(mix(s * 1.25, pow(b, vec3(0.4545)) * 0.75, tuy), vec3(0.7));
	ROUGHNESS = 0.92;
	SPECULAR = 0.12;
}
"""
static var _kedi_malz := {}
static var _kedi_golge: Shader
static var _im := {}
static var _kedi: Array = []      # [ağ, doku] ya da [null]


static func _kedi_kur() -> bool:
	if _kedi.is_empty():
		_kedi = [null, null]
		if Cesit.hazir(KEDI):
			var kok := SahneAc.ornek(KEDI)
			var mi: MeshInstance3D = DortAyak._ilk_ag(kok)
			var src := mi.mesh.surface_get_material(0) as BaseMaterial3D if mi and mi.mesh else null
			if src and src.albedo_texture:
				_kedi = [mi.mesh, src.albedo_texture]
			kok.free()
	return _kedi[0] != null


## Gölgelendiricideki boyanın aynısı, tek renk (pişmiş ağ ve uzak ikiz)
static func _kedi_boya(p: Color, renk: Color) -> Color:
	var c := Vector3(pow(p.r, 2.2), pow(p.g, 2.2), pow(p.b, 2.2))
	var l := c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722
	var tuy := maxf(clampf((0.985 - c.y / maxf(c.x, 0.001)) / 0.07, 0.0, 1.0), 1.0 - smoothstep(0.02, 0.05, l)) if renk.a > 0.0 else 0.0
	var h := Vector3(pow(renk.r, 2.2), pow(renk.g, 2.2), pow(renk.b, 2.2))
	var g := log(maxf(l, 0.004)) / log(2.0)
	var a := smoothstep(-6.5, -4.5, g)
	var k := (0.24 + 0.36 * a + 0.14 * clampf((g + 4.5) / 2.2, 0.0, 1.0)) * minf(1.0, 0.69 / maxf(maxf(h.x, h.y), maxf(h.z, 0.001)))
	var b := h * k * Vector3(1.0, lerpf(0.8, 1.0, a), lerpf(0.7, 1.0, a)) + Vector3.ONE * maxf(l - 0.22, 0.0) * 0.7
	b = Vector3(pow(b.x, 0.4545), pow(b.y, 0.4545), pow(b.z, 0.4545)) * 0.75
	return Color(minf(lerpf(p.r * 1.25, b.x, tuy), 0.7), minf(lerpf(p.g * 1.25, b.y, tuy), 0.7), minf(lerpf(p.b * 1.25, b.z, tuy), 0.7))


static func _kedi_renk(uv: PackedVector2Array, renk: Color, im: Image = null) -> PackedColorArray:
	if im == null:
		im = _goruntu("kedi", _kedi[1])
	var out := PackedColorArray()
	for t: Vector2 in uv:
		out.append(_kedi_boya(im.get_pixel(int(fposmod(t.x, 1.0) * (im.get_width() - 1)), int(fposmod(t.y, 1.0) * (im.get_height() - 1))), renk))
	return out


static func _kedi_ikiz(renk: Color) -> PackedColorArray:
	return _kedi_renk((_kedi[0] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV], renk)


static func _kedi_yer(H: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -KEDI_YON).scaled(Vector3.ONE * H * KEDI_BOY), Vector3(0, H * KEDI_BOY * 0.499, 0))


## Yürüyen kedinin (kedi_ayakta.gd) pişmiş ikizi için köşe rengi
static func ayakta_ikiz(renk: Color) -> PackedColorArray:
	return _kedi_renk((DortAyak._ag["kedi"] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV], renk, _goruntu("kedi_ayakta", DortAyak._doku["kedi"]))


## Kedinin ortak boyası: oturan ve yürüyen gövde aynı gölgelendiriciyle (geçişte renk değişmez)
static func kedi_malz(doku: Texture2D, renk: Color) -> ShaderMaterial:
	if _kedi_golge == null:
		_kedi_golge = Shader.new()
		_kedi_golge.code = KEDI_KOD
	var ka := [doku.get_rid(), renk]
	if not _kedi_malz.has(ka):
		var m := ShaderMaterial.new()
		m.shader = _kedi_golge
		m.set_shader_parameter("doku", doku)
		m.set_shader_parameter("renk", renk)
		_kedi_malz[ka] = m
	return _kedi_malz[ka]


## Yakında görülen oturan kedi (dokulu); yüzü +z, ayak y = 0. Model yoksa null
static func kedi_dugum(H: float, renk: Color) -> MeshInstance3D:
	if OS.has_environment("KUCUKHAYVAN0") or not _kedi_kur():
		return null
	var mi := MeshInstance3D.new()
	mi.name = "KediOturan"
	mi.mesh = _kedi[0]
	mi.material_override = kedi_malz(_kedi[1], renk)
	mi.transform = _kedi_yer(H)
	mi.set_meta("birlik_yok", true)
	mi.set_meta("pisen_renk", _kedi_ikiz.bind(renk))
	return mi


static func var_mi(tur: String, lod: int, opt: Dictionary) -> bool:
	if OS.has_environment("KUCUKHAYVAN0") or not String(opt.get("poz", "dur")) in ["dur", "otla", "otur"]:
		return false
	match tur:
		"kopek", "keci":
			return DortAyak.hazir(tur)
		"tavuk":
			return lod < 2 and Tavuk.hazir()
		"esek":
			return lod < 2 and DortAyak.hazir(tur)
		"kedi":
			return _kedi_kur()
	return false


static func _goruntu(tur: String, doku: Texture2D) -> Image:
	if not _im.has(tur):
		var im := doku.get_image()
		if im.is_compressed():
			im = im.duplicate()
			im.decompress()
		_im[tur] = im
	return _im[tur]


## Sadeleşmiş ağ: köşe, normal, UV, köşe rengi (r: baş ağırlığı, g: tüy payı)
static func _ag(tur: String, lod: int) -> ArrayMesh:
	var hp: Script = load("res://scripts/npc/hayvan_pisir.gd")
	var key := "KH1|%s|%d|%s|%s" % [tur, lod, hp.tuz(), preload("res://scripts/npc/ice_iz.gd").iz("res://assets/models/g/hayvan/%s.glb" % tur)]
	if Crowd._meshes.has(key) or Crowd._from_disk(key):
		return Crowd._meshes[key]
	var src: ArrayMesh = _kedi[0] if tur == "kedi" else (Tavuk._ag if tur == "tavuk" else DortAyak._ag[tur])
	var a := src.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var tuy = a[Mesh.ARRAY_COLOR]
	var bo = a[Mesh.ARRAY_BONES]
	var we = a[Mesh.ARRAY_WEIGHTS]
	var esle := {}
	var o: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	for i in hp._katman_dizin(a, lod, true):
		if not esle.has(i):
			esle[i] = (o[0] as PackedVector3Array).size()
			var wb := 0.0
			if bo is PackedInt32Array and we is PackedFloat32Array:
				for j in 4:
					if bo[i * 4 + j] == 1:
						wb += we[i * 4 + j]
			o[0].append(v[i])
			o[1].append(n[i])
			o[2].append(uv[i])
			o[3].append(Color(wb, (tuy[i] as Color).r if tuy is PackedColorArray and tuy.size() == v.size() else 0.0, 0.0))
		o[4].append(esle[i])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = o[0]
	b[Mesh.ARRAY_NORMAL] = o[1]
	b[Mesh.ARRAY_TEX_UV] = o[2]
	b[Mesh.ARRAY_COLOR] = o[3]
	b[Mesh.ARRAY_INDEX] = o[4]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	print("KUCUKHAYVAN %s katman=%d ucgen=%d" % [tur, lod, (o[4] as PackedInt32Array).size() / 3])
	Crowd._meshes[key] = m
	Crowd._to_disk(key)
	return m


## CanliKit.birikim biçiminde (üçgen üçgen köşe, normal, sRGB köşe rengi); yüzü +z, ayak y = 0, gerçek boy
static func birikim(tur: String, lod: int, opt: Dictionary) -> CK.Acc:
	lod = clampi(lod, 0, 2)
	var acc := CK.Acc.new()
	var m := _ag(tur, lod)
	if m.get_surface_count() == 0:
		return acc
	var a := m.surface_get_arrays(0)
	if a.size() <= Mesh.ARRAY_INDEX or not (a[Mesh.ARRAY_VERTEX] is PackedVector3Array) or not (a[Mesh.ARRAY_COLOR] is PackedColorArray) \
			or not (a[Mesh.ARRAY_INDEX] is PackedInt32Array) or not (a[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
		return acc
	var v: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var n: PackedVector3Array = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var w: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var H := float(opt.get("H", CK.tanim(tur)["H"] if tur != "tavuk" else 0.0))
	var by := deg_to_rad(float(opt.get("bas_yaw", 0.0)))
	var otla := String(opt.get("poz", "dur")) == "otla"
	var renk: Color = opt.get("renk", Color.TRANSPARENT)
	var c := PackedColorArray()
	var kok := Transform3D.IDENTITY
	var bas := Transform3D.IDENTITY
	if tur == "kedi":
		c = _kedi_renk(uv, renk)
		kok = _kedi_yer(H)
	elif tur == "tavuk":
		var don: String = "ak"
		if renk.a <= 0.0 or renk.get_luminance() < 0.75:
			don = ["kestane", "ak", "koyu", "sari"][absi(int(opt.get("tohum", 0))) % 4]
		c = _tavuk_renk(don, uv, w)
		var bp: Vector3 = Tavuk.bas_yeri(1)
		bas = Transform3D(Basis(Vector3.UP, by) * Basis(Vector3.RIGHT, 1.1 if otla else 0.0), Vector3.ZERO)
		bas = Transform3D(bas.basis, bp - bas.basis * bp)
		if H > 0.0:
			kok = kok.scaled(Vector3.ONE * H / float(Tavuk.BOY))
	else:
		var vr: Dictionary = DortAyak.VERI[tur]
		var im := _goruntu(tur, DortAyak._doku[tur])
		var k: Vector3 = DortAyak.carpan(tur, renk)
		for t: Vector2 in uv:
			var p := im.get_pixel(int(fposmod(t.x, 1.0) * (im.get_width() - 1)), int(fposmod(t.y, 1.0) * (im.get_height() - 1)))
			c.append(Color(minf(p.r * k.x, 0.8), minf(p.g * k.y, 0.8), minf(p.b * k.z, 0.8)))      # yakın gölgelendirici gibi sRGB'de
		var bp: Vector3 = DortAyak._yer(tur, 1)
		bas = Transform3D(Basis(Vector3.UP, float(vr["duz"]) + by) * Basis(Vector3.RIGHT, 0.85 if otla else 0.0), Vector3.ZERO)
		bas = Transform3D(bas.basis, bp - bas.basis * bp)
		kok = kok.scaled(Vector3.ONE * H / float(vr["sirt"]))
	for i in v.size():
		var wb := w[i].r
		if wb > 0.0:
			v[i] = v[i].lerp(bas * v[i], wb)
			n[i] = n[i].lerp(bas.basis * n[i], wb)
		v[i] = kok * v[i]
		n[i] = (kok.basis * n[i]).normalized()
	for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
		acc.v.append(v[i])
		acc.n.append(n[i])
		acc.c.append(c[i])
	return acc


## tavuk_model.gd ikiz_renk ile aynı boya, sadeleşmiş ağın UV'siyle (w.g: tüy payı)
static func _tavuk_renk(don: String, uv: PackedVector2Array, w: PackedColorArray) -> PackedColorArray:
	var im := _goruntu("tavuk", Tavuk._doku)
	var ak: float = Tavuk.DON[don][0]
	var cr: Vector3 = Tavuk.DON[don][1]
	var out := PackedColorArray()
	for i in uv.size():
		var k := im.get_pixel(int(fposmod(uv[i].x, 1.0) * (im.get_width() - 1)), int(fposmod(uv[i].y, 1.0) * (im.get_height() - 1)))
		var c := Vector3(k.r, k.g, k.b)
		var tuy := w[i].g * smoothstep(0.12, 0.2, c.y / maxf(c.x, 0.001))
		var acik := cr * clampf(pow(c.dot(Vector3(0.2126, 0.7152, 0.0722)) / 0.13, 0.55) * 0.5, 0.05, 0.7)
		var b := c.lerp((c * cr.lerp(Vector3.ONE, ak)).lerp(acik, ak), tuy)
		out.append(Color(b.x, b.y, b.z))
	return out

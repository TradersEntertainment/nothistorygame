extends RefCounted
## İç semtlerin yer örtüsü (S3): bostan tarhı, omca sırası, çayır, ıslak toprak. Yalnız çizim, düz yama; çarpışma ve yürünen yüzey aynı.
const DUNYA := "yok"                  # kurucu; oyunda ozel_ic_<semt>.gd dosyaları çağırır
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")
const Veri := preload("res://scripts/world/ist/semt/ozel_ic_veri.gd")
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")


## Köy çerçevesinin düz hâli: u = x, v = z, kıyı aranmaz
class Duz extends Koy.Cerceve:
	func _init() -> void:
		o = Vector2.ZERO
		u = Vector2(1, 0)
		v = Vector2(0, 1)
		hucre = 6.0

	func kiyi(_a: float) -> float:
		return 0.0


static func tek(ana: Node3D, ad: String) -> void:
	var t0 := Time.get_ticks_usec()
	LoadingScreen.nabiz("s3_ic")
	var d: Dictionary = (Veri.IC[ad] as Dictionary).duplicate()
	var al := Rect2(d["alan"][0], d["v0"], d["alan"][1] - d["alan"][0], d["alan"][2] - d["v0"])
	d["yol_bos"] = _sokaklar(al)
	d["kalk"] = 0.03
	Koy._zemin(ana, Duz.new(), d)
	LoadingScreen.nabiz("s3_ic")
	S3.isaretle(ana)
	for z in ana.find_children("*", "MeshInstance3D", true, false):       # zemin toplu renk işleyicisinden geçer (ozel_koy.gd'deki gibi)
		z.remove_meta("birlik_yok")
	if d.has("duman"):
		_duman(ana, ad, d)
	print("S3IC %s sokak=%d ms=%.1f" % [ad, (d["yol_bos"] as Array).size(), (Time.get_ticks_usec() - t0) / 1000.0])


## Kazan, ocak ve baca dumanı: semtin yer_s3.gd'deki parçasının üstünde. d["duman"] = {parça: [boy m, en, renk, yoğunluk]}
const OCAK := preload("res://scripts/world/ist/ordugah_ocak.gd")
const Yer := preload("res://scripts/world/ist/semt/yer_s3.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
static var _ds: Shader

static func _duman(ana: Node3D, ad: String, d: Dictionary) -> void:
	if not Bayrak.arsa_acik():                 # kazan ve ocak yalnız --semt-arsa ile dizilir
		return
	if _ds == null:                       # ordugâhın duman şeridi, ama ışık alan hâli: gece kendiliğinden kararır
		_ds = Shader.new()
		_ds.code = OCAK.DUMAN_SHADER.replace("unshaded,", "diffuse_lambert_wrap, specular_disabled, shadows_disabled,") \
			.replace("float h = UV.y;\n\tfloat kenar", "float h = UV.y;\n\tNORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);\n\tfloat kenar")
	for parca: String in d["duman"]:
		var q: Array = d["duman"][parca]
		var xs: Array = []
		for r: Dictionary in Yer.YER:
			if r["parca"] == parca and String(r["id"]).begins_with("s3_%s_" % ad):
				var p := IstGeo.w2(r["e"], r["n"])
				xs.append(Transform3D(Basis(Vector3.UP, xs.size() * 1.3).scaled(Vector3(q[1], q[0], q[1])), Vector3(p.x, IstGeo.h(p.x, p.y) + float(q[4]), p.y)))
		if xs.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = OCAK.duman_mesh()
		mm.instance_count = xs.size()
		var ab := AABB()
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
			var bb := AABB((xs[i] as Transform3D).origin - Vector3(8, 0, 8), Vector3(16, float(q[0]) + 2.0, 16))
			ab = bb if i == 0 else ab.merge(bb)
		mm.custom_aabb = ab
		var m := ShaderMaterial.new()
		m.shader = _ds
		m.set_shader_parameter("renk", Color(q[2]))
		m.set_shader_parameter("yogun", q[3])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Duman_" + parca
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		mi.set_meta("birlik_yok", true)
		ana.add_child(mi)


## Alana değen sokaklar: [[noktalar, genişlik]]; boşsa bile dizi dolu döner (gölgeli malzeme seçilsin)
static func _sokaklar(al: Rect2) -> Array:
	var o: Array = []
	if IstSehir.active != null and is_instance_valid(IstSehir.active) and IstSehir.active.sokak != null:
		for s: Dictionary in IstSehir.active.sokak.streets:
			for n in (s["pts"] as PackedVector2Array).size() - 1:
				if al.grow(4.0).intersects(Rect2(s["pts"][n], Vector2.ZERO).expand(s["pts"][n + 1]).grow(0.01)):
					o.append([s["pts"], float(s["w"])])
					break
	if o.is_empty():
		o.append([PackedVector2Array([Vector2(1e6, 1e6), Vector2(1e6, 1e6 + 1.0)]), 1.0])
	return o

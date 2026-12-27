extends RefCounted
## Demirci örsü: kabuklu kütük üstünde dövme demir örs (tek boynuzlu), istenirse yüzünde ortası kor, uçları sönük demir şerit.
## Kurmak: load("res://scripts/level/ors.gd").kur(host, yer, ayar) — yer: çekicin indiği noktanın yerdeki izi. Dönen düğüm "Ors".
## Ayar: "yuz" örs yüzünün yerden yüksekliği (m; çekicin indiği yer), "yon" derece (0: demirci örsün -X yanında durur), "olcek" örsün iriliği,
##   "demir" kızgın şerit (varsayılan var), "sogut" şeridin parlaklığı 0..1

const Mutfak := preload("res://scripts/level/mutfak.gd")
const KUTUK := "edirne_kutuk_tabure"
const KUTUK_EN := 0.62           # kütüğün çapı (olcek 1)
const GOMME := 0.04              # kütük toprağa bu kadar gömülü
const YUZ := 0.8                 # "yuz" verilmezse: olağan boyda ustanın yumruğu hizası
const BOY := 0.25                # örsün kendi boyu
const YUZ_RENK := Color(1.0, 0.98, 0.95)      # çekiçle parlamış yüz
const GOVDE_RENK := Color(0.62, 0.6, 0.6)
const DELIK_RENK := Color(0.06, 0.05, 0.05)
## Örsün kesitleri, yüzden aşağı: [y, boyun yarısı (z), enin yarısı (x), renk]
const KESIT := [
	[0.0, 0.203, 0.066, YUZ_RENK], [-0.009, 0.212, 0.075, YUZ_RENK], [-0.07, 0.208, 0.074, GOVDE_RENK],
	[-0.1, 0.13, 0.057, GOVDE_RENK], [-0.155, 0.112, 0.052, GOVDE_RENK], [-0.2, 0.146, 0.086, GOVDE_RENK],
	[-0.243, 0.158, 0.097, GOVDE_RENK], [-0.25, 0.152, 0.091, GOVDE_RENK]]
const PAH := 0.014               # köşe pahı
## Boynuz: [z, yarıçap, ortasının y'si]
const BOYNUZ := [[0.19, 0.052, -0.054], [0.25, 0.044, -0.045], [0.31, 0.03, -0.032], [0.355, 0.015, -0.019], [0.368, 0.004, -0.014]]
const DEMIR := Vector3(0.34, 0.012, 0.045)
const KOR := [Color("2e2624"), Color("7a2414"), Color("d2461a"), Color("f07a2a"), Color("d2461a"), Color("7a2414"), Color("2e2624")]


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var kok := Node3D.new()
	kok.name = "Ors"
	host.add_child(kok)
	kok.position = yer
	kok.rotation_degrees.y = float(ayar.get("yon", 0.0))
	var o: float = ayar.get("olcek", 1.0)
	var yuz: float = ayar.get("yuz", YUZ)
	var kaide := yuz - BOY * o
	if kaide > 0.02:
		_kutuk(kok, kaide, KUTUK_EN * o)
	_govde(kok, yuz, o)
	if ayar.get("demir", true):
		_demir(kok, Vector3(0, yuz, 0), float(ayar.get("sogut", 1.0)))
	return kok


## Kütük örsün tabanına dek çıkar: model enine göre oturur, boyu ayrıca uzatılır (yalnız "boy" verilince en-boy korunuyor,
## kısa kalan kütüğün üstünde örs havada duruyordu)
static func _kutuk(kok: Node3D, kaide: float, en: float) -> void:
	var k := GModel.koy(kok, KUTUK, Vector3(0, -GOMME, 0), 35.0, {"ayak": Vector2.ONE * en, "kat": "ahsap"})
	if k == null:
		Mutfak.coklu(kok, "esya/el/esya_kutuk", [Mutfak.direk(Vector3(0, -1.0, 0), Vector3(0, kaide, 0), en * 0.5)])
		return
	var ust := 0.0
	for m: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = m
		while n != k:
			t = (n as Node3D).transform * t if n is Node3D else t
			n = n.get_parent()
		ust = maxf(ust, (t * m.get_aabb()).end.y)
	if ust > 0.01:
		k.scale.y = (kaide + GOMME) / ust


## Örsün gövdesi: pahlı kesitler arasına düz yüzler; yönü dışarı bakan yüz (Godot'ta saat yönü ön yüzdür)
static func _govde(kok: Node3D, yuz: float, o: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uc := func(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, dis: Vector3) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-14:
			return
		n = n.normalized()
		var on := n.dot(dis) < 0.0
		st.set_normal(-n if on else n)
		for q: Array in ([[a, ca], [b, cb], [c, cc]] if on else [[a, ca], [c, cc], [b, cb]]):
			st.set_color(q[1])
			st.add_vertex(q[0])
	var halka := func(k: Array) -> Array:
		var z: float = k[1]
		var x: float = k[2]
		var y: float = k[0]
		return [Vector3(x - PAH, y, z), Vector3(x, y, z - PAH), Vector3(x, y, -z + PAH), Vector3(x - PAH, y, -z),
			Vector3(-x + PAH, y, -z), Vector3(-x, y, -z + PAH), Vector3(-x, y, z - PAH), Vector3(-x + PAH, y, z)]
	var boru := func(ust: Array, alt: Array, c0: Color, c1: Color, orta: Vector3) -> void:
		for i in ust.size():
			var j := (i + 1) % ust.size()
			var dis: Vector3 = (ust[i] + ust[j] + alt[i] + alt[j]) * 0.25 - orta
			uc.call(ust[i], ust[j], alt[i], c0, c0, c1, dis)
			uc.call(ust[j], alt[j], alt[i], c0, c1, c1, dis)
	for i in KESIT.size() - 1:
		boru.call(halka.call(KESIT[i]), halka.call(KESIT[i + 1]), KESIT[i][3], KESIT[i + 1][3], Vector3(0, (KESIT[i][0] + KESIT[i + 1][0]) * 0.5, 0))
	var yz: Array = halka.call(KESIT[0])
	for i in range(1, yz.size() - 1):
		uc.call(yz[0], yz[i], yz[i + 1], YUZ_RENK, YUZ_RENK, YUZ_RENK, Vector3.UP)
	# Topuktaki kare delik (keski sapı buraya oturur)
	var d := [Vector3(-0.012, 0.0008, -0.175), Vector3(0.012, 0.0008, -0.175), Vector3(0.012, 0.0008, -0.151), Vector3(-0.012, 0.0008, -0.151)]
	uc.call(d[0], d[1], d[2], DELIK_RENK, DELIK_RENK, DELIK_RENK, Vector3.UP)
	uc.call(d[0], d[2], d[3], DELIK_RENK, DELIK_RENK, DELIK_RENK, Vector3.UP)
	var cember := func(k: Array) -> Array:
		return range(12).map(func(i: int) -> Vector3:
			return Vector3(cos(TAU * i / 12.0) * float(k[1]), float(k[2]) + sin(TAU * i / 12.0) * float(k[1]) * 0.92, float(k[0])))
	for i in BOYNUZ.size() - 1:
		var parlak: Color = GOVDE_RENK.lerp(YUZ_RENK, 0.35)
		boru.call(cember.call(BOYNUZ[i]), cember.call(BOYNUZ[i + 1]), parlak, parlak, Vector3(0, (BOYNUZ[i][2] + BOYNUZ[i + 1][2]) * 0.5, (BOYNUZ[i][0] + BOYNUZ[i + 1][0]) * 0.5))
	var mi := MeshInstance3D.new()
	mi.name = "OrsGovde"
	mi.mesh = st.commit()
	mi.material_override = load("res://scripts/level/siper.gd")._dovme_demir()
	mi.position = Vector3(0, yuz, 0)
	mi.scale = Vector3.ONE * o
	kok.add_child(mi)


## İnce, dövülürken hafif bükülmüş demir şerit: rengi köşelerde (ışıksız), uçları kararmış
static func _demir(kok: Node3D, p: Vector3, guc: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := KOR.size()
	for i in n:
		var u := float(i) / (n - 1) * 2.0 - 1.0
		var c: Color = (KOR[0] as Color).lerp(KOR[i], guc)
		var o := Vector3(u * DEMIR.x * 0.5, 0.012 + 0.02 * maxf(absf(u) - 0.45, 0.0), 0.012 * u * u)
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(c if k.y > 0.0 else c.darkened(0.45))
			st.add_vertex(o + Vector3(0, k.y * DEMIR.y * 0.5, k.x * DEMIR.z * 0.5))
	for i in n - 1:
		for k in 4:
			var a := i * 4 + k
			var b := i * 4 + (k + 1) % 4
			for ix: int in [a, b, a + 4, b, b + 4, a + 4]:
				st.add_index(ix)
	for ix: int in [0, 2, 1, 0, 3, 2, n * 4 - 4, n * 4 - 3, n * 4 - 2, n * 4 - 4, n * 4 - 2, n * 4 - 1]:
		st.add_index(ix)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "KizginDemir"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	mi.rotation.y = PI * 0.5 + 0.2      # elle konmuş: yüze tam koşut değil
	kok.add_child(mi)
	if guc > 0.3:
		var l := OmniLight3D.new()
		l.light_color = Color("ff8a3c")
		l.light_energy = 0.2 * guc      # gündüz örsün tamamını pembeye boyuyordu
		l.omni_range = 0.7
		l.position = p + Vector3(0, 0.18, 0)
		kok.add_child(l)

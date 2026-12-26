extends Node3D
## OTAĞ KAPISI: baltayla yontulmuş direkler, kuşaklı iki kalas kanat, yaldızlı alemler, yazılı levha, iki yana dönen bez duvar (zokak);
## istenirse yanında dikili nöbet mızrakları ve askıda tören kaftanı. Kanatlar kapalı kurulur, çarpışması hazırdır.
##   var k := OtagKapisi.kur(self, Vector3(0, zemin_y, -50.2), {"yazi": tr("..."), "zokak_boy": 10.2})      # kapının yüzü +z
##   k.ac()   ·   k.ac(false)   ·   k.sol, k.sag (kanatlar)      # Ayarlar: AYAR tablosu; "zemin" (x, z dünyada → y) verilirse yanındakiler yere oturur

const MK := preload("res://scripts/level/mutfak.gd")
const ElYazi := preload("res://scripts/level/el_yazi.gd")
const BuroKoridor := preload("res://scripts/level/buro_koridor.gd")

const AYAR := {
	"yazi": "", "direk": Color("6a4028"),
	"zokak_yan": 6.75, "zokak_boy": 10.0,                               # bez duvarın kapının iki yanına ve arkaya uzunluğu (m; boy 0: yok)
	"kumas": "otag_kumas", "kumas_renk": Color(1.0, 0.93, 0.88), "zokak_direk": Color("8a2f26"),
	"cit": 4.55,                                                        # kapının iki yanını kapatan görünmez çit (0: yok)
	"mizrak": Vector3.INF, "kaftan": Vector3.INF,                       # kapıya göre yerleri (INF: yok); mızrak iki yana aynalanır
	"kaftan_renk": Color(0.56, 0.05, 0.055), "kaftan_sus": Color(0.68, 0.42, 0.13),
	"zemin": Callable(), "aci": 1.5, "ac_sn": 1.5, "ses": "wood_creak",
}

var ayar: Dictionary
var sol: Node3D
var sag: Node3D
var acik := false


static func kur(host: Node, yer: Variant, degis := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/level/otag_kapisi.gd") as GDScript).new()
	n.name = "OtagKapisi"
	n.ayar = AYAR.merged(degis, true)
	n.transform = yer if yer is Transform3D else Transform3D(Basis.IDENTITY, yer)
	host.add_child(n)
	n._kur()
	return n


## Doku ve modeller yüklü mü (değilse bölüm eski kapısını kurar)
static func var_mi() -> bool:
	return MekanDoku.var_mi("otag_kumas") and EsyaModel.var_mi("esya_kalas")


func _kur() -> void:
	_direkler()
	if float(ayar["zokak_boy"]) > 0.0:
		_zokak()
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(s * 2.05, 0, 0)
		add_child(leaf)
		_kanat(leaf, s)
		var col := Props.solid(leaf, Vector3(1.9, 3.4, 0.2), Vector3(-s * 0.95, 1.7, 0), Color(0, 0, 0, 0))
		col.get_child(0).visible = false
		if s < 0.0:
			sol = leaf
		else:
			sag = leaf
		if float(ayar["cit"]) > 0.0:
			var ct := Props.solid(self, Vector3(ayar["cit"], 1.2, 0.2), Vector3(s * (2.205 + float(ayar["cit"]) * 0.5), 0.6, 0), Color.WHITE)
			ct.get_child(0).visible = false
	if ayar["mizrak"] != Vector3.INF:
		_mizraklar()
	if ayar["kaftan"] != Vector3.INF:
		_kaftan_as()


func ac(on := true) -> void:
	acik = on
	if String(ayar["ses"]) != "":
		Audio.sfx_at(ayar["ses"], self, -2.0, 0.8)
	var a: float = float(ayar["aci"]) if on else 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(sol, "rotation:y", a, 0.05 if Stage.fast() else float(ayar["ac_sn"]))
	tw.tween_property(sag, "rotation:y", -a, 0.05 if Stage.fast() else float(ayar["ac_sn"]))


## Kapıya göre yer, zemine oturtulur
func _yer(p: Vector3) -> Vector3:
	var z: Callable = ayar["zemin"]
	if not z.is_valid():
		return p
	var g := to_global(p)
	g.y = float(z.call(g.x, g.z)) + p.y
	return to_local(g)


func _direkler() -> void:
	var o := Vector3.ZERO
	var koyu: Color = ayar["direk"]
	var d: Array = []
	for s: float in [-1.0, 1.0]:
		d.append([o + Vector3(s * 2.2, -0.2, 0), o + Vector3(s * 2.2, 4.62, 0), 0.19])
		d.append([o + Vector3(s * 2.2, 3.1, 0), o + Vector3(s * 1.25, 3.98, 0), 0.075])
	d.append([o + Vector3(-2.85, 4.02, 0), o + Vector3(2.85, 4.02, 0), 0.13])
	d.append([o + Vector3(-2.6, 4.5, 0), o + Vector3(2.6, 4.5, 0), 0.09])
	MK.direkler(self, d, koyu, 10)
	for s: float in [-1.0, 1.0]:
		for y: float in [3.93, 4.42]:
			Stage.rope_wrap(self, o + Vector3(s * 2.2, y, 0), 0.215, 0.0, 0.18, 4.0, 0.016, Color("a08256"))
		_alem(o + Vector3(s * 2.2, 4.62, 0), 1.0)
	# Levha: koyu kırmızı boyalı kalas, yaldız çerçeve
	MK.kalaslar(self, [[Vector3(3.0, 0.42, 0.07), o + Vector3(0, 4.26, 0.13), Color("6e1f1a")],
		[Vector3(3.08, 0.05, 0.09), o + Vector3(0, 4.48, 0.135), Color("b8903a")], [Vector3(3.08, 0.05, 0.09), o + Vector3(0, 4.04, 0.135), Color("b8903a")]])
	if String(ayar["yazi"]) != "":
		ElYazi.tabela(self, ayar["yazi"], o + Vector3(0, 4.26, 0.172), 34, Color("ecc85a"), Vector3.ZERO, 2.7)


## Zokak: kapıdan otağın iki yanına dönen bez duvar
func _zokak() -> void:
	var o := Vector3.ZERO
	var yan: float = ayar["zokak_yan"]
	var boy: float = ayar["zokak_boy"]
	for s: float in [-1.0, 1.0]:
		var kose: Array = [o + Vector3(s * 2.42, 0, 0), o + Vector3(s * yan, 0, 0), o + Vector3(s * (yan + 0.25), 0, -boy)]
		var u := 0.0
		var dd: Array = []
		for k in 2:
			var a: Vector3 = kose[k]
			var b: Vector3 = kose[k + 1]
			var n := maxi(2, roundi(a.distance_to(b) / 2.1))
			for i in n:
				var p := a.lerp(b, float(i) / n)
				var q := a.lerp(b, float(i + 1) / n)
				OtagHall.pileli(self, p + Vector3(0, 0, 0), q, 0.03, 2.02, ayar["kumas"], ayar["kumas_renk"],
					{"karo": 2.4, "u0": u, "pile": 1.4, "derin": 0.035, "sark": 0.05, "aski": 3})
				u += p.distance_to(q) / 2.4
				if i > 0 or k > 0:
					dd.append([p + Vector3(0, -0.2, 0), p + Vector3(0, 2.16, 0), 0.045])
					_alem(p + Vector3(0, 2.15, 0), 0.42)
			dd.append([a + Vector3(0, 2.0, 0), b + Vector3(0, 2.0, 0), 0.02])
		MK.direkler(self, dd, ayar["zokak_direk"], 20 + int(s))
		var sb := Props.solid(self, Vector3(0.2, 2.0, boy), Vector3(s * (yan + 0.15), 1.0, -boy * 0.5), Color.WHITE)
		sb.get_child(0).visible = false
		sb.set_meta("no_climb", true)


## Yaldızlı direk başı: boğum, küre, sivri uç (tek torna ağı)
func _alem(p: Vector3, k: float) -> void:
	var b := MK.Boya.new()
	b.torna(Transform3D(Basis.from_scale(Vector3.ONE * k), p), [Vector2(0.0, -0.04), Vector2(0.2, -0.03), Vector2(0.21, 0.03), Vector2(0.1, 0.07), Vector2(0.09, 0.11), Vector2(0.2, 0.2),
		Vector2(0.235, 0.29), Vector2(0.2, 0.38), Vector2(0.08, 0.46), Vector2(0.06, 0.5), Vector2(0.1, 0.55), Vector2(0.06, 0.61), Vector2(0.02, 0.78), Vector2(0.0, 0.8)],
		func(t: float, _a: float, g: float) -> Color: return Color("d8a83a").lerp(Color("8a6420"), clampf(0.45 * float(t < 0.35) + 0.4 * g, 0.0, 1.0)), 18)
	b.kur(self, "Alem")


## Kapı kanadı: yan yana kalaslar, üç kuşak, çapraz destek, dövme demir menteşe ve iri çiviler. s: -1 sol, 1 sağ
func _kanat(leaf: Node3D, s: float) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 40 + int(s)
	var l: Array = []
	var n := 6
	var w := 2.0 / n
	for i in n:
		var c := Color("7a5a38").lightened(rn.randf_range(0.0, 0.12)).darkened(rn.randf_range(0.0, 0.16))
		l.append([Vector3(w - 0.012, 3.4 + rn.randf_range(-0.03, 0.03), 0.07), Vector3(-s * (w * (i + 0.5)), 1.75, rn.randf_range(-0.006, 0.006)), c])
	var civi: Array = []
	for y: float in [0.55, 1.75, 2.95]:
		l.append([Vector3(1.94, 0.17, 0.055), Vector3(-s * 1.0, y, 0.055), Color("5a3c24")])
		l.append([Vector3(1.05, 0.07, 0.014), Vector3(-s * 0.53, y, 0.089), Color("2e2b2a")])
		for i in n:
			civi.append(Vector3(-s * (w * (i + 0.5)), y, 0.1))
	for q: Array in [[0.55, 1.75], [1.75, 2.95]]:
		var a := Vector3(-s * 0.12, q[0], 0.05)
		var b := Vector3(-s * 1.88, q[1], 0.05)
		l.append([Vector3(a.distance_to(b), 0.13, 0.045), (a + b) * 0.5, Color("5e4028"), Vector3(0, 0, rad_to_deg(atan2(b.y - a.y, b.x - a.x)))])
	if s > 0:      # binişme çıtası: kapalı kanatların arasındaki 10 cm'lik aralıktan avlu görünüyordu
		l.append([Vector3(0.15, 3.36, 0.045), Vector3(-s * 2.05, 1.75, 0.058), Color("5e4028")])
	MK.kalaslar(leaf, l)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.026
	sm.height = 0.036
	sm.radial_segments = 10
	sm.rings = 5
	mm.mesh = sm
	mm.instance_count = civi.size()
	for i in civi.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, civi[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Props.mat(Color("3a3634"), 0.0, false, "", false)
	leaf.add_child(mi)
	# Halka tokmak
	Props.ring(leaf, 0.055, 0.075, Vector3(-s * 1.8, 1.32, 0.105), Color("3a3634"), Vector3(90, 0, 0))


## Nöbet mızrakları: yerlerinin yanında toprağa dikili
func _mizraklar() -> void:
	for s: float in [-1.0, 1.0]:
		var sp := Node3D.new()
		sp.name = "NobetMizragi"
		add_child(sp)
		sp.position = _yer(ayar["mizrak"] * Vector3(s, 1, 1)) + Vector3(0, 0.28, 0)
		sp.rotation_degrees = Vector3(-3.0, 0, -s * 2.5)
		Blades.mizrak(sp, -0.4, 2.7, 0.025)


## Askıda tören kaftanı
func _kaftan_as() -> void:
	var k := Node3D.new()
	k.name = "TorenKaftani"
	add_child(k)
	k.position = _yer(ayar["kaftan"])
	k.rotation.y = -0.3
	MK.direkler(k, [[Vector3(-0.42, -0.05, -0.16), Vector3(0, 1.0, 0), 0.026], [Vector3(0.42, -0.05, -0.16), Vector3(0, 1.0, 0), 0.026], [Vector3(0, -0.05, 0.34), Vector3(0, 1.0, 0.0), 0.026],
		[Vector3(0, 0.96, 0), Vector3(0, 1.93, 0), 0.028], [Vector3(-0.36, 1.78, 0), Vector3(0.36, 1.79, 0), 0.02]], Color("5a3a22"), 17)
	var kr := BuroKoridor
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	kr._giysi(st, {"yer": Vector3(0, 1.86, 0), "yaw": 0.0, "renk": ayar["kaftan_renk"], "sus": ayar["kaftan_sus"], "boy": 1.52, "etek": 0.36, "kol": 0.86, "agiz": 0.1, "faz": 1.3})
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Kaftan"
	mi.mesh = st.commit()
	# Kumaş malzemesi arka yüzü karartır; giysi ağının dışı ters sarılı: kaftan siyaha dönüyordu (9'daki gibi)
	var mal := kr._kumas_mal().duplicate() as ShaderMaterial
	var sh := Shader.new()
	sh.code = mal.shader.code.replace("if (!FRONT_FACING) c *= 0.35;", "")
	mal.shader = sh
	mi.material_override = mal
	k.add_child(mi)
	MK.kati(self, Vector3(0.8, 1.8, 0.5), k.position + Vector3(0, 0.9, 0))

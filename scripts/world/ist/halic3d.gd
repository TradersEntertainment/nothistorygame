extends RefCounted
## class_name YOK (preload ile). HALİÇ GÖRÜNÜŞÜ: 18B'nin top mevzisinin çevresi, Blender ekiplerinin parçalarıyla (assets/models/g/halic):
## gök ve su (P8), zemin (P10), ordugâh, köprü, gemi (P11), ağaç (P9), anıt (P12), ev (P4), yan ve uzak surlar (Atölye).
## · Yalnız GÖRÜNÜŞ. Eski dünya her zamanki gibi kurulur; yerine yenisi gelen düğüm `layers = 0` ile çizimden çıkar. `visible = false`
##   KULLANILMAZ: WorldWalk görünmeyenin çarpışmasını da kapatır. Yeni düğümler "no_walk" taşır.
## · Yerel eksen bölümünki: su z 0…62, sur z 62, +x Haliç'in ağzı. `D` = dünya → yerel dönüşüm (World1453 bölge "horn_bridge").
## · Işık tek satır (GUN): bütün parçalara aynı gök, ufuk, yer ışığı yazılır. Parçaların güneşi 2,344'e göre ayarlıdır; bölümün askerleri
##   ve sur ailesi 1,25 ile doğru durur → sahnenin güneşi 1,25, parçalar payı `gunes_kat` ile kendileri büyütür.
const R := "res://assets/models/g/halic/"
const ISIK := preload("res://scripts/world/ist/dis_isik.gd")
const AILE := preload("res://scripts/world/ist/sur_aile.gd")
const SU_OLAY := preload("res://scripts/world/ist/su_olay.gd")
const TASKIT := preload("res://scripts/world/ist/tas_kit.gd")
const KISI := preload("res://scripts/world/ist/uzak_kisi.gd")
const SAPLAMA := preload("res://scripts/npc/spear_loop.gd")
const NOBET := preload("res://scripts/world/ist/sur_nobet.gd")
const SUR_OKCU := preload("res://scripts/world/ist/sur_okcu.gd")
const UZAK_SALLA := preload("res://scripts/level/far_sway.gd")
const DIS_TON := Color(0.90, 0.868, 0.84)      # dış yüzün resmi × ton: uzaktaki pişmiş surla aynı ortalama
const SUR18B := preload("res://scripts/world/ist/sur_18b_veri.gd")
const SOHBET := preload("res://scripts/world/ist/sur_sohbet.gd")
const GUNES := 1.25
const KAT := 2.344 / GUNES
const GUN := {"gunes_donus": [-36, 108], "gunes_renk": "fff1dc", "gunes_enerji": 2.344, "golge_m": 90.0, "gok_ust": [0.3676, 0.4902, 0.7108],
	"gok_ufuk": [0.5392, 0.5637, 0.5882], "yer_sekme": [0.3676, 0.3186, 0.2451], "poz": 0.92, "son": 1.0, "islak": 0.0}
const KAYMA := 0.318               # bulut şeridinin başlangıç yönü (0–1): hangi kümenin hangi bakışa düştüğü
const SUR_Z := 62.0
const YOL_Y := 9.6
const KULE_Y := 14.6
const KEMER_EN := [0.0, 0.20, -0.24, 0.10, 0.27, -0.14, -0.27, 0.22, 0.06, -0.25, 0.18, -0.13, 0.0]
const KEMER_BOY := [1.0, 0.93, 1.03, 0.89, 1.02, 0.95, 0.88, 1.04, 0.92, 1.0, 0.87, 0.97]
const SEC_YARI := 1.5               # köprü bölümünün yarı boyu (chapter18b SEC_LEN 3)
const ADIM := 34.0                 # iki kule ekseni arası (mevzininki ±17)
const YAKIN_SUR := 51.0            # yakın aile bu kulenin ekseninde biter, ötesi uzak_sur

static var GOK: GDScript
static var P: GDScript             # ordugah3d
static var OBA: GDScript
static var BITKI: GDScript
static var ARAZI: GDScript


static func var_mi() -> bool:
	return ResourceLoader.exists(R + "gok/su.gdshader") and ResourceLoader.exists(R + "sur/uzak_sur.glb") and ResourceLoader.exists(R + "ordu/kopru.glb") \
		and ResourceLoader.exists(R + "zemin/zemin3d_renk.webp") and ResourceLoader.exists(R + "ev/ev.glb") and ResourceLoader.exists(R + "anit/blakherna.glb") \
		and not OS.get_cmdline_user_args().has("--halic3d=0")


static func _yukle() -> void:
	GOK = load(R + "gok/ist_gok.gd")
	P = load(R + "ordu/ordugah3d.gd")
	OBA = load(R + "ordu/oba.gd")
	BITKI = load(R + "bitki/bitki3d.gd")
	for c in 2:
		_servi_sac(c)
	ARAZI = load(R + "zemin/arazi3d.gd")


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


# ================================================================ gök ve ışık

## Bölümün WorldEnvironment'ı ağaca girmeden önce çağrılır.
static func isik(we: WorldEnvironment, gunes: DirectionalLight3D) -> void:
	_yukle()
	var e := we.environment
	e.set_meta("kendi_tonu", true)          # Look'un gündüz ayarı aşağıda aynen kurulur; pozlama ve ortam GUN satırından
	gunes.rotation_degrees = Vector3(GUN["gunes_donus"][0], GUN["gunes_donus"][1], 0)
	gunes.light_color = Color(GUN["gunes_renk"])
	gunes.light_energy = GUNES
	gunes.shadow_enabled = true
	gunes.directional_shadow_max_distance = GUN["golge_m"]
	gunes.directional_shadow_split_1 = 0.26
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = GUN["poz"]
	var u: Vector3 = _v(GUN["gok_ust"]) * 0.45 + _v(GUN["gok_ufuk"]) * 0.35 + _v(GUN["yer_sekme"]) * 0.2
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Enerji 0,9'un altında kalmalı: karakter kodu (g_deri.gd _gece) üstünü "gündüz" sayıp dış çizgi açar, askerlerin bugünkü görünüşü değişir
	e.ambient_light_color = Color(u.x / 0.85, u.y / 0.85, u.z / 0.85).linear_to_srgb()
	e.ambient_light_energy = 0.85
	e.fog_enabled = true
	e.fog_density = 0.0011
	e.fog_light_color = GOK.sis_renk("gunduz")
	e.fog_sky_affect = 0.0
	e.fog_aerial_perspective = 0.0
	e.fog_sun_scatter = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.glow_hdr_threshold = 0.95
	e.glow_bloom = 0.03
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.08
	e.adjustment_color_correction = Look._grade(Color("3c4a6e"), Color("fff0d6"))
	var gm := GOK.kur(e, "gunduz", gunes) as ShaderMaterial
	gm.set_shader_parameter("disk", 1.0)
	gm.set_shader_parameter("yon_kayma", KAYMA)
	gm.set_shader_parameter("yumusak", float(OS.get_environment("YUMUSAK")) if OS.get_environment("YUMUSAK") != "" else 0.3)
	ISIK.elle(e, _v(GUN["gok_ust"]), _v(GUN["gok_ufuk"]), _v(GUN["yer_sekme"]))


## Parçaların malzemelerine GUN satırını yazar (malzemeler kurulduktan sonra bir kez daha çağrılabilir)
static func _malzeme_isik(gunes: DirectionalLight3D) -> void:
	BITKI.isik(GUN)
	BITKI.mat().set_shader_parameter("gunes_kat", KAT)
	BITKI.mat().set_shader_parameter("cicek_doy", 0.66)      # erguvan karenin en doygun rengiydi
	for ad: String in ["kumas", "esya", "sancak"]:
		(P.malzeme(ad) as ShaderMaterial).set_shader_parameter("gunes_kat", KAT)
	P.isik(GUN, gunes)
	OBA.zemin(_zemin_mal("kiyi_zemin", 0.0))
	OBA.iz_malzeme().set_shader_parameter("gunes_kat", KAT)


# ================================================================ kurulum

class Is:
	var b: Node3D                      # bölüm
	var kok: Node3D                    # yeni görünüşün kökü (yerel eksen)
	var dunya: Node3D                  # SiegeField
	var D := Transform3D.IDENTITY      # dünya → yerel
	var gunes: DirectionalLight3D
	var su: ShaderMaterial
	var atla: PackedStringArray
	var t0 := 0

	func acik(ad: String) -> bool:
		return not ad in atla

	func sure(ad: String) -> void:
		var t := Time.get_ticks_msec()
		print("HALIC3D ", ad, " ms=", t - t0)
		t0 = t


## eski: dünyayı kuran satırların bölüme eklediği düğümler
static func kur(b: Node3D, gunes: DirectionalLight3D, eski: Array) -> void:
	var s := Is.new()
	s.b = b
	s.gunes = gunes
	s.atla = OS.get_environment("HALIC_ATLA").split(",", false)
	s.t0 = Time.get_ticks_msec()
	s.kok = Node3D.new()
	s.kok.name = "Halic3D"
	s.kok.set_meta("no_walk", true)
	s.kok.set_meta("no_bake", true)
	b.add_child(s.kok)
	for c in b.get_children():
		if c is SiegeField:
			s.dunya = c
	s.D = s.dunya.transform
	_sD = s.D.affine_inverse()
	_malzeme_isik(gunes)
	_eskiyi_gizle(s, eski)
	s.sure("gizle")
	if s.acik("su"):
		_su(s)
		s.sure("su")
	if s.acik("sur"):
		_tepe_moloz(b)
		_yan_sur(s)
		s.sure("sur")
	if s.acik("kiyi"):
		var k := _pisik(s, "kiyi", _kiyi)
		s.sure("kiyi")
		_insan_oturt(s, eski, k.get_meta("cadir", PackedVector3Array()))
		_gemiler(s, eski)
		s.sure("gemi")
		KISI.uygula(b, Vector3(-0.25, YOL_Y, SUR_Z - 1.4))
		_kayik_eri(b)
		s.sure("kisi")
	_sehir_yasam(s)
	s.sure("bahce")
	if s.acik("kopru"):
		_kopru(s)
		_enkaz(s)
		s.sure("kopru")
	if s.acik("anit"):
		_anitlar(s)
		s.sure("anit")
	if s.acik("sehir"):
		_pisik(s, "sehir", _sehir)
		s.sure("sehir")
	for n: Node in s.kok.find_children("*", "Node", true, false):
		n.set_meta("no_walk", true)


# ---------------------------------------------------------------- eski görünüş

## İnsan (kalabalık kaydı, karakter) çizilmeye devam eder
static func _insan(n: Node) -> bool:
	if n is Person or n is Soldier or n.has_meta("crowd_spec"):
		return true
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.mesh != null and not n.has_meta("gmodel"):
		var a := (n as MultiMeshInstance3D).multimesh.mesh.get_aabb().size
		return a.y > 1.7 and a.y < 3.4 and a.x < 1.3 and a.z < 0.9 and a.y > 1.8 * maxf(a.x, a.z)
	return false


static func _gizle(n: Node) -> void:
	if _insan(n):
		return
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = 0
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_gizle(c)


static func _eskiyi_gizle(s: Is, eski: Array) -> void:
	for n: Node in eski:
		_gizle(n)
	# Dünya yakın evleri göz yaklaştıkça sonradan kurar: gelen düğüm de çizilmesin
	var dunya: Node3D = s.dunya
	var sonra := func(n: Node) -> void:
		if n is GeometryInstance3D and is_instance_valid(dunya) and dunya.is_ancestor_of(n) and not _insan(n):
			(n as GeometryInstance3D).layers = 0
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var agac := s.b.get_tree()
	agac.node_added.connect(sonra)
	s.kok.tree_exiting.connect(func() -> void: agac.node_added.disconnect(sonra))


# ---------------------------------------------------------------- çoklu ağ

static func _coklu(kok: Node3D, m: Mesh, xs: Array, cols: Array = [], cus: Array = [], golge := true, mat: Material = null, bas := 0.0, son := 0.0) -> MultiMeshInstance3D:
	if xs.is_empty() or m == null:
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = not cus.is_empty()
	mm.mesh = m
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, cols[i] if not cols.is_empty() else Color.WHITE)
		if not cus.is_empty():
			mm.set_instance_custom_data(i, cus[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mat:
		mi.material_override = mat
	mi.visibility_range_begin = bas
	mi.visibility_range_end = son
	kok.add_child(mi)
	return mi


static func _yy(yaw_derece: float, yer: Vector3, olcek := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_derece)) * Basis.from_scale(Vector3.ONE * olcek), yer)


# ---------------------------------------------------------------- pişirme

## Arazi, oba ve şehir yerleşimi GDScript'te ~25 sn sürer: bir kez kurulup sahne dosyasına yazılır (HALIC_PISIR=1), oyun dosyayı açar.
## Kütüphane ağları (çadır, ağaç, ev …) ve ortak malzemeler dosyaya girmez; adları "ag" / "mal" üst verisinde durur.
const PISIK := R + "pisik/"


static func _mal_ad(m: Material) -> String:
	if m == null:
		return ""
	for ad: String in ["kumas", "esya", "sancak"]:
		if m == P.malzeme(ad):
			return ad
	if m == OBA._izmat:
		return "iz"
	if m == OBA._alevmat:
		return "alev"
	if m == OBA._dumanmat:
		return "duman"
	if m == BITKI.mat():
		return "bitki"
	for k: String in _mal:
		if m == _mal[k]:
			return k
	push_error("HALIC3D bilinmeyen malzeme " + str(m))
	return ""


static func _mal_al(ad: String) -> Material:
	match ad:
		"kumas", "esya", "sancak":
			return P.malzeme(ad)
		"iz":
			return OBA.iz_malzeme()
		"alev":
			OBA._alev()
			return OBA._alevmat
		"duman":
			if OBA._dumanmat == null:
				OBA._dumanmat = ShaderMaterial.new()
				OBA._dumanmat.shader = OBA.DUMAN
			return OBA._dumanmat
		"bitki":
			return BITKI.mat()
		"kiyi_zemin":
			return _zemin_mal("kiyi_zemin", 0.0)
		"sehir_zemin":
			return _zemin_mal("sehir_zemin", 0.0)
		"uzak":
			return _uzak_mal()
		"ev":
			return _ev_mal()
	return null


static func _ag_ad(m: Mesh) -> String:
	for q: Array in [["P", P._ag], ["B", BITKI._ag]]:
		var k: Variant = (q[1] as Dictionary).find_key(m)
		if k != null:
			return "%s:%s" % [q[0], k]
	for yol: String in _aglar:
		var k: Variant = (_aglar[yol] as Dictionary).find_key(m)
		if k != null:
			return "G:%s|%s" % [yol, k]
	return ""


static func _ag_al(ad: String) -> Mesh:
	var k := ad.substr(2)
	if ad.begins_with("P:"):
		if not P._ag.has(k):
			for d: String in ["cadir_koni", "cadir_can", "cadir_catma", "cadir_kil", "cadir_barinak", "cadir_buyuk"]:
				P._ac(d, "kumas")
			for d: String in ["ocak", "esya", "kopru", "gemi"]:
				P._ac(d, "esya")
			P._ac("sancak", "kumas")
			for d in DirAccess.get_files_at(R + "ordu"):
				if d.begins_with("cadir_") and d.contains(".glb"):
					P._ac(d.get_slice(".", 0), "kumas")
		return P._ag.get(k)
	if ad.begins_with("B:"):
		if not BITKI._ag.has(k):
			var a := k.rsplit("_", true, 2)
			BITKI.agac(a[0], int(a[2].trim_prefix("k")), "abc".find(a[1]))
		return BITKI._ag.get(k)
	return _glb(k.get_slice("|", 0)).get(k.get_slice("|", 1))


static func _yuzler(m: Mesh) -> Array:
	return range(m.get_surface_count()).map(func(i: int) -> String: return _mal_ad(m.surface_get_material(i)))


static func _dondur(kok: Node3D) -> void:
	for n: Node in kok.find_children("*", "", true, false):
		n.owner = kok
		if not n is GeometryInstance3D:
			continue
		var g := n as GeometryInstance3D
		if g.material_override:
			g.set_meta("mal", _mal_ad(g.material_override))
			g.material_override = null
		var mm: MultiMesh = (g as MultiMeshInstance3D).multimesh if g is MultiMeshInstance3D else null
		var m: Mesh = mm.mesh if mm else (g as MeshInstance3D).mesh
		var ad := _ag_ad(m)
		if ad != "":
			g.set_meta("ag", ad)
			if mm:
				mm.mesh = null
			else:
				(g as MeshInstance3D).mesh = null
		elif m == OBA._alevag:
			g.set_meta("ag", "alev")
			(g as MeshInstance3D).mesh = null
		else:
			if not m.has_meta("yuz"):
				m.set_meta("yuz", _yuzler(m))
				for i in m.get_surface_count():
					m.surface_set_material(i, null)


static func _coz(kok: Node3D) -> void:
	for g: GeometryInstance3D in kok.find_children("*", "GeometryInstance3D", true, false):
		if g.has_meta("mal"):
			g.material_override = _mal_al(g.get_meta("mal"))
		var mm: MultiMesh = (g as MultiMeshInstance3D).multimesh if g is MultiMeshInstance3D else null
		if g.has_meta("ag"):
			var ad: String = g.get_meta("ag")
			var m: Mesh = OBA._alev() if ad == "alev" else _ag_al(ad)
			if m == null:
				push_error("HALIC3D ağ yok " + ad)
			if mm:
				mm.mesh = m
			else:
				(g as MeshInstance3D).mesh = m
		else:
			var m: Mesh = mm.mesh if mm else (g as MeshInstance3D).mesh
			if m.has_meta("yuz"):
				var y: Array = m.get_meta("yuz")
				for i in y.size():
					if y[i] != "":
						m.surface_set_material(i, _mal_al(y[i]))


static func _pisik(s: Is, ad: String, kurucu: Callable) -> Node3D:
	var yol := PISIK + ad + ".scn"
	var pisir := ad in OS.get_environment("HALIC_PISIR").split(",", false)
	if pisir or not ResourceLoader.exists(yol):
		var n := Node3D.new()
		n.name = ad.capitalize()
		s.kok.add_child(n)
		kurucu.call(s, n)
		s.sure(ad + " kuruldu")
		if not pisir:
			return n
		_dondur(n)
		var ps := PackedScene.new()
		ps.pack(n)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PISIK))
		var hata := ResourceSaver.save(ps, yol, ResourceSaver.FLAG_COMPRESS)
		print("HALIC3D pisti ", yol, " hata=", hata, " bayt=", FileAccess.get_file_as_bytes(yol).size())
		n.free()
	var k: Node3D = (ResourceLoader.load(yol, "", ResourceLoader.CACHE_MODE_IGNORE if pisir else ResourceLoader.CACHE_MODE_REUSE) as PackedScene).instantiate()
	_coz(k)
	var zm := ad + "_zemin"
	if k.has_meta("asinma"):
		var alan: Rect2 = k.get_meta("asinma_alan")
		var m: ShaderMaterial = _mal_al(zm)
		m.set_shader_parameter("asinma", k.get_meta("asinma"))
		m.set_shader_parameter("asinma_alan", Vector4(alan.position.x, alan.position.y, alan.size.x, alan.size.y))
		m.set_shader_parameter("asinma_acik", 1.0)
	s.kok.add_child(k)
	return k


# ================================================================ su

static func _su(s: Is) -> void:
	var m := ShaderMaterial.new()
	m.shader = load(R + "gok/su.gdshader")
	m.set_shader_parameter("dalga_doku", load(R + "gok/su_dalga.png"))
	m.set_shader_parameter("leke_doku", load(R + "gok/su_leke.png"))
	m.set_shader_parameter("foam_width", 0.0)
	m.set_shader_parameter("wave_height", 0.12)
	m.set_shader_parameter("kiyi_kopuk", 0.9)
	m.set_shader_parameter("berraklik", 0.9)
	m.render_priority = -10
	GOK.su(m, "gunduz", s.gunes)
	# Surun yansıması düzlemden: üst kenar, dişler, tuğla kuşakları
	m.set_shader_parameter("kiyi_duvar", Vector4(-130.0, SUR_Z - 0.05, 700.0, SUR_Z - 0.05))
	m.set_shader_parameter("kiyi_boy", 10.9)
	m.set_shader_parameter("kiyi_mazgal", Vector4(2.5, 0.48, 0.55, 0.0))
	m.set_shader_parameter("kiyi_kusak", Vector2(3.4, 4.8))
	m.set_shader_parameter("bulut_kayma", KAYMA)
	m.set_shader_parameter("ayna_ekran", float(OS.get_environment("AYNA")) if OS.get_environment("AYNA") != "" else 1.0)
	m.set_shader_parameter("orta_dalga", float(OS.get_environment("ORTA")) if OS.get_environment("ORTA") != "" else 0.5)
	ISIK.ekranla(m)
	m.set_shader_parameter("sur_ayak", Vector4(17.0, ADIM, 3.72, SUR_Z - 0.39))
	m.set_shader_parameter("sur_iskele", Vector4(-7.5, 1.85, SUR_Z - 2.31, 0.0))
	s.su = m
	var u: ShaderMaterial = m.duplicate()
	ISIK.ekranla(u)
	for k: String in ["wave_height", "ripple"]:
		u.set_shader_parameter(k, 0.0)
	var w := func(r: Rect2, mat: Material, adim: float) -> void:
		var pm := PlaneMesh.new()
		pm.size = r.size
		if adim > 0.0:
			pm.subdivide_width = int(r.size.x / adim)
			pm.subdivide_depth = int(r.size.y / adim)
		var mi := MeshInstance3D.new()
		mi.name = "Su3D"
		mi.mesh = pm
		mi.material_override = mat
		mi.position = Vector3(r.get_center().x, 0.0, r.get_center().y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.kok.add_child(mi)
	var olay: Node3D = SU_OLAY.new()
	olay.name = "SuOlay"
	olay.gunes = -s.gunes.global_basis.z
	olay.okcu = s.b.find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return is_instance_of(n, SU_OLAY.OKCU))
	s.kok.add_child(olay)
	w.call(Rect2(-260, -210, 520, 273), m, 2.0)
	w.call(Rect2(-2600, -900, 2340, 963), u, 0.0)
	w.call(Rect2(260, -900, 1400, 963), u, 0.0)
	w.call(Rect2(-260, -900, 520, 690), u, 0.0)


# ================================================================ yan surlar

static func _uzak_mal() -> Material:
	if not _mal.has("uzak"):
		var d := R + "sur/uzak_sur_"
		_mal["uzak"] = ISIK.malzeme(load(d + "renk.webp"), load(d + "orm.webp"), load(d + "normal.webp"), {"ton": AILE.TON, "ton_ornek": 1.0})
	return _mal["uzak"]


static var _mal := {}
static var _aglar := {}


static func _glb(yol: String) -> Dictionary:
	if not _aglar.has(yol):
		var t := {}
		var n: Node = (load(yol) as PackedScene).instantiate()
		for q in [n] + n.find_children("*", "MeshInstance3D", true, false):
			if q is MeshInstance3D:
				t[String(q.name)] = (q as MeshInstance3D).mesh
		n.free()
		_aglar[yol] = t
	return _aglar[yol]


static func _yan_sur(s: Is) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1839
	var L := {}
	var ek := func(k: String, x: float, y: float, z: float, don: float) -> void:
		if not L.has(k):
			L[k] = []
		L[k].append([x, y, z, don])
	for yon: float in [-1.0, 1.0]:
		_ornek_kesim(ek, r, yon * ADIM)
		_ornek_kule(ek, r, yon * YAKIN_SUR)
	var r2 := RandomNumberGenerator.new()      # öbür kesimlerin zarı değişmesin
	r2.seed = 2207
	_ornek_kesim(ek, r2, 2.0 * ADIM)            # kayıktan bakınca soldaki ilk uzak kesim bulanık bir perde gibi duruyordu
	_ornek_kule(ek, r2, YAKIN_SUR + ADIM)
	var g: Node3D = AILE.kur(s.kok, L, Vector3(0, 0, SUR_Z))
	g.name = "YanSur"
	# ötesi: uzak modüller (120 m'ye kadar k1, sonra k2)
	var U := {}
	var uc := func(ad: String, xf: Transform3D, ton: float) -> void:
		var uz := Vector2(xf.origin.x, xf.origin.z - SUR_Z + 28.0).length()
		var a := ad + ("" if uz < 125.0 else "_k2")
		var ck := a + "|" + str(int(floor(xf.origin.x / 420.0)))
		if not U.has(ck):
			U[ck] = [[], []]
		U[ck][0].append(xf)
		U[ck][1].append(Color(ton, 0, 0, 0))
	var harf := [0, 0]
	var beden := func(a: float, b: float, hh: float, ton: float) -> void:
		var boy := b - a
		var n := maxi(1, int(round(boy / 2.5)))
		var sx := boy / (2.5 * n)
		var x := a
		var kalan := n
		while kalan > 0:
			var iki := kalan >= 2
			var uz := (5.0 if iki else 2.5) * sx
			var t: String
			if iki:
				var h := r.randi() % (3 if r.randf() < 0.22 else 2)
				if h == harf[0]:
					h = (h + 1) % 2
				harf[0] = h
				t = "UzakTepe5" + "ABC"[h]
			else:
				t = "UzakTepe2" + "AB"[r.randi() % 2]
			var ton2 := ton + r.randf_range(-0.01, 0.01)
			uc.call(t, Transform3D(Basis.from_scale(Vector3(sx, 1, 1)), Vector3(x, hh, SUR_Z)), ton2)
			var y := hh - 4.8
			while y > 3.6:
				var gv: String
				if iki:
					var h2 := r.randi() % (4 if r.randf() < 0.3 else 2)
					if h2 == harf[1]:
						h2 = (h2 + 1) % 2
					harf[1] = h2
					gv = "UzakGovde5" + "ABCD"[h2]
				else:
					gv = "UzakGovde2" + "AB"[r.randi() % 2]
				uc.call(gv, Transform3D(Basis.from_scale(Vector3(sx, 1, 1)), Vector3(x, y, SUR_Z)), ton2)
				y -= 4.8
			uc.call("UzakDip5" + "AB"[r.randi() % 2] if iki else "UzakDip2A", Transform3D(Basis.from_scale(Vector3(sx, 1, 1)), Vector3(x, 0, SUR_Z)), ton2)
			x += uz
			kalan -= 2 if iki else 1
	var kule := func(cx: float, th: float, ton: float) -> void:
		var don := float(r.randi() % 4) * PI * 0.5
		uc.call("UzakKuleTepe" + "AB"[r.randi() % 2], Transform3D(Basis(Vector3.UP, don), Vector3(cx, th, SUR_Z)), ton)
		var y := th - 4.8
		var i := 0
		while y > 3.6:
			uc.call("UzakKuleGovde" + "BA"[i % 2], Transform3D(Basis(Vector3.UP, don), Vector3(cx, y, SUR_Z)), ton)
			y -= 4.8
			i += 1
		uc.call("UzakKuleDip", Transform3D(Basis(Vector3.UP, don), Vector3(cx, 0, SUR_Z)), ton)
	for q: Array in [[1.0, 1560.0], [-1.0, 126.0]]:
		var yon: float = q[0]
		var t := YAKIN_SUR + (ADIM if yon > 0.0 else 0.0)
		while t < float(q[1]):
			var t2 := t + ADIM
			var ton := 1.0 + r.randf_range(-0.04, 0.04)
			var a := yon * (t + 3.1)
			var b := yon * t2
			beden.call(minf(a, b), maxf(a, b), YOL_Y, ton)
			kule.call(yon * t2, KULE_Y + [0.0, 0.0, 1.2, -0.6][r.randi() % 4], ton)
			t = t2
	var ag := _glb(R + "sur/uzak_sur.glb")
	for ck: String in U:
		var ad: String = ck.get_slice("|", 0)
		if not ag.has(ad):
			push_error("HALIC3D uzak sur yok: " + ad)
			continue
		_coklu(s.kok, ag[ad], U[ck][0], [], U[ck][1], not ad.ends_with("_k2"), _uzak_mal())


## Mevzinin iki kulesi arasındaki kesimin (27,8 m) kapısız, tanınır parçasız örneği; ox: kesimin ortası
static func _ornek_kesim(ek: Callable, r: RandomNumberGenerator, ox: float) -> void:
	var son := ""
	for i in 6:
		var x := ox - 15.0 + i * 5.0
		var alt: String = ["sur_yuz_a/SurYuzAAlt", "sur_yuz_b/SurYuzBAlt"][(i + int(ox > 0.0)) % 2]
		var ust: String = ["sur_yuz_a/SurYuzAIki", "sur_yuz_b/SurYuzB", "sur_yuz_a/SurYuzA", "sur_yuz_b/SurYuzBIki"][r.randi() % 4]
		if ust == son:
			ust = "sur_yuz_b/SurYuzB" if son.begins_with("sur_yuz_a") else "sur_yuz_a/SurYuzA"
		son = ust
		ek.call(alt, x, 0.0, 0.0, 0.0)
		ek.call(ust, x, 4.8, 0.0, 0.0)
		ek.call("sur_yuz_b/SurYuzBAlt" if i % 2 == 0 else "sur_yuz_a/SurYuzAAlt", x + 5.0, 0.0, 3.0, 180.0)
		ek.call("sur_yuz_a/SurYuzAIki" if i % 2 == 0 else "sur_yuz_b/SurYuzBIki", x + 5.0, 4.8, 3.0, 180.0)
		ek.call(["sur_dip/SurDipA", "sur_dip/SurDipB"][r.randi() % 2], x, 0.0, 0.0, 0.0)
	for i in 12:
		var x := ox - 15.25 + i * 2.5
		ek.call("konsol/Konsol" + "ABACBAABCABA"[i], x, 9.62, 0.0, 0.0)
		var m: String = "abacbabacaab"[(i + int(ox > 0.0) * 5) % 12]
		ek.call("mazgal_%s/Mazgal%s" % [m, m.to_upper()], ox - 14.6 + i * 2.5, 9.62, -1.4, 0.0)
		ek.call(["yol_a/YolA", "yol_b/YolB"][i % 2], ox - 14.6 + i * 2.5, 9.62, -1.4, 0.0)
		ek.call("merdiven/YolIc", ox - 14.6 + i * 2.5, 9.62, 0.0, 0.0)
		if i % 4 == 1:
			ek.call("leke/Akinti" + "ABCD"[(i / 4 + int(ox > 0.0)) % 4], x, 7.66, 0.0, 0.0)
	for i in 6:      # kesintisiz: A ile B'nin kenarları birbirine uyar
		ek.call(["leke/NemA", "leke/NemB"][(i + int(ox < 0.0)) % 2], ox - 15.0 + i * 5.0, 0.0, 0.0, 0.0)
	ek.call("bitki/KapariA", ox - 6.3, 7.62, -0.03, 8.0)
	ek.call("bitki/KapariB", ox + 7.1, 3.42, -0.03, 12.0)
	ek.call("bitki/KapariC", ox + 2.4, 6.85, -0.03, 354.0)


## Kule tacının kırık dişinde iki moloz taşı oturduğu taşın 15 cm üstünde, boşlukta duruyordu (hazır ağın kendi kusuru): yüzeye iner.
static func _tepe_moloz(b: Node3D) -> void:
	var eski := AILE._ag("kule_tepe", "KuleTepeB") as ArrayMesh
	if eski == null or eski.has_meta("moloz"):
		return
	var yeni := ArrayMesh.new()
	for i in eski.get_surface_count():
		var A := eski.surface_get_arrays(i)
		var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
		for j in v.size():
			var p := v[j]
			if p.x > 1.27 and p.x < 1.61 and p.y > 0.91 and p.y < 1.08 and p.z > -0.36 and p.z < -0.03:
				v[j] = p - Vector3(0, 0.155, 0)
		A[Mesh.ARRAY_VERTEX] = v
		yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
		yeni.surface_set_material(i, eski.surface_get_material(i))
	yeni.set_meta("moloz", true)
	(AILE._sahne["kule_tepe"] as Dictionary)["KuleTepeB"] = yeni
	for n: MultiMeshInstance3D in b.find_children("*", "MultiMeshInstance3D", true, false):
		if n.multimesh and n.multimesh.mesh == eski:
			n.multimesh.mesh = yeni


static func _ornek_kule(ek: Callable, r: RandomNumberGenerator, cx: float) -> void:
	var y4 := [[cx - 3.1, -3.1, 0.0], [cx - 3.1, 3.1, 90.0], [cx + 3.1, 3.1, 180.0], [cx + 3.1, -3.1, 270.0]]
	var tur := 2 if cx < 0.0 else 1
	for i in 4:
		var q: Array = y4[i]
		var e2 := func(k: String, y: float) -> void: ek.call(k, q[0], y, q[1], q[2])
		e2.call("kule_dip/KuleDip", 0.0)
		e2.call(["kule_yuz_b/KuleYuzBAlt", "kule_yuz_a/KuleYuzAAlt"][(i + tur) % 2], 0.0)
		e2.call(["kule_yuz_a/KuleYuzA", "kule_yuz_b/KuleYuzB"][(i + tur) % 2], 4.8)
		e2.call("kule_yuz_k/KuleYuzK" if i % 2 == 1 else ["kule_yuz_a/KuleYuzA", "kule_yuz_b/KuleYuzB"][(i / 2 + tur) % 2], 9.6)
		e2.call(["kule_tepe/KuleTepeA", "kule_tepe2/KuleTepeC"][tur - 1] if i != (r.randi() % 4) else ["kule_tepe/KuleTepeB", "kule_tepe2/KuleTepeD"][tur - 1], KULE_Y)
		e2.call("leke/NemKule", 0.0)
	ek.call("kule_teras/KuleTeras", cx - 3.1, KULE_Y, -3.1, 0.0)
	ek.call("kule_tepe/KuleKapak", cx + 0.8, KULE_Y, 1.2, 0.0)


# ================================================================ karşı kıyı

static func _gur(x: float, z: float) -> float:
	return sin(x * 0.061 + 1.3) * cos(z * 0.053 + 0.4) + 0.5 * sin(x * 0.17 + z * 0.13) + 0.25 * sin(x * 0.41 - z * 0.37)


## Osmanlı kıyısı: horn.gd'nin tepeleri + orta ölçek pürüz; ±200 m ötesinde dünyanın kuzey kıyısına karışır
static func _kiyi_h(x: float, z: float) -> float:
	var h := 0.35 + smoothstep(-8.0, -120.0, z) * (12.0 + 7.0 * sin(x * 0.012 + 0.4) + 4.0 * cos(x * 0.027 + z * 0.013)) \
		+ smoothstep(-160.0, -460.0, z) * 24.0 + 0.5 * _gur(x, z) * smoothstep(-20.0, -60.0, z)
	var k := (maxf(1.6 + 2.1 * sin(x * 0.13 + 0.6) + 1.2 * sin(x * 0.31 + 2.0) + 0.6 * sin(x * 0.71), 0.0) + 0.35 * _gur(x * 1.7, z * 0.7)) * smoothstep(4.0, 12.0, absf(x))      # su çizgisi cetvelle çekilmiş gibiydi: denize doğru burunlar (geriye değil: çekili kayık yerinde)
	h = lerpf(h, -1.4 - 7.0 * smoothstep(2.0, 60.0, z), clampf((z + 7.0 - k) / 9.0, 0.0, 1.0))
	var d := smoothstep(190.0, 420.0, absf(x))
	if d > 0.0:
		h = lerpf(h, HornWorld.north_h(z - 762.0, -90.0 - x, true) + 1.6 + 0.8 * _gur(x * 0.6, z * 0.6) * smoothstep(-170.0, -230.0, z), d)
	return h


const CADIR_YER := [Vector2(-104, -46), Vector2(-58, -40), Vector2(-12, -52), Vector2(38, -42), Vector2(86, -50), Vector2(138, -44), Vector2(-150, -58), Vector2(-80, -92),
	Vector2(-28, -104), Vector2(24, -96), Vector2(76, -108), Vector2(128, -98), Vector2(-134, -118), Vector2(-60, -150), Vector2(4, -158), Vector2(62, -164), Vector2(180, -130),
	Vector2(-190, -100), Vector2(-120, -190), Vector2(120, -180), Vector2(-20, -230), Vector2(60, -250), Vector2(-90, -270), Vector2(160, -240), Vector2(-200, -200), Vector2(220, -200),
	Vector2(-160, -310), Vector2(20, -330), Vector2(110, -340), Vector2(-60, -380), Vector2(-250, -290), Vector2(260, -310)]


static func _zemin_mal(ad: String, su_y: float) -> ShaderMaterial:
	if _mal.has(ad):
		return _mal[ad]
	var zm := ShaderMaterial.new()
	_mal[ad] = zm
	zm.shader = load(R + "zemin/zemin3d.gdshader")
	load(R + "zemin/zemin3d_bagla.gd").bagla(zm)
	zm.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
	var renk := {"c_ot": "5b6b2e", "c_ot2": "4a5a25", "c_kuru": "8c7f4c", "c_toprak": "76593b", "c_camur": "423325", "c_cakil": "888070", "c_kum": "b09c7c", "c_kaya": "7a7468"}
	for k: String in renk:
		zm.set_shader_parameter(k, Color(renk[k]))
	zm.set_shader_parameter("kuruluk", 0.42)
	zm.set_shader_parameter("cignenme", 0.12)
	zm.set_shader_parameter("ipucu_guc", 0.75)
	zm.set_shader_parameter("cali", 0.35 if ad == "kiyi_zemin" else 0.0)
	zm.set_shader_parameter("gunes", Basis.from_euler(Vector3(deg_to_rad(GUN["gunes_donus"][0]), deg_to_rad(GUN["gunes_donus"][1]), 0)).z)
	zm.set_shader_parameter("su_y", su_y)
	zm.set_shader_parameter("kiyi_duz", 1.0 if ad == "kiyi_zemin" else 0.0)
	zm.set_shader_parameter("gok", _v(GUN["gok_ust"]))
	zm.set_shader_parameter("ufuk", _v(GUN["gok_ufuk"]))
	zm.set_shader_parameter("zemin", _v(GUN["yer_sekme"]))
	zm.set_shader_parameter("poz", GUN["poz"])
	zm.set_shader_parameter("gunes_kat", KAT)
	for k: String in ["son", "golgeli", "isik_var"]:
		zm.set_shader_parameter(k, 1.0)
	return zm


## Göz hep mevzide: her arazi parçası, topa uzaklığına göre TEK kademeyle kurulur (P10'un arazi()'si her parçayı üç kademe tutar)
static func _arazi(kok: Node3D, hf: Callable, alan: Rect2, zm: Material, adim: float, karo: float, renk: Callable, sinir: Array, ilk := 0) -> void:
	var ak: Dictionary = ARAZI.akis(hf, alan, adim)
	var nx := maxi(1, roundi(alan.size.x / karo))
	var nz := maxi(1, roundi(alan.size.y / karo))
	var b := Vector2(alan.size.x / nx, alan.size.y / nz)
	for i in nx * nz:
		@warning_ignore("integer_division")
		var r := Rect2(alan.position + Vector2((i % nx) * b.x, (i / nx) * b.y), b)
		var u := Vector2(0, 62).distance_to(Vector2(0, 62).clamp(r.position, r.end))
		var l := ilk
		for q: float in sinir:
			l += 1 if u > q else 0
		var mi := MeshInstance3D.new()
		mi.mesh = ARAZI.ag(hf, r, adim, l, renk, ak)
		mi.material_override = zm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kok.add_child(mi)


static func _kiyi(s: Is, kok: Node3D) -> void:
	var zm := _zemin_mal("kiyi_zemin", 0.0)
	var renk := func(x: float, z: float, y: float, dik: float) -> Color:
		var g := Color("5e7040").lerp(Color("8a8050"), clampf(0.5 + 0.5 * sin(x * 0.037 + z * 0.029), 0.0, 1.0) * 0.5).darkened(clampf(dik * 0.6, 0.0, 0.3))
		return Color("9a8660") if y < 1.1 and (z > -14.0 + 2.5 * sin(x * 0.09) or absf(x) > 230.0) else g
	var hf := Callable(load("res://scripts/world/ist/halic3d.gd"), "_kiyi_h")
	_arazi(kok, hf, Rect2(-416, -416, 832, 432), zm, 2.0, 104.0, renk, [130.0, 260.0], 1)
	s.sure("arazi")
	for q: Rect2 in [Rect2(-1216, -1216, 800, 1232), Rect2(416, -1216, 1200, 1232), Rect2(-416, -1216, 832, 800)]:
		_arazi(kok, hf, q, zm, 8.0, 400.0, renk, [500.0], 1)
	s.sure("arazi_uzak")
	var DL: Array = []
	for i in CADIR_YER.size():
		var m: Vector2 = CADIR_YER[i]
		var once := kok.get_child_count()
		DL.append(OBA.oba(kok, Vector3(m.x, 0, m.y - 3.0), 18.5 + (i % 3) * 1.2, 31 + i, hf, true))
		# Uzak obada yer izi ve etek toprağı bir pikselin altında (yıpranma maskesi yeter); ağları pişmiş dosyayı şişirir
		for c: Node in kok.get_children().slice(once):
			for g: Node in [c] + c.find_children("*", "MeshInstance3D", true, false):
				if String(g.name).begins_with("Etek") or (m.distance_to(Vector2(0, 62)) > 165.0 and String(g.name).begins_with("Iz")):
					g.set_meta("at", true)
		for g: Node in kok.find_children("*", "MeshInstance3D", true, false):
			if g.has_meta("at"):
				g.free()
	var cd := PackedVector3Array()
	for D: Dictionary in DL:
		for c: Array in D["cadir"]:
			var x: Transform3D = c[1]
			var b := x.basis.get_scale()
			cd.append(Vector3(x.origin.x, maxf(b.x, b.z) * (0.62 if maxf(b.x, b.z) > 2.6 else 1.05), x.origin.z))
	kok.set_meta("cadir", cd)
	s.sure("oba")
	var yol: Array = OBA.yollar(kok, DL, hf)
	var alan := Rect2(-300, -400, 600, 400)
	kok.set_meta("asinma", ImageTexture.create_from_image(OBA.maske(DL, yol, alan, 1.0)))
	kok.set_meta("asinma_alan", alan)
	s.sure("yol")
	_kiyi_esya(kok, hf)
	_kiyi_agac(kok, hf)


static func _evre(L: Array) -> Array:
	return L.map(func(a: Transform3D) -> Color: return Color(fposmod(a.origin.x * 0.31, 1.0), 0, 0, 0))


const KUM_KAYIK := [[-24.0, -6.8, 112.0, 0.30], [27.0, -7.3, 62.0, -0.26], [34.6, -6.3, 98.0, 0.34], [-90.0, -6.6, 84.0, 0.28]]      # kuma çekilmiş kayık: x, z, yaw°, yatma


## Kıyı şeridi: fıçı istifi, kalas, kağnı, tezgâh, saman, halat; sancaklar; çekilmiş kayıklar
static func _kiyi_esya(kok: Node3D, hf: Callable) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 183
	var L := {}
	var dolu: Array = []
	var koy := func(ad: String, x: float, z: float, yaw: float) -> void:
		var o: Array = OBA._otur(ad, x, z, yaw, Vector3.ONE, hf, 0.0, 0.14)
		if o.is_empty():
			return
		var g: PackedVector2Array = OBA._iz(ad, o[0], 0.15)
		if OBA._carpisir(g, dolu):
			return
		dolu.append(g)
		if not L.has(ad):
			L[ad] = []
		L[ad].append(o[0])
	# köprü başı: elle
	for q: Array in [["FiciIstifi", -7.6, -10.5, 1.15], ["FiciIstifi", -11.8, -11.4, -0.95], ["KalasIstifi", 6.6, -10.2, 1.45], ["KalasIstifi", 9.4, -11.4, 1.2], ["HalatKangali", 4.4, -8.6, 0.4],
			["HalatKangali", -4.6, -8.8, 2.0], ["Tezgah", 12.8, -13.4, 0.3], ["Kagni#0", -16.0, -13.0, 1.2], ["SuFicisi", -4.9, -12.6, 0.0], ["Odun", 15.8, -11.8, 0.8]]:
		koy.call(q[0], q[1], q[2], q[3])
	var x := -210.0
	while x < 210.0:
		x += r.randf_range(7.0, 13.0)
		if absf(x) < 19.0:
			continue
		var ad: String = ["FiciIstifi", "FiciIstifi", "KalasIstifi", "Kagni#0", "Tezgah", "SamanYigini", "Kagni#1", "OkSandigi", "HendekTopragi", "HalatKangali"][r.randi() % 10]
		koy.call(ad, x, r.randf_range(-23.0, -13.5), r.randf() * TAU)
		koy.call(["HalatKangali", "Odun", "SuFicisi", "ArpaCuvali#1", "Gulle"][r.randi() % 5], x + r.randf_range(2.4, 3.6), r.randf_range(-20.0, -14.0), r.randf() * TAU)
	var TM: Array = []
	for ad: String in L:
		_coklu(kok, P.esya(ad, 0 if ad in ["FiciIstifi", "Kagni#0", "Kagni#1"] else 1), L[ad], [], _evre(L[ad]))
		for x0: Transform3D in L[ad]:
			TM.append([ad, x0])
	OBA.temas(kok, [], TM, hf)
	var S := {"Sancak#0": [], "Sancak#1": [], "Sancak#2": [], "Sancak#3": []}
	for i in 16:
		var sx := -200.0 + i * 26.0 + r.randf_range(-5, 5)
		var sz := r.randf_range(-27.0, -24.0)
		S["Sancak#%d" % [0, 1, 0, 2, 0, 1, 3, 0][i % 8]].append(Transform3D(Basis(Vector3.UP, -0.9 + r.randf_range(-0.15, 0.15)), Vector3(sx, hf.call(sx, sz), sz)))
	for ad: String in S:
		_coklu(kok, P.esya(ad, 0), S[ad], [], _evre(S[ad]), true, P.malzeme("sancak"))
	var K: Array = []
	for q: Array in KUM_KAYIK:
		# karinası üstünde dümdüz duruyordu: bir yanına yatar, omurgası kuma gömülür
		var kn := Vector3(hf.call(q[0] - 1.2, q[1]) - hf.call(q[0] + 1.2, q[1]), 2.4, hf.call(q[0], q[1] - 1.2) - hf.call(q[0], q[1] + 1.2)).normalized()
		K.append(Transform3D(Basis(Quaternion(Vector3.UP, kn)) * Basis(Vector3.UP, deg_to_rad(q[2])) * Basis(Vector3.BACK, q[3] * 0.55), Vector3(q[0], hf.call(q[0], q[1]) - 0.13, q[1])))
	_coklu(kok, P.gemi("kayik", 0), K)


## Yakın servinin çevre çizgisi yontulmuş külah gibi düzdü: kartların beşte biri dışa kayar ve uzar, tacın kenarı dal ucu dal ucu kırılır.
## Ağ aynı adla yerine konur (pişmiş sahne adından bulur).
static func _servi_sac(cesit: int) -> void:
	var ad := "servi_%s_k0" % "ab"[cesit]
	var m: ArrayMesh = BITKI.agac("servi", 0, cesit)
	if m == null or m.has_meta("sac"):
		return
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var e: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var r := RandomNumberGenerator.new()
	r.seed = 517 + cesit
	# ışık külahın düzgün yönünden: kabuğun girinti çıkıntısı sert ışıklı, dik kıvrımlar çiziyor, ağaç buruşturulmuş kâğıt okunuyordu
	var kulah := func(p: Vector3) -> Vector3: return (Vector3(p.x, 0.0, p.z).normalized() + Vector3(0, 0.32, 0)).normalized() if Vector2(p.x, p.z).length_squared() > 1e-5 else Vector3.UP
	var i := 0
	while i < v.size():
		if i > v.size() - 4 or e[i].length_squared() < 1e-6 or v[i] != v[i + 3]:
			if v[i].y > 0.6:      # iç kabuk: yaprak aralarından görünen koyu iç, dibe doğru daha koyu
				n[i] = n[i].lerp(kulah.call(v[i]), 0.85).normalized()
				c[i] = Color(c[i].r * lerpf(0.42, 0.68, smoothstep(0.5, 7.0, v[i].y)), c[i].g * 0.6, c[i].b, c[i].a * 0.55)
			i += 1
			continue
		var p := v[i]
		var b := 1.0
		# dal öbekleri dik alev dilleri gibi: sırtı dışarıda ve ışıklı, aralarındaki oluk içeride ve koyu (eşit dağılmış kartlar kiremit pulu okunuyordu)
		var ac := atan2(p.z, p.x) + p.y * 0.16
		var dil := 0.5 + 0.5 * sin(ac * 7.0 + 1.3 * sin(p.y * 0.62 + cesit * 2.0) + 0.8 * sin(ac * 2.0 + p.y * 0.9))
		dil = dil * dil * (3.0 - 2.0 * dil)
		p += Vector3(p.x, 0.0, p.z) * lerpf(-0.13, 0.12, dil) * smoothstep(0.6, 2.5, p.y)
		if r.randf() < 0.24 and p.y > 0.8:
			b = r.randf_range(1.15, 1.55)
			p += Vector3(p.x, 0.0, p.z).normalized() * r.randf_range(0.08, 0.26) * smoothstep(12.5, 7.0, p.y) + Vector3(0, r.randf_range(-0.05, 0.22), 0)
		else:
			b = r.randf_range(0.78, 1.08)
		var kn: Vector3 = (kulah.call(p) as Vector3) + Vector3(r.randf_range(-0.16, 0.16), r.randf_range(-0.10, 0.22), r.randf_range(-0.16, 0.16))
		var ton := r.randf_range(-0.09, 0.09) + lerpf(-0.20, 0.16, dil)
		var koy := lerpf(0.78, 1.0, smoothstep(0.4, 5.0, p.y)) * lerpf(0.60, 1.0, dil)
		for j in 4:
			v[i + j] = p
			e[i + j] *= Vector2(b * 0.62, b * 1.42)      # dar, dik yaprak öbeği
			n[i + j] = n[i + j].lerp(kn.normalized(), 0.85).normalized()
			c[i + j] = Color(c[i + j].r * koy, c[i + j].g, c[i + j].b, clampf(c[i + j].a + ton, 0.0, 1.0))
		i += 4
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV2] = e
	var y := ArrayMesh.new()
	y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	y.surface_set_material(0, BITKI.mat())
	y.set_meta("bitki", true)
	y.set_meta("sac", true)
	y.custom_aabb = m.get_aabb().grow(1.2)
	BITKI._ag[ad] = y


## Ağaç: [tür, x, z, boy çarpanı]; kademe topa uzaklıktan (karşı kıyıya geçilmez)
## Servinin iki yeni silueti (aynı ağ, bükülmüş): 2 = tepesi küt, gövdesi boğum boğum sütun; 3 = eteği geniş, tepesi sivri, yüzü oyuk oyuk yaşlı ağaç
static func _servi_bicim(kad: int, no: int) -> ArrayMesh:
	var ad := "servi_bicim_%d_%d" % [kad, no]
	if _mal.has(ad):
		return _mal[ad]
	var m: ArrayMesh = BITKI.agac("servi", kad, no % 2)
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var H := m.get_aabb().end.y
	for i in v.size():
		var p := v[i]
		var h := clampf(p.y / H, 0.0, 1.0)
		var ac := atan2(p.z, p.x)
		var g := 1.0
		if no == 2:
			g = lerpf(0.74, 1.75, smoothstep(0.35, 0.93, h)) * (1.0 + 0.11 * sin(h * 17.0 + ac) + 0.07 * sin(h * 31.0 - 2.0 * ac))
			p.x += 0.10 * sin(h * 5.0)
		else:
			g = lerpf(1.42, 0.86, smoothstep(0.0, 0.55, h)) * (1.0 + 0.10 * sin(h * 11.0 + 2.0 * ac + 1.0) + 0.06 * sin(h * 23.0 + 3.0 * ac))      # dik durur: yana yatırılmışı eğik bir hata okundu
		v[i] = Vector3(p.x * g, p.y, p.z * g)
	a[Mesh.ARRAY_VERTEX] = v
	var y := ArrayMesh.new()
	y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	y.surface_set_material(0, BITKI.mat())
	for q: StringName in m.get_meta_list():
		y.set_meta(q, m.get_meta(q))
	y.custom_aabb = m.get_aabb().grow(1.4)
	_mal[ad] = y
	return y


static func _agaclar(kok: Node3D, liste: Array, hf: Callable, goz: Vector3) -> void:
	var S: Variant = OBA.Ser.new()
	S.hf = hf
	var gy: Vector2 = P._gun.get("gunes_yon", Vector2.ZERO)
	var TC := {"servi": [1.2, 5.0], "zeytin": [2.3, 2.8], "cinar": [4.6, 6.5], "fistik_cami": [4.2, 8.0], "cali": [1.1, 0.7], "katirtirnagi": [0.9, 0.6], "defne_cali": [1.2, 1.0]}
	var L := {}
	for q: Array in liste:
		var y := float(hf.call(q[1], q[2]))
		var u := goz.distance_to(Vector3(q[1], y, q[2]))
		var t: Array = TC.get(q[0], [1.8, 2.4])
		var yer := Vector2(q[1], q[2]) + gy * float(t[1]) * float(q[3])
		if u > 96.0 and u < 420.0:      # yakında güneşin kendi gölgesi düşer
			S.golge(Transform3D(Basis(Vector3.UP, float(q[1])), Vector3(yer.x, 0, yer.y)), float(t[0]) * q[3], float(t[0]) * q[3] * 0.9, 2.0, 0.3, 0.6, 0.85, 0.0, gy)
		var kad := 0 if u < 42.0 and q[0] in ["servi", "fistik_cami"] else (1 if u < 120.0 else 2)      # surun dibindeki servi ve çam: iğne demetleri tek tek (peluş okunuyordu)
		var k := "%s|%d|%d" % [q[0], kad, int(absf(q[1] * 3.0)) % 2]
		if q[0] == "servi" and u < 120.0:      # hepsi aynı külahın boy değiştirmişiydi: sütun, iki tepeli, etekli
			k = "servi|%d|%d" % [kad, int(absf(q[1] * 7.0 + q[2] * 3.0)) % 4]
		if not L.has(k):
			L[k] = []
		# aynı ağaç kopya kopya durmasın: en boy oranı ve hafif eğim ağaçtan ağaca değişir (yerinden okunur, rastgele dizi kaymaz)
		var e1 := fposmod(q[1] * 7.31 + q[2] * 3.17, 1.0)
		var e2 := fposmod(q[1] * 2.93 + q[2] * 9.71, 1.0)
		var servi: bool = q[0] == "servi"
		var en := Vector3(lerpf(0.82, 1.38, e1) if servi else lerpf(0.86, 1.18, e1), 1.0, lerpf(0.86, 1.30, e2) if servi else lerpf(0.86, 1.18, e2))
		en.y = lerpf(1.12, 0.84, e1) if servi else lerpf(1.14, 0.84, e2)
		var eg := Basis(Vector3(cos(e2 * TAU), 0, sin(e2 * TAU)), 0.05 * e1 if servi else 0.09 * e1)
		L[k].append(Transform3D(eg * Basis(Vector3.UP, fposmod(q[1] * 1.7 + q[2], TAU)) * Basis.from_scale(en * float(q[3])), Vector3(q[1], y - (0.15 if not servi else 0.15 + 0.85 * float(q[3]) * (1.0 if u > 42.0 else 0.3)), q[2])))      # servinin tacı yere dek iner: altı sivri topaç gibi havada asılı okunuyordu
	S.bitir(kok, "Golge", OBA.iz_malzeme())
	for k: String in L:
		var a := k.split("|")
		var cu: Array = []
		for i in L[k].size():
			cu.append(Color(0.35 + 0.3 * fposmod(i * 0.37, 1.0), 0, 0, 0))
		_coklu(kok, _servi_bicim(int(a[1]), int(a[2])) if a[0] == "servi" and int(a[2]) > 1 else BITKI.agac(a[0], int(a[1]), int(a[2])), L[k], [], cu)


static func _kiyi_agac(kok: Node3D, hf: Callable) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var A: Array = []
	for i in 420:
		var x := r.randf_range(-460, 620)
		var z := -r.randf_range(26, 640)
		var ok := float(hf.call(x, z)) > 1.6
		for m: Vector2 in CADIR_YER:
			ok = ok and Vector2(x - m.x, z - m.y).length() > 25.0
		if ok:
			A.append([["servi", "zeytin", "cinar", "fistik_cami", "zeytin", "servi"][r.randi() % 6], x, z, r.randf_range(0.48, 0.80)])      # 0,8–1,2 iken taç üç dört çadır eninde, ordugâh maket gibi okunuyordu
	_agaclar(kok, A, hf, Vector3(0, 11, 62))


## Eski arazide duran insanlar (kalabalık çoklu ağları) yeni yüzeye oturur, yeni çadırların içinde kalanlar kenarına çıkar.
static func _insan_oturt(s: Is, eski: Array, cadir: PackedVector3Array) -> void:
	var goz := {}
	for c in cadir:
		var h := Vector2i(floori(c.x / 8.0), floori(c.z / 8.0))
		if not goz.has(h):
			goz[h] = []
		goz[h].append(c)
	var yer := func(p: Vector3) -> Vector3:
		var h := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
		for i in range(-1, 2):
			for j in range(-1, 2):
				for c: Vector3 in goz.get(h + Vector2i(i, j), []):
					var d := Vector2(p.x - c.x, p.z - c.z)
					if d.length() < c.y + 0.45:
						d = (d.normalized() if d.length() > 0.05 else Vector2.RIGHT) * (c.y + 0.7)
						p.x = c.x + d.x
						p.z = c.z + d.y
		return p
	var ayak := {}      # yere düşen yumuşak gölge: motorun gölgesi 90 m'de biter, karşı kıyıdaki adam havada durur gibi okunurdu
	var bas := func(q: Vector3) -> void:
		if q.z > -300.0 and absf(q.x) < 330.0:
			ayak[Vector2i(roundi(q.x * 5.0), roundi(q.z * 5.0))] = q
	var otur := func(n: MultiMeshInstance3D) -> void:
		var x := n.global_transform if n.is_inside_tree() else n.transform
		var ters := x.affine_inverse()
		for i in n.multimesh.instance_count:
			var t := x * n.multimesh.get_instance_transform(i)
			var p := t.origin
			if absf(p.x + 91.0) < 2.0 and p.z > 64.0 and p.z < 126.0 and n.get_parent().name == &"WallMen":      # önündeki çınar suru örter, yalnız başları ağacın üstünde kırmızı benek kalırdı
				n.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), ters * (p - Vector3(0, 6, 0))))
				continue
			if absf(p.z - 63.0) < 3.0 and p.x > 100.0 and p.y > YOL_Y + 0.3:      # eski sur arazinin peşinden yükselirdi, yenisi düz
				t.origin.y = YOL_Y
				n.multimesh.set_instance_transform(i, ters * t)
				continue
			if p.z > -1.0 or p.z < -1200.0 or p.x < -1200.0 or p.x > 1600.0:
				continue
			var q: Vector3 = yer.call(p)
			q.y = _kiyi_h(q.x, q.z)
			if q.y < 0.05:
				continue
			t.origin = q
			n.multimesh.set_instance_transform(i, ters * t)
			bas.call(q)
	_kiyi_is(s, bas)
	for n: Node in eski + s.b.get_children().slice(eski.back().get_index() + 1):
		var L: Array = [n] + n.find_children("*", "MultiMeshInstance3D", true, false)
		for m: Node in L:
			if m is MultiMeshInstance3D and _insan(m):
				if s.dunya.is_ancestor_of(m) and (m as GeometryInstance3D).visibility_range_end == 0.0:
					(m as GeometryInstance3D).visibility_range_end = 420.0      # ötesinde iki üç piksel; binlerce çizim
				if (m as GeometryInstance3D).get_aabb().size.length() < 2000.0:
					otur.call(m)
			elif m is Person or m is Soldier:
				var p: Vector3 = (m as Node3D).position
				if p.z < -1.0 and m.get_parent() == s.b:
					(m as Node3D).position.y = _kiyi_h(p.x, p.z)
					bas.call((m as Node3D).position)
	_ayak_golge(s, ayak.values())


## Köprü başındaki sekiz asker aynı kırmızı kaftanlı kalıptan, eşit aralıkla diziliydi. Yerlerine iş gören küçük kümeler: fıçı kaldıran ile
## yüklenip götüren, kereste yontan, oturup konuşanlar, su taşıyan, köprü başının tek nöbetçisi ve işi yöneten reis.
static func _kiyi_is(s: Is, bas: Callable) -> void:
	for n: Node in s.b.get_children():
		if n is MultiMeshInstance3D and (n.has_meta("crowd_spec") or n.get_index() > 0) and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.instance_count == 1:
			var p := ((n as Node3D).transform * (n as MultiMeshInstance3D).multimesh.get_instance_transform(0)).origin
			if n.has_meta("crowd_spec") and p.z < -5.0 and p.z > -9.6 and absf(p.x) < 10.5:
				for m: Variant in [n, n.get_meta("crowd_twin", null)]:
					if m is GeometryInstance3D:
						(m as GeometryInstance3D).layers = 0
						(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var kok := Node3D.new()
	kok.name = "KiyiIs"
	kok.set_meta("no_walk", true)
	s.kok.add_child(kok)
	for q: Array in [["hamal", "turban", "", "yuk_kaldir", -6.9, -7.7, 3.0], ["osmanli_isci", "turban", "", "carry", -4.55, -5.9, 1.35], ["osm_sarikli_sivil", "turban", "", "carry", 4.75, -6.3, -1.5],
			["osmanli_isci", "azap", "tool:axe", "balta", 9.0, -8.0, 2.5], ["azap2", "azap", "", "bagdas", 11.0, -6.5, 1.9], ["osm_sarikli_er", "turban", "", "bagdas", 13.0, -7.3, -1.0], ["hamal", "turban", "", "comel", 12.7, -5.2, 3.6],
			["osmanli_isci", "turban", "tool:bucket", "", -10.4, -6.1, 2.4], ["asker_yeniceri_mavi", "bork", "spear", "", 1.7, -9.0, 0.15], ["osm_kalpak", "turban", "", "hands_behind", -5.5, -6.8, 1.15],
			["asker_yeniceri_yesil", "bork", "", "arms_folded", -9.3, -7.9, 0.9], ["osm_sarikli_sivil", "turban", "", "", -8.5, -7.0, -2.3]]:
		var m := Crowd.ottoman(Color("8a7a5e"), q[1], q[2], q[3], q[0])
		var y := Vector3(q[4], _kiyi_h(q[4], q[5]), q[5])
		_coklu(kok, m, [Transform3D(Basis(Vector3.UP, float(q[6])), y)], [], [], true, Crowd.mat_for(m))
		bas.call(y)


static func _ayak_golge(s: Is, L: Array) -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled;\n" \
		+ "void vertex() { vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 1.0 - 0.6 / max(length(v.xyz), 1.0); POSITION = PROJECTION_MATRIX * v; }\n" \
		+ "void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = vec3(0.045, 0.045, 0.035); ALPHA = 0.50 * (1.0 - smoothstep(0.15, 1.0, r)); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	pm.material = m
	var gy := -s.gunes.global_basis.z
	var yon := Vector3(gy.x, 0, gy.z).normalized()
	var X: Array = []
	for q: Vector3 in L:
		var c := q + yon * 0.42
		var n := Vector3(_kiyi_h(c.x - 0.5, c.z) - _kiyi_h(c.x + 0.5, c.z), 1.0, _kiyi_h(c.x, c.z - 0.5) - _kiyi_h(c.x, c.z + 0.5)).normalized()
		var z := (yon - n * yon.dot(n)).normalized()
		X.append(Transform3D(Basis(n.cross(z) * 0.72, n, z * 1.75), Vector3(c.x, _kiyi_h(c.x, c.z) + 0.04, c.z)))
	_coklu(s.kok, pm, X, [], [], false)


# ================================================================ mevzi eşyası

## Topçuların malzeme yığınları (CannonCrew kurar) ve tokmak sehpası: eski parçaların yerine top mevzisinin kendi eşya takımı. Yerler, etkileşim ve çarpışma aynı.
static func mevzi(b: Node3D, crew: Node) -> void:
	if not var_mi() or not TASKIT.var_mi("mevzi_esya"):
		return
	var S: Dictionary = crew.supplies
	for c: Node in b.get_children():
		if not c is Node3D or c == crew:
			continue
		var p := (c as Node3D).global_position
		for k: String in ["powder", "rammer"]:
			var q: Vector3 = S[k]
			if Vector2(p.x - q.x, p.z - q.z).length() < 0.02 and absf(p.y - q.y) < 0.6:      # tokmağın kendisi 1,4 m yukarıda: kalır
				_gizle(c)
	var kok := Node3D.new()
	kok.name = "Mevzi3D"
	kok.set_meta("no_walk", true)
	b.add_child(kok)
	var P0: Vector3 = S["powder"]
	P0.y = YOL_Y + 0.02
	# aynı kalıptan çıkmış altı torba okunuyordu: eni, boyu, eğimi torbadan torbaya değişir
	for q: Array in [["Hartuc", 0.0, 0.0, 20.0, 1.15, 1.15, 0.0], ["Hartuc", 0.29, 0.07, 95.0, 1.24, 1.02, -4.0], ["Hartuc", -0.25, 0.15, 200.0, 1.06, 1.22, 5.0], ["Hartuc", 0.06, -0.27, 310.0, 1.20, 1.08, 3.0],
			["Hartuc", 0.11, 0.32, 150.0, 1.10, 0.92, -6.0], ["HartucYatik", -0.12, 0.58, 65.0, 1.18, 1.12, 0.0]]:
		var tb := TASKIT.esya(kok, q[0], P0 + Vector3(q[1], 0, q[2]), Vector3(0, q[3], q[6]))
		tb.scale = Vector3(q[4], q[5], q[4])
	var R0: Vector3 = S["rammer"]
	R0.y = YOL_Y + 0.02
	# tokmak kirişe yaslı, dimdikti: aşağıdan dişin üstünde anlamsız bir topuz, boydan bakınca kapının önünde sırık okunuyordu. İki çatal ayak, üstünde boylu
	# boyunca yatan tokmak. Bölümün koyduğu düğüm, yeri ve dönüşü aynı (alınıp geri konunca da): yalnız içindeki ağ yatırılır.
	var T0 := Vector3(R0.x + 0.20, R0.y, R0.z)
	var yb := Basis(Vector3.UP, 1.75)      # yola enlemesine: boylamasına dururken uçtan bakınca üçayaklı ölçü aleti okunuyordu
	for sx: float in [-0.78, 0.78]:
		_kol(kok, T0 + yb * Vector3(sx, 0, -0.30), T0 + yb * Vector3(sx, 0.50, 0.115))
		_kol(kok, T0 + yb * Vector3(sx + 0.05, 0, 0.30), T0 + yb * Vector3(sx + 0.05, 0.50, -0.115))
	_kol(kok, T0 + yb * Vector3(-0.92, 0.30, 0.0), T0 + yb * Vector3(0.94, 0.30, 0.0))      # çatalları bağlayan sırık
	var tk := crew.get("_rammer_prop") as Node3D
	if tk:
		var yat := tk.global_transform.affine_inverse() * Transform3D(yb * Basis(Vector3(0, 0, 1), -PI * 0.5) * Basis(Vector3.UP, 0.6), T0 + Vector3(0.0, 0.415, 0.0))      # diz boyunda: göğüs hizasındayken boydan bakışta vinç kolu okunuyordu
		for c: Node in tk.get_children():
			if c is Node3D:
				(c as Node3D).transform = yat * (c as Node3D).transform
	var ab := PlaneMesh.new()      # derzlerin bir ikisi alttaki aydınlık boşluğa kadar açıktı: döşemede ince beyaz çizgi. Konsolların düz üstü (y -1,5 cm) altta kalır.
	ab.size = Vector2(29.8, 5.3)
	var dd := R + "sur/dip_"      # derzin dibi toprak: açık kalan delik kapkara üçgen okunmasın
	var am := ISIK.malzeme(load(dd + "renk.webp"), load(dd + "orm.webp"), load(dd + "normal.webp"), {"ton": Vector3(0.62, 0.56, 0.44), "arka": Vector3(0.58, 0.66, 0.79), "gunes_yon": _gunes_yon()})
	_dip_dolgu(kok, am)
	# derzin kendi dibi (y -0,5 cm) kapkara düz banttı: toprak onun 2 mm üstünde; daha yükseği eğik taşların köşesini düz kesiyor
	_parca(kok, _doku_yay(ab, 1.5), Transform3D(Basis.IDENTITY, Vector3(0.0, YOL_Y - 0.003, SUR_Z + 0.32)), am).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parca(kok, _doku_yay(ab, 1.5), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.0, YOL_Y - 0.034, SUR_Z + 0.32)), am).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # alttan bakınca da kapalı: kemerin derzinden gök görünüyordu
	_yol_alt(b)
	_ince(b)
	_dis_yuz(b)
	for n: MeshInstance3D in b.find_children("Kit_HartucYatik*", "MeshInstance3D", true, false):      # kundağın ardından yalnız büzgülü ağzı görünüyordu: yatan torba yığının yanında (yukarıda)
		if n.get_parent() != kok:
			n.layers = 0
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# fıçıların önündeki üç torba birebir aynıydı: biri yan yatar, biri dolu ve kısa, biri ince; bezleri üç ayrı tonda
	var tn := 0
	var ta: Mesh = TASKIT.ag("mevzi_esya", "Hartuc") if TASKIT.var_mi("mevzi_esya") else null
	for n: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):      # ad değil ağ: aynı adlı ikinci düğümün adını motor değiştirir
		if ta == null or n.mesh != ta or n.get_parent() == kok or n.layers == 0 or tn > 2:
			continue
		var tm := (TASKIT.malzeme("mevzi_esya") as ShaderMaterial).duplicate() as ShaderMaterial
		tm.set_shader_parameter("ton", [Vector3(1.06, 1.00, 0.92), Vector3(0.80, 0.74, 0.66), Vector3(0.93, 0.95, 0.96)][tn])
		ISIK.ekranla(tm)
		if tn == 1:
			n.mesh = TASKIT.ag("mevzi_esya", "HartucYatik")
			n.position = Vector3(-1.47, n.position.y, 1.06)      # iki komşusuna değmeden önlerinde (kesitleri ölçüldü)
			n.rotation.y = 0.2
		n.scale = [Vector3(0.94, 1.12, 0.94), Vector3(1.12, 1.10, 1.12), Vector3(1.20, 0.92, 1.20)][tn]
		n.material_override = tm
		tn += 1
	if not "kemer" in OS.get_environment("HALIC_ATLA"):
		_kemer(b)
		_yara(b)
		_kapari(b)
		_nem(b)
		_duvar_bitki(kok)
		_koyuluk(kok)
		_top_ayrinti(b)
		_su_isigi(kok)
	_sap(b)
	_ic_kenar(kok)
	_merdiven_basi(kok)
	_temas(b, kok)
	_nobetci(b)
	_yan_nobetci(b)
	b.get_tree().create_timer(0.4).timeout.connect(func() -> void:
		if is_instance_valid(b):
			_kaftan(b))
	_yay_bekle(b, 40)


## Düz ağın doku koordinatı metreye çevrilir (xz), teğet yeniden kurulur
static func _doku_yay(m: Mesh, k: float) -> ArrayMesh:
	var a := m.surface_get_arrays(0) if m is ArrayMesh else (m as PrimitiveMesh).get_mesh_arrays()
	var u := PackedVector2Array()
	for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
		u.append(Vector2(p.x, p.z) * k)
	a[Mesh.ARRAY_TEX_UV] = u
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return r


## Kaldırım panosunun altındaki taban levhasının resmi tek noktaya sıkışmıştı: derzin aralığından sündürülmüş çizgiler görünüyordu. Levha çıkar, altından toprak yatak görünür
static func _yol_alt(b: Node3D) -> void:
	var yeni := {}
	for n: Node in b.find_children("Yol*", "GeometryInstance3D", true, false):
		var m := (n.multimesh.mesh if n is MultiMeshInstance3D else n.get("mesh")) as ArrayMesh
		if m == null or m.get_surface_count() != 1 or n.get_parent().name != &"SurAilesi":
			continue
		if not yeni.has(m):
			var a := m.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var o := PackedInt32Array()
			for t in range(0, ix.size() - 2, 3):
				var al := (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]])
				var ua := absf((u[ix[t + 1]] - u[ix[t]]).cross(u[ix[t + 2]] - u[ix[t]]))
				if al.length() > 0.05 and absf(al.normalized().y) > 0.8 and ua < al.length() * 0.008:
					continue
				o.append_array([ix[t], ix[t + 1], ix[t + 2]])
			a[Mesh.ARRAY_INDEX] = o
			var r := ArrayMesh.new()
			r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(0) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			r.surface_set_material(0, m.surface_get_material(0))
			yeni[m] = r
		if n is MultiMeshInstance3D:
			n.multimesh.mesh = yeni[m]
		else:
			n.set("mesh", yeni[m])


## Yakın taşın ince dokusu (tane, oyuk, keski izi): kaldırım, diş, merdiven, sur yüzü
static func _ince(b: Node3D) -> void:
	var d: Texture2D = load(R + "sur/tas_ince.webp")
	var gor := {}
	for n: GeometryInstance3D in b.find_children("*", "GeometryInstance3D", true, false):
		var m := n.material_override as ShaderMaterial
		if m == null or gor.has(m) or n.layers == 0:
			continue
		gor[m] = true
		var ad := ""
		for t: Dictionary in [TASKIT._mal, AILE._mal]:
			for k: String in t:
				if t[k] == m:
					ad = k
		var k := 0.0
		for q: Array in [["yol", 0.55], ["mazgal", 0.45], ["merdiven", 0.5], ["konsol", 0.4], ["kapi", 0.3], ["kule", 0.32], ["sur", 0.32]]:
			if ad.begins_with(q[0]):
				k = q[1]
		if k > 0.0:
			m.set_shader_parameter("ince_doku", d)
			m.set_shader_parameter("ince", k)
			m.set_shader_parameter("ao_alt", 0.85 if ad.begins_with("yol") or ad.begins_with("merdiven") else 0.0)
			m.set_shader_parameter("tane", 1.0 if ad.begins_with("yol") else (0.8 if ad.begins_with("merdiven") else 0.0))      # döşemenin yüzü bulanık yün gibi okunuyordu
			m.set_shader_parameter("tugla_kis", 0.72)      # tuğla kuşağı oyuncak kırmızısıydı
			m.set_shader_parameter("harc", 1.0)            # …ve fabrikadan yeni çıkmış gibi temizdi
			if ad.begins_with("mazgal_b"):
				m.set_shader_parameter("yan_derz", Vector4(YOL_Y + 1.02, SUR_Z - 2.13, YOL_Y + 1.27, YOL_Y + 0.80))
			m.set_shader_parameter("gunes_yon", _gunes_yon())      # gölgedeki yüz güneştekinin üçte ikisi kadar parlak ve aynı sıcaklıktaydı
			m.set_shader_parameter("arka", Vector3(0.58, 0.66, 0.79))
			if ad.begins_with("sur") or ad.begins_with("kule_yuz"):      # resme pişmiş küf lekeleri her panoda aynı boyda, eşit aralıklı benekti
				m.set_shader_parameter("leke_duz", 0.85)
				m.set_shader_parameter("kir_yer", Vector4(SUR_Z, YOL_Y, ADIM, 3.1))
		if ad == "bitki":
			m.set_shader_parameter("ton", Vector3(0.92, 0.86, 0.42))      # kapari duvarda soluk camgöbeği okunuyordu


## Surun ve kulelerin dış yüzü: tek tek okunan, 1:1–1:2,4 kesme taş, arada geride duran harç, 20 m'de bir yinelenen tek duvar (sur18_pisir.py).
## Yalnız malzeme değişir: ağ, yer ve çarpışma aynı. Harpuştanın altındaki silmeden yukarısı (diş, yol, konsol) eski malzemesinde kalır.
static func _dis_yuz(b: Node3D) -> void:
	if "disyuz" in OS.get_environment("HALIC_ATLA") or not ResourceLoader.exists(R + "sur/dis_renk.webp"):
		return
	for n: MultiMeshInstance3D in b.find_children("AkintiKule*", "MultiMeshInstance3D", true, false):      # akıntı katmanı kulenin köşesinden 3 cm taşıyordu: göğün önünde kesik kesik kara çizgi
		if n.multimesh == null or n.has_meta("dar"):
			continue
		n.set_meta("dar", true)
		var mm := n.multimesh.duplicate() as MultiMesh
		for i in mm.instance_count:
			mm.set_instance_transform(i, mm.get_instance_transform(i) * Transform3D(Basis.from_scale(Vector3(0.974, 1, 1)), Vector3(0.08, 0, 0.018)))
		n.multimesh = mm
	var yeni := {}
	for n: GeometryInstance3D in b.find_children("*", "GeometryInstance3D", true, false):
		var m := n.material_override as ShaderMaterial
		var k: Variant = AILE._mal.find_key(m) if m else null
		if k == null or not (String(k).begins_with("sur_yuz") or String(k).begins_with("kule_yuz")):
			continue
		var ad: String = k + ("|egik" if String(n.name).contains("Alt") and String(k).begins_with("kule") else "")
		if not yeni.has(ad):
			var y := ISIK.duvar(load(R + "sur/dis_renk.webp"), load(R + "sur/dis_orm.webp"), load(R + "sur/dis_normal.webp"), {"ton": DIS_TON, "egik": 1.0 if ad.ends_with("egik") else 0.0})
			for p: String in ["ince_doku", "gunes_yon", "arka", "kir_yer", "leke_duz"]:
				y.set_shader_parameter(p, m.get_shader_parameter(p))
			y.set_shader_parameter("ince", 0.22)      # 0,30: taşın üstünde film greni
			y.set_shader_parameter("tugla_kis", 0.25)
			var e: Vector4 = {"kule_yuz_a": Vector4(0.436, 0.558, 0.563, 0.785), "kule_yuz_k": Vector4(0.364, 0.516, 0.640, 1.01)}.get(k, Vector4.ZERO)
			if e.z > 0.0:
				y.set_shader_parameter("eski", e)
				for q: String in ["renk", "orm", "kabart"]:
					y.set_shader_parameter(q + "_e", m.get_shader_parameter(q))
			yeni[ad] = y
		n.material_override = yeni[ad]
	_kule_kose(b, yeni.get("kule_yuz_b"))


## Kule panolarının eski kabartma derzleri köşede açık kalıyor, arasından gök görünüyordu: kulenin kenarı kesik kesik kara çizgiydi.
## Her panonun iki ucuna duvarın resmini sürdüren 10 cm'lik şerit (yüzden 4 mm önde); komşu panonunkiyle köşede birleşir. Tek çizim.
static func _kule_kose(b: Node3D, mat: Material) -> void:
	if mat == null:
		return
	var X: Array = []
	var ana: Node3D = null
	for n: MultiMeshInstance3D in b.find_children("KuleYuz*", "MultiMeshInstance3D", true, false):
		if n.multimesh == null or String(n.name).contains("Alt"):
			continue
		ana = n if ana == null else ana
		for i in n.multimesh.instance_count:
			X.append(n.global_transform * n.multimesh.get_instance_transform(i))
	if ana == null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, -1))
	st.set_tangent(Plane(-1, 0, 0, 1))
	st.set_color(Color.WHITE)
	for q: Array in [[-0.016, 0.10], [6.10, 6.216]]:
		for k: Vector2 in [Vector2(q[0], 0), Vector2(q[1], 4.8), Vector2(q[0], 4.8), Vector2(q[0], 0), Vector2(q[1], 0), Vector2(q[1], 4.8)]:
			st.set_uv(Vector2(k.x / 6.2, 1.0 - k.y / 4.8))
			st.add_vertex(Vector3(k.x, k.y, -0.016))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = X.size()
	for i in X.size():
		mm.set_instance_transform(i, X[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "KuleKose"
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	ana.get_parent().add_child(mi)


## Güneşe doğru birim yön (dünya), GUN satırından
static func _gunes_yon() -> Vector3:
	return Basis.from_euler(Vector3(deg_to_rad(GUN["gunes_donus"][0]), deg_to_rad(GUN["gunes_donus"][1]), 0)).z


## Korkuluğu taşıyan kemer dizisi kopyala yapıştır okunuyordu: açıklıklar ±%12, yükseklikler ±%8 değişir (üst silme yerinde kalır),
## her kemerin taşı ve tuğlası başka çağdan: isli, solmuş, sonradan onarılmış.
static func _kemer(b: Node3D) -> void:
	var EN := KEMER_EN
	var BOY := KEMER_BOY
	var TON := [Color(0.92, 0.90, 0.86, 0.5), Color(0.74, 0.75, 0.77, 0.9), Color(1.03, 0.99, 0.92, 0.35), Color(0.86, 0.83, 0.77, 1.0), Color(0.98, 0.94, 0.90, 0.6), Color(0.70, 0.70, 0.71, 0.7),
		Color(1.06, 1.03, 0.97, 0.95), Color(0.84, 0.82, 0.80, 0.4), Color(0.95, 0.89, 0.80, 0.8), Color(0.77, 0.77, 0.77, 1.0), Color(1.0, 0.97, 0.92, 0.45), Color(0.88, 0.86, 0.82, 0.75)]
	for n: MultiMeshInstance3D in b.find_children("Konsol*", "MultiMeshInstance3D", true, false):
		if n.multimesh == null or n.has_meta("cesit") or not n.get_parent().name in [&"SurAilesi", &"YanSur"]:
			continue
		n.set_meta("cesit", true)
		var e := n.multimesh
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _dolgulu(e.mesh, "KonsolABC".find(String(n.name).left(7).right(1)) - 6)
		mm.instance_count = e.instance_count
		for i in e.instance_count:
			var x := e.get_instance_transform(i)
			var ox := 0.0 if absf(x.origin.x) < ADIM * 0.5 else signf(x.origin.x + 1.25) * ADIM      # komşu kesimler: aynı dizi, başka sırayla
			var k := clampi(roundi((x.origin.x - ox + 15.25) / 2.5), 0, 11)
			var t := k if ox == 0.0 else (k * 5 + (3 if ox > 0.0 else 7)) % 12
			var a: float = x.origin.x + EN[k]
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3((2.5 + EN[k + 1] - EN[k]) / 2.5, BOY[t], 1.0)), Vector3(a, x.origin.y, x.origin.z)))
			mm.set_instance_color(i, TON[t])
		n.multimesh = mm
		var m := n.material_override as ShaderMaterial
		m.set_shader_parameter("kose", 1.0)
		m.set_shader_parameter("kemer", 1.0)


## Duvardaki iki gülle yarası boyalı lekeydi, düğme gibi okunuyordu: ağız gölgelendiricide açılır, ardına gerçek çanak konur
## (aynı resim, kendi kabartısı; güneş ağzın kenarından içeri düşer). Yerler sur_yara.py ile aynı.
static func _yara(b: Node3D) -> void:
	var Y := [Vector4(3.56, 0.80, 0.50, 0.7), Vector4(1.13, 1.02, 0.20, 2.9)]      # x, y, yarıçap, biçim tohumu
	var kose := func(k: int, y: Vector4) -> float: return 0.74 + 0.44 * fposmod(sin(float(posmod(k, 11)) * 12.99 + y.w) * 437.58, 1.0)
	var boy := func(a: float, y: Vector4) -> float:
		if y.z > 0.4:      # büyük oyuğun ağzı kırılan taşların köşeleriyle: dalgalı kenar yırtık kâğıt okunuyordu
			var k := fposmod(a, TAU) / TAU * 11.0
			var f := k - floorf(k)
			var v0: float = kose.call(int(k), y)
			var v1: float = kose.call(int(k) + 1, y)
			return y.z * v0 * v1 * sin(TAU / 11.0) / (v0 * sin(f * TAU / 11.0) + v1 * sin((1.0 - f) * TAU / 11.0))
		return y.z * (0.92 + 0.13 * sin(3.0 * a + y.w) + 0.10 * sin(5.0 * a + y.w * 2.3) + 0.06 * sin(9.0 * a + y.w * 4.1) + 0.04 * sin(17.0 * a + y.w))
	for n: MultiMeshInstance3D in b.find_children("SurYuzCIki*", "MultiMeshInstance3D", true, false):
		var em := n.material_override as ShaderMaterial
		if n.multimesh == null or em == null or n.get_parent().name != &"SurAilesi":
			continue
		var sh := Shader.new()
		var u := "p_uv" if em.shader.code.contains("varying vec2 p_uv") else "UV"
		# gülle izi yumuşak kenarlı koyu daireydi (püskürtme boya okunuyordu): köşeli delik, çevresinde yüzü atmış açık taş, altında taş tozu (ince kara çatlaklar uzaktan basamak basamak nokta okunuyordu)
		sh.code = em.shader.code.replace("void fragment() {\n", """uniform vec4 yara0;
uniform vec4 yara1;
float kose_(float k, vec4 y) { return 0.74 + 0.44 * fract(sin(mod(k, 11.0) * 12.99 + y.w) * 437.58); }
float yara_en(float a, vec4 y) {
	if (y.z > 0.4) { float k = mod(a, TAU) / TAU * 11.0, f = fract(k), v0 = kose_(floor(k), y), v1 = kose_(floor(k) + 1.0, y); return y.z * v0 * v1 * sin(TAU / 11.0) / (v0 * sin(f * TAU / 11.0) + v1 * sin((1.0 - f) * TAU / 11.0)); }
	return y.z * (0.92 + 0.13 * sin(3.0 * a + y.w) + 0.10 * sin(5.0 * a + y.w * 2.3) + 0.06 * sin(9.0 * a + y.w * 4.1) + 0.04 * sin(17.0 * a + y.w)); }
bool oyuk(vec2 p, vec4 y) { vec2 q = p - y.xy; float r = length(q); return r < y.z * 1.35 && r < yara_en(atan(q.y, q.x), y); }
vec3 kirik(vec3 c, vec2 p, vec4 y) {
	vec2 q = p - y.xy; float r = length(q); if (r > y.z * 3.2) return c;
	float a = atan(q.y, q.x), e = yara_en(a, y), s = floor(a * 2.9 + y.w) , k = fract(sin(s * 12.99 + y.w * 7.1) * 43758.5);
	float dis_ = e * (1.10 + (y.z > 0.4 ? 0.26 : 0.42) * k) + 0.02 * sin(a * 23.0 + y.w), at = 1.0 - smoothstep(dis_ - 0.020, dis_ + 0.012, r);      // kabuk: yüzü atmış, taze kırık
	c = mix(c, vec3(0.74, 0.67, 0.54) * (y.z > 0.4 ? 1.10 : 1.0) * (0.80 + 0.30 * fract(k * 9.7)), 0.62 * at);
	c *= 1.0 - 0.34 * at * smoothstep(dis_ - 0.035, dis_, r) * step(0.0, q.y);      // üst dudağın gölgesi
	float toz = (1.0 - smoothstep(0.5, 1.0, abs(q.x) / (y.z * (0.75 - 0.35 * q.y / y.z)))) * smoothstep(-3.0, -0.7, q.y / y.z) * step(q.y, 0.0) * step(e, r);      // altına dökülmüş taş tozu
	c = mix(c, vec3(0.70, 0.64, 0.53), 0.26 * toz * (1.0 - at));
	if (y.z > 0.4) {      // büyük isabet: çarpmanın ve yangının isi, yukarı doğru yalanmış
		vec2 iq = vec2(q.x * 1.10, q.y > 0.0 ? q.y * 0.55 : q.y * 1.9); float in_ = sin(q.x * 7.3 + y.w) * 0.10 + sin(q.x * 15.1 - q.y * 6.0) * 0.06 + sin(q.y * 11.0 + q.x * 4.0) * 0.07;
		float is_ = 1.0 - smoothstep(0.75, 1.95, length(iq) / y.z + in_);
		c = mix(c, c * vec3(0.42, 0.39, 0.37), 0.50 * is_);
	}
	return c;
}
void fragment() {
	vec2 yp = vec2(5.0 * (1.0 - @.x), 4.8 * (1.0 - @.y));
	if (oyuk(yp, yara0) || oyuk(yp, yara1)) discard;
""".replace("@", u)).replace("	vec3 a = dog(a0);\n", "	a0 = kirik(kirik(a0, yp, yara0), yp, yara1);\n	vec3 a = dog(a0);\n")
		var m := em.duplicate() as ShaderMaterial
		m.shader = sh
		m.set_shader_parameter("yara0", Y[0])
		m.set_shader_parameter("yara1", Y[1])
		ISIK.kaydet(m)
		n.material_override = m
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)      # yüz yüz kırık taş
		var no := 0
		for y: Vector4 in Y:
			for i in 9:
				for j in 28:
					var a := TAU * (j + (0.5 if i % 2 else 0.0)) / 28.0
					var t := i / 8.0
					var q := t * 1.13 * float(boy.call(a, y))
					var p := Vector2(y.x + cos(a) * q, y.y + sin(a) * q)
					var g := 0.5 + 0.5 * sin(p.x * 41.0 + y.w) * sin(p.y * 37.0) * cos(p.x * 23.0 - p.y * 29.0)
					var by := y.z > 0.4
					var d := 0.012 + (0.92 * y.z * pow(maxf(1.0 - pow(t * 1.02, 2.2), 0.0), 0.62) * (0.62 + 0.62 * g) if t < 0.98 else 0.0)
					var ic := lerpf(0.50, 1.10, smoothstep(0.2, 1.0, t)) * (1.0 - 0.45 * maxf(sin(a), 0.0) * smoothstep(0.0, 0.5, t))      # tavanı gölgede, alt dudağı açık
					var rk := Color(1.04, 1.0, 0.95)
					if by:      # düz kara delik kâğıttan kesilmiş okunuyordu: ağızda eğimli kırık taş halkası, ardında loş oyuk. Güneş sağ üstten: ters yanak ve alt dudak aydınlık
						var hal := smoothstep(0.50, 0.90, t)      # 0 dip, 1 ağız
						d = 0.010 + lerpf(0.62, 0.24, smoothstep(0.35, 0.62, t)) * (0.72 + 0.50 * g) * (1.0 - smoothstep(0.56, 0.90, t)) + 0.05 * g * (1.0 - smoothstep(0.80, 0.90, t))
						var gun := smoothstep(-0.35, 0.85, -(cos(a) * 0.79 + sin(a) * 0.61) + 0.35 * (g - 0.5))
						ic = lerpf(0.20 + 0.10 * g, lerpf(0.42, 1.30, gun), hal) * (0.80 + 0.40 * g)
						rk = Color(1.16, 1.0, 0.82)
					st.set_color(rk * ic * (0.86 + 0.28 * g))
					st.set_uv(Vector2(1.0 - p.x / 5.0, 1.0 - p.y / 4.8))
					st.add_vertex(Vector3(p.x, p.y, d))
			for i in 8:
				for j in 28:
					var a := no + i * 28 + j
					var c := no + i * 28 + (j + 1) % 28
					for k: int in [a, a + 28, c + 28, a, c + 28, c]:
						st.add_index(k)
			no += 9 * 28
		st.generate_normals()
		st.generate_tangents()
		var mc := em.duplicate() as ShaderMaterial
		mc.set_shader_parameter("kose", 1.0)
		mc.set_shader_parameter("duz", 0.0)
		ISIK.kaydet(mc)
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = st.commit()
		mm.instance_count = n.multimesh.instance_count
		for i in mm.instance_count:
			mm.set_instance_transform(i, n.multimesh.get_instance_transform(i))
		mi.name = "GulleYarasi"
		mi.multimesh = mm
		mi.material_override = mc
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.get_parent().add_child(mi)


## Duvardaki kapari tek ince daldı, taşın ortasından sarkan soluk çizgi okunuyordu: her kök üç dallı, dolgun öbek olur
static func _kapari(b: Node3D) -> void:
	for n: MultiMeshInstance3D in b.find_children("Kapari*", "MultiMeshInstance3D", true, false):
		if n.multimesh == null or n.has_meta("cesit") or not n.get_parent().name in [&"SurAilesi", &"YanSur"]:
			continue
		n.set_meta("cesit", true)
		var tur: int = {"A": 0, "B": 1, "C": 2}.get(String(n.name).substr(6, 1), 0)
		var e := n.multimesh
		var X: Array = []
		for i in e.instance_count:
			var x := e.get_instance_transform(i)
			if absf(x.origin.x + 4.4) < 0.1 and absf(x.origin.y - 6.05) < 0.1:
				continue      # iki gülle yarasının arasında üçüncü öbek: yerinde derzden süren ot var (_duvar_bitki)
			var f := fposmod(x.origin.x * 0.37 + i * 0.61, 1.0)
			X.append(x * Transform3D(Basis(Vector3(0, 0, 1), (f - 0.5) * 0.5) * Basis.from_scale(Vector3(lerpf(0.9, 1.25, f), lerpf(1.2, 0.8, f), 1.0) * lerpf(0.85, 1.2, fposmod(f * 7.3, 1.0))), Vector3.ZERO))
		if X.is_empty():
			n.visible = false
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _kapari_ag(tur)
		mm.instance_count = X.size()
		for i in X.size():
			mm.set_instance_transform(i, X[i])
		n.multimesh = mm
		# duvarda çıkartma gibi duruyordu: bitkinin ardına, güneşin ters yanına kayan yumuşak gölge
		var ab := mm.mesh.get_aabb()
		var gm := QuadMesh.new()
		gm.size = Vector2(ab.size.x * 1.05, ab.size.y * 1.05)
		gm.material = _temas_mal(0.36)      # koyu haleydi: bitki duvara yapıştırılmış okunuyordu
		var G: Array = []
		for x: Transform3D in X:
			var y := x * Transform3D(Basis(), Vector3(ab.get_center().x, ab.get_center().y, 0.0))
			var z := y.basis.z.normalized()
			G.append(Transform3D(y.basis, y.origin + Vector3(-0.17, -0.14, 0.0) - z * 0.004 * signf(z.z)))
		_coklu(n.get_parent(), gm, G, [], [], false).name = "KapariGolge"


## Kapari ailesinin üç bitkisi de aynı biçimde sarkan ince saçtı: az dallı, iri yuvarlak yapraklı öbek. Üç ayrı duruş: 0 yayvan küme,
## 1 küçük tutam, 2 uzun sarkan. Doku ailenin kendi resmi (sağdaki yeşil alan yaprak, koyu alan sap); −z duvardan dışa.
static func _kapari_ag(tur: int) -> ArrayMesh:
	var ad := "kapari_%d" % tur
	if _mal.has(ad):
		return _mal[ad]
	var r := RandomNumberGenerator.new()
	r.seed = 71 + tur * 13
	# yuvarlak, tek ton ponpon okunuyordu: az yapraklı, derzden çıkıp sarkan dallar; boyları birbirini tutmaz, uçları seyrelir
	var boy: float = [0.92, 0.55, 1.30, 0.86][tur]
	var en: float = [0.40, 0.24, 0.28, 0.46][tur]
	var dal: int = [8, 5, 7, 6][tur]      # 3: incir filizi, dalları yukarı açılır
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var orta := Vector3(0.0, -boy * (0.30 if tur != 3 else -0.45), 0.10)
	for i in dal:
		var a := lerpf(-1.0, 1.0, (i + r.randf_range(0.2, 0.8)) / dal)
		var l := boy * lerpf(0.28, 1.0, pow(r.randf(), 1.3)) * (1.0 - 0.30 * absf(a))
		var cik := r.randf_range(0.14, 0.30) * (0.7 if tur == 1 else 1.0)
		var kalk := r.randf_range(0.03, 0.11)
		var once := Vector3.ZERO
		for s in range(1, 8):
			var t := s / 7.0
			var p := Vector3(a * en * (1.45 * t - 0.45 * t * t), kalk * sin(minf(t * 2.2, 1.0) * PI) - l * t * t, -cik * sin(minf(t * 1.6, 1.0) * PI * 0.5) * (1.0 - 0.45 * t) - 0.02)
			if tur == 3:
				p = Vector3(a * en * t, l * (1.05 * t - 0.22 * t * t * (1.0 + absf(a))), -0.02 - 0.34 * sin(t * 1.2) * (0.75 + 0.5 * cik))
			var y := (p - once).normalized()
			var yan := y.cross(Vector3(0, 0, -1)).normalized() * lerpf(0.010, 0.004, t) * (1.5 if tur == 3 else 1.0)
			st.set_normal(Vector3(0, 0.3, -0.95))
			for v: Vector3 in [once - yan, once + yan, p + yan, once - yan, p + yan, p - yan]:
				st.set_uv(Vector2(0.30 + v.y * 0.05, 0.142))
				st.add_vertex(v)
			for k in ([1, 3, 3, 3, 2, 2, 2] if tur != 3 else [0, 0, 1, 2, 3, 3, 4])[s - 1]:
				var c := once.lerp(p, r.randf()) + Vector3(r.randf_range(-0.045, 0.045), r.randf_range(-0.03, 0.045), r.randf_range(-0.05, 0.015))
				var u := Vector3(r.randf_range(-1, 1), r.randf_range(-0.9, 0.35), r.randf_range(-0.9, -0.1)).normalized()
				var w := u.cross(Vector3(r.randf_range(-0.6, 0.6), 0.75, r.randf_range(-0.9, -0.2)).normalized()).normalized()
				var b := r.randf_range(0.028, 0.050) * lerpf(1.1, 0.75, t) * (1.75 if tur == 3 else 1.0)
				var nn := ((c - orta).normalized() * 0.35 + Vector3(0, 0.40, -0.55) + w.cross(u) * signf(w.cross(u).dot(Vector3(0, 0.5, -0.8)) + 1e-6) * 0.75).normalized()      # her yaprak kendi ışığını alır: topak gibi tek yumuşak küre değil
				var uv := Vector2(r.randf_range(0.84, 0.97), r.randf_range(0.18, 0.95))
				var H: Array = []
				for q in 6:
					var g := q / 6.0 * TAU
					H.append(Vector2(cos(g) * b, sin(g) * b * 0.80))
				st.set_normal(nn)
				for q in range(1, 5):
					for h: Vector2 in [H[0], H[q], H[q + 1]]:
						st.set_uv(uv + h * 0.10)
						st.add_vertex(c + u * (h.x + b) + w * h.y)
			once = p
	st.generate_tangents()
	_mal[ad] = st.commit()
	return _mal[ad]


## Duvar dibinin yosun ve nem kuşağı her panoda aynı boyda yükseliyordu: sudan bakınca eşit aralıklı püsküller. Boyu ve koyuluğu
## duvar boyunca iri gürültüyle değişir, ucu yumuşar (aynı resim, aynı çarpan katman).
static func _nem(b: Node3D) -> void:
	var yeni := {}
	for n: GeometryInstance3D in b.find_children("Nem*", "GeometryInstance3D", true, false):
		var m := n.material_override as ShaderMaterial
		if m == null or not n.get_parent().name in [&"SurAilesi", &"YanSur"]:
			continue
		if not yeni.has(m):
			var sh := Shader.new()
			sh.code = m.shader.code.replace("void fragment() { ALBEDO = cik(dog(texture(renk, UV).rgb * kat) / poz); }",
				"uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;\nvarying vec3 w;\nvoid vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\n"
				+ "void fragment() {\n	float x = w.x + w.z * 0.7, n = texture(gurultu, vec2(x * 0.034, 0.37)).r * 0.65 + texture(gurultu, vec2(x * 0.113, 0.71)).r * 0.35;\n"
				+ "	float s = mix(2.8, 0.92, smoothstep(0.32, 0.68, n));\n	vec2 u = vec2(UV.x, max(DIP - (DIP - UV.y) * s, 0.004));\n"
				+ "	ALBEDO = cik(dog(mix(vec3(1.0), texture(renk, u, 1.6).rgb, 0.92) * kat) / poz);\n}".replace("DIP", "0.2590"))
			sh.code = sh.code.replace("DIP", "0.2590")
			var y := m.duplicate() as ShaderMaterial
			y.shader = sh
			y.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
			ISIK.kaydet(y)
			yeni[m] = y
		n.material_override = yeni[m]


## Duvarda tek bitki kapariydi, üçü de aynı biçimde sarkıyordu: çatlaktan süren incir filizleri (duvar dibine sarmaşık suda beyaz leke bırakıyordu).
static func _duvar_bitki(kok: Node3D) -> void:
	var z := SUR_Z - 0.06
	# İncir ağacının küçültülmüşü karşıdan yusyuvarlak yeşil bir toptu: dalları seçilen, yukarı açılan iri yapraklı filiz
	var X: Array = []
	for q: Array in [[-3.55, 5.02, 1.0, 0.12], [11.6, 7.25, 0.85, -0.18]]:
		X.append(Transform3D(Basis(Vector3.RIGHT, -0.38) * Basis(Vector3(0, 0, 1), q[3]) * Basis.from_scale(Vector3.ONE * float(q[2])), Vector3(q[0], q[1], z + 0.02)))
	_coklu(kok, _kapari_ag(3), X, [], [], false, AILE.malzeme("bitki")).name = "DuvarBitki"
	var G: Array = []      # kök çatlağının koyusu ve güneşin ters yanına düşen yumuşak gölge: duvara yapıştırılmış okunuyordu
	for q: Array in [[-3.55, 5.02, 1.0], [11.6, 7.25, 0.85]]:
		G.append(Transform3D(Basis.from_scale(Vector3(0.74, 0.66, 1.0) * float(q[2])), Vector3(q[0] - 0.20, q[1] - 0.06, z - 0.004)))
		G.append(Transform3D(Basis.from_scale(Vector3(0.55, 0.16, 1.0)), Vector3(q[0], q[1], z - 0.006)))
	var om := AILE._ag("bitki", "OtA") as Mesh      # derzden süren ot: tek tek değil, ikişer üçer
	if om:
		var O: Array = []
		# eşit aralıklı tek tek ot çıkartma gibi duruyordu: sayısı yarıya indi, tuğla kuşağının ve çatlağın dibinde öbekleşir; duvardan 6–15 cm dışa sarkar
		for q: Array in [[-1.80, 3.29, 3.0], [-1.52, 3.33, 2.1], [-2.02, 3.24, 1.7], [6.02, 4.60, 2.9], [6.27, 4.58, 2.0], [2.05, 5.71, 2.4],
				[4.35, 0.74, 3.2], [4.62, 0.74, 2.3], [-8.25, 0.74, 3.3], [-8.55, 0.74, 2.2]]:
			G.append(Transform3D(Basis.from_scale(Vector3(0.17, 0.13, 1.0) * float(q[2])), Vector3(q[0] - 0.09, q[1] - 0.05, z - 0.005)))
			O.append(Transform3D(Basis(Vector3.RIGHT, -1.05) * Basis(Vector3.UP, fposmod(q[0] * 7.7, TAU)) * Basis.from_scale(Vector3.ONE * float(q[2])), Vector3(q[0], q[1], z)))
		_coklu(kok, om, O, [], [], false, AILE.malzeme("bitki")).name = "DuvarOt"
	var gm := QuadMesh.new()
	gm.size = Vector2.ONE
	gm.orientation = PlaneMesh.FACE_Z
	gm.flip_faces = true
	gm.material = _temas_mal(0.44)
	_coklu(kok, gm, G, [], [], false).name = "DuvarBitkiGolge"


## Konsol taşının üstü ile silme arasında, iki kemerin ayakları arasında 60×15 cm'lik boşluk vardı: surda simsiyah yarık okunuyordu.
## Oraya bir taş örülür: ön yüz ve alt yüz, resmi konsol taşının kendi alnından (tür: 0 A, 1 B, 2 C).
static func _dolgulu(m: Mesh, tur: int) -> Mesh:
	var A := m.surface_get_arrays(0) if m.get_surface_count() > 0 else []
	if A.is_empty() or A[Mesh.ARRAY_VERTEX] == null or tur < 0:
		return m
	var U0: Array = [[0.860, 0.081, 1.0], [0.830, 0.080, 1.0], [0.268, 0.065, -1.0]][tur]
	var uv := func(x: float, y: float) -> Vector2:
		return Vector2(float(U0[0]) + (-0.37 - y) * 0.075 * float(U0[2]), float(U0[1]) + (x - 1.0) * 0.072 * float(U0[2]))
	var x0 := 0.945
	var x1 := 1.555
	var K: Array = []      # [yer, normal, uv]
	for q: Array in [[x0, -0.19], [x1, -0.19], [x1, -0.365], [x0, -0.365]]:
		K.append([Vector3(q[0], q[1], -2.425), Vector3(0, 0, -1), uv.call(q[0], -0.73 - float(q[1]))])
	for q: Array in [[x0, -2.425], [x1, -2.425], [x1, -2.18], [x0, -2.18]]:
		K.append([Vector3(q[0], -0.365, q[1]), Vector3(0, -1, 0), uv.call(q[0], -0.38 - 0.5 * (float(q[1]) + 2.425))])
	var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
	var u: PackedVector2Array = A[Mesh.ARRAY_TEX_UV]
	var t: PackedFloat32Array = A[Mesh.ARRAY_TANGENT] if A[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var c: PackedColorArray = A[Mesh.ARRAY_COLOR] if A[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var ix: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	# Halkanın ön sırasında kırık ve eksik tuğlalar vardı: uzaktan kemer kopuk okunuyordu. Kısa olan öne çekilir, olmayanın yerine arkadakinin kopyası konur.
	var kok_ := PackedInt32Array()
	var yer := {}
	for i in v.size():
		var kk := Vector3i((v[i] * 2000.0).round())
		if not yer.has(kk):
			yer[kk] = i
		kok_.append(yer[kk])
	var bul := func(i: int) -> int:
		while kok_[i] != i:
			kok_[i] = kok_[kok_[i]]
			i = kok_[i]
		return i
	for i in range(0, ix.size(), 3):
		var r0: int = bul.call(ix[i])
		for j in [1, 2]:
			var r1: int = bul.call(ix[i + j])
			if r1 != r0:
				kok_[maxi(r0, r1)] = mini(r0, r1)
				r0 = mini(r0, r1)
	var kut := {}      # parça → [kutu, köşeler]
	for i in v.size():
		var r0: int = bul.call(i)
		if not kut.has(r0):
			kut[r0] = [AABB(v[i], Vector3.ZERO), PackedInt32Array()]
		kut[r0][0] = (kut[r0][0] as AABB).expand(v[i])
		kut[r0][1].append(i)
	# Konsolun üst basamağı 1,74 m'de bitiyor, kemer 2,46 m'ye uzanıyordu: kemerin ucu boşlukta sivri kama gibi okunuyordu. Dört basamak eşit adımla uzar, üstteki kemer ucunun altına girer.
	for r0: int in kut:
		var q: AABB = kut[r0][0]
		if q.size.x < 0.5 or q.size.x > 0.7 or q.end.z < 0.05 or q.position.z < -2.0 or q.end.y > -0.55:
			continue
		var on: float = [-0.62, -1.24, -1.86, -2.44][clampi(roundi((q.end.y + 1.55) / 0.32), 0, 3)]
		for i: int in kut[r0][1]:
			if v[i].z < 0.0:
				v[i].z *= on / q.position.z
	var onde: Array = []
	for r0: int in kut:      # tuğlaların ardındaki kabuk: açık derzden soluk şerit parlıyordu, harcın koyusuna bağlanır
		var q: AABB = kut[r0][0]
		if q.size.x > 1.0 and q.size.y > 0.5 and q.end.y < -0.10:
			for i: int in kut[r0][1]:
				if n[i].y < -0.05:
					u[i] = Vector2(0.4297, 0.7266)
	for r0: int in kut:
		var q: AABB = kut[r0][0]
		if q.position.y < -0.85 or q.position.y > -0.30 or q.size.x > 0.24 or absf(q.end.z + 1.62) > 0.03:
			continue
		onde.append(q.get_center().x)
		if q.position.z > -2.36:
			for i: int in kut[r0][1]:
				if v[i].z < q.position.z + 0.12:
					v[i].z -= q.position.z + 2.46
	for r0: int in kut:
		var q: AABB = kut[r0][0]
		var cx := q.get_center().x
		if q.position.y < -0.85 or q.position.y > -0.30 or q.size.x > 0.24 or q.size.x < 0.08 or absf(q.position.z + 0.78) > 0.03 or q.end.z < 0.0 or onde.any(func(o: float) -> bool: return absf(o - cx) < 0.045):
			continue
		var bas := v.size()
		var es := {}
		for i: int in kut[r0][1]:
			es[i] = bas + es.size()
			v.append(v[i] - Vector3(0, 0, 1.675))
			n.append(n[i])
			u.append(u[i])
			if not t.is_empty():
				t.append_array(t.slice(i * 4, i * 4 + 4))
			if not c.is_empty():
				c.append(c[i])
		for i in range(0, ix.size(), 3):
			if es.has(ix[i]) and es.has(ix[i + 1]) and es.has(ix[i + 2]):
				ix.append_array([es[ix[i]], es[ix[i + 1]], es[ix[i + 2]]])
	var b := v.size()
	for k: Array in K:
		v.append(k[0])
		n.append(k[1])
		u.append(k[2])
		if not t.is_empty():
			t.append_array(PackedFloat32Array([0, -1, 0, -1] if (k[1] as Vector3).z < -0.5 else [0, 0, 1, -1]))
		if not c.is_empty():
			c.append(Color.WHITE)
	for q: int in [0, 4]:      # iki yüz de dışarı bakar (Godot: saat yönü ön)
		for i: int in ([0, 2, 1, 0, 3, 2] if q == 0 else [0, 2, 1, 0, 3, 2]):
			ix.append(b + q + i)
	var B := []
	B.resize(Mesh.ARRAY_MAX)
	B[Mesh.ARRAY_VERTEX] = v
	B[Mesh.ARRAY_NORMAL] = n
	B[Mesh.ARRAY_TEX_UV] = u
	B[Mesh.ARRAY_INDEX] = ix
	if not t.is_empty():
		B[Mesh.ARRAY_TANGENT] = t
	if not c.is_empty():
		B[Mesh.ARRAY_COLOR] = c
	var y := ArrayMesh.new()
	y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B)
	y.surface_set_material(0, m.surface_get_material(0))
	return y


## Sur yüzünde ışığın girmediği yerler ve suyun yolu: kemerlerin altı, kule ile duvarın köşesi (temas gölgesi), üç dört uzun akıntı.
## Tek ağ, tek çizim; çarpan katman (leke/ gibi). COLOR.r koyuluk; UV2.x 1: akıntı (UV −1…1 / 0…1)
static func _koyuluk(kok: Node3D) -> void:
	if not _mal.has("koyuluk"):
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mul, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;\n" \
			+ "uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;\nuniform float poz = 1.0;\nuniform float kat = 4.0;\nvarying vec3 w;\n" \
			+ "vec3 cik(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(0.41666667)) - 0.055, step(vec3(0.0031308), c)); }\nvec3 dog(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }\n" \
			+ "void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\n" \
			+ "void fragment() {\n	vec2 p = vec2(w.x + w.z * 1.3, w.y);\n	float n = texture(gurultu, p * 0.21).r * 0.6 + texture(gurultu, p * 0.83 + 0.3).r * 0.4 - 0.5;\n	vec3 r;\n" \
			+ "	if (UV2.x > 0.5) {\n		float t = UV2.y;\n		float u = UV.x + 0.10 * (texture(gurultu, vec2(t, UV.y * 0.23)).r - 0.5);\n" \
			+ "		float ip = texture(gurultu, vec2(u * 0.17 + t, 0.31 + UV.y * 0.012)).r * 0.68 + texture(gurultu, vec2(u * 0.46 + t * 3.1, 0.77 + UV.y * 0.03)).r * 0.32;\n" \
			+ "		float boy = mix(0.45, 1.05, smoothstep(0.30, 0.72, ip));\n" \
			+ "		float k = smoothstep(0.34, 0.74, ip) * (1.0 - smoothstep(boy * 0.25, boy, UV.y)) * (1.0 - smoothstep(0.25, 1.0, abs(UV.x))) * smoothstep(0.0, 0.16, UV.y);\n" \
			+ "		r = mix(vec3(1.0), vec3(0.56, 0.52, 0.45), clamp(k * COLOR.r * (1.0 + 1.8 * n), 0.0, 1.0));\n" \
			+ "	} else {\n		float k = clamp(COLOR.r * (1.0 + 1.1 * n), 0.0, 1.0);\n		r = mix(vec3(1.0), vec3(0.42, 0.42, 0.46), k);\n	}\n	ALBEDO = cik(dog(r * kat) / poz);\n}"      # r ekran eğrisindeki çarpan (dis_isik.gd KOD_CARPAN ile aynı hesap)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
		ISIK.ekranla(m)
		_mal["koyuluk"] = m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var no := [0]
	# ızgara: köşe(u, v) → [yer, koyuluk, uv, akıntı tohumu ya da −1]
	var izgara := func(nu: int, nv: int, f: Callable) -> void:
		for j in nv + 1:
			for i in nu + 1:
				var q: Array = f.call(float(i) / nu, float(j) / nv)
				st.set_color(Color(q[1], 0, 0))
				st.set_uv(q[2])
				st.set_uv2(Vector2(1.0 if q[3] >= 0.0 else 0.0, q[3]))
				st.add_vertex(q[0])
		for j in nv:
			for i in nu:
				var a: int = no[0] + j * (nu + 1) + i
				for t: int in [a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1]:
					st.add_index(t)
		no[0] += (nu + 1) * (nv + 1)
	var zf := SUR_Z - 0.056
	izgara.call(1, 5, func(u: float, v: float) -> Array:
		return [Vector3(lerpf(-13.86, 13.86, u), [6.7, 7.5, 8.1, 8.7, 9.2, 9.55][roundi(v * 5.0)], zf), [0.0, 0.12, 0.17, 0.20, 0.24, 0.28][roundi(v * 5.0)], Vector2.ZERO, -1.0])
	for sx: float in [-1.0, 1.0]:
		var K := [0.62, 0.44, 0.26, 0.10, 0.0]
		var D := [0.0, 0.12, 0.34, 0.75, 1.35]
		izgara.call(4, 4, func(u: float, v: float) -> Array:      # duvarda
			var i := roundi(u * 4.0)
			return [Vector3(sx * (13.85 - D[i]), lerpf(0.75, 9.5, v), zf - 0.002), K[i] * (0.8 if v < 0.1 else 1.0), Vector2.ZERO, -1.0])
		izgara.call(4, 4, func(u: float, v: float) -> Array:      # kulenin yan yüzünde
			var i := roundi(u * 4.0)
			return [Vector3(sx * 13.845, lerpf(0.75, 9.5, v), zf - 0.004 - D[i]), K[i] * (0.8 if v < 0.1 else 1.0), Vector2.ZERO, -1.0])
	# yerde yatan kepçe ile süngerin sapı: taşa değdiği yerde ince, yumuşak temas koyuluğu
	for q: Array in [[Vector3(1.02, 0, -0.30), Vector3(3.0, 0, -0.34)], [Vector3(3.02, 0, -0.19), Vector3(1.0, 0, -0.15)]]:
		var ko := Vector3(-0.25, YOL_Y + 0.034, SUR_Z - 1.4)
		izgara.call(4, 6, func(u: float, v: float) -> Array:
			var k: float = [0.0, 0.62, 1.0, 0.62, 0.0][roundi(u * 4.0)]
			return [ko + (q[0] as Vector3).lerp(q[1], v) + Vector3(-0.012, 0, (u * 2.0 - 1.0) * 0.062 + 0.012), k * lerpf(1.0, 0.72, v) * (0.0 if v < 0.01 or v > 0.99 else 1.0), Vector2.ZERO, -1.0])
	# kemer gözü: baştan başa tek koyuluktaydı, kemerin altı düz siyah okunuyordu. Tepede ve konsolun güneşe arkası kalan yanında koyu, dipte sudan ve taştan seken ışıkla açık
	for i in 11:
		var x0 := -15.25 + i * 2.5 + float(KEMER_EN[i]) + 1.25 * (2.5 + float(KEMER_EN[i + 1]) - float(KEMER_EN[i])) / 2.5
		var x1 := -15.25 + (i + 1) * 2.5 + float(KEMER_EN[i + 1]) + 1.25 * (2.5 + float(KEMER_EN[i + 2]) - float(KEMER_EN[i + 1])) / 2.5 if i + 2 < KEMER_EN.size() else x0 + 2.5
		if x0 < -13.9 or x1 > 13.9:
			continue
		izgara.call(8, 6, func(u: float, v: float) -> Array:
			var x := lerpf(x0, x1, u)
			var yan := exp(-(x1 - x - 0.18) / 0.42) * 0.95 + exp(-(x - x0 - 0.18) / 0.16) * 0.55      # güneş +x'ten: gölge konsolun −x yanında uzar
			var ust := pow(v, 1.7) * 0.85
			return [Vector3(x, lerpf(7.75, 9.50, v), zf - 0.0025), clampf(maxf(yan, ust) + 0.35 * minf(yan, ust), 0.0, 1.0) * smoothstep(0.0, 0.30, v), Vector2.ZERO, -1.0])
	for i in 12:      # konsolun duvara oturduğu yer: altına ve güneşin ters yanına düşen yumuşak koyuluk
		var en := (2.5 + float(KEMER_EN[i + 1]) - float(KEMER_EN[i])) / 2.5
		var kx := -15.25 + i * 2.5 + float(KEMER_EN[i]) + 1.25 * en
		if absf(kx) > 13.6:
			continue
		izgara.call(4, 5, func(u: float, v: float) -> Array:
			var k: float = [0.0, 0.8, 1.0, 0.8, 0.0][roundi(u * 4.0)]
			return [Vector3(kx - 0.62 * v - 0.03 + (u * 2.0 - 1.0) * 0.44 * en, 9.62 - 1.86 * float(KEMER_BOY[i]) - 1.15 * v, zf - 0.003), 0.42 * k * [1.0, 0.9, 0.66, 0.38, 0.14, 0.0][roundi(v * 5.0)], Vector2.ZERO, -1.0])      # güneş soldan sıyırır: gölge aşağı ve yana uzar. Tuğla kuşağının üstünde is damgası gibi okunuyordu: hafif
	for q: Array in [[4.9, 9.0, 0.30, 5.4, 0.62, 0.13], [-10.3, 9.0, 0.36, 6.4, 0.70, 0.71]]:
		izgara.call(1, 1, func(u: float, v: float) -> Array:
			return [Vector3(q[0] + (u * 2.0 - 1.0) * q[2], q[1] - q[3] * v, zf - 0.004), q[4], Vector2(u * 2.0 - 1.0, v), q[5]])
	# sarayın bahçe yüzü çimene jilet gibi iniyordu: dipte ıslanmış, kirli taş ve ayak basılan toprak
	var hs := func(x: float, z: float) -> float: return _sehir_h(x, z)
	izgara.call(14, 4, func(u: float, v: float) -> Array:
		var x := lerpf(-4.95, -33.0, u)
		return [Vector3(x, float(hs.call(x, 80.6)) - 0.05 + 2.3 * v, 80.825), [0.95, 0.70, 0.38, 0.14, 0.0][roundi(v * 4.0)], Vector2.ZERO, -1.0])
	izgara.call(14, 3, func(u: float, v: float) -> Array:
		var x := lerpf(-4.3, -33.0, u)
		var z := 80.9 - 1.7 * v
		return [Vector3(x, float(hs.call(x, z)) + 0.05, z), [0.85, 0.50, 0.20, 0.0][roundi(v * 3.0)], Vector2.ZERO, -1.0])
	# kuma çekilmiş kayıklar gölgesizdi, kumun üstünde yüzer okunuyordu: teknenin dibi koyu, gölge güneşin ters yanına (−x) uzar
	for q: Array in KUM_KAYIK:
		var kb := Basis(Vector3.UP, deg_to_rad(q[2]))
		izgara.call(14, 8, func(u: float, v: float) -> Array:
			var a := (u * 2.0 - 1.0) * 1.35
			var c := (v * 2.0 - 1.0) * 1.9
			var w := kb * Vector3(c * 0.72, 0, a * 2.6) + Vector3(q[0] - 0.34, 0, q[1] + 0.10)
			var en := maxf(1.0 - a * a, 0.0)      # teknenin mekik biçimi
			var k := (1.0 - smoothstep(0.55, 1.35, absf(c) / maxf(sqrt(en), 0.25))) * (1.0 - smoothstep(0.86, 1.30, absf(a)))
			return [Vector3(w.x, _kiyi_h(w.x, w.z) + 0.06, w.z), 1.0 * k, Vector2.ZERO, -1.0])
	var mi := MeshInstance3D.new()
	mi.name = "SurKoyuluk"
	mi.mesh = st.commit()
	mi.material_override = _mal["koyuluk"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("birlik_yok", true)
	kok.add_child(mi)


## Korkuluğun taşması surun yüzünü suyun 3,5 m üstüne dek gölgede bırakır (güneş duvara 14° ile sıyırır): koca yüz düz, tek parlaklıkta okunuyordu.
## Güneş suda kırılıp duvara vurur: dalgayla oynayan ışık ağı. Tek ağ, tek çizim, yalnız toplar; aşağıda güçlü, yukarı doğru iri ve soluk.
static func _su_isigi(kok: Node3D) -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform float poz = 1.0;
uniform float kat = 4.0;
varying vec3 w;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.y); }
float ag(vec2 p, float t) {      // hücre sınırları: suyun duvara düşürdüğü ışık ağı
	vec2 i = floor(p), f = fract(p); float a = 8.0, b = 8.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); float k = h(i + g); vec2 r = g + 0.5 + 0.40 * sin(vec2(k, fract(k * 57.31)) * 6.2831853 + t) - f; float d = dot(r, r);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	} }
	return 1.0 - smoothstep(0.0, 0.34, sqrt(b) - sqrt(a));
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float y = max(w.y, 0.0), x = w.x + w.z * 0.7;
	vec2 bk = vec2(texture(gurultu, vec2(x * 0.031 + TIME * 0.004, y * 0.05)).r, texture(gurultu, vec2(x * 0.047 + 0.4, y * 0.07 - TIME * 0.006)).r) - 0.5;
	float iri = mix(0.62, 0.30, smoothstep(0.5, 7.0, y));      // yukarıda ağ irileşir
	vec2 p = vec2(x * 0.80 + 0.35 * y, y * 0.42 - x * 0.12) * iri * 2.0 + bk * 2.4;
	float n = ag(p, TIME * 0.9) * 0.62 + ag(p * 1.7 + 7.3, -TIME * 1.1) * 0.38;
	float obek = smoothstep(0.38, 0.66, texture(gurultu, vec2(x * 0.017 + TIME * 0.003, y * 0.022 + 0.31)).r * 0.65 + texture(gurultu, vec2(x * 0.052 - TIME * 0.005, y * 0.06)).r * 0.35);      // her yerde değil: öbek öbek
	float g = n * n * (0.25 + 0.75 * obek) * exp(-y * 0.17) * COLOR.r;
	ALBEDO = vec3(1.0, 0.93, 0.74) * g * 0.30 / kat / max(poz, 0.01);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
	ISIK.ekranla(m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var no := [0]      # lambda değeri kopyalar: dizi
	var levha := func(a: Vector3, b: Vector3, guc: float) -> void:      # a, b: dipte iki uç; 0,7–9,0 m
		for v: Array in [[a, 0.7, guc], [b, 0.7, guc], [b, 9.0, guc * 0.55], [a, 9.0, guc * 0.55]]:
			st.set_color(Color(v[2], 0, 0))
			st.add_vertex(Vector3((v[0] as Vector3).x, v[1], (v[0] as Vector3).z))
		for t: int in [0, 1, 2, 0, 2, 3]:
			st.add_index(no[0] + t)
		no[0] += 4
	for i in range(-1, 3):      # perdeler ile kulelerin denize bakan yüzü
		var ox := i * ADIM
		levha.call(Vector3(ox - 13.85, 0, SUR_Z - 0.062), Vector3(ox + 13.85, 0, SUR_Z - 0.062), 1.0)
	for kx: float in [-51.0, -17.0, 17.0, 51.0, 85.0]:
		levha.call(Vector3(kx - 3.05, 0, SUR_Z - 3.165), Vector3(kx + 3.05, 0, SUR_Z - 3.165), 0.45)
	var mi := MeshInstance3D.new()
	mi.name = "SudanIsik"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("birlik_yok", true)
	kok.add_child(mi)


## Topun yakından okunan iki eksiği (yalnız görünüş, topun ağına ve mekaniğine dokunmaz): kasnağın kare perçinleri çemberle aynı dokuyu
## paylaştığından boş kare çerçeve okunuyordu → dövme kubbe perçin; muylunun düz kesik alnı tahta gibiydi → döküm göbek ve demir yatak bileziği.
static func _top_ayrinti(b: Node3D) -> void:
	var t := b.find_child("KucukTop", true, false) as Node3D
	if t == null or not TASKIT.var_mi("kucuk_top"):
		return
	var mal := TASKIT.malzeme("kucuk_top")
	var P := PackedVector2Array([Vector2(0.0165, 0.0), Vector2(0.0158, 0.0035), Vector2(0.0125, 0.0065), Vector2(0.0068, 0.0086), Vector2(0.0, 0.0092)])
	var pm := _torna(P, 10, Vector2(0.438, 0.030))
	for ad: String in ["Teker_R", "Teker_L"]:
		var n := t.find_child(ad, true, false) as Node3D
		if n == null:
			continue
		var X: Array = []
		for i in 10:
			var a := deg_to_rad(11.434 + 36.0 * i)
			var y := Vector3(0, cos(a), sin(a))
			X.append(Transform3D(Basis(Vector3.RIGHT, y, Vector3.RIGHT.cross(y)), y * 0.3462 + Vector3(0.012 if i % 2 == 0 else -0.012, 0, 0)))
		_coklu(n, pm, X, [], [], false, mal).name = "KasnakPercin"
	var pv := t.get_parent().get_parent().get_node_or_null("Pivot") as Node3D
	if pv == null:
		return
	var gm := _torna(PackedVector2Array([Vector2(0.0500, -0.002), Vector2(0.0490, 0.0030), Vector2(0.0455, 0.0048), Vector2(0.0370, 0.0050), Vector2(0.0345, 0.0020), Vector2(0.0170, 0.0016),
		Vector2(0.0145, 0.0060), Vector2(0.0090, 0.0084), Vector2(0.0, 0.0090)]), 28, Vector2(0.8805, 0.2869))
	var bm := _torna(PackedVector2Array([Vector2(0.0790, -0.060), Vector2(0.0790, -0.002), Vector2(0.0770, 0.0), Vector2(0.0600, 0.0), Vector2(0.0580, -0.002), Vector2(0.0580, -0.060)]), 28, Vector2(0.717, 0.0657))
	var G: Array = []
	var B: Array = []
	for sx: float in [-1.0, 1.0]:
		var bz := Basis(Vector3(0, -sx, 0), Vector3(sx, 0, 0), Vector3(0, 0, 1))      # torna ekseni (y) muylunun dışına bakar
		G.append(Transform3D(bz, Vector3(sx * 0.2967, 0, 0)))
		B.append(Transform3D(bz, Vector3(sx * 0.272, 0, 0)))
	_coklu(pv, gm, G, [], [], false, mal).name = "MuyluGobek"
	_coklu(pv, bm, B, [], [], false, mal).name = "MuyluBilezik"


## Kesiti (yarıçap, yükseklik) y ekseninde döndürür; bütün yüz dokunun tek noktasını okur (renk oradan, biçim ağdan)
static func _torna(P: PackedVector2Array, n: int, uv: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in P.size() - 1:
		var d := P[i + 1] - P[i]
		var nn := Vector2(d.y, -d.x).normalized()      # dışa ve yukarı
		for j in n:
			for q: Array in [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]:
				var a: float = float(q[1]) / n * TAU
				st.set_normal(Vector3(cos(a) * nn.x, nn.y, sin(a) * nn.x))
				st.set_uv(uv + Vector2(cos(a), sin(a)) * P[q[0]].x * 0.12)
				st.add_vertex(Vector3(cos(a) * P[q[0]].x, P[q[0]].y, sin(a) * P[q[0]].x))
	st.generate_tangents()
	return st.commit()


## Uzak okçunun yayı da kor gibi parlıyordu: gerilmiş yay gövdenin önünde (z > 0,45 m), yalnız o köşeler koyulur. Ağın kopyası: öbür bölümler değişmez.
static func _koyu_yay(m: Mesh) -> Mesh:
	var ad := "yay_%d" % m.get_instance_id()
	if not _mal.has(ad):
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in c.size():
			if v[i].z > 0.45:
				c[i] = Color(c[i].r * 0.42, c[i].g * 0.50, c[i].b * 0.70, c[i].a)
		a[Mesh.ARRAY_COLOR] = c
		var y := ArrayMesh.new()
		y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		for k: String in m.get_meta_list():
			y.set_meta(k, m.get_meta(k))
		_mal[ad] = y
	return _mal[ad]


## Komşu kesimlerin nöbetçileri parapetin üç metre gerisindeydi: sudan bakınca siperin üstünde sahipsiz mızrak uçları ve tepeler. Her biri en yakın mazgal
## aralığına, siperin dibine gelir: gövdesi görünür, mızrağı elindedir. (far_sway onları temel dönüşümden oynatır: o da güncellenir.)
static func _yan_nobetci(b: Node3D) -> void:
	var yeni_x := {}      # eski yer → aralık: iki kişi aynı mazgal aralığına düşünce okçunun kolu mızraklının gövdesinden çıkıyordu
	for n: Node in b.get_children():
		if n.get_script() != UZAK_SALLA:
			continue
		var MIZ: Array = n.get("_sets").filter(func(q: Array) -> bool: return (q[0] as Node).get_meta("crowd_spec", {}).get("arm", "") == "spear").map(func(q: Array) -> MultiMeshInstance3D: return q[0])
		for q: Array in n.get("_sets"):
			var m := (q[0] as MultiMeshInstance3D).multimesh
			if (q[0] as Node).get_meta("crowd_spec", {}).get("arm", "") == "bow":      # yayı germiş okçunun yalnız göğsü görünüyor, kolları yana açılmış bir kütle okunuyordu: aynı adam mızrağıyla dikilir
				var mz: MultiMeshInstance3D = MIZ[MIZ.size() / 2 if q[1].size() % 2 == 0 else 0] if MIZ else null
				m.mesh = mz.multimesh.mesh if mz else _koyu_yay(m.mesh)
				if mz:      # gövdeyle birlikte resmi de: okçunun resmi mızraklıya giyince yüzsüz kahverengi bir leke kalıyordu
					(q[0] as MultiMeshInstance3D).material_override = mz.material_override
			if m.mesh.has_meta("gderi"):      # surdan sudaki kayığa 40 piksel düşen adam: dokulu ağın küçültülmüş katı ten rengini atlasın koyu zeminine karıştırıyor, yüz kara leke oluyordu. Rengi köşelerde olan ağ (uzak_kisi.gd); kulenin ardında kaldığı için yürüyüş yolundan görünmez
				if not _mal.has("yan_kisi"):
					var ym := KISI.malzeme().duplicate() as StandardMaterial3D
					ym.albedo_color = Color(1.16, 1.13, 1.08)      # gökten ve sudan seken dolgu ışığı
					_mal["yan_kisi"] = ym
				m.mesh = KISI.ag(m.mesh as ArrayMesh)
				(q[0] as MultiMeshInstance3D).material_override = _mal["yan_kisi"]
			for i in m.instance_count:
				var t: Transform3D = q[1][i]
				if absf(t.origin.x) < 20.0 or absf(t.origin.y - YOL_Y) > 0.3 or absf(t.origin.z - SUR_Z - 1.0) > 0.3:
					continue
				var es := roundi(t.origin.x * 5.0)
				if not yeni_x.has(es):
					var ax := snappedf(t.origin.x + 0.63 + 1.1, 2.5)
					if is_equal_approx(ax, -27.5):      # kayıktan bakınca karenin sağ kenarında yarım kalıyordu
						ax = -32.5
					while yeni_x.values().has(ax):
						ax += 2.5 * signf(ax)
					yeni_x[es] = ax
				t.origin = Vector3(float(yeni_x[es]) - 1.1 - (0.63 if t.origin.x > 0.0 else 1.20), t.origin.y - 0.018, SUR_Z - 1.15)      # sudan çapraz bakınca yayı dişin ardında kalmasın
				t.basis = Basis(Vector3.UP, [-0.78, -0.30, -0.55, 0.12][absi(roundi(t.origin.x / 2.5)) % 4]) * t.basis      # hepsi aynı yöne bakan büst dizisiydi: her biri başka yere, yüzleri güneşe
				q[1][i] = t
				m.set_instance_transform(i, t)
	for n: Node in b.get_children():      # kule tepesindeki mızraklının da yalnız mızrağı görünüyordu
		if (n is Person or n is Soldier) and (n as Node3D).position.y > YOL_Y + 3.0:
			for c: Node in n.find_children("Spear", "Node3D", true, false):
				(c as Node3D).visible = false
			if n.find_child("Bow", true, false) != null:      # kule tepesindeki okçu dişin ardında yarım kalıyor, kambur bir leke okunuyordu
				(n as Node3D).visible = false


## Mevzinin nöbetçileri (yeni taş): 1) okçu ve mızraklı diş taşının tam arkasında dikiliyordu, önünü göremezdi: en yakın mazgal boşluğuna
## (en çok 1,3 m yana) alınır. 2) Ayaklarının altında yumuşak temas koyuluğu yoktu, taşın üstünde yüzer gibi okunuyorlardı.
static func _nobetci(b: Node3D) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.78, 0.62)
	pm.material = _temas_mal(0.40)      # 0,62 ayakkabıyı yutuyor, kara yağ lekesi okunuyordu
	for n: Node in b.get_children():
		if not (n is Person or n is Soldier) or n == b.get("player"):
			continue
		var p := n as Node3D
		if absf(p.position.z - SUR_Z) > 4.0 or absf(p.position.x) > 21.0 or p.position.y < YOL_Y - 0.3:
			continue
		for c: Node in n.get_children():
			if c.get_script() == SAPLAMA:
				c.set_script(NOBET)
		if n.has_meta("garrison") and absf(p.position.y - YOL_Y) < 0.3 and absf(p.position.x) < 13.0:
			# altı adam aynı yöne, aynı dik duruşla diziliydi, yandan bakınca da iç içe okunuyordu: mazgal aralıklarına dağılır, ikisi birbirine döner, biri
			# şehre bakar. Çiftler dişlerin ardında: aralıktan yalnız mızrak ucu ve tepe görünüyordu. [kurulduğu x, yeni x, z, yön, iş: "at" bir eli taşta gözler (elin yeri, gövdenin dönüşü) ve ok atar, "dik" yayını önünde dikine tutup gözler (dönüş) ve ok atar, "konus" anlatır, "dinle" kollar kavuşuk dinler, "" bekler]
			for q: Array in [[-11.5, -10.70, 64.35, -2.02, "konus"], [-8.6, -12.55, 63.45, 2.60, ""], [-5.8, -5.50, 60.50, PI, "siper", -0.38],
					[5.6, 4.45, 60.44, PI - 0.72, "at", Vector3(4.26, 0, 59.97), 0.42], [8.4, 9.90, 64.60, -2.45, ""], [11.3, 9.00, 63.30, -0.15, "dinle"]]:
				if absf(p.position.x - float(q[0])) < 0.05:
					p.position = Vector3(q[1], p.position.y - 0.018, q[2])      # tabanlar döşemenin pürüzü üstünde bir iki santim havada kalıyordu
					p.rotation.y = q[3]
					for c: Node in n.get_children():
						if c.get_script() == SU_OLAY.OKCU:
							if q[4] == "dik" or q[4] == "siper":
								c.set_script(SUR_OKCU)
								c.call("_ready")
								c.call("kur_dik", q[5], q[4] == "siper")
							elif q[4] == "at":
								c.set_script(SUR_OKCU)
								c.call("_ready")
								var el: Vector3 = q[5]
								el.y = _siper_tasi(b, el.x + 0.05, 0 if el.x < 0.0 else 1)
								c.set("yuz", Vector3.UP)
								c.call("kur", el, q[6])
							else:
								c.set_process(false)
						elif c.get_script() == NOBET:
							c.set("bakis", 0.12)      # yanındakine dönük durur, çevreye az bakınır
					if q[4] == "konus":
						n.add_child(SOHBET.new())
					elif q[4] == "dinle" and (n as Person).rig != null:
						(n as Person).rig.activity = "arms_folded"
					if q[0] > 8.0:      # kulenin gölge yüzünün önünde iki kara leke okunuyorlardı: taştan ve gökten seken dolgu ışığı
						_dolgu_isik(n, 0.38)
					break
		var mi := MeshInstance3D.new()
		mi.name = "AyakTemas"
		mi.mesh = pm
		mi.position = Vector3(0, 0.03, 0.02)
		mi.scale = Vector3(0.80, 1.0, 0.76)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		mi.set_meta("birlik_yok", true)
		p.add_child(mi)


static func _dolgu_isik(n: Node, guc: float) -> void:
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		var m := g.material_override as BaseMaterial3D
		if m == null and g is MeshInstance3D and (g as MeshInstance3D).mesh != null and (g as MeshInstance3D).mesh.get_surface_count() > 0:
			m = (g as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if m == null or m.emission_enabled or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		m = m.duplicate()
		m.emission_enabled = true
		m.emission = Color(1.0, 0.97, 0.94) if m.albedo_texture else m.albedo_color
		m.emission_texture = m.albedo_texture
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_energy_multiplier = guc
		g.material_override = m


## Okçunun boştaki eli omuz hizasında dişin tepesine uzanıyor, parmakları taşa gömülüyordu; mazgal eşiği ise diz hizasında (53 cm), el yetişmez. Yıkılan
## dişten toplanıp eşiğe, dişin dibine dizilmiş iki kesme taş (ailenin kendi taşları, aynı doku): üstü kalça hizasında, el oraya basar. Dönen: taşın üst yüzü (y).
const SIPER_TAS := [[Vector3(0.375, 0.256, 0.545), 0.02, 0.0, Vector3(0.345, 0.222, 0.515), -0.07, 0.004], [Vector3(0.385, 0.248, 0.54), -0.02, 0.0, Vector3(0.35, 0.226, 0.52), 0.08, -0.004]]
const ESIK_Y := 10.127      # mazgal eşiğinin üstü (ölçüldü: 10,122–10,131)
## Taş yüzü → atlas (mazgal_b_renk): uv = A + B·p + C·q; p ve q yamanın kendi metresinde, [p0, p1, q0, q1]
const TAS_YAMA := {
	"uzun": [Vector2(0.89634, 0.67774), Vector2(-0.22999, 0.00137), Vector2(-0.00135, -0.22970), [0.030, 0.436, 0.284, 0.490]],
	"uzun2": [Vector2(0.89465, 0.21772), Vector2(-0.22924, -0.00067), Vector2(-0.00078, 0.22875), [0.036, 0.424, 0.772, 0.934]],
	"uc2": [Vector2(1.00152, 0.10650), Vector2(-0.00226, -0.22951), Vector2(-0.22950, 0.00213), [-1.092, -0.586, 1.003, 1.187]],
	"ust": [Vector2(-0.23738, 0.81945), Vector2(0.23140, -0.00195), Vector2(-0.00345, 0.22584), [1.27, 1.82, -1.10, -0.58]],
}


static func _siper_tasi(kok: Node3D, x: float, no: int) -> float:
	var y := ESIK_Y
	for k in 2:
		var b: Vector3 = SIPER_TAS[no][k * 3]
		var mi := _parca(kok, _kesme_tas(b, no * 2 + k), Transform3D(Basis(Vector3.UP, SIPER_TAS[no][k * 3 + 1]), Vector3(x + float(SIPER_TAS[no][k * 3 + 2]), y - 0.003, 59.79)), AILE.malzeme("mazgal_b"))
		mi.name = "SiperTasi"
		mi.set_meta("birlik_yok", true)
		y += b.y - 0.003
	return y


## Kenarı aşınmış, köşesi kırık kesme taş; doku diş taşlarının açıkta kalan yüzlerinden (gizli yüzleri atlasta kapkara). Kök taban ortası.
static func _kesme_tas(b: Vector3, no: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	var yar := b * 0.5
	var r := 0.024
	# [dışa bakan yön, yüzün eni, yüzün boyu, yama]
	for f: Array in [[Vector3.UP, Vector3.RIGHT, Vector3.BACK, "ust"], [Vector3.DOWN, Vector3.LEFT, Vector3.BACK, "ust"], [Vector3.BACK, Vector3.RIGHT, Vector3.DOWN, "uzun2"], [Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN, "uzun"],
			[Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN, "uc2"], [Vector3.LEFT, Vector3.BACK, Vector3.DOWN, "uc2"]]:
		var n: Vector3 = f[0]
		var e: Vector3 = f[1]
		var u: Vector3 = f[2]
		var Y: Array = TAS_YAMA[f[3]]
		var w: Array = Y[3]
		var ne := 14
		var nu := 14 if absf(n.y) > 0.5 else 8
		for i in ne + 1:
			for j in nu + 1:
				# kenara yakın dizi sık: yuvarlanan kenar pürüzsüz dönsün
				var s0 := 0.5 - 0.5 * cos(PI * float(i) / ne)
				var t0 := 0.5 - 0.5 * cos(PI * float(j) / nu)
				var p := n * absf(n.dot(yar)) + e * absf(e.dot(yar)) * (s0 * 2.0 - 1.0) + u * absf(u.dot(yar)) * (t0 * 2.0 - 1.0)
				var ic := p.clamp(-yar + Vector3.ONE * r, yar - Vector3.ONE * r)
				p = ic + (p - ic).normalized() * r if p != ic else p
				# yontu dalgası (üstte 2 mm: el oraya basar), bir köşesi kopuk
				var nn := (p - ic).normalized() if p != ic else n      # yüzler kenarda aynı noktaya kaysın: arada ince yarık kalıyordu
				var d := _gur(p.x * 9.0 + no * 7.0, p.z * 9.0 + p.y * 13.0) * lerpf(0.0050, 0.0020, maxf(nn.y, 0.0))
				var ks := Vector3(yar.x, yar.y, yar.z * (1.0 if no % 2 == 0 else -1.0))
				p += nn * d
				var kop := (p - ks).dot(Vector3(1, 1, signf(ks.z)).normalized()) + 0.050 + 0.010 * _gur(p.x * 40.0, p.z * 40.0 + p.y * 30.0)
				if kop > 0.0:
					p -= Vector3(1, 1, signf(ks.z)).normalized() * kop
				st.set_uv((Y[0] as Vector2) + (Y[1] as Vector2) * lerpf(w[0], w[1], s0) + (Y[2] as Vector2) * lerpf(w[2], w[3], 1.0 - t0))
				st.set_color(Color.WHITE)
				st.add_vertex(p + Vector3(0, yar.y, 0))
				if i > 0 and j > 0:
					var a := k + i * (nu + 1) + j
					var q := a - nu - 1
					var ters := e.cross(u).dot(n) > 0.0
					for t: int in ([q - 1, a - 1, a, q - 1, a, q] if ters else [q - 1, a, a - 1, q - 1, q, a]):
						st.add_index(t)
		k += (ne + 1) * (nu + 1)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Şehre inen merdivenin başı: sahanlığın kaplaması eksikti (15 cm'lik derin yarık, sündürülmüş resim), korkuluksuz ağız boşlukta duran taş kütlesi
## okunuyordu. Üstüne yol kotunda altı kesme taş. Küpeşte denendi, kirişi bahçe yolunun önünden geçti: konmaz. Yalnız görünüş; çarpışma eskisi.
static func _merdiven_basi(kok: Node3D) -> void:
	var m := AILE.malzeme("mazgal_b")
	for i in 2:
		for j in 3:
			var t := _parca(kok, _kesme_tas(Vector3(0.482, 0.10, 0.588), i * 3 + j), Transform3D(Basis(Vector3.UP, 0.012 * ((i * 3 + j) % 3 - 1)), Vector3(1.225 + 0.490 * i, YOL_Y - 0.064 + 0.004 * ((i + j) % 2), 65.325 + 0.596 * j)), m)
			t.name = "SahanlikTasi"


## Döşemenin şehir yanı bomboştu: nöbetçilerin su fıçısı ve iki torba erzakı iç kenarda, yürüyenin yolundan uzakta (mevzinin kendi eşya takımı).
static func _ic_kenar(kok: Node3D) -> void:
	var y := YOL_Y + 0.02
	for q: Array in [["FiciKapali", 1.42, 64.48, 40.0, 1.0], ["Hartuc", 0.86, 64.42, 25.0, 1.45], ["Hartuc", 0.60, 64.66, 160.0, 1.25], ["Hartuc", 0.98, 64.76, 250.0, 1.35]]:
		y = YOL_Y + (0.02 if q[0] == "FiciKapali" else -0.022)      # torbanın dibi yuvarlak: taşa bir parmak oturur
		var mi: MeshInstance3D = TASKIT.esya(kok, q[0], Vector3(q[1], y, q[2]), Vector3(0, q[3], 0))
		mi.scale = Vector3.ONE * float(q[4])
		if q[0] == "Hartuc":      # bezleri pürüzsüzdü
			var tm := (TASKIT.malzeme("mevzi_esya") as ShaderMaterial).duplicate() as ShaderMaterial
			tm.set_shader_parameter("ince_doku", load(R + "sur/tas_ince.webp"))
			tm.set_shader_parameter("ince", 0.5)
			tm.set_shader_parameter("bez", 1.0)
			ISIK.ekranla(tm)
			mi.material_override = tm
	y = YOL_Y + 0.02
	for f: Array in [[Vector3(1.42, y + 0.36, 64.48), 0.27, 0.72], [Vector3(0.82, y + 0.2, 64.6), 0.34, 0.4]]:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sil := CylinderShape3D.new()
		sil.radius = f[1]
		sil.height = f[2]
		cs.shape = sil
		sb.position = f[0]
		sb.add_child(cs)
		kok.add_child(sb)


## Kepçe ile sünger dişe dayalıyken yandan topu çaprazlama kesiyor, dibi de taşa oturmuyordu: korkuluğun dibinde yerde yatarlar
## (başları yerde, sapın öbür ucu da).
## Gülle yığını ve kova da kenardan ortaya, topun yanına gelir.
static func _sap(b: Node3D) -> void:
	for q: Array in [["Kepce", Vector3(1.02, 0.040, -0.30), Vector3(3.0, 0.088, -0.34), 0.0], ["Sunger", Vector3(3.02, 0.040, -0.19), Vector3(1.0, 0.102, -0.15), 60.0]]:
		for n: MeshInstance3D in b.find_children("Kit_" + str(q[0]), "MeshInstance3D", true, false):
			var y: Vector3 = (q[2] - q[1]).normalized()
			var x := y.cross(Vector3(0, 0, 1)).normalized()
			n.transform = Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, deg_to_rad(q[3])), q[1])
	for q: Array in [["GulleYigini", Vector3(1.32, 0.02, 0.52)], ["Kova", Vector3(1.80, 0.02, 0.10)], ["Kama", Vector3(0.70, 0.02, 1.42)]]:
		for n: MeshInstance3D in b.find_children("Kit_" + str(q[0]), "MeshInstance3D", true, false):
			n.position = q[1]
			if q[0] == "GulleYigini":
				n.mesh = _gulle_cerceve(n.mesh)


## Yığını tutan üç takoz birbirine değmiyordu: kopuk tahta okunuyordu. Aynı tahtalar üçgenin kenarlarına oturur: her biri öbürünün yüzüne dayanır, öteki ucu
## köşeyi bir karış geçer. Yandaki tek gülle çerçevenin dışına kayar.
static func _gulle_cerceve(m: Mesh) -> Mesh:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	const EN := 0.047
	const YARI := 0.1157      # tahtanın iç yüzünün üçgenin ortasına uzaklığı: dipteki güllelere değer
	var o := Vector3(0, 0, 0.0013)
	var degisti := false
	var tek := {}      # tahtaların köşeleri
	for q: Array in [[Vector3(0.022, 0.024, -0.139), Vector3(1, 0, 0)], [Vector3(0.109, 0.025, 0.089), Vector3(-0.5, 0, 0.8660254)], [Vector3(-0.131, 0.025, 0.05), Vector3(-0.5, 0, -0.8660254)]]:
		var d: Vector3 = q[1]
		var dis := Vector3(d.z, 0, -d.x)      # üçgenin dışına
		var bas := o + dis * YARI - d * YARI * sqrt(3.0)
		for i in v.size():
			if tek.has(i):
				continue
			var e := v[i] - (q[0] as Vector3)
			var u := e.dot(d)
			var w := e.dot(dis)
			if absf(absf(u) - 0.1972) > 0.003 or absf(w) < 0.012 or absf(w) > 0.0262 or absf(e.y) < 0.014 or absf(e.y) > 0.030:
				continue
			degisti = true
			tek[i] = true
			var t := clampf(u / 0.386 + 0.5, 0.0, 1.0)
			var k := clampf(w / EN + 0.5, 0.0, 1.0)
			var b0 := -k * EN / sqrt(3.0)      # dayandığı uç 60° pahlı
			var b1 := YARI * 2.0 * sqrt(3.0) + EN * 1.1547 + 0.030
			v[i] = bas + dis * (w + EN * 0.5) + d * lerpf(b0, b1, t) + Vector3(0, v[i].y, 0)
			if absf(nr[i].dot(d)) > 0.7 and t < 0.5:
				nr[i] = (-d * 0.866 - dis * 0.5).normalized()
	if not degisti:
		return m
	for i in v.size():
		if not tek.has(i) and v[i].distance_to(Vector3(0.27, 0.056, -0.065)) < 0.062:
			v[i] += Vector3(0.075, 0, 0.075)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	var y := ArrayMesh.new()
	y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	y.surface_set_material(0, m.surface_get_material(0))
	return y


static func _temas_mal(guc := 0.62) -> ShaderMaterial:
	var ad := "temas%d" % roundi(guc * 100.0)
	if not _mal.has(ad):
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled;\n" \
			+ "void vertex() { vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 1.0 - 0.05 / max(length(v.xyz), 0.3); POSITION = PROJECTION_MATRIX * v; }\n" \
			+ "void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = vec3(0.020, 0.015, 0.010); ALPHA = %.2f * (1.0 - smoothstep(0.52, 1.0, r)); }" % guc
		var m := ShaderMaterial.new()
		m.shader = sh
		_mal[ad] = m
	return _mal[ad]


## Eşyanın taşa değdiği yer: motorun gölgesi yumuşak temas koyuluğu vermez, çuval ve fıçı taşın üstünde yüzer gibi okunurdu
static func _temas(b: Node3D, kok: Node3D) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	pm.material = _temas_mal()
	var X: Array = []
	for n: MeshInstance3D in b.find_children("Kit_*", "MeshInstance3D", true, false):
		var k := n.mesh.get_aabb()
		var a := n.global_transform * k
		if n.layers == 0 or absf(a.position.y - YOL_Y - 0.02) > 0.07 or a.size.x > 1.2 or a.size.z > 1.2:
			continue
		var y := n.global_basis.orthonormalized()
		if y.y.y < 0.97:      # duvara dayalı sap: yalnız ucu değer
			var u1 := n.global_transform * Vector3(0, k.position.y, 0)
			var u2 := n.global_transform * Vector3(0, k.end.y, 0)
			var u := u1 if u1.y < u2.y else u2
			X.append(Transform3D(Basis.from_scale(Vector3(0.20, 1, 0.20)), Vector3(u.x, YOL_Y + 0.03, u.z)))
			continue
		var g := n.global_basis.get_scale()
		var o := n.global_transform * k.get_center()
		X.append(Transform3D(y * Basis.from_scale(Vector3(k.size.x * g.x * 1.42, 1, k.size.z * g.z * 1.42)), Vector3(o.x, YOL_Y + 0.03, o.z)))
	for q: Vector3 in [Vector3(2.35, 0.74, 62.4), Vector3(3.40, 0.22, 62.50), Vector3(3.37, 0.22, 61.90), Vector3(4.98, 0.22, 62.50), Vector3(4.93, 0.22, 61.90)]:      # tıkaç sepeti, sehpanın ayakları
		X.append(Transform3D(Basis.from_scale(Vector3(q.y, 1, q.y)), Vector3(q.x, YOL_Y + 0.055, q.z)))
	if not X.is_empty():
		_coklu(kok, pm, X, [], [], false)


## Korkuluğun iç dibi: mazgal taşının altında 4 cm'lik boşluktan konsolun tuğlası pembe hat olarak görünüyordu. Derzin toprağından dar bir dolgu
## kapatır: taşın altından derze iner. Eski 15–30 cm'lik taneli toprak bandı kalktı; yakında bulanık, uzakta kenarı basamaklı okunuyordu.
static func _dip_dolgu(kok: Node3D, mal: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	for q: Vector2 in [Vector2(-13.9, -0.84), Vector2(0.34, 13.9)]:
		var n := int((q.y - q.x) / 0.045)
		for i in n + 1:
			var x := lerpf(q.x, q.y, float(i) / n)
			var w := 0.050 + 0.030 * _gur(x * 2.3, 1.7) + 0.018 * _gur(x * 11.0, 5.1)
			var h := 0.006 * _gur(x * 7.0, 9.3)
			var uc := smoothstep(0.0, 0.16, minf(x - q.x, q.y - x))      # ucu basamak gibi kesilmez, derze iner
			for j in 5:
				var p := Vector3(x, YOL_Y - 0.006 + [0.072, 0.062 + h, 0.046 + h, 0.024, 0.0][j] * uc, SUR_Z - 2.0 + [0.0, 0.022, 0.030 + w * 0.35, 0.034 + w * 0.8, 0.040 + w * 1.25][j])
				st.set_uv(Vector2(p.x, p.z + (YOL_Y - p.y)) * 1.5)
				st.add_vertex(p)
			if i > 0:
				for j in 4:
					var a := k + j
					for t: int in [a - 5, a, a + 1, a - 5, a + 1, a - 4]:
						st.add_index(t)
			k += 5
	st.generate_normals()
	st.generate_tangents()
	var mi := _parca(kok, st.commit(), Transform3D.IDENTITY, mal)
	mi.name = "DipDolgu"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Okçuların yayı bu ışıkta kor gibi parlıyordu (doygun turuncu doku): biçimi aynı, rengi boynuz ve ceviz tonuna kısılır. Kopya malzeme: öbür bölümler değişmez.
## Silah modeli yavaş makinede 0,4 sn'den geç takılıyordu: yay kimi açılışta parlak kırmızı-altın kalıyordu. Hepsi boyanana dek yeniden bakılır.
static func _yay_bekle(b: Node3D, kalan: int) -> void:
	b.get_tree().create_timer(0.25).timeout.connect(func() -> void:
		if not is_instance_valid(b) or not b.is_inside_tree():
			return
		var eksik := false
		for n: Node in b.find_children("Bow", "Node3D", true, false):
			_yay_ton(n)
			eksik = eksik or not n.has_node("GDeriSilah")
		if eksik and kalan > 0:
			_yay_bekle(b, kalan - 1))


static func _yay_ton(n: Node) -> void:
	var g := n.get_node_or_null("GDeriSilah")
	if g == null:
		return
	var ki := g.get_node_or_null("Kiris")
	if ki and ki.has_meta("uclar") and not g.has_meta("kaydi"):      # avuç kabzanın yanında bitiyordu: yay kirişten yana, avucun içine girer
		g.set_meta("kaydi", true)
		var u: Array = ki.get_meta("uclar")
		var y: Vector3 = (g as Node3D).transform * ((u[0] + u[1]) * 0.5)
		var ek := ((g as Node3D).transform * (u[0] as Vector3) - (g as Node3D).transform * (u[1] as Vector3)).normalized()
		(g as Node3D).position += (y - ek * y.dot(ek)).normalized() * 0.034
	for m: MeshInstance3D in g.find_children("tripo_node*", "MeshInstance3D", true, false):
		var a := m.get_active_material(0) as StandardMaterial3D
		if a == null or a.has_meta("halic_ton"):
			continue
		if not _mal.has("yay"):
			var k: StandardMaterial3D = a.duplicate()
			k.set_meta("halic_ton", true)
			k.albedo_color = Color(0.30, 0.36, 0.46) * a.albedo_color      # koyu vişne boya, eskimiş yaldız: parlakken gözü toptan çalıyor, mavisi açılınca mor okunuyordu
			k.albedo_color.a = a.albedo_color.a
			k.emission_energy_multiplier *= 0.15
			k.metallic = 0.0
			k.roughness = 0.62
			_mal["yay"] = k
		m.set_surface_override_material(0, _mal["yay"])


## Üç okçu tek modelden: aynı turuncu kahve kaftanla kopya gibi duruyorlardı. Aynı ağ, aynı yüz; kaftan ve külah dokudan boyalı
## (toprak, koyu yeşil, soluk mavi; docs/_ajan/blender/halic/kaftan.py). Kopya malzeme: öbür bölümler değişmez.
static func _kaftan(b: Node3D) -> void:
	var L: Array = b.get_children().filter(func(n: Node) -> bool: return n.get_meta("gderi_tip", "") == "biz_okcu")
	L.sort_custom(func(x: Node3D, y: Node3D) -> bool: return x.position.x > y.position.x)
	for i in L.size():
		var ad: String = ["toprak", "yesil", "mavi"][i % 3]
		var t: Texture2D = load(R + "ordu/okcu_%s.webp" % ad)
		for m: MeshInstance3D in (L[i] as Node).find_children("*", "MeshInstance3D", true, false):
			for k in (m.mesh.get_surface_count() if m.mesh != null else 0):
				var h := m.get_active_material(k)
				if h is ShaderMaterial and (h as ShaderMaterial).shader != null:
					# Yüzlü ağın malzemesi zaten kişiye özel kopyadır ve yüz kodu onu elinde tutar: yerinde değişir
					for u: Dictionary in (h as ShaderMaterial).shader.get_shader_uniform_list():
						if _okcu_mu(h.get_shader_parameter(u["name"])):
							h.set_shader_parameter(u["name"], t)
					continue
				var a := h as BaseMaterial3D
				if a == null or a.has_meta("halic_ton") or not _okcu_mu(a.albedo_texture):
					continue
				var ck := "okcu_%s_%d" % [ad, a.get_instance_id()]
				if not _mal.has(ck):
					var y: BaseMaterial3D = a.duplicate()
					y.set_meta("halic_ton", true)
					y.albedo_texture = t
					if y.emission_enabled and _okcu_mu(y.emission_texture):
						y.emission_texture = t
					_mal[ck] = y
				m.set_surface_override_material(k, _mal[ck])


static func _okcu_mu(v: Variant) -> bool:
	return v is Texture2D and "biz_okcu" in (v as Texture2D).resource_path


static func _kol(kok: Node3D, a: Vector3, c: Vector3) -> void:
	var m: MeshInstance3D = TASKIT.daya(kok, "Manivela", a, c, 40.0)
	m.scale = Vector3(0.95, a.distance_to(c) / 1.87, 0.95)


## İç içe geçen (44–46 m'dekilerin arası 1,6 m'ydi) ve kürekleri birbirine giren kayıklar: eski yer (x, z) → yeni yer. İçindekiler de birlikte gider.
const KAYIK_YER := [[Vector2(-17.58, 9.15), Vector2(-12.5, 14.0)], [Vector2(-17.46, 4.05), Vector2(-15.5, 3.4)], [Vector2(-28.62, 11.47), Vector2(-33.0, 16.5)], [Vector2(44.40, 10.19), Vector2(36.0, 16.0)]]


static func _kayik_kay(o: Vector3, yakin: float) -> Vector3:
	for q: Array in KAYIK_YER:
		if Vector2(o.x, o.z).distance_to(q[0]) < yakin:
			return Vector3(q[1].x - q[0].x, 0, q[1].y - q[0].y)
	return Vector3.ZERO


## Eski kadırga ve kayık kutularının yerine (aynı düğümün altına) yenileri; kürekçi yerinde kalır.
static func _gemiler(s: Is, eski: Array) -> void:
	var gl := [[], []]
	var kl := [[], [], []]
	var don := Basis(Vector3.UP, -PI * 0.5)      # yeni gemilerin pruvası +x, eskilerin +z
	for n: Node in eski:
		if not n is Node3D or n is GeometryInstance3D or n is SiegeField:
			continue
		var p := (n as Node3D).position
		if absf(p.y + 0.4) < 0.01 and p.z > 8.0 and p.z < 18.0:
			gl[gl[0].size() % 2 if gl[0].size() != gl[1].size() else 0].append((n as Node3D).transform * Transform3D(don, Vector3(0, 0.4, 0)))
		elif absf(p.y + 0.2) < 0.01 and p.z > 2.0 and p.z < 14.0:
			kl[(kl[0].size() + kl[1].size() + kl[2].size()) % 3].append((n as Node3D).transform * Transform3D(don, Vector3(0, 0.2, 0)))
	for L: Array in kl:
		for i in L.size():
			L[i].origin += _kayik_kay(L[i].origin, 0.3)
	kl[1].append(Transform3D(Basis(Vector3.UP, 1.95), Vector3(8.6, 0, 21.0)))      # köprüye malzeme çeken kayık: sağ yarıdaki su bomboştu
	var C: Array = [[Vector3(0, 0, 15.5), 0.0, 2.1, 19.5, 0.8, 0.35]]
	for i in 2:
		_coklu(s.kok, P.gemi("kadirga#%d" % i, 1), gl[i], [], _evre(gl[i]))
		_coklu(s.kok, _su_halka(P.gemi("kadirga#%d" % i, 1), Transform3D.IDENTITY, 1.6), gl[i], [], [], false)
	for i in 3:
		_coklu(s.kok, P.gemi("kayik#%d" % i, 1), kl[i], [], _evre(kl[i]))
		_coklu(s.kok, _su_halka(P.gemi("kayik#%d" % i, 1)), kl[i], [], [], false)
		for x: Transform3D in kl[i]:
			C.append([x.origin, atan2(x.basis.x.x, x.basis.x.z), 0.8, 3.0, 0.55, 0.2])
	var enine: Vector3 = P.gemi("kayik#0", 1).get_aabb().size
	var K: Array = []
	for x: Transform3D in kl[0] + kl[1] + kl[2]:
		var boy: Vector3 = x.basis.x if enine.x > enine.z else x.basis.z
		K.append([Vector3(x.origin.x, 0, x.origin.z), Vector3(boy.x, 0, boy.z).normalized(), 2.45, 0.60, Vector3(0, 0, 1), 1.3])      # surdan bakana doğru uzar
	_parca(s.kok, _su_koyu(K), Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	C.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[0].x) < absf(b[0].x))
	# Kayıkta kürekçi yoktu, tek adam ortada dikiliyordu: iki oturağa iki kürekçi (aynı kalabalık modeli, oyunun kürek duruşu)
	var kur := [[], []]
	for x: Transform3D in kl[0] + kl[1] + kl[2]:
		var o := x.origin
		var e := x.basis.x if enine.x > enine.z else x.basis.z      # kayığın boyu
		var y := Basis(Vector3.UP, atan2(e.x, e.z))
		for j in 2:
			kur[j].append(Transform3D(y * Basis(Vector3.UP, PI), o + y * Vector3(0, 0.02, [-1.15, 0.95][j])))
	for j in 2:
		var km := Crowd.ottoman([Color("8a6a4a"), Color("6a4a3a")][j], "turban", "", "row", ["osmanli_isci", "osm_sarikli_er"][j])
		# uzak kademede doku koordinatı bozuluyor, kürekçi baştan ayağa tek bej heykelcik okunuyordu: renk köşelerde (uzak_kisi.gd). Altı giysi: iki model, üçer renk
		for g in 3:
			_coklu(s.kok, KISI.ag(km, KUREKCI[j * 3 + g]), kur[j].filter(func(x: Transform3D) -> bool: return (kur[j].find(x) * (j + 1) + j) % 3 == g), [], [], true, KISI.malzeme())
		_coklu(s.kok, _kurek(j), kur[j], [], [], false)
	print("HALIC3D kadirga=", gl[0].size() + gl[1].size(), " kayik=", C.size() - 1)
	if s.su:
		GOK.cisimler(s.su, PackedVector4Array(), [])      # teknelerin ters görüntüsü derinlikten yoklanır (listeli yol gövdeden kopuk kalas çiziyordu)


const KUREKCI := [Color(0.70, 0.62, 0.48), Color(0.27, 0.33, 0.43), Color(0.36, 0.38, 0.25), Color(0.45, 0.21, 0.16), Color(0.55, 0.42, 0.23), Color(0.33, 0.25, 0.19)]      # keten, çivit, zeytin · kök boya, aşı, kahve
const KAYIK_ERI := [Color(0, 0, 0, 0), Color(0.25, 0.34, 0.24), Color(0.54, 0.40, 0.21), Color(0.24, 0.30, 0.43), Color(0.37, 0.26, 0.19)]


## Kayıkta ayakta duran on yeniçeri: kaftanı kırmızı ya da kahve olan hep aynı kırmızı modele düşüyor, kopya okunuyordu. Aynı model, aynı duruş; kaftanın rengi
## kayıktan kayığa değişir (yakın kayıklar art arda), yönleri de bir parça.
static func _kayik_eri(b: Node3D) -> void:
	var L: Array = []
	for n: MultiMeshInstance3D in b.find_children("*", "MultiMeshInstance3D", true, false):
		var sp: Dictionary = n.get_meta("crowd_spec", {})
		if sp.get("side", "") == "O" and sp.get("hat", "") == "bork" and n.multimesh and n.multimesh.instance_count == 1:
			var o := (n.global_transform * n.multimesh.get_instance_transform(0)).origin
			if absf(o.y + 0.1) < 0.06 and o.z > 2.0 and o.z < 14.0:
				var kay := Vector3.ZERO
				var en := 2.0      # iki kayık yan yanaydı: adam en yakınındakiyle gider
				for q: Array in KAYIK_YER:
					var u := Vector2(o.x, o.z).distance_to(q[0])
					if u < en:
						en = u
						kay = _kayik_kay(Vector3(q[0].x, 0, q[0].y), 0.1)
				n.global_position += kay
				L.append([o.x + o.z * 0.1, n])
	L.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for i in L.size():
		var n: MultiMeshInstance3D = L[i][1]
		var sp: Dictionary = n.get_meta("crowd_spec")
		n.multimesh.mesh = KISI.ag(Crowd.ottoman(sp["coat"], "bork", str(sp["arm"]), str(sp.get("pose", ""))), KAYIK_ERI[(i * 2) % KAYIK_ERI.size()], 1.47)
		n.multimesh.set_instance_transform(0, n.multimesh.get_instance_transform(0) * Transform3D(Basis(Vector3.UP, 0.9 * sin(i * 2.4)).scaled(Vector3.ONE * 0.87), Vector3.ZERO))      # kayığa göre iriydi


## Kürekçinin iki küreği (elleri boştu): sap küpeştenin üstünden geçer, pala suya girer. Kök kürekçinin ayağı, yüzü +z.
## Sap iki modelin yumruğundan geçer (elin yeri pişmiş kalabalık ağından ölçüldü); içe 14 cm taşar.
static func _kurek(kim: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-1.0, 1.0]:
		var el: Vector3 = [Vector3(0.412, 0.785, 0.785), Vector3(0.380, 0.950, 0.435)][kim] * Vector3(sx, 1, 1)
		var dis := Vector3(sx * 2.15, -0.12, el.z + 0.10)
		var ic := el - (dis - el).normalized() * 0.14
		var y := (dis - ic).normalized()
		var x := y.cross(Vector3(0, 0, 1)).normalized()
		var bz := Basis(x, y, x.cross(y))
		var sap := CylinderMesh.new()
		sap.top_radius = 0.019
		sap.bottom_radius = 0.026
		sap.height = ic.distance_to(dis)
		sap.radial_segments = 7
		sap.rings = 1
		st.append_from(sap, 0, Transform3D(bz, (ic + dis) * 0.5))
		var pala := SphereMesh.new()
		pala.radius = 0.5
		pala.height = 1.0
		pala.radial_segments = 10
		pala.rings = 7
		st.append_from(pala, 0, Transform3D(bz * Basis.from_scale(Vector3(0.022, 0.62, 0.15)), dis - y * 0.16))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("7d6446")
	m.roughness = 0.9
	st.set_material(m)
	return st.commit()


# ================================================================ köprü

const KOPRU_SIRA := [0, 1, 2, 0, 2, 1, 0, 1, 2, 1, 0, 2, 1]
const MUYLU := Vector3(0, 0.47, 0.10)


static func _dalga(i: int) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0.012 * sin(i * 1.9 + 0.4), 0, 0.014 * sin(i * 2.7))), Vector3(0, 0.045 * sin(i * 1.3 + 0.7), 0))


static func _parca(kok: Node3D, m: Mesh, x: Transform3D, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.transform = x
	if mat:
		mi.material_override = mat
	mi.set_meta("no_walk", true)
	kok.add_child(mi)
	return mi


## Köprünün ağarmış tahtası: üç ton, bölümden bölüme değişir (top ve adamlar kahverengi zeminde kayboluyordu)
static func _tahta(i: int) -> ShaderMaterial:
	var j := posmod(i * 7 + 2, 3)
	var ad := "tahta%d" % j
	if not _mal.has(ad):
		var m: ShaderMaterial = P.malzeme("esya").duplicate()
		m.set_shader_parameter("boya", [Color(1.95, 1.80, 1.56, 0.72), Color(1.68, 1.58, 1.42, 0.66), Color(1.85, 1.62, 1.32, 0.60)][j])
		m.set_shader_parameter("su_y", 0.0)
		_mal[ad] = m
	return _mal[ad]


## Ağın su çizgisindeki (y) kesitinin çevresine serilen köpük şeridi: her ayrı gövde (fıçı, tekne) için bir halka.
## UV: x halka boyunca m, y gövdeden uzaklık m
static func _su_halka(m: Mesh, x := Transform3D.IDENTITY, genis := 0.9, dar := 1.0) -> ArrayMesh:
	var N: Array = []      # kesit noktaları, birbirine değen öbekler
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si)
		var v: PackedVector3Array = x * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for t in range(0, ix.size() - 2, 3):
			var o := PackedVector2Array()
			for j in 3:
				var p := v[ix[t + j]]
				var q := v[ix[t + (j + 1) % 3]]
				if (p.y < 0.02) != (q.y < 0.02):
					var r := p.lerp(q, (0.02 - p.y) / (q.y - p.y))
					o.append(Vector2(r.x, r.z))
			if o.size() == 2:
				var ev := []
				for i in N.size():
					for n: Vector2 in N[i]:
						if n.distance_squared_to(o[0]) < 0.0225 or n.distance_squared_to(o[1]) < 0.0225:
							ev.append(i)
							break
				if ev.is_empty():
					N.append(o)
				else:
					for i in range(ev.size() - 1, 0, -1):
						N[ev[0]].append_array(N[ev[i]])
						N.remove_at(ev[i])
					N[ev[0]].append_array(o)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	var U := [-0.05, 0.06, 0.24, 0.55, genis]
	for g: PackedVector2Array in N:
		var h := Geometry2D.convex_hull(g)
		if h.size() < 4:
			continue
		var c := Vector2.ZERO
		for p in h:
			c += p / h.size()
		var L := PackedVector2Array()
		for i in h.size() - 1:
			var n := maxi(1, ceili(h[i].distance_to(h[i + 1]) / 0.22))
			for j in n:
				L.append(h[i].lerp(h[i + 1], float(j) / n))
		if L.size() < 6 or h[0].distance_to(h[h.size() / 2]) < 0.25:
			continue
		var boy := 0.0
		for i in L.size() + 1:
			var p := L[i % L.size()]
			var e := (L[(i + 1) % L.size()] - L[(i - 1 + L.size()) % L.size()]).normalized()
			var d := Vector2(e.y, -e.x)
			if d.dot(p - c) < 0.0:
				d = -d
			for u: float in U:
				st.set_uv(Vector2(boy, u))
				st.add_vertex(Vector3(p.x + d.x * u * dar, 0.0, p.y + d.y * u * dar))
			if i > 0:
				for j in U.size() - 1:
					var b := k + j
					for t: int in [b - U.size(), b, b + 1, b - U.size(), b + 1, b - U.size() + 1]:
						st.add_index(t)
			k += U.size()
			boy += p.distance_to(L[(i + 1) % L.size()])
	if k == 0:
		return null
	var r := st.commit()
	if not _mal.has("su_izi"):
		var mt := ShaderMaterial.new()
		mt.shader = load(R + "gok/su_izi.gdshader")
		mt.render_priority = -5      # sudan (-10) sonra
		_mal["su_izi"] = mt
	r.surface_set_material(0, _mal["su_izi"])
	return r


static func _kopru(s: Is) -> void:
	# Bölümler atışta batar (bölüm onları oynatır): yeni ağ eskisinin düğümünün çocuğu
	var n: int = s.b.sections.size()
	for i in n:
		var d: Node3D = s.b.sections[i]
		for c in d.get_children():
			_gizle(c)
		_parca(d, P.esya("KopruBolum#%d" % KOPRU_SIRA[i], 1), _dalga(i), _tahta(i))
		var iz := _su_halka(P.esya("KopruBolum#%d" % KOPRU_SIRA[i], 1), d.transform * _dalga(i), 1.75)
		if iz:
			if not _mal.has("su_izi_kopru"):
				var km: ShaderMaterial = (_mal["su_izi"] as ShaderMaterial).duplicate()
				km.set_shader_parameter("yay", 2.05)
				km.set_shader_parameter("kaldir", 0.17)
				_mal["su_izi_kopru"] = km
			iz.surface_set_material(0, _mal["su_izi_kopru"])
			_parca(d, iz, d.transform.affine_inverse()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_parca(d, _kopru_golge(d.position.z + SEC_YARI * 1.5 > float(s.b.sections.map(func(q: Node3D) -> float: return q.position.z).max())), Transform3D(Basis.IDENTITY, Vector3(0, 0.02 - d.position.y, 0))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == n - 1:      # köprü sürüyor: en öndeki bölüm cetvelle kesilmiş gibi bitiyor, köprü değil iskele okunuyordu. Bir sonraki bölümü bekleyen kirişler boy boy dışarıda, üstlerinde geçici bir kalas
			for q: Array in [[-1.52, 0.95, 0.02], [-0.55, 0.42, -0.03], [0.48, 1.12, 0.015], [1.50, 0.66, -0.02]]:
				_parca(d, P.esya("KopruKalas#0", 1), Transform3D(Basis(Vector3.UP, PI * 0.5 + float(q[2])) * Basis.from_scale(Vector3(0.62, 2.9, 0.78)), Vector3(q[0], 0.51, 1.5 + float(q[1]) - 0.96)), _tahta(3))
			_parca(d, P.esya("KopruKalas#1", 1), Transform3D(Basis(Vector3.UP, 0.09) * Basis.from_scale(Vector3(1.22, 1.0, 1.15)), Vector3(-0.50, 0.628, 2.12)), _tahta(5))
			# dubaların önü sudan kesik kutu gibi başlıyordu: dibinde sık köpük, su altında kalan yüzü yeşile erir
			var dk := _su_halka(P.esya("KopruBolum#%d" % KOPRU_SIRA[i], 1), d.transform * _dalga(i), 0.7, 0.7)
			if dk:
				_parca(d, dk, d.transform.affine_inverse()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_parca(d, _su_koyu([-1.90, -0.64, 0.64, 1.90].map(func(x: float) -> Array: return [Vector3(x, 0, 1.40), Vector3(1, 0, 0), 0.43, 0.10, Vector3(0, 0, 1), 0.95]), 0.45, true), Transform3D(Basis.IDENTITY, Vector3(0, 0.02 - d.position.y, 0))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:      # kıyıya bağlayan iki bölüm (oyunda yok: çarpışması da yok, kıyı yüzer)
		var x := _dalga(20 + i)
		x.origin.z = 0.5 - 3.0 * i
		_parca(s.kok, P.esya("KopruBolum#%d" % KOPRU_SIRA[11 + i], 1), x, _tahta(20 + i))
		_parca(s.kok, _kopru_golge(false, i == 1), Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.5 - 3.0 * i))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # gölge kıyıya varmadan düz bir çizgiyle kesiliyordu
	_parca(s.kok, P.esya("KopruBasi", 1), Transform3D(Basis.IDENTITY, Vector3(0, 0, -4.0)), _tahta(1))
	var g: Node3D = s.b.bridge_gun
	for c in g.get_children():
		_gizle(c)
	# Topun üç adamı aynı duruşta yan yana dikiliyordu: biri çömelmiş halatı yoklar, biri kuyruğu manivelayla kaldırır, reis elleri arkada bakar
	var k := 0
	for c in s.b.get_children():
		if not c is Soldier or (c as Node3D).position.distance_to(g.position) > 4.0 or k > 2:
			continue
		var a := c as Soldier
		a.position = g.position + [Vector3(-1.02, 0, -0.35), Vector3(0.66, 0, -2.00), Vector3(1.52, 0, -1.02)][k]
		a.rotation.y = [1.75, -0.30, -0.75][k]
		if k == 0 and a.rig:      # tokmağı elinin 20 cm uzağında havada duruyordu: aletsiz, topun yanına çömelmiş halatı yoklar
			a.rig.activity = "crouch"
		elif k == 1:
			a.give_tool("handspike")
		elif a.rig:      # üçüncüsü öndeki yığına taş gülle taşır
			a.rig.activity = "carry"
			var gm := _tek_gulle()      # tablası avuçlarının bir karış altında havada duruyordu: iki koluyla göğsüne dayadığı tek yontma taş gülle
			if gm:
				_parca(a, gm, Transform3D(Basis.from_euler(Vector3(0.4, 0.9, 0.2)) * Basis.from_scale(Vector3.ONE * 0.18), Vector3(0, 1.25, 0.36)), TASKIT.malzeme("mevzi_esya")).name = "EldeGulle"
		k += 1
	var t := Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.4))
	_parca(g, P.esya("KopruTop", 0), t)
	_parca(g, P.esya("KopruNamlu", 0), t * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-2.0), 0, 0)), MUYLU))


## Gülle yığınından tek taş: birim yarıçaplı, merkezi kökte
static func _tek_gulle() -> ArrayMesh:
	if _mal.has("tek_gulle"):
		return _mal["tek_gulle"]
	if not TASKIT.var_mi("mevzi_esya"):
		return null
	var a: Array = TASKIT.ag("mevzi_esya", "GulleYigini").surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kume := {}
	for i in 3:
		kume[Vector3i((v[ix[i]] * 2000.0).round())] = true
	var buyudu := true
	while buyudu:
		buyudu = false
		for t in range(0, ix.size(), 3):
			var k := [0, 1, 2].map(func(j: int) -> Vector3i: return Vector3i((v[ix[t + j]] * 2000.0).round()))
			var n := int(kume.has(k[0])) + int(kume.has(k[1])) + int(kume.has(k[2]))
			if n > 0 and n < 3:
				buyudu = true
				for q: Vector3i in k:
					kume[q] = true
	var c := AABB()
	var ilk := true
	var yi := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if not kume.has(Vector3i((v[ix[t]] * 2000.0).round())):
			continue
		for j in 3:
			yi.append(ix[t + j])
			c = AABB(v[ix[t + j]], Vector3.ZERO) if ilk else c.expand(v[ix[t + j]])
			ilk = false
	var m := c.get_center()
	var r := maxf(c.size.x, maxf(c.size.y, c.size.z)) * 0.5
	for i in v.size():
		v[i] = (v[i] - m) / r
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = yi
	var g := ArrayMesh.new()
	g.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	g.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	_mal["tek_gulle"] = g
	return g


## Batan bölümlerden kalanlar suda: su almış bir kayık, yarı batık bir fıçı, iki kalas (önü bomboş, dümdüz suydu). Akıntı onları köprünün iki yanına yığmış.
## Ters dönmüş sandalın karinası: omurga üstte, yanda bindirme tahtalar (her tahta altındakinin üstüne biner), omurga yanı ziftli, küpeşte kuşağı aşı boyalı;
## bir yanında gülle yarası: üç tahta kopuk, ardında karanlık ve iki eğri. (Taşıt ağının altı tek düz levhaydı: suda sörf tahtası okunuyordu.) Ahşabın resmi köprü kalasınınki.
static func _ters_kayik() -> ArrayMesh:
	if _mal.has("ters_kayik"):
		return _mal["ters_kayik"]
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const BOY := 2.65
	const TAHTA := 7
	const DILIM := 18
	# t boyca −1…1, h omurgadan küpeşteye 0…1, dis yüzden dışarı (m)
	var yer := func(t: float, h: float, dis: float) -> Vector3:
		var en := 0.80 * pow(maxf(1.0 - pow(absf(t), 2.3), 0.0), 0.72)
		var der := 0.70 - 0.10 * absf(t)
		var a := h * PI * 0.5
		var x := en * pow(sin(a), 0.86)
		var n := Vector2(sin(a) * 0.9 + 0.1, cos(a)).normalized()
		return Vector3(x + n.x * dis, -der * (1.0 - cos(a)) * 0.98 - 0.42 * pow(absf(t), 3.4) * (1.0 - h * 0.55) + n.y * dis, t * BOY)
	var dort := func(a: Vector3, b: Vector3, c: Vector3, e: Vector3, uv: Rect2, ton: Variant, gok: float, nn := [], kay := Vector3.ZERO) -> void:      # a-b boyca, e-c öbür kenar; dışarıdan. ton: tek renk ya da köşe başına
		var n := (c - a).cross(b - a).normalized()
		if n.dot(Vector3((a.x + c.x) * 0.5, 0.35, 0)) < 0.0:
			n = -n
		var K := [[a, uv.position], [b, Vector2(uv.end.x, uv.position.y)], [c, uv.end], [e, Vector2(uv.position.x, uv.end.y)]]
		var ters := (c - a).cross(b - a).dot(n) < 0.0      # ön yüz saat yönünde
		for i: int in ([0, 2, 1, 0, 3, 2] if ters else [0, 1, 2, 0, 2, 3]):
			st.set_normal(nn[i] if nn.size() == 4 else n)
			st.set_color(ton[i] if ton is Array else ton)
			st.set_uv(K[i][1])
			st.set_uv2(Vector2(gok, 0.35))
			st.add_vertex((K[i][0] as Vector3) + kay)
	var dik := func(t: float, h: float) -> Vector3:      # yüzün yumuşak yönü
		var a: Vector3 = yer.call(clampf(t + 0.02, -0.999, 0.999), h, 0.0) - yer.call(clampf(t - 0.02, -0.999, 0.999), h, 0.0)
		var c: Vector3 = yer.call(t, minf(h + 0.04, 1.0), 0.0) - yer.call(t, maxf(h - 0.04, 0.0), 0.0)
		var n := a.cross(c).normalized()
		return n if n.dot(Vector3(0.6, 0.5, 0)) > 0.0 else -n
	var ZIFT := Color(0.130, 0.113, 0.096)
	var AHSAP := Color(0.190, 0.168, 0.142)
	var ASI := Color(0.130, 0.124, 0.082)      # suya değen sıra: yosun tutmuş (aşı kırmızısı alçaktan pembe okunuyordu)
	for sx: float in [1.0, -1.0]:
		var ay := func(p: Vector3) -> Vector3: return Vector3(p.x * sx, p.y, p.z)
		for k in TAHTA:
			var h0 := float(k) / TAHTA
			var h1 := float(k + 1) / TAHTA
			var ton: Color = ZIFT if k < 2 else (ASI if k == TAHTA - 1 else AHSAP)
			ton = (ton * r.randf_range(0.84, 1.14) * (1.0 if sx < 0.0 else [0.92, 0.78, 1.02, 0.84, 0.96, 0.80, 0.90][k]))      # öbür yanı alçaktan, güneşe karşı görülür: açık renkken kütük okunuyordu
			ton.a = 1.0
			var v0 := 0.066 + 0.004 * (k % 3)
			var ic: float = 0.030 if sx < 0.0 else 0.004      # bindirmenin eti hangi kenarda: alçaktan bakılan yanda aşağıya bakar, koyu çizgi verir
			var dis := 0.019 if sx > 0.0 else 0.004
			var et := 0.031 if sx < 0.0 else 0.020      # bindirme etinin genişliği
			var ek1 := r.randi_range(3, 7)      # her sıra üç boy tahtadan: ekleri şaşırtmalı, tonları ayrı (karın tek parça kabuk okunuyordu)
			var ek2 := r.randi_range(10, 15)
			var par := [r.randf_range(0.70, 1.0), r.randf_range(0.95, 1.30), r.randf_range(0.70, 1.15)]
			par = [par[1], par[0], par[2]] if k % 2 else par
			var ilk := INF      # yaranın bu tahtadaki iki kenarı
			var son := -INF
			for i in DILIM:
				var t0 := -1.0 + 2.0 * i / DILIM
				var t1 := -1.0 + 2.0 * (i + 1) / DILIM
				if sx < 0.0 and k in [1, 2, 3]:      # gülle yarası: tahtaların kırık uçları kademeli
					var y0: float = [0.16, 0.05, 0.12][k - 1]
					var y1: float = [0.33, 0.52, 0.42][k - 1]
					if t0 >= y0 - 0.02 and t1 <= y1 + 0.09:
						ilk = minf(ilk, t0)
						son = maxf(son, t1)
						continue
				if [k, i] in ([[3, 4], [3, 5], [3, 6], [4, 5]] if sx > 0.0 else [[3, 3], [3, 4], [3, 5]]):      # kopup gitmiş bir boy tahta: ardında karanlık iç
					if sx > 0.0:      # cetvelle kesilmiş yarık okunuyordu: uçları kıymık kıymık, altındaki tahta da kırık
						ilk = minf(ilk, t0)
						son = maxf(son, t1)
					var ka := Color(0.030, 0.026, 0.023)
					dort.call(ay.call(yer.call(t0, h0, -0.03)), ay.call(yer.call(t1, h0, -0.03)), ay.call(yer.call(t1, h1, -0.03)), ay.call(yer.call(t0, h1, -0.03)), Rect2(0.10, 0.07, 0.02, 0.02), ka, 0.2)
					if i == 4 or (i == 5 and sx > 0.0):      # açıkta kalan eğri
						dort.call(ay.call(yer.call(t0 + 0.02, h0, -0.012)), ay.call(yer.call(t0 + 0.05, h0, -0.012)), ay.call(yer.call(t0 + 0.05, h1, -0.012)), ay.call(yer.call(t0 + 0.02, h1, -0.012)), Rect2(0.2, v0, 0.02, 0.02), Color(0.30, 0.235, 0.165), 0.7)
					continue
				var pr: float = par[0 if i < ek1 else (1 if i < ek2 else 2)]
				if i == ek1 or i == ek2:      # iki tahtanın başa baş eki: dar kara çizgi, iki yanında çivi başları
					var kc := Color(0.035, 0.029, 0.025)
					dort.call(ay.call(yer.call(t0 - 0.0055, h0 + 0.004, 0.0215)), ay.call(yer.call(t0 + 0.0055, h0 + 0.004, 0.0215)), ay.call(yer.call(t0 + 0.0055, h1, 0.0215)), ay.call(yer.call(t0 - 0.0055, h1, 0.0215)), Rect2(0.10, 0.07, 0.02, 0.02), kc, 0.4)
					for u: float in [-0.030, 0.022]:
						for w: float in [0.25, 0.68]:
							var hc := lerpf(h0, h1, w)
							dort.call(ay.call(yer.call(t0 + u, hc, 0.0215)), ay.call(yer.call(t0 + u + 0.008, hc, 0.0215)), ay.call(yer.call(t0 + u + 0.008, hc + 0.020, 0.0215)), ay.call(yer.call(t0 + u, hc + 0.020, 0.0215)), Rect2(0.10, 0.07, 0.02, 0.02), kc, 0.4)
				var uv := Rect2(0.095 + 0.47 * i / DILIM, v0, 0.47 / DILIM, 0.024)
				var tt := []      # uçlara doğru koyu; üstteki tahtanın altına giren kenar gölgede
				var nn := []
				for q: Array in [[t0, h0, 1.0 if sx < 0.0 else 0.66], [t1, h0, 1.0 if sx < 0.0 else 0.66], [t1, h1, 0.40 if sx < 0.0 else 1.0], [t0, h1, 0.40 if sx < 0.0 else 1.0]]:
					var kir: float = (1.0 - 0.34 * smoothstep(0.45, 1.0, absf(q[0]))) * q[2] * pr
					tt.append(Color(ton.r * kir, ton.g * kir, ton.b * kir, 1.0))
					nn.append((dik.call(q[0], q[1]) as Vector3) * Vector3(sx, 1, 1))
				dort.call(ay.call(yer.call(t0, h0, ic)), ay.call(yer.call(t1, h0, ic)), ay.call(yer.call(t1, h1, dis)), ay.call(yer.call(t0, h1, dis)), uv, tt, 0.85, nn)
				if k > 0:      # sıraların arası: yukarıdan (köprüden, surdan) bakınca da okunan koyu derz
					var gn := 0.040 if sx < 0.0 else 0.015
					var hu := h0 - gn if sx < 0.0 else h0      # bindirmenin altta kalan kenarı: −x yanında üst tahtanın dibi, +x yanında alttakinin başı
					dort.call(ay.call(yer.call(t0, hu, 0.0125 if sx < 0.0 else 0.0095)), ay.call(yer.call(t1, hu, 0.0125 if sx < 0.0 else 0.0095)), ay.call(yer.call(t1, hu + gn, 0.0095)), ay.call(yer.call(t0, hu + gn, 0.0095)), Rect2(0.10, 0.07, 0.02, 0.02), Color(0.030, 0.026, 0.023) if sx < 0.0 else Color(0.062, 0.054, 0.046), 0.4)
				if k > 0:      # bindirmenin eti: koyu kenar çizgisi. Aşağı bakan kenarın yönü de aşağı
					var a0: Vector3 = ay.call(yer.call(t0, h0, 0.002))
					var b0: Vector3 = ay.call(yer.call(t1, h0, 0.002))
					var b1: Vector3 = ay.call(yer.call(t1, h0, et))
					var a1: Vector3 = ay.call(yer.call(t0, h0, et))
					var kr := Color(ton.r * 0.30, ton.g * 0.28, ton.b * 0.28, 1.0)
					if sx < 0.0:
						dort.call(a0, b0, b1, a1, uv, kr, 0.25)
					else:
						dort.call(a0 - Vector3(0, 9, 0), b0 - Vector3(0, 9, 0), b1 - Vector3(0, 9, 0), a1 - Vector3(0, 9, 0), uv, Color(ton.r * 0.55, ton.g * 0.52, ton.b * 0.50, 1.0), 0.45, [], Vector3(0, 9, 0))
			for u: Array in ([[ilk, 1.0], [son, -1.0]] if son > ilk else []):      # kırık uç düz kesilmişti, basamak okunuyordu: boy boy kıymık
				var h := h0
				while h < h1 - 0.004:
					var hb := minf(h + r.randf_range(0.022, 0.050), h1)
					var uz: float = u[0] + float(u[1]) * r.randf_range(0.012, 0.060)
					var hm := lerpf(h, hb, r.randf_range(0.25, 0.75))
					var acik := Color(0.36, 0.27, 0.17)      # taze kırık: içi açık
					dort.call(ay.call(yer.call(u[0], h, 0.018)), ay.call(yer.call(uz, hm - 0.003, 0.018)), ay.call(yer.call(uz, hm + 0.003, 0.018)), ay.call(yer.call(u[0], hb, 0.018)),
							Rect2(0.2, v0, 0.02, 0.02), [ton * 0.9, acik, acik, ton * 0.9], 0.85)
					h = hb
	# yaranın ardı: karanlık iç, iki eğri
	for i in 10:
		var t0 := -0.08 + 0.09 * i
		for k in 5:
			var h0 := 0.01 + 0.17 * k
			dort.call(yer.call(t0, h0, -0.10) * Vector3(-1, 1, 1), yer.call(t0 + 0.09, h0, -0.10) * Vector3(-1, 1, 1), yer.call(t0 + 0.09, h0 + 0.17, -0.10) * Vector3(-1, 1, 1), yer.call(t0, h0 + 0.17, -0.10) * Vector3(-1, 1, 1), Rect2(0.10, 0.07, 0.05, 0.02), Color(0.035, 0.030, 0.028), 0.05)
	for t0: float in [0.20, 0.37]:
		for k in 3:
			var h0 := 0.10 + 0.17 * k
			dort.call(yer.call(t0, h0, -0.030) * Vector3(-1, 1, 1), yer.call(t0 + 0.024, h0, -0.030) * Vector3(-1, 1, 1), yer.call(t0 + 0.024, h0 + 0.17, -0.030) * Vector3(-1, 1, 1), yer.call(t0, h0 + 0.17, -0.030) * Vector3(-1, 1, 1), Rect2(0.10 + 0.05 * k, 0.07, 0.05, 0.02), Color(0.33, 0.26, 0.19), 0.5)
	# omurga: 7 cm enli, 6 cm çıkık kiriş, uçlarda bodoslamaya döner
	for i in DILIM + 2:
		var t0 := -1.02 + 2.04 * i / (DILIM + 2)
		var t1 := -1.02 + 2.04 * (i + 1) / (DILIM + 2)
		var a: Vector3 = yer.call(t0, 0.0, 0.0)
		var b: Vector3 = yer.call(t1, 0.0, 0.0)
		var uv := Rect2(0.095 + 0.47 * i / (DILIM + 2), 0.070, 0.47 / (DILIM + 2), 0.02)
		dort.call(Vector3(-0.036, a.y + 0.062, a.z), Vector3(-0.036, b.y + 0.062, b.z), Vector3(0.036, b.y + 0.062, b.z), Vector3(0.036, a.y + 0.062, a.z), uv, Color(0.215, 0.192, 0.162), 0.95)
		for sx: float in [1.0, -1.0]:
			dort.call(Vector3(sx * 0.036, a.y - 0.01, a.z), Vector3(sx * 0.036, b.y - 0.01, b.z), Vector3(sx * 0.036, b.y + 0.062, b.z), Vector3(sx * 0.036, a.y + 0.062, a.z), uv, Color(0.17, 0.14, 0.115), 0.6)
	_mal["ters_kayik"] = st.commit()
	return _mal["ters_kayik"]


static func _enkaz(s: Is) -> void:
	var isl: ShaderMaterial = P.malzeme("esya").duplicate()      # suda duran tahta ıslaktır: koyu ve soğuk; kuru ve turuncuyken suyun üstüne konmuş okunuyordu
	isl.set_shader_parameter("boya", Color(0.50, 0.42, 0.34, 0.66))
	isl.set_shader_parameter("su_y", 0.0)
	var tek: ShaderMaterial = P.malzeme("esya").duplicate()
	tek.set_shader_parameter("su_y", 0.0)
	tek.set_shader_parameter("ruzgar", 0.0)      # CUSTOM0 yok: tahta bez gibi dalgalanırdı
	var L := PackedVector4Array()
	# açıkta tek başına yüzen iki kalas beş kareden soluk çizgi, hayalet okunuyordu: yok
	for q: Array in [["kayik", 3.3, 41.2, 2.05, 0.03, 0.09, 0.34, 2.0], ["", -9.2, 42.0, 0.37, 0.10, 0.035, 0.0, 0.95]]:
		var yon := Basis(Vector3.UP, q[3]) * Basis(Vector3(0, 0, 1), q[6]) * Basis(Vector3(1, 0, 0), q[4])
		var m: Mesh = null
		var mat: Material = isl
		if q[0] == "kayik":      # gülle yemiş, ters dönmüş: karinası suyun üstünde (yarı batık kayığın içindeki su cetvelle kesilmiş, küpeştesi suda tel gibi okunuyordu)
			m = _ters_kayik()
			mat = tek
		elif q[0] != "":
			m = P.esya(q[0], 1)
		if q[0] == "":      # mevzinin yuvarlak fıçısı, yan yatmış, üçte ikisi suda (köprü dubası yakından sekiz köşeliydi)
			m = TASKIT.ag("mevzi_esya", "FiciKapali") if TASKIT.var_mi("mevzi_esya") else null
			if m == null:
				continue
			var am := (TASKIT.malzeme("mevzi_esya") as ShaderMaterial).duplicate() as ShaderMaterial
			am.set_shader_parameter("ton", Vector3(0.50, 0.50, 0.50))
			ISIK.ekranla(am)
			mat = am
			yon = Basis(Vector3.UP, q[3]) * Basis(Vector3(0, 0, 1), q[4]) * Basis(Vector3(0, 0, 1), PI * 0.5) * Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3(1.15, 1.2, 1.15))
		if m == null:
			continue
		var x := Transform3D(yon, Vector3(q[1], q[5], q[2]))
		x.origin -= x.basis * m.get_aabb().get_center()      # merkezi suyun yüzüne
		_parca(s.kok, m, x, mat).name = "Enkaz"
		L.append(Vector4(q[1], q[2], q[7], 0))
		var iz := _su_halka(m, x, 0.9, 0.45 if String(q[0]).begins_with("KopruKalas") else 1.0)
		if iz:
			_parca(s.kok, iz, Transform3D.IDENTITY).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q: Array in [[[Vector3(3.3, 0, 41.2), Vector3(sin(2.05), 0, cos(2.05)), 2.50, 0.74, Vector3.ZERO, 0.62], 0.45], [[Vector3(-9.2, 0, 42.0), Vector3(cos(0.37), 0, -sin(0.37)), 0.44, 0.27, Vector3.ZERO, 0.26], 0.14]]:
		var al: Array = (q[0] as Array).duplicate()
		al[5] = 0.42 if q[1] > 0.3 else 0.20
		_parca(s.kok, _su_koyu([al], q[1], true), Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_parca(s.kok, _su_koyu([q[0]], q[1]), Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if s.su:
		L.resize(4)
		s.su.set_shader_parameter("enkaz", L)


static func _koyu_mal(alfa: float, sik: float, cek := 1.0, alti := false) -> ShaderMaterial:      # cek: derinlik payı (dalga örtmesin diye bakana çekilir; gövdenin dibinde küçük olmalı, yoksa gövdenin üstüne çizilir)
	var ad := "koyu_su_%d_%d_%d_%d" % [roundi(alfa * 100.0), roundi(sik * 100.0), roundi(cek * 100.0), int(alti)]
	if not _mal.has(ad):
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;\nuniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;\nvarying vec3 w;\nvarying float g_;\nconst float SIK = %.2f;\nconst float CEK = %.2f;\n" % [sik, cek] \
			+ "void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; %s vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); g_ = %s;\n" % [("vec2 bk = INV_VIEW_MATRIX[3].xz - w.xz; float bu = max(length(bk), 0.1); bk /= bu; VERTEX.xz += bk * clamp(%.2f * bu / max(INV_VIEW_MATRIX[3].y - w.y, 0.5) - 0.6, 0.0, 7.0) * smoothstep(-0.1, 0.7, dot(COLOR.gb * 2.0 - 1.0, bk)) * (1.0 - COLOR.r); w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;" % (0.55 if cek > 0.3 else 0.32)) if cek < 1.0 and not alti else "", ("mix(0.06, 1.0, smoothstep(-0.30, 0.60, dot(COLOR.gb * 2.0 - 1.0, normalize(INV_VIEW_MATRIX[3].xz - w.xz + 1e-4))))" if cek < 1.0 and not alti else "1.0")] \
			+ "	float u = max(length(v.xyz), 1.0), dik = max(abs(dot(v.xyz / u, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)), 0.05); v.xyz *= 1.0 - min(max(0.22, 0.16 / dik), u * 0.2) * CEK / u; POSITION = PROJECTION_MATRIX * v; }\n" \
			+ "void fragment() { float n = texture(gurultu, w.xz * vec2(0.10, 0.31) * SIK + vec2(0.0, TIME * 0.012)).r * 0.6 + texture(gurultu, w.xz * vec2(0.27, 0.83) * SIK - vec2(0.0, TIME * 0.02)).r * 0.4;\n" \
			+ "	float k = COLOR.r; float a = smoothstep(0.18, 0.62, k + (n - 0.5) * 1.5 * (1.0 - k * 0.6));\n	ALBEDO = %s; ALPHA = a * g_ * %.2f; }" % ["vec3(0.060, 0.150, 0.135)" if alti else "vec3(0.028, 0.062, 0.082)", alfa]
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
		m.render_priority = -8      # sudan (-10) sonra, köpükten (-5) önce
		_mal[ad] = m
	return _mal[ad]


## Yüzen gövdenin dibindeki koyu, dalgayla kırılan yansıma: ekrandan okunan yansıma birkaç piksellik çizgilere kırılıyor, kısılınca da kayık suyun üstüne konmuş
## okunuyordu. L: [yer, boy ekseni (birim, xz), yarı boy, yarı en, yansımanın uzadığı yön (xz), uzunluğu]. Hepsi tek ağ.
static func _su_koyu(L: Array, cek := 1.0, alti := false) -> ArrayMesh:      # alti: gövdenin su altında kalan yanı, suyun yeşiliyle erir
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 28
	var no := 0
	for q: Array in L:
		var e: Vector3 = q[1]
		var y := Vector3(-e.z, 0, e.x)
		var on: Vector3 = q[4]
		for i in N:
			var a := TAU * i / N
			var n := (e * cos(a) * float(q[3]) + y * sin(a) * float(q[2])).normalized()      # elipsin dışa yönü
			var mrc := absf(sin(a)) if float(q[2]) > 1.0 else 1.0      # teknenin su kesiti mercek biçimli: uçları sivri
			var p: Vector3 = (q[0] as Vector3) + e * cos(a) * float(q[2]) + y * sin(a) * mrc * float(q[3])
			var w := smoothstep(-0.25, 0.75, n.dot(on)) if on != Vector3.ZERO else lerpf(0.35, 1.0, mrc)
			for k: Array in [[-0.45, 0.0, 1.0], [0.0, 0.0, 1.0], [0.08, 0.38, 0.86], [0.18, 0.72, 0.46], [0.32, 1.0, 0.0]]:
				st.set_color(Color(k[2], n.x * 0.5 + 0.5, n.z * 0.5 + 0.5))      # yeşil, mavi: dışa yön (yansıma bakana uzar)
				var v: Vector3 = p + n * float(k[0]) * minf(1.0, float(q[3])) + (on if on != Vector3.ZERO else n) * float(k[1]) * w * float(q[5])
				st.add_vertex(Vector3(v.x, 0.0, v.z))
			for j in 4:
				var b := no + i * 5 + j
				var c := no + ((i + 1) % N) * 5 + j
				for t: int in [b, c, c + 1, b, c + 1, b + 1]:
					st.add_index(t)
		no += N * 5
	st.set_material(_koyu_mal(0.55 if alti else (0.62 if cek == 1.0 else 0.80), 2.6, cek, alti))
	return st.commit()


## Köprünün suya düşen gölgesi ve kısa yansıması: güneş sağ üstten, gölge sola taşar; dalga kenarını oynatır. Bölümle birlikte batar (onun çocuğu).
static func _kopru_golge(uc: bool, kiyi := false) -> ArrayMesh:
	var ad := "kopru_golge_uc" if uc else ("kopru_golge_kiyi" if kiyi else "kopru_golge_ag")
	if _mal.has(ad):
		return _mal[ad]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var X := [-4.0, -3.3, -2.7, -1.0, 1.0, 2.2, 2.6, 3.1]
	var K := [0.0, 0.50, 0.92, 1.0, 1.0, 0.85, 0.42, 0.0]
	# en öndeki bölümde gölge cetvelle kesilmiş gibi bitiyordu: güneşin ters yönüne (öne) taşıp söner
	var Z: Array = [[-SEC_YARI, 1.0], [-0.4, 1.0], [0.9, 1.0], [1.7, 0.80], [2.6, 0.42], [3.6, 0.0]] if uc else ([[-SEC_YARI * 1.6, 0.0], [-0.3, 0.75], [SEC_YARI, 1.0]] if kiyi else [[-SEC_YARI, 1.0], [SEC_YARI, 1.0]])
	for z: Array in Z:
		for i in X.size():
			st.set_color(Color(float(K[i]) * float(z[1]), 0, 0))
			st.add_vertex(Vector3(X[i], 0.0, z[0]))
	for j in Z.size() - 1:
		for i in X.size() - 1:
			var h := j * X.size() + i
			for t: int in [h, h + 1, h + X.size() + 1, h, h + X.size() + 1, h + X.size()]:
				st.add_index(t)
	st.set_material(_koyu_mal(0.74 if uc else 0.56, 1.0))
	_mal[ad] = st.commit()
	return _mal[ad]


# ================================================================ anıtlar

static func _anit_mal(h: String) -> ShaderMaterial:
	var k := "p12_" + h
	if not _mal.has(k):
		var m := ShaderMaterial.new()
		m.shader = load(R + "anit/" + ("p12_uzak.gdshader" if h in "fg" else "p12.gdshader"))
		m.set_shader_parameter("renk", load(R + "anit/p12_%s_renk.webp" % h))
		m.set_shader_parameter("nrk", load(R + "anit/p12_%s_nrk.webp" % h))
		m.set_shader_parameter("leke", load(R + "anit/p12_leke.webp"))
		if h == "a":      # sarayın kulesinde aynı zikzak sıra üst üste üç kezdi: en alttaki düz tuğla
			m.set_shader_parameter("zikzak_sil", Vector4(-15.0, 82.0, 26.0, 13.0))
			m.set_shader_parameter("sakin", 0.55)
		m.set_shader_parameter("gok", _v(GUN["gok_ust"]))
		m.set_shader_parameter("ufuk", _v(GUN["gok_ufuk"]))
		m.set_shader_parameter("zemin", _v(GUN["yer_sekme"]))
		m.set_shader_parameter("poz", GUN["poz"])
		m.set_shader_parameter("son", 1.0)
		m.set_shader_parameter("golgeli", 1.0)
		m.set_shader_parameter("golge_m", GUN["golge_m"])
		m.set_shader_parameter("gunes_kat", KAT)
		m.set_shader_parameter("oda", 1.0 if h == "d" else 0.0)
		_mal[k] = m
	return _mal[k]


## yer: dünya konumu; yaw: derece (dünya)
static func _anit(s: Is, ad: String, yer: Vector3, yaw := 0.0) -> void:
	var ag := _glb(R + "anit/" + ad + ".glb")
	var xf := s.D * _yy(yaw, yer)
	var sinir := [0.0, 75.0, 330.0, 0.0] if ag.has(ad + "_k0") else [0.0, 0.0, 330.0, 0.0]
	for l in 3:
		var m: Mesh = ag.get("%s_k%d" % [ad, l])
		if m == null:
			continue
		var mi := _parca(s.kok, m, xf)
		mi.name = "Anit_%s_k%d" % [ad, l]
		for i in m.get_surface_count():
			var a := m.surface_get_material(i)
			var h := (a.resource_name if a else "p12_a").right(1)
			mi.set_surface_override_material(i, _anit_mal("d" if h == "e" else h))
		mi.visibility_range_begin = sinir[l]
		mi.visibility_range_end = sinir[l + 1]


static func _anitlar(s: Is) -> void:
	# apsisler dünyanın −z'sine (doğuya) bakar: parçaların kendi ekseni
	for q: Array in [["blakherna", "blachernae_palace"], ["tekfur", "blachernae"], ["khora", "khora"], ["pammakaristos", "pammakaristos"], ["pantokrator", "pantokrator"],
			["havariyun", "apostles"], ["ayasofya", "ayasofya"], ["galata_kulesi", "galata_tower"]]:
		var p: Vector3 = World1453.LANDMARKS[q[1]]
		var l := s.D * p
		p.y = (_sehir_h(l.x, l.z) if l.z > 64.0 else _kiyi_h(l.x, l.z)) - 1.6
		_anit(s, q[0], p)
	_saray_payanda(s)
	_kepenk(s)


## Sarayın sura bakan açık penceresi düz siyah kemerdi: iki kanatlı kepenk (resmi komşu pencerenin kepengi). İkisi de dışa açık (biri aralıkken
## kemerin yarısını örtüyor, pencereye oturmuyor okunuyordu); arada odanın loş duvarı görünür.
static func _kepenk(s: Is) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var R0 := 0.665
	var tepe := func(a: float) -> float: return 14.30 + sqrt(maxf(R0 * R0 - (R0 - a) * (R0 - a), 0.0))
	var no := 0
	for q: Array in [[Vector3(-10.075, 0, 80.915), Vector3(cos(0.40), 0, -sin(0.40)), 0.493, 0.405], [Vector3(-11.425, 0, 80.915), Vector3(-cos(0.34), 0, -sin(0.34)), 0.594, 0.501]]:      # menteşe, kanadın yönü, resimdeki u aralığı
		var h: Vector3 = q[0]
		var d: Vector3 = q[1]
		var n := d.cross(Vector3.UP)
		if n.z > 0.0:
			n = -n
		var N := 9
		var kose := func(a: float, y: float, yon: float) -> Vector3: return h + d * a + Vector3(0, y, 0) + n * (0.022 * yon)
		for yon: float in [1.0, -1.0]:
			for i in N + 1:
				var a := R0 * (1.0 - cos(PI * 0.5 * i / N))      # kemerin dik başladığı yerde sık
				for y: float in [12.44, tepe.call(a)]:
					st.set_normal(n * yon)
					st.set_tangent(Plane(d, 1.0))
					st.set_color(Color(0.94, 0.35, 0.12, 0))
					st.set_uv(Vector2(lerpf(q[2], q[3], a / R0), lerpf(0.618, 0.312, (y - 12.44) / 2.53)))
					st.set_uv2(Vector2(0.31 + a * 0.1, y * 0.05))
					st.add_vertex(kose.call(a, y, yon))
			for i in N:
				var b := no + i * 2
				var sol := [b, b + 1, b + 3, b, b + 3, b + 2]
				if (d.cross(Vector3.UP).dot(n * yon) > 0.0):
					sol.reverse()
				for k: int in sol:
					st.add_index(k)
			no += (N + 1) * 2
		# kalınlık: dış kenar ile kemer sırtı
		var yol: Array = [Vector2(R0, 12.44)]
		for i in range(N, -1, -1):
			var a := R0 * (1.0 - cos(PI * 0.5 * i / N))
			yol.append(Vector2(a, tepe.call(a)))
		yol.append(Vector2(0.0, 12.44))
		for i in yol.size() - 1:
			var p: Vector2 = yol[i]
			var t: Vector2 = yol[i + 1]
			var dn := (d * (t.y - p.y) + Vector3(0, p.x - t.x, 0)).normalized()
			for k: Array in [[p, 1.0], [p, -1.0], [t, -1.0], [t, 1.0]]:
				st.set_normal(dn)
				st.set_tangent(Plane(n, 1.0))
				st.set_color(Color(0.94, 0.35, 0.12, 0))
				st.set_uv(Vector2(lerpf(q[2], q[3], 0.25) + 0.004 * float(k[1]), lerpf(0.60, 0.33, ((k[0] as Vector2).y - 12.44) / 2.53)))
				st.set_uv2(Vector2(0.4, (k[0] as Vector2).y * 0.05))
				st.add_vertex(kose.call((k[0] as Vector2).x, (k[0] as Vector2).y, k[1]))
			for k: int in [0, 1, 2, 0, 2, 3, 2, 1, 0, 3, 2, 0]:      # iki yönlü: yalnız 4 cm'lik kenar
				st.add_index(no + k)
			no += 4
	var mi := _parca(s.kok, st.commit(), Transform3D.IDENTITY, _anit_mal("d"))
	mi.name = "Kepenk"
	mi.visibility_range_end = 110.0


## Blakherna'nın sura bakan cephesinde iki gövde 6 cm farkla yan yana biterdi: taş sıraları tutmayan dikiş yeri. Gerçekte böyle bir ek yeri
## payandayla bağlanır: kesme taş, iki kademe, eğik başlıklar.
static func _saray_payanda(s: Is) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var no := [0]
	var yuz := func(k: Array, n: Vector3, uv: Array, kir: Array) -> void:      # dört köşe: sol alt, sağ alt, sağ üst, sol üst (dışarıdan)
		var t: Vector3 = (k[1] - k[0]).normalized()
		for i in 4:
			st.set_normal(n)
			st.set_tangent(Plane(t, 1.0))
			st.set_color(Color(0.94, 0.35, kir[i], 0))
			st.set_uv(uv[i])
			st.set_uv2(Vector2(0.13, 0.27) + Vector2((k[i] as Vector3).x * 0.05 + (k[i] as Vector3).z * 0.05, (k[i] as Vector3).y * 0.05))
			st.add_vertex(k[i])
		for i: int in [0, 2, 1, 0, 3, 2]:
			st.add_index(no[0] + i)
		no[0] += 4
	var xo := -13.08
	var zd := 81.05
	var y0 := _sehir_h(xo, 80.6) - 0.3
	var tu := 0
	for q: Array in [[y0, y0 + 1.15, 0.50, 80.51], [y0 + 1.15, 9.45, 0.46, 80.56], [9.45, 15.95, 0.30, 80.85]]:      # alt, üst, yarı en, ön yüzün z'si
		var hx: float = q[2]
		var zf: float = q[3]
		var y: float = q[0]
		while y < float(q[1]) - 0.01:
			var y2 := minf(y + 2.1, q[1])
			var v0 := 0.9630
			var v1 := v0 - (y2 - y) / 8.0
			var uo := 0.137 * tu
			tu += 1
			var ka := clampf(1.0 - (y - y0) / 1.6, 0.0, 1.0) * 0.7
			var kb := clampf(1.0 - (y2 - y0) / 1.6, 0.0, 1.0) * 0.7
			for k: Array in [[Vector3(xo + hx, 0, zf), Vector3(xo - hx, 0, zf), Vector3(0, 0, -1)], [Vector3(xo + hx, 0, zd), Vector3(xo + hx, 0, zf), Vector3(1, 0, 0)], [Vector3(xo - hx, 0, zf), Vector3(xo - hx, 0, zd), Vector3(-1, 0, 0)]]:
				var a: Vector3 = k[0]
				var c: Vector3 = k[1]
				var en := a.distance_to(c) / 8.0
				yuz.call([Vector3(a.x, y, a.z), Vector3(c.x, y, c.z), Vector3(c.x, y2, c.z), Vector3(a.x, y2, a.z)], k[2], [Vector2(uo, v0), Vector2(uo + en, v0), Vector2(uo + en, v1), Vector2(uo, v1)], [ka, ka, kb, kb])
			y = y2
		var h := (zd - zf) * 0.95      # eğik başlık: suyu öne akıtır, ucu duvara biner
		var T: float = q[1]
		var n := Vector3(0, zd - zf, -h).normalized()
		yuz.call([Vector3(xo + hx + 0.05, T, zf - 0.05), Vector3(xo - hx - 0.05, T, zf - 0.05), Vector3(xo - hx - 0.05, T + h, zd), Vector3(xo + hx + 0.05, T + h, zd)], n, [Vector2(0.30, 0.785), Vector2(0.42, 0.785), Vector2(0.42, 0.715), Vector2(0.30, 0.715)], [0.9, 0.9, 1.0, 1.0] if T < 6.0 else [0, 0, 0, 0])      # dipteki başlık göğün mavisiyle açık üçgen okunuyordu: yosunlu
		for sx: float in [1.0, -1.0]:      # başlığın yanağı
			var i0: int = no[0]
			for k: Vector3 in [Vector3(xo + sx * hx, T, zf), Vector3(xo + sx * hx, T, zd), Vector3(xo + sx * hx, T + h * 0.95, zd)]:
				st.set_normal(Vector3(sx, 0, 0))
				st.set_tangent(Plane(Vector3(0, 0, -sx), 1.0))
				st.set_color(Color(0.9, 0.3, 0, 0))
				st.set_uv(Vector2(0.55 + (k.z - zf) / 8.0, 0.80 - (k.y - T) / 8.0))
				st.set_uv2(Vector2(0.4, 0.4))
				st.add_vertex(k)
			for i: int in ([0, 1, 2] if sx > 0.0 else [0, 2, 1]):
				st.add_index(i0 + i)
			no[0] += 3
	_parca(s.kok, st.commit(), Transform3D.IDENTITY, _anit_mal("a")).name = "SarayPayanda"


# ================================================================ şehir

static var _sD := Transform3D.IDENTITY          # yerel → dünya


## Şehir zemini: dünyanın görünen yüzeyi. Uzakta (x > 260) surun hemen ardındaki yirmi metrelik basamak yamaca yayılır.
static func _sehir_h(x: float, z: float) -> float:
	var w := _sD * Vector3(x, 0, z)
	var y := World1453.surface_h(w.x, w.z) + 1.6
	var k := smoothstep(260.0, 420.0, x)
	if k > 0.0 and y > 0.0:
		y = lerpf(y, minf(y, 1.6 + maxf(z - 66.0, 0.0) * 0.16), k)
	return y


static func _ev_mal() -> ShaderMaterial:
	if not _mal.has("ev"):
		var m := ShaderMaterial.new()
		m.shader = load(R + "ev/ev.gdshader")
		for k: String in ["katman_renk", "katman_nrk", "uzak_renk", "uzak_nrk"]:
			m.set_shader_parameter(k, load(R + "ev/ev_%s.webp" % k))
		m.set_shader_parameter("palet", load(R + "ev/ev_palet.png"))
		for k: String in ["gok_ust", "gok_ufuk", "yer_sekme"]:
			m.set_shader_parameter(k, _v(GUN[k]))
		m.set_shader_parameter("poz", GUN["poz"])
		m.set_shader_parameter("gunes_kat", KAT)
		_mal["ev"] = m
	return _mal["ev"]


## Eski evin cephe genişliği → yeni ev(ler): [[ad, cephe kayması], …]
const EV_DIZI := {4: [["ev_9_sira"]], 6: [["ev_50_sira"], ["ev_32_dukkan"], ["ev_55_sira"], ["ev_49_firin"], ["ev_31_dukkan"], ["ev_13_sira"], ["ev_56_sira"]],
	8: [["ev_22_dukkan"], ["ev_9_sira", "ev_9_sira"]], 10: [["ev_44_sira", "ev_13_sira"], ["ev_56_sira", "ev_44_sira"], ["ev_13_sira", "ev_56_sira"]]}
const EV_EN := {"ev_9_sira": 4.0, "ev_22_dukkan": 8.0, "ev_44_sira": 5.0, "ev_50_sira": 6.0, "ev_13_sira": 5.1, "ev_32_dukkan": 6.1, "ev_56_sira": 5.0, "ev_55_sira": 5.0, "ev_49_firin": 6.0, "ev_31_dukkan": 6.0}
const EV_DER := {"ev_9_sira": 4.5, "ev_22_dukkan": 5.5, "ev_44_sira": 5.5, "ev_50_sira": 4.0, "ev_13_sira": 5.0, "ev_32_dukkan": 5.0, "ev_56_sira": 4.0, "ev_55_sira": 4.0, "ev_49_firin": 4.0, "ev_31_dukkan": 5.0}
const EV_IKI := ["ev_44_sira", "ev_32_dukkan", "ev_56_sira", "ev_55_sira", "ev_31_dukkan"]
const SIVA := [Color(1.0, 0.97, 0.90), Color(1.0, 0.90, 0.74), Color(0.98, 0.84, 0.70), Color(0.93, 0.93, 0.90), Color(1.0, 0.94, 0.80), Color(0.90, 0.82, 0.70), Color(0.97, 0.80, 0.66), Color(0.86, 0.88, 0.84)]


## Damın eğimi evden eve değişir (ev.gdshader aynı hesabı yapar): saçaktan yukarısı basık, olduğu gibi ya da dik
static func _dam_y(y: float, ox: float) -> float:
	var sac := 5.35 if ox >= 2.0 else 2.75
	return sac + (y - sac) * [0.72, 1.0, 1.34][int(fposmod(fposmod(ox, 2.0) * 5.17, 1.0) * 3.0)] if y > sac else y


static func _sehir(s: Is, kok: Node3D) -> void:
	_sD = s.D.affine_inverse()
	var zm := _zemin_mal("sehir_zemin", 0.0)
	var hf := Callable(load("res://scripts/world/ist/halic3d.gd"), "_sehir_h")
	var renk := func(x: float, z: float, _y: float, dik: float) -> Color:
		var g := Color("5e7040").lerp(Color("8a8050"), clampf(0.5 + 0.6 * _gur(x * 0.7, z * 0.7), 0.0, 1.0) * 0.7)
		var bahce := smoothstep(90.0, 70.0, x) * smoothstep(170.0, 150.0, z)
		return g.lerp(Color("8e7c5c"), clampf(_gur(x * 0.31 + 9.0, z * 0.31) * 0.8 - 0.1, 0.0, 0.7) * (1.0 - 0.85 * bahce)).darkened(clampf(dik * 0.5, 0.0, 0.25))
	_arazi(kok, hf, Rect2(-89, 64.5, 520, 416), zm, 4.0, 104.0, renk, [90.0, 200.0], 1)
	for q: Rect2 in [Rect2(431, 64.5, 1150, 700), Rect2(-89, 480.5, 520, 900), Rect2(-1000, 64.5, 911, 900)]:
		_arazi(kok, hf, q, zm, 8.0, 400.0, renk, [500.0], 1)
	s.sure("sehir arazi")
	# --- evler: eskilerin yeri, cephesi ve genişliği aynı (çarpışma eski gövdelerden)
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var E := {}
	var kutu: Array = []
	var horn: HornWorld = s.dunya.find_children("*", "HornWorld", true, false)[0]
	for h: Dictionary in CityPlan.houses_in(-INF, INF):
		var c: Vector2 = h["c"]
		var o := CityHouses.size(int(h.get("v", 0)))
		var pay := maxf(o.x, o.z) * 0.5 + 2.0
		if not (horn._free(c.x, c.y, pay) if c.y < -700.0 else (not (absf(c.x) < 56.0 and c.y > -46.0 and not s.dunya.fill_center) and s.dunya._free(c.x, c.y, pay, true))):
			continue
		var away: Vector2 = h["away"]
		var l := s.D * Vector3(c.x, 0, c.y)
		if l.z > 900.0 or l.z < 66.0:
			continue
		var av := (s.D.basis * Vector3(away.x, 0, away.y)).normalized()
		var yan := Vector3(av.z, 0, -av.x)
		kutu.append(Vector3(l.x, pay - 1.0, l.z))
		var sec: Array = EV_DIZI[int(o.z)]
		var dz: Array = sec[r.randi() % sec.size()]
		var top := 0.0
		for ad: String in dz:
			top += EV_EN[ad]
		var u := -top * 0.5
		for ad: String in dz:
			var en: float = EV_EN[ad]
			var der: float = EV_DER[ad]
			var kd := clampf((o.x * 0.5 + 0.6) / der, 0.72, 1.0)
			var on := l - av * (o.x * 0.5) + yan * (u + en * 0.5)
			u += en
			var m := on + av * der * kd
			var y := INF
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var k := m + yan * q.x * en * 0.45 + av * q.y * der * kd * 0.9
				y = minf(y, _sehir_h(k.x, k.z))
			var ay := r.randf() < 0.5
			var b := Basis(yan * (-1.0 if ay else 1.0), Vector3.UP, -av)
			if ay:      # aynalama yok (yüzler ters döner): yarım tur yerine küçük ölçek farkı
				b = Basis(yan, Vector3.UP, -av)
			if b.determinant() < 0.0:
				b = Basis(-yan, Vector3.UP, -av)
			b = b * Basis.from_scale(Vector3(1.0, r.randf_range(0.94, 1.08), kd))
			var kk := "%s|%d|%d" % [ad, floori(m.x / 160.0), floori(m.z / 160.0)]
			if not E.has(kk):
				E[kk] = [[], []]
			E[kk][0].append(Transform3D(b, Vector3(m.x, y - 0.05, m.z)))
			var sv: Color = SIVA[r.randi() % SIVA.size()]
			E[kk][1].append(Color(r.randf() + (2.0 if ad in EV_IKI else 0.0), sv.r, sv.g, sv.b))      # +2: iki katlı (ev.gdshader pencereyi ona göre koyar)
	var ag := _glb(R + "ev/ev.glb")
	for kk: String in E:
		var ad := kk.get_slice("|", 0)
		var o := Vector3((int(kk.get_slice("|", 1)) + 0.5) * 160.0, 0, (int(kk.get_slice("|", 2)) + 0.5) * 160.0)
		var uz := Vector2(o.x, o.z - 62.0).length()
		if uz < 330.0:
			_coklu(kok, ag[ad + "_k1"], E[kk][0], [], E[kk][1], uz < 200.0, _ev_mal(), 0.0, 190.0)
		_coklu(kok, ag[ad + "_k2"], E[kk][0], [], E[kk][1], false, _ev_mal(), 190.0 if uz < 330.0 else 0.0, 0.0)
	for kk: String in E:      # üç ocak tütüyor (bacanın yeri: ağın en yüksek köşesi)
		var t := Vector3(0, -INF, 0)
		for v: Vector3 in (ag[kk.get_slice("|", 0) + "_k1"] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			t = v if v.y > t.y else t
		for i in E[kk][0].size():
			var p: Vector3 = (E[kk][0][i] as Transform3D) * Vector3(t.x, _dam_y(t.y, E[kk][1][i].r), t.z)
			for q: Vector2 in [Vector2(60.05, 91.61), Vector2(42.13, 116.70), Vector2(41.60, 149.32)]:
				if Vector2(p.x, p.z).distance_to(q) < 0.4:
					for k in 4:      # ordugâhın ocak dumanı, ucu ucuna eklenmiş: tek kat bu uzaklıkta göğün önünde kayboluyor, bacanın üstünde top gibi bitiyordu
						OBA.duman_koy(kok, p + Vector3(-0.27, -0.75, -0.10) + Vector3(0.80, 2.0, 0.30) * float([0.0, 0.15, 1.0, 2.1][k]), true)
	s.sure("sehir ev=%d" % kutu.size())
	_sokak(s, kok, kutu)
	_sehir_agac(s, kok, hf, kutu)
	_kara_sur(kok)
	s.sure("sehir agac+sur")


## Saray bahçesinde merdiven dibinden mahalleye giden toprak yol
const BAHCE_YOL := [Vector2(-13, 68.5), Vector2(-4, 71.5), Vector2(2.0, 76.5), Vector2(4.6, 83.0), Vector2(4.8, 91.0), Vector2(7.5, 100.0), Vector2(13.5, 109.0), Vector2(17.5, 120.0), Vector2(18.0, 138.0)]


static func _yol_uz(x: float, z: float) -> float:
	var d := INF
	for i in BAHCE_YOL.size() - 1:
		var p := Vector2(x, z)
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, BAHCE_YOL[i], BAHCE_YOL[i + 1])))
	return d


## Sokak ve avlu maskesi: şehir planının yolları, ev dipleri
static func _sokak(s: Is, kok: Node3D, kutu: Array) -> void:
	var alan := Rect2(-89, 64, 760, 560)
	var im := Image.create(int(alan.size.x), int(alan.size.y), false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))      # yalnız kırmızı: öbür kanallar (iz, kül, çamur) boş; tek kanallı görüntüde alfa 1 okunup her yer çiğnenmiş çıkıyordu
	var bas := func(x: float, z: float, yari: float, guc: float) -> void:
		var cx := x - alan.position.x
		var cz := z - alan.position.y
		for j in range(maxi(0, int(cz - yari - 1)), mini(im.get_height(), int(cz + yari + 2))):
			for i in range(maxi(0, int(cx - yari - 1)), mini(im.get_width(), int(cx + yari + 2))):
				var g := guc * (1.0 - smoothstep(0.62, 1.0, Vector2(i + 0.5 - cx, j + 0.5 - cz).length() / yari))
				if g > im.get_pixel(i, j).r:
					im.set_pixel(i, j, Color(g, 0, 0, 0))
	CityPlan.graph()
	for i in CityPlan._e.size():
		var a2: Vector2 = CityPlan._p[CityPlan._e[i].x]
		var b2: Vector2 = CityPlan._p[CityPlan._e[i].y]
		var a := s.D * Vector3(a2.x, 0, a2.y)
		var b := s.D * Vector3(b2.x, 0, b2.y)
		if not alan.grow(30.0).has_point(Vector2(a.x, a.z)) and not alan.grow(30.0).has_point(Vector2(b.x, b.z)):
			continue
		var n := maxi(1, int(a.distance_to(b) / 1.2))
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			bas.call(p.x + 0.5 * sin(p.z * 0.21), p.z + 0.5 * cos(p.x * 0.19), CityPlan._w[i] * 0.5 + 1.4, 0.95)
	for q: Vector3 in kutu:
		bas.call(q.x, q.z, q.y + 2.4, 0.6)
	# saray bahçesi çayır kalır: plandaki sokak izi orada silinir (yolları aşağıda elle çizilir)
	for j in range(0, 100):
		for i in range(0, 175):
			var gx := alan.position.x + i
			var gz := alan.position.y + j
			var k := smoothstep(86.0, 70.0, gx) * smoothstep(164.0, 150.0, gz)
			var g := im.get_pixel(i, j).r * (1.0 - 0.92 * k)
			im.set_pixel(i, j, Color(g, 0, 0, 0))
	# saray avlusu ve saraydan sur kapısına, Tekfur'a giden yol
	for q: Array in [[Vector2(-12, 86), 7.0, 0.55], [Vector2(-34, 92), 6.0, 0.5], [Vector2(-66, 104), 9.0, 0.6]]:
		bas.call(q[0].x, q[0].y, q[1], q[2])
	for i in BAHCE_YOL.size() - 1:
		for t in 24:
			var q: Vector2 = BAHCE_YOL[i].lerp(BAHCE_YOL[i + 1], t / 24.0)
			bas.call(q.x + 0.35 * sin(q.y * 0.6), q.y, 1.75 + 0.35 * sin(q.y * 0.37 + q.x), 1.0)
	for t in 90:
		var f := t / 89.0
		bas.call(lerpf(-70.0, 60.0, f), 74.0 + 4.0 * sin(f * 9.0), 1.9, 0.8)
		bas.call(-36.0 + 5.0 * sin(f * 7.0), lerpf(72.0, 330.0, f), 1.8, 0.8)
	kok.set_meta("asinma", ImageTexture.create_from_image(im))
	kok.set_meta("asinma_alan", alan)


static func _sehir_agac(s: Is, kok: Node3D, hf: Callable, kutu: Array) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1204
	var goz := {}
	for q: Vector3 in kutu:
		var h := Vector2i(floori(q.x / 16.0), floori(q.z / 16.0))
		if not goz.has(h):
			goz[h] = []
		goz[h].append(q)
	var bos := func(x: float, z: float, pay: float) -> bool:
		var h := Vector2i(floori(x / 16.0), floori(z / 16.0))
		for i in range(-1, 2):
			for j in range(-1, 2):
				for q: Vector3 in goz.get(h + Vector2i(i, j), []):
					if Vector2(x - q.x, z - q.z).length() < q.y * 0.8 + pay:
						return false
		var w := _sD * Vector3(x, 0, z)
		if CityPlan.on_street(w.x, w.z, pay) or _sehir_h(x, z) < 0.6:
			return false
		# Blakherna, Tekfur, Kariye, Pammakaristos, Pantokrator tabanları
		for q: Array in [[Rect2(-32, 78, 32, 32), 2.0], [Rect2(-92, 94, 44, 46), 2.0], [Rect2(-30, 236, 52, 52), 2.0], [Rect2(350, 160, 60, 56), 2.0], [Rect2(800, 190, 80, 66), 2.0]]:
			if (q[0] as Rect2).grow(q[1] + pay).has_point(Vector2(x, z)):
				return false
		if _yol_uz(x, z) < 2.0 + pay:
			return false
		return absf(x + 36.0 + 5.0 * sin((z - 72.0) / 258.0 * 7.0)) > 3.2 + pay * 0.4 or z > 334.0
	var A: Array = []
	var ek := func(tur: String, x: float, z: float, b: float, pay: float) -> void:
		if bos.call(x, z, pay):
			A.append([tur, x, z, b])
	# saray bahçesi: servi sıraları, sıra sıra meyve ağacı, zeytinlik, bağ
	for i in 13:
		ek.call("servi", -44.0 + 1.2 * sin(i * 2.0), 78.0 + i * 5.2, r.randf_range(0.6, 1.1), 0.6)
	# servi sırası cetvelle dizilmiş gibiydi: ikili üçlü öbekler, arada boşluk, genci yaşlısı bir arada
	for q: Array in [[29.0, 80.8, 1.14], [30.9, 79.0, 0.78], [36.0, 82.5, 0.62], [41.6, 77.2, 0.70], [43.4, 78.6, 1.10], [55.0, 79.0, 0.95], [57.3, 77.4, 0.66], [66.5, 78.6, 1.08], [75.0, 77.0, 0.85],
			[1.8, 101.5, 0.80], [0.2, 103.4, 1.12], [2.6, 104.6, 0.58]]:
		ek.call("servi", q[0], q[1], q[2], 0.4)
	for i in 9:
		for j in 9:
			var x := 8.0 + i * 7.6 + r.randf_range(-2.2, 2.2)
			var z := 90.0 + j * 7.4 + r.randf_range(-2.2, 2.2)
			if r.randf() < 0.86:
				ek.call(["badem", "incir", "zeytin", "badem", "zeytin", "erguvan" if (i + j) % 3 == 0 else "incir"][(i * 5 + j * 3 + int(j / 3)) % 6], x, z, r.randf_range(0.62, 1.22), 1.2)
	for i in 8:
		for j in 12:
			ek.call("zeytin" if (j / 4) % 2 == 0 else "badem", -86.0 + i * 7.4 + r.randf_range(-1.0, 1.0) + (j % 2) * 3.0, 146.0 + j * 7.8 + r.randf_range(-1.0, 1.0), r.randf_range(0.75, 1.15), 1.2)
	for i in 7:
		for j in 30:
			ek.call("defne_cali" if i % 2 == 0 else "cali", 12.0 + j * 2.1, 166.0 + i * 4.4 + r.randf_range(-0.2, 0.2), r.randf_range(0.55, 0.8), 0.2)
	for q: Array in [["cinar", -40, 90, 0.9], ["fistik_cami", 22, 84, 0.9], ["fistik_cami", -78, 82, 1.0], ["incir", -56, 78, 1.1], ["erguvan", 38, 82, 1.0], ["cinar", 66, 92, 0.95]]:
		ek.call(q[0], q[1], q[2], q[3], 0.5)
	# mahalle: ev aralarında ve bahçelerde
	for i in 1500:
		var x := r.randf_range(-86.0, 470.0)
		var z := r.randf_range(72.0, 470.0)
		if x < 90.0 and z < 240.0 and r.randf() < 0.8:
			continue
		ek.call(["servi", "zeytin", "incir", "servi", "fistik_cami", "cinar", "badem", "servi", "erguvan", "zeytin"][r.randi() % 10], x, z, r.randf_range(0.7, 1.15) * lerpf(0.92, 0.62, smoothstep(110.0, 250.0, z)), 2.2)      # uzaktaki taçlar evlerin iki katıydı
	for i in 1100:
		ek.call(["servi", "fistik_cami", "cinar", "servi", "zeytin"][r.randi() % 5], r.randf_range(470.0, 1500.0), r.randf_range(80.0, 700.0), r.randf_range(0.52, 0.80), 3.0)
	_agaclar(kok, A, hf, Vector3(0, 11, 62))
	s.sure("sehir agac=%d" % A.size())


## Saray bahçesinin gündelik hayatı (surun üstünden şehre bakınca düz çimendi): saman, kağnı, çit, su fıçısı, koyunlar, çalışan dört beş kişi, ot öbekleri.
## Pişmiş sahnede değil: insan ve hayvan oyunun kendi modelleri.
static func _sehir_yasam(s: Is) -> void:
	var kok := Node3D.new()
	kok.name = "BahceHayat"
	kok.set_meta("no_walk", true)
	s.kok.add_child(kok)
	var yer := func(x: float, z: float) -> Vector3:
		return Vector3(x, _sehir_h(x, z), z)
	var E := {}
	var es := func(ad: String, x: float, z: float, yaw: float, b := 1.0) -> void:
		if not E.has(ad):
			E[ad] = []
		E[ad].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * b), yer.call(x, z)))
	for q: Array in [["SamanYigini", -1.2, 99.5, 0.4, 1.5], ["SamanYigini", 1.2, 97.2, 2.1, 1.2], ["Kagni#1", 1.9, 93.0, -2.5, 1.0], ["SuFicisi", 1.0, 81.2, 0.3, 1.0], ["SuFicisi", 0.9, 82.6, 1.6, 0.9], ["Odun", 1.2, 85.4, 1.5, 1.2], ["Tezgah", 9.2, 95.4, 1.2, 1.0], ["CamasirIpi", 27.0, 92.0, 0.5, 1.0], ["AtYemligi", 11.8, 84.6, 1.2, 1.0]]:
		es.call(q[0], q[1], q[2], q[3], q[4])
	# yol boyunca iki yanda alçak sırık çit; giriş çıkış aralıklı
	for q: Array in [[8.1, 80.4, 1.42], [8.0, 84.2, 1.62], [9.2, 98.2, 0.95], [12.0, 101.9, 0.80], [14.8, 105.0, 0.95], [2.6, 86.4, 1.35], [-6.5, 74.6, 0.12], [-10.3, 73.6, 0.35]]:
		es.call("BagDiregi", q[0], q[1], q[2], 0.92)
	for ad: String in E:
		var m: Mesh = P.esya(ad, 0 if ad.begins_with("Kagni") else 1)
		if m:
			_coklu(kok, m, E[ad], [], _evre(E[ad]))
	# insanlar: Bizans şehir halkının kendi modelleri, oyunun iş duruşlarıyla
	# Ağın uzak kademesi doku koordinatı bozularak sadeleşiyor, kişi buradan tek renk çamur heykelcik görünüyordu: renk köşelerde (uzak_kisi.gd)
	for q: Array in [["galata_balikci", "carry", "", 3.9, 95.5, 2.6, 1.0], ["biz_kadin", "carry", "", 4.7, 88.6, 0.15, 0.92], ["biz_kesis", "hands_behind", "", 9.8, 92.6, -2.2, 1.25], ["biz_erkek", "kazma", "tool:shovel", 12.6, 87.0, 1.9, 1.0],
			["biz_kadin3", "", "", 25.2, 90.8, 0.6, 0.8], ["latin_halk_1", "arms_folded", "", 1.6, 79.6, 2.4, 1.0], ["biz_erkek3", "", "", 5.9, 89.5, -1.9, 1.0]]:
		var m := KISI.ag(Crowd.ottoman(Color("7a6a50"), "turban", str(q[2]), str(q[1]), str(q[0])))
		var tn := float(q[6])
		_coklu(kok, m, [Transform3D(Basis(Vector3.UP, float(q[5])), yer.call(q[3], q[4]))], [Color(tn, tn, tn)], [], true, KISI.malzeme())
	var co := KISI.ag(Crowd.civilian(Color("8a6a3a"), "", "", "biz_cocuk"))
	_coklu(kok, co, [Transform3D(Basis(Vector3.UP, 0.9), yer.call(7.0, 85.2))], [Color(0.80, 0.86, 1.0)], [], true, KISI.malzeme())
	if HayvanModel.var_mi("koyun"):
		for q: Array in [[7.4, 88.2, 0.6, "otla"], [8.6, 90.8, 2.4, "otla"], [6.9, 93.4, -1.1, "dur"], [10.4, 91.6, -2.4, "otla"], [11.7, 93.8, 1.2, "yat"], [9.0, 86.6, -0.3, "otla"], [12.4, 90.0, 2.9, "otla"]]:
			var h := HayvanModel.yeni("koyun", 0.70, {"poz": q[3], "renk": Color(0.74, 0.69, 0.60)})      # ağaç gölgesinde bembeyaz, ışıklı okunuyordu
			h.position = yer.call(q[0], q[1])
			h.rotation.y = q[2]
			kok.add_child(h)
			h.poz_hemen(q[3], float(q[0]))
			h.set_process(false)      # toynak ışını eski arazinin görünmez çarpışmasını bulup hayvanı yerin altına indiriyordu
	if HayvanModel.var_mi("okuz"):
		var o := HayvanModel.yeni("okuz", 1.50, {"poz": "dur", "renk": Color("7a4a28")})      # başı yerde koyu gri gövde domuz okunuyordu
		o.position = yer.call(-2.6, 95.2)      # kağnı dikmesinin üstünde çözülü bekler; öküz samanın başında (okun ucundayken art bacağına koşulmuş okunuyordu)
		o.rotation.y = -1.9
		kok.add_child(o)
		o.poz_hemen("dur")
		o.set_process(false)
	# ot öbekleri: çit, ağaç dibi, yol kenarı; çayırda seyrek
	var r := RandomNumberGenerator.new()
	r.seed = 911
	var O: Array = []
	var KI := [Vector2(3.9, 95.5), Vector2(4.7, 88.6), Vector2(9.8, 92.6), Vector2(12.6, 87.0), Vector2(25.2, 90.8), Vector2(1.6, 79.6), Vector2(5.9, 89.5), Vector2(7.0, 85.2)]
	for i in 1500:
		var x := r.randf_range(-12.0, 34.0)
		var z := 66.5 + 44.0 * pow(r.randf(), 1.3)
		var d := _yol_uz(x, z)
		if d < 1.5 or (x < 0.6 and z > 77.0 and z < 112.0) or (d > 2.6 and _gur(x * 0.9, z * 0.9) < 0.15):
			continue
		if KI.any(func(k: Vector2) -> bool: return k.distance_to(Vector2(x, z)) < 1.6):      # yürüyenin bacakları çalıda kayboluyordu
			continue
		var b := r.randf_range(1.3, 2.7) * (1.0 if d > 3.0 else 1.25)
		O.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3(b, b * r.randf_range(0.6, 1.1), b)), yer.call(x, z)))
	# sarayın dibinde biten ot: öbek öbek, boyları ayrı
	for i in 150:
		var x := r.randf_range(-32.0, -4.6)
		if _gur(x * 0.8, 5.0) < -0.12:
			continue
		var b := r.randf_range(1.6, 4.2)
		O.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3(b, b * r.randf_range(0.7, 1.3), b)), yer.call(x, 80.75 - 0.9 * pow(r.randf(), 2.5))))
	var om := AILE._ag("bitki", "OtA")
	if om:
		_coklu(kok, om, O, [], [], false, AILE.malzeme("bitki"))


## Kara surunun Haliç ucu (Blakherna suru): x −90 boyunca güneye; adamların yürüdüğü 13,6 m yüksekliğinde
static func _kara_sur(kok: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 447
	var U := {}
	var uc := func(ad: String, xf: Transform3D, ton: float) -> void:
		var a := ad + ("" if xf.origin.z < 190.0 else "_k2")
		if not U.has(a):
			U[a] = [[], []]
		U[a][0].append(xf)
		U[a][1].append(Color(ton, 0, 0, 0))
	var yon := Basis(Vector3.UP, PI * 0.5)      # dış yüz (−z) → −x
	var z := 65.0
	while z < 1300.0:
		var ton := 1.0 + r.randf_range(-0.04, 0.04)
		var x0 := -91.5
		var n := 7
		for i in n:
			var zz := z + 34.0 - 5.0 * i * 31.0 / 35.0 - 1.5      # yon ile parçanın +x'i −z'ye bakar
			var xf := Transform3D(yon * Basis.from_scale(Vector3(31.0 / 35.0, 1, 1)), Vector3(x0, 13.6, zz))
			uc.call("UzakTepe5" + "ABC"[r.randi() % 3], xf, ton)
			var y := 8.8
			while y > 3.6:
				xf.origin.y = y
				uc.call("UzakGovde5" + "ABCD"[r.randi() % 4], xf, ton)
				y -= 4.8
			xf.origin.y = 1.6
			uc.call("UzakDip5" + "AB"[r.randi() % 2], xf, ton)
			if z < 190.0:      # şehre bakan yüz parçada pembe bir düz dokuydu, kulelere uymuyordu: aynı gövde ters çevrilip iç yüze kaplanır
				var ic := Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3(31.0 / 35.0, 1, 1)), Vector3(x0 + 3.04, 13.58, zz - 5.0 * 31.0 / 35.0))
				for j in 2:
					ic.origin.y = 13.58 - 4.8 * j
					uc.call("UzakGovde5" + "ABCD"[(i * 3 + j) % 4], ic, ton)
				ic.origin.y = 1.6 + 2.4
				uc.call("UzakDip5" + "AB"[i % 2], ic, ton)
		for q: Array in [["UzakKuleTepe" + "AB"[r.randi() % 2], 19.6], ["UzakKuleGovdeB", 14.8], ["UzakKuleGovdeA", 10.0], ["UzakKuleGovdeB", 5.2], ["UzakKuleDip", 1.6]]:
			uc.call(q[0], Transform3D(Basis(Vector3.UP, float(r.randi() % 4) * PI * 0.5), Vector3(x0, q[1], z)), ton)
		z += 34.0
	var ag := _glb(R + "sur/uzak_sur.glb")
	for a: String in U:
		if ag.has(a):
			_coklu(kok, ag[a], U[a][0], [], U[a][1], not a.ends_with("_k2"), _uzak_mal())
		else:
			push_error("HALIC3D kara sur ağı yok " + a)

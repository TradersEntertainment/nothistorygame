extends RefCounted
## F2 · Bizans sarayı kiti: huzur avlusu, kançılarya, zindan, konsey, 10a arşivi. class_name YOK (preload ile).
## Bütün parçalar Blender'da/numpy'de kodla modellendi (docs/_ajan/blender/bizans/, cephe ve revak: IST3D P15). Işık ve malzeme IST3D ile aynı
## gölgelendirici ve GÜN tablosundan: tek görsel dil.
## Kural: çarpışma, kişilerin yeri, etkileşim alanları eski kodun; kit yalnız GÖRÜNÜŞÜ değiştirir. Modeller yoksa hiçbir şey yapmaz, eski görünüş kalır.
const KOK := "res://assets/ist3d/bizans/"
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
## Tam boy ortak doku gelirse (P6: assets/ist3d/doku) o kullanılır; yoksa bu klasördeki küçük boyu
const DOKU := {"ist_renk": ["ist_renk.png", "ist_renk.webp"], "ist_nrk": ["ist_nrk.png", "ist_nrk.webp"], "ist_ince": ["ist_ince.png", "ist_ince.png"],
	"ist_isci": ["ist_isci.png", "ist_isci.png"], "ist_makro": ["ist_makro.png", "ist_makro.png"], "ist_palet": ["ist_palet.png", "ist_palet.png"]}
## Kendi süs malzemelerimiz (bizans.gdshader): ad → [kumaş mı, sallanma]
const SUS := {"sus": [false, 0.0], "ipek": [true, 1.0], "sancak": [true, 1.0], "hali": [false, 0.0]}
const YAKIN := 45.0        # k0 → k1 (m)
const AVLU := Rect2(-31.5, -26.5, 17.5, 25.0)        # huzur avlusunun döşemesi (hub yereli x, z): avlu_diz.py X0…Z1 ile aynı

static var kip := "gunduz"
static var _mal := {}      # ad → ShaderMaterial
static var _cevre: WeakRef


static func var_mi(ad := "avlu_yapi_k0") -> bool:
	return ResourceLoader.exists(KOK + ad + ".res") and ResourceLoader.exists(KOK + "doku/ist_renk.webp") and not OS.get_cmdline_user_args().has("--bizans-eski")


static func _doku(ad: String) -> Texture:
	var y := "res://assets/ist3d/doku/" + String(DOKU[ad][0])
	return load(y if ResourceLoader.exists(y) else KOK + "doku/" + String(DOKU[ad][1]))


## kit: taş, tuğla, ahşap, maden (IST3D katmanları)
static func malzeme(ad := "kit") -> ShaderMaterial:
	if _mal.has(ad):
		return _mal[ad]
	var m := ShaderMaterial.new()
	m.resource_name = "bizans_" + ad
	if SUS.has(ad):
		var g: Shader = load("res://scripts/world/ist/bizans.gdshader")
		if SUS[ad][0]:                                       # bez iki yüzlü çizilir; kod aynı
			var c := Shader.new()
			c.code = g.code.replace("cull_back", "cull_disabled")
			g = c
		m.shader = g
		m.set_shader_parameter("renk", load(KOK + "doku/%s_renk.webp" % ad))
		m.set_shader_parameter("nrk", load(KOK + "doku/%s_nrk.jpg" % ad))
		m.set_shader_parameter("kumas", 1.0 if SUS[ad][0] else 0.0)
		m.set_shader_parameter("ruzgar", SUS[ad][1])
		_mal[ad] = m
		_yaz(m)
		return m
	m.shader = load("res://scripts/world/ist/%s.gdshader" % {"kit": "ist3d", "kumas": "ist3d_kumas"}[ad])
	for k: String in DOKU:
		if ad == "kit" or k != "ist_isci":
			m.set_shader_parameter(k, _doku(k))
	_mal[ad] = m
	_yaz(m)
	return m


static func _yaz(m: ShaderMaterial) -> void:
	var e: Environment = _cevre.get_ref() if _cevre != null else null
	Gun.malzemeye(m, kip, e)


static func _dugum(ust: Node3D, ad: String, yer: Vector3, mal: Material, bas := 0.0, son := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = ad
	n.mesh = load(KOK + ad + ".res")
	n.material_override = mal
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_begin = bas
	n.visibility_range_end = son
	n.set_meta("no_bake", true)
	n.set_meta("birlik_yok", true)
	n.position = yer
	ust.add_child(n)
	return n


static func _golge(ust: Node3D, ad: String, yer: Vector3) -> void:
	var g := _dugum(ust, ad, yer, null)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


# ------------------------------------------------------------------ ışık

## Hub'ın saati: gündüz (KARAR 7 yönü), akşam, gece. byz_city.gd _build_sky / make_sunset / make_night sonunda çağrılır.
static func isik(yeni: String, we: WorldEnvironment, gunes: DirectionalLight3D, disk: Node = null) -> void:
	if not var_mi():
		return
	kip = yeni
	_cevre = weakref(we.environment)
	Gun.ortama(kip, we, gunes)
	if kip == "gunduz":
		gunes.rotation_degrees = Vector3(-46, 130, 0)        # KARAR 7: ışık avluya doğudan ve kuzeyden iner, sütunların gölgesi avluya ve cepheye düşer
	gunes.visible = true                                     # gece: ay
	if disk is Node3D:
		(disk as Node3D).visible = false                     # gökteki disk Haliç göğünün kendi hâlesi
	for ad: String in _mal:
		_yaz(_mal[ad])


# ------------------------------------------------------------------ huzur avlusu (6, 7, 10h, 12b, 13, 23 …)

## ust: byz_city'nin iç grubu; ilk: _build_palace başlarken çocuk sayısı; c: EMPEROR_POS
static func huzur(ust: Node3D, ilk: int, c: Vector3) -> void:
	if not var_mi():
		return
	_soy(ust, ilk)
	var kok := Node3D.new()
	kok.name = "BizansHuzur"
	kok.position = c
	kok.set_meta("no_bake", true)
	kok.set_meta("birlik_yok", true)
	ust.add_child(kok)
	var m := malzeme()
	_dugum(kok, "avlu_yapi_k0", Vector3.ZERO, m, 0.0, YAKIN)
	_dugum(kok, "avlu_yapi_k1", Vector3.ZERO, m, YAKIN)
	_golge(kok, "avlu_yapi_g", Vector3.ZERO)
	_dugum(kok, "avlu_zemin_k0", Vector3.ZERO, m, 0.0, YAKIN)
	_dugum(kok, "avlu_zemin_k1", Vector3.ZERO, m, YAKIN)
	for ad: String in ["sus", "ipek", "sancak"]:            # taht, baldaken, şamdan, mangala masası · perde, minder · sancaklar
		if var_mi("huzur_" + ad):
			_dugum(kok, "huzur_" + ad, Vector3.ZERO, malzeme(ad), 0.0, 70.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if var_mi("huzur_alev"):
		_dugum(kok, "huzur_alev", Vector3.ZERO, _alev(), 0.0, 40.0)


## Yerleştirilen parçanın kökü
static func _kok(ust: Node3D, ad: String, yer: Vector3) -> Node3D:
	var kok := Node3D.new()
	kok.name = ad
	kok.position = yer
	kok.set_meta("no_bake", true)
	kok.set_meta("birlik_yok", true)
	ust.add_child(kok)
	return kok


## Tolga'nın ve Niko'nun hücresi. c: CELL_START
static func zindan(ust: Node3D, ilk: int, c: Vector3) -> void:
	if not var_mi("zindan_k0"):
		return
	_soy(ust, ilk)
	var kok := _kok(ust, "BizansZindan", c)
	_dugum(kok, "zindan_k0", Vector3.ZERO, malzeme(), 0.0, 60.0)
	_golge(kok, "zindan_g", Vector3.ZERO)


## Konsey masası. c: masanın ortası (kişiler ve etkileşim eski yerinde)
static func konsey(ust: Node3D, ilk: int, c: Vector3) -> void:
	if not var_mi("konsey_sus"):
		return
	_soy(ust, ilk)
	var kok := _kok(ust, "BizansKonsey", c)
	_dugum(kok, "konsey_sus", Vector3.ZERO, malzeme("sus"), 0.0, 60.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_dugum(kok, "konsey_ipek", Vector3.ZERO, malzeme("ipek"), 0.0, 60.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_dugum(kok, "konsey_kit", Vector3.ZERO, malzeme(), 0.0, 40.0)
	if var_mi("konsey_alev"):
		_dugum(kok, "konsey_alev", Vector3.ZERO, _alev(), 0.0, 40.0)


## 10h: elçinin elindeki beyaz bayrak (gönder ve bez aynı yerde ve boyda; bez dalgalanır)
static func bayrak(elci: Node3D) -> bool:
	if not var_mi("heyet_bayrak"):
		return false
	_dugum(elci, "heyet_bayrak", Vector3.ZERO, malzeme("kumas"), 0.0, 90.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return true


## Logothetis kançılaryası: cephe, revak, koridor ve yedi oda (hub yereli)
static func kancilarya(ust: Node3D, ilk: int) -> void:
	if not var_mi("kanc_dis_k0"):
		return
	_soy(ust, ilk)
	var kok := _kok(ust, "BizansKancilarya", Vector3.ZERO)
	_dugum(kok, "kanc_dis_k0", Vector3.ZERO, malzeme())
	_golge(kok, "kanc_g", Vector3.ZERO)
	for ad: String in ["kanc_kor", "kanc_oda_b", "kanc_oda_d"]:      # koridor · batı odaları · doğu odaları
		if var_mi(ad):
			_dugum(kok, ad, Vector3.ZERO, malzeme(), 0.0, 60.0)


## 23: heyetin yürüdüğü yolun halısı. m: halının ortası (y zemin)
static func hali(ust: Node3D, m: Vector3) -> bool:
	if not var_mi("huzur_hali"):
		return false
	_dugum(ust, "huzur_hali", m, malzeme("hali"), 0.0, 70.0)
	return true


static func _alev() -> StandardMaterial3D:
	var a := StandardMaterial3D.new()
	a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	a.albedo_color = Color(1.0, 0.80, 0.42)
	a.emission_enabled = true
	a.emission = Color(1.0, 0.62, 0.22)
	a.emission_energy_multiplier = 2.2
	return a


## Eski parçaların görünüşünü kaldırır; gövdeleri (çarpışma), alanları, kişileri ve ışığı bırakır
static func _soy(ust: Node3D, ilk: int) -> void:
	for i in range(ust.get_child_count() - 1, ilk - 1, -1):
		var n := ust.get_child(i)
		if n is Person or n is Area3D or n is Light3D or n is Label3D:
			continue
		if n is MeshInstance3D and n.get_child_count() == 0:
			ust.remove_child(n)
			n.queue_free()
			continue
		if n.get_script() == null:
			for g in n.find_children("*", "MeshInstance3D", true, false):
				g.get_parent().remove_child(g)
				g.queue_free()
			if n.get_child_count() == 0:
				ust.remove_child(n)
				n.queue_free()


## Döşemenin çizimini dikdörtgenin içinde keser (çarpışma aynen): kitin döşemesi derzleriyle aynı yükseklikte durur.
## govde: Props.solid'in kutusu; yalnız düz kutu ise (başka ekip değiştirdiyse dokunmaz)
static func zemin_kes(govde: Node3D, r: Rect2) -> void:
	if govde == null or not var_mi():
		return
	for g in govde.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		var b := mi.mesh as BoxMesh
		if b == null:
			continue
		var o := govde.position + mi.position
		var x0 := o.x - b.size.x * 0.5
		var x1 := o.x + b.size.x * 0.5
		var z0 := o.z - b.size.z * 0.5
		var z1 := o.z + b.size.z * 0.5
		if not Rect2(x0, z0, x1 - x0, z1 - z0).encloses(r):
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y := b.size.y * 0.5
		for q: Rect2 in [Rect2(x0, z0, x1 - x0, r.position.y - z0), Rect2(x0, r.end.y, x1 - x0, z1 - r.end.y),
				Rect2(x0, r.position.y, r.position.x - x0, r.size.y), Rect2(r.end.x, r.position.y, x1 - r.end.x, r.size.y)]:
			var k := [Vector3(q.position.x, y, q.position.y), Vector3(q.end.x, y, q.position.y), Vector3(q.end.x, y, q.end.y), Vector3(q.position.x, y, q.end.y)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.add_vertex(k[i] - Vector3(o.x, 0, o.z))
		st.generate_normals()
		mi.mesh = st.commit()

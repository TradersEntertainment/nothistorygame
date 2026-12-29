extends RefCounted
## PİŞMİŞ SET OKUYUCU: ışık, gök, parçalar, gedik aşaması, siperlik, top geri tepmesi. Oyun betiği istemez; başka demoda da aynı dosya kullanılır.
## Kurulum: cikti/pismis klasörünü projeye res://pismis/ olarak kopyala, project.godot'a pismis/proje_eki.cfg içindeki [shader_globals] bölümünü ekle.
##   var S := preload("res://pismis/set_oku.gd")
##   var s = S.new(kok, "gunduz");  s.koy(["sur", "ova", "batarya", "ordugah", "ordu", "halka"])
##   s.asama("gedik", 2)            # gedik_0..3: eskisi kalkar, yenisi gelir (hepsi önceden yüklenir)
##   s.siperlik(1.0)                # 0 kapalı, 1 açık          s.tep(0.4)   # namlu geri (m)
##   s.zemin("gedik")               # yakın zemin haritası: "yakin" (top başı) ya da "gedik"
##   s.hal("gece")                  # gece: ışık, gök, taş tonu, lambalar; parçalara "gece" ve "halka_gece" eklenir, "halka" çıkar

const P := "res://pismis/"
const SIPER_ACI := 78.0
## Gölge: oyundaki gibi 22 m, 4 dilim. Tarayıcıda 2 dilim yeterse gölge çizimi yarıya iner.
var golge_menzil := 22.0
var golge_dilim := 4

var kok: Node3D
var parca := {}
var gunes: DirectionalLight3D
var ortam: WorldEnvironment
var _lamba: Array = []
var _asama := {}
var _isik: Dictionary
var _zemin: Dictionary
var _tut := {}              # malzemeler: başvuru tutulmazsa değiştirilen değer sahne yüklenince kaybolur
var _siper0: Transform3D
var _namlu0: Transform3D


func _init(p_kok: Node3D, p_hal := "gunduz") -> void:
	kok = p_kok
	_isik = JSON.parse_string(FileAccess.get_file_as_string(P + "isik.json"))
	_zemin = JSON.parse_string(FileAccess.get_file_as_string(P + "zemin.json"))
	for m in ["sur", "zemin"]:
		_tut[m] = load(P + "malz/%s.res" % m)
	ortam = WorldEnvironment.new()
	kok.add_child(ortam)
	gunes = DirectionalLight3D.new()
	gunes.shadow_enabled = true
	kok.add_child(gunes)
	hal(p_hal)


func hal(ad: String) -> void:
	var d: Dictionary = _isik[ad]
	for k: String in d["kuresel"]:
		var v: Array = d["kuresel"][k]
		RenderingServer.global_shader_parameter_set(k, Vector4(v[0], v[1], v[2], v[3]))
	ortam.environment = load(P + "ortam_%s.res" % ad)
	var g: Dictionary = d["gunes"]
	gunes.rotation = Vector3(g["donus"][0], g["donus"][1], g["donus"][2])
	gunes.light_color = Color(g["renk"][0], g["renk"][1], g["renk"][2])
	gunes.light_energy = g["guc"]
	for k in ["shadow_bias", "shadow_normal_bias", "shadow_opacity", "shadow_blur"]:
		gunes.set(k, g[k])
	gunes.directional_shadow_max_distance = golge_menzil
	gunes.directional_shadow_mode = {1: 0, 2: 1, 4: 2}[golge_dilim]
	_tut["sur"].set_shader_parameter("gece", 1.0 if ad == "gece" else 0.0)
	for l: Node in _lamba:
		l.queue_free()
	_lamba.clear()
	for q: Dictionary in d["lamba"]:
		var o := OmniLight3D.new()
		o.position = Vector3(q["yer"][0], q["yer"][1], q["yer"][2])
		o.light_color = Color(q["renk"][0], q["renk"][1], q["renk"][2])
		o.light_energy = q["guc"]
		o.omni_range = q["menzil"]
		o.omni_attenuation = q["sonum"]
		kok.add_child(o)
		_lamba.append(o)


func koy(adlar: Array) -> void:
	for ad: String in adlar:
		if parca.has(ad):
			continue
		var n: Node3D = (load(P + ad + ".scn") as PackedScene).instantiate()
		kok.add_child(n)
		parca[ad] = n
	if parca.has("batarya"):
		_siper0 = parca["batarya"].get_node("Siperlik").transform
		_namlu0 = parca["batarya"].get_node("Namlu").transform


func kaldir(ad: String) -> void:
	if parca.has(ad):
		parca[ad].queue_free()
		parca.erase(ad)


## Aşamalar ilk çağrıda hepsi birden yüklenir ve kurulur; sonra yalnız görünürlük değişir (patlama anında yükleme yok).
func asama(ad: String, no: int) -> void:
	if not _asama.has(ad):
		_asama[ad] = []
		while ResourceLoader.exists(P + "%s_%d.scn" % [ad, _asama[ad].size()]):
			var n: Node3D = (load(P + "%s_%d.scn" % [ad, _asama[ad].size()]) as PackedScene).instantiate()
			kok.add_child(n)
			_asama[ad].append(n)
	for i in _asama[ad].size():
		_asama[ad][i].visible = i == no


func siperlik(pay: float) -> void:
	parca["batarya"].get_node("Siperlik").transform = _siper0.rotated_local(Vector3.RIGHT, deg_to_rad(SIPER_ACI * pay))


func tep(m: float) -> void:
	parca["batarya"].get_node("Namlu").transform = _namlu0.translated(Vector3(0, 0, m))


func zemin(ad: String) -> void:
	var a: Array = _zemin[ad + "_alan"]
	_tut["zemin"].set_shader_parameter("yakin_alan", Vector4(a[0], a[1], a[2], a[3]))
	_tut["zemin"].set_shader_parameter("yakin_renk", load(P + "doku/zemin_%s_renk.res" % ad))

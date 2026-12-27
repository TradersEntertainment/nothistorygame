extends Node
## BÜRO KAPISINDAN KISA BÖLÜM: koridordaki bir kapıya eğilen oyuncuyu o yılın sahasına çeker, iş bitince aynı kapının önüne, aynı ana döndürür.
##   Büro'yu (ve bölümün öteki 3B düğümlerini) gizleyip uyutur, ortamı ve sesleri değiştirir, güçleri, göstergeleri, hedefi saklar; dönüşte
##   hepsini geri verir, sahayı bellekten atar. Yılı, bölümü, kişiyi bilmez.
## Kurulum: KapiBolumu.kur(self, buro, {"yil": "1815", "saha": func(kapi) -> Node3D: …, "mesgul": func(on): _busy = on})
##   saha(kapi) yeni bir Node3D döndürür (ağaca bu ekler, "yer"e koyar). Sahada varsa çağrılır: hazirla() (beklenir; ekran örtülüyken),
##   basla() (örtü açılınca). Saha işini kapi.don(sonuc) ile bitirir. Kapı buro.kapi_isi(yil, …) kancasıyla bağlanır.
## Ayarlar: AYAR tablosu. Sinyaller: girildi(saha), cikildi(sonuc). Otomatik bot kapıya kendiliğinden eğilmez; deneme gir() çağırır.

signal girildi(saha: Node3D)
signal cikildi(sonuc: Dictionary)

const DoorScenes_ := preload("res://scripts/level/door_scenes.gd")
const Yukle := preload("res://scripts/acikdunya/ortu_yukle.gd")

const AYAR := {
	"yil": "",
	"saha": Callable(),                       # (kapi) -> Node3D
	"yer": Vector3(3000.0, 0.0, 0.0),         # sahanın dünyadaki yeri: bölümden uzak
	"ortam": Callable(),                      # () -> Environment; yoksa bölümünki kalır
	"istem": "UI_BUR_LEAN",
	"izin": Callable(),                       # () -> bool: kapı şimdi içeri çekebilir mi (konuşma sürerken, sayaç işlerken bölüm karar verir)
	"once": Callable(),                       # () beklenir: içeri çekilmeden önceki konuşma ve hareket (oyuncu kapının önünde)
	"mesgul": Callable(),                     # (on: bool): bölümün kendi işlerini durdurması (süre sayacı gibi)
	"yakin": 14.0,                            # m: oyuncu kapıya bu kadar yaklaşınca modeller arkada yüklenir
	"modeller": [],                           # GModel adları
	"dosyalar": [],                           # başka kaynak yolları (kadro glb'si gibi)
	"cekim": {},                              # kapi_cekim.gd ayarları
	"mekan": "outdoor", "ambiyans": "", "muzik": "", "adim": "grass",
	"ortu": Color("f6ead0"), "donus_sn": 0.7,
	"donus_yer": null, "donus_bak": null,     # Vector3 (Büro'nun yereli): çıktığı ve o an baktığı yer; yoksa koridor_yeri(): koridorun ortası, yüzü asansöre
	"donus_kapi_z": 0.4,                      # ortadaki yer, kapının hizasından asansöre doğru bu kadar ilerde (m)
	"tekrar": true,                           # bölüm bittikten sonra kapı yeniden içeri çeker mi
}
## Oyuncuda ve ekranda saklanıp aynen geri verilenler
const OYUNCU := ["speed_mult", "step_voice", "can_climb", "eye_height", "eye_rest", "fall_guard", "merdiven_yok", "ritim_tusu"]
const GUC := ["can_fly", "can_cloak"]

var a: Dictionary
var ev: Node3D                    # bölümün kökü (Büro'nun ebeveyni)
var buro: Node
var saha: Node3D
var iceride := false
var oynandi := 0
var son_sonuc := {}
var _yukle: Node
var _yuklendi := false
var _s := {}
var _bak_t := 0.0


static func kur(host: Node3D, p_buro: Node, ayar := {}) -> Node:
	var n: Node = (load("res://scripts/kapi_bolumu.gd") as GDScript).new()
	n.name = "KapiBolumu"
	n.a = AYAR.merged(ayar, true)
	n.ev = host
	n.buro = p_buro
	host.add_child(n)
	return n


func _ready() -> void:
	buro.call("kapi_isi", String(a["yil"]), _egildi, hazir)
	buro.call("kapi_istemi", String(a["yil"]), String(a["istem"]))
	buro.tree_exiting.connect(queue_free)      # Büro kapandı (bölüm başka yere geçti): kapı da yok


func oyuncu() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func ekran() -> Hud:
	return get_tree().get_first_node_in_group("hud") as Hud


## Kapı şimdi içeri çekebilir mi (istem buna göre değişir)
func hazir() -> bool:
	if iceride or not _yuklendi or (oynandi > 0 and not bool(a["tekrar"])):
		return false
	var iz: Callable = a["izin"]
	return not iz.is_valid() or bool(iz.call())


var _hazirdi := false


func _process(delta: float) -> void:
	var hz := hazir()
	if hz != _hazirdi:                 # kapının başında bekleyen oyuncu istemi o an görsün
		_hazirdi = hz
		if buro.has_method("kapi_tazele"):
			buro.call("kapi_tazele", String(a["yil"]))
	_bak_t -= delta
	if _bak_t > 0.0 or iceride or _yuklendi:
		return
	_bak_t = 0.4
	var st := kapi_yeri()
	var pl := oyuncu()
	if _yukle:
		_yuklendi = _yukle.hazir() and GModel.hazir_mi(a["modeller"])
	elif st and pl and st.global_position.distance_to(pl.global_position) < float(a["yakin"]):
		on_yukle()


func on_yukle() -> void:
	if _yukle:
		return
	GModel.on_yukle(a["modeller"])
	_yukle = Yukle.new()
	add_child(_yukle)
	_yukle.iste("", (a["dosyalar"] as Array).filter(func(f: Variant) -> bool: return ResourceLoader.exists(String(f))))


## Kapının ardındaki sahne düğümü (DoorScenes kurar); yoksa null
func kapi_yeri() -> Node3D:
	for st: Node3D in get_tree().get_nodes_in_group(DoorScenes_.GRUP):
		if String(st.get_meta("yil", "")) == String(a["yil"]) and ev.is_ancestor_of(st):
			return st
	return null


## Dönüş yeri, bütün yıl kapılarında aynı: kapının hizasında koridorun ortası, yüzü asansöre. Kapı kanatları yanlarda açıktır; oyuncu girdiği
## yerde çıkınca burnu kanada ya da duvara dayanıyordu. {} : kapı koridorda değil (girdiği yere döner)
func koridor_yeri() -> Dictionary:
	var st := kapi_yeri()
	if st == null or not (buro is Node3D):
		return {}
	var z := (buro as Node3D).to_local(st.global_position).z + float(a["donus_kapi_z"])
	return {"donus_yer": Vector3(0.0, 0.0, z), "donus_bak": Vector3(0.0, 0.5, z + 7.6)}


func _egildi() -> bool:
	if not hazir():
		return false
	gir()
	return true


# ---------------------------------------------------------------- giriş

func gir() -> void:
	if iceride:
		return
	iceride = true
	_mesgul(true)
	var pl := oyuncu()
	_sakla(pl)                     # çekim başlamadan önceki yer ve hedef: dönüşte buraya
	var on_is: Callable = a["once"]
	if on_is.is_valid():
		await on_is.call()
		if not is_inside_tree():
			return
	var ortuk := [false]
	var c := DoorScenes_.ice_cek(self, String(a["yil"]), func() -> void: ortuk[0] = true, (a["cekim"] as Dictionary).merged({"geri": false}, true))
	while is_instance_valid(c) and not ortuk[0]:
		await get_tree().process_frame
	if c == null:                  # kapının ardında sahne kurulmamış (görüntüsüz deneme): örtü bizden
		await ekran().fade_to(1.0, float(a["donus_sn"]), a["ortu"])
	await _kur_saha(pl)
	if is_instance_valid(c):
		c.birak()
	else:
		ekran().fade_to(0.0, float(a["donus_sn"]), a["ortu"])
	for i in 2:                    # çekim oyuncuyu ve arayüzü geri versin, sonra saha başlasın
		await get_tree().process_frame
	pl.frozen = false
	girildi.emit(saha)
	if saha.has_method("basla"):
		saha.call("basla")


func _kur_saha(pl: Player) -> void:
	_uyut(pl)
	saha = (a["saha"] as Callable).call(self)
	saha.position = a["yer"]
	ev.add_child(saha)
	_ortam(true)
	Audio.voice_space(a["mekan"])
	Audio.ambience(a["ambiyans"])
	Audio.music(a["muzik"])
	Audio.set("step_surface", a["adim"])
	if saha.has_method("hazirla"):
		await saha.call("hazirla")
	await get_tree().physics_frame


# ---------------------------------------------------------------- dönüş

## Saha bitti (ya da oyuncu dönüş kapısından erken çıktı): örtü iner, her şey yerine gelir, oyuncu kapının önünde, sırtı kapıya dönük
func don(sonuc := {}) -> void:
	if not iceride or saha == null:
		return
	son_sonuc = sonuc
	var hud := ekran()
	var pl := oyuncu()
	pl.frozen = true
	await hud.fade_to(1.0, float(a["donus_sn"]), a["ortu"])
	if saha.has_method("birak"):
		saha.call("birak")
	saha.queue_free()
	saha = null
	_uyandir(pl)
	await get_tree().process_frame
	await get_tree().physics_frame
	oynandi += 1
	iceride = false
	cikildi.emit(sonuc)
	await hud.fade_to(0.0, float(a["donus_sn"]), a["ortu"])      # örtü açılmadan yürümez: ileri tuşu basılı kalan oyuncu körlemesine 0,8 m gidiyordu
	pl.frozen = false
	_mesgul(false)


func _mesgul(on: bool) -> void:
	var m: Callable = a["mesgul"]
	if m.is_valid():
		m.call(on)


# ---------------------------------------------------------------- saklama ve geri verme

func _sakla(pl: Player) -> void:
	var hud := ekran()
	_s = {"yer": pl.global_transform, "egim": pl.camera.rotation.x, "oyuncu": {}, "guc": {}, "gizli": [], "gosterge": hud.meters.visible,
		"mekan": Audio.voice_space_kind, "adim": Audio.get("step_surface"), "muzik": Audio.current_music(), "ambiyans": String(Audio.get("_ambience_name")),
		"hedef": [hud._hedef_ham, hud.marker.target, hud.marker.height,
			hud.marker.choices.map(func(k: Dictionary) -> Array: return [k["target"], k["ad"], k["h"]]), hud.marker.main_label]}
	for k: String in OYUNCU:
		if k in pl:
			_s["oyuncu"][k] = pl.get(k)
	if pl.powers:
		for k: String in GUC:
			_s["guc"][k] = pl.powers.get(k)
		if pl.powers.cloaked:
			pl.powers.set_cloak(false)
		for k: String in GUC:
			pl.powers.set(k, false)
	hud.set_objective("")
	hud.set_prompt("")


func _uyut(pl: Player) -> void:
	for n in ev.get_children():
		if n == self or n == pl or not (n is Node3D) or n is Camera3D:
			continue
		_s["gizli"].append([n, (n as Node3D).visible, n.process_mode])
		(n as Node3D).visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
	ekran().meters.visible = false
	pl.tarayici_gizle(true)


func _uyandir(pl: Player) -> void:
	for q: Array in _s["gizli"]:
		if is_instance_valid(q[0]):
			(q[0] as Node3D).visible = q[1]
			(q[0] as Node).process_mode = q[2]
	_ortam(false)
	for k: String in _s["oyuncu"]:
		pl.set(k, _s["oyuncu"][k])
	if pl.powers:
		for k: String in _s["guc"]:
			pl.powers.set(k, _s["guc"][k])
	pl.release_both()
	pl.tarayici_gizle(false)
	pl.global_transform = _s["yer"]
	var ky := koridor_yeri()
	for k: String in ky:
		if not a.get(k) is Vector3:
			a[k] = ky[k]
	if a.get("donus_yer") is Vector3 and buro is Node3D:      # belirli yerde çıkar (Büro'nun yerelinde); yoksa girdiği yerde
		var g := (buro as Node3D).to_global(a["donus_yer"])
		pl.global_position = Vector3(g.x, (_s["yer"] as Transform3D).origin.y, g.z)
	pl.velocity = Vector3.ZERO
	var bak: Variant = a.get("donus_bak")
	if bak is Vector3 and buro is Node3D:      # kapıdan çıkınca göreceği yer (Büro'nun yerelinde)
		pl.face((buro as Node3D).to_global(bak))
	else:
		pl.rotation.y += PI
		pl.camera.rotation.x = 0.0
	pl.camera.make_current()
	var hud := ekran()
	hud.meters.visible = _s["gosterge"]
	hud.set_prompt("")
	var h: Array = _s["hedef"]
	hud.set_objective(h[0], h[1], h[2], h[3], h[4])
	Audio.voice_space(_s["mekan"])
	Audio.set("step_surface", _s["adim"])
	Audio.ambience(_s["ambiyans"])
	Audio.music(_s["muzik"])


## Tek WorldEnvironment kalır: bölümünkinin içindeki Environment değişir, dönüşte aynısı geri konur
func _ortam(giris: bool) -> void:
	if giris:
		var f: Callable = a["ortam"]
		if not f.is_valid():
			return
		# Birden çok ortam olabilir (kapı minyatürünün kendi küçük dünyası, yüklü öbür yer): ekranda geçerli olan değişir
		var w := get_viewport().find_world_3d()
		for we: WorldEnvironment in ev.find_children("*", "WorldEnvironment", true, false):
			if we.environment == null or we.get_viewport() != get_viewport() or w.environment != we.environment:
				continue
			_s["we"] = we
			_s["env"] = we.environment
			we.environment = f.call()
			Look.refresh(we)
			return
		push_error("KapiBolumu: geçerli ortam bulunamadı")
	elif _s.has("we") and is_instance_valid(_s["we"]):
		(_s["we"] as WorldEnvironment).environment = _s["env"]

extends Node
## KAPI UĞRAĞI: Büro koridorunda asansöre yürürken isteğe bağlı sapılan yıl kapısı. Yol arkadaşı asansörün başında bekler; oyuncu kapıya yönelirse
##   peşinden gelir, kapıda konuşurlar, içeri birlikte çekilirler; dönüşte koridorda ve kabinde konuşurlar. Yılı ve sözü bilmez.
## Kurulum: var u := KapiUgrak.kur(host, buro, oyuncu, hud, arkadas, {"yil": "1815", "saha": …, "sozler": {"kapida": […], "cekilirken": […], …}})
##   u.nobet() arkadaş asansörün başına varınca çağrılır · u.suruyor() true iken asansör bekler · ayarın geri kalanı kapi_bolumu.gd'ye geçer
##   sözler: kapida (çekilmeden önce), cekilirken (son sözü çekilirken), koridorda (dönüşte), kabinde; satır [konuşan, anahtar]
## Sözleri çeviride olmayan kapı içeri çekmez: yalnız bakılır.

const KapiBolumu := preload("res://scripts/kapi_bolumu.gd")
const Eslikci := preload("res://scripts/npc/eslikci.gd")
const AYAR := {"sozler": {}, "kalk_z": -45.0, "don_z": -40.0, "asansor_z": -38.0,      # Büro'nun yereli: arkadaş kalkar, döner; asansör bekler
	"yakin": 2.6,                    # arkadaş bu kadar yakındayken kapı içeri çeker (m)
	"on_sn": 0.9,                    # kapı içeri çekmeden önce oyuncu sahnenin çizildiği göz noktasına süzülür (sahnenin "goz" damgası)
	"tut_sn": 3.3,                   # "cekilirken" sözü başladıktan sonra arkadaşın koluna yapıştığı an
	"yerler": [Vector2(0.78, 0.7), Vector2(-0.78, 0.7), Vector2(0.0, 1.8)],      # koridorda yanı: açık kapı kanatları 0,9 m'ye dek uzanır
	"donuste": Vector2(0.62, 1.9),    # dönüşte arkadaşın yeri: oyuncunun sağında ve önünde (m)
	"tekrar": false}

var a := {}
var buro: Node3D
var oyuncu: Player
var hud: Hud
var arkadas: Person
var kapi: Node                    # kapi_bolumu.gd
var e: Node                       # eslikci.gd
var _peste := false
var _sozde := false
var _acik := false


static func kur(host: Node3D, p_buro: Node3D, o: Player, h: Hud, kisi: Person, ayar := {}) -> Node:
	var u: Node = (load("res://scripts/level/kapi_ugrak.gd") as GDScript).new()
	u.name = "KapiUgrak"
	u.a = AYAR.merged(ayar, true)
	u.buro = p_buro
	u.oyuncu = o
	u.hud = h
	u.arkadas = kisi
	host.add_child(u)
	u._kur(host)
	return u


func _kur(host: Node3D) -> void:
	_acik = true
	for ad: String in a["sozler"]:
		for s: Array in a["sozler"][ad]:
			_acik = _acik and tr(s[1]) != s[1]
	if not _acik:
		return
	kapi = KapiBolumu.kur(host, buro, a.merged({"izin": _izin, "once": _once}, true))
	kapi.cikildi.connect(_donuldu)
	buro.call("kapi_ac", String(a["yil"]))
	buro.set("lift_bekle", suruyor)
	buro.set("lift_ici", _kabinde)


func _z() -> float:
	return buro.to_local(oyuncu.global_position).z


## Oyuncu koridorun dibine yönelmiş ya da kapının içinde: asansör sayacı, bölümün akışı bekler
func suruyor() -> bool:
	if not _acik or not is_instance_valid(kapi):
		return false
	return kapi.iceride or _sozde or _z() < float(a["asansor_z"]) or (is_instance_valid(e) and not e.evinde())


func nobet() -> void:
	if not _acik or not is_instance_valid(arkadas):
		return
	var ev: Vector3 = buro.to_global(Bureau.NIHAT_PANEL_POS)
	e = Eslikci.kur(self, arkadas, oyuncu, {"yerler": a["yerler"]})
	e.nobet(ev, oyuncu, func() -> bool:
		if kapi.iceride:
			return true
		_peste = _z() < float(a["don_z"] if _peste else a["kalk_z"])
		return _peste)


func _izin() -> bool:
	return is_instance_valid(e) and not _sozde and not hud.is_talking() and not hud.chain_busy() and not oyuncu.frozen \
		and arkadas.global_position.distance_to(oyuncu.global_position) < float(a["yakin"])


func _soz(ad: String) -> void:
	await hud.soz_akisi((a["sozler"] as Dictionary).get(ad, []), {"is": true})


## Kapıda: konuşurlar, oyuncu eğilir; çekilirken arkadaşı kolundan yakalar
func _once() -> void:
	oyuncu.hiz_ver("kapi", 0.0)      # bakışı serbest, ayağı kapıda
	await _onune()
	if not is_instance_valid(oyuncu):
		return
	oyuncu.frozen = false
	await _soz("kapida")
	_soz("cekilirken")
	await get_tree().create_timer(float(a["tut_sn"]), false).timeout
	if not is_instance_valid(oyuncu) or not is_instance_valid(arkadas):
		return
	e.yerinde(oyuncu.global_position + oyuncu.global_basis.x * 0.62 + oyuncu.global_basis.z * 0.12, oyuncu)
	await get_tree().create_timer(0.45, false).timeout
	Stage.reach(arkadas, oyuncu.global_position + oyuncu.global_basis.x * 0.2 + Vector3(0, 1.12, 0) - oyuncu.global_basis.z * 0.22, 1.6)
	Audio.sfx("kumas", -8.0)      # omzuna dokunan el
	oyuncu.shake(0.12)
	oyuncu.hiz_al("kapi")
	oyuncu.frozen = true


## Oyuncu kapının tam önüne süzülür: yandan bakınca kadrajı duvar dolduruyordu
func _onune() -> void:
	var st: Node3D = kapi.kapi_yeri()
	if st == null or not st.has_meta("goz"):
		return
	var g: Vector3 = st.to_global(st.get_meta("goz"))
	var v := st.to_global(Vector3(0, 0.55, 0)) - Vector3(g.x, oyuncu.camera.global_position.y, g.z)
	oyuncu.frozen = true
	oyuncu.velocity = Vector3.ZERO
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var sn := float(a["on_sn"])
	tw.tween_property(oyuncu, "global_position", Vector3(g.x, oyuncu.global_position.y, g.z), sn)
	tw.tween_property(oyuncu, "rotation:y", oyuncu.rotation.y + angle_difference(oyuncu.rotation.y, atan2(-v.x, -v.z)), sn)
	tw.tween_property(oyuncu.camera, "rotation:x", atan2(v.y, Vector2(v.x, v.z).length()), sn)
	await tw.finished


func _donuldu(_s: Dictionary) -> void:
	oyuncu.hiz_al("kapi")
	if is_instance_valid(e):
		e.dur()      # sözü bitene dek önünde durup konuşur, sonra yine peşine takılır
	var y: Vector2 = a["donuste"]      # önünde sağda: konuşurken görünür, yolunu ve izleri kapatmaz
	arkadas.global_position = oyuncu.global_position + oyuncu.global_basis.x * y.x - oyuncu.global_basis.z * y.y
	arkadas.look_at(Vector3(oyuncu.global_position.x, arkadas.global_position.y, oyuncu.global_position.z), Vector3.UP, true)
	arkadas.look_target = oyuncu
	_sozde = true
	await get_tree().create_timer(1.3, false).timeout
	await _soz("koridorda")
	_sozde = false
	if is_instance_valid(arkadas) and is_instance_valid(oyuncu):
		nobet()


func _kabinde() -> void:
	if is_instance_valid(e):
		e.dur()
	if _acik and is_instance_valid(kapi) and kapi.oynandi > 0:
		await _soz("kabinde")

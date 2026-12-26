extends Node3D
## SIRTTA: oyuncu birini sırtına alır. Adamın iki kolu arkadan omuzların üstünden gelir, elleri oyuncunun göğsünde
##   kenetlenir; adımda salınır, dönüşte gecikir (Carry). Görüşü kapatmaz: gövde ve bacaklar gözün arkasındadır.
## Kurulum: var s := Sirtta.al(player, kisi, {ayar})   (const Sirtta := preload("res://scripts/player/sirtta.gd"))
##   kisi oyuncunun sırtına geçer (gözün arkasında durur: konuşunca kartta kendi yüzü, yerde ikisinin gölgesi görünür),
##   oyuncunun eli boşalır. Bırakmak: s.birak()  -> kollar çözülür, el ve hız geri gelir; kişiyi sahne yere koyar (YereYatir.koy).
## Ayarlar (AYAR): hiz (yürüyüş çarpanı; 0: hızı sahne yönetir), agirlik (Carry 0..1), kol (HandRig kol modeli), renk (yenin
##   çarpan rengi), yen/ten (modelsiz kipte renkler), bilek ve dirsek (sağ kol, kameranın yerelinde; sol kol aynası),
##   kenet (sol bileğin sağdan farkı), sikma (parmak kıvrımı, derece), gel_sn (kolların gelişi)

const AYAR := {"hiz": 0.0, "agirlik": 1.0, "kol": "kol_tolga_kaftan", "renk": Color.WHITE, "yen": Color("8e2f2a"), "ten": Color("c98f6c"),
	"bilek": Vector3(0.08, -0.165, -0.45), "dirsek": Vector3(0.31, -0.18, -0.03), "kenet": Vector3(0.01, -0.03, 0.01), "sikma": -52.0, "gel_sn": 0.45,
	"sirt": Vector3(0.0, 0.2, 0.42)}      # sirt: kişinin ayak yeri, oyuncunun yerelinde (yukarı, geri)
const IM := ["no_yield", "no_block", "no_turn", "no_talk", "no_ground", "no_unclip"]

var oyuncu: Player
var kisi: Node3D
var ayar := {}
var kollar: Array[HandRig] = []
var _hiz_once := 1.0
var _biter := false
var _el_once := false
var _im: Array[String] = []


static func al(p_oyuncu: Player, p_kisi: Node3D, p_ayar := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/player/sirtta.gd") as GDScript).new()
	n.name = "Sirtta"
	n.set("oyuncu", p_oyuncu)
	n.set("kisi", p_kisi)
	n.set("ayar", AYAR.merged(p_ayar, true))
	p_oyuncu.camera.add_child(n)
	n.call("_kur")
	return n


func _kur() -> void:
	for sag: bool in [true, false]:
		kollar.append(_kol(sag))
	oyuncu.release_grab()                   # yerden kaldıran el havada kalmasın
	if is_instance_valid(kisi):
		for m: String in IM:
			if not kisi.has_meta(m):
				kisi.set_meta(m, true)
				_im.append(m)
		if kisi.has_method("set_activity"):
			kisi.call("set_activity", "")
		_sirtinda()
	_el_once = oyuncu._hand_shown
	oyuncu.show_remote(false)               # iki el adamın bacaklarında: görüşün altında
	oyuncu.free_hold = Vector3.INF
	_hiz_once = oyuncu.speed_mult
	if float(ayar["hiz"]) > 0.0:
		oyuncu.speed_mult = _hiz_once * float(ayar["hiz"])
	Carry.attach(oyuncu, self, {"weight": float(ayar["agirlik"])})
	Audio.sfx("land_pot", -10.0, 0.6)
	_kay(0.0)
	create_tween().tween_method(_kay, 0.0, 1.0, float(ayar["gel_sn"])).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	_sirtinda()


## Gövde oyuncuyla birlikte: yüzü onun baktığı yöne, göğsü sırtında
func _sirtinda() -> void:
	if _biter or not is_instance_valid(kisi) or not is_instance_valid(oyuncu):
		return
	kisi.global_transform = Transform3D(Basis(Vector3.UP, oyuncu.global_rotation.y + PI), oyuncu.global_transform * (ayar["sirt"] as Vector3))
	kisi.visible = true


func _kol(sag: bool) -> HandRig:
	var h := HandRig.new(ayar["ten"], ayar["yen"], ayar["yen"])
	if GModel.acik() and HandRig.var_mi(str(ayar["kol"])):
		h.kol = str(ayar["kol"])
	if not sag:
		h.scale = Vector3(-1, 1, 1)          # model kipinde ağ aynalanır (HandRig._aynala)
	add_child(h)
	h.palm.rotation_degrees = Vector3.ZERO
	h.curl(float(ayar["sikma"]))
	Props.strip_outlines(h)
	for m: GeometryInstance3D in h.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m is MeshInstance3D and m.get_parent().name == "Yen" and (ayar["renk"] as Color) != Color.WHITE:
			var mal := (m as MeshInstance3D).get_surface_override_material(0).duplicate() as StandardMaterial3D
			mal.albedo_color = ayar["renk"]
			(m as MeshInstance3D).set_surface_override_material(0, mal)
	return h


## k 0: kollar omuzların gerisinde, 1: eller göğüste kenetli
func _kay(k: float) -> void:
	for i in kollar.size():
		var h := kollar[i]
		if not is_instance_valid(h):
			continue
		var yan := 1.0 if i == 0 else -1.0
		var ayna := Vector3(yan, 1, 1)
		var b: Vector3 = (ayar["bilek"] as Vector3) * ayna + (Vector3.ZERO if i == 0 else ayar["kenet"] as Vector3)
		var d: Vector3 = (ayar["dirsek"] as Vector3) * ayna
		var geri := Vector3(0.1 * yan, 0.05, 0.42) * (1.0 - k)
		var on := (b - d).normalized()
		var z := -on
		var y := (Vector3(0, 1, -0.25) - z * Vector3(0, 1, -0.25).dot(z)).normalized()
		h.transform = Transform3D(Basis(y.cross(z) * yan, y, z), b + geri)


func birak() -> void:
	_biter = true
	if is_instance_valid(kisi):
		for m in _im:
			kisi.remove_meta(m)
	if is_instance_valid(oyuncu):
		if float(ayar["hiz"]) > 0.0:
			oyuncu.speed_mult = _hiz_once
	var tw := create_tween()
	tw.tween_method(_kay, 1.0, 0.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if _el_once and is_instance_valid(oyuncu):
			oyuncu.show_remote(true)
		queue_free())

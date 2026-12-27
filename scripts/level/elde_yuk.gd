extends RefCounted
## Elde taşınan sur yükü (fıçı, toprak sepeti, kalas, ok sandığı, ok demeti): görünüşü, elin tuttuğu yer, ağırlığı ve hızı.
## Kur:  const Yuk := preload("res://scripts/level/elde_yuk.gd");  var y := Yuk.al(oyuncu, "barrel", {ayar})
##       bitince Yuk.birak(oyuncu, y)  |  elden fırlasın: Yuk.dusur(oyuncu, y, host)  |  yerine insin: Yuk.indir(oyuncu, y, host, hedef)
## Ayar: TURLER satırındaki her değer ezilebilir (yer, el, hiz, agirlik, ses, ton, ses_db). Yeni yük = TURLER'e yeni satır.
##       Yük iki kolda taşınır (Player.iki_kolla); "el" verilirse yalnız sol el o noktada tutar (kolun altındaki ok demeti).

const MOLOZ := preload("res://scripts/level/moloz.gd")
const OKLAR := preload("res://scripts/level/battle_extras.gd")
const UZANMA := 3.2      # el ancak bu kadar yakındaki yere uzanır (m)
const TUTUS_ARA := 0.3   # eller başka işe gidip dönünce yük yeniden kavranır (sn'de bir bakılır)
const ORTA := {"yer": Vector3(0, -0.32, -0.72), "don": Vector3.ZERO, "olcek": 0.6, "el": Vector3.INF, "hiz": 0.8,
	"agirlik": 0.85, "ses": "al", "ses_db": -7.0, "ton": 1.0}
const TURLER := {
	"barrel": {"yer": Vector3(0, -0.31, -0.72), "don": Vector3(0, PI * 0.5, 0)},      # enine, iki avucun üstünde
	"earth": {"hiz": 0.6, "agirlik": 1.0},
	"plank": {"yer": Vector3(0.05, -0.31, -0.68), "don": Vector3(0, PI * 0.5 - 0.3, 0.07), "hiz": 0.9, "agirlik": 0.6},
	"arrows": {},
	"demet": {"yer": Vector3(-0.32, -0.5, -0.75), "don": Vector3(0.2, 0.9, 0.35), "olcek": 1.0, "el": Vector3(-0.297, -0.463, -0.718),
		"agirlik": 0.45, "ses": "esya_koy", "ses_db": -16.0},
}


## Yükü eline alır; dönen düğüm kameranın altındadır.
static func al(p: Player, tur: String, ayar := {}) -> Node3D:
	var a: Dictionary = ORTA.merged(TURLER.get(tur, {}), true).merged(ayar, true)
	var n := Node3D.new()
	n.position = a["yer"]
	n.rotation = a["don"]
	n.scale = Vector3.ONE * float(a["olcek"])
	p.camera.add_child(n)
	model(n, tur)
	Props.strip_outlines(n)
	p.free_hold = a["el"]      # tek kolluk yükte sol el yükün üstünde
	p.hiz_ver("yuk", float(a["hiz"]))
	Carry.attach(p, n, {"weight": float(a["agirlik"])})
	if a["el"] == Vector3.INF:
		_kavra(p, n)
	Audio.sfx(a["ses"], float(a["ses_db"]), float(a["ton"]))
	return n


## İki avuç yükün altında. Eller araya giren işe (merdiven itme, uzanma) gidip boşalınca yükü yeniden kavrar
static func _kavra(p: Player, n: Node3D) -> void:
	p.iki_kolla(n)
	var z := Timer.new()
	z.name = "Kavra"
	z.wait_time = TUTUS_ARA
	z.autostart = true
	z.timeout.connect(func() -> void:
		if p._both_r == Vector3.INF and not p._grab:
			p.iki_kolla(n))
	n.add_child(z)


## Yükün görünüşü (elde, yığında, konduğu yerde aynı)
static func model(n: Node3D, tur: String) -> void:
	match tur:
		"barrel":
			Props.cyl(n, 0.3, 0.8, Vector3.ZERO, LandWalls.C_WOOD, Vector3(90, 0, 0), 10)
			EsyaModel.yuk(n, "barrel")
		"earth":
			var kufe := Props.cyl(n, 0.26, 0.4, Vector3.ZERO, Color("9a7a48"), Vector3.ZERO, 8, 0.32)
			MOLOZ.dolgu(n, Vector3(0, 0.03, 0), 0.24, 0.06, Color("5a4630"))
			EsyaModel.agi_degistir(kufe, "esya_sepet", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 0, 1), "golge": false})
		"plank":
			var kalas := Props.box(n, Vector3(0.24, 0.1, 2.6), Vector3.ZERO, Color("8a6440"))
			EsyaModel.agi_degistir(kalas, "esya_kalas", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "golge": false})
		"arrows":
			var oks := Props.box(n, Vector3(0.8, 0.4, 0.45), Vector3.ZERO, Color("6a4a2c"))
			EsyaModel.agi_degistir(oks, "esya_ok_sandigi", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 1, 1), "golge": false})
		"demet":
			for k in 2:
				OKLAR.arrow_bundle(n).position = Vector3(k * 0.14, -k * 0.05, k * 0.06)


## Elden bırakır: yük silinir, el ve hız eski hâline döner.
static func birak(p: Player, n: Node3D) -> void:
	_el(p, n)
	if is_instance_valid(n):
		n.queue_free()


## Yük elden fırlar, yere düşer, 3 sn sonra kalkar (oyuncu vuruldu).
static func dusur(p: Player, n: Node3D, host: Node, cabuk := false) -> void:
	_el(p, n)
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	_dunyaya(n, host)
	n.set_meta("transient", true)
	n.global_rotation = Vector3(0.0, n.global_rotation.y, 0.0)      # yerde düz yatar, kamera eğimini taşımaz
	var tw := n.create_tween()
	var sn := 0.05 if cabuk else 0.4
	if EsyaFizik.dusur(n, "", p.velocity * 0.6 + Vector3.UP * 1.2, Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))):
		tw.tween_interval(sn)
	else:
		tw.tween_property(n, "global_position:y", p.global_position.y + 0.25, sn).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(Audio.sfx.bind("land_thud", -4.0, 0.8))
	tw.tween_interval(0.05 if cabuk else 3.0)
	tw.tween_callback(n.queue_free)


## Yük elden konacağı yere iner (anında silinmez).
static func indir(p: Player, n: Node3D, host: Node, hedef: Vector3, cabuk := false) -> void:
	_el(p, n)
	if is_instance_valid(n) and n.is_inside_tree():
		var bas := n.global_position
		_dunyaya(n, host)
		var tw := n.create_tween()
		tw.tween_property(n, "global_position", bas.lerp(hedef, 0.5) - Vector3(0, 0.4, 0), 0.05 if cabuk else 0.3)
		tw.tween_callback(n.queue_free)
	if not cabuk and p.global_position.distance_to(hedef) < UZANMA:      # uzaktan bırakınca kol havaya kalkıyordu
		p.reach_grab(hedef)
		p.get_tree().create_timer(0.5, false).timeout.connect(p.release_grab)


static func _el(p: Player, n: Node3D) -> void:
	if is_instance_valid(n) and n.has_node("Kavra"):
		n.get_node("Kavra").free()
		if p._both_target != null and p._both_target.get_ref() == n:
			p.release_both()
	p.free_hold = Vector3.INF
	p.hiz_al("yuk")


static func _dunyaya(n: Node3D, host: Node) -> void:
	var gt := n.global_transform
	n.get_parent().remove_child(n)
	host.add_child(n)
	n.remove_meta("carry")
	n.global_transform = gt

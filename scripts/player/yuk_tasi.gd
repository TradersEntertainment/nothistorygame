extends Node3D
## Uzun yük taşıma: oyuncu kütüğü ucundan iki elle çeker (arkası yerde sürünür) ya da kazığı, direği sağ omzunda taşır;
## kişiler de aynı yükü omuzlar. Yük kendi salınır, toz kaldırır, ellerin içinden geçer; bölüm yalnız alır ve bırakır.
## Kurulur: `var yuk := YukTasi.al(player, "kutuk")` ... `yuk.birak()`   ·   kişide: `YukTasi.omuzla(kisi, "kazik")`, `kisi.drop_carry()`
## Ayarlar (ikinci yükte değiştirilebilir, TUR'daki adlarıyla): tutus "surukle" | "omuz", model, olcek, hiz (yürüyüş çarpanı), ses, toz, agirlik.
## Yerde bırakılırken yükün eldeki yeri `yer()` ile alınır (elden inip yuvarlansın diye).

const Mutfak := preload("res://scripts/level/mutfak.gd")
const PATH := "res://scripts/player/yuk_tasi.gd"

const TUR := {
	# Üç metrelik kütük: ucu iki elde, arkası yerde
	"kutuk": {"tutus": "surukle", "model": "kutuk", "olcek": Vector3(1.18, 1.875, 1.18), "boy": 3.0, "kalin": 0.24, "renk": Color("8a6a44"),
		"hiz": 0.65, "ses": "land_pot", "surt": "wood_creak", "toz": 0.3, "agirlik": 0.95, "kisi_olcek": Vector3(0.7, 1.0, 0.7), "kisi_boy": 1.6, "kisi_kalin": 0.15},
	# 1,8 m yontma kazık: sağ omuzda, iki yumruk önde
	"kazik": {"tutus": "omuz", "model": "kazik", "olcek": Vector3(1.75, 2.05, 1.75), "boy": 1.5, "kalin": 0.04, "renk": Color("8a6a44"),
		"hiz": 0.85, "ses": "land_pot", "surt": "", "toz": 0.0, "agirlik": 0.6, "kisi_boy": 1.8, "kisi_kalin": 0.075},
	# 2 m'lik destek direği (lağım, iskele): kişinin omzunda bütün boyuyla
	"direk": {"tutus": "surukle", "model": "direk", "olcek": Vector3.ONE, "boy": 2.0, "kalin": 0.08, "renk": Color("7d5c3a"),
		"hiz": 0.75, "ses": "land_pot", "surt": "wood_creak", "toz": 0.2, "agirlik": 0.85, "kisi_olcek": Vector3.ONE, "kisi_boy": 2.0, "kisi_kalin": 0.08},
}
## Sürüklenen yükün kameradaki iki ucu; omuzdaki yükün iki yumruğu (kamera yereli)
const SUR_ON := Vector3(0.1, -0.5, -0.92)
const SUR_ARKA := Vector3(0.3, -1.5, 1.9)
const SUR_EL := Vector3(-0.16, -0.36, -0.72)
const OMUZ_SOL := Vector3(0.3, -0.14, -0.74)
const OMUZ_SAG := Vector3(0.34, -0.22, -0.54)

var player: Player
var tur := ""
var a := {}
var eksen := Vector3.UP            # yükün boyu (kendi yerelinde)
var _sway := Vector3.ZERO
var _yaw := INF
var _t := 0.0
var _surt := 0.0
var _birakti := false


## Oyuncu yükü alır. ayar: TUR'daki değerlerin üstüne yazılanlar
static func al(p: Player, p_tur: String, ayar := {}) -> Node3D:
	var n: Node3D = load(PATH).new()
	n.set("player", p)
	n.set("tur", p_tur)
	var d: Dictionary = (TUR.get(p_tur, TUR["kutuk"]) as Dictionary).duplicate()
	d.merge(ayar, true)
	n.set("a", d)
	n.name = "Yuk_" + p_tur
	p.camera.add_child(n)
	n.call("_kur")
	return n


## Bir kişinin omzuna yük (Person.carry "plank" duruşu; kalasın yerine asıl yük). Bırakmak: kisi.drop_carry()
static func omuzla(kisi: Person, p_tur: String) -> void:
	var d: Dictionary = TUR.get(p_tur, TUR["kutuk"])
	kisi.rig.is_dinlen = false
	kisi.rig.is_hedef = Vector3.INF
	kisi.drop_tools()
	kisi.carry("plank")
	for c in kisi._carried.get_children():
		kisi._carried.remove_child(c)
		c.queue_free()
	var b: float = float(d["kisi_boy"]) * 0.5
	if d["tutus"] == "surukle":
		if EsyaModel.k38_el(kisi._carried, d["model"], Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(d["kisi_olcek"]), Vector3(0.04, 0.08, 0.1))) == null:
			Mutfak.direkler(kisi._carried, [[Vector3(0.04, 0.08, -b), Vector3(0.04, 0.08, b), float(d["kisi_kalin"])]], d["renk"], 287)
	else:      # sivri ucu arkada
		Mutfak.direkler(kisi._carried, [[Vector3(0, 0.03, -b - 0.15), Vector3(0, 0.03, b - 0.15), float(d["kisi_kalin"]), 0.3]], Color("8a6844"), 288)


func _kur() -> void:
	if a["tutus"] == "omuz":
		position = Vector3(-0.3, -0.55, -1.0)
		Props.cyl(self, float(a["kalin"]), float(a["boy"]), Vector3(0, 0.6, 0), a["renk"], Vector3.ZERO, 6, float(a["kalin"]) * 0.625)
		# Yontma kazık, sivri ucu önde (modelde uç aşağıda; çit kazığı boyuna uzar)
		EsyaModel.k38_el(self, a["model"], Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(a["olcek"]), Vector3(0, 0.5, 0)))
		player.stow_hands(true)
		_omuz_tut(0.0)
	else:
		eksen = (SUR_ON - SUR_ARKA).normalized()
		var kx := eksen.cross(Vector3.UP).normalized()
		var kb := Basis(kx, eksen, kx.cross(eksen))
		position = (SUR_ON + SUR_ARKA) * 0.5
		var b := float(a["boy"]) * 0.5
		if EsyaModel.k38_el(self, a["model"], Transform3D(kb * Basis.from_scale(a["olcek"]), Vector3.ZERO)) == null:
			Mutfak.direkler(self, [[eksen * b, eksen * -b, float(a["kalin"])]], a["renk"], 287)
		player.free_hold = SUR_EL      # sol el yükün üst yanından sarar
	player.hiz_ver("yuk", float(a["hiz"]))
	Props.strip_outlines(self)
	if a["tutus"] != "omuz":
		Carry.attach(player, self, {"weight": float(a["agirlik"])})
	if String(a["ses"]) != "":
		Audio.sfx(a["ses"], -10.0, 0.7)


## Yükün eldeki yeri, boyu z ekseninde (bırakılınca buradan iner)
func yer() -> Transform3D:
	var z := (global_basis * eksen).normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), global_position)


func birak() -> void:
	if _birakti:
		return
	_birakti = true
	if is_instance_valid(player):
		if a["tutus"] == "omuz":
			player.release_both()
			player.stow_hands(false)
		player.free_hold = Vector3.INF
		player.hiz_al("yuk")
	queue_free()


func _process(delta: float) -> void:
	if _birakti or not is_instance_valid(player):
		return
	_t += delta
	if a["tutus"] == "omuz":
		_omuz_tut(delta)
	elif player.velocity.length() > 0.8:      # sürünen ucu toz kaldırır
		_surt -= delta
		if _surt <= 0.0:
			_surt = 0.45
			var u := player.global_position + player.global_basis.z * 1.7 + Vector3(0, 0.05, 0)
			var ata := player.get_parent() as Node3D
			if ata and float(a["toz"]) > 0.0:
				Vfx.dust(ata, ata.to_local(u), float(a["toz"]))
			if String(a["surt"]) != "":
				Audio.sfx(a["surt"], -20.0, 0.8)


## Omuzda: dönüşte yük geride kalıp yana yatar, adımda iner kalkar; eller bu salınımla birlikte gider, yük her karede iki
## yumruğun içinden geçer (Carry sol eli free_hold ile yönettiği için iki elli tutuşla çakışıyordu)
func _omuz_tut(delta: float) -> void:
	var yaw := player.camera.global_rotation.y
	if _yaw == INF:
		_yaw = yaw
	var dyaw := wrapf(yaw - _yaw, -PI, PI)
	_yaw = yaw
	var hv := Vector2(player.velocity.x, player.velocity.z).length()
	var bob := sin(_t * 9.0) * 0.012 * clampf(hv / 3.0, 0.0, 1.0)
	var want := Vector3(clampf(-dyaw / maxf(delta, 0.001) * 0.02, -0.06, 0.06), bob - 0.01 * clampf(hv / 3.0, 0.0, 1.0), 0)
	_sway = _sway.lerp(want, clampf(delta * 6.0, 0.0, 1.0)) if delta > 0.0 else want
	var sol := OMUZ_SOL + _sway * 0.7
	var sag := OMUZ_SAG + _sway
	if has_node("GModel"):
		var ek := (sol - sag).normalized()
		player.iki_tut(sol + Vector3(0, 0, -0.06), ek, sag + Vector3(0, 0, -0.06), ek)
	else:
		player.hold_both(sol, sag)
	_yumruga()


## +Y ekseni sağ yumruktan sol yumruğa, kökü sağ yumrukta
func _yumruga() -> void:
	if player.rig == null or player.free_rig == null:
		return
	var up := player.camera.global_transform.basis.y * 0.035      # avucun ortası (yuva avuç tabanında)
	var r: Vector3 = player.rig.socket.global_position + up
	var l: Vector3 = player.free_rig.socket.global_position + up
	if has_node("GModel"):
		r = player.hand.global_transform * Player.YUMRUK
		l = player.free_hand.global_transform * Player.YUMRUK
	var y := l - r
	if y.length() < 0.01:
		return
	y = y.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.FORWARD).normalized()
	global_transform = Transform3D(Basis(x, y, x.cross(y)), r)

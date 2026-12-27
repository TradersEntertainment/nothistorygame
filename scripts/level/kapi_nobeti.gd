extends Node3D
## KAPI NÖBETİ: yolun, kapının, iskelenin iki yanında duran iki mızraklı nöbetçi. Geçiş kapalıyken yaklaşana döner, "Dur!" der ve
## mızraklarını yolun ortasında çaprazlar: engel görünür ve gerçektir (kararma, görünmez duvar yok). Oyuncu çekilince mızraklar
## dikilir. İzin çıkınca (`ac()`) mızrakları kaldırıp yol verirler, geçeni gözleriyle izlerler.
##   const KapiNobeti := preload("res://scripts/level/kapi_nobeti.gd")
##   var k := KapiNobeti.kur(self, player, {"yer": Vector3(0, 0, -31.5), "yon": Vector3.BACK, "ara": 1.55, "kisi": [Person, Person]})
##   k.soz = func(kez: int, kisi: Person): hud.bark(...)      # her durdurmada (kez: 1, 2, …)
##   k.durdurdu.connect(…) · k.gecti.connect(…) · k.ac() · k.kapat()
##   k.dolasti.connect(func(kisi: Person): kural.olay("kirma", true))      # kapalıyken nöbetçinin yanından dolanıp geçti
## yon: gelenin geldiği taraf (nöbetçiler oraya bakar). ara: yol ortasından nöbetçiye (m). kisi verilmezse iki yeniçeri kurulur.
## Mızrak nöbetçinin değil bu düğümündür; eller sapa bağlıdır (Stage.grip_hold): eğilen mızrağın sapı elden çıkmaz.

signal durdurdu(kez: int)
signal gecti
signal dolasti(kisi: Person)

const EL := 1.05                 # sapın tutulduğu yer (yerden, m)
const YAN := 6.0                 # nöbetçinin bu kadar açığından dolanan da görülür (m)
const YATIK := 1.17              # çaprazken sapın dikeyden açısı (rad)

var oyuncu: Player
var soz := Callable()
var kisiler: Array[Person] = []
var acik := false
var kez := 0
var dur_m := 4.6                 # bu kadar yaklaşan durdurulur (yol boyunca, m)

var _ara := 1.55
var _yarim := 2.6                # yolun yarı genişliği: bunun dışından geçen buranın işi değil
var _capraz := 0.0               # 0 dik, 1 çapraz
var _hedef := 0.0
var _mz: Array[Node3D] = []
var _cift := false
var _bar: CollisionShape3D
var _bekle := 0.0
var _ayri := true                # son durdurmadan sonra uzaklaştı mı
var _gecti := false
var _onde := false               # oyuncu en son gelen tarafındaydı


static func kur(ust: Node3D, p_oyuncu: Player, opts := {}) -> Node3D:
	var k: Node3D = load("res://scripts/level/kapi_nobeti.gd").new()
	k.name = "KapiNobeti"
	k.set("oyuncu", p_oyuncu)
	k.set("_ara", float(opts.get("ara", 1.55)))
	k.set("_yarim", float(opts.get("yarim", float(opts.get("ara", 1.55)) + 1.2)))
	k.set("dur_m", float(opts.get("dur_m", 4.6)))
	var yon: Vector3 = opts.get("yon", Vector3.BACK)
	k.position = opts.get("yer", Vector3.ZERO)
	k.rotation.y = atan2(yon.x, yon.z)
	for p in opts.get("kisi", []):
		(k.get("kisiler") as Array).append(p)
	ust.add_child(k)
	return k


func _ready() -> void:
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		var g: Person
		if i < kisiler.size():
			g = kisiler[i]
			if g.get_parent() == null:
				add_child(g)
			else:
				g.reparent(self, false)
		else:
			g = Person.new({"coat": [Color("b3262d"), Color("9e2a2a")][i], "pants": Color("2f4a63"), "hat": "bork", "mustache": true,
				"beard": i == 1, "skin": [Color("d9a47a"), Color("cf9a70")][i]})
			g.set_meta("spk", "SPK_JANISSARY")
			kisiler.append(g)
			add_child(g)
		g.position = Vector3(sx * _ara, 0, 0)
		g.rotation = Vector3.ZERO
		g.set_meta("no_talk", true)
		g.set_meta("no_rally", true)
		g.set_meta("armed", true)
		var m := Node3D.new()
		m.name = "Mizrak%d" % i
		add_child(m)
		preload("res://scripts/combat/blades.gd").mizrak(m, -EL + 0.02, 2.6, 0.022)
		_mz.append(m)
	_diz()
	_tut(false)
	var b := StaticBody3D.new()
	b.set_meta("no_climb", true)
	_bar = CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(_ara * 2.0, 2.2, 0.16)
	_bar.shape = s
	_bar.position = Vector3(0, 1.1, 0.42)
	_bar.disabled = true
	b.add_child(_bar)
	add_child(b)


## Sapı tutan eller: dikken içteki tek el, çaprazken iki el
func _tut(cift: bool) -> void:
	_cift = cift
	for i in 2:
		var g := kisiler[i]
		if not is_instance_valid(g):
			continue
		if not g.is_node_ready():
			await g.ready
		var sx := -1.0 if i == 0 else 1.0
		Stage.grip_hold(g, _mz[i], [Vector3(0, 0.1, 0), Vector3(0, 0.62, 0)] if cift else [Vector3(0, 0.16, 0)], -1.0, 0.0, {"r": 0.022, "eksen": Vector3.UP,
			"normal": Vector3(0, 0, 1) if cift else Vector3(-sx, 0, 0)})


func _diz() -> void:
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		var e := smoothstep(0.0, 1.0, _capraz)
		# Dikken mızrak nöbetçinin iç yanında, dibi yerde; çaprazken göğsünün önünden yola uzanır (iki sap 6 cm arayla)
		_mz[i].position = Vector3(sx * lerpf(_ara - 0.36, _ara - 0.12, e), EL, lerpf(0.12, 0.40 + 0.06 * sx, e))
		_mz[i].rotation = Vector3(0, 0, sx * YATIK * e)


## Yol verilir: mızraklar dikilir, nöbetçiler başıyla selam verip geçeni izler
func ac(selam := true) -> void:
	if acik:
		return
	acik = true
	_hedef = 0.0
	if is_inside_tree() and not kisiler.is_empty() and is_instance_valid(kisiler[0]):
		Audio.sfx_at("zirh", kisiler[0], -1.0, 0.95)      # mızraklar dikilir
	if selam and is_inside_tree():
		for g in kisiler:
			if is_instance_valid(g):
				g.emote("nod")


func kapat() -> void:
	acik = false
	_gecti = false


## Mızrakları bu an çaprazlar (sahne için; oyuncu yaklaşmasa da)
func caprazla() -> void:
	_hedef = 1.0
	_bekle = 1.4


func _process(delta: float) -> void:
	if oyuncu == null or not is_instance_valid(oyuncu) or not oyuncu.is_inside_tree():
		return
	var p := to_local(oyuncu.global_position)
	var icinde := absf(p.x) < _yarim and absf(p.y) < 2.5
	var yakin := icinde and p.z < dur_m and p.z > -1.0
	_bekle = maxf(0.0, _bekle - delta)
	if not acik:
		if yakin and _hedef < 0.5:
			_hedef = 1.0
			_bekle = 1.4
			if _ayri:
				_ayri = false
				kez += 1
				durdurdu.emit(kez)
				Audio.sfx_at("zirh", kisiler[0], 1.5, 1.04)
				if soz.is_valid():
					soz.call(kez, kisiler[0] if p.x < 0.0 else kisiler[1])
		elif not yakin and _bekle <= 0.0 and (p.z > dur_m + 1.6 or not icinde):
			_hedef = 0.0
			_ayri = true
		if p.z > 0.6:
			_onde = true
		elif _onde and p.z < -0.6:
			_onde = false
			if absf(p.x) < _ara + YAN and absf(p.y) < 2.5:
				Audio.sfx_at("zirh", kisiler[0 if p.x < 0.0 else 1], 1.5, 1.09)
				dolasti.emit(kisiler[0 if p.x < 0.0 else 1])
	elif not _gecti and icinde and p.z < -1.2:
		_gecti = true
		gecti.emit()
	var u := Vector2(p.x, p.z).length()
	for g in kisiler:
		if is_instance_valid(g):
			g.look_target = oyuncu if u < 9.0 else null
	if absf(_capraz - _hedef) < 0.001:
		return
	if _hedef > 0.5 and not _cift:
		_tut(true)
	_capraz = move_toward(_capraz, _hedef, delta * (3.4 if _hedef > 0.5 else 2.0))
	if _capraz <= 0.001 and _cift:
		_tut(false)
	_diz()
	_bar.disabled = _capraz < 0.5
	if _hedef > 0.5 and _capraz >= 0.999:
		Audio.sfx_at("tahta_kilic", kisiler[0], -0.5, 1.21)

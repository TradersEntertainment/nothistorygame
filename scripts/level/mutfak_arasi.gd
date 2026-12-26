extends Node3D
## Bölüm 12 mutfak arası ("Mutfak · Bir saat sonra"): Sultan'ın mutfağa gönderdiği Tolga, Kadri'nin tezgâhında soğan doğrar.
## Eskiden üç söz siyah kart üstünde geçiyordu: oyuncu mutfağı da Kadri'yi de görmüyordu. Tezgâh otağın kapısının dışında, tahttan
## görünmeyen yanda kurulur; söz oyuncu doğrarken akar, sonra oyuncu otağa kendisi yürür.
##   await preload("res://scripts/level/mutfak_arasi.gd").oyna(self, hall)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const SOGAN := 5
const YER := Vector3(-5.6, 0, 15.0)

var hud: Hud
var player: Player
var kadri: Person
var kesilen := 0
var _kesiyor := false
var _sogan: Array[Node3D] = []
var _bicak: Node3D


## Kart ekrandayken çağrılır; oyuncu otağın kapısına doğru serbest kalınca döner
static func oyna(ch: Node, hall: Node3D) -> void:
	var m: Node3D = load("res://scripts/level/mutfak_arasi.gd").new()
	m.name = "MutfakArasi"
	m.set("hud", ch.get("hud"))
	m.set("player", ch.get("player"))
	hall.add_child(m)
	m.position = YER
	await m.call("_oyna")


func _ready() -> void:
	# Tezgâh: üç kalas, ayaklar, alt kuşak; Kadri'nin tahtası karşıda, Tolga'nınki önünde
	var ah := Color("8a6844")
	var l: Array = []
	for i in 3:
		l.append([Vector3(1.96, 0.05, 0.325), Vector3(0.02 * (i - 1), 0.85, 0.17 + i * 0.335), ah.darkened(0.06 * i), Vector3(0, 0.5 * (i - 1), 0)])
	for x: float in [-0.86, 0.86]:
		for z: float in [0.14, 0.86]:
			l.append([Vector3(0.09, 0.83, 0.09), Vector3(x, 0.415, z), ah.darkened(0.25)])
		l.append([Vector3(0.07, 0.08, 0.8), Vector3(x, 0.32, 0.5), ah.darkened(0.3)])
	Mutfak.kalaslar(self, l)
	Mutfak.kati(self, Vector3(1.96, 0.9, 1.0), Vector3(0, 0.45, 0.5))
	Mutfak.esya(self, "esya_kalas", Vector3(0, 0.875, 0.2), Vector3(0.5, 0.03, 0.28), 3.0, {"ana": "", "ton": Color(1.5, 1.3, 1.05)})
	Mutfak.esya(self, "esya_kalas", Vector3(0, 0.875, 0.73), Vector3(0.56, 0.03, 0.28), -4.0, {"ana": "", "ton": Color(1.5, 1.3, 1.05)})
	_halka(Vector3(-0.1, 0.9, 0.73), 7)
	for i in SOGAN:
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(-0.42 - 0.1 * (i % 3), 0.878 + (0.07 if i > 2 else 0.0), 0.14 + 0.11 * (i % 2) + (0.05 if i > 2 else 0.0))
		var b := Mutfak.Boya.new()
		Mutfak.sogan(b, Vector3.ZERO, i * 1.7, 1.15, Vector3(0.15 * (i % 2), 0, 0.12))
		b.kur(n, "Sogan")
		_sogan.append(n)
	Mutfak.ocak(self, Transform3D(Basis(), Vector3(2.5, 0, 1.7)))
	Mutfak.cuval(self, Vector3(-1.75, 0, 1.5), Vector3(0.62, 0.78, 0.6), 20.0)
	Mutfak.cuval(self, Vector3(-2.35, 0, 1.2), Vector3(0.58, 0.7, 0.58), 75.0)
	Mutfak.fici(self, Vector3(-2.1, 0, 0.35), 30.0, 1.0)
	kadri = Person.new({"face": "kadri", "coat": Color("f3efe4"), "pants": Color("6a5a48"), "hat": "cook", "mustache": true,
		"hair": Color("2a1e14"), "apron": Color("e8e2d4"), "skin": Color("d9a07a")})
	kadri.position = Vector3(0, 0, 1.35)
	kadri.rotation.y = PI
	kadri.scale = Vector3(1.12, 1.0, 1.12)
	kadri.set_meta("no_unclip", true)
	kadri.set_meta("spk", "SPK_KADRI")
	add_child(kadri)
	kadri.set_activity("chop")
	kadri.give_tool("cleaver", {"scale": 1.1})
	Props.interactable(self, "sogan", Vector3(1.5, 0.8, 0.8), Vector3(0, 1.0, 0.15))


## Halka doğranmış soğan (ordugâh mutfağındaki gibi ince beyaz halkalar)
func _halka(p: Vector3, n: int) -> void:
	var b := Mutfak.Boya.new()
	for k in n:
		var hr := 0.034 - absf(k - n * 0.5) * 0.003
		b.torna(Mutfak._xf(p + Vector3(k * 0.03, 0.004 * (k % 3), (k % 3 - 1) * 0.028), k * 0.9, 1.0, Vector3(0.12 * (k % 3), 0, 0.2)),
			[Vector2(hr * 0.45, 0.0), Vector2(hr, 0.0), Vector2(hr * 1.02, 0.006), Vector2(hr * 0.8, 0.0085), Vector2(hr * 0.62, 0.006), Vector2(hr * 0.45, 0.0075)],
			func(t: float, _a: float, g: float) -> Color: return Color("c9c0a4").lerp(Color("8f8650"), clampf(0.5 * float(t < 0.35) + g * 0.4, 0.0, 1.0)), 16)
	b.kur(self, "Dogranan")
	_isikla(self, true)


## Otağın dışındaki gün ışığı yalnız OtagDisi katmanını aydınlatır: tezgâh, Kadri ve oyuncunun elleri o katmana da girer
func _isikla(kok: Node, on: bool) -> void:
	for n in kok.find_children("*", "VisualInstance3D", true, false):
		if n is GeometryInstance3D:
			var g := n as GeometryInstance3D
			g.layers = g.layers | OtagDisi.KATMAN if on else g.layers & ~OtagDisi.KATMAN


func _oyna() -> void:
	player.global_position = to_global(Vector3(0.1, 0.05, -0.85))
	player.face(to_global(Vector3(0, 1.15, 0.75)))
	await get_tree().create_timer(0.6, false).timeout      # kişinin modeli gelsin
	_isikla(self, true)
	_isikla(player.camera, true)
	hud.clear_card()
	await hud.fade_to(0.0, 0.6)
	_isikla(self, true)
	player.focus_changed.connect(_odak)
	player.interacted.connect(_is)
	player.frozen = false
	_hedef()
	player.odak_yenile()
	await hud.soz_akisi([["SPK_KADRI", "D12_K_01"]], {"is": true})
	var t := 0.0
	while kesilen < SOGAN and t < 14.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	await hud.soz_akisi([["SPK_TOLGA", "D12_T_K_02"], ["SPK_KADRI", "D12_K_03", func(): kadri.emote("point")]], {"is": true})
	while _kesiyor:
		await get_tree().process_frame
	player.focus_changed.disconnect(_odak)
	player.interacted.disconnect(_is)
	hud.set_prompt("")
	hud.set_objective("")
	_isikla(player.camera, false)


func _hedef() -> void:
	if kesilen < SOGAN:
		hud.set_objective(tr("UI_OBJ12_SOGAN") % [kesilen, SOGAN], to_global(Vector3(0, 1.1, 0.2)))
	else:
		hud.set_objective("")


func _odak(id: String) -> void:
	hud.set_prompt(tr("UI_PROMPT12_SOGAN") if id == "sogan" and kesilen < SOGAN and not _kesiyor else "")


func _is(id: String) -> void:
	if id != "sogan" or _kesiyor or kesilen >= SOGAN:
		return
	_kesiyor = true
	hud.set_prompt("")
	var s := _sogan[SOGAN - 1 - kesilen]
	s.create_tween().tween_property(s, "position", Vector3(-0.08, 0.892, 0.2), 0.16)
	_bicak = Items.tool_model("knife")
	Props.strip_outlines(_bicak)
	player.camera.add_child(_bicak)
	_bicak.set_meta("transient", true)
	_isikla(_bicak, true)
	var tut := func(v: float) -> void:
		if is_instance_valid(_bicak):
			_bicak.position = Vector3(-0.1, lerpf(-0.36, -0.25, v), -0.5)
			_bicak.rotation = Vector3(0.12 + 0.3 * v, PI - 0.25, 0)
			player.sol_tut(_bicak.position, _bicak.basis.z)
	tut.call(1.0)
	await get_tree().create_timer(0.14, false).timeout
	for k in 3:
		var tw := create_tween()
		tw.tween_method(tut, 1.0, 0.0, 0.08).set_ease(Tween.EASE_IN)
		tw.tween_method(tut, 0.0, 1.0, 0.11)
		await get_tree().create_timer(0.08, false).timeout
		Audio.sfx("chop", -10.0, randf_range(1.2, 1.4))
		if k == 1:
			s.visible = false
			_halka(Vector3(0.0 + 0.045 * (kesilen % 3), 0.892 + 0.008 * kesilen, 0.16 + 0.04 * (kesilen % 2)), 5)
		await tw.finished
	kesilen += 1
	_bicak.queue_free()
	player.free_hold = Vector3.INF
	_kesiyor = false
	_hedef()
	player.odak_yenile()

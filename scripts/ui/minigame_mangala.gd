class_name MiniGameMangala
extends MiniGame
## Mangala (Kalah kuralları), Konstantinos'la: 6 çukur × 2, her çukurda 4 taş.
## Oyuncunun çukurları 0-5 (ön sıra, soldan sağa), hazinesi 6 (sağ); rakibinki 7-12 (arka sıra, sağdan sola), hazinesi 13 (sol).
## Son taş kendi hazinene düşerse bir daha oynarsın; kendi boş çukuruna düşerse karşıdakini de alırsın.
## Saray salonunda gerçek tahtada oynanır: imparator karşı taburede; taşlar avuçta gezip çukurlara tek tek düşer.
## 1-6, fare ya da yön tuşu + E ile çukur seç; seçili çukurun son taşının düşeceği yer halkayla görünür.

const SahneAc := preload("res://scripts/level/sahne_ac.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const TAS_GLB := "res://assets/models/g/esya/esya_mangala_tasi.glb"
const STONE_COLS := [Color("d9d2bd"), Color("8f7f9c"), Color("5f8f86"), Color("b98a3c"), Color("a4553f")]
const BOY := Vector3(0.43, 0.088, 1.17)          # tahta (modelin ekseninde: en, kalınlık, uzunluk)
## Tahta modelinin çukurları (kutusuna göre oran: uzunluk, en), dibi ve yarıçapı ölçülmüş
const CUKUR_U := [0.217, 0.317, 0.42, 0.524, 0.632, 0.741]
const CUKUR_V := [0.265, 0.735]
const HAZINE_U := [0.087, 0.907]
const DIP := 0.09
const TAS := 0.0155              # taşın yarıçapı
const ADIM := 0.19               # iki taşın düşmesi arası (sn)

var _b: Array[int] = []
var _turn := "player"          # player, ai, anim, over
var _ai_t := 0.0
var _msg := ""
var _glow: Array[float] = []   # taş düşen çukurlar kısa süre parlar
var _hover := -1
var _sec := 2
var _tus_ile := false
var _last_pit := -1
var _sonuc_t := 0.0
var _kazanma := 0
var _en_iyi := 0
var _bos_t := 0.0

# Dünya
var _pl: Player
var _pl_yer := Transform3D.IDENTITY
var _pl_otur := Vector3.ZERO      # oyunun oturttuğu yer
var _imp: Person
var _bak: Node3D
var _mm: MultiMesh
var _yer: Array[Vector3] = []  # çukur dipleri (kökün yerelinde)
var _cm := Transform3D.IDENTITY
var _t_cukur: Array[int] = []  # her taşın çukuru (-1: avuçta)
var _t_sira: Array[int] = []
var _t_poz: Array[Vector3] = []
var _t_hiz: Array[float] = []
var _t_bas: Array[Basis] = []
# Dağıtma: sıradaki işler [[tür, çukur, taş]]
var _isler: Array = []
var _is_t := 0.0
var _kim := "player"
var _avuc := Vector3.ZERO
var _avuc_h := Vector3.ZERO
var _tekrar := false
var _kazanc := 0


func _init() -> void:
	host_speaker = "SPK_EMPEROR"
	sahnede = true


func setup() -> void:
	alt_pay = 250.0      # hikâye konuşması tahtanın üstünü örtmesin
	_balon_kur()
	_sahne_yazi()
	heading(tr("MG_MAN_TITLE"))
	area.draw.connect(_draw_area)
	area.gui_input.connect(_on_area_input)
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	_sahne_kur()
	_basla()
	say("MG_MAN_E_OPEN")


func _basla() -> void:
	keys([["1–6", "MG_MAN_K_PIT"]])
	_b.clear()
	_glow.clear()
	for i in 14:
		_b.append(0 if i == 6 or i == 13 else 4)
		_glow.append(0.0)
	for i in 48:
		var p := i / 4
		_t_cukur[i] = p if p < 6 else p + 1
		_t_sira[i] = i % 4
		_t_hiz[i] = 0.0
		_t_poz[i] = _tas_yeri(i) + Vector3(0, 0.1 + 0.012 * (i % 7), 0)
	_isler.clear()
	_last_pit = -1
	_turn = "player"
	_msg = tr("MG_MAN_YOUR_TURN")
	Audio.sfx("esya_koy", -8.5, 0.93)
	_update_status()


func _update_status() -> void:
	status(tr("MG_MAN_SCORE") % [_adet(6), _adet(13)])


func _adet(p: int) -> int:
	return _t_cukur.count(p)


# ---------------------------------------------------------------- dünya

func _sahne_kur() -> void:
	_pl = get_tree().get_first_node_in_group("player") as Player
	var ev: Node = _pl.get_parent()
	_kok = Node3D.new()
	_kok.name = "MangalaOyunu"
	ev.add_child(_kok)
	var masa: Node3D = null
	for b in get_tree().get_nodes_in_group("interact_govde"):
		if str(b.get_meta("interact_id", "")) == "mg:mangala" and (b as Node3D).is_visible_in_tree():
			masa = b as Node3D
	if masa:
		var xf := (masa.get_parent() as Node3D).global_transform.orthonormalized()
		xf.origin = masa.global_position - xf.basis.y * 0.8
		_kok.global_transform = xf
	else:
		_kok.global_transform = Transform3D(Basis(Vector3.UP, _pl.global_rotation.y), _pl.global_position + _pl.global_basis * Vector3(0, 0, -0.95))
	_hud_sus(get_tree().get_first_node_in_group("hud"))
	# Tahta: masadaki eski küçük tahtanın üstünü örter
	var th := Mutfak.esya(_kok, "esya_mangala", Vector3(0, 0.757, 0), BOY, 90.0)
	_cukur_yerleri(th)
	# Taşlar: tek çoklu ağ, her taş kendi renginde
	var ag: Mesh = null
	var et: Node = SahneAc.ornek(TAS_GLB)
	for c in et.find_children("*", "MeshInstance3D", true, false):
		ag = (c as MeshInstance3D).mesh
	if et is MeshInstance3D:
		ag = (et as MeshInstance3D).mesh
	et.free()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = ag
	_mm.instance_count = 48
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.set_meta("no_bake", true)
	mi.set_meta("birlik_yok", true)
	mi.custom_aabb = AABB(Vector3(-0.8, 0.6, -0.5), Vector3(1.6, 0.8, 1.0))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.35
	m.metallic_specular = 0.6
	mi.material_override = m
	_kok.add_child(mi)
	var rn := RandomNumberGenerator.new()
	rn.seed = 1453
	for i in 48:
		_mm.set_instance_color(i, (STONE_COLS[i % 5] as Color).lightened(rn.randf_range(-0.08, 0.14)))
		_t_cukur.append(0)
		_t_sira.append(0)
		_t_poz.append(Vector3.ZERO)
		_t_hiz.append(0.0)
		_t_bas.append(Basis.from_euler(Vector3(rn.randf_range(-0.35, 0.35), rn.randf() * TAU, rn.randf_range(-0.35, 0.35))).scaled(Vector3.ONE * TAS * 2.0 * rn.randf_range(0.88, 1.08)))
	# İmparator karşıda, minderli taburede (asıl kişi oyun süresince görünmez)
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var asil: Node3D = hud.find_speaker("SPK_EMPEROR") if hud else null
	for n in get_tree().get_nodes_in_group("persons"):
		if n is Person and (n as Person).face_id == "emperor" and (n as Node3D).is_visible_in_tree():
			asil = n
	var p := {"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "stemma", "face": "emperor", "beard": true, "mustache": true, "hair": Color("6a6a6a"), "robe": Color("5a2a6a")}
	if asil is Person and not (asil as Person).gderi_p.is_empty():
		p = (asil as Person).gderi_p
	if asil:
		_gizle(asil)
	_tabure(Vector3(0, 0, -0.82), Color("5a2a6a"))
	_imp = Person.new(p)
	_imp.set_meta("no_talk", true)
	_imp.set_meta("no_unclip", true)
	_imp.position = Vector3(0, 0, -0.8)
	_kok.add_child(_imp)
	_imp.set_activity("sit")
	_bak = Node3D.new()
	_bak.position = Vector3(0, 0.95, 0.1)
	_kok.add_child(_bak)
	# Oyuncu ön taburede: göz oturma yüksekliğinde, tahtaya eğik
	_pl_yer = _pl.global_transform
	_pl.global_position = _kok.global_transform * Vector3(0, 0, 0.98)
	_pl.velocity = Vector3.ZERO
	_pl_otur = _pl.global_position
	_pl.eye_height = 1.42
	_avuc = _yer[2] + Vector3(0, 0.2, 0)


## Tahtanın çukurları modelin kendi kutusundan: oran → kökün yereli. Ön sıra oyuncunun, x'e göre dizilir
func _cukur_yerleri(th: Node3D) -> void:
	_yer.resize(14)
	var kutu := AABB(Vector3(-0.5 * BOY.x, 0, -0.5 * BOY.z), BOY)
	var xf := _kok.global_transform.affine_inverse() * (th.global_transform.orthonormalized() if th else _kok.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.757, 0)))
	var on: Array = []
	var arka: Array = []
	for u: float in CUKUR_U:
		for v: float in CUKUR_V:
			var q := xf * (kutu.position + Vector3(v, DIP, u) * kutu.size)
			(on if q.z > 0.0 else arka).append(q)
	var h: Array = []
	for u: float in HAZINE_U:
		h.append(xf * (kutu.position + Vector3(0.5, 0.05, u) * kutu.size))
	for l: Array in [on, arka, h]:
		l.sort_custom(func(a, b): return a.x < b.x)
	for i in 6:
		_yer[i] = on[i]
		_yer[12 - i] = arka[i]
	_yer[13] = h[0]
	_yer[6] = h[1]


func _tabure(p: Vector3, renk: Color) -> void:
	Mutfak.direkler(_kok, [[p + Vector3(-0.17, -0.02, -0.15), p + Vector3(-0.13, 0.37, -0.12), 0.028], [p + Vector3(0.17, -0.02, -0.15), p + Vector3(0.13, 0.37, -0.12), 0.028],
		[p + Vector3(-0.17, -0.02, 0.15), p + Vector3(-0.13, 0.37, 0.12), 0.028], [p + Vector3(0.17, -0.02, 0.15), p + Vector3(0.13, 0.37, 0.12), 0.028]], Color("5a3a22"), 9)
	var b := Mutfak.Boya.new()
	b.torna(Transform3D(Basis.IDENTITY, p), [Vector2(0.0, 0.34), Vector2(0.21, 0.345), Vector2(0.215, 0.375), Vector2(0.2, 0.385), Vector2(0.225, 0.405), Vector2(0.23, 0.43), Vector2(0.2, 0.46), Vector2(0.1, 0.472), Vector2(0.0, 0.474)],
		func(t: float, _a: float, g: float) -> Color: return (Color("6a4528") if t < 0.36 else renk).lightened(0.06 * g), 30, 0.01)
	b.kur(_kok, "Tabure")


## Taşın çukurdaki yeri: dipten başlayıp halka halka üst üste (sayı değişse de öbür taşlar kımıldamaz)
func _tas_yeri(i: int) -> Vector3:
	var p := _t_cukur[i]
	var k := _t_sira[i]
	var hz := p == 6 or p == 13
	var kat := 11 if hz else 5
	var kk := k % kat
	var a := k * 2.399 + p * 1.7
	var r := sqrt((kk + 0.35) / kat)
	var rx := 0.03 if hz else 0.031
	var rz := 0.115 if hz else 0.034
	var d := Vector3(cos(a) * r * rx, 0, sin(a) * r * rz)
	d.y = 0.007 + (k / kat) * 0.0115 + r * r * 0.012
	return _yer[p] + d


func _dunya(delta: float) -> void:
	_isle(delta)
	_avuc = _avuc.lerp(_avuc_h, 1.0 - exp(-delta * 16.0))
	var el := 0
	for i in 48:
		if _t_cukur[i] < 0:
			var a := el * 2.4
			var h := _avuc + Vector3(cos(a) * 0.017 * sqrt(el + 0.3), (el % 3) * 0.009 - 0.02, sin(a) * 0.017 * sqrt(el + 0.3))
			_t_poz[i] = _t_poz[i].lerp(h, 1.0 - exp(-delta * 22.0))
			_t_hiz[i] = 0.0
			el += 1
			continue
		var h := _tas_yeri(i)
		var y := _t_poz[i]
		if y.y > h.y + 0.001:
			_t_hiz[i] -= 7.0 * delta
			y.y += _t_hiz[i] * delta
			if y.y <= h.y:
				y.y = h.y
				_t_hiz[i] = -_t_hiz[i] * 0.28 if _t_hiz[i] < -0.35 else 0.0      # küçük sekme
				if _t_hiz[i] > 0.0:
					y.y += 0.0015
		else:
			y.y = move_toward(y.y, h.y, delta * 0.4)
		y.x = lerpf(y.x, h.x, 1.0 - exp(-delta * 14.0))
		y.z = lerpf(y.z, h.z, 1.0 - exp(-delta * 14.0))
		_t_poz[i] = y
	for i in 48:
		_mm.set_instance_transform(i, Transform3D(_t_bas[i], _t_poz[i]))
	# Eller: oyuncunun sağ yumruğu seçili çukurun ya da avuçtaki taşların üstünde; imparatorun eli kendi hamlesinde
	var cam := _pl.camera
	_pl.camera.fov = 50.0
	_pl.face(_kok.global_transform * Vector3(0, 0.93, -0.36))
	var hedef := _yer[_sec if _hover < 0 else _hover] + Vector3(0.05, 0.19, 0.1)
	if _turn == "anim" and _kim == "player":
		hedef = _avuc + Vector3(0.035, 0.06, 0.055)
	elif _turn != "player":
		hedef = Vector3(0.42, 0.78, 0.42)
	var c := cam.global_transform.affine_inverse() * (_kok.global_transform * hedef)
	c *= 0.7 / maxf(-c.z, 0.2)
	_pl.iki_tut(Vector3(-0.34, -0.4, -0.5), Vector3.ZERO, c, Vector3.ZERO)
	if _imp and _turn == "anim" and _kim == "ai":
		_imp._uzan_hedef = _kok.global_transform * (_avuc + Vector3(0, 0.05, -0.03))
	_konusma_t -= delta
	_balon_yer(_imp, _turn == "over")
	if _imp:
		_imp.look_target = _pl if _imp.talking or _turn == "over" else _bak


## Avuçtaki taşların işleri sırayla: "al" çukurdakileri avuca toplar, "git" gider, "birak" bir taş düşürür, "topla" hepsini bırakır
func _isle(delta: float) -> void:
	if _isler.is_empty():
		return
	_is_t -= delta
	if _is_t > 0.0:
		return
	var s: Array = _isler.pop_front()
	var p: int = s[1]
	_avuc_h = _yer[p] + Vector3(0, 0.12, 0)
	match s[0]:
		"al":
			for i in 48:
				if _t_cukur[i] == p:
					_t_cukur[i] = -1
			Audio.sfx("cloth", -12.0, 1.5)
			_is_t = 0.3
		"git":
			_is_t = 0.16
		"birak":
			var i := _t_cukur.find(-1)
			if i >= 0:
				_t_sira[i] = _adet(p)
				_t_cukur[i] = p
				_t_hiz[i] = -0.2
			_glow[p] = 1.0
			_avuc_h.y -= 0.03
			var n: int = s[2]
			Audio.sfx("tas_kucuk", -7.5 if _kim == "player" else -10.5, lerpf(1.0, (1.1 if p == 6 or p == 13 else 0.92) + n * 0.045, 0.35))
			_is_t = ADIM
			_update_status()
		"topla":
			var k := 0
			for i in 48:
				if _t_cukur[i] < 0:
					_t_sira[i] = _adet(p)
					_t_cukur[i] = p
					_t_hiz[i] = -0.1 - 0.05 * k
					k += 1
			_glow[p] = 1.0
			Audio.sfx("tas_kucuk", -4.5, 1.14)
			Audio.sfx("ui_select", -10.0, 1.3)
			_is_t = 0.35
			_update_status()
	if _isler.is_empty():
		_hamle_bitti.call_deferred()


# ---------------------------------------------------------------- girdi

func _pit_ekran(i: int) -> Vector2:
	return _pl.camera.unproject_position(_kok.global_transform * (_yer[i] + Vector3(0, 0.075, 0)))


func _pit_bul(p: Vector2) -> int:
	var en := -1
	var d := area.size.y * 0.075
	for i in 6:
		var u := (_pit_ekran(i) - p).length()
		if u < d:
			d = u
			en = i
	return en


func _on_area_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = _pit_bul(event.position)
		if _hover >= 0 and _hover != _sec:
			_sec = _hover
			if _turn == "player":
				Audio.sfx("ui_select", -24.0, 1.4)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _turn == "over":
			if _sonuc_t > 1.0:
				_kapat()
			return
		if _turn == "player":
			var i := _pit_bul(event.position)
			if i >= 0:
				_player_move(i)


func _process(delta: float) -> void:
	if _kok == null:
		return
	for i in 14:
		_glow[i] = maxf(0.0, _glow[i] - delta * 1.8)
	_bos_t = maxf(0.0, _bos_t - delta)
	area.queue_redraw()
	_hud_sus(get_tree().get_first_node_in_group("hud"))
	_dunya(delta)
	if _turn == "over":
		_sonuc_t += delta
		if _sonuc_t > 0.7:
			if Input.is_action_just_pressed("choice_1"):
				_basla()
			elif Input.is_action_just_pressed("advance"):
				_kapat()
		return
	if _turn == "player":
		for e: Array in [["move_left", -1], ["move_right", 1]]:
			if Input.is_action_just_pressed(e[0]):
				_sec = wrapi(_sec + int(e[1]), 0, 6)
				_hover = -1
				Audio.sfx("ui_select", -20.0, 1.3)
		for i in 6:
			if Input.is_action_just_pressed("choice_%d" % (i + 1)):
				_sec = i
				_player_move(i)
				return
		if Input.is_action_just_pressed("advance") and _time > 0.6:
			_player_move(_sec)
	elif _turn == "ai":
		_ai_t -= delta
		if _ai_t <= 0.0:
			_ai_move()


## Hamleyi kurallara göre uygular ve taşların yolunu sıraya dizer
func _hamle(i: int, oyuncu: bool) -> void:
	_kim = "player" if oyuncu else "ai"
	var once := _b.duplicate()
	var hz := 6 if oyuncu else 13
	_tekrar = _sow(_b, i, oyuncu)
	_kazanc = _b[hz] - int(once[hz])
	_last_pit = i
	_turn = "anim"
	_is_t = 0.0
	_isler = [["al", i, 0]]
	var n: int = once[i]
	var p := i
	for k in n:
		p = (p + 1) % 14
		if p == (13 if oyuncu else 6):
			p = (p + 1) % 14
		_isler.append(["birak", p, k])
	# Boş çukura düşen son taş: karşıdakilerle birlikte hazineye
	var benim := (p <= 5) if oyuncu else (p >= 7 and p <= 12)
	if benim and _b[p] == 0:
		_isler.append_array([["git", p, 0], ["al", p, 0], ["git", 12 - p, 0], ["al", 12 - p, 0], ["git", hz, 0], ["topla", hz, 0]])
	if not oyuncu and _imp and _imp.rig:
		var sure := 0.35
		for s: Array in _isler:
			sure += {"al": 0.3, "git": 0.16, "birak": ADIM, "topla": 0.35}[s[0]]
		_avuc = _yer[i] + Vector3(0, 0.16, -0.1)
		_imp.reach_to(_kok.global_transform * (_yer[i] + Vector3(0, 0.16, 0)), sure)


func _player_move(i: int) -> void:
	if _b[i] == 0:
		_msg = tr("MG_MAN_EMPTY")
		_bos_t = 0.35
		Audio.sfx("ui_confirm", -16.0, 0.6)
		return
	_msg = ""
	_hamle(i, true)


func _ai_move() -> void:
	var best := -1
	var best_v := -999.0
	for i in range(7, 13):
		if _b[i] == 0:
			continue
		var sim := _b.duplicate()
		var again := _sow(sim, i, false)
		var v := float(sim[13] - sim[6]) + (3.0 if again else 0.0) + randf() * 0.5
		if v > best_v:
			best_v = v
			best = i
	_hamle(best, false)


func _hamle_bitti() -> void:
	if _turn != "anim":
		return
	var oyuncu := _kim == "player"
	if _kazanc >= 4 and not _tekrar:
		if oyuncu:
			say("MG_MAN_E_OUCH_%d" % (1 + randi() % 3))
			big("+%d" % _kazanc, C_GOLD)
			Fx.trauma(0.12)
			_imp.emote("facepalm")
		else:
			say("MG_MAN_E_CAPTURE_%d" % (1 + randi() % 3))
			big("−%d" % _kazanc, C_RED)
	if _check_end():
		return
	if oyuncu:
		if _tekrar:
			_turn = "player"
			_msg = tr("MG_MAN_AGAIN")
			big("MG_MAN_BIG_AGAIN", C_ACCENT)
			Audio.sfx("ui_select", -8.0, 1.5)
		else:
			_turn = "ai"
			_ai_t = 0.75
			_msg = tr("MG_MAN_AI_THINK")
	elif _tekrar:
		_turn = "ai"
		_ai_t = 0.6
		_msg = tr("MG_MAN_AI_AGAIN")
	else:
		_turn = "player"
		_msg = tr("MG_MAN_YOUR_TURN")


## Taşları dağıtır. Dönüş: son taş kendi hazinesine düştü mü (bir daha oynar).
static func _sow(b: Array, pit: int, player: bool) -> bool:
	var n: int = b[pit]
	b[pit] = 0
	var i := pit
	var skip := 13 if player else 6
	while n > 0:
		i = (i + 1) % 14
		if i == skip:
			continue
		b[i] += 1
		n -= 1
	var store := 6 if player else 13
	if i == store:
		return true
	var mine := (i >= 0 and i <= 5) if player else (i >= 7 and i <= 12)
	if mine and b[i] == 1 and b[12 - i] > 0:
		b[store] += b[12 - i] + 1
		b[12 - i] = 0
		b[i] = 0
	return false


func _check_end() -> bool:
	var p := 0
	var a := 0
	for i in 6:
		p += _b[i]
		a += _b[12 - i]
	if p > 0 and a > 0:
		return false
	for i in 6:
		_b[6] += _b[i]
		_b[i] = 0
		_b[13] += _b[12 - i]
		_b[12 - i] = 0
	for i in 48:      # kalan taşlar sahibinin hazinesine kayar
		var c := _t_cukur[i]
		if c != 6 and c != 13:
			var h := 6 if c <= 5 else 13
			_t_sira[i] = _adet(h)
			_t_cukur[i] = h
			_t_poz[i].y += 0.05
	Audio.sfx("tas_kucuk", -7.0, 0.93)
	_turn = "over"
	_sonuc_t = 0.0
	_msg = ""
	_update_status()
	_en_iyi = maxi(_en_iyi, _b[6])
	if _b[6] > _b[13]:
		_kazanma += 1
		say("MG_MAN_E_WIN")
		_imp.emote("nod")
	elif _b[6] < _b[13]:
		say("MG_MAN_E_LOSE")
	keys([["E", "MG_CONTINUE"], ["1", "UI_TUT_ILKATIS_D"]])
	Audio.sfx("stamp", -6.0)
	return true


func _simdiye_dek() -> Array:
	return [_en_iyi, _kazanma > 0]


func _kapat() -> void:
	_sahne_topla()
	finish(_en_iyi, _kazanma > 0)


func _sahne_topla() -> void:
	if _kok and is_instance_valid(_pl):
		_pl.release_both()
		_pl.eye_height = _pl.eye_rest
		if _pl.global_position.distance_to(_pl_otur) < 2.5:      # bölüm oyuncuyu bu arada başka yere aldıysa geri çekilmez (eski sahnede kilitleniyordu)
			_pl.global_position = _pl_yer.origin
		_pl.camera.fov = float(GameState.settings.get("fov", 72.0))
	super()


# ---------------------------------------------------------------- çizim

## Çukurun ağzı ekranda: köşeleri tahtanın yüzünde duran halka
func _halka(i: int, buyut: float, col: Color, kal: float) -> void:
	var hz := i == 6 or i == 13
	var pts := PackedVector2Array()
	for k in 41:
		var a := TAU * k / 40.0
		var q := _yer[i] + Vector3(cos(a) * (0.052 + buyut), 0.083, sin(a) * ((0.15 if hz else 0.057) + buyut))
		pts.append(_pl.camera.unproject_position(_kok.global_transform * q))
	area.draw_polyline(pts, Color(0, 0, 0, 0.45 * col.a), kal + 3.0, true)
	area.draw_polyline(pts, col, kal, true)


func _draw_area() -> void:
	if _kok == null:
		return
	var s := area.size
	var f := ThemeDB.fallback_font
	var tf := title_font if title_font else f
	_kenar_golge()
	for i in 14:
		if _glow[i] > 0.0:
			_halka(i, 0.004 + 0.012 * (1.0 - _glow[i]), Color(C_GOLD, _glow[i]), 3.0)
	if _turn == "player":
		var c := C_CREAM if _bos_t <= 0.0 else Color("ff7a5a")
		_halka(_sec, 0.004 + 0.003 * sin(_time * 5.0), c, 3.5)
		# Son taşın düşeceği yer: hazinem → bir daha (yeşil), boş çukurum → karşıdakini alırım (altın)
		if _b[_sec] > 0:
			var sim := _b.duplicate()
			var tekrar := _sow(sim, _sec, true)
			var p := _sec
			for k in _b[_sec]:
				p = (p + 1) % 14
				if p == 13:
					p = 0
			var al: bool = not tekrar and p <= 5 and int(sim[p]) == 0
			var hc := C_ACCENT if tekrar else (C_GOLD if al else Color(C_CREAM, 0.55))
			_halka(p, 0.009 + 0.004 * sin(_time * 5.0), hc, 2.5)
			if al:
				_halka(12 - p, 0.009 + 0.004 * sin(_time * 5.0), hc, 2.5)
	# Sayılar ve tuşlar
	for i in 14:
		var e := _pit_ekran(i)
		var hz := i == 6 or i == 13
		var n := _adet(i)
		if hz:
			var u := _pl.camera.unproject_position(_kok.global_transform * (_yer[i] + Vector3(0, 0.08, -0.215)))
			_yazi(tf, u + Vector2(-60, -4), str(n), 38, C_ACCENT if i == 6 else Color("d9a8ff"), 120.0)
		elif i <= 5:
			var u := _pl.camera.unproject_position(_kok.global_transform * (_yer[i] + Vector3(0, 0.03, 0.155)))
			_rozet(u + Vector2(0, -46), str(i + 1), C_FRAME if _b[i] > 0 else Color(0.5, 0.45, 0.4), 0.8 if i == _sec and _turn == "player" else 0.0, 34.0)
			_yazi(f, e + Vector2(26, 26), str(n), 21, C_CREAM if n > 0 else Color(1, 1, 1, 0.45), 40.0, HORIZONTAL_ALIGNMENT_LEFT)
		else:
			_yazi(f, e + Vector2(18, 22), str(n), 18, Color(C_CREAM, 0.85) if n > 0 else Color(1, 1, 1, 0.4), 40.0, HORIZONTAL_ALIGNMENT_LEFT)
	if _turn == "over":
		var fark := _b[6] - _b[13]
		var ad := tr("MG_MAN_BIG_WIN" if fark > 0 else ("MG_MAN_BIG_LOSE" if fark < 0 else "MG_MAN_BIG_DRAW"))
		sonuc_karti(f, tf, _sonuc_t, ad, "%d : %d" % [_b[6], _b[13]], fark > 0, 3 if fark >= 12 else (2 if fark > 0 else (1 if fark == 0 else 0)), tr("MG_MAN_SCORE") % [_b[6], _b[13]])
	elif _msg != "":
		_yazi(tf, Vector2(s.x * 0.5 - 400, s.y - 12), _msg, 22, C_ACCENT if _turn == "player" else Color("d9a8ff"), 800.0)

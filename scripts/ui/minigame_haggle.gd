class_name MiniGameHaggle
extends MiniGame
## Pazarlık. Satıcılar:
##   wine   Galata şarapçısı: bir fıçı şarap; sabırsız, ucuz başlar.
##   double Galata'nın çifte tüccarı: "iki tarafa da" barut; sabırlı, pahalı başlar.
##   urban  Urban (ordugâh, topçu alanı): hatıra gülle; çok pahalı, düşük teklife patlar ama övgüye bayılır.
##   niko   Niko (Bizans, kançılarya önü): kuzeninin kayığı bir günlüğüne; çok sabırlı ama inatçı.
## Dünyanın içinde, satıcının yüzüne karşı oynanır (ayrı ekran yok): fiyat üstteki cetvelde yeşil hedefe doğru iner, sabır
## fitili yanar, satıcı her teklife yüzüyle ve eliyle karşılık verir.
## 1 düşük teklif, 2 makul teklif, 3 fiyatı kabul, 4 tatlı dil (sabır kazandırır, en fazla iki kez); kartlara tıklanabilir.
## Satıcının sabrı (fitil) biterse pazarlık biter. Fiyat ilk fiyatın %60'ına ya da altına inerse kazanılır.

const M := {
	"wine": {"spk": "SPK_WINE", "start": 40, "low": 34.0, "fair": 12.0, "sweet": 22.0, "floor": [0.45, 0.55], "scene": "galata", "goods": "barrel"},
	"double": {"spk": "SPK_DOUBLE", "start": 60, "low": 20.0, "fair": 8.0, "sweet": 22.0, "floor": [0.45, 0.55], "scene": "galata", "goods": "keg"},
	"urban": {"spk": "SPK_URBAN", "start": 90, "low": 45.0, "fair": 14.0, "sweet": 38.0, "floor": [0.42, 0.52], "scene": "foundry", "goods": "ball"},
	"niko": {"spk": "SPK_NIKO", "start": 50, "low": 16.0, "fair": 6.0, "sweet": 16.0, "floor": [0.5, 0.58], "scene": "harbor", "goods": "boat"},
}
const TEPKI := {"LOW": ["facepalm", "shrug"], "FAIR": ["think", "nod"], "SWEET": ["laugh", "bow"], "NOSWEET": ["shrug"], "WIN": ["facepalm"], "DEAL": ["nod"], "LOSE": ["point"]}
const CARD_KEYS := ["MG_HAG_C_LOW", "MG_HAG_C_FAIR", "MG_HAG_C_ACCEPT", "MG_HAG_C_SWEET"]

var merchant := "wine"
var _cfg: Dictionary
var _start := 40
var _ask := 40.0
var _floor := 20.0
var _patience := 100.0
var _sweet := 2
var _round := 0
var _over := false
var _deal := false
var _cards: Array[Rect2] = []
var _hover := -1
var _sign_bump := 0.0
var _result_key := ""
var _teklif := -1.0        # oyuncunun son teklifi (cetvelde işaret)
var _teklif_t := 0.0
var _ask_g := 40.0         # görünen fiyat ve sabır (yumuşak iner)
var _sabir_g := 100.0
var _sabir_f := 0.0        # fitil parlaması
var _bitis_t := 0.0
var _en_iyi := 0
var _kazandi := false
var _bas_t: Array[float] = [0.0, 0.0, 0.0, 0.0]

# Dünya
var _pl: Player
var _pl_yer := Transform3D.IDENTITY
var _pl_otur := Vector3.ZERO      # oyunun oturttuğu yer
var _kisi: Person
var _kisi_bak: Node3D
var _kopya := false
var _uzak := 1.9
var _fov := 50.0
var _yaklas := 0.0


func _init() -> void:
	host_speaker = "SPK_WINE"
	sahnede = true
	alt_pay = 196.0


func setup() -> void:
	_cfg = M.get(merchant, M["wine"])
	host_speaker = _cfg["spk"]
	_start = _cfg["start"]
	_balon_kur()
	_sahne_yazi()
	heading(tr("MG_HAG_TITLE_" + merchant.to_upper()))
	area.draw.connect(_draw_area)
	area.gui_input.connect(_on_input)
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	_sahne_kur()
	_basla()


func _basla() -> void:
	_ask = float(_start)
	_floor = _start * randf_range(_cfg["floor"][0], _cfg["floor"][1])
	_patience = 100.0
	_sweet = 2
	_round = 0
	_over = false
	_deal = false
	_teklif = -1.0
	_result_key = ""
	say("MG_HAG_%s_OPEN" % merchant.to_upper())
	keys([])
	_refresh()


func _refresh() -> void:
	status(tr("MG_HAG_ROUND") % [mini(_round + 1, 7), int(_start * 0.6)])


# ---------------------------------------------------------------- dünya

func _sahne_kur() -> void:
	_pl = get_tree().get_first_node_in_group("player") as Player
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	_kok = Node3D.new()
	_kok.name = "PazarlikOyunu"
	_pl.get_parent().add_child(_kok)
	_hud_sus(hud)
	var nokta := _pl.global_position
	var yuz := Vector3.BACK
	for b in get_tree().get_nodes_in_group("interact_govde"):
		if str(b.get_meta("interact_id", "")) == "mg:haggle_" + merchant and (b as Node3D).is_visible_in_tree():
			nokta = (b as Node3D).global_position
			yuz = ((b as Node3D).get_parent() as Node3D).global_basis.z.normalized()
	_kisi = hud.find_speaker(host_speaker) as Person if hud else null
	# Satıcı tezgâhının başında değilse (Urban ocağında çekiç sallıyor) tezgâhına gelir; işi bozulmasın diye kopyası
	if _kisi == null or _kisi.global_position.distance_to(nokta) > 5.0:
		var p := _kisi.gderi_p if _kisi else {"coat": Color("7a5a38"), "pants": Color("3a2a1e"), "hat": "turban", "mustache": true, "beard": true}
		var olcek := _kisi.scale if _kisi else Vector3.ONE
		if _kisi:
			_gizle(_kisi)
		_kisi = Person.new(p)
		_kisi.set_meta("spk", host_speaker)
		_kisi.set_meta("no_talk", true)
		_kisi.scale = olcek
		_kok.add_child(_kisi)
		_kopya = true
		var yan := yuz.cross(Vector3.UP).normalized() * -1.35
		_kisi.global_position = _zemin(nokta + yan)
		_kisi.face_toward(nokta + yan + yuz * 3.0)
	_kisi_bak = _kisi.look_target
	_pl_yer = _pl.global_transform
	var yer := _yer_sec(_kisi.global_position, (_kisi.global_basis.z * Vector3(1, 0, 1)).normalized())
	_pl.global_position = yer
	_pl.velocity = Vector3.ZERO
	_pl_otur = _pl.global_position
	_uzak = maxf(1.2, Vector2(yer.x - _kisi.global_position.x, yer.z - _kisi.global_position.z).length())
	_fov = clampf(rad_to_deg(2.0 * atan(0.88 / _uzak)), 30.0, 54.0)
	_kisi.look_target = _pl
	_el_indir(_pl)


func _isin(a: Vector3, b: Vector3) -> Dictionary:
	return _pl.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [_pl.get_rid()]))


func _zemin(p: Vector3) -> Vector3:
	var h := _isin(p + Vector3(0, 1.0, 0), p + Vector3(0, -2.5, 0))
	return h["position"] if not h.is_empty() else Vector3(p.x, _pl.global_position.y, p.z)


## Oyuncunun duracağı yer: satıcının önünde, boş ve yüzünü açık gören en yakın nokta
func _yer_sec(m: Vector3, on: Vector3) -> Vector3:
	var uzay := _pl.get_world_3d().direct_space_state
	var kp := CapsuleShape3D.new()
	kp.radius = 0.28
	kp.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = kp
	q.collision_mask = 1
	q.exclude = [_pl.get_rid()]
	var en := INF
	var yer := _pl.global_position
	for d: float in [1.7, 1.95, 2.25, 2.6, 3.0]:
		for a: float in [0.0, 18.0, -18.0, 38.0, -38.0, 62.0, -62.0]:
			var p := _zemin(m + on.rotated(Vector3.UP, deg_to_rad(a)) * d)
			var bedel := absf(d - 1.8) * 1.6 + absf(a) / 45.0
			if absf(p.y - m.y) > 0.6:
				bedel += 8.0
			q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0))
			if not uzay.intersect_shape(q, 1).is_empty():
				bedel += 3.0
			for h: float in [1.5, 1.15]:
				var bas := m + Vector3(0, h, 0)
				var v := _isin(p + Vector3(0, 1.62, 0), bas)
				if not v.is_empty() and (v["position"] as Vector3).distance_to(bas) > 0.5:
					bedel += 5.0 if h > 1.3 else 1.0
			if bedel < en:
				en = bedel
				yer = p
	return yer


func _sahne_topla() -> void:
	if _kok and is_instance_valid(_pl):
		_el_kaldir(_pl)
		if _pl.global_position.distance_to(_pl_otur) < 2.5:      # bölüm oyuncuyu bu arada başka yere aldıysa geri çekilmez (eski sahnede kilitleniyordu)
			_pl.global_position = _pl_yer.origin
		_pl.camera.fov = float(GameState.settings.get("fov", 72.0))
		if is_instance_valid(_kisi) and not _kopya:
			_kisi.look_target = _kisi_bak
			_kisi.talking = false
	super()


# ---------------------------------------------------------------- girdi ve kurallar

func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var eski := _hover
		_hover = -1
		for i in _cards.size():
			if _cards[i].has_point(e.position):
				_hover = i
		if _hover >= 0 and _hover != eski and not _over:
			Audio.sfx("ui_select", -24.0, 1.3)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _over:
			if _bitis_t > 1.0:
				_finish_now()
			return
		for i in _cards.size():
			if _cards[i].has_point(e.position):
				_act(i)
				return


func _process(delta: float) -> void:
	if _kok == null:
		return
	_sign_bump = maxf(0.0, _sign_bump - delta * 2.2)
	_sabir_f = maxf(0.0, _sabir_f - delta * 1.5)
	_teklif_t += delta
	_yaklas = maxf(0.0, _yaklas - delta * 1.6)
	for i in 4:
		_bas_t[i] = maxf(0.0, _bas_t[i] - delta * 5.0)
	_ask_g = lerpf(_ask_g, _ask, 1.0 - exp(-delta * 5.0))
	_sabir_g = lerpf(_sabir_g, _patience, 1.0 - exp(-delta * 6.0))
	area.queue_redraw()
	_hud_sus(get_tree().get_first_node_in_group("hud"))
	if is_instance_valid(_kisi):
		_pl.face(_kisi.global_position + Vector3(0, 1.33 * _kisi.scale.y, 0))
	_pl.camera.fov = _fov - 5.0 * smoothstep(0.0, 1.0, _yaklas) * float(GameState.settings.get("fx", 1.0))
	_konusma_t -= delta
	_balon_yer(_kisi, _over)
	if _over:
		_bitis_t += delta
		if _bitis_t > 0.7:
			if Input.is_action_just_pressed("choice_1"):
				_basla()
			elif Input.is_action_just_pressed("advance"):
				_finish_now()
		return
	for i in 4:
		if Input.is_action_just_pressed("choice_%d" % (i + 1)):
			_act(i)
			return


func _simdiye_dek() -> Array:
	return [_en_iyi, _kazandi]


func _finish_now() -> void:
	_sahne_topla()
	finish(_en_iyi, _kazandi)


func _act(i: int) -> void:
	_round += 1
	_bas_t[i] = 1.0
	var key := ""
	var before := _ask
	var sabir := _patience
	match i:
		0:
			var offer := _ask * 0.6
			_patience -= float(_cfg["low"])
			if offer >= _floor:
				_ask = lerpf(_ask, offer, 0.5)
			key = "LOW"
			_teklif = offer
		1:
			var offer := _ask * 0.85
			_patience -= float(_cfg["fair"])
			_ask = maxf(_floor, lerpf(_ask, offer, 0.7))
			key = "FAIR"
			_teklif = offer
		2:
			_deal = true
			_end("WIN" if _ask <= _start * 0.6 else "DEAL")
			return
		3:
			if _sweet <= 0:
				key = "NOSWEET"
				_patience -= 6.0
			else:
				_sweet -= 1
				_patience = minf(100.0, _patience + float(_cfg["sweet"]))
				key = "SWEET"
	_teklif_t = 0.0
	if _patience < sabir:
		_sabir_f = 1.0
	if _patience <= 0.0:
		_patience = 0.0
		_deal = false
		_end("LOSE")
		return
	if _round >= 7:
		_deal = true
		_end("WIN" if _ask <= _start * 0.6 else "DEAL")
		return
	if int(round(_ask)) != int(round(before)):
		_sign_bump = 1.0
		Audio.sfx("para", -6.5, 1.05)
	if _ask <= _start * 0.6 and before > _start * 0.6:
		Audio.sfx("ui_select", -7.0, 1.5)      # fiyat yeşile girdi: artık kabul edilebilir
	say("MG_HAG_%s_%s" % [merchant.to_upper(), key])
	Audio.sfx("ui_confirm", -12.0)
	_tepki(key)
	_refresh()


## Satıcı teklife yüzü ve eliyle karşılık verir; ağır teklifte kadraj daralır, sabrı azalınca sarsılır
func _tepki(key: String) -> void:
	_yaklas = 1.0
	if key == "LOW":
		Fx.trauma(0.1 if _patience > 35.0 else 0.2)
		if _patience < 35.0:
			Audio.sfx("crowd_gasp", -17.0)
	if is_instance_valid(_kisi):
		var l: Array = TEPKI.get(key, ["nod"])
		_kisi.emote(l[randi() % l.size()])


func _end(key: String) -> void:
	_over = true
	_bitis_t = 0.0
	_result_key = key
	_refresh()
	say("MG_HAG_%s_%s" % [merchant.to_upper(), key])
	_tepki(key)
	var price := int(round(_ask))
	if _deal:
		_en_iyi = maxi(_en_iyi, clampi(int(round((1.0 - price / float(_start)) * 100.0)), 0, 100))
		_kazandi = _kazandi or price <= int(_start * 0.6)
	else:
		Fx.trauma(0.25)
	keys([["E", "MG_CONTINUE"], ["1", "UI_TUT_ILKATIS_D"]])
	Audio.sfx("stamp", -6.0)
	if key == "WIN":
		Audio.sfx("ui_select", -8.0, 1.4)


# ---------------------------------------------------------------- çizim

func _draw_area() -> void:
	if _kok == null:
		return
	var f := ThemeDB.fallback_font
	var tf := title_font if title_font else f
	_kenar_golge()
	_draw_fiyat(f, tf)
	if _over:
		var price := int(round(_ask))
		var iyi := _result_key == "WIN"
		sonuc_karti(f, tf, _bitis_t, tr("MG_HAG_STAMP_" + _result_key), tr("MG_HAG_AKCE") % price if _deal else "—", iyi,
			(3 if price <= int(_start * 0.5) else 2) if iyi else (1 if _deal else 0), tr("MG_HAG_LOG_START") % _start, tr("MG_HAG_TARGET") % int(_start * 0.6))
		return
	_draw_cards(f, tf)


## Fiyat cetveli: sağda ilk fiyat, solda yeşil hedef; asılı etiket satıcının istediği. Altında sabır fitili.
func _draw_fiyat(f: Font, tf: Font) -> void:
	var s := area.size
	var en := minf(s.x * 0.36, 580.0)      # başlık ile cetvel arasında nefes payı
	var x := (s.x - en) * 0.5
	var y := 24.0
	var lo := _start * 0.4
	var yer := func(v: float) -> float: return x + en * clampf((v - lo) / (_start - lo), 0.0, 1.0)
	var hd: float = yer.call(_start * 0.6)
	area.draw_style_box(_kutu(Color(0.06, 0.04, 0.03, 0.8), C_FRAME.darkened(0.2), 9), Rect2(x - 4, y, en + 8, 22))
	area.draw_style_box(_kutu(Color("3f8f5a"), Color(0, 0, 0, 0), 7, 0), Rect2(x, y + 4, hd - x, 14))
	area.draw_line(Vector2(hd, y - 5), Vector2(hd, y + 27), C_CREAM, 3.0)
	if yer.call(_ask_g) - 72.0 > hd - 20.0:      # etiket hedefin üstüne gelince yazı kalkar (üst üste binmesin)
		_yazi(f, Vector2(x, y + 55), "≤ " + tr("MG_HAG_AKCE") % int(_start * 0.6), 18, Color("b8f5c4"), hd - x)
	# Son teklif: cetvelde ince işaret
	if _teklif >= 0.0 and not _over:
		var a := clampf(4.0 - _teklif_t, 0.0, 1.0)
		var tx: float = yer.call(_teklif)
		area.draw_line(Vector2(tx, y - 2), Vector2(tx, y + 24), Color(C_ACCENT, a), 3.0)
	# Asılı fiyat etiketi: ipi cetvelde, inerken sallanır
	var ex: float = yer.call(_ask_g)
	var yesil := _ask <= _start * 0.6
	var don := sin(_time * 14.0) * 0.12 * _sign_bump
	area.draw_set_transform(Vector2(ex, y + 11), don, Vector2.ONE * (1.0 + 0.08 * _sign_bump))
	area.draw_line(Vector2(0, 0), Vector2(0, 24), Color("d8c49a"), 2.5)
	area.draw_circle(Vector2.ZERO, 6.0, C_GOLD)
	var et := _kutu(Color("efe2c2"), Color("3f8f5a") if yesil else Color("b8904a"), 7, 3)
	et.shadow_color = Color(0, 0, 0, 0.4)
	et.shadow_size = 6
	area.draw_style_box(et, Rect2(-66, 22, 132, 42))
	area.draw_string(tf, Vector2(-66, 52), tr("MG_HAG_AKCE") % int(round(_ask_g)), HORIZONTAL_ALIGNMENT_CENTER, 132, 26, Color("2a6a3a") if yesil else C_INK)
	area.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Sabır fitili
	var fy := y + 112.0
	_yazi(f, Vector2(x - 246, fy + 6), tr("MG_HAG_PATIENCE"), 18, C_CREAM.lerp(Color("ff7a5a"), _sabir_f), 218.0, HORIZONTAL_ALIGNMENT_RIGHT)
	area.draw_line(Vector2(x, fy), Vector2(x + en, fy), Color(0.05, 0.03, 0.02, 0.6), 9.0, true)
	var uc := x + en * _sabir_g / 100.0
	var az := _sabir_g < 35.0
	var pts := PackedVector2Array()
	var px := x
	while px < uc:
		pts.append(Vector2(px, fy + sin(px * 0.14) * 1.8))
		px += 5.0
	if pts.size() > 1:
		area.draw_polyline(pts, Color("d8b878").lerp(Color("e0503a"), (0.6 + 0.4 * sin(_time * 9.0)) if az else 0.0), 5.0, true)
	if _sabir_g > 0.5:
		var pr := 1.0 + _sabir_f
		for k in 7:
			var a := _time * 13.0 + k * 0.9
			area.draw_line(Vector2(uc, fy), Vector2(uc, fy) + Vector2(cos(a), sin(a)) * (7.0 + fmod(a, 6.0)) * pr, Color("ffd24a"), 2.0, true)
		area.draw_circle(Vector2(uc, fy), 5.5 * pr, Color("ff8a2a"))
		area.draw_circle(Vector2(uc, fy), 2.5 * pr, Color("fff0c0"))


## Teklif kartları: tuş, ad, tutar; alttaki çizgi sabırdan ne götüreceğini (kırmızı) ya da ne katacağını (yeşil) gösterir
func _draw_cards(f: Font, tf: Font) -> void:
	var s := area.size
	var ara := 16.0
	var cw := minf((s.x - 120.0 - ara * 3) / 4.0, 270.0)
	var ch := 104.0
	var x0 := (s.x - cw * 4 - ara * 3) * 0.5
	_cards.resize(4)
	var tutar := [int(round(_ask * 0.6)), int(round(_ask * 0.85)), int(round(_ask)), _sweet]
	var bedel := [-float(_cfg["low"]), -float(_cfg["fair"]), 0.0, float(_cfg["sweet"]) if _sweet > 0 else -6.0]
	var gir := clampf((_time - 0.3) / 0.35, 0.0, 1.0)
	gir = 1.0 - pow(1.0 - gir, 3.0)
	# Ne yapacağı: kartların üstünde tek satır (cetveldeki yeşil bölgenin ne demek olduğu yazmıyordu)
	var ne := tr("MG_HAG_TARGET") % int(_start * 0.6)
	_yazi(f, Vector2(0, s.y - 34.0 - ch - 22.0), ne, 20, Color("b8f5c4") if _ask <= _start * 0.6 else C_CREAM, s.x, HORIZONTAL_ALIGNMENT_CENTER)
	for i in 4:
		var c := Rect2(Vector2(x0 + i * (cw + ara), s.y - 34.0 - ch * gir), Vector2(cw, ch))
		_cards[i] = c
		var yok := i == 3 and _sweet <= 0
		var ust := _hover == i and not yok
		c.position.y += -7.0 * float(ust) + 6.0 * _bas_t[i]
		var iyi := i == 2 and _ask <= _start * 0.6
		var kg := _kutu(Color("efe2c2") if not yok else Color("a89c86"), Color("3f8f5a") if iyi else (C_GOLD if ust else Color("b8904a")), 10, 4 if ust or iyi else 3)
		kg.shadow_color = Color(0, 0, 0, 0.45)
		kg.shadow_size = 10
		area.draw_style_box(kg, c)
		_rozet(c.position + Vector2(28, 28), str(i + 1), C_FRAME, _bas_t[i], 34.0)
		var ad := tr(CARD_KEYS[i])
		area.draw_string(f, c.position + Vector2(54, 35), ad, HORIZONTAL_ALIGNMENT_LEFT, cw - 62, _sigan(f, ad, 20, cw - 62.0), C_INK)
		var alt := tr("MG_HAG_AKCE") % tutar[i] if i < 3 else tr("MG_HAG_C_SWEET_N") % _sweet
		area.draw_string(tf, c.position + Vector2(0, 76), alt, HORIZONTAL_ALIGNMENT_CENTER, cw, _sigan(tf, alt, 29, cw - 20.0), Color("2a6a3a") if iyi else (Color("8a5210") if not yok else Color("6a6050")))
		var by := c.end.y - 14.0
		area.draw_line(Vector2(c.position.x + 16, by), Vector2(c.end.x - 16, by), Color(0, 0, 0, 0.14), 6.0, true)
		var u: float = (cw - 32.0) * absf(bedel[i]) / 100.0
		if u > 0.0:
			area.draw_line(Vector2(c.position.x + 16, by), Vector2(c.position.x + 16 + u, by), Color("c8402e") if bedel[i] < 0.0 else Color("3f8f5a"), 6.0, true)

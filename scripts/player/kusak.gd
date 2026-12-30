extends Node
## KUŞAK (oyuncunun silah envanteri): yerde bulunan kılıcı ve kalkanı alır, bölümden bölüme taşır. Çantanın beş gözünden sayılmaz.
##   Kusak.birak(ordugah, "kilic", Vector3(10.2, 0, 2.3), 35.0)     # yerde duran silah (tur: "kilic" | "kalkan")
##   Kusak.bul(oyuncu).al("kilic")                                  # doğrudan verir
## 6: kılıcı çeker / kınına sokar · sol tık: savurur · Ctrl basılı: kalkan (scripts/player/kalkan.gd).
## Yalnız Kusak.birak çağıran haritada çalışır: hikâye dövüşlerinin ve kuşatma bölümlerinin dengesi değişmez. Dövüş başlayınca
## Duel bu kılıcı kendisi devralır (Player.take_kept_blade). Kayıt: GameState.flags["kusak"].

const KilicDarbe := preload("res://scripts/combat/kilic_darbe.gd")
const EsyaModel := preload("res://scripts/player/esya_model.gd")
const TUS := "choice_6"
const UZAN := 2.3                 # m: savuruşun ürküttüğü kişi
const SIRA := ["kilic", "kalkan"]
const YAZI := {
	"kilic": ["Kılıç", "Sword"], "kalkan": ["Kalkan", "Shield"],
	"kilic_al": ["E: kılıcı al", "E: take the sword"], "kalkan_al": ["E: kalkanı al", "E: take the shield"],
	"kilic_yeni": ["Kılıç kuşağında. 6: çek ya da kınına sok · Sol tık: savur", "Sword on your belt. 6: draw or sheathe · Left click: swing"],
	"kalkan_yeni": ["Kalkan sırtında. Ctrl basılı: kaldır", "Shield on your back. Hold Ctrl: raise it"],
}

var oyuncu: Player
var _simge := {}                  # tur -> Simge
var _serit: Control               # simgelerin eklendiği çanta şeridi
var _yan := 1.0
var _bekle := 0.0


static func soz(k: String) -> String:
	return YAZI[k][0 if TranslationServer.get_locale().begins_with("tr") else 1]


static func var_mi(tur: String) -> bool:
	return tur in (GameState.flags.get("kusak", []) as Array)


static func bul(p: Player) -> Node:
	var k := p.get_node_or_null("Kusak")
	if k == null:
		k = load("res://scripts/player/kusak.gd").new()
		k.name = "Kusak"
		k.oyuncu = p
		p.add_child(k)
	return k


static func birak(harita: Node3D, tur: String, yer: Vector3, aci := 0.0) -> Node3D:
	var y := Yerde.new()
	y.tur = tur
	y.name = "Yerde_" + tur
	harita.add_child(y)
	y.position = yer
	y.rotation_degrees.y = aci
	return y


func _ready() -> void:
	if var_mi("kalkan") and not oyuncu.kalkan.var_mi():
		oyuncu.kalkan.ver("osm")


func al(tur: String) -> void:
	if var_mi(tur):
		return
	var l: Array = (GameState.flags.get("kusak", []) as Array).duplicate()
	l.append(tur)
	GameState.flags["kusak"] = l
	oyuncu.hand_gesture("reach")
	Audio.sfx("kilic_cek" if tur == "kilic" else "cloth", -8.0)
	if tur == "kalkan":
		oyuncu.kalkan.ver("osm")
	var h := _hud()
	if h:
		h._toast(soz(tur + "_yeni"), Color("ffd24a"), 6.0)


func _hud() -> Hud:
	return get_tree().get_first_node_in_group("hud") as Hud


func elde() -> bool:
	return oyuncu.has_kept_blade()


## El ve klavye boşta mı (söz, seçim, çanta, ara sahne, dövüş, yük, merdiven)
func _olur() -> bool:
	var p := oyuncu
	var h := _hud()
	return p.hand_style == "tolga" and not p.frozen and not p.is_down and not p.pinned and not p.combat and p.ladder == null and not p.floating \
		and p.free_hold == Vector3.INF and p._both_r == Vector3.INF and not p._grab and p.move_mode == "walk" and not p.has_meta("kilic_darbesi") \
		and not (is_instance_valid(p._prop_item) and p._prop_item.is_inside_tree()) \
		and not (h != null and (h.is_choosing() or h.is_talking() or h.is_bag_open() or h.cinematic))


func _unhandled_input(e: InputEvent) -> void:
	if not var_mi("kilic") or _bekle > 0.0 or not (e.is_action_pressed(TUS) or e.is_action_pressed("sword_attack")) or not _olur():
		return
	if e.is_action_pressed(TUS):
		cek(not elde())
		get_viewport().set_input_as_handled()
	elif elde():
		savur()
		get_viewport().set_input_as_handled()


func cek(on: bool) -> void:
	_bekle = 0.35
	if not on:
		Audio.sfx("cloth", -12.0, 0.9)
		oyuncu.sheathe_blade()
		return
	var d := Duel.new()
	d.link_player = true
	_hud().add_child(d)
	d.draw_blade(oyuncu, "kilij")
	d.sword_pivot.position = Vector3(0.36, -0.85, -0.3)
	d.sword_pivot.rotation_degrees = Vector3(-30, 0, -20)
	if not var_mi("kalkan") and is_instance_valid(d.shield_pivot):
		d.shield_pivot.visible = false
		d.shield_pivot.queue_free()
		d.shield_pivot = null
	Audio.sfx("kilic_cek", -9.0, 1.05)
	d.stop()
	d.queue_free()


func savur() -> void:
	_yan = -_yan
	_bekle = 0.1
	KilicDarbe.vur(oyuncu, _hud(), _degdi, {"kilic": "kilij", "yan": _yan, "ses": "iska", "ses_db": -14.0, "kalkansiz": not var_mi("kalkan")})


## Önünde duran kişi irkilir (yaralanmaz: ordugâhtakiler dosttur)
func _degdi() -> void:
	var on := -oyuncu.global_transform.basis.z
	for n in oyuncu.get_parent().find_children("*", "Person", true, false):
		var q := n as Person
		var v := q.global_position - oyuncu.global_position
		if q.is_visible_in_tree() and v.length() < UZAN and absf(v.y) < 1.2 and Vector3(v.x, 0, v.z).normalized().dot(on) > 0.5 and not q.talking:
			q.emote("surprise")


func _process(delta: float) -> void:
	_bekle = maxf(0.0, _bekle - delta)
	var h := _hud()
	if h == null or not is_instance_valid(h._bag_strip):
		return
	# Çanta şeridinin yanında, kendi kutusunda: şerit her yenilenişte çocuklarını siliyor
	if _serit == null or not is_instance_valid(_serit):
		_serit = HBoxContainer.new()
		_serit.name = "KusakSeridi"
		_serit.add_theme_constant_override("separation", 8)
		_serit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(_serit)
		h.move_child(_serit, h._bag_strip.get_index())
		_simge = {}
	for tur: String in SIRA:
		if var_mi(tur) and not _simge.has(tur):
			var s := Simge.new()
			s.tur = tur
			_simge[tur] = s
			_serit.add_child(s)
	for tur: String in _simge:
		var s: Simge = _simge[tur]
		var acik: bool = elde() if tur == "kilic" else bool(oyuncu.kalkan.yukari)
		if s.acik != acik:
			s.acik = acik
			s.queue_redraw()
	_serit.visible = h._bag_strip.visible and not oyuncu.combat and oyuncu.hand_style == "tolga"
	if _serit.visible:
		_serit.scale = h._bag_strip.scale
		_serit.modulate = h._bag_strip.modulate
		_serit.position = h._bag_strip.position - Vector2((_serit.size.x + 14.0) * _serit.scale.x, 0)


func _exit_tree() -> void:
	if _serit != null and is_instance_valid(_serit):
		_serit.queue_free()


## Çanta simgeleriyle aynı görünüşte, çizimle kılıç ve kalkan
class Simge extends Control:
	const KOYU := Color("1d2330")
	var tur := "kilic"
	var acik := false

	func _init() -> void:
		custom_minimum_size = Vector2(52, 52)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var kutu := StyleBoxFlat.new()
		kutu.bg_color = Color("f3ecd8")
		kutu.set_corner_radius_all(8)
		kutu.anti_aliasing = true
		if acik:
			kutu.border_color = Color("ffc23d")
			kutu.set_border_width_all(3)
		draw_style_box(kutu, Rect2(1.5, 1.5, 49, 49))
		if tur == "kilic":
			# Kıvrık namlu: iki yayın arası; balçak ve kabza
			var ust := PackedVector2Array()
			var alt := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				var m := Vector2(16, 37).lerp(Vector2(43, 9), t) + Vector2(5.5, 5.5) * sin(t * PI) * 0.75
				var en := Vector2(-0.72, -0.69) * lerpf(2.9, 0.3, t * t)
				ust.append(m + en)
				alt.append(m - en)
			alt.reverse()
			var p := ust + alt
			draw_colored_polygon(p, Color("cfd6dc"))
			p.append(p[0])
			draw_polyline(p, KOYU, 1.4, true)
			draw_line(Vector2(10.5, 32), Vector2(21, 42), KOYU, 5.0, true)
			draw_line(Vector2(11.2, 32.6), Vector2(20.3, 41.3), Color("d9a441"), 2.6, true)
			draw_line(Vector2(15, 38), Vector2(8, 45.5), KOYU, 6.0, true)
			draw_line(Vector2(14.6, 38.4), Vector2(8.6, 44.8), Color("6b3f22"), 3.6, true)
			draw_string(ThemeDB.fallback_font, Vector2(7, 17), "6", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, KOYU)
		else:
			var c := Vector2(26, 27)
			draw_circle(c, 18.5, KOYU, true, -1.0, true)
			draw_circle(c, 17.0, Color("b5422f"), true, -1.0, true)
			for r: float in [13.5, 9.5]:
				draw_arc(c, r, 0, TAU, 40, Color("c8a040"), 1.5, true)
			draw_circle(c, 5.2, KOYU, true, -1.0, true)
			draw_circle(c, 4.0, Color("cfd6dc"), true, -1.0, true)


## Yerde duran silah. Alınmışsa görünmez (harita bölümden bölüme taşınıyor: yeniden başlayan oyunda geri gelir).
class Yerde extends Node3D:
	var tur := "kilic"
	var _p: Player
	var _kutu: Node
	var _t := 0.0

	func _ready() -> void:
		if tur == "kilic":
			var b := Node3D.new()
			add_child(b)
			var k := Blades.kilic(b, "kilij")
			var el: Dictionary = Blades.bilgi("kilij")["el"]
			EsyaModel.degistir(k, el["model"], {"e": el["e"]})
			b.rotation_degrees = Vector3(0, 0, 90)      # yanına yatık: namlunun yassı yüzü yerde
			_otur(b)
		else:
			var ks: Array = Blades.bilgi("kilij")["kalkan_model"]
			var b := Node3D.new()
			add_child(b)
			var sh := Blades.shield(b, Blades.bilgi("kilij")["kalkan_renk"])
			EsyaModel.degistir(sh, ks[0], {})
			b.rotation_degrees = Vector3(90, 0, 0)      # yüzü yukarı, tutamağı altta
			_otur(b)
		_bagla()

	## En alçak köşe yere değer
	func _otur(b: Node3D) -> void:
		Props.strip_outlines(b)
		var alt := INF
		for c in b.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			alt = minf(alt, (global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()).position.y)
		if alt < INF:
			b.position.y = -alt

	func _bagla() -> void:
		_kutu = Props.is_kutusu(self, "kusak:" + tur, Vector3(0.9, 0.5, 0.9), Vector3(0, 0.2, 0))

	func _process(delta: float) -> void:
		_t -= delta
		if _t > 0.0:
			return
		_t = 0.25
		var var_ := GameState.flags.has("kusak") and tur in (GameState.flags["kusak"] as Array)
		if visible == var_:
			visible = not var_
			if var_ and is_instance_valid(_kutu):
				_kutu.queue_free()
			elif not var_ and not is_instance_valid(_kutu):
				_bagla()
		var p := get_tree().get_first_node_in_group("player") as Player
		if p == null or p == _p or p.hand_style != "tolga" or p.camera == null:
			return
		_p = p
		p.interacted.connect(_al)
		p.focus_changed.connect(_odak)
		if tur == "kilic" and get_parent().has_method("oyuncu_geldi"):
			get_parent().oyuncu_geldi(p)
		if GameState.flags.has("kusak"):
			load("res://scripts/player/kusak.gd").bul(p)

	func _odak(id: String) -> void:
		if id != "kusak:" + tur:
			return
		(func() -> void:
			var h := get_tree().get_first_node_in_group("hud") as Hud
			if h and is_instance_valid(_p) and _p.focus_id == id:
				h.set_prompt(load("res://scripts/player/kusak.gd").soz(tur + "_al"))).call_deferred()

	func _al(id: String) -> void:
		if id != "kusak:" + tur or not visible:
			return
		var h := get_tree().get_first_node_in_group("hud") as Hud
		if h:
			h.set_prompt("")
		load("res://scripts/player/kusak.gd").bul(_p).al(tur)
		_t = 0.0

class_name NihatPowers
extends Node
## Nihat'ın Büro donanımı (Bölüm 3'te Asır Bey verir): Kaldırma Formu Z-9 ile uçar (F), Zaman Perdesi ile görünmez
## olur (Q). Oyuncunun (Player) çocuğudur; uçuş fiziğini Player çağırır (fly).
##
## Görünürken uçarsa çevredeki herkes onu görür: döner, şaşırır, bağırır ("Cin!", "Melek!"). Her görülme sayılır
## (GameState.flags["nihat_seen"]); bölümdeki ilk görülme Büro Baskısı +1, üçüncü görülme 1453'te bir efsane doğurur
## (flying_legend). Bölümler witnessed sinyaliyle tanığa göre hikâyeyi değiştirir (ör. yalan söyleyecek tanık, gökten
## inen denetçiye yalan söyleyemez). Görünmezken birinin 3 m yanına sokulunca eavesdrop gelir (fısıltı).

signal witnessed(node: Node3D)
signal eavesdrop(node: Node3D)
signal veil_changed(on: bool)

const FLY_SPEED := 7.0
const FLY_BOOST := 18.0
const MAX_ALT := 70.0
const CLOAK_DRAIN := 1.0 / 24.0
const CLOAK_RECHARGE := 1.0 / 30.0
const SEE_RANGE := 32.0
## Uçuş menzili: saha kapısından (donanımın açıldığı yer) en çok bu kadar uzaklaşılır
const RANGE := 150.0
const LEGEND_AT := 5
## Süzülüş: yüksekte koşu tuşuyla şehirler arası hız
const GLIDE := 32.0
## Seyir defteri: oyun boyunca uçarak görülebilecek yerler (Bölüm 7 ve 11 şehir manzarası)
const LANDMARK_IDS := ["AYASOFYA", "HIPODROM", "KONSTANTIN", "HAVARIYUN", "BOZDOGAN", "ZINCIR", "GALATA", "BLAKHERNA", "SURLAR"]
const MARK_RANGE := 900.0
var _mark_range := MARK_RANGE          # tek haritada uzak yer işaretleri de etiketlenir (menzil kadar)
## Uçuşan formlar: Nihat'ın ilk uçuşta saçtığı Z-9 formları şehrin en yüksek yerlerine kondu (yan görev "forms")
const FORMS_TOTAL := 12
const FORM_MARK_RANGE := 140.0

var player: Player
var chapter := 0
var can_fly := true
var can_cloak := true
var _donuk := 0.0                # oyuncu kaç saniyedir donuk
var flying := false
var cloaked := false
var landing := false
var energy := 1.0
var seen_here := 0
var _seen: Dictionary = {}
var _near: Dictionary = {}
var _scan_t := 0.0
var _bark_cd := 0.0
var _view_shown := false
var _first_fly := true
var _layer: CanvasLayer
var _tint: ColorRect
var _bar: ProgressBar
var _state: Label
var _alt := 0.0
var _home := Vector3.INF
var _edge_cd := 0.0
var _v := Vector3.ZERO      # uçuş hızı (Player yerçekimsizken dikey hızı sıfırlar; burada tutulur)
var range_m := RANGE
var max_alt := MAX_ALT
## İstanbul v2 (IstBaglama.ucus_bagla): uçuşta sisin indiği yoğunluk ve harita sınırı (dünya x,z; boşsa yalnız menzil)
var ucus_sis := 0.0007
var sinir := Rect2()
## Bu bölümün seyir noktaları: {id, pos, r, seen}
var landmarks: Array = []
var _marks: Array = []
var _toast: Label
var _env: Environment
## {id, node, paper, t}
var _forms: Array = []
var _form_marks: Array = []
## Konma noktaları (yan görev "perch"): {id, pos, r}
var _perches: Array = []
var _was_flying := false
var _explore_hint := false
## Ayağın altındaki Kaldırma Formu Z-9 (uçarken görünür; aşağı bakınca)
var _board: HoverRig
var _fog0 := -1.0
var _sis_ham := -1.0          # uçuşun istediği sis (Isik'in gündüz inceltmesinden önce)
const SIS_AC := 0.17


func _ready() -> void:
	player = get_parent() as Player
	_build_ui()
	_prepare_flight_solids()


## Uçuş çarpışmaları bölüm başında (açılış kararması sürerken) kurulur: ilk kalkışta 0,1–0,2 s takılma olmasın.
## Seviyenin çarpışması bir sonraki fizik karesinde gelir: birkaç kare beklenir. Sonradan kurulanlar kalkışta eklenir.
func _prepare_flight_solids() -> void:
	for i in 3:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	ensure_flight_solids()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 40
	add_child(_layer)
	_tint = ColorRect.new()
	_tint.color = Color(1, 1, 1, 1)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.material = _veil_material()
	_tint.visible = false
	# Perde yalnız 3B görüntüye: arayüzün (altyazı, hedef) altında ayrı katman, yazılar dalgalanmasın
	var veil_layer := CanvasLayer.new()
	veil_layer.layer = -1
	add_child(veil_layer)
	veil_layer.add_child(_tint)
	# Sağ altta, haritanın üstünde (sol altta altyazı kutusunun ilk kelimelerini örtüyordu)
	var box := PanelContainer.new()
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.offset_right = -18
	box.offset_top = -268
	box.offset_bottom = -200
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.14, 0.72)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", sb)
	_layer.add_child(box)
	var vb := VBoxContainer.new()
	box.add_child(vb)
	_state = Label.new()
	_state.add_theme_font_size_override("font_size", 15)
	_state.add_theme_color_override("font_color", Color("c9f2e8"))
	vb.add_child(_state)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(190, 8)
	_bar.max_value = 1.0
	_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("6ff2c8")
	fill.set_corner_radius_all(4)
	_bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.12)
	bg.set_corner_radius_all(4)
	_bar.add_theme_stylebox_override("background", bg)
	vb.add_child(_bar)
	_toast = Label.new()
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_top = 236      # hedef kutusunun ve tarayıcı çubuğunun altında (64'te geniş hedef kutusunun ucuna biniyordu)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 22)
	_toast.add_theme_color_override("font_color", Color("f2e6c9"))
	_toast.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.1, 0.9))
	_toast.add_theme_constant_override("outline_size", 6)
	_toast.modulate.a = 0.0
	_layer.add_child(_toast)
	_refresh_ui()
	GameState.pad_changed.connect(_refresh_ui.unbind(1))      # tuş ya da aygıt değişince yazı da değişsin


## Uçuşan formlar: [[numara, dünya konumu], ...]; toplananlar (form_N bayrağı) yeniden çıkmaz.
func add_forms(list: Array) -> void:
	var scene := get_tree().current_scene
	for f in list:
		var id := int(f[0])
		if GameState.flags.get("form_%d" % id, false):
			continue
		var n := Node3D.new()
		scene.add_child(n)
		n.global_position = f[1]
		var paper := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.55, 0.75)
		paper.mesh = qm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color("f2ecd8")
		pm.emission_enabled = true
		pm.emission = Color("fff0c0")
		pm.emission_energy_multiplier = 0.6
		pm.cull_mode = BaseMaterial3D.CULL_DISABLED
		paper.material_override = pm
		n.add_child(paper)
		var stamp := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(0.16, 0.16)
		stamp.mesh = sq
		stamp.position = Vector3(0.12, -0.2, 0.005)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("c8262f")
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		stamp.material_override = sm
		paper.add_child(stamp)
		# Altın ışık hüzmesi: uzaktan görünür, keşfe çağırır
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.25
		cm.bottom_radius = 0.9
		cm.height = 70.0
		cm.radial_segments = 8
		cm.rings = 1
		beam.mesh = cm
		beam.position = Vector3(0, 35.0, 0)
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(1.0, 0.82, 0.35, 0.32)
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(beam)
		_forms.append({"id": id, "node": n, "paper": paper, "t": randf() * TAU, "base": n.global_position})
	while _form_marks.size() < 3:
		var m := Label.new()
		m.add_theme_font_size_override("font_size", 14)
		m.add_theme_color_override("font_color", Color("ffe08a"))
		m.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.1, 0.85))
		m.add_theme_constant_override("outline_size", 5)
		m.visible = false
		_layer.add_child(m)
		_form_marks.append(m)


## Konma noktaları: [[id, dünya konumu, yarıçap], ...]
func add_perches(list: Array) -> void:
	for p in list:
		_perches.append({"id": p[0], "pos": p[1], "r": p[2]})


func _update_forms(delta: float) -> void:
	var here := player.global_position + Vector3.UP * 1.0
	var near: Array = []
	for f in _forms:
		if not is_instance_valid(f.node):
			continue
		f.t += delta
		(f.paper as Node3D).rotation.y = f.t * 1.6
		(f.node as Node3D).global_position = f.base + Vector3(0, sin(f.t * 1.8) * 0.18, 0)
		var d := here.distance_to(f.base)
		if d < 2.6:
			_collect_form(f)
			continue
		if d < FORM_MARK_RANGE:
			near.append([d, f])
	_forms = _forms.filter(func(f): return is_instance_valid(f.node))
	near.sort_custom(func(a, b): return a[0] < b[0])
	var cam := player.camera
	for i in _form_marks.size():
		var m: Label = _form_marks[i]
		if i >= near.size() or cam == null or player.frozen:
			m.visible = false
			continue
		var p: Vector3 = near[i][1].base
		if cam.is_position_behind(p):
			m.visible = false
			continue
		m.text = tr("UI_FORM_MARK") % int(near[i][0])
		m.reset_size()
		m.position = cam.unproject_position(p) - Vector2(m.size.x * 0.5, m.size.y + 12.0)
		m.visible = true


func _collect_form(f: Dictionary) -> void:
	GameState.flags["form_%d" % f.id] = true
	(f.node as Node3D).queue_free()
	var got := 0
	for i in range(1, FORMS_TOTAL + 1):
		if GameState.flags.get("form_%d" % i, false):
			got += 1
	Audio.sfx("paper_tear", -6.0, 1.3)
	_toast.text = tr("UI_FORM_FOUND") % [got, FORMS_TOTAL]
	var tw := create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, 0.3)
	tw.tween_interval(2.5)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.6)
	var h := _hud()
	if h and not h.is_talking():
		if got >= FORMS_TOTAL:
			h.bark("SPK_NIHAT", "D_FORM_ALL", 5.5)
		else:
			h.bark("SPK_NIHAT", "D_FORM_%d" % (got % 4 + 1), 3.5)


func _check_perch() -> void:
	# Uçuştan inip bir noktaya konunca
	if flying or landing or not player.is_on_floor():
		return
	var here := player.global_position
	for p in _perches:
		var key := "perch_%s" % str(p.id)
		if GameState.flags.get(key, false) or here.distance_to(p.pos) > p.r:
			continue
		GameState.flags[key] = true
		var h := _hud()
		if h and not h.is_talking():
			h.bark("SPK_NIHAT", "D_PERCH_%s" % str(p.id).to_upper(), 5.5)


## Suya inince (CityPanorama.water_catch): Büro formları ıslanmaz, donanım kendiliğinden havalanır.
func on_water() -> void:
	set_flying(true)
	_v = Vector3(_v.x * 0.3, 7.0, _v.z * 0.3)
	var h := _hud()
	if h and not h.is_talking() and _edge_cd <= 0.0:
		_edge_cd = 5.0
		h.bark("SPK_NIHAT", "D_NIHAT_WATER", 3.5)


## Bölüm, uçarak gidilebilecek yerleri verir: [[id, dünya konumu, yarıçap], ...]. reach: bu bölümde uçuş menzili.
func add_landmarks(list: Array, reach := 0.0, alt := 0.0) -> void:
	for l in list:
		landmarks.append({"id": l[0], "pos": l[1], "r": l[2], "seen": false})
	range_m = maxf(range_m, reach)
	max_alt = maxf(max_alt, alt)
	_mark_range = maxf(MARK_RANGE, reach)
	while _marks.size() < landmarks.size():
		var m := Label.new()
		m.add_theme_font_size_override("font_size", 15)
		m.add_theme_color_override("font_color", Color("fff2c8"))
		m.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.1, 0.85))
		m.add_theme_constant_override("outline_size", 5)
		m.visible = false
		_layer.add_child(m)
		_marks.append(m)


func _update_marks() -> void:
	var cam := player.camera
	var show := flying and not player.frozen and cam != null
	var here := player.global_position
	if not show:
		for m: Label in _marks:
			m.visible = false
		return
	# Yalnız en yakın dört hedef: ufuk yazıyla dolmasın
	var near: Array = []
	for lm in landmarks:
		if not lm.seen:
			near.append(lm)
	near.sort_custom(func(a, b): return here.distance_to(a.pos) < here.distance_to(b.pos))
	near = near.slice(0, 4)
	for i in _marks.size():
		var m: Label = _marks[i]
		var lm: Dictionary = landmarks[i] if i < landmarks.size() else {}
		if lm.is_empty() or lm.seen or not near.has(lm):
			m.visible = false
			continue
		var p: Vector3 = lm.pos
		var d := here.distance_to(p)
		if d > _mark_range or cam.is_position_behind(p):
			m.visible = false
			continue
		var sp := cam.unproject_position(p)
		m.text = tr("UI_LM_MARK") % [_lm_ad(str(lm.id)), int(d)]
		m.reset_size()
		m.position = sp - Vector2(m.size.x * 0.5, m.size.y * 0.5)
		# Uzaktakiler soluk: yakındaki hedef öne çıksın
		m.modulate.a = clampf(1.2 - d / _mark_range, 0.35, 1.0)
		m.visible = true


## Şehir manzaralı bölümlerde yükseldikçe sis incelir: uzaktaki yapılar seçilsin (yerde eski hâline döner).
func _thin_fog(delta: float) -> void:
	if landmarks.is_empty():
		return
	if _env == null:
		var we: Array[Node] = []
		if get_tree().current_scene:
			we = (get_tree().current_scene if get_tree().current_scene else get_tree().root).find_children("*", "WorldEnvironment", true, false)
		if we.is_empty():
			return
		_env = (we[0] as WorldEnvironment).environment
		_fog0 = _env.fog_density
		_sis_ham = _fog0
	var k := clampf((_alt - 8.0) / 30.0, 0.0, 1.0) if flying else 0.0
	_sis_ham = lerpf(_sis_ham, lerpf(_fog0, minf(_fog0, ucus_sis), k), clampf(delta * 1.5, 0.0, 1.0))
	# Gündüz sisi Isik (isik.gd) da inceltiyor; ikisi birbirinin üstüne yazınca değer dört karede bir titriyor ve kare hızına
	# göre değişiyordu. Hesaplanmış hâli verilir (iki elemanlı is_pus: Isik dokunmaz). SIS_AC: o çekişmenin 60 karedeki berraklığı.
	if (_env.sky and _env.sky.sky_material is ProceduralSkyMaterial
			and (_env.sky.sky_material as ProceduralSkyMaterial).sky_top_color.get_luminance() >= 0.25):
		_env.fog_density = _sis_ham * SIS_AC
		_env.set_meta("is_pus", [_sis_ham, _env.fog_density])
	else:
		_env.fog_density = _sis_ham


## Yapının adı. Bu ikisi haritada ve keşif kartında başka adla geçiyordu ("Pammakaristos Kilisesi" / "… Manastırı"):
## seyir defteri haritadaki adı kullanır.
func _lm_ad(id: String) -> String:
	return tr("LM_%s_NAME" % id.to_upper() if id.to_upper() in ["KHORA", "PAMMAKARISTOS"] else "LM_" + id)


func _check_landmarks() -> void:
	var here := player.global_position
	for lm in landmarks:
		if lm.seen or here.distance_to(lm.pos) > lm.r:
			continue
		lm.seen = true
		var book: Array = (GameState.flags.get("nihat_landmarks", []) as Array).duplicate()
		if not book.has(lm.id):
			book.append(lm.id)
		GameState.flags["nihat_landmarks"] = book
		GameState.flags["lm_%s" % str(lm.id)] = true
		Audio.sfx("radio_beep", -8.0, 1.4)
		_toast.text = tr("UI_LM_FOUND") % [_lm_ad(str(lm.id)), book.size(), maxi(LANDMARK_IDS.size(), landmarks.size())]
		var tw := create_tween()
		tw.tween_property(_toast, "modulate:a", 1.0, 0.4)
		tw.tween_interval(3.5)
		tw.tween_property(_toast, "modulate:a", 0.0, 0.8)
		var h := _hud()
		if h and not h.is_talking():
			_bark_cd = 6.0
			h.bark("SPK_NIHAT", "D_LM_" + str(lm.id), 6.0)
		if LANDMARK_IDS.all(func(i: String) -> bool: return book.has(i)) and not GameState.flags.get("nihat_seyyah", false):
			GameState.flags["nihat_seyyah"] = true
			Crowd.sonra(h, 6.5, func():
				if is_instance_valid(h) and not h.is_talking():
					h.bark("SPK_NIHAT", "D_NIHAT_SEYYAH", 5.0))
		return


func _refresh_ui() -> void:
	var parts: PackedStringArray = []
	if can_fly:
		parts.append(("✈ " if flying else "") + GameState.tus_satiri("UI_POW_FLY"))
	if can_cloak:
		parts.append(("◌ " if cloaked else "") + GameState.tus_satiri("UI_POW_CLOAK"))
	_state.text = "   ".join(parts)
	_bar.visible = can_cloak
	_bar.value = energy


func _hud() -> Hud:
	return get_tree().get_first_node_in_group("hud") as Hud


func _unhandled_input(event: InputEvent) -> void:
	if GameState.autotest or player == null or player.frozen:
		return
	if can_fly and event.is_action_pressed("fly"):
		set_flying(not flying)
		get_viewport().set_input_as_handled()
	elif can_cloak and event.is_action_pressed("cloak"):
		set_cloak(not cloaked)
		get_viewport().set_input_as_handled()


func set_flying(on: bool) -> void:
	if on == flying:
		return
	flying = on
	player.gravity_on = not on
	if on:
		if player.is_inside_tree():
			_alt_olc()
		ensure_flight_solids()
	if on and _board == null:
		_board = HoverRig.make(player)
		_board.position = Vector3(0, 0.02, 0)
	elif not on and _board:
		_board.queue_free()
		_board = null
	if on:
		landing = false
		_v = Vector3(player.velocity.x, 3.5, player.velocity.z)
		Audio.sfx("esinti", -6.5, 0.93)
		if _first_fly:
			_first_fly = false
			var h := _hud()
			if h and not h.is_talking():
				h.bark("SPK_NIHAT", "D_NIHAT_FLY_FIRST", 3.5)
	else:
		landing = true
		Audio.sfx("bez", -6.0, 0.93)
	_refresh_ui()


## Uçuşta içinden geçilmesin: yürüme yüksekliğinin üstünde (en alttaki zeminden 2 m ve yukarıda) başlayan iri, katı
## görünümlü basit ağlar (evlerin üst katı, çatılar, kubbeler, kule başları, uzak şehir silueti) çarpışmasızdı. Yürüyen
## oyuncu oralara varamadığı için gerekmiyordu; uçan Nihat çatının içine iniyor, üst katın ve kulenin içinden geçiyordu.
## Uçuş her başladığında taranır (daha önce bakılanlar işaretlidir; sahne değişince yeni kurulanlar eklenir). Yerdekilere
## dokunulmaz: yürüyüş değişmez. Fizik denetimi (FLYGHOST) aynı ölçüleri kullanır.
## HIZ: bütün sahne bir kez gezilir. Sonraki kalkışlarda yalnız o gün gizli olduğu için atlanan dallar ve o günden sonra
## eklenen düğümler taranır (eskiden her kalkışta ağaç baştan sona geziliyordu; bakılanlar zaten işaretliydi).
const FLY_SOLID_MIN := 0.8        # en küçük boyu (m)
const FLY_SOLID_VOL := 6.0        # hacmi (m³)
const FLY_SOLID_ABOVE := 2.0      # en alttaki zeminden yüksekliği (m)


var _tara_kok: Node             # bir kez baştan sona gezilen sahne
var _tara_kalan: Array = []     # sonra bakılacaklar: gizli dallar, yeni eklenen düğümler
var _tara_ust: Node             # listeye son giren dal: içine eklenenler onunla gezilir
var _tara_engel: Node           # son rastlanan taranmayan dal: akan şehrin düğümleri tek soruyla elenir


## Taranmayan dal: arayüz, oyuncu, kişiler ve çarpışmasını kendi kuran dünya
func _tara_dur(n: Node) -> bool:
	# İstanbul v2 kendi çarpışmasını akışla kurar (IstBaglama): binlerce düğümü taramak kalkışta takılma yapıyordu
	return n is CanvasItem or n == player or n.is_in_group("persons") or n.is_in_group("soldiers") or n.has_meta("ucus_tarama_yok")


func _tara_ekle(n: Node) -> void:
	if (is_instance_valid(_tara_engel) and _tara_engel.is_ancestor_of(n)) or (is_instance_valid(_tara_ust) and _tara_ust.is_ancestor_of(n)):
		return
	var a := n
	while a != null and a != _tara_kok:
		if _tara_dur(a):
			_tara_engel = a
			return
		a = a.get_parent()
	if a != null:
		_tara_ust = n
		_tara_kalan.append(n)


## Bu kalkışta gezilecek dallar: [[düğüm, uzak manzara mı]]
func _tara_basla(root: Node) -> Array:
	var bekleyen := _tara_kalan
	_tara_kalan = []
	_tara_ust = null
	if root != _tara_kok:
		_tara_kok = root
		if not get_tree().node_added.is_connected(_tara_ekle):
			get_tree().node_added.connect(_tara_ekle)
		return [[root, false]]
	var kume := {}
	for n in bekleyen:
		if is_instance_valid(n):
			kume[n] = true
	var out: Array = []
	for n: Node in kume:
		if not n.is_inside_tree() or kume.has(n.get_parent()):
			continue      # üst düğümü de listede: onunla birlikte gezilir
		var far := false
		var gizli := false
		var a := n.get_parent()
		while a != null and a != root and not _tara_dur(a):
			far = far or a.has_meta("far_scenery")
			gizli = gizli or (a is Node3D and not (a as Node3D).visible)
			a = a.get_parent()
		if a != root:
			continue
		if gizli:
			_tara_kalan.append(n)
		else:
			out.append([n, far or root.has_meta("far_scenery")])
	return out


func ensure_flight_solids() -> int:
	var root := player.get_tree().current_scene if player.is_inside_tree() else null
	if root == null:
		return 0
	var space := player.get_world_3d().direct_space_state
	var pq := PhysicsPointQueryParameters3D.new()
	pq.collision_mask = 1
	var made := 0
	# [düğüm, uzak manzara mı]: "far_scenery" işaretli dalın (uçarak varılan şehir silueti, surlar, anıtlar, ordugâhın
	# ötesindeki zemin) yere oturan parçaları da katı olur: yürüyerek oraya varılmaz
	var stack := _tara_basla(root)
	while not stack.is_empty():
		var top: Array = stack.pop_back()
		var n: Node = top[0]
		var far: bool = top[1] or n.has_meta("far_scenery")
		if _tara_dur(n):
			continue
		if n is Node3D and not (n as Node3D).visible:
			_tara_kalan.append(n)
			continue
		for c in n.get_children():
			stack.append([c, far])
		if not (n is GeometryInstance3D) or n.has_meta("soft") or n.has_meta("flight_checked"):
			continue
		n.set_meta("flight_checked", true)
		var gi := n as GeometryInstance3D
		if gi.visibility_range_begin > 0.0:
			continue
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if not (mi.get_parent() is Node3D) or not _fly_solid_mesh(mi, mi.mesh):
				continue
			if _needs_fly_solid(mi.global_transform, mi.mesh.get_aabb(), space, pq, far):
				Props.make_solid(mi).set_meta("flight_solid", true)
				made += 1
		elif n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			var mm := mmi.multimesh
			if mm == null or not _fly_solid_mesh(mmi, mm.mesh):
				continue
			var lab := mm.mesh.get_aabb()
			var xs: Array = []
			var cnt := mm.instance_count if mm.visible_instance_count < 0 else mini(mm.visible_instance_count, mm.instance_count)
			for i in cnt:
				var t := mm.get_instance_transform(i)
				if _needs_fly_solid(mmi.global_transform * t, lab, space, pq, far):
					xs.append(t)
			if not xs.is_empty():
				Scenery.solidify(mmi, lab, xs, 1.0, true).set_meta("flight_solid", true)
				made += xs.size()
	return made


## Basit ve katı görünümlü mü (kutu, silindir, küre, prizma, kapsül; saydam, eklemeli, pano değil)
func _fly_solid_mesh(gi: GeometryInstance3D, mesh: Mesh) -> bool:
	if mesh == null or not (mesh is BoxMesh or mesh is CylinderMesh or mesh is SphereMesh or mesh is PrismMesh or mesh is CapsuleMesh):
		return false
	if gi.transparency > 0.0:
		return false
	var mats: Array = [gi.material_override] if gi.material_override != null else []
	if mats.is_empty():
		for i in mesh.get_surface_count():
			mats.append(mesh.surface_get_material(i) if not (gi is MeshInstance3D) else (gi as MeshInstance3D).get_active_material(i))
	for m in mats:
		if m is BaseMaterial3D:
			var b := m as BaseMaterial3D
			if (b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and b.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					and b.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_HASH) or b.blend_mode != BaseMaterial3D.BLEND_MODE_MIX \
					or b.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or b.no_depth_test:
				return false
		elif m is ShaderMaterial and (m as ShaderMaterial).shader != null:
			var code := (m as ShaderMaterial).shader.code
			if code.contains("ALPHA") or code.contains("blend_add") or code.contains("unshaded"):
				return false
	return true


## İri mi, yürüme yüksekliğinin üstünde mi, içi fizikte boş mu
func _needs_fly_solid(xf: Transform3D, lab: AABB, space: PhysicsDirectSpaceState3D, pq: PhysicsPointQueryParameters3D, far := false) -> bool:
	if absf(xf.basis.determinant()) < 1e-6:
		return false
	var sz := xf.basis.get_scale() * lab.size
	if minf(sz.x, minf(sz.y, sz.z)) < FLY_SOLID_MIN or sz.x * sz.y * sz.z < FLY_SOLID_VOL:
		return false
	var cen := xf * lab.get_center()
	pq.position = cen
	if not space.intersect_point(pq, 1).is_empty():
		return false
	if far:
		return true
	var bottom := (xf * lab).position.y
	# En alttaki zemin: üst kat altındaki katı kutunun, kubbe altındaki binanın üstünde oturur; onların da altındaki sokak
	# ya da arazi sayılır (her çarpışandan sonra onu dışarıda bırakıp aşağı devam edilir). Altında hiçbir şey yoksa yüksektir.
	var ex: Array[RID] = [player.get_rid()]
	var from := Vector3(cen.x, bottom + 0.05, cen.z)
	var ground := bottom - 300.0
	for k in 8:
		var q := PhysicsRayQueryParameters3D.create(from, Vector3(cen.x, bottom - 300.0, cen.z), 1, ex)
		var h := space.intersect_ray(q)
		if h.is_empty():
			break
		ground = (h["position"] as Vector3).y
		if h["collider"] is CollisionObject3D:
			ex.append((h["collider"] as CollisionObject3D).get_rid())
		from = (h["position"] as Vector3) + Vector3.DOWN * 0.02
	return bottom - ground >= FLY_SOLID_ABOVE


func set_cloak(on: bool) -> void:
	if on == cloaked:
		return
	if on and energy < 0.15:
		var h := _hud()
		if h:
			h.bark("SPK_NIHAT", "D_NIHAT_CLOAK_EMPTY", 2.5)
		return
	cloaked = on
	Audio.sfx("esinti", -9.5, lerpf(1.0, 0.55 if on else 0.8, 0.35))
	Audio.sfx("radio_beep", -14.0, 0.5 if on else 0.8)
	# Zaman Perdesi: kenarlarda dalgalanan turkuaz perde, soluk renkler, alçak uğultu; el yarı saydam titrer
	_tint.visible = true
	var mat := _tint.material as ShaderMaterial
	var tw := create_tween()
	tw.tween_method(func(k: float): mat.set_shader_parameter("k", k), 0.0 if on else 1.0, 1.0 if on else 0.0, 0.35)
	if not on:
		tw.tween_callback(func(): _tint.visible = cloaked)
	_veil_hum(on)
	if player.hand:
		player.hand.visible = not on
	# Görenler için ortadan kaybolur: ona bakan şaşırıp etrafına bakınır; perde inince yeniden belirir (irkilir)
	for n in _people():
		var pn := n as Node3D
		if pn == null or not pn.is_visible_in_tree() or pn.global_position.distance_to(player.global_position) > 14.0:
			continue
		if on and pn.get("look_target") == player:
			pn.set_meta("veil_prev_look", true)
			pn.set("look_target", null)
			if pn.has_method("emote"):
				pn.call("emote", "surprise")
		elif not on and pn.has_meta("veil_prev_look"):
			pn.remove_meta("veil_prev_look")
			pn.set("look_target", player)
			if pn.has_method("emote"):
				pn.call("emote", "surprise")
	veil_changed.emit(on)
	_refresh_ui()


func _veil_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float k = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	float edge = smoothstep(0.28, 0.78, length((uv - 0.5) * vec2(1.25, 1.0)) * 1.3);
	float wave = sin(uv.y * 70.0 + TIME * 5.0) * 0.5 + sin(uv.y * 23.0 - TIME * 2.3) * 0.5;
	vec2 off = vec2(wave * 0.006 * edge * k, 0.0);
	vec3 c = textureLod(screen_tex, uv + off, 0.0).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(g) * vec3(0.82, 0.98, 1.02), 0.32 * k);
	float lines = smoothstep(0.94, 1.0, sin(uv.y * 180.0 + TIME * 9.0));
	vec3 teal = vec3(0.1, 0.42, 0.46);
	c = mix(c, c * vec3(0.8, 1.0, 1.0) + teal * (0.6 + 0.3 * sin(TIME * 3.0 + uv.y * 18.0)), edge * k * 0.55);
	c += teal * lines * 0.08 * k;
	COLOR = vec4(c, 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("k", 0.0)
	return m


var _hum: AudioStreamPlayer


func _veil_hum(on: bool) -> void:
	if _hum == null:
		var st := load("res://assets/audio/sfx/veil_hum.ogg") as AudioStreamOggVorbis
		if st == null:
			return
		st = st.duplicate()
		st.loop = true
		_hum = AudioStreamPlayer.new()
		_hum.stream = st
		_hum.bus = "SFX"
		_hum.volume_db = -40.0
		add_child(_hum)
	if on and not _hum.playing:
		_hum.play()
	var tw := _hum.create_tween()
	tw.tween_property(_hum, "volume_db", -13.0 if on else -40.0, 0.4)
	if not on:
		tw.tween_callback(_hum.stop)


## Etkileşimden önce: görünmezken biriyle konuşulmaz, perde düşer.
func before_interact(id: String) -> void:
	if cloaked and not (id.begins_with("trace") or id.begins_with("clue")):
		set_cloak(false)
		var h := _hud()
		if h and not h.is_talking():
			h.bark("SPK_NIHAT", "D_NIHAT_CLOAK_TALK", 2.5)


## Player._physics_process her karede çağırır (uçarken).
func fly(delta: float) -> void:
	if player.frozen:
		_v = _v.lerp(Vector3.ZERO, clampf(delta * 5.0, 0.0, 1.0))
		player.velocity = _v
		player.move_and_slide()
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := player.camera.global_transform.basis * Vector3(input.x, 0, input.y)
	if Input.is_action_pressed("jump"):
		dir += Vector3.UP
	if Input.is_action_pressed("dive"):
		dir += Vector3.DOWN
	if dir.length() > 1.0:
		dir = dir.normalized()
	var sp := FLY_SPEED
	if Input.is_action_pressed("sprint"):
		sp = GLIDE if _alt > 20.0 else FLY_BOOST
	var want := dir * sp
	if _alt > max_alt and want.y > 0.0:
		want.y = 0.0
	# Menzil: saha kapısından çok uzaklaşınca geri iter
	if _home == Vector3.INF:
		_home = player.global_position
	var off := Vector2(player.global_position.x - _home.x, player.global_position.z - _home.z)
	# Harita sınırı (v2): dışına taşınca en yakın kenara doğru yumuşak geri çevirme
	var out_of := Vector2.ZERO
	if sinir.size != Vector2.ZERO:
		var q := Vector2(player.global_position.x, player.global_position.z)
		out_of = Vector2(clampf(q.x, sinir.position.x, sinir.end.x), clampf(q.y, sinir.position.y, sinir.end.y)) - q
	if out_of.length() > 0.5:
		var back := Vector3(out_of.x, 0, out_of.y).normalized()
		want = want - back * minf(0.0, want.dot(back)) + back * 4.0
		_edge_cd -= delta
		if _edge_cd <= 0.0:
			_edge_cd = 6.0
			var h := _hud()
			if h and not h.is_talking():
				h.bark("SPK_NIHAT", "D_NIHAT_EDGE", 3.0)
	elif off.length() > range_m:
		var back := -Vector3(off.x, 0, off.y).normalized()
		want = want - back * minf(0.0, want.dot(back)) + back * 4.0
		_edge_cd -= delta
		if _edge_cd <= 0.0:
			_edge_cd = 6.0
			var h := _hud()
			if h and not h.is_talking():
				h.bark("SPK_NIHAT", "D_NIHAT_EDGE", 3.0)
	_v = _v.lerp(want, clampf(delta * 3.5, 0.0, 1.0))
	player.velocity = _v
	player.move_and_slide()
	_v = player.velocity
	# Hafif yatış: yana dönerken kamera eğilir
	player.camera.rotation.z = lerpf(player.camera.rotation.z, -input.x * 0.1, clampf(delta * 4.0, 0.0, 1.0))


## Yere olan yükseklik
func _alt_olc() -> void:
	var from := player.global_position + Vector3.UP * 0.2
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 200.0, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	_alt = (from.y - (hit["position"] as Vector3).y) if not hit.is_empty() else 200.0


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if flying:      # HIZ: _alt yalnız uçarken okunur (yerdeyken de her adımda 200 m'lik ışın atılıyordu)
		_alt_olc()
	if landing:
		# Formlar paraşüt olur: yavaşça süzülür
		player.velocity.y = maxf(player.velocity.y, -3.5)
		if player.is_on_floor():
			landing = false
			player.camera.rotation.z = 0.0


func _process(delta: float) -> void:
	if player == null:
		return
	_bark_cd = maxf(0.0, _bark_cd - delta)
	if cloaked:
		energy = maxf(0.0, energy - CLOAK_DRAIN * delta)
		if energy <= 0.0:
			set_cloak(false)
			var h := _hud()
			if h:
				h.bark("SPK_NIHAT", "D_NIHAT_CLOAK_OUT", 3.0)
	else:
		energy = minf(1.0, energy + CLOAK_RECHARGE * delta)
	_bar.value = energy
	# Tarih kartında (beyaz/siyah perde), bölüm sonu şemasında ve arayüz gizliyken güç çubuğu yazının üstünde durmasın
	var ust := _hud()
	# Oyuncu donukken tuşlar çalışmaz: çubuk da durmaz (3'ün sorgusunda 100 sn boyunca "F Uç, Q Perde" yazıyordu)
	_donuk = _donuk + delta if player.frozen else 0.0
	var kutu := _bar.get_parent().get_parent() as Control
	kutu.visible = _donuk < 0.5 and (can_fly or can_cloak) and (ust == null or (ust.visible and not ust.cinematic
			and ust._fade.color.a < 0.6 and not (ust.get_child(-1) is Flowchart)))
	ObjectiveMarker.cubuk = kutu.get_global_rect() if kutu.visible else Rect2()
	if flying and not _view_shown and _alt > 25.0:
		_view_shown = true
		var key := "D_NIHAT_VIEW_%d" % chapter
		var h := _hud()
		if h and not h.is_talking():
			h.bark("SPK_NIHAT", key if tr(key) != key else "D_NIHAT_VIEW", 4.5)
	_update_marks()
	_thin_fog(delta)
	if not _forms.is_empty():
		_update_forms(delta)
	if flying and not _explore_hint and not _forms.is_empty() and _alt > 12.0:
		_explore_hint = true
		get_tree().create_timer(5.0, false).timeout.connect(func():      # menüde sayılmaz: söz bir kez istenir, menü açıkken atılıyordu
			var hh := _hud()
			if hh and not hh.is_talking():
				hh.bark("SPK_NIHAT", "D_NIHAT_EXPLORE", 6.0))
	_scan_t -= delta
	if _scan_t > 0.0:
		return
	_scan_t = 0.25
	if flying and not cloaked and _alt > 1.2:
		_look_for_witnesses()
	if flying and not landmarks.is_empty():
		_check_landmarks()
	if not _perches.is_empty():
		_check_perch()
	if cloaked:
		_look_for_listeners()


func _people() -> Array:
	var out: Array = []
	for g in ["persons", "soldiers", "persons_hikmet"]:
		out.append_array(get_tree().get_nodes_in_group(g))
	return out


func _look_for_witnesses() -> void:
	var here := player.global_position + Vector3.UP * 1.0
	var space := player.get_world_3d().direct_space_state
	for n in _people():
		var p := n as Node3D
		if p == null or not p.is_visible_in_tree() or _seen.has(p.get_instance_id()) or player.is_ancestor_of(p):
			continue
		var eye := p.global_position + Vector3.UP * 1.5
		if eye.distance_to(here) > SEE_RANGE:
			continue
		var q := PhysicsRayQueryParameters3D.create(eye, here, 1, [player.get_rid()])
		if not space.intersect_ray(q).is_empty():
			continue
		_seen[p.get_instance_id()] = true
		_witness(p)


## Tanık sözleri, gören kişinin KENDİ konuşmacısına göre (docs/voice/cast.json'da sesi olan sınıflar). Her sınıfın sözü kendi
## sesiyle söylenir; bir söz anahtarının tek konuşmacısı vardır. Sınıf, sokak insanlarıyla aynı yoldan bulunur
## (SideEvents.street_role -> STREET_SPK). Adı olan karakterler (Hasan, Niko, Kadri...) ve sınıfı olmayanlar (derviş, ordu
## pazarcısı) genel söz söylemez; yalnız aşağıdaki WIT_OWN'daki Büro çalışanları kendi sözünü söyler.
const WIT_KEYS := {
	"SPK_SOLDIER": ["D_WIT_SOL_1", "D_WIT_SOL_2", "D_WIT_SOL_3", "D_WIT_SOL_4", "D_WIT_SOL_5"],
	"SPK_AZAP": ["D_WIT_AZ_1", "D_WIT_AZ_2", "D_WIT_AZ_3", "D_WIT_AZ_4"],
	"SPK_TOWNSMAN": ["D_WIT_TWN_1", "D_WIT_TWN_2", "D_WIT_TWN_3", "D_WIT_TWN_4", "D_WIT_TWN_5"],
	"SPK_WOMAN_BYZ": ["D_WIT_WMN_1", "D_WIT_WMN_2", "D_WIT_WMN_3", "D_WIT_WMN_4"],
	"SPK_CITY_GUARD": ["D_WIT_GRD_1", "D_WIT_GRD_2", "D_WIT_GRD_3", "D_WIT_GRD_4"],
	"SPK_GENOESE": ["D_WIT_GEN_1", "D_WIT_GEN_2", "D_WIT_GEN_3", "D_WIT_GEN_4"],
	"SPK_STREET_MONK": ["D_WIT_MNK_1", "D_WIT_MNK_2", "D_WIT_MNK_3", "D_WIT_MNK_4"],
	"SPK_CHILD_BYZ": ["D_WIT_CHD_1", "D_WIT_CHD_2", "D_WIT_CHD_3"],
}
## Sokak rolü -> tanık sözünün konuşmacısı (rolsüz / eşleşmeyen: söz yok)
const WIT_ROLE_SPK := {"OSMSOL": "SPK_SOLDIER", "JAN": "SPK_SOLDIER", "WORKER": "SPK_SOLDIER", "AZAP": "SPK_AZAP",
	"BYZSOL": "SPK_CITY_GUARD", "GENMERC": "SPK_GENOESE", "GAL": "SPK_GENOESE", "TOWNB": "SPK_TOWNSMAN",
	"CIVB": "SPK_TOWNSMAN", "VENDB": "SPK_TOWNSMAN", "VEND": "SPK_TOWNSMAN", "PORTER": "SPK_TOWNSMAN",
	"FISHER": "SPK_TOWNSMAN", "WOMB": "SPK_WOMAN_BYZ", "CHILDB": "SPK_CHILD_BYZ", "PRIEST": "SPK_STREET_MONK",
	"MONK": "SPK_STREET_MONK"}
## Adı olan Büro çalışanlarının kendi sözü (kişinin "spk" işaretine göre)
const WIT_OWN := {
	"SPK_RIZA": ["D_WIT_RIZ_1", "D_WIT_RIZ_2"],
	"SPK_MUFIDE": ["D_WIT_MUF_1", "D_WIT_MUF_2"],
}


## Kişinin tanık sözü: [altyazıdaki ad anahtarı, konuşmacı, söz anahtarı]; söz yoksa boş. Sınıfın sözleri torbadan çıkar:
## torba bitmeden yinelenmez, art arda aynı söz gelmez.
func witness_line(p: Node3D) -> Array:
	var own: String = str(p.get_meta("spk", "")) if p.has_meta("spk") else ""
	if WIT_OWN.has(own):
		return [own, own, SideEvents.street_bag("WIT_" + own, WIT_OWN[own].filter(func(k): return SideEvents._has(k)))]
	var ctx := SideEvents.street_ctx(get_tree())
	if str(ctx.get("chapter", "")) == "3":
		return []          # 2026 Büro: sokak insanı sınıfı yok (kimse Bizanslı ya da asker sayılmaz)
	var role := SideEvents.street_role(p, ctx)
	var spk: String = WIT_ROLE_SPK.get(role, "")
	if spk == "":
		return []
	var keys: Array = WIT_KEYS[spk].filter(func(k): return SideEvents._has(k))
	if keys.is_empty():
		return []
	return [SideEvents.role_label(role), spk, SideEvents.street_bag("WIT_" + spk, keys)]


func _witness(p: Node3D) -> void:
	if "look_target" in p:
		p.set("look_target", player)
	if p.has_method("emote"):
		p.call("emote", "surprise")
	seen_here += 1
	GameState.flags["nihat_seen"] = int(GameState.flags.get("nihat_seen", 0)) + 1
	var h := _hud()
	if h and _bark_cd <= 0.0 and not h.is_talking():
		var wl := witness_line(p)
		if not wl.is_empty():
			_bark_cd = 2.8
			h.witness_bark(p, wl[0], wl[1], wl[2], 2.6)
	if seen_here == 1:
		GameState.flags["buro_baskisi"] = int(GameState.flags.get("buro_baskisi", 0)) + 1
		if h:
			Crowd.sonra(h, 1.2, func():
				if is_instance_valid(h) and not h.is_talking():
					h.bark("SPK_NIHAT", "D_NIHAT_SEEN_1", 3.5))
	if seen_here == LEGEND_AT and not GameState.flags.get("flying_legend", false):
		GameState.flags["flying_legend"] = true
		GameState.bump_stat("flying_legend")
		if h:
			Crowd.sonra(h, 4.0, func():
				if is_instance_valid(h) and not h.is_talking():
					h.bark("SPK_NIHAT", "D_NIHAT_LEGEND", 4.0))
	witnessed.emit(p)


func _look_for_listeners() -> void:
	var here := player.global_position
	for n in _people():
		var p := n as Node3D
		if p == null or not p.is_visible_in_tree() or _near.has(p.get_instance_id()):
			continue
		if Vector2(p.global_position.x - here.x, p.global_position.z - here.z).length() < 3.0 and absf(p.global_position.y - here.y) < 2.5:
			_near[p.get_instance_id()] = true
			eavesdrop.emit(p)


func _exit_tree() -> void:
	ObjectiveMarker.cubuk = Rect2()


## Bölüm yeniden kontrolü başka birine verirken (Bölüm 11: Tolga'ya geçiş) donanımı kapatır.
func shutdown() -> void:
	ObjectiveMarker.cubuk = Rect2()
	set_flying(false)
	set_cloak(false)
	landing = false
	player.gravity_on = true
	_layer.visible = false
	set_process_unhandled_input(false)
	set_process(false)

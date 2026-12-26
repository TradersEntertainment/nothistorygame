extends CanvasLayer
## AÇIK DÜNYA · BÜRO KAPISINDAN YOLCULUK (buro_kapisi.gd başlatır). Oyuncu eşiği geçince: kabine yürür, kapıya döner, kanatlar
## kapanır (aralıktan geride kalan dünya görünür), lamba camgöbeği yanar, kadran yılları çevirir. Sahne bu kapalı kabinin
## içindeyken değişir: siyah yükleme ekranı yoktur, yükleme asansörde geçer. Yeni bölümün başlık kartı bugünkü girdabı oynatır
## (GameState.pending_jump, Hud.play_jump); girdap kabinin görüntüsünü burarak başlar. Bölüm girdap oynatmıyorsa burada oynatılır.
## GameState.change_scene kullanılır: kayıt, anket ve şema kuralları değişmez. class_name yok.
## Sinyal: kapandi (kanatlar kapandı, sahne değişiyor) · bitti

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
signal kapandi
signal bitti

const PERDE := preload("res://scripts/acikdunya/ortu_perde.gd")
const EKRAN := preload("res://scripts/acikdunya/buro_ekran.gdshader")
const VM_KATMAN := 1 << 18       # oyuncunun elleri (Player.VM_LAYER)
const KABIN_ORTA := Vector3(0, 1.66, -1.18)
const KABIN_ARKA := Vector3(0, 1.66, -1.62)      # dönünce bir adım geri: kapı ve üstündeki kadran birlikte görünsün
const CAMGOBEGI := Color("7ff2ff")

enum Evre { GIRIS, YOLDA, VARIS, BITTI }

static var _tek: Node

var hedef := ""
var ek := {}
var evre := Evre.GIRIS
var oran := 0.0                  # yükleme payı (perde yazar)
var bekledi_ms := 0
var nabiz_en_ms := 0             # ölçüm: kabin kapalıyken iki çizim arasındaki en uzun süre
var _kabin: Node
var _yuz: TextureRect
var _mat: ShaderMaterial
var _ip: Label
var _t := 0.0
var _fov := 70.0
var _yer0 := Transform3D.IDENTITY
var _kay := 0.0
var _hiz := 0.0
var _ses := {}
var _t0 := 0
var _son := 0
var _eski := 0
var _dis: SubViewport
var _girdap: Node
var _gordu := false
var _kendi := false
var _yazi := ["", ""]


static func suren() -> Node:
	return _tek if is_instance_valid(_tek) else null


static func basla(kapi: Node3D, pl: Player, p_hedef: String, p_ek: Dictionary) -> Node:
	var kendi: bool = p_ek.get("degistir") is Callable
	if suren() != null or GameState.changing:
		return null
	if not GameState._perde_olur():
		if kendi:
			(p_ek["degistir"] as Callable).call()
		else:
			GameState.change_scene(p_hedef, true)
		return null
	var y: CanvasLayer = (load("res://scripts/acikdunya/buro_yolculuk.gd") as GDScript).new()
	_tek = y
	y.name = "BuroYolculuk"
	y.hedef = p_hedef
	y.ek = p_ek.duplicate()
	y._kabin = kapi.kabin
	kapi.get_tree().root.add_child(y)
	y._basla(kapi, pl)
	return y


func _basla(kapi: Node3D, pl: Player) -> void:
	layer = 119
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cam := get_viewport().get_camera_3d()
	_fov = cam.fov
	_yer0 = kapi.global_transform.affine_inverse() * cam.global_transform.orthonormalized()
	if is_instance_valid(pl):
		pl.frozen = true
		pl.velocity = Vector3.ZERO
	GameState.changing = true        # çantaya, haritaya, duraklatmaya basılmasın (change_scene'den hemen önce iner)
	_kabin.reparent(self)
	_yazilar()
	_kabin.on_kanat(1.0)
	_kabin.dolu(_yer0, _fov)
	_disari_cek(kapi, cam)
	_yuz = TextureRect.new()
	_yuz.texture = _kabin.doku()
	_yuz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_yuz.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_yuz.stretch_mode = TextureRect.STRETCH_SCALE
	_yuz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = EKRAN
	_yuz.material = _mat
	add_child(_yuz)
	_ip = Label.new()                # uzun yüklemede yükleme ekranının ipuçlarından biri; baştan kurulur, saydam bekler
	_ip.text = TranslationServer.translate("UI_LOADTIP_%d" % (1 + randi() % LoadingScreen.TIPS))
	_ip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_ip.offset_left = 160.0
	_ip.offset_right = -160.0
	_ip.offset_top = -120.0
	_ip.offset_bottom = -44.0
	_ip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ip.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_ip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ip.add_theme_font_size_override("font_size", 19)
	_ip.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90))
	_ip.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_ip.add_theme_constant_override("outline_size", 6)
	_ip.modulate.a = 0.0
	add_child(_ip)
	for a in ["footstep_office_1", "door_metal", "machine_spin", "timer_tick", "ui_confirm", "machine_jump"]:
		_ses[a] = Audio._load(Audio.SFX_DIR + a + ".ogg", false)      # bellekte dursun: kurulumun ortasında diskten okunmasın


## Girdabın iki yazısı ve kabinin kadranı. Kuşatma sayfasıysa bugünkü zaman atlayışının yazılarının aynısı (Siege.jump_label)
func _yazilar() -> void:
	var a := String(ek.get("kalkis", ""))
	var b := String(ek.get("varis", ""))
	if a == "":
		a = BolumSirasi.jump_from_label()
	if a == "":
		a = String(ek.get("yil", "1453"))
	if b == "" and hedef == BolumSirasi.PROLOGUE and not GameState.flags.get("siege_bureau_done", false):
		b = TranslationServer.translate("UI_JUMP_BUREAU")
	if b == "" and hedef != "":
		b = BolumSirasi.jump_label(hedef)
	if b == "":
		b = "1453"
	_yazi = [a, b]
	_kabin.yazilar(a, b)


## Eşikten geriye bir kare: kapı kapanırken aralıktan geride kalan dünya görünür
func _disari_cek(kapi: Node3D, ana: Camera3D) -> void:
	_dis = SubViewport.new()
	_dis.size = Vector2i(1024, 1024)
	_dis.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_dis)
	var c := Camera3D.new()
	c.fov = 90.0
	c.near = 0.3
	c.far = ana.far
	c.cull_mask = ana.cull_mask & ~VM_KATMAN & ~(1 << 19)
	c.environment = ana.environment
	_dis.add_child(c)
	c.global_transform = kapi.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.6, 0.40))
	c.current = true
	_kabin.disarisi(_dis.get_texture())


func _process(d: float) -> void:
	match evre:
		Evre.GIRIS:
			_giris(minf(d, 0.05))
		Evre.YOLDA:
			if not (GameState._loader is LoadingScreen and GameState._loader.get("gecis") == self):
				_bekle_adim(d)
				_yokla()
		Evre.VARIS:
			_varis(d)


# ---------------------------------------------------------------- kabine giriş

func _giris(d: float) -> void:
	var on := _t
	_t += d
	var y := smoothstep(0.0, 0.95, _t)
	var p := _yer0.origin.lerp(KABIN_ORTA, y).lerp(KABIN_ARKA, smoothstep(0.95, 1.75, _t))
	p.y += sin(_t * 11.0) * 0.018 * (1.0 - y)
	var e0 := _yer0.basis.get_euler()
	var duz := smoothstep(0.0, 0.45, _t)
	var don := smoothstep(0.72, 1.50, _t)
	var yaw := lerp_angle(e0.y, 0.0, duz) + PI * don
	var eg := lerpf(e0.x, 0.0, duz) + 0.20 * smoothstep(1.35, 1.95, _t)      # kapanan kapıdan üstteki kadrana kalkar
	_kabin.dolu(Transform3D(Basis.from_euler(Vector3(eg, yaw, 0)), p), _fov)
	for a: float in [0.22, 0.62, 1.05]:
		if on < a and _t >= a:
			Audio.sfx("footstep_office", -12.0, 0.92)
	if on < 0.35 and _t >= 0.35:
		Audio.sfx("door_metal", -9.0, 0.95)
	_kabin.arka_kanat(1.0 - smoothstep(0.35, 1.10, _t))
	_kabin.on_kanat(1.0 - smoothstep(1.15, 1.90, _t))
	if on < 1.15 and _t >= 1.15:
		Audio.sfx("door_metal", -6.0)
	if _t >= 2.05:
		Audio.sfx("machine_spin", -6.0, 1.15)
		evre = Evre.YOLDA
		_t = 0.0
		_degistir()


# ---------------------------------------------------------------- sahne kabin kapalıyken değişir

func _degistir() -> void:
	_kabin.disarisi(null)
	_t0 = Time.get_ticks_msec()
	_son = _t0
	var sc := get_tree().current_scene
	_eski = sc.get_instance_id() if sc else 0
	kapandi.emit()
	if ek.get("degistir") is Callable:
		await get_tree().process_frame
		await (ek["degistir"] as Callable).call()
		await get_tree().process_frame
		GameState.changing = false
		_sahne_kuruldu()
		return
	GameState.changing = false
	if GameState._loader == null:
		var p := PERDE.new()
		p.gecis = self
		GameState.add_child(p)
		GameState._loader = p
	GameState.change_scene(hedef, true)
	# Kuşatma sayfası değilse (ana hikâye) atlayışın yazısı yoktur: aynı girdap kapının yazılarıyla oynasın. Büro önsözü kendi girdabını oynatır
	if GameState.changing and GameState.pending_jump.is_empty() and hedef != BolumSirasi.PROLOGUE:
		GameState.pending_jump = {"from": _yazi[0], "to": _yazi[1], "caption": _not()}
		_kendi = true


func _not() -> String:
	return String(ek.get("not_", TranslationServer.translate("UI_JUMP_CAP_%d" % (1 + absi(hash(hedef)) % 4))))


## Perde (ortu_perde.gd) her karede ve kurulumun içindeki her nabızda çağırır: yalnız gölgelendirici değeri, ışık ve saydamlık değişir
func _bekle_adim(d: float) -> void:
	if evre != Evre.YOLDA:
		return
	var now := Time.get_ticks_msec()
	nabiz_en_ms = maxi(nabiz_en_ms, now - _son)
	_son = now
	var on := _t
	_t = (now - _t0) / 1000.0
	_yolda(_t, minf(d, 0.2))
	_ip.modulate.a = move_toward(_ip.modulate.a, 0.9 if _t > 3.5 else 0.0, minf(d, 0.25) * 1.2)
	if int(on / 2.7) != int(_t / 2.7):
		Audio.sfx("machine_spin", -15.0, 0.75)


func _yolda(t: float, d: float) -> void:
	var g := smoothstep(0.0, 0.8, t)
	_hiz = lerpf(1.5, 8.5, smoothstep(0.0, 1.8, t))      # hücre / sn
	var on := _kay
	_kay += _hiz * d
	_kabin.kadran(_kay, clampf(_hiz * d * 0.9, 0.0, 0.8), _kay > 1.0)
	if int(on) != int(_kay) and int(_kay) % 2 == 0:
		Audio.sfx("timer_tick", -17.0, 0.9)
	var tit := 1.0 + 0.10 * sin(t * 9.0) * sin(t * 3.7) - 0.35 * float(sin(t * 1.3) > 0.985)
	_kabin.lamba(Color("fff0d6").lerp(CAMGOBEGI, g), lerpf(1.0, 1.25, g) * tit)
	_mat.set_shader_parameter("ton", g)
	_mat.set_shader_parameter("isik", tit)
	_mat.set_shader_parameter("sars", Vector2(sin(t * 41.0), sin(t * 53.0 + 1.0)) * 0.0011 * g)


## Perdesiz değişimde yeni sahnenin hazır olduğuna burada bakılır; oyun testi anketi açıldıysa kabin onu kapatmasın
func _yokla() -> void:
	if ek.get("degistir") is Callable:
		return
	var sc := get_tree().current_scene
	visible = GameState.changing or (sc != null and sc.get_instance_id() != _eski)
	if sc != null and sc.get_instance_id() != _eski and sc.is_node_ready() and not GameState.changing:
		_sahne_kuruldu()


func _sahne_kuruldu() -> void:
	if evre != Evre.YOLDA:
		return
	evre = Evre.VARIS
	bekledi_ms = Time.get_ticks_msec() - _t0
	visible = true
	_t = 0.0
	layer = 19                       # girdabın (20) altında, HUD'un (10) üstünde: girdap kabinin görüntüsünü burar
	_kay = _kabin.son_hucre() - 2.2
	Audio.sfx("ui_confirm", -9.0)


# ---------------------------------------------------------------- varış

func _varis(d: float) -> void:
	_t += minf(d, 0.1)
	var son: float = _kabin.son_hucre()
	var u := clampf(_t / 0.9, 0.0, 1.0)
	_kabin.kadran(son - 2.2 * pow(1.0 - u, 3.0) + 0.10 * sin(u * PI) * u, 0.0, false)
	_ip.modulate.a = move_toward(_ip.modulate.a, 0.0, d * 3.0)
	if _gordu:
		if not is_instance_valid(_girdap) or not _girdap.is_inside_tree():
			_bitir()
		return
	var h := _hud()
	if h != null:
		for c in h.get_children():
			if c is TimeVortex:
				_gordu = true
				_girdap = c
				# Girdap bitince ekran beyazdır (Hud beyazı tutar): kabin aynı karede kalkar
				c.tree_exiting.connect(func() -> void: visible = false, CONNECT_ONE_SHOT)
				return
	# Bölüm karartmasını koruyorsa başlık kartı (girdapla) az sonra gelir; sahne açıkta ise girdabı burası oynatır
	var acik: bool = h == null or h._fade.color.a < 0.5
	if _t > (1.0 if acik else 4.0):
		_girdap_oynat()


func _hud() -> Hud:
	var sc := get_tree().current_scene
	for n in get_tree().get_nodes_in_group("hud"):
		if not n.is_queued_for_deletion() and (sc == null or sc == n or sc.is_ancestor_of(n)):
			return n as Hud
	return null


## Bölüm girdap oynatmadı (başlık kartı yok ya da sahne aynı kaldı): burada oynar, beyazdan açılır
func _girdap_oynat() -> void:
	evre = Evre.BITTI
	if _kendi or not GameState.pending_jump.is_empty():
		GameState.pending_jump = {}
	var v := TimeVortex.new()
	get_tree().root.add_child(v)
	await v.play_text(_yazi[0], _yazi[1], 1.9, false, _not())
	_yuz.visible = false
	_ip.visible = false
	var b := ColorRect.new()
	b.color = Color.WHITE
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b)
	v.queue_free()
	var tw := create_tween()
	tw.tween_property(b, "color:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_bitir()


func _bitir() -> void:
	evre = Evre.BITTI
	_tek = null
	print("BUROYOL %s kapali_ms=%d en_uzun_ara_ms=%d girdap=%s" % [hedef.get_file().get_basename(), bekledi_ms, nabiz_en_ms, "bolum" if _gordu else "kendi"])
	bitti.emit()
	queue_free()


func _exit_tree() -> void:
	if _tek == self:
		_tek = null

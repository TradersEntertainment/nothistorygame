class_name Player
extends CharacterBody3D
## Birinci şahıs oyuncu (Tolga). Yürür, koşar, zıplar, bakar ve
## E ile önündeki etkileşim alanıyla (katman 2) etkileşir.
const GDeri_ := preload("res://scripts/npc/g_deri.gd")      # G28: yeni karakter modelleri anahtarı (GDeri_.acik())

signal interacted(id: String)
signal focus_changed(id: String)
## Elde tutulan eşya kullanıldı: target = bakılan etkileşim kimliği ("" = kendine/boşluğa)
signal item_used(target: String, item: String)

const WALK := 3.2
const RUN := 5.2
const JUMP := 3.6
const MOUSE_SENS := 0.0022
const EYE := 1.62
## Oyuncunun yalnız gölge atan gövdesi (birinci şahısta gövde çizilmez; yerde yalnız eldeki eşyanın gölgesi kalıyordu)
const ShadowBody := preload("res://scripts/player/shadow_body.gd")

var frozen := false:
	set(v):
		# Kendine bakış sürerken oyuncu donuk kalır; bölümün o sırada istediği saklanır, bakış bitince uygulanır
		# (eskiden bakış bitince eski değer yazılıyor, bu arada başlayan sahnede oyuncu serbest kalıyordu)
		_don_istek = v
		v = v or _outfit_busy
		var was := frozen
		frozen = v
		if v and traversal:
			traversal.cancel()
		if was and not v and is_inside_tree():
			_on_released.call_deferred()
## "walk": klavyeyle yürüme. "script": yatay hız bölüm betiğinden gelir (koşu, yüzme).
var move_mode := "walk"
var script_velocity := Vector3.ZERO
var gravity_on := true
## Suda: kamera dalgayla hafifçe iner kalkar ve yana yatar.
var floating := false:
	set(v):
		floating = v
		if v and yuzme == null and is_inside_tree():
			yuzme = (load("res://scripts/player/yuzme.gd") as GDScript).new(self)
			add_child(yuzme)
## Yüzme (scripts/player/yuzme.gd): kulaç, su, ekran ve ses; ilk yüzüşte kurulur. Bölüm su yüzünün yüksekliğini su_y ile verir
## (INF: gözün 25 cm altı), nefesi yuzme.nefes ile
var yuzme: Node3D
var su_y := INF
var _float_t := 0.0
var focus_id := ""
## Bakmadan etkileşim: bölüm her karede verir (ör. 22o: sepet elde, hendeğin kıyısındaysa "drop"). Boş değilse
## nişangâhın gösterdiği nesnenin yerine geçer; E bu kimliği gönderir.
var zone_focus := ""
## At üstünde (binek.gd): hiçbir şeye odaklanılmaz, E yalnız attan indirir (devrilmiş araba atın sırtından kaldırılıyordu)
var odak_kapali := false
var camera: Camera3D
var _ray: RayCast3D
var _bob := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _shake := 0.0
var hand: Node3D
var _thumb: Node3D
var rig: HandRig               # Tolga/Hikmet'in eli (Nihat'ta tarayıcı: null)
var _red_light: MeshInstance3D
## Yerine sabit (kayıkta kürekte): hareket ve zıplama kapalı, bakış açık; konumu bölüm verir, Space bölüme kalır.
var pinned := false
## Kılıç dövüşü (Duel): fare yalnız yön seçer, kamera lock_target'a kilitlenir; eşya ve tekme kapalı.
var combat := false
var lock_target: Node3D
## Merdivende: tutunulan merdiven ve üzerindeki yükseklik (m)
var ladder: Ladder = null:
	set(v):
		# Merdivenden düşen ya da bırakan yarım saniye yeniden tutunmaz (41O'da torba düşürüyor, W basılı olduğu için tırmanış sürüyordu)
		if v == null and ladder != null:
			_ladder_cool = maxf(_ladder_cool, 0.5)
		ladder = v
var _ladder_t := 0.0
var _ladder_cool := 0.0
## Merdivende yana sarkma (A/D, -1 sol … 1 sağ, metre): kaynar yağ ve taş merdivenin ortasından iner
var ladder_side := 0.0
const SARKMA := 0.55                   # merdivende A/D ile yana sarkma (m)
## Tepeden çıkılmaz: W ile en üst basamakta kalınır (30o kaçışında merdivene tepeden tutunulur; W'ye basılı koşan oyuncu
## merdivenden yine sur yoluna çıkıp duruyordu)
var ladder_no_top := false
## Merdivene tutunulmaz: iki elle birini taşırken (26: Giustiniani kucaktayken merdivene tutunup sura çıkılıyordu)
var merdiven_yok := false
var _hand_shown := false
var _hand_base := Vector3(0.24, -0.19, -0.4)
var _hand_rot_base := Vector3(12, -14, 0)
var _hand_tween: Tween
## El canlılığı (_animate_hands): nefes, yürüme/koşma salınımı, bakışla gecikme, havada ve suda hareket, savrulma
var _hand_t := 0.0
var _hand_sway := Vector2.ZERO
var _last_yaw := 0.0
var _last_pitch := 0.0
var _last_hand_pos := Vector3.ZERO
var _flail_t := 0.0
var _stroke := 0.0
## Boştaki sol el: suda kulaç atar, düşerken savrulur, bir şeye uzanıp tutunur (reach_grab)
var free_hand: Node3D
var free_rig: HandRig
var _free_curl := -15.0
var _free_base := Vector3(-0.25, -0.21, -0.42)
var _grab := false
var _grab_local := Vector3.ZERO
## Gösterilen eşya (show_prop, show_badge): sol el onu tutar (eskiden kart, kitap, çay havada asılı duruyordu)
var _prop_item: Node3D
var leg: Node3D
## Birinci şahıs el görünümü: "tolga" (redingot) ya da "hikmet" (çizgili pijama).
var hand_style := "tolga"
## Bölüm 1, kostümden önce: Tolga pijamalı (kol, ayna, V, fotoğraf modu). Varsayılan false: başka hiçbir yerde etkisi yok.
var pyjama := false
const PJ_SLEEVE := Color("a8c0df")
const PJ_STRIPE := Color("f1ead6")
var free_hold := Vector3.INF:  # sol el kameranın yerelindeki bu noktayı tutar (kürek sapı); INF: tutmaz
	set(v):
		free_hold = v
		if v != Vector3.INF and not _kept.is_empty():
			sheathe_blade.call_deferred()
		# Yeni bir tutuş, süren uzanmayı (reach_grab) bırakır: 30O'da yaralıyı kaldırırken uzanan sol el bırakılmıyor,
		# taşırken ekranın ortasında havada kalıyordu (yükü tutması gerekirken)
		if v != Vector3.INF:
			_grab = false        # yük ya da sap iki el ister: kılıç kınına
		else:
			free_eksen = Vector3.ZERO
## G38: sol yumruğun kavradığı sapın ekseni (kameranın yerelinde): yumruk ona göre döner, başparmak eksenin + ucuna bakar.
## ZERO: eski sabit duruş. sol_tut() yazar, free_hold bırakılınca (INF) kendiliğinden sıfırlanır
var free_eksen := Vector3.ZERO
## Kapalı yumruğun içi, elin (bileğin) yerelinde: kol modelinin parmak kemiklerinden ölçüldü. Kavranan sap buradan geçer
## (free_hold bileğin yeridir: eşya oraya konunca bileğin üstünde, parmakların dışında kalıyordu)
const YUMRUK := Vector3(0.0, -0.028, -0.082)
var eye_rest := EYE          # eğilince dönülen göz yüksekliği (Bölüm 16'da tavuk: eğilince insan boyuna çıkıyordu)
var step_voice := ""          # boş değilse adım sesi bundan (Bölüm 16'da tavuk); el ve kıyafet hand_style'da kalır
## Göz yüksekliği ve hız çarpanı (Bölüm 16: tavuk yüksekliğinde kamera)
var eye_height := EYE
var speed_mult := 1.0          # bölümün kendi temel hızı
## İşlerin adlı hız çarpanı: aynı anda birkaç iş sürebilir (yük, çamur, omuzdaki yaralı); gerçek hız hepsinin çarpımıdır, biten iş
## yalnız kendi adını geri alır. Yük, zemin, yara gibi her İŞ bunu kullanır; `speed_mult = 1.0` öbür işin yavaşlığını siler.
##   player.hiz_ver("yuk", 0.7)   ·   player.hiz_al("yuk")   ·   player.hiz() → şu anki toplam çarpan
var _hizlar := {}


func hiz_ver(ad: String, carpan: float) -> void:
	_hizlar[ad] = carpan


func hiz_al(ad: String) -> void:
	_hizlar.erase(ad)


func hiz() -> float:
	var h := speed_mult
	for ad: String in _hizlar:
		h *= float(_hizlar[ad])
	return h


## Can (kuşatma): ok, gülle ve kılıç darbesi düşürür. Oyuncu ölmez: 0'da yere düşer, kısa kararmadan sonra 40 canla
## kalkar; bölüm `downed` sinyaliyle kendi cezasını uygular. Son darbeden 4 sn sonra yavaşça dolar (dövüşte dolmaz).
signal hurt_taken(amount: float)
signal downed
const MAX_HP := 100.0
var hp := MAX_HP
var is_down := false
var downs := 0
var _hurt_t := 99.0
var _heart_t := 0.0
var _hp_layer: CanvasLayer
var _hp_bar: Control
## Kendine bakış: fes/kaftan değişince ya da V tuşuyla kısa bir üçüncü şahıs çekimi (yalnızca Tolga)
var outfit_enabled := true
var _outfit_busy := false
var _don_istek := false
var _outfit_pending := false
var _last_fez := -1
var _last_kaftan := -1
var _fez_key_t := 0.0
var scanner_screen: MeshInstance3D
const Tarayici := preload("res://scripts/player/tarayici.gd")
var tarayici: Tarayici           # Nihat'ın tarayıcısı: ekran, yakınlık bipi, G ile dalga, cep
var kalkan: Node                 # kendini koruma: kalkan kaldırma, nişancıya karşı yana atılma (scripts/player/kalkan.gd)
## Elde tutulan: 0 = Telsiz-Kumanda, 1..5 = çantadaki eşya. Bölüm betiği item_handler ile
## bir eşya-karakter eşleşmesini kendisi işleyebilir (true dönerse genel tepki oynamaz).
var held := 0
var item_handler: Callable
## Serbest saat bölümlerinde tırmanma, kenardan çıkma, alçak engelin üstünden atlama (Traversal).
var can_climb := false
var traversal: Traversal
var _stagger := 0.0
var _nihat_refused := false
var _remote_model: Node3D
var _held_model: Node3D
var _item_busy := false
## Nihat'ın Büro donanımı (uçuş, görünmezlik): Nihat bölümleri enable_nihat_powers ile açar.
var powers: NihatPowers
var his: HareketHis              # hareket hissi: kamera, iniş, düşüş, havada kollar (scripts/player/hareket_his.gd)
## Zıplama: coyote (kenardan çıktıktan sonra) ve tampon (inmeden hemen önce basılan) süreleri. Coyote zıplaması
## menzili uzatmaz: dikey hız, kenarda zıplansaydı o an olacak hızdır (bkz. _zipla_hiz).
const COYOTE := 0.1
const ZIPLA_TAMPON := 0.1
var _hava_t := 0.0
var _zipladi := false
var _zipla_tampon := 0.0
var ritim_tusu := false          # bölüm Space'i kendi ritmine aldı: zıplama kapalı


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--hareket-butce":
			_butce = true
		elif a.begins_with("--hareket-kare=") and not get_tree().root.has_node("HareketGez"):
			# Hareket hissi kareleri (tests/_fizik/hareket_gez.gd; yalnız bu argümanla, paketli oyunda yok)
			var gz: Node = (load("res://tests/_fizik/hareket_gez.gd") as Script).new()
			gz.name = "HareketGez"
			get_tree().root.add_child.call_deferred(gz)
	GameState.combat = {}
	GameState.en_dusuk_zorluk = int(GameState.settings.get("difficulty", 1))
	add_to_group("player")      # yürüyen halk (Walker) oyuncunun içinden geçmesin diye onu bulur
	GameState.bag_changed.connect(_on_bag_changed)
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	shape.shape = cap
	shape.position.y = 0.875
	add_child(shape)
	collision_mask = 1

	camera = Camera3D.new()
	camera.position.y = eye_height
	camera.fov = float(GameState.settings.get("fov", 72.0))
	camera.near = 0.05
	add_child(camera)
	GameState.settings_changed.connect(func():
		if is_instance_valid(camera):
			camera.fov = float(GameState.settings.get("fov", 72.0)))
	camera.current = true

	his = HareketHis.new(self)
	add_child(his)
	kacinma = Kacinma.new(self)
	kalkan = (load("res://scripts/player/kalkan.gd") as GDScript).new(self)
	kalkan.name = "Kalkan"
	add_child(kalkan)
	yuz_ara = (load("res://scripts/npc/yuz_ara.gd") as GDScript).kur(self)
	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -2.4)
	_ray.collision_mask = 2
	_ray.collide_with_areas = false
	camera.add_child(_ray)
	_build_hand()
	_build_free_hand()
	_build_leg()
	var shadow_body := ShadowBody.new()
	add_child(shadow_body)
	shadow_body.setup(self)
	add_child(TutanEl.new(self))
	# Görünen her arazi basılır: seviyelerin kendi arazilerinden çarpışması unutulanlar (Bölüm 33o'da yamaç yalnız
	# görüntüydü, iskeleden düşen haritanın altına iniyordu) burada kendiliğinden katılaşır
	_terrain_scan.call_deferred()
	if GameState.exitcheck and not get_tree().root.has_node("ExitCheck"):
		var ec: Node = load("res://tests/exit_check.gd").new()
		ec.name = "ExitCheck"
		get_tree().root.add_child.call_deferred(ec)


## Birinci şahıs eller, taşınan eşya, fener vb. oyuncu kamerasına bağlı. Ara sahne kamerası (1'in açılışında sokaktan
## garaja süzülen kamera) etkinken bunlar dünyada oyuncunun durduğu yerde havada görünüyordu ("biz oraya gitmeden
## garajda bizim kolumuz var"). Oyuncu kamerası etkin değilken kameraya bağlı görüntüler ayrı bir katmana alınır ve
## etkin kamera o katmanı çizmez; oyuncu kamerasına dönülünce eski katmanlarına döner.
const VM_LAYER := 1 << 18
var _vm_hidden: Array = []
var _vm_was_current := true
var _vm_t := 0.0
func _vm_sync(delta: float) -> void:
	if camera == null:
		return
	var cur := camera.current
	if cur:
		if not _vm_was_current:
			for w in _vm_hidden:
				var g = (w as WeakRef).get_ref()
				if g is GeometryInstance3D and (g as Node).has_meta("vm_layers"):
					(g as GeometryInstance3D).layers = int((g as Node).get_meta("vm_layers"))
					(g as Node).remove_meta("vm_layers")
			_vm_hidden.clear()
		_vm_was_current = true
		return
	var other := get_viewport().get_camera_3d() if is_inside_tree() else null
	if other == null or other == camera:
		return
	if other.cull_mask & VM_LAYER:
		other.cull_mask &= ~VM_LAYER
	_vm_t -= delta
	if _vm_was_current or _vm_t <= 0.0:
		_vm_t = 0.25
		for n in camera.find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			if not gi.has_meta("vm_layers"):
				gi.set_meta("vm_layers", gi.layers)
				_vm_hidden.append(weakref(gi))
			gi.layers = VM_LAYER
	_vm_was_current = false


func _process(_delta: float) -> void:
	if not _butce:
		_kare_adim(_delta)
		return
	var t0 := Time.get_ticks_usec()
	_kare_adim(_delta)
	_butce_us += Time.get_ticks_usec() - t0
	_butce_say()


func _kare_adim(_delta: float) -> void:
	_interpolate_camera()
	_vm_sync(_delta)
	_kol_denetle(_delta)
	if _cam != null and not _cam_pocket and (combat or ladder != null or is_down \
			or (pinned and not _cam_up and Time.get_ticks_msec() > _cam_keep_ms)):
		_cam_stow(true)                      # dövüşte, merdivende, yerdeyken makine cepte; kürekteyken yalnız kadrajda
	if hand_style != "tolga" or not outfit_enabled or GameState.autotest or GameState.shots_dir != "":
		return
	var fez := 1 if GameState.flags.get("fez", true) else 0
	var kaftan := 1 if GameState.flags.get("has_kaftan", false) else 0
	# Fes yalnızca oyuncu H'ye bastıysa (kovalamacada düşen fes kamerayı döndürmesin); kaftan her zaman
	if Input.is_action_just_pressed("fez"):
		_fez_key_t = 0.6
	_fez_key_t = maxf(0.0, _fez_key_t - _delta)
	if _last_fez >= 0 and ((fez != _last_fez and _fez_key_t > 0.0) or kaftan > _last_kaftan):
		_outfit_pending = true
	_last_fez = fez
	_last_kaftan = kaftan
	if _outfit_pending and acele():
		_outfit_pending = false       # kaçışta birikip "KOŞ!" anında açılmasın
	if _outfit_pending and not frozen and not _outfit_busy:
		_outfit_pending = false
		outfit_view()


## Kaçış, dövüş ya da süreli an: oyuncuyu donduran bakışlar (V, H'den sonraki bakış, selfie) o sırada açılmaz, açıksa
## kesilir. 2'nin koşusunda bakış 2,6-3,2 sn sürüyor, kadırga ilerleyip oyuncuyu yakalıyordu.
func acele() -> bool:
	if combat or is_down or floating or pinned or ladder != null or move_mode == "script" or (traversal != null and traversal.state != ""):
		return true
	if not is_inside_tree():
		return false
	var h := get_tree().get_first_node_in_group("hud") as Hud
	return h != null and h.sureli_an()


func _unhandled_input(event: InputEvent) -> void:
	if _item_input(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("outfit") and not frozen and hand_style == "tolga" and step_voice == "" and not _outfit_busy:
		if outfit_enabled:
			outfit_view(3.2)
		get_viewport().set_input_as_handled()
		return
	if frozen:
		# Konuşma sırasında yürünmez ama etrafa bakılır
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _dialogue_look():
			var inv0 := -1.0 if GameState.settings.get("invert_y", false) else 1.0
			_yaw(-event.relative.x * MOUSE_SENS * float(GameState.settings["mouse"]))
			camera.rotation.x = clampf(camera.rotation.x - inv0 * event.relative.y * MOUSE_SENS * float(GameState.settings["mouse"]), deg_to_rad(-85), deg_to_rad(85))
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if combat and lock_target != null:
			return
		var inv := -1.0 if GameState.settings.get("invert_y", false) else 1.0
		_yaw(-event.relative.x * MOUSE_SENS * float(GameState.settings["mouse"]))
		camera.rotation.x = clampf(camera.rotation.x - inv * event.relative.y * MOUSE_SENS * float(GameState.settings["mouse"]), deg_to_rad(-85), deg_to_rad(85))
	elif event.is_action_pressed("interact") and focus_id != "" and not is_down:      # yerdeyken etkileşim yok
		if powers:
			# Söz sürerken E sözü geçer: bölüm etkileşimi reddetse bile Zaman Perdesi düşüyordu
			var hk := get_tree().get_first_node_in_group("hud") as Hud
			if hk == null or not (hk.line_open or hk.chain_busy()):
				powers.before_interact(focus_id)
		hand_gesture("reach")
		if focus_id.begins_with("mg:"):
			_start_minigame(focus_id.trim_prefix("mg:"))
		elif focus_id.begins_with("npc:") or focus_id.begins_with("ev:"):
			SideEvents.interact(focus_id, get_tree().get_first_node_in_group("hud") as Hud)
		else:
			_etk_kare = Engine.get_process_frames()
			var h := get_tree().get_first_node_in_group("hud") as Hud
			var once := h.prompt_text() if h else ""
			var id := focus_id
			interacted.emit(id)
			if once != "":
				_istem_tazele(id, once)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and focus_id == "" and merdiven_inis():
		get_viewport().set_input_as_handled()


## Etkileşimi başlatan basış aynı karede, onun açtığı işin tuşu da sayılmasın (31o: hasırı seren E hasırı hemen sabitliyordu).
## `interacted` ile açılan bir işi yoklayarak dinleyen bölüm Input.is_action_just_pressed("interact") yerine bunu sorar.
var _etk_kare := -1


func e_taze() -> bool:
	return Input.is_action_just_pressed("interact") and Engine.get_process_frames() != _etk_kare


## Sahnedeki LowPoly arazilerinden çarpışmasız olanları katılaştırır (dünyanın WorldWalk'u kendi arazilerini zaten
## katılaştırır: onlar atlanır). Seviyeler oyuncudan sonra da kurulabildiği için birkaç saniyede bir yeniden bakılır.
func _terrain_scan() -> void:
	if not is_inside_tree():
		return
	if get_node_or_null("TerrainScan") == null:
		var tm := Timer.new()
		tm.name = "TerrainScan"
		tm.wait_time = 3.0
		tm.autostart = true
		tm.timeout.connect(_terrain_scan)
		add_child(tm)
	for n in get_tree().get_nodes_in_group("lp_terrain"):
		var mi := n as MeshInstance3D
		if mi == null or mi.has_meta("solid_terrain") or mi.has_meta("no_walk") or not mi.is_inside_tree():
			continue
		var has_body := false
		for c in mi.get_children():
			if c is StaticBody3D:
				has_body = true
		var in_world := false
		var a := mi.get_parent()
		while a != null and not in_world:
			if a.get_node_or_null("WorldWalk") != null:
				in_world = true
			a = a.get_parent()
		if has_body or in_world:
			mi.set_meta("solid_terrain", true)
			continue
		LowPoly.solid(mi)
		if GameState.autotest:
			print("TERRAIN_SOLIDIFIED scene=%s node=%s" % [get_tree().current_scene.scene_file_path.get_file() if get_tree().current_scene else "", mi.get_path()])


## Güvenlik ağı: harita dışına (boşluğa) düşen oyuncu son sağlam bastığı yere döner. Bölümlerin kasıtlı
## düşüşleri (denize düşme, lağıma ışınlama) etkilenmez: yalnız son zeminin 20 m altına hızla düşerken devreye girer.
var _safe_pos := Vector3.INF
## Haritadan düşme koruması (bölüm kendi düşüş mekaniğini yönetiyorsa kapatır: denize düşme, kayık)
var fall_guard := true
var _safe_t := 0.0
var _safe_hist: Array = []
## Haritadan düşüp güvenli yere geri konunca (bölüm isterse ceza/replik ekler)
signal fell_off


func _fall_guard(delta: float) -> void:
	if is_on_floor():
		_safe_t -= delta
		if _safe_t <= 0.0:
			_safe_t = 0.4
			_safe_pos = global_position + Vector3(0, 0.1, 0)
			# Son birkaç sağlam nokta: en sonuncunun altı gitmiş olabilir (düşen kalas, uzaklaşan kayık); bir öncekine dönülür
			if _safe_hist.is_empty() or (_safe_hist[-1] as Vector3).distance_to(_safe_pos) > 1.0:
				_safe_hist.append(_safe_pos)
				if _safe_hist.size() > 12:
					_safe_hist.pop_front()
		return
	if powers and (powers.flying or powers.landing):
		return
	if not fall_guard or _safe_pos == Vector3.INF or velocity.y > -8.0 or global_position.y > _safe_pos.y - 20.0:
		return
	# Altında hâlâ zemin olan en yeni güvenli nokta (kayık, gemi, düşen kalas gibi gitmiş olanlar atlanır).
	# Hiçbiri kalmamışsa düşüş sürer ama koruma vazgeçmez: yeni bir sağlam nokta görülünce yine çalışır.
	var space := get_world_3d().direct_space_state
	var back := Vector3.INF
	var cands: Array = [_safe_pos]
	for i in range(_safe_hist.size() - 1, -1, -1):
		cands.append(_safe_hist[i])
	for c: Vector3 in cands:
		var q := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.3, c + Vector3.DOWN * 1.5)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and not (hit["collider"] is Node and (hit["collider"] as Node).get_parent() is RigidBody3D):
			back = c
			break
	if back == Vector3.INF:
		return
	global_position = back
	velocity = Vector3.ZERO
	ladder = null
	fell_off.emit()
	print("FALL_GUARD scene=%s" % (get_tree().current_scene.scene_file_path.get_file() if get_tree().current_scene else ""))


## Konuşma/ara sahne sırasında (oyuncu donmuşken) altı boş bir yere ışınlanan oyuncu düşmesin: bölüm betiği
## yanlış bir noktaya koyduysa (rıhtımın dışı, arazinin kenarı) hikâye akarken boşluğa ya da suya düşülüyordu.
## Altında 60 m içinde zemin yoksa yerinde tutulur; testler WARN_VOID_TELEPORT ile yakalar.
func _frozen_void_hold() -> bool:
	# Yalnız ışınlamadan hemen sonra (bir karede 1.5 m'den fazla yer değiştirme): bölümlerin kasıtlı düşüşleri
	# (denize atlama, kayıktan düşme) zeminden başlar, ışınlama değildir
	if _last_pos.distance_to(global_position) > 1.5:
		_tp_hold = 1.5
		_tp_frames = 0
		_unstick_in = 2      # yeni kurulan yerin çarpışması bir sonraki fizik karesinde gelir
	_last_pos = global_position
	if _unstick_in > 0:
		_unstick_in -= 1
		if _unstick_in == 0 and not frozen:
			_unstick()
	if _tp_hold <= 0.0:
		return false
	_tp_hold -= get_physics_process_delta_time()
	_tp_frames += 1
	# is_on_floor ışınlamadan önceki yerin bilgisidir; yeni yerde iki fizik karesi geçince sayılır
	if is_on_floor() and _tp_frames > 2:
		_tp_hold = 0.0       # zemine basıldı: ışınlama doğru (sonradan sökülen sahne uyarı sayılmaz)
		return false
	if not frozen or pinned or not fall_guard or not gravity_on or is_on_floor() or ladder != null:
		return false
	if powers and (powers.flying or powers.landing):
		return false
	# 60 m: gökten düşüş gibi kasıtlı ara sahne düşüşleri (altında zemin var) tutulmaz; yalnız gerçek boşluk (su, harita dışı)
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 60.0)
	q.exclude = [get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		# Işınlanılan yerin altında zemin var: ışınlama doğru. Bundan sonra bölümün sahneyi söküp yenisini kurması
		# (27'nin sonunda Galata silinip Büro kurulurken oyuncu donmuş bekler) boşluğa ışınlanma sayılmaz
		_void_frames = 0
		_tp_hold = 0.0
		return false
	# Aynı karede kurulan seviyenin çarpışması bir sonraki fizik karesinde gelir: kısa süreli boşluk uyarı sayılmaz.
	# Dünyanın yürünebilir katıları (WorldWalk) kareler boyunca kurulur: yavaş makinede ışınlanılan yerin zemini henüz
	# gelmemiş olabilir; kurulum bitene dek tutulur ama uyarı sayılmaz
	for ww in get_tree().get_nodes_in_group("world_walk"):
		if not ww.get("done"):
			velocity = Vector3.ZERO
			return true
	_void_frames += 1
	if _void_frames > 6 and not _void_warned:
		_void_warned = true
		print("WARN_VOID_TELEPORT scene=%s pos=%s" % [get_tree().current_scene.scene_file_path.get_file() if get_tree().current_scene else "", global_position])
	velocity = Vector3.ZERO
	return true


var _void_warned := false
var _tp_frames := 0
var _void_frames := 0
var _unstick_in := 0


## Işınlamadan (bölüm oyuncuyu bir yere koydu) ya da ara sahneden sonra gövde bir katının içindeyse en yakın boş yere
## alınır: çadırın, sandığın, duvarın içinde kalınmasın (Bölüm 24o'da fırtınada bir çadırın kenarının içinde
## başlanıyordu, hiçbir yöne gidilemiyordu). Birkaç santimlik sürtünme sayılmaz (yürüyünce çözülür); kürekte, suda,
## uçarken, merdivende ve tırmanırken yapılmaz. Yalnız ayağın altında zemin olan ve gövdenin sığdığı yere (en çok 3 m).
func _unstick() -> bool:
	if not is_inside_tree() or pinned or not gravity_on or move_mode != "walk" or ladder != null:
		return false
	if (powers and powers.flying) or (traversal and traversal.state != ""):
		return false
	var space := get_world_3d().direct_space_state
	var probe := CapsuleShape3D.new()
	probe.radius = 0.27
	probe.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = probe
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	var base := global_position
	q.transform = Transform3D(Basis(), base + Vector3(0, 0.9, 0))
	if space.intersect_shape(q, 1).is_empty():
		return false
	for r: float in [0.35, 0.7, 1.1, 1.6, 2.2, 3.0]:
		for k in 16:
			var a := TAU * k / 16.0
			var p := base + Vector3(sin(a), 0.0, cos(a)) * r
			var fh := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * 0.8, collision_mask, [get_rid()]))
			if fh.is_empty():
				continue
			var fp: Vector3 = fh["position"]
			q.transform = Transform3D(Basis(), fp + Vector3(0, 0.9, 0))
			if space.intersect_shape(q, 1).is_empty():
				global_position = fp + Vector3(0, 0.03, 0)
				velocity = Vector3.ZERO
				_last_pos = global_position
				return true
	return false
var _last_pos := Vector3.ZERO
var _tp_hold := 0.0


func _physics_process(delta: float) -> void:
	if not _butce:
		_fizik_adim(delta)
		return
	var t0 := Time.get_ticks_usec()
	_fizik_adim(delta)
	_butce_us += Time.get_ticks_usec() - t0


## Bütçe ölçümü (yalnız --hareket-butce ile): oyuncunun fizik ve kare güncellemesinin betik süresi, çizilen kare başına.
## 20 sn'de bir ve sahneden çıkarken HAREKETBUTCE satırı (tests/_fizik/hareket_butce.sh).
var _butce := false
var _butce_us := 0
var _butce_his_us := 0          # bunun içinde hareket hissinin (HareketHis.adim) payı
var _butce_kare := 0
var _butce_t := 0


func _butce_say() -> void:
	_butce_kare += 1
	var now := Time.get_ticks_msec()
	if _butce_t == 0:
		_butce_t = now
	elif now - _butce_t > 20000:
		_butce_yaz()
		_butce_t = now


func _butce_yaz() -> void:
	if _butce_kare > 0:
		print("HAREKETBUTCE sahne=%s kare=%d ms_kare=%.4f his_ms_kare=%.4f" % [get_tree().current_scene.scene_file_path.get_file() if get_tree() and get_tree().current_scene else "?",
			_butce_kare, _butce_us / 1000.0 / _butce_kare, _butce_his_us / 1000.0 / _butce_kare])


func _exit_tree() -> void:
	if _butce:
		_butce_yaz()


func _fizik_adim(delta: float) -> void:
	if kacinma.t >= 0.0 and (frozen or pinned or floating or move_mode == "script" or ladder != null or (powers and powers.flying) \
			or (GameState.autotest and _in_duel())):
		kacinma.birak()          # atılma sürerken merdiven/uçuş/ara sahne başladı: bırakılır (kamera yatık kalmasın)
	_health_tick(delta)
	_fall_guard(delta)
	if _ladder_hands and (ladder == null or frozen or pinned):
		_ladder_hands_off()          # merdivenden hangi yoldan çıkılırsa çıkılsın eller ve eşya geri gelir
	if _frozen_void_hold():
		_after_move(delta)
		return
	if gravity_on and not is_on_floor():
		velocity.y -= _gravity * delta
	elif not gravity_on:
		velocity.y = 0.0
	if powers and powers.flying:
		powers.fly(delta)
		_after_move(delta)
		return
	if pinned:
		# Yerine sabit (kayıkta kürekte): yürümez, zıplamaz, ama etrafa bakar; konumu bölüm verir
		velocity = Vector3.ZERO
		_after_move(delta)
		return
	if can_climb and traversal and traversal.physics(delta):
		if kacinma.t >= 0.0:
			kacinma.birak()      # atılırken duvara tutundu: atılma donuyor, kamera yatık kalıyor, damın üstünde kaldığı yerden sürüyordu
		_zipla_tampon = 0.0      # tutunmadan hemen önce basılan Boşluk damda kendiliğinden zıplatmasın
		_after_move(delta)
		return
	if _ladder_physics(delta):
		_after_move(delta)
		return
	if move_mode == "script" and not frozen:
		velocity.x = script_velocity.x
		velocity.z = script_velocity.z
		_zipla_iste(delta)
		var was_floor := is_on_floor()
		move_and_slide()
		if was_floor:
			step_up(script_velocity, delta)
		if can_climb and traversal:
			traversal.after_walk(delta)
		_after_move(delta)
		return
	if kacinma.t >= 0.0:
		kacinma.adim(delta)
		_after_move(delta)
		return
	var dir := Vector3.ZERO
	if not frozen:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		dir = (transform.basis * Vector3(input.x, 0, input.y)).normalized()
		# Boşluk + yana ya da geri: zıplamak yerine atılır (kacinma.gd)
		if not is_down and kacinma.iste(input, Input.is_action_just_pressed("jump")):
			_zipla_tampon = 0.0
			if kacinma.t >= 0.0:
				_after_move(delta)
				return
		elif not is_down and _zipla_iste(delta):
			if hand_style == "nihat" and not can_climb and not _nihat_refused:
				_nihat_wall()
		if kacinma._kenar > 0.0:
			dir = kacinma.yurume(dir)
	else:
		_zipla_tampon = 0.0
	var speed := (RUN if Input.is_action_pressed("sprint") else WALK) * hiz() * _wound_mult() * float(kalkan.hiz())
	if _stagger > 0.0:
		_stagger = maxf(0.0, _stagger - delta)
		speed *= lerpf(1.0, 0.3, clampf(_stagger / 0.5, 0.0, 1.0))
	_ivmelen(dir * speed, speed, delta)
	var want := Vector3(velocity.x, 0.0, velocity.z)
	var on_floor := is_on_floor()
	move_and_slide()
	if on_floor and not frozen:
		step_up(want, delta)
	if not frozen and not pinned:
		_separate_from_persons()
	if can_climb and traversal:
		traversal.after_walk(delta)
	_after_move(delta)


## Yerde ivmelenme: tam hıza ≈0,16 sn'de varılır (eskiden 0,1 sn, "anahtarla açılan" his), bırakınca ≈0,14 sn'de
## durur; koşarken ters yöne dönüşte hız biraz daha geç döner (takım elbiseli gövde hafifçe savrulur: ≈0,22 sn).
## Havada eskisi gibi (speed * 10/sn): zıplama menzili ve havada yön değiştirme aynı kalır. Tepe hız aynı.
func _ivmelen(want: Vector3, speed: float, delta: float) -> void:
	if speed <= 0.01 and is_on_floor():
		# Yere serilen (ya da hızı sıfırlanan) oyuncu durur: adım hızla çarpıldığı için 0 kalıyor, koşarken düşen 13 m kayıyordu
		var dur := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, WALK / 0.14 * delta)
		velocity.x = dur.x
		velocity.z = dur.y
		return
	if not is_on_floor() or speed <= 0.01:
		velocity.x = move_toward(velocity.x, want.x, speed * delta * 10.0)
		velocity.z = move_toward(velocity.z, want.z, speed * delta * 10.0)
		return
	var cur := Vector2(velocity.x, velocity.z)
	var hedef := Vector2(want.x, want.z)
	var rate := speed / 0.16
	if hedef.length_squared() < 0.0001:
		rate = speed / 0.14
	elif cur.length() > WALK * 0.8 and cur.normalized().dot(hedef.normalized()) < 0.2:
		rate = speed / 0.22
	cur = cur.move_toward(hedef, rate * delta)
	velocity.x = cur.x
	velocity.z = cur.y


## Zıplama isteği: tampon (yere inmeden 0,1 sn önce basılan sayılır) ve coyote (kenardan çıktıktan sonra 0,1 sn).
## Coyote zıplamasının dikey hızı kenarda zıplansaydı o an olacak hız: menzil ve tepe kenarınkini aşmaz.
func _zipla_iste(delta: float) -> bool:
	if is_on_floor():
		_hava_t = 0.0
		_zipladi = false
	else:
		_hava_t += delta
	if ritim_tusu or _ritimde():      # Space kürek, halat, çekiç ritminin: Tolga her çekişte zıplamasın
		_zipla_tampon = 0.0
		return false
	if Input.is_action_just_pressed("jump"):
		_zipla_tampon = ZIPLA_TAMPON
	elif _zipla_tampon > 0.0:
		_zipla_tampon = maxf(0.0, _zipla_tampon - delta)
	if _zipla_tampon <= 0.0 or not gravity_on:
		return false
	if is_on_floor():
		velocity.y = JUMP
		his.zipladi(0.0)
	elif not _zipladi and _hava_t <= COYOTE and velocity.y <= 0.0:
		velocity.y = _zipla_hiz(_hava_t)
		his.zipladi(_hava_t)
	else:
		return false
	_zipla_tampon = 0.0
	_zipladi = true
	return true


## Ekranda ritim göstergesi (RowMeter) çalışıyor mu
func _ritimde() -> bool:
	for m in get_tree().get_nodes_in_group("ritim_olcer"):
		if m.enabled:
			return true
	return false


## Kenardan c sn sonra zıplayınca: kenarda zıplanmış olsaydı o anda sahip olunacak dikey hız (JUMP − g·c). Yol,
## kenar zıplamasının yolunun J·c kadar aşağı kaydırılmışıdır: her kot farkında menzil ve tepe kenarınkinden kısa kalır
## (ilk sürümde uçuş süresini eşitleyen hız, derin inişlerde menzili 0,3 m uzatıyordu: dh 5,8 m'de 7,9 → 8,2).
func _zipla_hiz(c: float) -> float:
	return JUMP - _gravity * c


## Alçak basamak (eşik, kaldırım, taş basamak, moloz, alçak sahanlık; en çok STEP_H) zıplamadan çıkılır. Önü kapanınca
## gövde basamak yüksekliği kadar kalkar, biraz ilerler ve basamağın üstüne iner; kamera yumuşakça yetişir. Üstte yer
## yoksa, yukarıda da önü kapalıysa (duvar) ya da basılan yüz yürünmeyecek kadar dikse bir şey yapmaz. (Eskiden yalnız
## ~9 cm'lik pürüz yürünüyordu: 15 cm'lik moloz basamağı ve 40 cm'lik kilise basamağı için her seferinde zıplamak
## gerekiyordu.) Tavuk boyunda (göz alçakken) basamak da oranla alçalır. Fizik denetiminin botu da bunu çağırır.
const STEP_H := 0.42
var _cam_dy := 0.0      # basamak çıkınca kameranın gövdeye göre geride kalan yüksekliği (sıfıra yumuşakça iner)


func step_up(want: Vector3, delta: float) -> bool:
	var sp := Vector2(want.x, want.z).length()
	if sp < 0.2 or velocity.y > 0.5:
		return false
	var blocked := false
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		if n.y < 0.7 and n.x * want.x + n.z * want.z < 0.0:
			blocked = true
			break
	if not blocked:
		return false
	var h := STEP_H * clampf(eye_height / EYE, 0.2, 1.0)
	var fwd := Vector3(want.x, 0.0, want.z) / sp * maxf(sp * delta, 0.12)
	var col := KinematicCollision3D.new()
	# Tam basamak boyu, sonra daha alçak kalkış: basamağın üstünde tavan varsa (alçak kapının eşiği) yüksek kalkışta
	# ileri gidilemez, alçakta gidilir
	for k: float in [1.0, 0.6, 0.35]:
		var xf := global_transform
		var lift := h * k
		if test_move(xf, Vector3.UP * lift, col):
			lift = col.get_travel().y - 0.01
			if lift < 0.06:
				continue
		xf.origin.y += lift
		if test_move(xf, fwd, col):
			continue
		xf.origin += fwd
		if not test_move(xf, Vector3.DOWN * (lift + 0.02), col):
			continue
		if col.get_normal().y < cos(floor_max_angle) + 0.01:
			continue
		var land := xf.origin + col.get_travel()
		var rise := land.y - global_position.y
		if rise < 0.04:
			continue
		# Uçurum kenarındaki alçak engelin (küpeşte, iskele kenarı, sur dişi arası) üstünden yürüyerek aşılmaz: basamağın
		# ötesinde (0,5 m) ayağın basacağı zemin yoksa çıkılmaz (zıplayarak yine aşılır)
		var ahead := land + fwd.normalized() * 0.5
		var rq := PhysicsRayQueryParameters3D.create(ahead + Vector3.UP * 0.5, ahead + Vector3.DOWN * 1.2, collision_mask, [get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(rq).is_empty():
			return false
		global_position = land
		velocity = Vector3(want.x, 0.0, want.z)
		_cam_dy = maxf(_cam_dy - rise, -0.6)
		return true
	return false


## Kişilerin çarpışma gövdesi yok (kalabalıkta sıkışılmasın diye): yürürken birinin içine girilirse oyuncu yumuşakça
## dışarı itilir; itme duvarlara çarpar (move_and_collide), kimse oyuncuyu duvarın içine sokamaz.
const PERSON_R := 0.62
func _separate_from_persons() -> void:
	var here := global_position
	var push := Vector3.ZERO
	# İki elle taşınan kişi itmez (26'da ayaklarından tutulan komutan oyuncuyu her karede geri itiyor, kapıya hiç varılamıyordu)
	var elde: Node = _both_target.get_ref() if _both_target != null else null
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("persons_hikmet") + Unclip.askerler(get_tree()):      # Hikmet ve Soldier ayrı grupta: içlerinden geçiliyordu
		var o := n as Node3D
		if o == null:
			continue
		var og := o.global_position      # HIZ: ucuz uzaklık sınaması önce, sorgular yalnız dibindeki kişiye
		var d := Vector3(here.x - og.x, 0, here.z - og.z)
		if absf(d.x) > PERSON_R or absf(d.z) > PERSON_R or absf(here.y - og.y) > 1.2:
			continue
		if not o.is_visible_in_tree() or o.has_meta("no_block") or is_ancestor_of(o) or (elde != null and (o == elde or o.is_ancestor_of(elde))):
			continue
		var dl := d.length()
		if dl >= PERSON_R:
			continue
		if dl < 0.001:
			d = -transform.basis.z
			dl = 0.001
		push += d / dl * (PERSON_R - dl)
	# Donmuş kalabalık kopyaları (SiegeChaos: yerde yatan yaralı, sinmiş bölük): kişi gibi yumuşak itilir. Katı gövdeleri
	# yok; olsaydı başka kişilerin zemin ışını onları zemin sanıp üstlerine çıkıyordu (havada duran taşıyıcı)
	for n in get_tree().get_nodes_in_group("crowd_block"):
		for o: Vector3 in (n.get("block_pts") as PackedVector3Array):
			if absf(here.x - o.x) > 0.7:
				continue
			var d := Vector3(here.x - o.x, 0, here.z - o.z)
			if absf(d.x) > PERSON_R or absf(d.z) > PERSON_R or absf(here.y - o.y) > 1.2:
				continue
			var dl := d.length()
			if dl >= PERSON_R:
				continue
			if dl < 0.001:
				d = -transform.basis.z
				dl = 0.001
			push += d / dl * (PERSON_R - dl)
	if push != Vector3.ZERO:
		move_and_collide(push.limit_length(0.12))


## Merdiven: alanında ileri basınca tutunur; W/S ile çıkar-iner, Space bırakır, tepede üste çıkar, dipte S ile iner.
## Merdivende iki el basamaklarda (ortak tırmanma döngüsü, birinci şahıs): çapraz döngü; her basamakta alttaki el
## bırakır, merdivenden biraz açılıp iki basamak üste uzanır ve tutar, öbür el basamağında kalır (gövde yükseldikçe
## görüşte aşağı iner). Noktalar merdivenin yerelinde: merdiven sallanınca eller onunla gider. Başka bir iş iki eli
## tutuyorsa (hold_both) dokunulmaz. Basamak geçişinde var olan adım sesi.
var _ladder_hands := false
var _ladder_stowed := false      # eşya bu iş için bir kez cebe girer, bir kez çıkar (stow sayacı dengede)
var _ladder_rung := -1


func _ladder_hands_tick() -> void:
	if ladder == null or not is_instance_valid(ladder):
		if _ladder_hands:
			_ladder_hands_off()
		return
	if not _ladder_hands and _both_r != Vector3.INF:
		return            # bölüm iki eli başka yerde tutturuyor
	_ladder_hands = true
	var c := _el_basamakta(_ladder_t / ladder.aralik)
	var n := floori(c)
	var f := c - float(n)
	if _ladder_rung >= 0 and n != _ladder_rung:
		Audio.step(step_voice if step_voice != "" else hand_style, ladder)
	_ladder_rung = n
	var k0 := float(n) + roundf((eye_height - 0.6) / ladder.aralik)
	var mv := smoothstep(0.15, 0.8, f)
	var hi := lerpf(k0, k0 + 2.0, mv)             # uzanan el
	var lift := sin(mv * PI) * 0.08                # kalkan el merdivenden açılır
	var left_up := n % 2 == 0
	# Yukarı bakan oyuncunun elleri kadrajın altında kalıyordu: önce sol, sonra sağ el bir basamak yukarıyı tutar
	var bakis := camera.rotation.x if camera else 0.0
	_el_yukari = move_toward(_el_yukari, 1.0 if bakis > (EL_YUKARI.x if _el_yukari > 0.5 else EL_YUKARI.y) else 0.0, EL_UZAN * get_physics_process_delta_time())
	var yl := smoothstep(0.0, 0.5, _el_yukari)
	var yr := smoothstep(0.5, 1.0, _el_yukari)
	var lk := (hi if left_up else k0 + 1.0) + yl
	var rk := (k0 + 1.0 if left_up else hi) + yr
	var lb := Basis.from_euler(Vector3(deg_to_rad(-ladder.tilt), 0, 0))
	var sark := ladder_side / SARKMA
	var le := _basamak_eli(lk, -sark)
	var re := _basamak_eli(rk, sark)
	var lp := lb * Vector3(-le.x, le.y, maxf(lift if left_up else 0.0, sin(yl * PI) * 0.08))
	var rp := lb * Vector3(re.x, re.y, maxf(0.0 if left_up else lift, sin(yr * PI) * 0.08))
	if not _ladder_stowed:
		_ladder_stowed = true
		stow_hands(true)
	# Basamakta başparmak içeri, sırıkta yukarı bakar
	hold_both(lp, rp, ladder, lb * Vector3.RIGHT.slerp(Vector3.UP, _sirikta(le.x)), lb * Vector3.LEFT.slerp(Vector3.UP, _sirikta(re.x)))


const EL_YUKARI := Vector2(0.17, 0.35)   # bakış açısı (rad): eller bir basamak yukarı çıkar (y), geri iner (x)
const EL_UZAN := 2.5                   # o yukarı uzanışın hızı (1/sn, iki el sırayla)
var _el_yukari := 0.0

const EL_OTUR := 4.0                   # duran oyuncunun havadaki eli basamağına inerken (basamak/sn)
var _el_c := 0.0                       # ellerin döngüsü (basamak): yürürken gövdeyle gider, durunca tam basamağa oturur
var _el_t := 0.0

## Duran oyuncunun bir eli iki basamağın arasında, havada kalıyordu: durunca döngü en yakın basamağa tamamlanır. Yeniden
## yürüyünce gövde yetişene dek eller orada bekler (geri kaymaz)
func _el_basamakta(c: float) -> float:
	if _ladder_rung < 0:
		_el_c = c
		_el_t = c
	var yon := signf(c - _el_t) if absf(c - _el_t) > 0.0005 else 0.0
	_el_t = c
	if yon == 0.0:
		_el_c = move_toward(_el_c, roundf(c), EL_OTUR * get_physics_process_delta_time())
	elif yon > 0.0:
		_el_c = clampf(_el_c, c, c + 0.5)
	else:
		_el_c = clampf(_el_c, c - 0.5, c)
	return maxf(_el_c, 0.0)


const SIRIK_UCU := 0.09                # merdivenin başında el sırığın ucundan bu kadar aşağıyı tutar (m)
const BASAMAK_YAN := 0.22              # elin basamakta merdivenin ortasına uzaklığı (m)

## El ne kadar sırıkta: 0 basamakta, 1 sırıkta (x: _basamak_eli'nin verdiği yana uzaklık)
func _sirikta(x: float) -> float:
	return clampf((x - BASAMAK_YAN) / (Ladder.WIDTH * 0.5 - BASAMAK_YAN), 0.0, 1.0)


## k. basamağı tutan elin yeri (merdivenin yereli: yana, yukarı). Son basamağın üstünde basamak yoktur: el sırığın ucuna geçer
## (merdivenin başında iki yumruk boşlukta duruyordu); sırığı olmayan merdivende (agacsiz) son basamakta kalır.
## sark: o elin yanına sarkma (0..1); sarkılan yandaki el sırığı tutar
func _basamak_eli(k: float, sark := 0.0) -> Vector2:
	var son := maxf(float(int(ladder.height / ladder.aralik)) - 1.0, 0.0)
	var y := 0.3 + minf(k, son) * ladder.aralik
	var w := 0.0 if ladder.agacsiz else clampf(k - son, 0.0, 1.0)
	var yan := 0.0 if ladder.agacsiz else maxf(w, clampf(sark, 0.0, 1.0))
	return Vector2(lerpf(BASAMAK_YAN, Ladder.WIDTH * 0.5, yan), lerpf(y, ladder.height - SIRIK_UCU, w))


func _ladder_hands_off() -> void:
	_ladder_hands = false
	_ladder_rung = -1
	release_both()
	if _ladder_stowed:
		_ladder_stowed = false
		stow_hands(false)


## Merdivenin tepesinde E: yüzü merdivene döner, son basamaklara tutunur; geri tuşu indirir (kendiliğinden tutunmaz).
## Yalnız Ladder.inilir olan merdivende.
func merdiven_inis() -> bool:
	if ladder != null or merdiven_yok or is_down or frozen or pinned or floating or not is_on_floor():
		return false
	var hk := get_tree().get_first_node_in_group("hud") as Hud
	if hk and (hk.e_sozde() or hk.tus.kamera):
		return false      # E sözü geçiyor (soz_akisi "is" kipinde E işindir: söz sürerken de inilir) ya da vizör açık, E deklanşörün
	for n in get_tree().get_nodes_in_group("ladder"):
		var l := n as Ladder
		if l == null or not l.inilir or not l.is_visible_in_tree():
			continue
		var ust := l.top_exit()
		if absf(global_position.y - ust.y) > 1.0 or Vector2(global_position.x - ust.x, global_position.z - ust.z).length() > 1.2:
			continue
		var eski_goz := camera.global_position
		var on := -l.front_dir()
		var a0 := rotation.y
		var a1 := atan2(-on.x, -on.z)
		ladder = l
		ladder_side = 0.0
		_ladder_t = l.height - 0.6
		velocity = Vector3.ZERO
		global_position = l.point_at(_ladder_t) + l.front_dir() * 0.42
		his.kamera_yetis(eski_goz)
		if _instant():
			rotation.y = a1
		else:
			create_tween().tween_method(func(k: float): rotation.y = lerp_angle(a0, a1, k), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
		return true
	return false


func _ladder_physics(delta: float) -> bool:
	if frozen or pinned:
		if ladder:
			ladder = null
		return false
	var fwd_in := Input.get_axis("move_back", "move_forward")
	_ladder_cool = maxf(0.0, _ladder_cool - delta)
	if ladder == null:
		if fwd_in <= 0.3 or _ladder_cool > 0.0 or is_down or merdiven_yok:
			return false
		for n in get_tree().get_nodes_in_group("ladder"):
			var l := n as Ladder
			if l == null or not l.is_visible_in_tree() or not l.has_body(self):
				continue
			# Merdivene dönük olmalı
			var look := -global_transform.basis.z
			if look.dot(-l.front_dir()) < 0.3:
				continue
			var rel := global_position - l.global_position
			# Tepede (merdivenden yeni çıkmış, surun üstünde): yeniden tutunup geri çekilmesin
			if rel.dot(l.up_dir()) > l.height - 1.0:
				continue
			if combat and Ladder.rakip_onunde(self):
				break
			ladder = l
			ladder_side = 0.0
			_ladder_t = clampf(rel.dot(l.up_dir()), 0.0, l.height - 0.5)
			velocity = Vector3.ZERO
			break
		if ladder == null:
			return false
	if is_down:
		# Merdivende canı biten tutunup yığılır, kendine gelene dek bekler (ekran kararmışken tırmanmayı sürdürüyordu)
		fwd_in = 0.0
	elif Input.is_action_just_pressed("jump"):
		# Bırak: geriye küçük bir itiş. Yarım saniye yeniden tutunmaz (W basılıysa ertesi karede yine tutunuyordu)
		velocity = ladder.front_dir() * 2.0 + Vector3.UP * 1.5
		ladder = null
		return false
	var spd := 2.2 * ladder.hiz * (1.5 if Input.is_action_pressed("sprint") else 1.0)
	_ladder_t += fwd_in * spd * delta
	if ladder_no_top and _ladder_t > ladder.height - 0.5:
		_ladder_t = ladder.height - 0.5
	if _ladder_t >= ladder.height - 0.2:
		# Tepede: yaslandığı yerin üstüne çık, biraz ileri adım at (merdivenin tutunma alanından çıksın). Kamera eski
		# göz noktasından yumuşakça yetişir (eskiden bir karede 0,7 m geri ve yukarı sıçrıyordu)
		var eski_goz := camera.global_position
		global_position = ladder.top_exit()
		his.kamera_yetis(eski_goz)
		var ahead := -ladder.front_dir()
		ahead.y = 0.0
		velocity = ahead.normalized() * 2.0
		ladder = null
		_ladder_cool = 0.8
		return true
	if _ladder_t <= 0.0 and fwd_in < 0.0:
		ladder = null
		return false
	_ladder_t = maxf(_ladder_t, 0.0)
	var side_in := Input.get_axis("move_left", "move_right") if not is_down else 0.0
	ladder_side = move_toward(ladder_side, side_in * SARKMA, delta * 3.5)
	var right := ladder.global_transform.basis.x.normalized()
	global_position = ladder.point_at(_ladder_t) + ladder.front_dir() * 0.42 + right * ladder_side
	velocity = Vector3.ZERO
	_bob += delta * absf(fwd_in) * 6.0
	_ladder_hands_tick()
	return true


## Serbest saat: tırmanma açılır. bounds: oyun alanı (XZ dikdörtgenleri); çatıdayken dışarı çıkılmaz.
func enable_climb(bounds: Array = []) -> void:
	can_climb = true
	if traversal == null:
		traversal = Traversal.new(self)
	traversal.bounds = bounds


func disable_climb() -> void:
	if traversal:
		traversal.cancel()
	can_climb = false
	var hk := get_tree().get_first_node_in_group("hud") as Hud if is_inside_tree() else null
	if hk:      # halkayı yalnız tırmanma açıkken Traversal sürer: yarım halka takılı kalıyordu
		hk.set_stamina(1.0, false, false)


## Yana ve geri atılma (Boşluk + A/D/S): kuralı, sayıları ve hareketi kacinma.gd'de. Sahibi (27 Kasım): "dodgelamak için sağa
## kayınca çok kötü, yürüyerek kayıyoruz; atlama gibi bir şey olmalı". Bu üçü ince kapı: tüfekçi, kalkan, 37o ve sınamalar çağırır.
const Kacinma := preload("res://scripts/player/kacinma.gd")
var kacinma: Kacinma
var yuz_ara: Node                # npc/yuz_ara.gd: konuşan kişi oyuncunun burnunun dibinde durmaz, geri çekilir
var dive_ready := 0                 # tehdit sayacı (Gunner, Kalkan nişan alınırken +1)
var _kac_yatis := 0.0               # atılmanın kameraya eklediği yatış (sonraki karede geri alınır)


func diving() -> bool:
	return kacinma != null and kacinma.t >= 0.0


## Nişan altındaki atılma. Botta düelloda kapalı: hareketi Duel yönetir (move_mode "script")
func dive(dir: Vector3) -> bool:
	if frozen or pinned or is_down or not is_inside_tree() or move_mode == "script" or ladder != null or (powers and powers.flying) \
			or (GameState.autotest and _in_duel()):
		return false
	return kacinma.basla(dir, "tehdit")


## Düello sürüyor mu (Duel "active_duel" grubunda): düelloda A/D vuruş yönü, oyuncuyu düello iter ve konumunu düzeltir;
## atılma onunla çakışıp fragman kaydında sayısal taşma (NaN dönüşüm) üretiyordu
func _in_duel() -> bool:
	return is_inside_tree() and get_tree().get_first_node_in_group("active_duel") != null


var _sersem_tw: Tween

## Yüksekten düşünce kısa sendeleme: hız düşer, göz hizası bir an iner.
func stagger(seconds: float) -> void:
	_stagger = maxf(_stagger, seconds)
	if GameState.autotest or not is_inside_tree():
		return
	if is_down:
		return          # yerdeyken göz yerde kalır (aynı darbede sersemleme gözü ayakta boyuna çıkarıyordu)
	var tw := create_tween()
	_sersem_tw = tw
	tw.tween_property(self, "eye_height", EYE - 0.45, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "eye_height", EYE, 0.5).set_trans(Tween.TRANS_SINE)


## Nihat duvara zıplarsa (tırmanma kapalı bölümlerde): bir kez yönetmelik repliği.
func _nihat_wall() -> void:
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	var from := global_position + Vector3.UP * 1.1
	var q := PhysicsRayQueryParameters3D.create(from, from + fwd.normalized() * 0.9, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or absf((hit["normal"] as Vector3).y) > 0.4 or not Traversal.climbable(hit["collider"]):
		return
	var top := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.4, from + Vector3.UP * 1.4 + fwd.normalized() * 0.9, 1, [get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(top).is_empty():
		return   # alçak engel: yönetmelik buna bir şey demez
	_nihat_refused = true
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud and not hud.is_talking():
		hud.bark("SPK_NIHAT", "D_NIHAT_NO_CLIMB", 3.5)


## Kol: sağ çubukla bakış (fare hassasiyeti ayarı da uygulanır).
func _pad_look(delta: float) -> void:
	if (frozen and not _dialogue_look()) or (combat and lock_target != null):
		return
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look.length_squared() < 0.0001:
		return
	var sens := 2.6 * float(GameState.settings.get("pad_sens", 1.0)) * delta
	var inv := -1.0 if GameState.settings.get("invert_y", false) else 1.0
	_yaw(-look.x * sens * 1.2)
	camera.rotation.x = clampf(camera.rotation.x - inv * look.y * sens, deg_to_rad(-85), deg_to_rad(85))


## Oyuncu kilitliyken bakışa izin: bir replik ekrandayken, oyuncunun kamerası etkinken ve sahne bakışı kilitlememişse
## (look_lock: kamera yolu, sinematik çekim). Mini oyunlar ve nişan kendi fare hareketini kullanır; onlarda replik yoktur.
var look_lock := false
## Kilitliyken de serbest bakış: bölüm oyuncuyu kendisi yürütürken (35o kirişte W/S ile yürüme, A/D denge) fare
## donmasın. Eskiden kirişte kamera kilitliydi, oyuncu "bir şey yapamıyorum" sanıyordu.
var free_look := false

func _dialogue_look() -> bool:
	if look_lock or not camera.current:
		return false
	if free_look:
		return true
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	return hud != null and hud.line_open and not hud._choice_box.visible


## Bakış (yatay): tırmanırken gövde duvara dönük kalır, yalnız kamera döner (±75°).
func _yaw(a: float) -> void:
	if traversal and traversal.state == "climb":
		camera.rotation.y = clampf(camera.rotation.y + a, -1.3, 1.3)
	elif _bakis_sinir > 0.0:
		rotation.y = _bakis_orta + clampf(angle_difference(_bakis_orta, rotation.y + a), -_bakis_sinir, _bakis_sinir)
	else:
		rotate_y(a)


## Sabit kameralı kısa sahne: söz sürerken bakış şimdiki yönden en çok bu kadar döner (derece; 0: serbest). Dünyanın yalnız kareye
## giren yanı kuruluysa (level/kadraj.gd) boş kalan arka görünmez
var _bakis_sinir := 0.0
var _bakis_orta := 0.0

func bakis_sinirla(derece: float) -> void:
	_bakis_sinir = deg_to_rad(derece)
	_bakis_orta = rotation.y


## Kamera ara değerlemesi: oyuncu fizik adımında (60 Hz) yürür, ekran 144 Hz'de çizilirse kamera adım adım ilerler
## (takılma, titreme). Her karede kamera son iki fizik adımı arasında, karenin düştüğü yerdeki konuma konur
## (Engine.get_physics_interpolation_fraction). Işınlanmada (adım arası > 1,5 m), fizik dışında taşınınca ya da kamerayı
## başka bir şey (bölüm tween'i) oynatıyorsa dokunulmaz.
var _ip_gp: Array = [Vector3.INF, Vector3.INF]
var _ip_cam: Array = [Vector3.ZERO, Vector3.ZERO]
var _cam_written := Vector3.INF


func _interpolate_camera() -> void:
	if camera == null or _cam_written == Vector3.INF or camera.position != _cam_written:
		return
	var p0: Vector3 = _ip_gp[0]
	var p1: Vector3 = _ip_gp[1]
	var f := Engine.get_physics_interpolation_fraction()
	var cam: Vector3 = (_ip_cam[0] as Vector3).lerp(_ip_cam[1], f)
	if p0 != Vector3.INF and p0.distance_to(p1) < 1.5 and global_position.distance_to(p1) < 0.001:
		cam += global_transform.basis.inverse() * (p0.lerp(p1, f) - global_position)
	camera.position = cam
	_cam_written = cam


func _after_move(delta: float) -> void:
	_pad_look(delta)
	# Kafa sallanması ve sarsıntı
	var horiz := Vector2(velocity.x, velocity.z).length()
	var step_before := int(_bob * 2.0 / PI)
	# Adım sıklığı: yürürken saniyede ~2.6, koşarken ~4.3 adım (eskiden 4.5 / 7.3: şehirde "çın çın" diye koşturuyordu)
	_bob += delta * horiz * 1.3
	if int(_bob * 2.0 / PI) != step_before and is_on_floor() and horiz > 0.5:
		Audio.step(step_voice if step_voice != "" else hand_style, self)
		his.adim_sesi()
	if _butce:
		var th := Time.get_ticks_usec()
		his.adim(delta, horiz)
		_butce_his_us += Time.get_ticks_usec() - th
	else:
		his.adim(delta, horiz)
	kacinma.sonra(delta)
	var sw := 1.0 if GameState.settings.get("sway", true) else 0.0      # erişilebilirlik: sallanma kapalı
	var y := eye_height + sin(_bob * 2.0) * 0.03 * clampf(horiz / WALK, 0.0, 1.0) * sw
	_cam_dy = lerpf(_cam_dy, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	y += _cam_dy + his.kamera_y()
	_shake = maxf(0.0, _shake - delta * 2.5)
	var roll := his.yatis()
	if floating:
		_float_t += delta
		roll = his.ek_yatis      # göz yüksekliği his.kamera_y() içinde (yuzme.gd)
	camera.rotation.z = lerpf(camera.rotation.z - _sars_yatis - _kac_yatis, roll, clampf(delta * 4.0, 0.0, 1.0))      # önceki karenin sarsıntı yatışı birikmesin
	_sars_yatis = 0.0
	var kac: Vector2 = kacinma.kamera()      # atılma: kamera o yana hafif yatar
	_kac_yatis = kac.x
	camera.rotation.z += kac.x
	y -= kac.y
	# ASCI 44: sarsıntı her karede rastgele sıçrıyordu (karıncalanma). Yumuşak gürültü: hızlı başlar, sönerken yavaşlar; kamera
	# kayar ve hafifçe yatar. Şiddet ve süre aynı
	_sars_t += delta * (9.0 + 9.0 * clampf(_shake, 0.0, 1.0))
	var sg := _shake * 0.085
	if _shake > 0.001:
		_sars_yatis = _sars(3) * _shake * 0.022 * sw
		camera.rotation.z += _sars_yatis
	camera.position = Vector3(_sars(1) * sg, y + _sars(2) * sg, 0) + his.kamera_ofs()
	_ip_gp = [_ip_gp[1], global_position]
	_ip_cam = [_ip_cam[1], camera.position]
	_cam_written = camera.position

	_update_focus()
	_animate_hands(delta, horiz)


## Elin kendi hareketi (eskiden yalnız yürürken hafifçe iniyordu, "dimdik duran bir çubuk" gibiydi): nefes; yürürken
## sekiz çizen salınım, koşarken kol çekişi; bakış dönünce el biraz geride kalır; havada kalkar; suda dalgayla iner kalkar
## ve kulaç atar; düşerken / tökezlerken savrulur. Sol el (free_hand) suda kulaç, savrulma ve tutunmada görünür.
## Eller meşgulken (merdiven, yüzme, denge, yük ya da kürek sapı: free_hold) sağ eldeki eşya ve kumanda cebe girer,
## iş bitince geri çıkar. Yere düşünce de öyle: dövüşü yitirenin elinde kılıcın yerine kumanda beliriyordu. Eskiden merdivende, yük taşırken ve kürek çekerken sağ elde Büro kumandası ya da bant
## duruyordu; 1453'te tırmanırken kumanda görünüyordu (oynanış hissiyatı denetimi).
var _hands_busy := false


func _sync_busy_hands() -> void:
	var suda: bool = floating and not (yuzme != null and yuzme.call("kuru_elde"))      # suyun üstünde tutulan eşya (telefon) cebe girmez
	var busy := ladder != null or suda or is_down or _balance != INF or free_hold != Vector3.INF \
			or (traversal != null and traversal.state != "")       # duvara tutunurken / tırmanırken iki el duvarda
	if busy != _hands_busy:
		_hands_busy = busy
		_stow(busy)


func _animate_hands(delta: float, horiz: float) -> void:
	_hand_t += delta
	_sync_busy_hands()
	var gp := global_position
	var moved := Vector2(gp.x - _last_hand_pos.x, gp.z - _last_hand_pos.z).length() / maxf(delta, 0.0001)
	_last_hand_pos = gp
	if moved > 25.0:
		moved = 0.0      # ışınlanma
	var spd := maxf(horiz, moved) if floating else horiz
	var yaw := global_rotation.y + camera.rotation.y
	var pitch := camera.rotation.x
	var dyaw := wrapf(yaw - _last_yaw, -PI, PI)
	var dp := pitch - _last_pitch
	_last_yaw = yaw
	_last_pitch = pitch
	if absf(dyaw) > 0.4 or absf(dp) > 0.4:
		dyaw = 0.0       # bölümün çevirdiği bakış (face): el savrulmasın
		dp = 0.0
	var want := Vector2(clampf(-dyaw * 0.8, -0.05, 0.05), clampf(dp * 0.8, -0.04, 0.04))
	_hand_sway = _hand_sway.lerp(want, clampf(delta * 9.0, 0.0, 1.0))
	var sw := 1.0 if GameState.settings.get("sway", true) else 0.0      # erişilebilirlik: el yürürken sallanmaz
	var s := clampf(spd / WALK, 0.0, 1.0) * sw
	var run := clampf((spd - WALK) / (RUN - WALK), 0.0, 1.0) * sw
	var pos := _hand_base
	var rot := _hand_rot_base
	pos.y += sin(_hand_t * 1.7) * 0.004
	rot.x += sin(_hand_t * 1.7) * 0.9
	if floating:
		pos.y += sin(_float_t * 1.7) * 0.018 - 0.025
		rot.z += sin(_float_t * 1.1) * 4.0
		_stroke += delta * (1.4 + minf(spd, 4.0) * 0.7)
		if spd > 0.3:
			pos.z += sin(_stroke) * 0.025
			pos.x += cos(_stroke) * 0.012
	else:
		# Tarayıcı iri: zıplarken boş el gibi savrulunca göz hizasındaki cihaz ekranın köşesinden taşıyordu
		var savur := 0.25 if _tarayici_elde() else 1.0
		pos.x += sin(_bob) * 0.012 * s
		pos.y += sin(_bob * 2.0) * 0.011 * s - 0.012 * run
		pos.z += cos(_bob) * 0.022 * run
		rot.z += sin(_bob) * 3.0 * s
		rot.x += sin(_bob * 2.0) * 7.0 * run
		if gravity_on and not is_on_floor():
			pos.y += clampf(-velocity.y * 0.01, -0.04, 0.05) * savur
			rot.x += clampf(velocity.y * 4.0, -14.0, 14.0) * savur
		# Havada kol yana açılır (denge): el dışa ve biraz yukarı, bilek dışa döner
		var hk := his.hava() * savur
		pos += Vector3(0.045, 0.025, 0.02) * hk
		rot.z -= 14.0 * hk
	pos += kacinma.el()
	pos.x += _hand_sway.x
	pos.y += _hand_sway.y
	rot.y += _hand_sway.x * 200.0
	rot.x += _hand_sway.y * 150.0
	if _balance != INF:
		pos += Vector3(0.1, 0.04 - _balance * 0.07, 0.06)
		rot += Vector3(0.0, -20.0, 25.0 + _balance * 25.0)
	if _flail_t > 0.0:
		_flail_t = maxf(0.0, _flail_t - delta)
		var k := clampf(_flail_t * 3.0, 0.0, 1.0)
		pos += Vector3(-0.04, 0.15 + sin(_hand_t * 19.0) * 0.03, 0.04) * k
		rot += Vector3(35.0 + sin(_hand_t * 17.0) * 18.0, 0.0, sin(_hand_t * 13.0) * 20.0) * k
	if hand_tuck or _tuck_n > 0 or _sag_bos():
		# Boş el kadrajdan iner (top başında: eşya cepte, el boşta "bant tutar" pozunda havada açık kalıyordu)
		pos += Vector3(0.06, -0.55, 0.12)
		rot.x -= 35.0
	elif is_instance_valid(tarayici):
		pos += tarayici.el_yeri         # Nihat: tarayıcının işi yoksa cepte, tararken göz hizasında
		rot += tarayici.el_donus
	var sag := _sag_tutar()
	if sag != _sag_kip or (sag != "" and _sag_esya != _prop_item):
		_sag_gec(sag)
	if _both_r != Vector3.INF:
		_hold_both_tick(delta)          # iki el nesnede (hold_both): sağ el de noktasında
	elif sag != "":
		_sag_tik(delta)                 # gösterilen eşya sağ elin parmaklarında
	elif hand and hand.visible and _hand_shown and not (_hand_tween and _hand_tween.is_running()):
		var w := clampf(delta * 12.0, 0.0, 1.0)
		hand.position = hand.position.lerp(pos, w)
		# Dördeyle: eşyayı tuttuktan sonra Euler açısı başka koldan okunuyor (170/180/170), derece derece dönünce kol ekranın
		# sol üstünden iniyordu (12, küp)
		_kol_don(hand, Quaternion.from_euler(rot * (PI / 180.0)), w)
	_animate_free_hand(delta, spd)


## Gösterilen eşya (show_prop, hold_model) sağ elde durur: tutuşlar scripts/player/sag_tut.gd'de. El eşyayı izler; eşya gidince
## önceki tutuşuna döner. Sol el yalnız geniş yaprakta (açık kitap) ve sağ el tutamıyorsa (tarayıcı, iki el işte) gelir
const SagTut := preload("res://scripts/player/sag_tut.gd")
var _sag_kip := ""
var _sag_esya: Node3D
var _sag_onceki := ""      # elin önceki tutuşu
var _sag_ad := ""          # şimdi verilen tutuş (eşya silinince adı ondan okunamıyor, el eski pençede kalıyordu)
var _sag_t := 0.0
var _sag_acti := false     # gizli el (eli bilerek boş) yalnız bu eşya için çıktı
var _sag_kol := ""
var _jest: Tween           # süren el hareketi (hand_gesture): eşya gelince kesilebilir


func _tarayici_elde() -> bool:
	return is_instance_valid(_scanner) and _scanner.is_visible_in_tree()


func _sag_tutar() -> String:
	if rig == null or rig.palm == null or hand == null or _both_r != Vector3.INF or hand_tuck or _tuck_n > 0 or _ver_poz != "" \
			or not is_instance_valid(_prop_item) or not _prop_item.is_inside_tree() or _prop_item.get_parent() != camera or not _prop_item.visible \
			or _prop_item.is_queued_for_deletion() or ladder != null or floating or _balance != INF or is_down or _flail_t > 0.0 \
			or (traversal != null and traversal.state != "") or (_cam != null and _cam.visible) or _tarayici_elde():
		return ""
	return SagTut.kip(_prop_item)


## Sağ elin kendi işi var mı: bileği yakalanmış ya da avucunda kameraya asılı yük duruyor
const SAG_AVUC := 0.22      # sağ elin yerine bu kadar yakın asılı yük avucun üstündedir (m)

func _sag_dolu() -> bool:
	if hand == null or camera == null:
		return false
	var tutan: Variant = hand.get_meta("tutan") if hand.has_meta("tutan") else null      # biri bileğinden yakalamış (Stage.grip_hold)
	if is_instance_valid(tutan) and (tutan as Node).has_meta("grip_tw"):
		return true
	for c in camera.get_children():
		var n := c as Node3D
		if n != null and n != hand and n != free_hand and n != _prop_item and n.visible and n.get_child_count() > 0 \
				and n.position.distance_to(_hand_base) < SAG_AVUC and not n is Light3D:
			return true      # sağ avucun üstünde duran yük (bölümün kameraya astığı demet, sepet)
	return false


## Eşyayı ya da aleti sol el tutuyor (gösterilen eşya, sol_tut), sağ elin eşyası cepte: boş sağ el kadrajdan iner (işin yanında
## açık pençe gibi duruyordu). Çanta boşken de iner: parmak bütün bölüm havayı gösteriyordu (28o). Merdiven, yüzme, denge ve
## dövüşte sağ el kendi işinde
func _sag_bos() -> bool:
	if combat or ladder != null or floating or _balance != INF or _flail_t > 0.0 or _tarayici_elde() or (traversal != null and traversal.state != ""):
		return false
	var goster := is_instance_valid(_prop_item) and _prop_item.is_inside_tree() and _prop_item.get_parent() == camera and _prop_item.visible
	if _sag_dolu():
		return false
	var bos := rig != null and rig.palm != null and rig.grip == "open"
	# Eldeki eşya cepte ya da karşıdakinde: eşyanın boş pençesi (12: küp Sultan'dayken yumruk havada duruyordu)
	var pence := _stow_n > 0 and rig != null and rig.palm != null and rig.grip in [_held_id, "remote"]
	# Kumandası olmayan el (8, 5, 12, 13: Hikmet; set_holding_remote(false)): boş "kumanda" pençesi bütün bölüm havada duruyordu
	if rig != null and rig.palm != null and rig.grip == "remote" and is_instance_valid(_remote_model) and not _remote_model.visible:
		pence = true
	if (_stow_n <= 0 or (not goster and free_hold == Vector3.INF)) and not bos and not pence:
		return false
	if rig != null and rig.socket != null:
		for c in rig.socket.get_children():
			if c is Node3D and (c as Node3D).visible and not c.is_queued_for_deletion():
				return false      # sağ elde başka bir şey var
	return true


func _sag_gec(yeni: String) -> void:
	if _sag_kip != "" and rig != null and rig.palm != null and rig.grip == _sag_ad:
		rig.pose(_sag_onceki if _sag_onceki != "" else "open")
	if yeni == "":
		if _sag_acti and not _hand_shown and hand != null:
			hand.visible = false
		_sag_acti = false
	_sag_kip = yeni
	_sag_esya = _prop_item if yeni != "" else null
	_sag_t = 0.0
	if yeni != "":
		_sag_onceki = rig.grip
		if not hand.visible:
			hand.visible = true
			_sag_acti = true
			hand.position = _hand_base + Vector3(0, -0.4, 0)


func _sag_poz(k: String, it) -> String:
	if k == "kavra":
		return String(it.get_meta("tur", "")) if is_instance_valid(it) else ""
	return "tut_" + k


func _sag_tik(delta: float) -> void:
	if _hand_tween and _hand_tween.is_running():
		if _hand_tween != _jest:
			return      # eşya değişiyor (select_item) ya da el çıkıyor: bitsin
		_hand_tween.kill()
	var g := _sag_poz(_sag_kip, _sag_esya)
	if rig.grip != g or _sag_kol != rig.kol:
		if rig.grip != g:
			_sag_onceki = rig.grip
		_sag_kol = rig.kol
		if _sag_kip != "kavra":
			rig.ozel[g] = SagTut.poz(rig.kol, _sag_kip)
		rig.pose(g)
		_sag_ad = g
	_sag_t += delta
	var w := clampf(_sag_t / 0.24, 0.12, 1.0)      # el eşyaya yetişir, sonra onunla gider
	if _sag_kip == "kavra":
		var h := _sag_esya.transform * (SagTut.zincir(rig, g) * Transform3D(Basis.from_scale(Vector3.ONE * float(rig.tutus(g)["s"])), Vector3.ZERO).affine_inverse()).affine_inverse()
		hand.position = hand.position.lerp(h.origin, w)
		_kol_don(hand, h.basis.get_rotation_quaternion(), w)
		return
	var y: Array = SagTut.yer(rig.kol, _sag_esya, _sag_kip)
	if y.is_empty():
		return
	var h2: Transform3D = y[0]
	hand.position = hand.position.lerp(h2.origin, w)
	_kol_don(hand, h2.basis.get_rotation_quaternion(), w)
	rig.palm.quaternion = rig.palm.quaternion.slerp(y[1], w)


## Sol kol omuzdan (ekranın sol altının dışı) ele doğru uzanır: el nereye giderse kolluk omuza bakar (eskiden kolun
## sabit açısı yüzünden uzanınca kolluğun ağzı kameraya dönüyordu).
const FREE_SHOULDER := Vector3(-0.2, -0.45, 0.12)

## Sol el bir an görünür (kıyafet değişince kolluğa bakılır): bölüm 1'de yataktan kalkınca ve kostümden sonra.
var _sleeve_t := 0.0
func show_sleeves(secs := 1.4) -> void:
	_sleeve_t = secs


func _animate_free_hand(delta: float, spd: float) -> void:
	if free_hand == null:
		return
	_sleeve_t = maxf(0.0, _sleeve_t - delta)
	var holding := _sol_esya_tutar()
	# Tespit makinesi elde: sol el gövdesinden tutar (makine kameraya asılı duruyordu)
	var cam_held := _sol_makine_tutar()
	var hk := his.hava() if his else 0.0
	var show := _grab or _flail_t > 0.0 or floating or holding or _balance != INF or free_hold != Vector3.INF or cam_held or _sleeve_t > 0.0 \
			or (hk > 0.25 and step_voice == "")
	var pos := _free_base + Vector3(0, -0.45, 0)
	var roll := 0.0
	var tilt := 0.0
	var curl := 0.0
	var sap := Vector3.ZERO
	var tutus := _sol_tutus(holding, cam_held)
	if not tutus.is_empty():
		pos = tutus[0]
		roll = tutus[1]
		tilt = tutus[2]
		curl = tutus[3]
		sap = tutus[4]
	elif _balance != INF and _flail_t <= 0.0:
		# Sol kol yana açık: eğim sola gidince iner, sağa gidince kalkar
		pos = _free_base + Vector3(-0.1, 0.04 + _balance * 0.07, 0.06)
		roll = -30.0 - _balance * 25.0
		tilt = 0.0
		curl = -15.0
	elif _flail_t > 0.0:
		var k := clampf(_flail_t * 3.0, 0.0, 1.0)
		pos = _free_base + Vector3(0.02, 0.12 + sin(_hand_t * 21.0) * 0.03, -0.08) * k + Vector3(0, -0.45, 0) * (1.0 - k)
		roll = sin(_hand_t * 12.0) * 25.0
		tilt = 25.0 + sin(_hand_t * 16.0) * 18.0
		curl = -10.0
	elif _sleeve_t > 0.0:
		# Kolluğa bakış: sol kol öne, dirsekten hafif kıvrık (kıyafet değişimi fark edilsin)
		pos = _free_base + Vector3(0.1, 0.17, -0.08)
		roll = -15.0
		tilt = 15.0
		curl = -25.0
	elif hk > 0.0 and not floating:
		# Havada (zıplama, düşüş): sol kol yana açılır, avuç aşağı; inince iner
		pos = (_free_base + Vector3(0, -0.45, 0)).lerp(_free_base + Vector3(-0.09, -0.05, 0.04), hk)
		roll = -55.0 * hk
		tilt = 12.0
		curl = -12.0
	elif floating:
		# Kurbağalama: el öne uzanır, yana açılır, göğse döner. Dururken suyu hafifçe iter.
		var a := 1.0 if spd > 0.3 else 0.35
		var c := _stroke
		pos = _free_base + Vector3(0.1 - 0.1 * (0.5 + 0.5 * cos(c)) * a, 0.05 + 0.03 * sin(c) * a + sin(_float_t * 1.7) * 0.015,
			-0.1 * (0.5 + 0.5 * sin(c)) * a)
		roll = -60.0 + 30.0 * cos(c) * a     # avuç aşağı-dışa, suyu iter
		tilt = 10.0
		curl = -12.0
	if show:
		free_hand.visible = true
	tutan_el()
	var w := clampf(delta * (EL_IZLE_MERDIVEN if _ladder_hands else EL_IZLE if _grab or holding or free_hold != Vector3.INF or cam_held else 9.0), 0.0, 1.0)
	free_hand.position = free_hand.position.lerp(pos, w)
	if (free_hand.position - FREE_SHOULDER).length() > 0.01:
		_kol_don(free_hand, _sol_q(free_hand.position, roll, tilt, sap), w)
	_free_curl = lerpf(_free_curl, curl, w)
	if free_rig.palm:
		if holding and _esya_r() > 0.0:
			free_rig.kavra(_esya_r())
		elif _sol_r > 0.0 and free_hold != Vector3.INF and not holding and not cam_held:
			free_rig.kavra(_sol_r)
		elif _cubuk_r > 0.0 and _both_r != Vector3.INF:
			free_rig.kavra(_cubuk_r)
		else:
			free_rig.curl(_free_curl)
	if not show and free_hand.visible and free_hand.position.y < _free_base.y - 0.4:
		free_hand.visible = false

## Gösterilen eşyanın sapının yarıçapı (m, meta "tutus_r"; 0: 13 mm'lik ince sap, sıkı yumruk). Kalın sapta parmaklar sapın içinden geçiyordu
func _esya_r() -> float:
	return float(_prop_item.get_meta("tutus_r", 0.0)) if is_instance_valid(_prop_item) else 0.0


## Sol elin bir şeyi tutarkenki yeri (gösterilen eşya, uzanılan kenar, sap ya da yük, tespit makinesi): [yer, yuvarlanma, eğim, parmak
## kıvrımı, sapın ekseni]; boş dizi: hiçbir şey tutmuyor
func _sol_tutus(holding: bool, cam_held: bool) -> Array:
	var pos := Vector3.ZERO
	var roll := 0.0
	var tilt := 0.0
	var curl := 0.0
	var sap := Vector3.ZERO
	if holding:
		# Eşyanın sol alt köşesinden tutar; eşya inince el de onunla iner. 0.99.140: köşe eşyanın kendi kutusundan (sabit
		# -0,05 küçük kâğıda göreydi: 21 cm'lik kitapta ve defterde yumruk sayfanın ortasında, önünde kalıyordu)
		var kb: AABB = _prop_item.get_meta("kutu", AABB())
		var ts: Array = _prop_item.get_meta("tutus_sap", [])
		if ts.size() == 2:      # G38: [nokta, eksen] eşyanın yerelinde: yumruk o noktayı o eksende sarar (sol_tut'un elde taşınan hâli)
			var nk := _prop_item.transform * (ts[0] as Vector3)
			sap = _prop_item.basis.orthonormalized() * (ts[1] as Vector3)
			pos = nk
			var yr := _esya_r()
			for i in 4:
				pos = nk - _sol_q(pos, -20.0, 30.0, sap) * (HandRig.kavra_yeri(yr) if yr > 0.0 else _yumruk())
		elif _prop_item.has_meta("tutus"):
			pos = _prop_item.position + (_prop_item.get_meta("tutus") as Vector3)      # G38: sapından kavranan (denge sırığı)
		elif kb.size.x > 0.01:
			# El alt kenarın altında, parmak uçları kenarın önünde (alttan tutar): daha yukarıda parmaklar sayfayı örtüyordu
			# Yumruk sol alt köşeyi içine alır: eşyanın orta düzlemi yumruğun ortasından geçer (kenar parmakların arasında);
			# önde dursa sayfayı örter, altta dursa eşya parmak eklemlerinde dengede gibi okunuyordu
			pos = _prop_item.position + Vector3(kb.position.x + 0.035, kb.position.y - 0.03, kb.get_center().z + 0.012)
		else:
			pos = _prop_item.position + Vector3(-0.05, -0.065, 0.05)
		roll = 10.0 if sap == Vector3.ZERO else -20.0
		tilt = -10.0 if sap == Vector3.ZERO else 30.0
		curl = -70.0 if sap == Vector3.ZERO else -85.0
	elif _grab:
		pos = _grab_local
		roll = -25.0
		tilt = 38.0      # avuç aşağı, parmaklar kütüğün üstünden sarar
		curl = -80.0
	elif _flail_t <= 0.0 and free_hold != Vector3.INF:
		pos = free_hold
		roll = -20.0
		tilt = 30.0      # avuç aşağı, parmaklar sapı sarar
		curl = -85.0
		if _both_r == Vector3.INF or _sag_eksen != Vector3.ZERO:
			sap = free_eksen
		elif _avuc_ust:      # yatık yük iki avucun üstünde: avuç yukarı, parmaklar altından
			roll = AVUC_SOL.x
			tilt = AVUC_SOL.y
			curl = -22.0
		elif _avuc_duz:
			curl = DAYAN_KIVRIM
	elif _flail_t <= 0.0 and cam_held:
		# Makine sol avucun üstünde durur (bilek yanındayken el gövdenin içinde kalıyordu): avuç yukarı, parmaklar önden çıkar
		var alt := _cam.position + _cam.basis * _cam_taban()
		roll = 180.0
		curl = -10.0
		pos = alt
		for i in 4:
			pos = alt - _sol_q(pos, roll, tilt) * CAM_AVUC
	else:
		return []
	return [pos, roll, tilt, curl, sap]


func _sol_esya_tutar() -> bool:
	# Başkasının eline geçen eşya artık bizim değildir (sol kol ona uzanıp ekranı kapatıyordu)
	return is_instance_valid(_prop_item) and _prop_item.is_inside_tree() and camera.is_ancestor_of(_prop_item) and _both_r == Vector3.INF \
			and (_sag_kip == "" or String(_prop_item.get_meta("tur", "")) in SagTut.IKI)


func _sol_makine_tutar() -> bool:
	return is_instance_valid(_cam) and _cam.visible and _cam.get_parent() == camera and not _cam_pocket


## TUTAN EL GERİDE KALMAZ: el, tuttuğu şeyin (ip, sancak, merdiven, tepsi) son kareden beri gittiği yolu olduğu gibi gider; yumuşama
## (EL_IZLE) yalnız elin yeni tuttuğu yere yetişmesindedir. Hedef birden başka yere atladıysa (yeni tutuş) fazlası eklenmez, el oraya
## yumuşayarak gider. Bölümlerin eli öne alması gerekmez. Tutuş verildiği an (sol_tut, iki_tut, hold_both), her karenin sonunda
## (TutanEl) ve fizik adımında çağrılır; tuttuğu şeyi tween ile oynatan bölüm, oynattıktan sonra kendisi de çağırabilir.
const TASI_HIZ := 1.5             # m/sn: duran hedef ilk karede en çok bu hızla kalkar, sonra her karede en çok iki katına çıkar
const TASI_DONUS := 6.0           # rad/sn: dönüş için aynısı
var _tasi: Array = [[], []]       # sol, sağ: [yer, duruş, hız, dönüş hızı, bu karedeki yol, bu karedeki dönüş, kare]
var _tasi_dur := false            # tutuş yarım yazılmışken (iki_tut'un ortası) taşınmaz

func tutan_el() -> void:
	if _tasi_dur or free_hand == null or not is_inside_tree():
		return
	var iki := _both_r != Vector3.INF
	var r := Vector3.INF
	if iki:
		r = _hold_both_points()[1]
	var sol := _sol_tutus(_sol_esya_tutar(), _sol_makine_tutar()) if free_hand.visible or iki or free_hold != Vector3.INF else []
	if sol.is_empty():
		_tasi[0] = []
	else:
		_el_tasi(0, free_hand, sol[0], _sol_q(sol[0], sol[1], sol[2], sol[4]))
	if r == Vector3.INF or hand == null or not (_hand_shown or _both_acti) or (_hand_tween and _hand_tween.is_running()):
		_tasi[1] = []
	else:
		_el_tasi(1, hand, r, _sag_dur_q(r))


## Kare sonu: bölüm, tutulan şey ve kamera bu karedeki yerini aldıktan sonra (ellere kendi pozunu yazan AvucIsi 50'den önce)
class TutanEl extends Node:
	var oyuncu: Player

	func _init(p: Player) -> void:
		oyuncu = p
		name = "TutanEl"
		process_priority = 45

	func _process(_delta: float) -> void:
		oyuncu.tutan_el()
		if oyuncu.free_hand:
			KollukUzat.goster(oyuncu.free_rig, oyuncu.free_hand.position.distance_to(FREE_SHOULDER))
		if oyuncu.hand:
			KollukUzat.goster(oyuncu.rig, oyuncu.hand.position.distance_to(FREE_SHOULDER * Vector3(-1, 1, 1)))


func _el_tasi(k: int, h: Node3D, p: Vector3, q: Quaternion) -> void:
	var kare := Engine.get_process_frames()
	var z: Array = _tasi[k]
	if z.is_empty():
		_tasi[k] = [p, q, 0.0, 0.0, 0.0, 0.0, kare]
		return
	var dt := maxf(get_process_delta_time(), 0.001)
	if kare != int(z[6]):      # önceki karenin yolu hızdır; iki kareden eskiyse hedef durmuştu
		var surer := kare - int(z[6]) <= 2
		z[2] = float(z[4]) / dt if surer else 0.0
		z[3] = float(z[5]) / dt if surer else 0.0
		z[4] = 0.0
		z[5] = 0.0
		z[6] = kare
	var d: Vector3 = p - (z[0] as Vector3)
	if d != Vector3.ZERO:
		d = d.limit_length(maxf(maxf(float(z[2]) * 2.0, TASI_HIZ) * dt - float(z[4]), 0.0))
		z[4] = float(z[4]) + d.length()
		h.position += d
		z[0] = p
	var dq := (q * (z[1] as Quaternion).inverse()).normalized()
	if dq.w < 0.0:
		dq = -dq
	var aci := dq.get_angle()
	if aci > 0.0001:
		var ga := minf(aci, maxf(maxf(float(z[3]) * 2.0, TASI_DONUS) * dt - float(z[5]), 0.0))
		z[5] = float(z[5]) + ga
		h.quaternion = (Quaternion(dq.get_axis().normalized(), ga) * h.quaternion).normalized()
		z[1] = q


## Sol elin dönüşü (kameranın yerelinde): kol omuzdan ele uzanır. eksen verilirse yumruk o sapı sarar
func _sol_q(pos: Vector3, roll: float, tilt: float, eksen := Vector3.ZERO) -> Quaternion:
	var aim := (pos - FREE_SHOULDER).normalized()
	var ek := eksen - aim * eksen.dot(aim)
	if ek.length() > 0.2:
		ek = ek.normalized()
		return Quaternion(Basis(ek, (-aim).cross(ek), -aim))
	return Quaternion(Basis.looking_at(aim, Vector3.UP)) * Quaternion(Vector3(0, 0, 1), deg_to_rad(roll)) * Quaternion(Vector3(1, 0, 0), deg_to_rad(tilt))


## Sol el, kameranın yerelindeki p noktasını yumruğunun içine alır (free_hold bileği koyar, bu kavranan noktayı).
## eksen: p'den geçen sapın yönü (başparmak + ucuna); verilmezse eski avuç aşağı duruş. Bırakmak: free_hold = Vector3.INF
func sol_tut(p: Vector3, eksen := Vector3.ZERO, yaricap := 0.0) -> void:
	_sol_r = yaricap
	var h := p
	for i in 4:
		h = p - _sol_q(h, -20.0, 30.0, eksen) * _yumruk(true)
	free_hold = h
	free_eksen = eksen
	tutan_el()


## İki el, iki ayrı sapta (zil çifti): her yumruk kendi noktasını kendi ekseninde sarar. Noktalar kameranın yerelinde;
## her karede yeniden verilebilir. Bırakmak: release_both()
var _sag_eksen := Vector3.ZERO

## sol_yaricap: sol elin sapı sağdakinden kalınsa (sağda kâğıt, solda sarılı sancak) onun yarıçapı; 0: ikisi de yaricap
func iki_tut(l: Vector3, l_eksen: Vector3, r: Vector3, r_eksen: Vector3, yaricap := 0.0, sol_yaricap := 0.0) -> void:
	_tasi_dur = true
	_cubuk_r = yaricap
	_sol_r = sol_yaricap
	# Kolun erişemeyeceği kadar yukarıdaki nokta sap boyunca aşağı kayar (bilek kutuya sıkıştırılınca yumruk ipin, direğin
	# yanında boşluğu tutuyordu: 39o'da ipten inerken). Aynı sapı tutan iki el birlikte kayar, araları bozulmaz.
	var kl := _erim_kay(l, l_eksen, false)
	var kr := _erim_kay(r, r_eksen, true)
	if l_eksen.normalized().dot(r_eksen.normalized()) > 0.95:
		kl = maxf(kl, kr)
		kr = kl
	l -= l_eksen.normalized() * kl
	r -= r_eksen.normalized() * kr
	sol_tut(l, l_eksen, sol_yaricap)
	var sol := free_hold
	var h := r
	for i in 4:
		h = r - _sag_q(h, r_eksen) * _yumruk()
	hold_both(sol, h, null, Vector3.ZERO, Vector3.ZERO, yaricap)
	_sol_r = sol_yaricap
	_sag_eksen = r_eksen      # hold_both sıfırlar (düz çağrıda eski avuç aşağı duruş)
	_tasi_dur = false
	tutan_el()


## İki elin BİLEKLERİ verilir (kameranın yerelinde), yumruklar eksenlerini sarar: bileğini kendi büken tutuş (29o'da ipe koşut kol) için.
## Yumruğun kavradığı nokta biliniyorsa iki_tut kullanılır
func bilekten_tut(l: Vector3, l_eksen: Vector3, r: Vector3, r_eksen: Vector3, yaricap := 0.0) -> void:
	_tasi_dur = true
	hold_both(l, r, null, Vector3.ZERO, Vector3.ZERO, yaricap)
	free_eksen = l_eksen
	_sag_eksen = r_eksen
	_tasi_dur = false
	tutan_el()


## Tutulan nokta için bileğin iki el kutusunun üstünden taşan payı: sap boyunca kaç metre inmeli (dike yakın olmayan sapta 0)
func _erim_kay(p: Vector3, eksen: Vector3, sag: bool) -> float:
	var ek := eksen.normalized()
	if absf(ek.y) < 0.5:
		return 0.0
	var kay := 0.0
	for tur in 3:
		var q := p - ek * kay
		var h := q
		for i in 4:
			h = q - (_sag_q(h, ek) if sag else _sol_q(h, -20.0, 30.0, ek)) * _yumruk(not sag)
		var tasan := h.y - IKI_EL_KUTU.end.y
		if tasan <= 0.0:
			break
		kay += tasan / ek.y
	return kay


## Kol döner: ön kolun yönü en kısa yoldan, bileğin burgusu kendi ekseninde. İkisi tek slerp'te birleşince büyük burguda kol
## havalanıyor, kolluğun içi huni gibi ekranı kaplıyordu (28o kazığı omza alırken)
static func _kol_don(h: Node3D, q: Quaternion, w: float) -> void:
	var c := h.quaternion
	var d0 := (c * Vector3.FORWARD).normalized()
	var d1 := (q * Vector3.FORWARD).normalized()
	if d0.dot(d1) < -0.99 or w >= 1.0:
		h.quaternion = q
		return
	var y := d0.slerp(d1, w).normalized()
	h.quaternion = (Quaternion(d0, y) * c).slerp(Quaternion(d1, y) * q, w).normalized()


## _sol_q'nun sağ el aynası (başparmak yerelde -X'te)
func _sag_q(pos: Vector3, eksen := Vector3.ZERO) -> Quaternion:
	var aim := (pos - Vector3(-FREE_SHOULDER.x, FREE_SHOULDER.y, FREE_SHOULDER.z)).normalized()
	var ek := eksen - aim * eksen.dot(aim)
	if ek.length() > 0.2:
		ek = -ek.normalized()
		return Quaternion(Basis(ek, (-aim).cross(ek), -aim))
	return Quaternion(Basis.looking_at(aim, Vector3.UP)) * Quaternion(Vector3(0, 0, 1), deg_to_rad(20.0)) * Quaternion(Vector3(1, 0, 0), deg_to_rad(30.0))


## Kürekte sol el sapta: sapın ucuna yakın tutar; uç kameraya fazla yakınsa kürek boyunca biraz içeriden. grip null
## ya da makine eldeyse el bırakır. (Bölüm 17, 19O: kürek kendi kendine çekiliyordu.)
## Ritim göstergesi açıkken (gerçekten çekerken) iki el sapta: ortak kürekçi eli (player/kurekci.gd El).
var _kurek_el: Node

func oar_hold(grip: OarGrip) -> void:
	if grip != null and not grip.oars.is_empty() and _ritimde():
		if not is_instance_valid(_kurek_el):
			_kurek_el = load("res://scripts/player/kurekci.gd").el_kur(self)
			for e: Dictionary in grip.oars.slice(0, 2):
				_kurek_el.kurekler.append(e["node"])
		return
	if is_instance_valid(_kurek_el):
		_kurek_el.birak()
	_kurek_el = null
	var hold := Vector3.INF
	if grip and grip.handle_point != Vector3.INF and grip.lock_point != Vector3.INF and not (_cam != null and _cam.visible):
		var lp := camera.to_local(grip.handle_point.lerp(grip.lock_point, 0.18))
		if lp.z > -0.35:
			lp = camera.to_local(grip.handle_point.lerp(grip.lock_point, 0.55))
		if lp.z < -0.3:
			hold = lp
	# Kürek tutmuyorken her karede çağrılıyor: sol elin başka tutuşunu (ip, sap, yük) silmez, yalnız kendi koyduğunu bırakır
	if hold == Vector3.INF and not _kurek_sol:
		return
	_kurek_sol = hold != Vector3.INF
	free_hold = hold


var _kurek_sol := false


## Sol el bir noktaya uzanır ve tutunur (zincir, ip, kenar): parmaklar kapanır, el orada kalır (release_grab'e kadar).
## El, noktanın ekrandaki yerine uzanır (ekranın sol yarısında, altyazı kutusunun üstünde kalacak biçimde sıkıştırılır):
## tutunulan şeyin üstünde görünür.
func reach_grab(world_point: Vector3) -> void:
	if free_hand == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var sp := Vector2(vp.x * 0.2, vp.y * 0.5)
	if not camera.is_position_behind(world_point):
		sp = camera.unproject_position(world_point)
	# Kenara yakın çizilen el (geniş açı) devleşiyordu: ortaya yakın tutulur
	sp.x = clampf(sp.x, vp.x * 0.26, vp.x * 0.5)
	sp.y = clampf(sp.y, vp.y * 0.46, vp.y * 0.62)
	var dir := camera.global_transform.basis.inverse() * camera.project_ray_normal(sp)
	_grab_local = dir * 0.5
	# E'ye basınca sağ el kendiliğinden uzanır; işi sol el görüyorsa sağ hemen iner (kolda, çiftede iki el birden uzanıyordu)
	if not _grab and _hand_tween and _hand_tween.is_running() and _hand_tween.get_meta("tur", "") == "reach":
		_hand_tween.kill()
		_hand_tween = create_tween()
		_hand_tween.tween_property(hand, "position", _hand_base, 0.1)
	_grab = true
	if not GameState.autotest and is_inside_tree():
		await get_tree().create_timer(0.35, false).timeout


func release_grab() -> void:
	_grab = false


## Otomatik testte hareketler anında olur; PACE ile (gerçek hızda çekim, animasyon denetimi) oynar.
func _instant() -> bool:
	return GameState.autotest and not GameState.pace


## Denge (ip, zincir, kiriş): iki kol yana açılır, eğilen tarafa göre biri iner biri kalkar. v = -1..1 eğim; INF kapatır.
var _balance := INF
func balance_arms(v: float) -> void:
	_balance = v


## Bölümün kendi kurduğu bir modeli sol elde taşıtır (taşınan makine parçası): kamera önünde, el onu tutar.
## Savaşta kılıç elde kalır (v0.99.90). Eskiden her dövüş bitince (Duel.stop) kılıç siliniyor, elde Büro kumandası ya
## da bölümün eşyası (bant, kitap) beliriyor, sonraki dövüşte kılıç yeniden çıkıyordu (Blakherna: "arada elimizden
## kılıç gidip telefon geliyor"). Duel.stop kılıcı ve kalkanı buraya bırakır; indirilmiş tutulur, sonraki dövüş aynı
## kılıcı devralır (Duel.start). El başka işe gerekince kınına girer: fotoğraf (camera_hold), kâğıt ve eşya gösterme
## (show_prop, hold_model), eşya seçme (select_item), el gösterme (show_remote), yük ya da sap (free_hold).
var keep_blade := true
var _kept: Dictionary = {}


## kollar: kılıcı ve kalkanı tutan kolu omza çevirir (Duel verir); kayma sürerken her adımda çağrılır.
func keep_drawn_blade(sword: Node3D, shield: Node3D, stowed: Array, hand_back: bool, kollar := Callable()) -> void:
	sheathe_blade(true)
	_kept = {"sword": sword, "shield": shield, "stowed": stowed, "hand_back": hand_back}
	var f := _instant()
	# Kılıç aşağıda, ucu öne; kalkan sol altta: dövüş duruşu değil, yürürken tutuş. Kabza ve el kadrajın altında, yalnız
	# namlu görünür (kabza yukarıda, bilek ters dönmüş duruyordu)
	for pr: Array in [[sword, Vector3(0.3, -0.5, -0.42), Vector3(-68, 8, -10)], [shield, Vector3(-0.46, -0.64, -0.55), Vector3(-10, 0, 8)]]:
		var n: Node3D = pr[0] as Node3D if is_instance_valid(pr[0]) else null
		if n == null or not is_instance_valid(n):
			continue
		n.visible = true
		if f:
			n.position = pr[1]
			n.rotation_degrees = pr[2]
		else:
			var tw := n.create_tween().set_parallel()
			tw.tween_property(n, "position", pr[1], 0.35).set_trans(Tween.TRANS_SINE)
			tw.tween_property(n, "rotation_degrees", pr[2], 0.35).set_trans(Tween.TRANS_SINE)
	if not kollar.is_valid():
		return
	if f or not is_instance_valid(sword):
		kollar.call()
	else:
		var tk := sword.create_tween()
		tk.tween_method(func(_x: float): kollar.call(), 0.0, 1.0, 0.4)


func has_kept_blade() -> bool:
	return not _kept.is_empty() and is_instance_valid(_kept.get("sword"))


## Sonraki dövüş elde tutulan kılıcı alır (Duel.start). Boş sözlük: elde kılıç yok.
func take_kept_blade() -> Dictionary:
	var k := _kept
	_kept = {}
	return k


## Kılıç kınına: aşağı iner ve kaybolur, saklanan eşyalar geri çıkar, el (dövüşten önce açıksa) geri gelir.
func sheathe_blade(instant := false) -> void:
	if _kept.is_empty():
		return
	var k := _kept
	_kept = {}
	for key in ["sword", "shield"]:
		var n = k.get(key)
		if n == null or not is_instance_valid(n):
			continue
		if instant or _instant() or not is_inside_tree():
			(n as Node3D).visible = false      # kare sonuna dek ağaçta kalır: bölüm sonu denetimi görmesin
			(n as Node3D).queue_free()
		else:
			var tw := (n as Node3D).create_tween()
			tw.tween_property(n, "position", (n as Node3D).position + Vector3(0, -0.5, 0.1), 0.25).set_ease(Tween.EASE_IN)
			tw.tween_callback((n as Node3D).queue_free)
	for n in k.get("stowed", []):
		if is_instance_valid(n):
			(n as Node3D).visible = true
	if k.get("hand_back", false):
		show_remote(true)


func hold_model(model: Node3D) -> void:
	sheathe_blade(true)
	if model.get_parent():
		model.get_parent().remove_child(model)
	camera.add_child(model)
	model.set_meta("transient", true)
	_prop_item = model
	_stow(true)
	model.tree_exiting.connect(_stow.bind(false), CONNECT_ONE_SHOT)
	_tepsi_tut.call_deferred(model)


## Geniş ve yatık yük (tepsi): iki avuç altında, yan kenarlarında (sol el köşesinden tutuyor, sağ el boşta açık duruyordu)
func _tepsi_tut(m) -> void:      # tipsiz: aynı karede silinen tepsiyi motor tipli parametreye vermiyor
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_instance_valid(m) or m != _prop_item or m.get_parent() != camera or _both_r != Vector3.INF or free_hold != Vector3.INF \
			or m.has_meta("tutus_sap") or m.has_meta("tutus") or String(m.get_meta("tut_kip", "")) != "" or _tarayici_elde():
		return
	var b := _yerel_kutu(m)
	if b.size.x < 0.3 or b.size.z < 0.24 or b.size.y > 0.22 or b.size.y > b.size.x * 0.5:
		return
	var c := b.get_center()
	var yan := b.size.x * 0.5 * 0.82
	avuclarla(Vector3(c.x - yan, b.position.y - 0.035, c.z + 0.04), Vector3(c.x + yan, b.position.y - 0.035, c.z + 0.04), m)
	# Tepsi elden gidince (biri aldı, kondu) eller de bırakır: tepsinin ardından uzanıp yerde kalıyordu
	while is_inside_tree() and is_instance_valid(m) and m.get_parent() == camera:
		await get_tree().process_frame
	if not is_inside_tree() or _both_r == Vector3.INF or _both_target == null:
		return
	var h: Variant = _both_target.get_ref()
	if h == null or (is_instance_valid(m) and h == m):
		release_both()


## Bir el aynı anda iki şey tutmaz: kâğıt, form, mektup gösterilirken (show_prop, hold_model) eldeki eşya ve kumanda
## gizlenir, kâğıt gidince geri gelir (telefonla form aynı elde yan yana görünüyordu). İç içe çağrılar sayılır.
var _stow_n := 0
## Sağ el (eşya eli) kadrajın altına iner; hold_both etkinken el yine nesnede (iki el taşıma önceliklidir)
var hand_tuck := false
var _remote_vis_saved := false
## Sayaçlı el indirme (tuck_hand): karşıdaki yanına gelip eşya alırken/gösterirken el ve eşyası kadrajdan iner
var _tuck_n := 0
## Sayaçlı tarayıcı gizleme (Nihat): tarayıcıyı tutan el karşıdakine kart uzatırken (Handover.pass_to)
var _tarayici_n := 0


## Nihat'ın tarayıcısı cebe girer/çıkar (bir el iki şey tutmaz: 3'te kartı uzatan elde tarayıcı Hikmet'in yüzünün
## önündeydi). _stow tarayıcıya dokunmaz: kart sol elde gösterilirken (show_prop) sağ eldeki tarayıcı yerinde kalır.
func tarayici_gizle(on: bool) -> void:
	_tarayici_n = maxi(0, _tarayici_n + (1 if on else -1))
	tarayici_gorun()


func tarayici_gorun() -> void:
	if is_instance_valid(_scanner):
		_scanner.visible = _tarayici_n == 0 and _both_r == Vector3.INF and not (is_instance_valid(tarayici) and tarayici.cepte)


## Bölüm söyler: tarayıcının burada işi var mı (iz aranıyor). İşi yokken cepte durur, el boştur
func tarayici_ac(on: bool) -> void:
	if is_instance_valid(tarayici):
		tarayici.isi = on
		if not on:
			tarayici.tara_sil()
			tarayici.yakin = 0.0


## Karşıdaki kişi yanına gelip eşya alırken ya da gösterirken sağ el ve eşyası kadrajdan iner (0.99.144: 12'de iç oğlanı
## Rubik küplü kolun, 3'te Hikmet telsizli kolun arkasında kalıyordu). İç içe çağrılar sayılır; on=false bir kat geri alır.
func tuck_hand(on: bool) -> void:
	_tuck_n = maxi(0, _tuck_n + (1 if on else -1))
	_stow(on)


func _stow(on: bool) -> void:
	if on:
		_stow_n += 1
		if _stow_n == 1:
			if _remote_model:
				_remote_vis_saved = _remote_model.visible
				_remote_model.visible = false
			if is_instance_valid(_held_model):
				_held_model.visible = false
	else:
		_stow_n = maxi(0, _stow_n - 1)
		if _stow_n == 0:
			if _remote_model:
				_remote_model.visible = _remote_vis_saved
			if is_instance_valid(_held_model):
				_held_model.visible = true


## Elde Telsiz-Kumanda var mı (Hikmet'in bölümleri: kumanda Tolga'da, yedeği bulunana dek el boş).
func set_holding_remote(on: bool) -> void:
	if _stow_n > 0:
		_remote_vis_saved = on        # kâğıt elden çıkınca uygulanır
		return
	if _remote_model:
		_remote_model.visible = on


## Telsiz-Kumanda Bölüm 1'den sonra cepte durur: el boş görünür (bütün oyun boyunca elde tutuluyordu). Oyuncu onu
## seçince (tekerlek, kırmızı düğme) çıkar; telsiz konuşmasında (radio_listen) bir süre elde görünür.
var _remote_taken := false
var _radio_t := 0
var _radio_no := 0
var _radio_bit := 0
var _radio_esya := ""      # telsiz konuşurken cebe inen eşya
var telsiz_yerde: Node3D = null      # yere konup öten telsiz (player/telsiz.gd): elde ikinci bir telsiz görünmez
func telsiz_eli(elde: bool) -> void:
	_remote_taken = elde
	_sync_remote()


func remote_out() -> bool:
	if is_instance_valid(telsiz_yerde):
		return false
	return hand_style != "tolga" or GameState.current_chapter < 2 or _remote_taken or _radio_t > 0


func _sync_remote() -> void:
	if hand_style == "tolga" and _remote_model:
		var on := held == 0 and remote_out()
		if _stow_n > 0:
			_remote_vis_saved = on
		else:
			_remote_model.visible = on
		if rig and held == 0 and rig.palm:
			rig.pose("remote" if on else "open")


## Telefon feneri: flaş, sonra birkaç saniye önü aydınlatan ışık (karanlık tünelde, gece sokağında işe yarar).
var _torch: SpotLight3D
func _phone_light() -> void:
	if camera == null:
		return
	var flash := OmniLight3D.new()
	flash.light_energy = 6.0
	flash.omni_range = 6.0
	camera.add_child(flash)
	get_tree().create_timer(0.12, false).timeout.connect(flash.queue_free)
	if is_instance_valid(_torch):
		_torch.queue_free()
	_torch = SpotLight3D.new()
	_torch.light_color = Color("f4f6ff")
	_torch.light_energy = 3.0
	_torch.spot_range = 14.0
	_torch.spot_angle = 28.0
	_torch.position = Vector3(0.1, -0.15, -0.3)
	camera.add_child(_torch)
	var t := _torch
	Crowd.sonra(t, 8.0, func():
		if is_instance_valid(t):
			t.queue_free())


## Elde hep bir şey olsun: kumanda cepteyken el çantadaki bir eşyayı tutar (oyuncunun en son seçtiği, yoksa
## default_item). Eli bilerek boşaltan (X) ya da çantası boş olan için el boş kalır.
var _held_log := ""
func _auto_hold() -> void:
	if hand_style != "tolga" or _remote_model == null or not _hand_shown or hands_free or held != 0 or remote_out():
		return
	var sc := _scene_key()
	if Items.el_bos(sc, get_tree().current_scene) and str(GameState.flags.get("held_item_scene", "")) != sc:
		if GameState.autotest and _held_log != sc:
			_held_log = sc
			print("HELDDEFAULT scene=%s item=bos" % sc)
		return      # savaş bölümü: oyuncu bu bölümde bir eşya seçmediyse el boş (kumanda da çıkmaz)
	var d := default_item()
	if GameState.autotest and _held_log != _scene_key():
		_held_log = _scene_key()
		print("HELDDEFAULT scene=%s item=%s" % [_held_log, "remote" if d < 0 else GameState.bag[d]])
	if d < 0:
		# Bölüme uyan eşya yok: el boş durmasın, Büro'nun kumandası çıkar (elde hep bölümle ilgili bir şey)
		if GameState.current_chapter >= 2:
			select_item(0, true)
		return
	select_item(d + 1, false)


## Oyuncu seçmediyse elde ne durur: önce oyuncunun BU bölümde seçtiği, sonra bölümün eşyası (Items.CHAPTER_HOLD),
## o da yoksa -1 (Büro kumandası). Oyuncunun seçimi bölümden bölüme taşınmaz: bir kez leblebi seçen bütün oyunu
## (fragmanları da) elinde leblebiyle geçiriyordu. Telefon yalnız kullanıldığı an çıkar.
func default_item() -> int:
	var sc := _scene_key()
	if str(GameState.flags.get("held_item_scene", "")) == sc:
		var want := str(GameState.flags.get("held_item", ""))
		if want == "remote":
			return -1
		var i := GameState.bag.find(want)
		if i >= 0:
			return i
	for id: String in Items.bolum_eli(sc, get_tree().current_scene if is_inside_tree() else null):
		var j := GameState.bag.find(id)
		if j >= 0:
			return j
	return -1


func _scene_key() -> String:
	var sc := get_tree().current_scene if is_inside_tree() else null
	return sc.scene_file_path.get_file().get_basename() if sc else ""


## Sahne eşyayı bir an eline verir ("telefona bakar", deprem ölçeri); sec sonra (0: elle hold_default) eski eşyaya döner.
func hold_now(id: String, sec := 0.0) -> void:
	var i := GameState.bag.find(id)
	if i < 0:
		return          # çantada yok (1. bölümde alınmadı ya da bitti): elde gösterilmez
	if not _hand_shown:
		show_prop(id, maxf(sec, 2.0))
		return
	select_item(i + 1, false)
	if sec > 0.0:
		get_tree().create_timer(sec, false).timeout.connect(func():
			if held_item() == id:
				hold_default())


## Eldeki ya da gösterilen çakmak yanar: alev ve küçük ışık (sahnede çakılan çakmak alevsizdi). isik: bölümün kendi ışığı yoksa
func cakmak_yak(sn := 2.5, isik := true) -> void:
	# El eşyayı değiştirirken (0,12 sn) eldeki hâlâ eskisidir: alev ona takılıp onunla siliniyordu
	for i in 60:
		if not (_hand_shown and held_item() == "lighter" and _held_id != "lighter") or not is_inside_tree():
			break
		await get_tree().process_frame
	var m: Node3D = _held_model if _hand_shown and held_item() == "lighter" else null
	var yer := Vector3(0, 0.15, 0)
	var k := 1.0
	if m == null and is_instance_valid(_prop_item) and String(_prop_item.get_meta("tur", "")) == "lighter":
		m = _prop_item.get_meta("model", _prop_item)            # gösterilen eşya küçük ölçekte
		if m == _prop_item:
			yer = Vector3(0, 0.0275, 0)
			k = 0.45
	if m == null:
		return
	var yanan: Array[Node] = [Flame.tongue(m, yer, 0.07 * k, 0.17 * k, 2.0)]
	if isik:
		var l := OmniLight3D.new()
		l.light_color = Color("ffb060")
		l.light_energy = 1.5
		l.omni_range = 3.0
		m.add_child(l)
		yanan.append(l)
	Crowd.sonra(m, sn, func():
		for n in yanan:
			if is_instance_valid(n):
				n.queue_free())


## Sahnenin verdiği eşya cebe döner, el oyuncunun seçtiği (ya da varsayılan) eşyayı tutar.
func hold_default() -> void:
	if GameState.bag.is_empty() or not _hand_shown:
		return
	select_item(default_item() + 1, false)          # -1 + 1 = 0: kumanda


## Telsizden konuşma: kumanda cepten çıkar, konuşma bitince (secs) geri girer.
func radio_listen(secs := 4.0) -> void:
	if is_instance_valid(telsiz_yerde):
		return
	if hand_style != "tolga" or _remote_model == null or (remote_out() and _radio_t == 0 and (not hands_free or GameState.current_chapter < 2)):
		return
	# Elde eşya varken (küp, leblebi) telsiz konuşuyor, kumanda hiç görünmüyordu: eşya cebe iner, konuşma bitince geri gelir
	if held > 0 and _radio_t == 0 and _stow_n == 0 and not GameState.autotest and _kept.is_empty() and _both_r == Vector3.INF \
			and not is_instance_valid(_prop_item) and not (_cam != null and _cam.visible):
		_radio_esya = held_item()
	var bit := Time.get_ticks_msec() + int(secs * 1000.0)
	if _radio_t > 0 and bit <= _radio_bit:
		return      # süren dinleme daha uzun: yeni telsiz satırı onu kısaltmaz, yalnız uzatır
	_radio_bit = bit
	_radio_no += 1
	var id := _radio_no
	_radio_t = id
	if _radio_esya != "" and held > 0:
		select_item(0, false)
	_radyo_eli()
	_sync_remote()
	_refresh_held_label()
	if not is_inside_tree():
		return
	await get_tree().create_timer(secs, false).timeout
	if (_radio_esya != "" or _radio_el) and _radio_t == id:      # söz sürerken eşya geri çıkmaz
		var h := get_tree().get_first_node_in_group("hud") as Hud if is_inside_tree() else null
		var bek := 0.0
		# Cevap seçilirken de ("Cevap ver / Şimdi olmaz") elde kalır: eşya geri çıkıyor, Tolga telsize leblebi kesesiyle cevap veriyordu
		while h != null and is_instance_valid(h) and (h.is_talking() or h.is_choosing()) and bek < 12.0 and _radio_t == id and is_inside_tree():
			bek += 0.4 if h.is_talking() else 0.0
			await get_tree().create_timer(0.4, false).timeout
	if _radio_t == id:
		_radyo_kapan(true)


## Süren telsiz dinlemesini hemen bitirir; cebe inen eşyayı ele geri koymaz (onu çağıran bölüm seçer)
func radio_bitir() -> void:
	_radyo_kapan(false)


var _radio_el := false      # gizli el yalnız telsiz için açıldı
var _radio_el_yut := false  # o el açıkken bölüm eli gizledi: "geri aç" dediğinde yine gizli kalır

## Eli bilerek boş olan (12b, 20, 22o, 36b, 37o'nun açılışı ya da X): telsiz konuşurken kumanda çıkmıyordu, el görünmüyordu.
## El başka işteyse (kılıç, merdiven, taşınan yük, fotoğraf makinesi) açılmaz
func _radyo_eli() -> void:
	if _hand_shown or not hands_free or GameState.autotest or combat or ladder != null or is_down or move_mode != "walk" or _stow_n > 0 \
			or free_hold != Vector3.INF or _both_r != Vector3.INF or not _kept.is_empty() or is_instance_valid(_prop_item) or hand_tuck \
			or _item_busy or _outfit_busy or (_cam != null and _cam.visible) or (traversal != null and traversal.state != ""):
		return
	_radio_el_yut = false
	show_remote(true)
	_radio_el = true


func _radyo_kapan(esya_geri: bool) -> void:
	_radio_t = 0
	var geri: int = GameState.bag.find(_radio_esya) + 1 if _radio_esya != "" and esya_geri else 0
	_radio_esya = ""
	# Bu arada elini boşaltan (X), kumandayı seçen ya da eli bölümce gizlenen oyuncunun eline eşya geri konmaz
	if geri > 0 and held == 0 and _hand_shown and not hands_free and not _remote_taken and _kept.is_empty() and is_inside_tree():
		select_item(geri, false)
	var indir := _radio_el and hands_free and _hand_shown and held == 0 and is_inside_tree()
	_radio_el = false
	if indir:
		show_remote(false)      # kumandayla birlikte iner
		get_tree().create_timer(0.55, false).timeout.connect(_sync_remote)
	else:
		_sync_remote()
		if esya_geri:
			_auto_hold()      # söz sürerken elini iki kez değiştirenin (X, X) eli açık ve boş kalmasın
	_refresh_held_label()


func _refresh_held_label() -> void:
	var hud := get_tree().get_first_node_in_group("hud") as Hud if is_inside_tree() else null
	if hud:
		hud.set_held(-1 if hands_free and not _hand_shown else held, held_item())


## Gösterilen eşyayı erken bırakır (uzun süre tutulan denge sırığı gibi): aşağı iner ve silinir.
func drop_prop() -> void:
	if not is_instance_valid(_prop_item):
		return
	var it := _prop_item
	_prop_item = null
	var tw := create_tween()
	tw.tween_property(it, "position", Vector3(0.08, -0.55, -0.42), 0.05 if _instant() else 0.3)
	tw.tween_callback(it.queue_free)


## Kollar savrulur (düşüş, tökezleme, kayma).
func flail(seconds := 0.6) -> void:
	_flail_t = maxf(_flail_t, seconds)


## Bölümün kendi düşüşü için ortak his (Bölüm 2 kızaktan uçuş, 44b kuyu): sure boyunca kollar savrulur, kamera
## hafifçe sarsılır, rüzgâr yükselir; bagir ise Tolga Bölüm 2'deki gibi bağırır (var olan D2_T_FALL_SCREAM), süre
## sonunda kesilir. Akışı beklemez, süreyi değiştirmez. Serbest düşüşte (≥ 3 m) aynı his kendiliğinden gelir.
func dusus_hissi(sure: float, bagir := false) -> void:
	if his:
		his.dusus(sure, bagir)


## Pijama durumu (Bölüm 1): kollar (sol, sağ, "iki el" kolluğu) ve üçüncü şahıs modeli buna göre. Aynı değerse bir şey yapmaz.
func set_pyjama(on: bool) -> void:
	if pyjama == on:
		return
	pyjama = on
	if hand_style != "tolga":
		return
	var sl := _sleeve_color()
	var cuff := _cuff_color()
	var stripe := PJ_STRIPE if on else Color(0, 0, 0, 0)
	if free_rig:
		free_rig.restyle(sl, cuff, stripe)
	if rig:
		rig.restyle(sl, cuff, stripe)
	_build_free_sleeve()
	var both := hand.get_node_or_null("BothSleeve") if hand else null
	if both:
		both.queue_free()
	_kol_guncelle()


## G28b: oynanan kişinin ve kıyafetin kol modeli (GModel kapalıysa ya da model yoksa boş: prosedürel el).
func _kol_adi() -> String:
	if not GModel.acik():
		return ""
	var ad := "kol_tolga"
	if hand_style == "hikmet":
		ad = "kol_hikmet"
	elif hand_style == "nihat":
		ad = "kol_nihat"
	elif pyjama:
		ad = "kol_tolga_pijama"
	elif wears_kaftan():
		ad = "kol_tolga_kaftan"
	return ad if HandRig.var_mi(ad) else ""


## Kıyafet değişti: iki el yeni kol modeliyle yeniden kurulur (önden yüklenmiş sahneden; eşya elde kalır).
func _kol_guncelle() -> void:
	var ad := _kol_adi()
	var t0 := Time.get_ticks_usec()
	for r: HandRig in [rig, free_rig]:
		if r != null and r.kol != ad:
			r.kol_kur(ad)
	_kol_model_kipi()
	if GameState.autotest:
		print("KOLDEGIS %s ms=%.1f" % [ad, (Time.get_ticks_usec() - t0) / 1000.0])     # ölçüt ≤ 50 ms (DÜZELTME 13)


## Model kolda prosedürel kolluk uzantıları (FreeSleeve, BothSleeve) gizlenir: model kolun kendi dirsek uzantısı var.
const KollukUzat := preload("res://scripts/player/kolluk_uzat.gd")
func _kol_model_kipi() -> void:
	KollukUzat.tak(rig)
	KollukUzat.tak(free_rig)
	var m := free_rig != null and free_rig.model_mi()
	var fs := free_hand.get_node_or_null("FreeSleeve") as Node3D if free_hand else null
	if fs:
		fs.visible = not m
	var bs := hand.get_node_or_null("BothSleeve") as Node3D if hand else null
	if bs:
		bs.visible = not (rig != null and rig.model_mi())


## Kaftan, fes ve kişi kendi bayraklarından değişir (bölüm kodu, HUD): kol modelini 4 Hz'de denetler. Autotest ve kare
## çekiminde de çalışır (outfit_view görünüşü atlanır, kol yine değişir).
const KolDolgu := preload("res://scripts/player/kol_dolgu.gd")
var _kol_t := 0.0
func _kol_denetle(delta: float) -> void:
	_kol_t -= delta
	if _kol_t > 0.0:
		return
	_kol_t = 0.25
	if rig == null and free_rig == null:
		return
	KolDolgu.guncelle(self)
	var ad := _kol_adi()
	if (rig != null and rig.kol != ad) or (free_rig != null and free_rig.kol != ad):
		_kol_guncelle()


func _sleeve_color() -> Color:
	if pyjama and hand_style == "tolga":
		return PJ_SLEEVE
	return {"hikmet": Color("5b7fb3"), "nihat": Color("4a4a52")}.get(hand_style, Color("2b2f38")) as Color


func _cuff_color() -> Color:
	return Color("a9c1e3") if hand_style == "hikmet" else Color("f4f1ea")


## Sol elin omza uzanan kolluğu (ve pijamadaysa çizgileri); pijama değişince yeniden kurulur.
func _build_free_sleeve() -> void:
	if free_hand == null:
		return
	var old := free_hand.get_node_or_null("FreeSleeve")
	if old:
		free_hand.remove_child(old)
		old.queue_free()
	var set := Node3D.new()
	set.name = "FreeSleeve"
	free_hand.add_child(set)
	# Kolluk omuza doğru uzun: ekranın dışına çıkar, ucu görünmez
	# Kolluk gölge atmaz: kolun gölgesini ShadowBody atar (çift kol gölgesi olmasın)
	Props.cyl(set, 0.043, 0.34, Vector3(-0.02, -0.048, 0.3), _sleeve_color(), Vector3(90, 0, 0), 8).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if pyjama and hand_style == "tolga":
		for z: float in [0.2, 0.26, 0.32, 0.38, 0.44]:
			Props.cyl(set, 0.0475, 0.014, Vector3(-0.02, -0.048, z), PJ_STRIPE, Vector3(90, 0, 0), 8).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Props.strip_outlines(set)
	_kol_model_kipi()


func _build_free_hand() -> void:
	free_hand = Node3D.new()
	free_hand.position = _free_base + Vector3(0, -0.45, 0)
	free_hand.rotation_degrees = Vector3(12, 14, 0)
	free_hand.visible = false
	camera.add_child(free_hand)
	var sleeve := _sleeve_color()
	var cuff := _cuff_color()
	var skin := {"hikmet": Color("e0a57e"), "nihat": Color("ecb892")}.get(hand_style, Color("e6ad88")) as Color
	_build_free_sleeve()
	# Sağ elin (HandRig) aynası: aynı avuç, eklemli parmaklar; tutunurken parmaklar kıvrılır (free_rig.curl)
	free_rig = HandRig.new(skin, sleeve, cuff)
	free_rig.position = Vector3(-0.02, -0.05, 0.0)
	free_rig.scale = Vector3(-1, 1, 1)
	free_rig.kol = _kol_adi()       # model kipinde aynalı ağ (negatif ölçek modelde kalmaz: HandRig._aynala)
	free_hand.add_child(free_rig)
	(func():
		free_rig.palm.rotation_degrees = Vector3.ZERO
		free_rig.curl(-15.0)).call_deferred()
	Props.strip_outlines(free_hand)
	_kol_model_kipi()


## Koşu bölümü için zıplama (otomatik test de kullanır).
func jump() -> void:
	if is_on_floor():
		velocity.y = JUMP


## Bakılana göre odak ve istem. Sokaktaki yabancı ("npc:crowd") bir replik/konuşma sürerken odak olmaz: istemi çıkmaz, E ona
## gitmez (YAYA-1; görev kişileri, eşya ve kapılar etkilenmez). _istem: buranın yazdığı istem; odak gidince, bölüm kendi istemini
## yazmadıysa silinir (focus_changed'i dinlemeyen bölümlerde — 23, 12b, 13 — "E · Konuş: Kadın" ekranda asılı kalıyordu).
var _istem := ""


func _update_focus() -> void:
	var id := ""
	_odak_g = null
	if not frozen and _ray.is_colliding():
		var c := _ray.get_collider()
		if c and c.has_meta("interact_id"):
			id = c.get_meta("interact_id")
			_odak_g = c
	if id == "" and not frozen and zone_focus == "":
		id = _yakin_odak()
		if id == "":
			id = _icinde_odak()
	if not frozen and zone_focus != "":
		id = zone_focus
		_odak_g = null
	# Tolga'ya ait yan içerik (konseyde sigortacı, hattatın "T-O-L-G-A" dersi) Nihat ya da Hikmet oynanırken açılmaz
	if hand_style != "tolga" and id in SideEvents.YALNIZ_TOLGA:
		id = ""
	# Mini oyun da söz sürerken açılmaz: kart seçişi arkadaki seslendirilmiş sözleri geçiyor, konuşma bitince oyuncu oyunun ortasında
	# çözülüyordu (10g pazarlık, 6b mangala)
	if id == "npc:crowd" or (id.begins_with("mg:") and not GameState.autotest):
		var h := get_tree().get_first_node_in_group("hud") as Hud
		if h and h.yabanci_susar():
			id = ""
	if id.begins_with("ev:") and SideEvents.sahne_kapali(id, get_tree().get_first_node_in_group("hud") as Hud):
		id = ""
	if odak_kapali:
		id = ""
		_odak_g = null
	if id != focus_id:
		focus_id = id
		focus_changed.emit(id)
		var hud := get_tree().get_first_node_in_group("hud") as Hud
		if id.begins_with("mg:") or id.begins_with("npc:") or id.begins_with("ev:"):
			if hud:
				hud.set_prompt(tr("UI_PROMPT_MG_" + id.trim_prefix("mg:").to_upper()) if id.begins_with("mg:") else SideEvents.prompt(id))
				_istem = hud.prompt_text()
		elif _istem != "":
			if hud and hud.prompt_text() == _istem:
				hud.set_prompt("")
			_istem = ""


## Basıştan sonra bakılan şey aynı kalırsa focus_changed gelmez, iş bitse de eski istem asılı kalırdı (10z: dolu kovada "kovayı
## doldur"). Yazı basıştan öncekiyle aynı duruyorsa odak bir kez daha duyurulur: bölüm yeni duruma göre yazar ya da siler.
## Bölüm istemi kendisi değiştirdiyse ya da sildiyse karışmaz.
func _istem_tazele(id: String, once: String) -> void:
	for sn: float in [0.05, 0.45]:
		await get_tree().create_timer(sn, false).timeout
		var h := get_tree().get_first_node_in_group("hud") as Hud if is_inside_tree() else null
		if h == null or frozen or focus_id != id or h.prompt_text() != once:
			return
		focus_changed.emit(id)


## Bakılan şey yeniden duyurulur (istemi başkası silmişse geri yazılsın)
func odak_yenile() -> void:
	focus_id = ""
	_istem = ""
	_update_focus()


## Hoşgörülü odak: nişangâh küçük bir eşyanın (kâğıt, anahtar, kol) birkaç santim yanındaysa da istem çıkar. Tam üstüne
## bakılan her zaman önceliklidir; duvarın arkasındaki ve sokaktaki yabancılar sayılmaz.
const ODAK_PAY := 0.14
var _odak_sekil: SphereShape3D

func _yakin_odak() -> String:
	if camera == null or not camera.is_inside_tree() or not camera.current:
		return ""
	if _odak_sekil == null:
		_odak_sekil = SphereShape3D.new()
		_odak_sekil.radius = ODAK_PAY
	var uzay := get_world_3d().direct_space_state
	var goz := camera.global_position
	var ileri := -camera.global_basis.z
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _odak_sekil
	q.collision_mask = 2
	q.collide_with_areas = false
	q.exclude = [get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, goz + ileri * 0.25)
	q.motion = ileri * (_ray.target_position.length() - 0.25 - ODAK_PAY)
	var pay := uzay.cast_motion(q)
	if pay.is_empty() or pay[1] >= 1.0:
		return ""
	q.transform.origin += q.motion * pay[1]
	q.motion = Vector3.ZERO
	var bul := uzay.get_rest_info(q)
	if bul.is_empty():
		return ""
	var c := instance_from_id(bul["collider_id"])
	if c == null or not c.has_meta("interact_id"):
		return ""
	var id := str(c.get_meta("interact_id"))
	if id.begins_with("npc:"):
		return ""
	var nokta: Vector3 = bul["point"]
	var engel := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(goz, nokta, 1, [get_rid()]))
	if not engel.is_empty() and (engel["position"] as Vector3).distance_to(nokta) > 0.12 and engel["collider"] != c:
		return ""
	_odak_g = c
	return id


## Göz E kutusunun içindeyse ışın onu görmez: işin dibine sokulan oyuncu istemi yitiriyordu (10L: kazı duvarı). Kutunun
## ortası bakış yönündeyse odak odur; kişiler sayılmaz.
func _icinde_odak() -> String:
	if camera == null or not camera.is_inside_tree() or not camera.current:
		return ""
	var q := PhysicsPointQueryParameters3D.new()
	q.position = camera.global_position
	q.collision_mask = 2
	q.exclude = [get_rid()]
	var en := 0.5
	var iyi := ""
	for v in get_world_3d().direct_space_state.intersect_point(q, 6):
		var c := v["collider"] as Node3D
		if c == null or not c.has_meta("interact_id") or str(c.get_meta("interact_id")).begins_with("npc:"):
			continue
		var orta := c.global_position
		for k in c.get_children():
			if k is CollisionShape3D:
				orta = (k as Node3D).global_position
				break
		var d := orta - camera.global_position
		d.y *= 0.4      # kutunun ortası çoğu kez göz hizasının altındadır
		var uy := 1.0 if d.length() < 0.12 else (-camera.global_basis.z).dot(d.normalized())
		if uy > en:
			en = uy
			iyi = str(c.get_meta("interact_id"))
			_odak_g = c
	return iyi


var _odak_g: Object = null


## Odaktaki etkileşim kutusu (yoksa null; bölgeyle gelen odakta kutu yoktur)
func odak_govde() -> Node3D:
	return _odak_g as Node3D if is_instance_valid(_odak_g) else null


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


var _sars_t := 0.0
var _sars_yatis := 0.0

## Yumuşak sarsıntı gürültüsü (−1..1): üç uyumsuz dalga; kanal: ayrı eksenler ayrı salınır
func _sars(kanal: int) -> float:
	var t := _sars_t + kanal * 17.3
	return sin(t * 2.1) * 0.5 + sin(t * 3.7 + 1.3) * 0.32 + sin(t * 6.1 + 2.9) * 0.18


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Yaralanma: can düşer, ekran kenarı kızarır, darbe yönüne yatar. no_down: dövüşte yere düşmeyi Duel karar verir.
## Kılıç darbesi (no_down) rakibin zorluk ayarlı hasarıyla gelir; ok ve gülle burada zorlukla çarpılır.
func hurt(amount: float, from := Vector3.INF, no_down := false) -> void:
	if is_down or amount <= 0.0:
		return
	if not no_down:
		var kara := get_tree().get_first_node_in_group("hud") as Hud
		if kara != null and kara._fade.color.a > 0.9:
			return          # kapkara ekranda ok, taş, kurşun can götürmez (oyuncu ne göründüğünü bilir ne kaçabilir)
		amount *= GameState.diff("hazard")
	hp = maxf(0.0, hp - amount)
	_hurt_t = 0.0
	hurt_taken.emit(amount)
	Fx.edge(Color("ff2a1a"), clampf(0.4 + amount / 80.0, 0.4, 0.9), 0.55)
	Fx.trauma(clampf(amount / 60.0, 0.2, 0.8))
	Audio.stinger("hurt", -4.0)
	if from != Vector3.INF and camera and float(GameState.settings.get("fx", 1.0)) > 0.0:
		var side := signf(global_transform.basis.x.dot(from - global_position))
		camera.rotation.z += deg_to_rad(5.0) * (side if side != 0.0 else 1.0)
	_show_hp()
	if hp <= 0.0 and not no_down:
		down()


## Yere düşme: ölüm yok. Kamera yere iner, ekran kararır, kalp atışı; 40 canla kalkılır. Bölüm `downed` ile ceza verir.
## telsiz=false: kaldıran biri var, Nihat "Kalkın Tolga Bey!" demez (32o azap)
func down(telsiz := true) -> void:
	if is_down:
		return
	is_down = true
	downs += 1
	GameState.combat_add("downs")
	hp = 0.0
	downed.emit()
	Audio.stinger("heart")
	var hud := get_tree().get_first_node_in_group("hud")
	if _sersem_tw:
		_sersem_tw.kill()
	if not GameState.autotest and is_inside_tree():
		var tw := create_tween()
		# Merdivende yere inmez: basamağa yığılır
		tw.tween_property(self, "eye_height", 0.45 if ladder == null else EYE - 0.4, 0.35).set_ease(Tween.EASE_IN)
	# Yakında dost varsa kararmaz: koşup gelir, geriye çeker (scripts/player/dusus.gd); yoksa eski kızıl kararma
	var dost: Node = load("res://scripts/player/dusus.gd").kur(self) if telsiz and not GameState.autotest else null
	if dost == null and hud and hud.has_method("fade_to"):
		await hud.fade_to(0.85, 0.5, Color(0.25, 0.0, 0.0))
	if telsiz and hud and hud.has_method("bark"):
		hud.bark("SPK_NIHAT", "D_DOWNED_N_%d" % (1 + (downs - 1) % 3), 3.0)
	if dost != null:
		await dost.bitti
	else:
		await get_tree().create_timer(1.2 if not GameState.autotest else 0.3, false).timeout
	if not is_inside_tree():
		return
	Audio.stinger("heart")
	if not GameState.autotest and not has_meta("yerde_kal"):      # surdan atılan ayılınca da yatar (30o)
		var tw2 := create_tween()
		tw2.tween_property(self, "eye_height", EYE, 0.8).set_trans(Tween.TRANS_SINE)
	if hud and hud.has_method("fade_to"):
		await hud.fade_to(0.0, 0.8, Color(0.25, 0.0, 0.0))
	hp = 40.0
	_hurt_t = 0.0
	is_down = false
	_show_hp()


## Yerdeyken yürünmez; can 25'in altındayken ağır adım.
func _wound_mult() -> float:
	if is_down:
		return 0.0
	return 0.8 if hp < 25.0 else 1.0


## Can dolumu, düşük canda kalp atışı, can şeridi (yalnız can eksikken ve dövüş dışında görünür).
func _health_tick(delta: float) -> void:
	if is_down:
		return
	_hurt_t += delta
	if hp < MAX_HP and _hurt_t > 4.0 and not combat:
		hp = minf(MAX_HP, hp + 8.0 * GameState.diff("regen") * delta)
	if hp < 25.0:
		_heart_t -= delta
		if _heart_t <= 0.0:
			_heart_t = 1.3
			Audio.stinger("heart", -2.0)
	if _hp_layer:
		_hp_layer.visible = hp < MAX_HP - 0.5 and not combat
		_hp_iz = hp if _hp_iz < hp else move_toward(_hp_iz, hp, delta * (10.0 + absf(_hp_iz - hp) * 1.6))
		if _hp_layer.visible:
			_hp_bar.queue_redraw()


## Can şeridi (dövüş dışında): düellodaki çubukla aynı görünüş (koyu oluk, pirinç kenar, inen pay soluk kalır)
const Gosterge := preload("res://scripts/ui/gosterge.gd")
var _hp_iz := 100.0

func _show_hp() -> void:
	if _hp_layer == null:
		_hp_layer = CanvasLayer.new()
		_hp_layer.layer = 9
		add_child(_hp_layer)
		_hp_bar = Control.new()
		_hp_bar.size = Vector2(240, 12)
		_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_bar.draw.connect(_hp_ciz)
		_hp_layer.add_child(_hp_bar)
	_hp_bar.position = Vector2(30, get_viewport().get_visible_rect().size.y - 42.0)


func _hp_ciz() -> void:
	var r := Rect2(Vector2.ZERO, _hp_bar.size)
	var k := Gosterge.kutu(Color(0.07, 0.05, 0.04, 0.8), Gosterge.PIRINC.darkened(0.15), 9, 2)
	k.shadow_color = Color(0, 0, 0, 0.35)
	k.shadow_size = 5
	_hp_bar.draw_style_box(k, r.grow(4))
	var renk := Color("d84a3a") if hp >= 25.0 else Color("ff2a1a").lerp(Color("ff8a6a"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
	for a: Array in [[_hp_iz, Color("f0d8a8")], [hp, renk]]:
		if float(a[0]) > 0.5:
			_hp_bar.draw_style_box(Gosterge.kutu(a[1], Color(0, 0, 0, 0), 6, 0), Rect2(Vector2.ZERO, Vector2(maxf(r.size.x * float(a[0]) / MAX_HP, 12.0), 12.0)))


## Nihat'ın Büro donanımını açar (Bölüm 3'te depodan sonra, 7 ve 11'de baştan). Döner: donanım düğümü.
func enable_nihat_powers(chapter: int) -> NihatPowers:
	if powers == null:
		powers = NihatPowers.new()
		powers.chapter = chapter
		add_child(powers)
	return powers


## Oyuncuyu bir noktaya bakacak şekilde çevirir (ara sahneler için).
func face(point: Vector3) -> void:
	var to := point - global_position
	rotation.y = atan2(-to.x, -to.z)
	var flat := Vector2(to.x, to.z).length()
	camera.rotation.x = atan2(to.y - eye_height, flat)


# ---------------------------------------------------------------- el ve Telsiz-Kumanda

## Birinci şahıs el: redingot kolu, el ve koli bandıyla birleştirilmiş telsiz + TV kumandası.
func _build_hand() -> void:
	hand = Node3D.new()
	hand.position = _hand_base + Vector3(0, -0.4, 0)
	hand.rotation_degrees = Vector3(12, -14, 0)
	hand.visible = false
	camera.add_child(hand)
	if is_instance_valid(tarayici):      # el değişti (Nihat → Tolga): alet onunla gider
		tarayici.queue_free()
	tarayici = null
	if hand_style == "nihat":
		if _kol_adi() != "":
			_build_scanner_model()
		else:
			_build_scanner()
		return
	# El (v0.99.70): avuç, iki boğumlu parmaklar, başparmak; her eşyanın kendi tutuşu (HandRig). Eskiden bir top ve
	# yanında üç boncuktu, eşya elin önünde havada duruyordu
	var hikmet := hand_style == "hikmet"
	rig = HandRig.new(Color("e0a57e") if hikmet else Color("e6ad88"), _sleeve_color(), _cuff_color())
	rig.kol = _kol_adi()            # G28b: GModel açıkken görünen el gerçek kol modeli (parmak iskeletli)
	hand.add_child(rig)
	if rig.kol != "" and hand_style == "tolga":
		HandRig.on_yukle(["kol_tolga", "kol_tolga_pijama", "kol_tolga_kaftan"])     # kıyafet değişiminde takılma olmasın

	_remote_model = Node3D.new()
	_remote_model.name = "Remote"
	# TV kumandası (üstte) ve telsiz (altta)
	Props.box(_remote_model, Vector3(0.05, 0.022, 0.15), Vector3(0, -0.012, -0.07), Color("1f2229"))
	Props.box(_remote_model, Vector3(0.058, 0.035, 0.1), Vector3(0, -0.04, -0.06), Color("7d8794"))
	Props.cyl(_remote_model, 0.005, 0.12, Vector3(0.018, -0.02, -0.12), Color("2b2f3a"), Vector3(-60, 0, 0), 4)
	# Koli bandı
	Props.box(_remote_model, Vector3(0.064, 0.064, 0.022), Vector3(0, -0.026, -0.05), Color("c98a3a"))
	Props.box(_remote_model, Vector3(0.064, 0.064, 0.022), Vector3(0, -0.026, -0.1), Color("c98a3a"), Vector3(0, 0, 4))
	# Tuşlar ve kırmızı düğme
	for i in 3:
		Props.box(_remote_model, Vector3(0.008, 0.004, 0.008), Vector3(-0.012 + i * 0.012, 0.0, -0.035), Color("9aa0a8"))
	_red_light = Props.cyl(_remote_model, 0.011, 0.008, Vector3(0, 0.001, -0.125), Color("ff3b30"), Vector3.ZERO, 8, -1.0, 1.5)
	Props.strip_outlines(_remote_model)
	# G28: yeni modeller açıkken kumanda Tripo modeli (aynı kutu, aynı tutuş); kırmızı ışık modelin düğmesinde
	if EsyaModel.acik():
		var rl := EsyaModel.kumanda(_remote_model)
		if rl:
			_red_light = rl
		EsyaModel.on_yukle(GameState.bag)
	(func():
		rig.attach(_remote_model)
		rig.pose("remote")
		_thumb = rig.thumb[1]).call_deferred()     # rig kendi düğümlerini _ready'de kurar


## Nihat'ın eli: gri takım elbise kolu ve Büro'nun pirinç Paradoks Tarayıcısı (yeşil ekran, anten).
func _build_scanner() -> void:
	Props.cyl(hand, 0.05, 0.16, Vector3(0.03, -0.07, 0.1), Color("4a4a52"), Vector3(90, 0, 0), 8)
	Props.cyl(hand, 0.047, 0.03, Vector3(0.03, -0.065, 0.02), Color("f4f1ea"), Vector3(90, 0, 0), 8)
	Props.ball(hand, 0.05, Vector3(0.02, -0.05, -0.02), Color("ecb892"), Vector3(1.1, 0.8, 1.2), 8)
	Props.box(hand, Vector3(0.09, 0.05, 0.13), Vector3(0, -0.02, -0.08), Color("a8864a"))
	Props.box(hand, Vector3(0.094, 0.012, 0.135), Vector3(0, 0.004, -0.08), Color("6a5230"))
	_tarayici_tak(Tarayici.duz_cam(hand, Vector2(0.066, 0.06), Vector3(0, 0.0125, -0.095)))
	for i in 3:
		Props.cyl(hand, 0.007, 0.006, Vector3(-0.025 + i * 0.025, 0.012, -0.04), Color("d8b070"), Vector3.ZERO, 6)
	Props.cyl(hand, 0.004, 0.14, Vector3(0.035, 0.05, -0.13), Color("2b2f3a"), Vector3(-25, 0, 0), 4)
	Props.ball(hand, 0.01, Vector3(0.035, 0.115, -0.16), Color("ff5a4a"), Vector3.ONE, 5, 1.5)
	Props.label(hand, "Z", Vector3(0, -0.02, -0.0145 - 0.0005), 24, Color("4a3a1e"), Vector3(0, 0, 0), 0.04)
	_thumb = Node3D.new()
	_thumb.position = Vector3(-0.03, 0.012, -0.02)
	hand.add_child(_thumb)
	Props.cyl(_thumb, 0.012, 0.07, Vector3(0.012, 0, -0.035), Color("ecb892"), Vector3(90, -20, 0), 6)
	_red_light = Props.cyl(hand, 0.001, 0.001, Vector3(0, -0.05, 0), Color("000000"))
	Props.strip_outlines(hand)


## G28b (KARARLARIM 2): model kol açıkken Nihat'ın eli gerçek kol modeli (HandRig, kol_nihat) ve Paradoks Tarayıcısı
## avucunda düz tutulur (ekran bakana; tutuş "scanner", HandRig.GRIPS_MODEL). Tarayıcının gövdesi modelle
## (esya_paradoks_tarayici; prosedürel gövdenin kutusuna oturur), ekranı modelin kendi camında (Tarayici).
var _scanner: Node3D
static func tarayici_kur() -> Array:
	var sc := Node3D.new()
	sc.name = "Scanner"
	var govde := Node3D.new()
	govde.name = "Govde"
	sc.add_child(govde)
	Props.box(govde, Vector3(0.09, 0.05, 0.13), Vector3.ZERO, Color("a8864a"))
	Props.box(govde, Vector3(0.094, 0.012, 0.135), Vector3(0, 0.024, 0), Color("6a5230"))
	for i in 3:
		Props.cyl(govde, 0.007, 0.006, Vector3(-0.025 + i * 0.025, 0.032, 0.04), Color("d8b070"), Vector3.ZERO, 6)
	Props.cyl(govde, 0.004, 0.14, Vector3(0.035, 0.07, -0.05), Color("2b2f3a"), Vector3(-25, 0, 0), 4)
	Props.ball(govde, 0.01, Vector3(0.035, 0.135, -0.08), Color("ff5a4a"), Vector3.ONE, 5, 1.5)
	Props.strip_outlines(govde)
	# Modelin ekranı +X yüzünde, anteni +Y'de: eşya Y ← model +X (ekran bakana), eşya −Z ← model +Y (anten öne). Boy
	# gövdenin eninden (10 cm; anten kutuya katılmaz)
	var ekran: MeshInstance3D = null
	if EsyaModel.degistir(govde, "esya_paradoks_tarayici", {"e": [Vector3(0, 0, -1), Vector3(1, 0, 0)], "golge": false,
			"kutu": AABB(Vector3(-0.05, -0.03, -0.12), Vector3(0.1, 0.06, 0.2)), "k": Vector3(1, 0, 0), "y": "merkez"}) != null:
		ekran = Tarayici.cam_ayir(govde)      # modelin kendi camı (üstüne konan düz kutu eğik camdan taşıyordu)
	else:
		ekran = Tarayici.duz_cam(sc, Vector2(0.066, 0.06), Vector3(0, 0.0325, -0.015))
	Props.strip_outlines(sc)
	for g in sc.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return [sc, ekran]


func _build_scanner_model() -> void:
	rig = HandRig.new(Color("ecb892"), _sleeve_color(), _cuff_color())
	rig.kol = _kol_adi()
	hand.add_child(rig)
	var r := tarayici_kur()
	_scanner = r[0]
	_tarayici_tak(r[1])
	_red_light = Props.cyl(hand, 0.001, 0.001, Vector3(0, -0.05, 0), Color("000000"))
	(func():
		rig.attach(_scanner)
		rig.pose("open" if is_instance_valid(tarayici) and tarayici.cepte else "scanner")
		tarayici_gorun()
		_thumb = rig.thumb[1]).call_deferred()


func _tarayici_tak(cam: MeshInstance3D) -> void:
	scanner_screen = cam
	if cam == null:
		return
	tarayici = Tarayici.new()
	tarayici.name = "Tarayici"
	tarayici.sahip = self
	add_child(tarayici)
	tarayici.kur(cam)


var _kirmizi_mat: StandardMaterial3D


## Tarayıcıya yakınlık: 0 (iz yok, yeşil) .. 1 (iz dibinde, kırmızı ve sık bip)
func set_scanner(v: float) -> void:
	if is_instance_valid(tarayici):
		tarayici.yakin = clampf(v, 0.0, 1.0)


var _goster_tw: Tween

func show_remote(on: bool) -> void:
	if on:
		sheathe_blade(true)
		if _radio_el_yut:
			_radio_el_yut = false
			if hands_free:
				return
	elif _radio_el:
		_radio_el_yut = true
	_radio_el = false
	if on == _hand_shown:
		return
	_hand_shown = on
	# Yarım kalan göster/gizle hareketi biter: eski gizleme sonradan bitip yeni çıkan eli görünmez yapıyordu
	if _goster_tw and _goster_tw.is_running():
		_goster_tw.kill()
	if on and hand_style == "tolga":
		_sync_remote()
		_auto_hold.call_deferred()
		(func():
			var hud := get_tree().get_first_node_in_group("hud") as Hud
			if hud:
				hud.set_held(held, held_item())).call_deferred()
	hand.visible = true
	hand.position = _hand_base + (Vector3(0, -0.4, 0) if on else Vector3.ZERO)
	var tw := create_tween()
	_hand_tween = tw
	_goster_tw = tw
	tw.tween_property(hand, "position", _hand_base + (Vector3.ZERO if on else Vector3(0, -0.4, 0)), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not on:
		tw.tween_callback(func():
			if not _hand_shown:
				if _both_r == Vector3.INF:
					hand.visible = false
				else:
					_both_acti = true)      # iki elli iş sürüyor: el iş bitince gizlenir


## Kırmızı düğmeye basılı tutma (0..1): başparmak iner, düğme parlar, el titrer.
func press_red(v: float) -> void:
	if _thumb == null:
		return
	if v > 0.0 and (held != 0 or hands_free or not remote_out()):
		select_item(0)      # kırmızı düğme: kumanda cepten çıkar
	if rig:
		rig.press(clampf(v * 4.0, 0.0, 1.0))
	else:
		_thumb.rotation_degrees.x = -lerpf(0.0, 18.0, clampf(v * 4.0, 0.0, 1.0))
	if _kirmizi_mat == null:
		_kirmizi_mat = Props.mat(Color("ff3b30"), 1.5, false, "", false).duplicate()
	_kirmizi_mat.emission_energy_multiplier = 1.5 + v * 6.0
	_red_light.material_override = _kirmizi_mat
	if v > 0.0:
		hand.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.002 * v


# ---------------------------------------------------------------- tekme

## Birinci şahıs bacak: redingot pantolonu ve rugan ayakkabı. Tekme anında aşağıdan görüşe girer.
func _build_leg() -> void:
	leg = Node3D.new()
	leg.visible = false
	camera.add_child(leg)
	# Kalçadan dizine, dizden ayağa (kalça kameranın altında ve biraz sağında)
	preload("res://scripts/player/paca.gd").kur(leg)
	Props.cyl(leg, 0.052, 0.10, Vector3(0, -1.05, 0), Color("f1ede2"), Vector3.ZERO, 16)      # beyaz çorap
	# Ayak bilekten uzatılmış (burun bacak doğrultusuna 40° yatık): tekmenin tepesinde ayak dikilip kameraya yalnız
	# topuğunu gösteriyordu (rakibin karnını kapatan kara bir dikdörtgen); şimdi saya, bağcık ve yuvarlak burun görünür
	var ankle := Node3D.new()
	ankle.position = Vector3(0, -1.02, 0)
	ankle.rotation_degrees = Vector3(-40, 25, 0)      # burun biraz dışa: yandan sayanın kıvrımı görünür
	leg.add_child(ankle)
	Props.box(ankle, Vector3(0.13, 0.11, 0.26), Vector3(0, -0.08, -0.06), Color("1d2027"))
	Props.ball(ankle, 0.068, Vector3(0, -0.085, -0.2), Color("1d2027"), Vector3(0.95, 0.78, 1.1), 8)
	Props.box(ankle, Vector3(0.135, 0.03, 0.36), Vector3(0, -0.145, -0.1), Color("7a4f33"))
	# Rugan: üstte ince koyu bağcık (eskiden açık gri geniş şerit, tekmede ayakkabı telefona benziyordu) ve parlak burun
	for k in 3:
		Props.box(ankle, Vector3(0.05, 0.008, 0.012), Vector3(0, -0.024, -0.08 - k * 0.035), Color("3a3d45"))
	Props.ball(ankle, 0.03, Vector3(0.02, -0.04, -0.22), Color("4a4e58"), Vector3(1.2, 0.5, 1.4), 6)
	Props.box(ankle, Vector3(0.11, 0.07, 0.05), Vector3(0, -0.07, 0.05), Color("2a2d35"))
	EsyaModel.ayakkabi_teki(ankle)
	Props.strip_outlines(leg)
	for lm in leg.find_children("*", "GeometryInstance3D", true, false):
		(lm as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # tekmede bacağın gölgesini ShadowBody atar


## Tekme: bacak aşağıdan öne savrulur, oyuncu hedefe doğru atılır. power 0..1:
## güçlü tekmede savrulma daha geniş ve sert. Darbe anında on_hit çağrılır.
func kick(target: Vector3, power: float, on_hit: Callable) -> void:
	var start := global_position
	var to := target - start
	to.y = 0.0
	# Ayak (~1.1 m önde) hedefin yüzeyinde dursun, içine girmesin
	var lunge := start + to.normalized() * maxf(0.0, to.length() - 1.62 + power * 0.06)
	leg.visible = true
	leg.position = Vector3(0.12, -0.3, 0.15)
	leg.rotation_degrees = Vector3(5, 0, 0)
	var swing := lerpf(82.0, 105.0, power)
	var dur := lerpf(0.2, 0.12, power)
	var tw := create_tween()
	Audio.sfx("savur", -9.0, 0.95)      # tekmenin kumaş ve hava sesi
	tw.tween_property(leg, "rotation_degrees:x", -15.0, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(leg, "rotation_degrees:x", swing, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(leg, "position", Vector3(0.03, -0.2, -0.05), dur)
	tw.parallel().tween_property(self, "global_position", lunge, dur)
	tw.tween_callback(func():
		shake(0.3 + power)
		EsyaFizik.darbe(self, target, power)     # önündeki dekor eşyası (fıçı, sandık) itkiyi alır
		on_hit.call())
	tw.tween_interval(0.18)
	tw.tween_property(leg, "rotation_degrees:x", 5.0, 0.3).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(leg, "position", Vector3(0.12, -0.3, 0.15), 0.3)
	tw.parallel().tween_property(self, "global_position", start, 0.45).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	leg.visible = false


## Tolga'nın kendine dışarıdan bakışı: yanına bir ikiz koyar, kamera önünde yay çizer, sonra geri döner.
func outfit_view(seconds := 2.6) -> void:
	if _outfit_busy or not is_inside_tree() or acele():
		return
	_outfit_busy = true
	frozen = frozen      # donar; bölümün isteği _don_istek'te durur
	var me := _me_person()
	get_parent().add_child(me)
	me.global_position = global_position
	me.rotation.y = rotation.y + PI
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var sine := hud != null and hud.cinematic      # bölüm sinematikteyken bakıldıysa (12b, 16) sonunda öyle kalır
	if hud:
		hud.set_cinematic(true)
	var cam := Camera3D.new()
	get_parent().add_child(cam)
	cam.fov = 55.0
	cam.make_current()
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var center := global_position + Vector3(0, 1.15, 0)
	# Kamera duvarın dışına çıkmasın: en açık yönü seç, mesafeyi ona göre kısalt
	var best := -1.0
	var best_dir := fwd
	for k in 8:
		var d := fwd.rotated(Vector3.UP, k * PI / 4.0)
		var clear := 99.0
		for a in [-0.8, 0.0, 0.8]:
			clear = minf(clear, _clearance(center + Vector3(0, 0.3, 0), d.rotated(Vector3.UP, a), 2.8))
		if clear > best + 0.05:
			best = clear
			best_dir = d
		if k == 0 and clear >= 2.6:
			break
	fwd = best_dir
	var dist := clampf(best - 0.35, 0.9, 2.3)
	var tw := create_tween()
	tw.tween_method(func(a: float):
		var dir := fwd.rotated(Vector3.UP, a)
		cam.global_position = center + dir * dist + Vector3(0, 0.3, 0)
		cam.look_at(center + Vector3(0, 0.2, 0), Vector3.UP), -0.8, 0.8, seconds)
	# Bakarken kaçış başlarsa ya da bölüm sahneye geçerse bakış hemen biter
	while tw.is_running() and not _don_istek and not acele():
		await get_tree().process_frame
	tw.kill()
	if cam.current:
		camera.make_current()
	cam.queue_free()
	me.queue_free()
	if hud and not sine:
		hud.set_cinematic(false)
	_outfit_busy = false
	frozen = _don_istek


func _clearance(from: Vector3, dir: Vector3, max_d: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * max_d, 1)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return from.distance_to(hit["position"]) if hit else max_d


## Tolga şu an fesli mi (HUD'daki fes; HUD yoksa bayrak)
func wears_fez() -> bool:
	var hud: Hud = get_tree().get_first_node_in_group("hud") as Hud if is_inside_tree() else null
	return hud.tolga_wears_fez() if hud else bool(GameState.flags.get("fez", true))


## Kaftan üstünde mi (Hud.tolga_wears_kaftan; HUD yoksa bayrak)
func wears_kaftan() -> bool:
	var hud: Hud = get_tree().get_first_node_in_group("hud") as Hud if is_inside_tree() else null
	return hud.tolga_wears_kaftan() if hud else bool(GameState.flags.get("has_kaftan", false))


## Oynanan karakterin üçüncü şahıs modeli (ayna, fotoğraf modu): Nihat, Hikmet ya da Tolga (kıyafet ve fes duruma göre).
## fez: -1 o anki hâli (wears_fez), 0/1 fotoğraf modunda oyuncunun seçtiği.
func _me_person(fez := -1) -> Person:
	var me := _me_person_kur(fez)
	# G28: yeni modeller açıkken oyuncunun kendisi (ayna, fotoğraf kipi, ara sahne) o anki kıyafetinin Tripo modeliyle.
	# GDeri modeli "gderi_model" metasıyla doğrudan seçer (add_child'dan önce; scripts/npc'ye dokunmadan).
	if GDeri_.acik():
		var ad := _me_model(fez)
		if GDeri_.Esleme.var_mi(ad):
			me.set_meta("gderi_model", ad)
	return me


## Oyuncunun o anki kıyafetinin kadro modeli: Nihat, Hikmet; Tolga pijama, kaftan, fesli, fessiz.
func _me_model(fez := -1) -> String:
	if hand_style in ["nihat", "hikmet"]:
		return hand_style
	if pyjama:
		return "tolga_pijama"
	if wears_kaftan():
		return "tolga_kaftan"
	return "tolga" if (wears_fez() if fez < 0 else fez == 1) else "tolga_fessiz"


func _me_person_kur(fez := -1) -> Person:
	if hand_style == "nihat":
		return Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
			"hair": Color("3a2a1e"), "skin": Color("ecb892")})
	if hand_style == "hikmet":
		return Person.new({"face": {"wrinkles": true, "bags": true, "nose": "bulb", "brow_tilt": -6.0}, "coat": Color("7fa7d6"),
			"pants": Color("7fa7d6"), "glasses": true, "mustache": true, "hair": Color("e8e8e4"), "skin": Color("e0a57e")})
	if pyjama:
		# Kostümden önceki Tolga: çizgili pijama, dağınık saç, terlik, pijamanın üstüne gevşek kravat (fes yok)
		return Person.new({"face": "tolga", "coat": PJ_SLEEVE, "pants": PJ_SLEEVE, "skin": Color("e6ad88"), "hat": "none",
			"hair": Color("2a1e14"), "hair_style": "messy", "pyjama": true})
	var kaftan := wears_kaftan()
	var opts := {"face": "tolga", "coat": Color("7a3a2a") if kaftan else Color("23262d"), "pants": Color("23262d"), "skin": Color("e6ad88"),
		"hat": "fez" if (wears_fez() if fez < 0 else fez == 1) else "none", "hair": Color("2a1e14")}
	if kaftan:
		opts["robe"] = Color("8a3a2a")
	return Person.new(opts)


## Kimlik kartı: Nihat, Zaman Bürosu kartını kameraya doğru uzatır, bir süre tutar, geri çeker.
func show_badge(hold := 2.6) -> void:
	var card := Node3D.new()
	card.set_meta("transient", true)      # kendi kendine geri çekilip silinir (Hud._held_audit saymaz)
	card.set_meta("tur", "badge")
	camera.add_child(card)
	_prop_item = card
	_stow(true)
	card.tree_exiting.connect(_stow.bind(false), CONNECT_ONE_SHOT)
	card.position = Vector3(0.08, -0.5, -0.42)
	card.rotation_degrees = Vector3(-10, 10, 5)
	Props.box(card, Vector3(0.21, 0.14, 0.012), Vector3.ZERO, Color("4a3020"))
	Props.box(card, Vector3(0.19, 0.12, 0.004), Vector3(0, 0, 0.007), Color("f2ead8"))
	Props.box(card, Vector3(0.19, 0.024, 0.005), Vector3(0, 0.048, 0.008), Color("2a4a8a"))
	# Vesikalık: gri zemin, yüz, fötr
	Props.box(card, Vector3(0.05, 0.06, 0.003), Vector3(-0.062, -0.012, 0.0095), Color("9aa4b4"))
	Props.ball(card, 0.013, Vector3(-0.062, -0.018, 0.011), Color("ecb892"), Vector3(1, 1.1, 0.4), 8)
	Props.box(card, Vector3(0.036, 0.008, 0.003), Vector3(-0.062, -0.002, 0.012), Color("3a3a42"))
	Props.box(card, Vector3(0.022, 0.012, 0.003), Vector3(-0.062, 0.006, 0.012), Color("3a3a42"))
	Props.box(card, Vector3(0.012, 0.003, 0.002), Vector3(-0.062, -0.024, 0.013), Color("3a2a1e"))
	# Altın mühür
	Props.cyl(card, 0.014, 0.003, Vector3(0.078, -0.036, 0.009), Color("d8b040"), Vector3(90, 0, 0), 12)
	# Yazılar kimliğin içine sığdırılır (max_width; vesikalığın sağındaki alan ~0.12 m)
	for spec in [["ZAMAN BÜROSU", Vector3(0, 0.048, 0.0112), Color("f2ead8"), 0.12], ["N. ZAMANOĞLU", Vector3(0.025, 0.012, 0.0102), Color("2a2a30"), 0.11],
			["DENETÇİ · SİCİL 1453", Vector3(0.025, -0.008, 0.0102), Color("5a5a64"), 0.1]]:
		Props.label(card, spec[0], spec[1], 32, spec[2], Vector3.ZERO, spec[3])
	EsyaModel.k38_el(card, "buro_kimligi")
	Props.strip_outlines(card)
	Audio.sfx("paper_tear", -18.0, 1.6)
	var tw := create_tween()
	card.set_meta("kutu", _yerel_kutu(card))
	tw.tween_property(card, "position", Vector3(0.02, -0.04, -0.34), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(card, "rotation_degrees", Vector3(0, -4, 1), 0.35)
	tw.tween_interval(hold)
	tw.tween_property(card, "position", Vector3(0.08, -0.55, -0.42), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(card.queue_free)


## Eşyanın ağlarının (yazı ve ışık hariç) eşya kökü uzayındaki kutusu.
func _yerel_kutu(item: Node3D) -> AABB:
	var ters := item.global_transform.affine_inverse()
	var kb := AABB()
	var ilk := true
	for n in item.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.visible or mi.mesh == null:
			continue
		var b: AABB = (ters * mi.global_transform) * mi.get_aabb()
		kb = b if ilk else kb.merge(b)
		ilk = false
	return kb


## Elde bir eşya göster (kameraya uzatılır, bekler, geri çekilir): replikte geçen eşya gerçekten görünsün.
## kind: "badge" (Büro kimliği), "card" (kartvizit), "book" (tarih kitabı, 29 Mayıs sayfası),
## "letter" (mühürlü mektup), "cube" (Rubik küpü), "pole" (selfie çubuğu), "tea" (ince belli bardakta çay; yudumlanır),
## "ladle" (döküm kepçesi), "screwdriver" (tornavida), "plank" (kalas),
## ya da başka bir çanta eşyası (Items.IDS: kendi modeli).
func show_prop(kind: String, hold := 2.4) -> void:
	sheathe_blade(true)
	if kind == "badge":
		show_badge(hold)
		return
	if not is_inside_tree() or camera == null:
		return
	var item := Node3D.new()
	item.set_meta("tur", kind)
	item.set_meta("transient", true)      # kendi kendine geri çekilip silinir (Hud._held_audit saymaz)
	camera.add_child(item)
	_prop_item = item
	_stow(true)                           # gösterilen şey elde; eldeki eşya o sırada cebe iner
	item.tree_exiting.connect(_stow.bind(false), CONNECT_ONE_SHOT)
	item.position = Vector3(0.08, -0.5, -0.42)
	item.rotation_degrees = Vector3(-10, 10, 5)
	var target := Vector3(0.02, -0.05, -0.36)
	if SagTut.SAP.has(kind):
		item.set_meta("tutus_sap", SagTut.SAP[kind])
	# Çanta eşyası elde hep durduğu tutuşla uzatılır: el eşyanın yanında boş duruyor, bant bir karış büyüyordu
	var kavra := kind in SagTut.KAVRA and rig != null and rig.palm != null and not _tarayici_elde()
	if kavra:
		item.set_meta("tut_kip", "kavra")
	match "" if kavra else kind:
		"card":
			Props.box(item, Vector3(0.09, 0.055, 0.003), Vector3.ZERO, Color("f7f3ea"))
			Props.box(item, Vector3(0.09, 0.008, 0.0035), Vector3(0, 0.021, 0.0005), Color("2a4a8a"))
			# Yazılar kartın içine sığdırılır (max_width): yazı tipi çözünürlüğü iki katına çıkınca taşıyordu
			for spec in [["N. ZAMANOĞLU", Vector3(0, 0.004, 0.002), Color("2a2a30"), 0.072],
					["Denetçi · Zaman Bürosu", Vector3(0, -0.01, 0.002), Color("5a5a64"), 0.066],
					["Tel: —", Vector3(0, -0.021, 0.002), Color("8a8a94"), 0.022]]:
				Props.label(item, spec[0], spec[1], 32, spec[2], Vector3.ZERO, spec[3])
			EsyaModel.k38_el(item, "kart_buro")
			target = Vector3(0.0, -0.035, -0.22)
		"tolga_card":
			# Tolga'nın kendi kartviziti ("Tolga, sigorta"): Nihat'ın Büro kartı değil; elde, kol boyunda
			Props.box(item, Vector3(0.09, 0.055, 0.003), Vector3.ZERO, Color("fbf8f0"))
			Props.box(item, Vector3(0.006, 0.055, 0.0035), Vector3(-0.042, 0, 0.0005), Color("b3262d"))
			for spec in [["TOLGA", Vector3(0.003, 0.012, 0.002), Color("2a2a30"), 0.07],
					["Sigorta · Hayat, Kasko, Konut", Vector3(0.003, -0.004, 0.002), Color("5a5a64"), 0.07],
					["Tel: 0532 ···", Vector3(0.003, -0.018, 0.002), Color("8a8a94"), 0.03]]:
				Props.label(item, spec[0], spec[1], 32, spec[2], Vector3.ZERO, spec[3])
			EsyaModel.k38_el(item, "kart_sigorta")
			target = Vector3(0.06, -0.09, -0.42)
		"book":
			if EsyaModel.acik() and EsyaModel.var_mi("esya_acik_tarih_kitabi"):
				# 0.99.140: açık tarih kitabı modeli (solda başlık ve fetih gravürü, sağda sütunlar; mavi cilt = çantadaki
				# kapalı kitap). Modelde sayfa sağı -Z, sayfa üstü -X, sayfalar +Y'ye bakar (tepeden çekilip okunarak
				# bulundu). Tarih sağ sayfanın üst boşluğunda, kırmızı başlık satırı olarak sayfanın yüzeyinde.
				var bk := EsyaModel.kur("esya_acik_tarih_kitabi", AABB(Vector3(-0.105, -0.075, -0.02), Vector3(0.21, 0.15, 0.04)),
					{"e": [Vector3(0, 0, -1), Vector3(-1, 0, 0)], "k": Vector3(1, 1, 0), "y": "merkez"})
				item.add_child(bk)
				var lx := 0.054
				var ly := 0.0625
				var lz := EsyaModel.on_yuz(bk, lx, ly, 0.008)
				if lz == INF:
					lz = 0.02
				var tarih := tr("UI_BOOK_COVER_DATE").replace("\\n", " ").replace("\n", " ")      # çeviri gerçek satır sonu da verir
				Props.label(item, tarih, Vector3(lx, ly, lz + 0.0015), 32, Color("8a2b22"), Vector3.ZERO, 0.06)
			else:
				for sx in [-1, 1]:
					Props.box(item, Vector3(0.1, 0.14, 0.006), Vector3(sx * 0.051, 0, 0), Color("f2ead8"), Vector3(0, -sx * 8, 0))
					for k in 6:
						Props.box(item, Vector3(0.075, 0.003, 0.001), Vector3(sx * 0.051, 0.03 - k * 0.012, 0.0045), Color("8a8a8a"))
				Props.box(item, Vector3(0.21, 0.15, 0.004), Vector3(0, 0, -0.004), Color("8a2b22"))
				Props.label(item, tr("UI_BOOK_COVER_DATE").replace("\\n", "\n"), Vector3(0.051, 0.05, 0.0062), 32, Color("8a2b22"), Vector3(0, -8, 0), 0.07)
			target = Vector3(0.0, -0.04, -0.3)
		"letter":
			Props.box(item, Vector3(0.14, 0.09, 0.004), Vector3.ZERO, Color("efe2c4"))
			Props.cyl(item, 0.014, 0.004, Vector3(0, -0.01, 0.003), Color("a8182a"), Vector3(90, 0, 0), 12)
			target = Vector3(0.07, -0.09, -0.34)      # sağ altta: konuşanı örtmesin (ekranın ortasını kaplıyordu)
		"cube":
			var cols := [Color("c8323a"), Color("2f5fa8"), Color("3a8a4a"), Color("f2d040"), Color("f4f1ea"), Color("e8803a")]
			Props.box(item, Vector3(0.06, 0.06, 0.06), Vector3.ZERO, Color("1a1a1a"))
			for i in 9:
				Props.box(item, Vector3(0.017, 0.017, 0.002), Vector3(-0.02 + (i % 3) * 0.02, -0.02 + (i / 3) * 0.02, 0.031), cols[(i * 5) % 6])
			var kp := EsyaModel.kup() if EsyaModel.K38 else null
			if kp != null:
				# G38: çantadaki küple aynı model (6 cm), hafif dönük: üç yüzü görünür
				for c in item.get_children():
					item.remove_child(c)
					c.queue_free()
				kp.scale = Vector3.ONE * 0.32
				var kb := Node3D.new()
				kb.rotation_degrees = Vector3(18, -28, 0)
				kp.position = Vector3(0, -0.0397, 0)
				kb.add_child(kp)
				item.add_child(kb)
			target = Vector3(0.0, -0.04, -0.25)
		"pole":
			Props.cyl(item, 0.008, 1.1, Vector3.ZERO, Color("8a8f99"), Vector3(0, 0, 90), 6)
			if EsyaModel.K38 and EsyaModel.esya_var("selfie"):
				# G38: denge sırığı Tolga'nın selfie çubuğu: çantadaki modelin kendisi, iki elde yatay
				for c in item.get_children():
					item.remove_child(c)
					c.queue_free()
				var sc := Items.build("selfie")
				sc.position = Vector3(0.06, -0.02, 0)
				item.add_child(sc)
				item.set_meta("tutus", Vector3(-0.25, 0.05, 0.035))
			target = Vector3(0.0, -0.18, -0.45)
		"selfie_up":
			# 0.99.139: selfie çekerken çubuk sağ alttan yukarı-öne uzanır, ucundaki bantlı kamera oyuncuya bakar (çanta
			# eşyasının kendi modeli). 17e "pole" (denge sırığı: 1,1 m yatay gri silindir) gösteriyordu: ekranı boydan boya kesen
			# beyaz çubuk
			var sm := Items.build("selfie")
			item.add_child(sm)
			var d := Vector3(0.05, 0.86, -0.51).normalized()      # kamera ucu sağ üstte, gösterilen kâğıdın üstünde
			var lens := Vector3(0, 0, 1)
			lens = (lens - d * lens.dot(d)).normalized()
			sm.transform = Transform3D(Basis(d, (-lens).cross(d).normalized(), -lens), d * 0.42)
			target = Vector3(0.2, -0.3, -0.32)
			item.set_meta("tutus_sap", [d * 0.1, d])
		"sehzade_notebook", "sehzade_notebook_tolga":
			# Şehzadenin defteri (Topkapı'daki "çocukluk defteri"nden): meşin cilt, iki sayfa (NotebookArt: solda tuğra
			# denemeleri, sağda surlu Kostantiniyye; Tolga'lı sürümde köşede fesli, ıslak adam)
			var pg := NotebookArt.pages(kind == "sehzade_notebook_tolga")
			Props.box(item, Vector3(0.262, 0.178, 0.006), Vector3(0, 0, -0.005), Color("5a2e1c"))
			Props.box(item, Vector3(0.25, 0.168, 0.002), Vector3(0, 0, -0.0015), Color("b08a3a"))
			Props.box(item, Vector3(0.012, 0.17, 0.004), Vector3(0, 0, -0.001), Color("3e2014"))
			EsyaModel.k38_el(item, "acik_defter", Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.0035)))
			for sx in [-1, 1]:
				var q := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(0.12, 0.16)
				q.mesh = qm
				var mat := StandardMaterial3D.new()
				mat.albedo_texture = pg[0 if sx < 0 else 1]
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				q.material_override = mat
				# 0.99.140: sayfa 6° dönükken iç kenarı altın astarın (z -0,0015) arkasına giriyordu: çizimleri altın şerit
				# kesiyordu (17e defter karesi). Sayfa önde, iç kenarı da astarın önünde
				q.position = Vector3(sx * 0.0605, 0, 0.009)
				q.rotation_degrees = Vector3(0, -sx * 6, 0)
				item.add_child(q)
			Props.label(item, "Kostantiniyye", Vector3(0.066, -0.066, 0.0125), 14, Color("2a2018"), Vector3(0, -6, 0), 0.085)
			target = Vector3(0.0, -0.04, -0.27)
		"newspaper":
			# Katlanmış gazete (1977 kioskundan): gri kâğıt, manşet şeridi
			Props.box(item, Vector3(0.2, 0.26, 0.004), Vector3.ZERO, Color("e8e4d8"))
			Props.box(item, Vector3(0.18, 0.03, 0.005), Vector3(0, 0.1, 0.0005), Color("2a2a30"))
			for k in 7:
				Props.box(item, Vector3(0.16, 0.004, 0.005), Vector3(0, 0.06 - k * 0.022, 0.0005), Color("8a8a90"))
			EsyaModel.k38(item, "esya_gazete", EsyaModel.GAZETE)
			target = Vector3(0.06, -0.08, -0.32)
		"policy":
			# Kale Kasko poliçesi: başlık, poliçe numarası, teminatlar, imza yeri ve meşhur madde 9
			Props.box(item, Vector3(0.15, 0.2, 0.003), Vector3.ZERO, Color("f7f3ea"))
			Props.box(item, Vector3(0.15, 0.025, 0.0035), Vector3(0, 0.085, 0.0005), Color("2a4a8a"))
			for spec in [["KALE KASKO", Vector3(0, 0.085, 0.003), Color("f7f3ea"), 0.12],
					["Poliçe No: 1444/001", Vector3(0, 0.055, 0.002), Color("2a2a30"), 0.12],
					["Teminat: yangın · deprem · Osmanlı", Vector3(0, 0.03, 0.002), Color("2a2a30"), 0.13],
					["Madde 9: kazık hasarı hariç", Vector3(0, -0.06, 0.002), Color("a8182a"), 0.12],
					["Sigortalı: ................", Vector3(0, -0.08, 0.002), Color("5a5a64"), 0.12]]:
				Props.label(item, spec[0], spec[1], 32, spec[2], Vector3.ZERO, spec[3])
			EsyaModel.k38_el(item, "police", Transform3D(Basis.from_scale(Vector3.ONE * 0.75), Vector3(0, 0, -0.001)))
			target = Vector3(0.02, -0.05, -0.3)
		"towel":
			# Peştemal: çizgili, katlanmış
			for k in 6:
				Props.box(item, Vector3(0.22, 0.02, 0.012), Vector3(0, -0.05 + k * 0.02, 0), [Color("c8323a"), Color("f2ead8")][k % 2])
			target = Vector3(0.0, -0.08, -0.32)
		"ring":
			# Mühür yüzüğü (6a pazarı): parmak arasında küçük altın halka (boncuklarla), üstünde kırmızı taş
			for k in 12:
				var a := TAU * k / 12.0
				Props.ball(item, 0.0032, Vector3(cos(a) * 0.011, sin(a) * 0.011, 0), Color("ffd24a"), Vector3.ONE, 5)
			Props.ball(item, 0.0045, Vector3(0, 0.0145, 0), Color("c8262f"), Vector3.ONE, 5)
			target = Vector3(0.03, -0.06, -0.3)
		"form":
			# Büro formu Z-1453: gri başlıklı, satırlı kâğıt
			Props.box(item, Vector3(0.13, 0.18, 0.003), Vector3.ZERO, Color("f4f1ea"))
			Props.box(item, Vector3(0.13, 0.022, 0.0035), Vector3(0, 0.075, 0.0005), Color("5a6470"))
			Props.label(item, "FORM Z-1453", Vector3(0, 0.075, 0.003), 32, Color("f4f1ea"), Vector3.ZERO, 0.1)
			for k in 6:
				Props.box(item, Vector3(0.1, 0.003, 0.004), Vector3(-0.005, 0.04 - k * 0.018, 0.0005), Color("8a8f98"))
			EsyaModel.k38_el(item, "form_z", Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3.ZERO))
			target = Vector3(0.07, -0.09, -0.34)      # sağ altta: ortada karşıdakini (Nihat, Tolga) örtüyordu
		"knife":
			# Bıçak (kanca iplerini kesmek, 29): ahşap sap, çelik namlu; ucu ileri
			Props.cyl(item, 0.013, 0.1, Vector3(0, -0.04, 0), Color("5a3a22"), Vector3.ZERO, 6)
			Props.box(item, Vector3(0.022, 0.15, 0.004), Vector3(0, 0.08, 0), Color("c8ccd4"))
			item.rotation_degrees = Vector3(-60, 10, -10)
			target = Vector3(0.06, -0.12, -0.34)
		"powder":
			# Barut torbası (10B namluya): ağzı bağlı kaba bez kese, kenarından siyah barut taşar
			Props.ball(item, 0.07, Vector3.ZERO, Color("b8a078"), Vector3(1.0, 1.25, 0.9), 8)
			Props.cyl(item, 0.022, 0.03, Vector3(0, 0.09, 0), Color("6a4a2c"), Vector3.ZERO, 6)
			Props.ball(item, 0.02, Vector3(0.02, 0.1, 0.01), Color("2a2a2a"), Vector3.ONE, 5)
			target = Vector3(0.04, -0.1, -0.34)
		"torch":
			# Meşale (fitili yakmak): sap, yağlı bez, alev ve ışık
			Props.cyl(item, 0.016, 0.42, Vector3(0, -0.1, 0), Color("6a4a2c"), Vector3.ZERO, 6)
			Props.cyl(item, 0.03, 0.08, Vector3(0, 0.13, 0), Color("3a2a1c"), Vector3.ZERO, 6)
			var fl := OmniLight3D.new()
			fl.light_color = Color("ff9a40")
			fl.omni_range = 4.0
			fl.light_energy = 1.6
			fl.position = Vector3(0, 0.25, 0)
			item.add_child(fl)
			target = Vector3(0.07, -0.12, -0.4)
		"handset":
			# Sabit hattın ahizesi (8, 5): sol yumruk ortasından tutar, sol kulağa götürür (sağ kenarda elsiz, havada duruyordu)
			Props.box(item, Vector3(0.045, 0.2, 0.035), Vector3.ZERO, Color("a82a30"))
			Props.box(item, Vector3(0.055, 0.05, 0.055), Vector3(0, 0.085, -0.02), Color("a82a30"))
			Props.box(item, Vector3(0.055, 0.05, 0.055), Vector3(0, -0.085, -0.02), Color("a82a30"))
			target = Vector3(-0.23, -0.04, -0.27)
			item.set_meta("tutus_sap", [Vector3(0, 0, -0.024), Vector3.UP])      # C biçimli ahizenin sapı ortasının gerisinde: yumruk boşluğu kavrıyordu
			item.set_meta("tutus_r", 0.021)      # sap 45 x 35 mm
		"hammer":
			# Tokmak (kazık çakmak, 28O): sap ve ahşap baş
			Props.cyl(item, 0.014, 0.32, Vector3(0, -0.06, 0), Color("6a4a2c"), Vector3.ZERO, 6)
			Props.cyl(item, 0.04, 0.13, Vector3(0, 0.1, 0), Color("8a6a44"), Vector3(0, 0, 90), 8)
			target = Vector3(0.07, -0.12, -0.36)
		"ladle":
			# Döküm kepçesi (10B): uzun demir sap ileri uzanır, ucunda küçük çanak ve içinde parlayan bronz
			Props.cyl(item, 0.011, 0.5, Vector3(0, -0.05, 0), Color("4a4a52"), Vector3(-70, 0, 0), 6)
			Props.cyl(item, 0.05, 0.05, Vector3(0, 0.04, -0.24), Color("3a3a40"), Vector3.ZERO, 10, 0.035)
			Props.cyl(item, 0.042, 0.008, Vector3(0, 0.066, -0.24), Color("ffb040"), Vector3.ZERO, 10)
			EsyaModel.k38(item, "esya_dokum_kepcesi", {"e": [Vector3(-0.994, 0.093, 0.050), Vector3(0.106, 0.887, 0.450)], "k": Vector3(0, 0, 1), "y": "merkez"})      # çanak ileride, sap oyuncuya doğru
			target = Vector3(0.1, -0.13, -0.3)
		"screwdriver":
			# Tornavida (5 söküm): sarı sap, çelik gövde, yassı uç; kendi ekseninde öne yatık tutulur
			var sg := Node3D.new()
			item.add_child(sg)
			sg.rotation_degrees = Vector3(-65, 0, 0)
			Props.cyl(sg, 0.016, 0.09, Vector3(0, -0.08, 0), Color("e0a82a"), Vector3.ZERO, 8)
			Props.cyl(sg, 0.006, 0.12, Vector3(0, 0.025, 0), Color("c8ccd4"), Vector3.ZERO, 6)
			Props.box(sg, Vector3(0.012, 0.012, 0.003), Vector3(0, 0.09, 0), Color("a8acb4"))
			target = Vector3(0.07, -0.08, -0.32)
		"plank":
			# Kalas (10H gedik): kaba biçilmiş ahşap, bir ucu koyu; uzun ucu ileri
			var pg := Node3D.new()
			item.add_child(pg)
			pg.rotation_degrees = Vector3(-8, 25, 6)
			Props.box(pg, Vector3(0.09, 0.025, 0.5), Vector3.ZERO, Color("8a6440"))
			Props.box(pg, Vector3(0.09, 0.027, 0.04), Vector3(0, 0, -0.23), Color("6a4a2c"))
			target = Vector3(0.12, -0.12, -0.34)
		"slipper":
			# Yedek terlik (Hikmet'in): kahverengi taban, üstte kayış
			Props.box(item, Vector3(0.1, 0.02, 0.24), Vector3.ZERO, Color("6a4a30"), Vector3(70, 0, 0))
			Props.box(item, Vector3(0.105, 0.035, 0.06), Vector3(0, 0.04, 0.02), Color("8a2b22"), Vector3(70, 0, 0))
			target = Vector3(-0.04, -0.1, -0.38)
		"apron":
			# Aşçı önlüğü (6a mutfak yolu): katlanmış beyaz bez, bağcığı sarkar
			Props.box(item, Vector3(0.16, 0.035, 0.12), Vector3.ZERO, Color("f3efe4"), Vector3(70, 0, 0))
			Props.box(item, Vector3(0.008, 0.1, 0.004), Vector3(0.06, -0.07, 0.02), Color("e0d8c8"))
			# Üstü oyuncuya dönük (katlı yüz, bağcık ortada)
			EsyaModel.k38_el(item, "onluk_katli", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(62)).scaled(Vector3.ONE * 0.62), Vector3(0, 0, -0.02)))
			target = Vector3(0.02, -0.11, -0.4)
		"kaftan":
			# Katlanmış kaftan: kırmızı kumaş, altın şeritler (tüccarın ya da Kadri'nin takası)
			Props.box(item, Vector3(0.19, 0.045, 0.14), Vector3.ZERO, Color("8a2b22"), Vector3(70, 0, 0))
			for k in [-1, 1]:
				Props.box(item, Vector3(0.195, 0.047, 0.012), Vector3(0, k * 0.05, 0.013), Color("d8a840"), Vector3(70, 0, 0))
			EsyaModel.k38(item, "esya_katli_kaftan", {"e": [Vector3(1, 0, 0), Vector3(0, 0.47, -0.88)], "k": Vector3(1, 0, 0), "y": "merkez"})
			target = Vector3(0.02, -0.11, -0.42)
		"fez":
			# Yedek fes (Bölüm 2'de Haliç'te bulundu): kırmızı keçe, siyah püskül
			Props.cyl(item, 0.075, 0.12, Vector3.ZERO, Color("b3262d"), Vector3(-20, 0, 0), 12, 0.06)
			Props.cyl(item, 0.004, 0.08, Vector3(0.03, 0.05, 0.02), Color("1a1a1a"), Vector3(0, 0, 30), 4)
			target = Vector3(0.03, -0.08, -0.32)
		"tea":
			var g := Node3D.new()
			item.add_child(g)
			Props.cyl(g, 0.045, 0.006, Vector3(0, -0.045, 0), Color("e8e0d0"), Vector3.ZERO, 14)
			Props.cyl(g, 0.02, 0.07, Vector3(0, -0.007, 0), Color("9a2a14"), Vector3.ZERO, 10, 0.016)
			var glass := Props.cyl(g, 0.023, 0.085, Vector3(0, 0.0, 0), Color(1, 1, 1, 0.25), Vector3.ZERO, 12, 0.018)
			glass.material_override = Props.mat(Color(0.9, 0.95, 1.0, 0.25), 0.0, true, "", false)
			item.rotation_degrees = Vector3(0, 0, 0)
			target = Vector3(0.05, -0.1, -0.3)
		"towel_pole":
			# Sırığa bağlı havlu (Ara Bölüm "Beyaz Havlu", scripts/chapter8y_towel.gd): Niko'nun elinden gelir, sırık sağ
			# alttan yukarı ve öne yatık, havlu sağ üstte dalgalanır (bölümün iki elle tuttuğu duruşun aynısı)
			var tp: Node3D = load("res://scripts/chapter8y_towel.gd").pole_model(0.05)
			item.add_child(tp)
			tp.rotation_degrees = Vector3(-38, 4, -11)
			target = Vector3(0.06, -0.3, -0.52)
		_:
			# Çantadaki bir eşya (geri verilen çakmak gibi): kendi modeli, ele sığacak boyda. Cepteki kâğıtlar (izin,
			# tezkire) okunacak kadar büyük ve yakın tutulur
			if kind in Items.IDS or kind in Items.POCKET_IDS:
				var paper := kind in ["guest_pass", "tezkire"]
				var m := Items.build(kind)
				item.add_child(m)
				var tall := kind in ["thermos", "cologne", "selfie"]      # selfie çubuğu kadrajı boydan kesiyordu
				m.scale = Vector3.ONE * (0.5 if paper else (0.3 if tall else 0.45))
				m.position = Vector3(0, -0.05 if paper else -0.04, 0)
				target = Vector3(0.07, -0.07, -0.3) if paper else Vector3(0.0, -0.06, -0.3)      # kâğıt sağ altta: konuşan görünür kalır
				if tall:
					# Uzun şişe ve termos sağ altta, daha küçük: ekranın ortasını boydan boya kapatıyordu (Bölüm 9 kapı)
					target = Vector3(0.06, -0.11, -0.32)
				if kavra:
					m.scale = Vector3.ONE * float(rig.tutus(kind)["s"])
					m.position = Vector3.ZERO
					item.set_meta("model", m)
					if kind == "cube":
						EsyaModel.kup_boya(m, -1, EsyaModel.KUP_UST)
	var don := Vector3(0, -4, 1) if kind != "tea" else Vector3.ZERO      # son duruş (derece)
	if kavra:
		var son := Transform3D(Basis.from_euler(_hand_rot_base * (PI / 180.0)), _hand_base + Vector3(-0.07, 0.03, -0.03)) * SagTut.zincir(rig, kind)
		target = son.origin
		don = son.basis.orthonormalized().get_euler() * (180.0 / PI)
		item.rotation_degrees = don
	EsyaModel.goster(item, kind)          # G28: yeni modeller açıkken modeli olan türler Tripo modeliyle
	if kind == "torch":      # alev modelden sonra (goster gölgelendiricili ağı ilkel sayıp kaldırır); halesiz: eli örtmesin
		Flame.tongue(item, Vector3(0, 0.12, 0), 0.12, 0.23, 2.0)
		Flame.tongue(item, Vector3(0.008, 0.12, 0.004), 0.08, 0.14, 2.0)
	Props.strip_outlines(item)
	item.set_meta("kutu", _yerel_kutu(item))      # 0.99.140: sol el eşyanın kendi sol alt köşesinden tutar
	Audio.sfx("paper_tear" if kind != "tea" else "land_pot", -18.0, 1.6)
	var tw := create_tween()
	tw.tween_property(item, "position", target, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(item, "rotation_degrees", don, 0.35)
	if kind == "tea":
		# Bir yudum: bardak ağıza doğru kalkar
		tw.tween_interval(hold * 0.4)
		tw.tween_property(item, "position", Vector3(0.0, -0.03, -0.16), 0.5).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(item, "rotation_degrees", Vector3(35, 0, 0), 0.5)
		tw.tween_callback(Audio.sfx.bind("tea_sip", -12.0, 1.0))
		tw.tween_interval(0.5)
		tw.tween_property(item, "position", target, 0.4)
		tw.parallel().tween_property(item, "rotation_degrees", Vector3.ZERO, 0.4)
		tw.tween_interval(hold * 0.3)
	else:
		tw.tween_interval(hold)
	tw.tween_property(item, "position", Vector3(0.08, -0.55, -0.42), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(item.queue_free)


# ---------------------------------------------------------------- Büro'nun tespit makinesi

## Tespit makinesi elde: kumandayı tutan el iner, makine sağ alttan gelir (camera_hold). Hedef kadraja girince göze
## kalkar (camera_raise): gövde ekranın altına iner, görüş biraz yakınlaşır, vizörü TespitCam çizer. Deklanşörde flaş
## sahneyi bir an gerçekten aydınlatır ve makine geri teper (camera_flash); sonra alttaki yuvadan baskı çıkar.
## El başka işe geçince (eşya seçimi, eli boşaltma, dövüş, merdiven, yere düşme) makine cebe iner (_cam_stow); hedef
## yeniden kadraja girince eldekini indirip geri kalkar.
var _cam: Node3D
var _cam_up := false
var _cam_pocket := false
var _cam_tw: Tween
var _cam_fov_tw: Tween
var _cam_hand_was := false
var _cam_keep_ms := 0                       # baskı çıkarken kürekte bile cebe inmesin
const CAM_AVUC := Vector3(0.0, -0.03, -0.088)      # makinenin tabanının sol elin yerelinde değdiği yer (avucun içi)
const CAM_LOW := Vector3(0.36, -0.24, -0.46)
const CAM_UP := Vector3(0.0, -0.205, -0.3)
## Deklanşörden sonra makine çevrilir: ön yüzü (yuva) Tolga'ya bakar, baskı ona doğru çıkar
const CAM_LOOK := Vector3(0.09, -0.095, -0.38)
const CAM_LOOK_ROT := Vector3(20, 168, 0)


## Makinenin tabanının ortası (kendi yerelinde), görünen ağların kutusundan; bir kez ölçülür
func _cam_taban() -> Vector3:
	if not _cam.has_meta("taban"):
		var ab := AABB()
		var inv := _cam.global_transform.affine_inverse()
		for m: MeshInstance3D in _cam.find_children("*", "MeshInstance3D", true, false):
			if m.mesh and m.visible:
				var k := inv * m.global_transform * m.get_aabb()
				ab = k if ab.size == Vector3.ZERO else ab.merge(k)
		_cam.set_meta("taban", Vector3(ab.get_center().x, ab.position.y, ab.get_center().z))
	return _cam.get_meta("taban")


## model: elden ele geçen makine (Nihat'ın elinden): dünyadaki yerinden ele uçar.
func camera_hold(on: bool, model: Node3D = null) -> void:
	if not is_inside_tree() or camera == null:
		return
	if on:
		sheathe_blade(true)
	if on:
		if _cam != null and _cam_pocket:
			_cam_stow(false)
			return
		if _cam == null:
			_cam_pocket = false
			_cam = model if model != null else Items.bureau_camera()
			if _cam.get_parent():
				Handover.audit_distance(self, _cam.global_position, camera.global_position)    # uzaktan uçan makine
				_cam.reparent(camera, true)
				create_tween().tween_property(_cam, "scale", Vector3.ONE, 0.5)
			else:
				camera.add_child(_cam)
				_cam.position = CAM_LOW + Vector3(0.05, -0.4, 0.05)
				_cam.rotation_degrees = Vector3(-25, -20, 8)
			Props.strip_outlines(_cam)
			if model == null and (combat or ladder != null or is_down or pinned):
				# Eller meşgul (kürek, dövüş, merdiven): makine cepte başlar, hedef kadraja girince çıkar
				_cam_pocket = true
				_cam_hand_was = false
				_cam.visible = false
				_cam.position = CAM_LOW + Vector3(0.05, -0.45, 0.05)
				return
			_cam_hand_was = _hand_shown
			if _hand_shown:
				show_remote(false)
		_cam_up = false
		_cam_tween(CAM_LOW, Vector3(6, -18, 4), 0.5)
		return
	if _cam == null:
		return
	var c := _cam
	var pocketed := _cam_pocket
	_cam = null
	_cam_up = false
	_cam_pocket = false
	_cam_keep_ms = 0
	_fov_to(1.0, 0.25)
	if _cam_tw and _cam_tw.is_valid():
		_cam_tw.kill()
	if pocketed:
		c.queue_free()
		return
	var tw := create_tween()
	tw.tween_property(c, "position", CAM_LOW + Vector3(0.05, -0.45, 0.05), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(c.queue_free)
	if _cam_hand_was and not combat:
		show_remote(true)


## Makine cebe (on) ya da cepten ele (off). Cebe inerken el olduğu gibi kalır: eşyayı ya da boş eli oyuncu seçti.
## Cepten çıkarken eldeki kumanda/eşya iner, makine bırakılınca geri gelir.
func _cam_stow(on: bool) -> void:
	if _cam == null or on == _cam_pocket:
		return
	_cam_pocket = on
	_cam_up = false
	_fov_to(1.0, 0.2)
	if _cam_tw and _cam_tw.is_valid():
		_cam_tw.kill()
	if on:
		_cam_tw = create_tween()
		_cam_tw.tween_property(_cam, "position", CAM_LOW + Vector3(0.05, -0.45, 0.05), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_cam_tw.tween_callback(func(): if _cam and _cam_pocket: _cam.visible = false)
		return
	_cam_hand_was = _cam_hand_was or _hand_shown
	if _hand_shown:
		show_remote(false)
	_cam.visible = true
	Audio.sfx("cloth", -18.0, 1.3)
	_cam_tween(CAM_LOW, Vector3(6, -18, 4), 0.4)


## El başka bir işe geçti: makine cebe, el oyuncunun seçtiği gibi kalır (makine bırakılınca kumanda geri çağrılmaz).
func _cam_yield_hand() -> void:
	if _cam != null and not _cam_pocket:
		_cam_hand_was = false
		_cam_stow(true)


## zoom: göze kalkınca görüş açısı çarpanı (uzak hedefte makine daha çok yakınlaştırır; TespitCam uzaklığa göre verir).
func camera_raise(up: bool, zoom := 0.86) -> void:
	if _cam == null or up == _cam_up:
		return
	if _cam_pocket:
		if not up or combat or ladder != null or is_down:
			return
		_cam_stow(false)
	_cam_up = up
	if up:
		_cam_tween(CAM_UP, Vector3.ZERO, 0.22)
		Audio.sfx("cloth", -20.0, 1.5)
	else:
		_cam_tween(CAM_LOW, Vector3(6, -18, 4), 0.3)
	_fov_to(zoom if up else 1.0, 0.25)


## Fotoğraf çekilirken makine görünmez (kareye kendi gövdesi girmesin).
func camera_visible(v: bool) -> void:
	if _cam:
		_cam.visible = v


## Deklanşör: makine geri teper, flaş sahneyi bir an aydınlatır (fotoğrafa da girer).
func camera_flash() -> void:
	if not is_inside_tree():
		return
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.97, 0.92)
	light.light_energy = 6.0
	light.omni_range = 14.0
	light.omni_attenuation = 1.2
	camera.add_child(light)
	light.position = Vector3(0.0, -0.08, -0.4)
	var tw := create_tween()
	tw.tween_interval(0.16)
	tw.tween_property(light, "light_energy", 0.0, 0.3)
	tw.tween_callback(light.queue_free)
	if _cam:
		if _cam_tw and _cam_tw.is_valid():
			_cam_tw.kill()
		var k := create_tween()
		k.tween_property(_cam, "rotation_degrees:x", 8.0, 0.05)
		k.tween_property(_cam, "rotation_degrees:x", 0.0, 0.2).set_trans(Tween.TRANS_SINE)


## Baskı: makine gözden iner ve çevrilir (yuva Tolga'ya döner), ön alttaki yuvadan beyaz kare motor sesiyle kayarak
## çıkar. img verilirse baskının üstünde o kare karanlıktan belirir (anlık film gibi).
func camera_eject(img: Image = null) -> void:
	if _cam == null:
		return
	_cam_up = false
	_fov_to(1.0, 0.25)
	_cam_tween(CAM_LOOK, CAM_LOOK_ROT, 0.35)
	_cam_keep_ms = Time.get_ticks_msec() + 2400
	var p := Items.camera_print()
	_cam.add_child(p)
	p.position = Vector3(0, -0.047, -0.03)
	p.rotation_degrees = Vector3(-12, 0, 0)
	p.visible = false
	Props.strip_outlines(p)
	if img != null and not img.is_empty():
		var side := mini(img.get_width(), img.get_height())
		var sq := img.get_region(Rect2i((img.get_width() - side) / 2, (img.get_height() - side) / 2, side, side))
		sq.resize(192, 192, Image.INTERPOLATE_BILINEAR)
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(sq)
		m.albedo_color = Color(0.1, 0.09, 0.08)
		var pic := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(0.076, 0.076)
		pic.mesh = plane
		pic.material_override = m
		pic.position = Vector3(0, 0.0015, -0.008)
		pic.rotation_degrees.y = 180.0          # makine Tolga'ya dönük: karenin üstü makine tarafında
		p.add_child(pic)
		create_tween().tween_property(m, "albedo_color", Color.WHITE, 1.1).set_delay(0.55).set_trans(Tween.TRANS_SINE)
	var tw := create_tween()
	tw.tween_interval(0.3)                      # önce makine dönsün
	tw.tween_callback(func():
		p.visible = true
		Audio.sfx("camera_eject", -6.0))
	tw.tween_property(p, "position", Vector3(0, -0.06, -0.1), 0.62).set_trans(Tween.TRANS_LINEAR)
	tw.tween_property(p, "rotation_degrees:x", -35.0, 0.18)


func _cam_tween(pos: Vector3, rot: Vector3, t: float) -> void:
	if _cam == null:
		return
	if _cam_tw and _cam_tw.is_valid():
		_cam_tw.kill()
	_cam_tw = create_tween().set_parallel(true)
	_cam_tw.tween_property(_cam, "position", pos, t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cam_tw.tween_property(_cam, "rotation_degrees", rot, t).set_trans(Tween.TRANS_SINE)


func _fov_to(mult: float, t: float) -> void:
	if _cam_fov_tw and _cam_fov_tw.is_valid():
		_cam_fov_tw.kill()
	_cam_fov_tw = create_tween()
	_cam_fov_tw.tween_property(camera, "fov", float(GameState.settings.get("fov", 72.0)) * mult, t).set_trans(Tween.TRANS_SINE)


## Selfie: Tolga arkasını döner, kamera kol mesafesinde; bakılan kişi Tolga'nın omzunun üstünden görünür.
func selfie_shot(hud: Hud, who: String) -> void:
	if _outfit_busy or not is_inside_tree() or GameState.autotest or acele():
		return
	_outfit_busy = true
	frozen = frozen
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP).normalized()
	var me := _me_person()
	get_parent().add_child(me)
	me.global_position = global_position
	me.rotation.y = rotation.y
	# Selfie çubuğu: omuzdan kameraya uzanan ince çubuk
	var stick := Props.cyl(me, 0.015, 0.8, Vector3(0.3, 1.35, 0.35), Color("8a8f99"), Vector3(55, 0, 0), 5)
	stick.name = "SelfieStick"
	var sine := hud.cinematic
	hud.set_cinematic(true)
	var cam := Camera3D.new()
	get_parent().add_child(cam)
	cam.fov = 62.0
	cam.global_position = global_position - fwd * 1.5 + side * 0.65 + Vector3(0, 1.75, 0)
	cam.look_at(global_position + fwd * 1.4 + side * 0.1 + Vector3(0, 1.4, 0), Vector3.UP)
	me.look_at_from_position(me.global_position, cam.global_position * Vector3(1, 0, 1) + Vector3(0, me.global_position.y, 0), Vector3.UP)
	me.rotate_y(PI)   # Person +Z'ye bakar
	cam.make_current()
	var pose := Person.nearest(get_tree(), global_position + fwd * 1.8 + Vector3(0, 1.0, 0), 3.0, me)
	if pose:
		pose.emote(["wave", "cheer"][randi() % 2])
	await get_tree().create_timer(0.35, false).timeout
	await hud.snap_photo(who)
	await get_tree().create_timer(0.5, false).timeout
	camera.make_current()
	cam.queue_free()
	me.queue_free()
	if not sine:
		hud.set_cinematic(false)
	_outfit_busy = false
	frozen = _don_istek


# ---------------------------------------------------------------- elde eşya

## Eldeki eşyayı değiştirir: 0 = Telsiz-Kumanda, 1..5 = çanta sırası.
## take: kumandayı seçmek onu cepten çıkarır (oyuncunun seçimi); bölümün eşyayı geri koyması (take=false) çıkarmaz.
func select_item(i: int, take := true) -> void:
	if hand_style != "tolga" or _remote_model == null:
		return
	sheathe_blade(true)
	_cam_yield_hand()
	var n := GameState.bag.size()
	held = clampi(i, 0, n)
	_remote_taken = held == 0 and take
	if held == 0 and take:
		GameState.flags["held_item"] = "remote"
		GameState.flags["held_item_scene"] = _scene_key()
	hands_free = false
	var swap := func():
		if _held_model:
			_held_model.queue_free()
			_held_model = null
		_sync_remote()
		_held_id = ""
		if held > 0:
			var id: String = GameState.bag[held - 1]
			_held_id = id
			if take:
				GameState.flags["held_item"] = id   # oyuncunun seçimi bu bölümde hatırlanır (sahnenin verdiği değil)
				GameState.flags["held_item_scene"] = _scene_key()
			_held_model = Items.build(id)
			if id == "cube":
				EsyaModel.kup_boya(_held_model, -1, EsyaModel.KUP_UST)      # düz tutuşta Tolga'ya üst yüz bakar
			Props.strip_outlines(_held_model)
			# Elde tutulan eşya gölge atmaz (bazıları atıyor bazıları atmıyordu: telefon, kitap, termos, selfie çubuğu); el ve eşyanın
			# gölgesi gövdeyle birlikte ShadowBody'den gelir
			for hm in _held_model.find_children("*", "GeometryInstance3D", true, false):
				(hm as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if id == "phone":
				_held_model.add_child(PhoneScreen.new())      # ekran boş durmasın: sekmeler, yer, hedef
			if rig:
				rig.pose(id)
				rig.attach(_held_model)
			else:
				hand.add_child(_held_model)
			_held_model.visible = _stow_n == 0
	# Eşya değişirken el aşağı iner, yenisini alıp kalkar (anında belirmesin)
	if _hand_shown and hand.visible and not _instant() and is_inside_tree():
		if _hand_tween and _hand_tween.is_running():
			_hand_tween.kill()
		_hand_tween = create_tween()
		_hand_tween.tween_property(hand, "position", _hand_base + Vector3(0.02, -0.32, 0.05), 0.12).set_ease(Tween.EASE_IN)
		_hand_tween.tween_callback(swap)
		_hand_tween.tween_property(hand, "position", _hand_base, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		swap.call()
	if not _hand_shown:
		show_remote(true)
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud:
		hud.set_held(held, held_item())
	Audio.sfx("ui_select", -14.0)
	if held == 0 and not take:
		_auto_hold()


func held_item() -> String:
	return "" if held <= 0 or held > GameState.bag.size() else String(GameState.bag[held - 1])


## Çanta değişti (bitti, verildi, kazanıldı): eldeki eşya gittiyse kumandaya dönülür, başka biri çıktıysa sıra kayar.
var _held_id := ""


func _on_bag_changed(_item: String, event: String, _use: String) -> void:
	if _item == "chickpeas" and event in ["spend", "empty"] and hand_style == "tolga" and _remote_model != null:
		await _give_chickpeas(event == "empty")
	if event in ["spend", "use"] or hand_style != "tolga" or _remote_model == null:
		return
	if _held_id == "" or held <= 0:
		return
	if not _held_id in GameState.bag:
		select_item(0, false)      # eşya elden gitti: kumanda cepte kalır, el çantadaki başka bir eşyayı alır
		return
	held = GameState.bag.find(_held_id) + 1
	if not is_inside_tree():
		return
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud:
		hud.set_held(held, held_item())


func _item_input(event: InputEvent) -> bool:
	if step_voice != "":
		return false      # 16'da tavuk: eşya tuşları Tolga'nın elini ve kumandasını kadraja getiriyordu
	if hand_style != "tolga" or frozen or _outfit_busy or combat or is_down:
		return false
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud and (hud.is_bag_open() or hud.is_choosing()):      # 1-4 seçeneği seçerken elindeki eşya da değişmesin
		return false
	var n := GameState.bag.size()
	if event.is_action_pressed("item_next"):
		select_item((held + 1) % (n + 1))
		return true
	if event.is_action_pressed("item_prev"):
		select_item((held + n) % (n + 1))
		return true
	for k in range(1, 6):
		# Kolda D-pad ↓ (choice_4) harita tuşudur; 4. eşya LB/RB ile seçilir (harita ile çakışmasın)
		if k == 4 and event is InputEventJoypadButton:
			continue
		if event.is_action_pressed("choice_%d" % k) and k <= n:
			if hud and hud.tus and not hud.tus.sayi_serbest():
				return true      # az önce kapanan seçim kartının tuşu
			select_item(k if held != k else 0)
			return true
	if GameState.yeni_basis(event, "use_item"):
		_use_held()
		return true
	if event.is_action_pressed("hands_free"):
		toggle_hands_free()
		return true
	return false


## Eli boşalt: eldeki eşya (ya da kumanda) cebe girer, el iner. Yeniden basınca (ya da bir eşya seçilince) kumanda
## elde geri gelir. Bölümün sakladığı el (ara sahne) bununla açılmaz.
var hands_free := false


func toggle_hands_free() -> void:
	if hand_style != "tolga":
		return
	if _cam != null and not _cam_pocket:
		_cam_yield_hand()
		hands_free = not _hand_shown
		Audio.sfx("ui_select", -16.0, 0.8)
		return
	if _hand_shown:
		hands_free = true
		if held != 0:
			held = 0
			if _held_model:
				_held_model.queue_free()
				_held_model = null
			_sync_remote()
		show_remote(false)
		Audio.sfx("ui_select", -16.0, 0.8)
		var hud := get_tree().get_first_node_in_group("hud") as Hud
		if hud:
			hud.set_held(-1, "")
	elif hands_free:
		hands_free = false
		show_remote(true)


## Eldekini kullan: bir kişiye bakılıyorsa gösterilir, yoksa eşyanın kendi eylemi.
func _use_held() -> void:
	if _item_busy:
		return
	var item := held_item()
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	# Tırmanılabilir duvara bakılıyorsa tık tırmanmaya gider (eldeki eşya cebe girer, eller duvara)
	if can_climb and traversal and focus_id == "" and traversal.wall_ahead():
		return
	if item == "" and _both_r != Vector3.INF:      # iki eli dolu (26: yaralıyı taşırken kumandayı anlatıyordu)
		return
	if item == "" and is_instance_valid(telsiz_yerde):
		return
	if item == "" and (hands_free or not remote_out()):
		select_item(0)       # eller boş: kumanda cepten çıkar
		return
	if item == "":
		if load("res://scripts/player/telsiz.gd").kullan(self, hud):
			return
		if hud:      # sahibi (30 Aralık): "TV" sözü çocuksuydu; yalnız eldeki eşyanın adı ve tuşları yeniden görünür
			hud.set_held(held, "")
			hud._held_kal = 7.0
		return
	if is_instance_valid(telsiz_yerde) and telsiz_yerde.bantlanir():
		telsiz_yerde.bantla()
		return
	_item_busy = true
	var target := focus_id
	if target != "":
		hand_gesture("show")
	item_used.emit(target, item)
	# Karşıdaki karakter tepki verir (şaşırır, güler, omuz silker...)
	if target != "" and item != "selfie" and _ray.is_colliding():
		var who := Person.nearest(get_tree(), _ray.get_collision_point())
		if who:
			who.emote(["surprise", "laugh", "shrug", "nod", "facepalm"][randi() % 5])
	var qr := Quests.progress(target, item)
	if qr != "" and hud:
		if item == "selfie":
			await selfie_shot(hud, Quests.who(target))
		hud.quest_update(item, target, qr == "done")
	if target != "" and item == "cube":
		_kup_cevrildi(int({"dervish": EsyaModel.KUP_COZUK, "fatih": EsyaModel.KUP_COZUK, "guards": 0, "niko": 0, "kid": 0,
			"soldier": 0}.get(Quests.who(target), -1)))      # REACT_*_CUBE: derviş çözer, Niko ve çocuk karıştırır
	var handled := false
	if target != "" and item_handler.is_valid():
		handled = await item_handler.call(target, item)
	if not handled and hud:
		if target != "":
			hud.show_reaction(target, item)
		else:
			await _self_use(item, hud)
	_item_busy = false


## Oturma görünümü: göz hizası oturma yüksekliğine iner (çay, daktilo). Kontrol geri gelince kendiliğinden kalkar.
var seated := false


## Eğilir (değnek, alçak tavan): göz hizası kısa bir an iner, sonra eski yerine (oturuyorsa oturma hizasına) döner.
func duck(depth := 0.42, secs := 0.6) -> void:
	var back := EYE - 0.55 if seated else eye_rest
	if _instant():
		return
	var tw := create_tween()
	Audio.efekt("egil")
	tw.tween_property(self, "eye_height", back - depth, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(secs)
	tw.tween_property(self, "eye_height", back, 0.35).set_trans(Tween.TRANS_SINE)
	await tw.finished


func sit_view(on: bool, lift := 0.0) -> void:
	seated = on and lift == 0.0
	var target := EYE - 0.55 if on and lift == 0.0 else (eye_rest + lift if lift != 0.0 else eye_rest)
	if _instant():
		eye_height = target
		return
	var tw := create_tween()
	Audio.efekt("egil" if target < eye_height else "dogrul")      # oturup kalkarken kumaş
	tw.tween_property(self, "eye_height", target, 0.45 if lift == 0.0 else 0.3).set_trans(Tween.TRANS_SINE)


## Ekranın ortasına uzanan boş elin kolu sağ omuzdan gelir: yalnız yeri değişince dirsek sola düşüyor, kol soldan geçip
## karşıdakini (12: Sultan'ı) örtüyordu. Duruş açısına, omuzdan bakışın farkı eklenir
func _uzanan_q(hedef: Vector3) -> Quaternion:
	var o := Vector3(-FREE_SHOULDER.x, FREE_SHOULDER.y, FREE_SHOULDER.z)
	var a := hedef - o
	var b := _hand_base - o
	var ek := Vector3(atan2(a.y, Vector2(a.x, a.z).length()) - atan2(b.y, Vector2(b.x, b.z).length()), atan2(-a.x, -a.z) - atan2(-b.x, -b.z), 0.0)
	return Quaternion.from_euler(_hand_rot_base * (PI / 180.0) + ek)


## Birinci şahıs el hareketi: "reach" (E: uzanıp dokunur), "show" (eldekini karşıdakine uzatır),
## "mouth" (ağza götürür: çay, leblebi), "rub" (kolonyayı ellerine sürer), "write" (kalemle yazar), "throw" (atar). Yürürken sallanma bu sırada durur.
func hand_gesture(kind: String, hold := 1.6) -> void:
	if hand == null or not hand.visible or not _hand_shown or _instant():
		return
	if _hand_tween and _hand_tween.is_running():
		return
	if kind == "reach" and _both_r != Vector3.INF:
		return      # iki el bir yükte (hold_both): E'ye basınca sağ el yükü bırakıp ileri uzanıyordu (10z kova)
	if _sag_tutar() != "":
		if not kind in ["write", "rub", "mouth", "toss", "throw"]:
			return      # eşya zaten bu elde, uzatılmış duruyor
		_prop_item.set_meta("tut_kip", "")      # sağ el iş görür: eşyayı sol el alır
		_sag_gec("")
	var base := _hand_base
	var duz := Quaternion.from_euler(_hand_rot_base * (PI / 180.0))
	if kind in ["reach", "show", "give", "rub"]:      # yalnız yeri oynatan jest: el kendi açısında başlasın
		if hand.quaternion.angle_to(duz) > 0.35:
			create_tween().tween_property(hand, "quaternion", duz, 0.14)
	_hand_tween = create_tween()
	_hand_tween.set_meta("tur", kind)
	_jest = _hand_tween
	Audio.el(kind)
	match kind:
		"reach":
			_hand_tween.tween_property(hand, "position", base + Vector3(-0.08, 0.06, -0.14), 0.12).set_ease(Tween.EASE_OUT)
			_hand_tween.tween_property(hand, "position", base, 0.2).set_trans(Tween.TRANS_SINE)
		"show":
			# Boş el aşağıda beklerken geri tepme yolun boyuyla büyüyor: kol göz hizasına çıkıp kamerayı içine alıyor, ekranın ortasında ten rengi bir top görünüyordu
			var yakin := hand.position.distance_to(base + Vector3(-0.16, 0.1, -0.12)) < 0.3
			_hand_tween.tween_property(hand, "position", base + Vector3(-0.16, 0.1, -0.12), 0.2).set_trans(Tween.TRANS_BACK if yakin else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_hand_tween.parallel().tween_property(hand, "quaternion", _uzanan_q(base + Vector3(-0.16, 0.1, -0.12)), 0.2)
			_hand_tween.tween_interval(0.9)
			_hand_tween.tween_property(hand, "position", base, 0.25)
			_hand_tween.parallel().tween_property(hand, "quaternion", duz, 0.25)
		"give":
			# Eşyayı karşıdakine uzatır: el göğüs hizasına (eşyanın çıktığı yer, Handover.pass_to), kısa durup geri gelir.
			# "show" eli yüz hizasında 1,35 sn tutuyordu: kart Hikmet'in eline geçtikten sonra el yüzünün önünde kalıyordu
			_hand_tween.tween_property(hand, "position", base + Vector3(-0.13, -0.02, -0.14), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_hand_tween.parallel().tween_property(hand, "quaternion", _uzanan_q(base + Vector3(-0.13, -0.02, -0.14)), 0.18)
			_hand_tween.tween_interval(0.35)
			_hand_tween.tween_property(hand, "position", base, 0.25)
			_hand_tween.parallel().tween_property(hand, "quaternion", duz, 0.25)
		"mouth":
			_hand_tween.tween_property(hand, "position", base + Vector3(-0.2, 0.14, 0.12), 0.3).set_trans(Tween.TRANS_SINE)
			_hand_tween.parallel().tween_property(hand, "rotation_degrees:x", 45.0, 0.3)
			_hand_tween.tween_interval(0.5)
			_hand_tween.tween_property(hand, "position", base, 0.3)
			_hand_tween.parallel().tween_property(hand, "rotation_degrees:x", 12.0, 0.3)
		"ear", "telsiz":
			# Kulağa götürür; telsizi ağzının önüne kaldırıp konuşur. Ön kol hep aşağıdan gelir: yana yatınca kol ekrana sağ üstten giriyordu
			var yer := Vector3(0.31, -0.07, -0.24) if kind == "ear" else Vector3(0.16, -0.13, -0.27)
			var aci := Vector3(60, -14, 0) if kind == "ear" else Vector3(25, 10, 5)
			_hand_tween.tween_property(hand, "position", yer, 0.3).set_trans(Tween.TRANS_SINE)
			_hand_tween.parallel().tween_property(hand, "quaternion", Quaternion.from_euler(aci * (PI / 180.0)), 0.3)
			_hand_tween.tween_interval(hold)
			_hand_tween.tween_property(hand, "position", base, 0.3)
			_hand_tween.parallel().tween_property(hand, "quaternion", duz, 0.3)
		"pour":
			# Kese karşıdakine uzanır ve eğilir (ağzından tane dökülür: spill_chickpeas)
			_hand_tween.tween_property(hand, "position", base + Vector3(-0.12, 0.14, -0.04), 0.25).set_trans(Tween.TRANS_SINE)
			_hand_tween.parallel().tween_property(hand, "rotation_degrees:z", 55.0, 0.3)
			_hand_tween.tween_interval(1.0)
			_hand_tween.tween_property(hand, "position", base, 0.3)
			_hand_tween.parallel().tween_property(hand, "rotation_degrees:z", 0.0, 0.3)
		"toss":
			# Leblebi atma: kese biraz kalkar, ağzı bakana doğru eğilir, birkaç kez silkelenir
			_hand_tween.tween_property(hand, "position", base + Vector3(-0.07, 0.07, 0.02), 0.22).set_trans(Tween.TRANS_SINE)
			_hand_tween.parallel().tween_property(hand, "rotation_degrees:x", 40.0, 0.22)
			for k in 4:
				_hand_tween.tween_property(hand, "rotation_degrees:x", 52.0, 0.06)
				_hand_tween.tween_property(hand, "rotation_degrees:x", 38.0, 0.06)
			_hand_tween.tween_interval(0.25)
			_hand_tween.tween_property(hand, "position", base, 0.3)
			_hand_tween.parallel().tween_property(hand, "rotation_degrees:x", 12.0, 0.3)
		"rub":
			for i in 3:
				_hand_tween.tween_property(hand, "position", base + Vector3(-0.12, 0.02, 0.0), 0.12)
				_hand_tween.tween_property(hand, "position", base + Vector3(-0.04, 0.0, 0.0), 0.12)
			_hand_tween.tween_property(hand, "position", base, 0.15)
		"write":
			# Yazar: el kâğıdın üstüne iner, kalem ucu kısa kısa sağa sola gider (hold kadar)
			_hand_tween.tween_property(hand, "position", base + Vector3(-0.1, -0.03, -0.12), 0.25).set_trans(Tween.TRANS_SINE)
			_hand_tween.parallel().tween_property(hand, "rotation_degrees:x", 40.0, 0.25)
			for i in maxi(2, int(hold / 0.36)):
				_hand_tween.tween_property(hand, "position:x", base.x - 0.13, 0.18).set_trans(Tween.TRANS_SINE)
				_hand_tween.tween_property(hand, "position:x", base.x - 0.07, 0.18).set_trans(Tween.TRANS_SINE)
			_hand_tween.tween_property(hand, "position", base, 0.3)
			_hand_tween.parallel().tween_property(hand, "rotation_degrees:x", 12.0, 0.3)
		"throw":
			# Atar: el geri çekilir, öne savrulur, açılır
			_hand_tween.tween_property(hand, "position", base + Vector3(0.02, 0.12, 0.1), 0.15).set_trans(Tween.TRANS_SINE)
			_hand_tween.tween_property(hand, "position", base + Vector3(-0.1, 0.1, -0.26), 0.12).set_ease(Tween.EASE_OUT)
			_hand_tween.tween_interval(0.2)
			_hand_tween.tween_property(hand, "position", base, 0.3)


## W20 FX-E (3. tur, #3d) OYUNCU ELİNDEN VERİR (Handover.pass_to; 23 İsmail kartvizit, 3 Hikmet kartvizit, 15 banknot, izin,
## mektup): verilen yaprak kameranın önünde bir noktada beliriyor, oyuncunun yumruğu ("give") yanından geçiyordu; kart havada
## karşıdakine süzülüyordu. Şimdi el cebe iner, yaprağı iki parmağının arasında çıkarır (HandRig "kart"), buluşmaya uzatır,
## karşıdaki tutunca bırakır. Döner: false (el görünmüyor, hızlı otomatik test, yaprak değil: çağıran eski yoldan verir).
## GDERI_FX3E0=1 / GDERI_FX3EDEVIR0=1: eski yol
const VER_UZAT := Vector3(-0.13, -0.02, -0.14)
## Elin tabandan en çok uzanışı (m, kamera uzayı; daha ötesinde kol modelinin dirsek ucu kadraja girer)
const VER_EN := Vector3(0.2, 0.22, 0.3)
var _ver_poz := ""

var _ver_gizli := false

func el_ver_basla(m: Node3D) -> bool:
	if rig == null or rig.palm == null or hand == null or _instant() or camera == null or not is_inside_tree() or _ver_poz != "" \
			or _both_r != Vector3.INF or is_down or move_mode != "walk":
		return false
	var kutu := Person.yaprak_kutu(m)
	if kutu.size == Vector3.ZERO:
		return false
	if _hand_tween and _hand_tween.is_running():
		_hand_tween.kill()
	if _sag_kip != "":
		_sag_gec("")
	_ver_poz = rig.grip
	# El gizliyken (Büro, eli boş gezme) kâğıt havada kendi başına gidiyordu (17 sözleşme): el yalnız bu veriş için alttan çıkar, sonra iner
	_ver_gizli = not _hand_shown or not hand.visible
	if _ver_gizli:
		hand.visible = true
		hand.position = _hand_base + Vector3(0.02, -0.4, 0.05)
	var tw := create_tween()
	_hand_tween = tw
	tw.tween_property(hand, "position", _hand_base + Vector3(0.02, -0.32, 0.05), 0.14 if not _ver_gizli else 0.02).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		rig.pose("kart")
		rig.kart_tak(m, kutu)
		for g in m.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	tw.tween_property(hand, "position", _hand_base + VER_UZAT, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	return is_instance_valid(m) and m.is_inside_tree()


## Tutulan yaprağın ortası dunya noktasına gelecek kadar el uzanır (VER_EN içinde). Döner: ortanın varacağı yer
func el_ver_uzat(orta: Vector3, dunya: Vector3, sure: float) -> Vector3:
	var fark := camera.global_basis.inverse() * (dunya - orta)
	var h := hand.position + fark
	var d := h - _hand_base
	h = _hand_base + Vector3(clampf(d.x, -VER_EN.x, 0.04), clampf(d.y, -VER_EN.y, VER_EN.y), clampf(d.z, -VER_EN.z, 0.0))
	var son := orta + camera.global_basis * (h - hand.position)
	if _hand_tween and _hand_tween.is_running():
		_hand_tween.kill()
	_hand_tween = create_tween()
	_hand_tween.tween_property(hand, "position", h, sure).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_hand_tween.tween_interval(3.0)          # karşıdaki alana dek durur (el_ver_birak keser)
	return son


## Karşıdaki tuttu: el bek sn daha tutar, sonra boş iner ve önceki tutuşuyla kalkar
func el_ver_birak(bek: float) -> void:
	if _ver_poz == "":
		return
	if _hand_tween and _hand_tween.is_running():
		_hand_tween.kill()
	var tw := create_tween()
	_hand_tween = tw
	tw.tween_interval(bek)
	tw.tween_property(hand, "position", _hand_base + Vector3(0.02, -0.32, 0.05), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		var g := _ver_poz
		_ver_poz = ""
		if rig.grip == "kart":
			rig.pose(g)
		if _ver_gizli and not _hand_shown and _both_r == Vector3.INF:
			hand.visible = false
		_stow(false)
		tarayici_gizle(false))
	tw.tween_property(hand, "position", _hand_base, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Leblebi verilince (GameState.spend): kese elde değilse bir an ele gelir, karşıdakine uzanır, eğilir ve ağzından
## bir avuç tane dökülür (kullanıcı: "leblebi yerken verirken içinden leblebi çıksın"). Kese bittiyse (empty) son
## taneler dökülünce el boşalır.
func _give_chickpeas(last: bool) -> void:
	if not is_inside_tree() or not _hand_shown or _stow_n > 0 or _instant():
		return
	if _held_id != "chickpeas" and not last:
		hold_now("chickpeas", 2.6)
		await get_tree().create_timer(0.4, false).timeout
	if _held_id != "chickpeas" or not is_instance_valid(_held_model):
		return
	hand_gesture("pour")
	Audio.sfx("al", -11.0, 1.21)
	await get_tree().create_timer(0.35, false).timeout
	spill_chickpeas(9 if not last else 4, false)
	await get_tree().create_timer(0.9, false).timeout


## Keseden leblebi taneleri ağzından çıkar. to_mouth: Tolga keseyi eğip taneleri havaya atar, ağzıyla yakalar (taneler
## kameraya bağlı yay çizer, ağız hizasında kaybolur, her biri çıtırdar). Değilse eğik keseden öne, karşıdakinin avucuna
## kısa bir yayla dökülür. Taneler kısa yol alır (eşya uzağa uçmaz kuralı) ve bir saniyede silinir.
func spill_chickpeas(n: int, to_mouth: bool) -> void:
	if _held_id != "chickpeas" or not is_instance_valid(_held_model) or not _held_model.is_inside_tree():
		return
	var root: Node3D = camera if to_mouth else get_parent() as Node3D
	if root == null:
		return
	var neck := _held_model.to_global(Vector3(0, 0.23, 0))     # kesenin ağzı (tepeleme leblebinin üstü)
	var box := Node3D.new()
	box.set_meta("transient", true)
	root.add_child(box)
	var grains: Array = []
	for i in n:
		var g := Props.ball(box, 0.0085, Vector3.ZERO, Color("dcb56e").lerp(Color("c99a4e"), randf()), Vector3(1.0, 0.88, 1.0), 6)
		g.global_position = neck + Vector3(randf_range(-0.006, 0.006), randf_range(-0.004, 0.004), randf_range(-0.006, 0.006))
		g.visible = false
		grains.append(g)
	Props.strip_outlines(box)
	var fwd := -camera.global_basis.z
	var tw := create_tween().set_parallel(true)
	for i in grains.size():
		var g: Node3D = grains[i]
		var d := (0.11 if to_mouth else 0.05) * i
		var p0 := g.position if to_mouth else g.global_position
		tw.tween_callback(g.show).set_delay(d)
		if to_mouth:
			# Havaya atılır, ağza düşer (kamera uzayında ikinci derece eğri)
			# Ağız: ekranın alt ortası (kameraya çok yakın nokta ekranın dışına düşüyordu)
			var p1 := Vector3(randf_range(-0.012, 0.012), -0.06, -0.14)
			var top := (p0 + p1) * 0.5 + Vector3(0, 0.2 + randf_range(0.0, 0.05), 0)
			tw.tween_method(func(t: float):
				if is_instance_valid(g):
					g.position = p0.lerp(top, t).lerp(top.lerp(p1, t), t), 0.0, 1.0, 0.55).set_delay(d)
			tw.tween_callback(Audio.sfx.bind("chop", -20.0, 2.5 + 0.15 * (i % 3))).set_delay(d + 0.55)
			tw.tween_callback(g.hide).set_delay(d + 0.55)
		else:
			# Eğik keseden öne ve aşağı: kısa bir yay, avuç hizasında küçülüp kaybolur
			var v := fwd * randf_range(0.12, 0.2) + Vector3(randf_range(-0.03, 0.03), randf_range(0.02, 0.08), randf_range(-0.03, 0.03))
			tw.tween_method(func(t: float):
				if is_instance_valid(g):
					g.global_position = p0 + v * t + Vector3(0, -0.7 * t * t, 0), 0.0, 0.7, 0.7).set_delay(d)
			tw.tween_property(g, "scale", Vector3.ONE * 0.3, 0.15).set_delay(d + 0.6)
	tw.set_parallel(false)
	tw.tween_callback(box.queue_free)
	if not to_mouth:
		for k in mini(3, n):
			get_tree().create_timer(0.1 + 0.12 * k, false).timeout.connect(Audio.sfx.bind("chop", -24.0, 2.6 + 0.2 * k))


## Eldeki küp çevrildi: levhalar dönüşün ortasında yeni hâline geçer (hal < 0: küpe dokunulmadı). Çözülen küp cepte
## yine çevrilir, bir yüzü kalır.
func _kup_cevrildi(hal: int) -> void:
	if hal < 0:
		return
	GameState.flags["cube_one_face"] = hal != EsyaModel.KUP_KARISIK
	get_tree().create_timer(0.3, false).timeout.connect(_kup_boyandi.bind(hal))


func _kup_boyandi(hal: int) -> void:
	if _held_id == "cube" and is_instance_valid(_held_model):
		EsyaModel.kup_boya(_held_model, hal, EsyaModel.KUP_UST)
		Audio.sfx("ui_select", -16.0, 2.4)


## Eşyanın kendi eylemi (boşlukta kullanınca): küçük bir görsel ve Tolga'nın bir cümlesi.
func _self_use(item: String, hud: Hud) -> void:
	var key := "ITEM_SELF_" + item.to_upper()
	# Her eşyanın kendi işi: el hareketi, ses ve görünür bir sonuç (kitap, bant, powerbank hiçbir şey yapmıyordu)
	match item:
		"selfie":
			Audio.sfx("camera", -8.0)
			hud.bark("SPK_TOLGA", key, 3.0)
			if outfit_enabled:
				await outfit_view(2.8)
			return
		"lighter":
			Audio.sfx("cakmak", -15.0, 1.21)
			hand_gesture("show")
			cakmak_yak(2.5)
		"thermos", "cologne":
			hand_gesture("mouth" if item == "thermos" else "rub")
			Audio.sfx("tea_sip" if item == "thermos" else "splash", -10.0 if item == "thermos" else -18.0, 1.0 if item == "thermos" else 1.8)
			var st := Vfx.steam(get_parent(), global_position + Vector3(0, eye_height - 0.2, 0) - global_transform.basis.z * 0.5)
			Crowd.sonra(st, 1.8, func():
				if is_instance_valid(st):
					st.queue_free())
		"chickpeas":
			# Kese göğüs hizasında eğilir, Tolga taneleri havaya atıp ağzıyla yakalar
			hand_gesture("toss")
			Audio.sfx("al", -9.0, 1.18)      # kesenin hışırtısı (daktilo sesi çalıyordu)
			get_tree().create_timer(0.25, false).timeout.connect(spill_chickpeas.bind(4, true))
			get_tree().create_timer(0.5, false).timeout.connect(Audio.sfx.bind("chop", -18.0, 2.2))      # çıtır
		"cube":
			# Katmanlar tıkırdayarak döner
			var tw := create_tween()
			for k in 3:
				tw.tween_property(_held_model, "rotation:y", _held_model.rotation.y + TAU * (k + 1) / 3.0, 0.2)
				tw.tween_callback(Audio.sfx.bind("ui_select", -16.0, 2.4 + k * 0.1))
		"phone":
			# Kamera flaşı, sonra fener: karanlıkta gerçekten aydınlatır
			hand_gesture("show")
			if PhoneScreen.pil_yuzde(self) <= 0.0:
				return      # pili biten telefon ne çeker ne aydınlatır
			Audio.sfx("camera", -10.0)
			_phone_light()
			var ps := _held_model.get_node_or_null("PhoneScreen") as PhoneScreen if _held_model else null
			if ps:
				ps.show_torch(8.0)
		"book":
			# Kitap açılır, sayfa çevrilir
			var book := Items.open_book()
			camera.add_child(book)
			book.set_meta("transient", true)
			book.position = Vector3(0.02, -0.5, -0.4)
			book.rotation_degrees = Vector3(55, 0, 0)
			var bt := create_tween()
			bt.tween_property(book, "position", Vector3(0.02, -0.12, -0.34), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			bt.tween_callback(Audio.sfx.bind("newspaper", -12.0, 1.3))
			bt.tween_interval(2.4)
			bt.tween_property(book, "position", Vector3(0.02, -0.55, -0.4), 0.3)
			bt.tween_callback(book.queue_free)
		"tape":
			# Bir parça bant çekilip koparılır
			hand_gesture("show")
			Audio.sfx("bant", 0.0, 0.93)
			var strip := Props.box(_held_model, Vector3(0.04, 0.002, 0.16), Vector3(0, 0.05, -0.09), Color("c98a3a"))
			Crowd.sonra(strip, 1.6, func():
				if is_instance_valid(strip):
					strip.queue_free())
		"powerbank":
			# Şarj ışığı üç kez yanıp söner
			hand_gesture("show")
			var led := Props.ball(_held_model, 0.012, Vector3(0.03, 0.03, -0.06), Color("4aff7a"), Vector3.ONE, 5, 3.0)
			var lt := create_tween()
			for k in 3:
				lt.tween_callback(Audio.sfx.bind("ui_select", -18.0, 2.0))
				lt.tween_property(led, "scale", Vector3.ONE * 1.6, 0.15)
				lt.tween_property(led, "scale", Vector3.ONE * 0.4, 0.25)
			lt.tween_callback(led.queue_free)
	# Birkaç farklı cümle: sırayla döner
	var n := 1
	while tr("%s_%d" % [key, n + 1]) != "%s_%d" % [key, n + 1]:
		n += 1
	var idx: int = int(GameState.flags.get("self_use_" + item, 0))
	GameState.flags["self_use_" + item] = idx + 1
	if item == "cube":      # "Bir yüz tamam" derken bir yüz tek renk, "Şimdi hiçbir yüz tamam değil" derken karışık
		_kup_cevrildi(EsyaModel.KUP_BIR_YUZ if idx % n == 0 else EsyaModel.KUP_KARISIK)
	hud.bark("SPK_TOLGA", key if idx % n == 0 else "%s_%d" % [key, idx % n + 1], 3.2)


# ---------------------------------------------------------------- mini oyunlar

## Seviyedeki "mg:<id>" etkileşim noktasından mini oyun: oyuncu donar, oyun biter, sonuç repliği gelir.
func _start_minigame(id: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud == null or _item_busy or frozen or (hud.yabanci_susar() and not GameState.autotest):
		return
	var mg: MiniGame
	match id:
		"cauldron":
			mg = MiniGameCauldron.new()
		"haggle_wine", "haggle_double", "haggle_urban", "haggle_niko":
			var h := MiniGameHaggle.new()
			h.merchant = id.trim_prefix("haggle_")
			mg = h
		"mangala":
			mg = MiniGameMangala.new()
		"archery":
			mg = MiniGameArchery.new()
		_:
			return
	mg.title_font = hud._title_font
	frozen = true
	hud.set_prompt("")
	var mouse := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mg.process_mode = Node.PROCESS_MODE_PAUSABLE      # HUD duraklatmada çalışır; mini oyun (ritim, tur) menüde dursun
	hud.add_child(mg)
	var res: Array = await mg.finished
	var anlasti: bool = mg is MiniGameHaggle and mg.get("_deal")
	var odenen: int = int(round(float(mg.get("_ask")))) if anlasti else 0
	mg.queue_free()
	Input.mouse_mode = mouse
	frozen = false
	var score: int = res[0]
	var won: bool = res[1]
	match "" if mg.vazgecti else id:      # yarıda bırakana kazandın/kaybettin sözü söylenmez
		"cauldron":
			GameState.bump_stat("cauldron_best", score, true)
			if (mg as MiniGameCauldron).duel:
				if won:
					GameState.bump_stat("kadri_duel_wins")
				if hand_style == "tolga":        # Nihat oynarken Tolga'nın sesi gelmesin (o sırada aranıyor)
					hud.bark("SPK_TOLGA", "MG_CAUL_T_DUEL_WIN" if won else "MG_CAUL_T_DUEL_LOSE", 3.5)
		"archery":
			GameState.bump_stat("archery_best", score, true)
			hud.bark("SPK_HASAN", "MG_ARC_H_AFTER_WIN" if won else "MG_ARC_H_AFTER_LOSE", 4.0)
		"haggle_wine", "haggle_double", "haggle_urban", "haggle_niko":
			if won:
				GameState.bump_stat("haggle_wins")
			if hand_style == "tolga":
				hud.bark("SPK_TOLGA", "MG_HAG_T_WIN" if won else "MG_HAG_T_LOSE", 3.0)
			if anlasti:      # akçe kesesi satıcıya, mal oyuncuya geçer (yalnız sayaç artıyordu)
				load("res://scripts/ui/pazarlik_sonu.gd").yap(self, id.trim_prefix("haggle_"), odenen)
		"mangala":
			if won:
				GameState.bump_stat("mangala_wins")


## Bir sahne kararıp açıldıktan sonra kontrol oyuncuya geçince: duvara dönük başlamasın (hedefe dön),
## hedef hiç yoksa denetim için uyarı yaz (oyuncu ne yapacağını bilmez).
func _on_released() -> void:
	if not is_inside_tree():
		return
	if not pinned and (seated or absf(eye_height - eye_rest) > 0.01):      # kayıkta oturan ayağa kalkmaz (44B, 38O)
		sit_view(false)
	_unstick()
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud == null or Time.get_ticks_msec() - hud.last_blackout_ms > 8000:
		return
	var tree := get_tree()
	await tree.process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return
	await tree.process_frame
	if not is_instance_valid(self) or frozen or not is_inside_tree():
		return
	var tgt: Variant = null
	if hud.marker and hud.marker.target != null:
		tgt = hud.marker._world_pos()
	if tgt == null and hud._objective.text == "":
		var sc := get_tree().current_scene
		print("WARN_FREE_NO_OBJECTIVE scene=%s" % (sc.scene_file_path.get_file() if sc else ""))
	if GameState.autotest or pinned:      # yeri sahneye bağlı oyuncunun bakışını sahne verir (24: önünden biri geçince alaya sırtını dönüyordu)
		return
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	var eye := global_position + Vector3(0, 1.2, 0)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(eye, eye + fwd.normalized() * 1.6, 1, [get_rid()])
	if space.intersect_ray(q).is_empty():
		return
	if tgt != null:
		face(tgt as Vector3)
		return
	# Hedef yoksa en açık yöne dön
	var best := 0.0
	var best_a := rotation.y
	for k in 12:
		var a := k * TAU / 12.0
		var dir := Vector3(-sin(a), 0, -cos(a))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + dir * 8.0, 1, [get_rid()]))
		var d: float = 8.0 if hit.is_empty() else eye.distance_to(hit["position"])
		if d > best:
			best = d
			best_a = a
	rotation.y = best_a



## Sahne iki eli boş ister (fırlayış, dalış, yüzme): eldeki eşya ve Telsiz-Kumanda cebe girer; on = false geri çıkar.
## İç içe çağrılar sayılır (kâğıt gösterme, merdiven gibi öbür gizlemelerle karışmaz). Bölüm 2: suya düşerken kumanda
## elde kalıyordu.
func stow_hands(on: bool) -> void:
	_stow(on)


# ---------------------------------------------------------------- iki el bir nesnede (yayma P0)
var _both_l := Vector3.INF
var _both_r := Vector3.INF
var _both_target: WeakRef
var _both_grip := ""


## İki el bir nesnede (merdiveni tutmak/itmek, fıçıyı itmek, kirişi taşımak, halatı çekmek): sol el `left`, sağ el
## `right` noktasını tutar, parmaklar kapanır; eldeki eşya ve kumanda cebe girer (free_hold'un stow sayacı: stow_hands
## ile iç içe çalışır). target verilirse noktalar onun yerelindedir ve her karede yeniden okunur (merdiven devrilir,
## fıçı yuvarlanır: eller onunla gider); verilmezse noktalar kameranın yerelindedir. Bırakmak: release_both().
## Noktalar ekranın alt yarısında kalacak biçimde sıkıştırılır (el kameraya girmez).
## Örnek: player.hold_both(Vector3(-0.25, 1.2, 0), Vector3(0.25, 1.2, 0), merdiven)   # merdivenin iki sırığı
## Örnek: player.hold_both(Vector3(-0.2, -0.22, -0.5), Vector3(0.2, -0.22, -0.5))      # önde bir şeyi iterken
var _both_acti := false      # gizli sağ el (eli bilerek boş) yalnız iki elli iş için çıktı

## sol_cubuk, sag_cubuk: elin tuttuğu çubuğun (basamak, sırık) yönü, başparmak ucuna doğru, target'ın yerelinde. Verilirse nokta bileğin
## değil yumruğun içidir: parmaklar çubuğu sarar (verilmezse bilek noktaya gelir, eski davranış)
func hold_both(left: Vector3, right: Vector3, target: Node3D = null, sol_cubuk := Vector3.ZERO, sag_cubuk := Vector3.ZERO, yaricap := 0.0) -> void:
	if left == Vector3.INF or right == Vector3.INF:
		release_both()
		return
	_cubuk_r = yaricap
	_sol_r = 0.0
	_sag_eksen = Vector3.ZERO
	_avuc_ust = false
	_avuc_duz = false
	if _sag_kip != "":
		_sag_gec("")
	if hand != null and not _hand_shown and not _both_acti:      # sağ el boşaltılmıştı ([X]): iki elli iş onu geri getirir, yük tek elde kalıyordu
		_both_acti = true
		if _goster_tw and _goster_tw.is_running():
			_goster_tw.kill()
		if not hand.visible:
			hand.visible = true
			hand.position = _hand_base + Vector3(0, -0.4, 0)
	if _both_r == Vector3.INF and rig and rig.palm:
		if is_instance_valid(_scanner):
			_scanner.visible = false          # Nihat: iki el tutarken tarayıcı cepte (parmaklar içinden geçmesin)
		_both_grip = rig.grip
		rig.pose("open")
		rig.palm.rotation_degrees = Vector3.ZERO
		if hand and hand.get_node_or_null("BothSleeve") == null:
			# El yukarı kalkınca kısa kolluğun ucu görünüyordu: sol eldeki gibi omza uzanan kolluk
			var sl := Node3D.new()
			sl.name = "BothSleeve"
			hand.add_child(sl)
			var sc := _sleeve_color()
			Props.cyl(sl, 0.042, 0.36, Vector3(0, 0.002, 0.36), sc, Vector3(90, 0, 0), 8).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # HandRig kolluğunun devamı (gölgeyi ShadowBody atar)
			Props.strip_outlines(sl)
			_kol_model_kipi()
	_both_l = left
	_both_r = right
	_both_target = weakref(target) if target else null
	_cubuk = [sol_cubuk, sag_cubuk]
	_hold_both_points()
	tutan_el()


## Yatık, geniş yük (katlı kaftan, önlük) iki avucun üstünde: hold_both'un avuç yukarı hâli. Noktalar yükün altında, iki yan kenarda
var _avuc_ust := false
const AVUC_SOL := Vector2(165.0, 8.0)      # yuvarlanma, eğim (derece): başparmak dışa, yükün yan kenarında
static var AVUC_SAG := Quaternion(Vector3(0, 0, 1), deg_to_rad(-165.0)) * Quaternion(Vector3(1, 0, 0), deg_to_rad(8.0))

func avuclarla(l: Vector3, r: Vector3, hedef: Node3D = null) -> void:
	_tasi_dur = true
	hold_both(l, r, hedef)
	_avuc_ust = _both_r != Vector3.INF
	_tasi_dur = false
	tutan_el()


## Büyük, sarılamayan yüke iki avuçla dayanıp yüklenme (kütük, fıçı, araba, kapı): hold_both'un parmakları açık hâli; yumruk
## yüke gömülmez, avuç yüzeye yatar. Noktalar yüzeyin 3-4 cm dışında verilir
var _avuc_duz := false
const DAYAN_KIVRIM := -24.0

func dayan(l: Vector3, r: Vector3, hedef: Node3D = null) -> void:
	_tasi_dur = true
	hold_both(l, r, hedef)
	_avuc_duz = _both_r != Vector3.INF
	_tasi_dur = false
	tutan_el()


## Avuçta küçük eşya, öbür elle çevirme (saat, pusula, mühür): eşya yukarı bakan sol avuçta yatar, sağ başparmak ve işaret parmağı
## anahtarını ya da tepesini kıstırır, aci (derece, saat yönü +) büyüdükçe bilekten döner, yeniden tutup sürdürür. Her karede çağrılır;
## dönüş: çevrilen parçanın o an gösterilecek açısı. Noktalar eşyanın yerelinde; verilmezse eşya verisinden (scripts/player/avuc_isi.gd:
## ESYA tablosu ya da "avuc_isi" metası). kistirma hiç yoksa sağ el iner. Bırakmak: release_both()
const AvucIsi := preload("res://scripts/player/avuc_isi.gd")

func avucta_cevir(esya: Node3D, tutma := Vector3.INF, kistirma := Vector3.INF, aci := 0.0) -> float:
	return AvucIsi.al(self, esya).avuc(tutma, kistirma, aci)


## İki kolla yatık yük (torba, bohça, somun, gülle): iki avuç alttan, parmaklar yükün kendi kutusuna göre sarar, başparmaklar yanda.
## ayar: avuc_isi.gd'deki YUK alanlarından değişecekler ("x", "kalk", "durus"…). Bırakmak: release_both()
func iki_kolla(esya: Node3D, ayar := {}) -> void:
	AvucIsi.al(self, esya).yuk(ayar)


## Katlı giysi elden ele (Handover.take_from: 10h, 6, 9). Kör tur 3: "katlı giysi elden kopuk, havada dik duran kare levhaya dönüyor":
## model değişiyor, dik çevriliyor, eller değmiyordu. Aynı model yatık kalır: oyuncunun iki avucu altına girer (tut sn), veren
## bırakır (birak), giysi avuçlarla göğse gelir, bekler, avuçlarla birlikte iner
func giysi_al(model: Node3D, birak: Callable, bekle: float) -> void:
	sheathe_blade(true)
	_stow(true)
	var kb := _yerel_kutu(model)
	var o := kb.get_center()
	var kx := camera.global_basis.inverse() * model.global_basis.orthonormalized()
	var en_x := absf(kx.x.x) >= absf(kx.z.x)      # modelin hangi ekseni oyuncunun soluna-sağına uzanıyor
	var yon := signf(kx.x.x if en_x else kx.z.x)
	if yon == 0.0:
		yon = 1.0
	var kol := (Vector3(kb.size.x, 0, 0) if en_x else Vector3(0, 0, kb.size.z)) * 0.36 * yon
	var alt := Vector3(o.x, kb.position.y - 0.022, o.z)
	# Oyuncunun önünde: yatık, üstü biraz oyuncuya dönük, yanı ekrana koşut
	var x := Vector3.RIGHT * yon
	var dik := Vector3.UP.rotated(Vector3.RIGHT, 0.3)
	var son := Basis(x, dik, x.cross(dik)) if en_x else Basis(dik.cross(x), dik, x)
	var ora := camera.to_local(model.to_global(o))
	var uzak := ora.z < -0.74 or absf(ora.x) > 0.24 or ora.y > -0.08
	if uzak:      # veren kol boyunun dışında: kollar boru gibi ona uzanıyordu; avuçlar göğsün önünde bekler, giysi üstüne gelir
		var g := Vector3(0.0, -0.27, -0.56) - son * o
		var p1 := g + son * (alt - kol)
		var p2 := g + son * (alt + kol)
		avuclarla(p1 if p1.x < p2.x else p2, p2 if p1.x < p2.x else p1)
	else:
		avuclarla(alt - kol, alt + kol, model)
	await get_tree().create_timer(0.38, false).timeout      # avuçlar altına girer: iki taraf bir an birlikte tutar
	if not is_instance_valid(model) or not model.is_inside_tree() or not is_inside_tree():
		release_both()
		_stow(false)
		return
	var gt := model.global_transform
	model.get_parent().remove_child(model)
	camera.add_child(model)
	model.set_meta("transient", true)
	model.global_transform = gt
	birak.call()
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(model, "position", Vector3(0.0, -0.27, -0.56) - son * o, 0.55)
	tw.tween_property(model, "quaternion", son.get_rotation_quaternion(), 0.55)
	if uzak:
		tw.chain().tween_callback(func(): avuclarla(alt - kol, alt + kol, model))
	tw.chain().tween_interval(bekle)
	tw.chain().tween_property(model, "position", Vector3(0.0, -0.72, -0.46) - son * o, 0.35).set_ease(Tween.EASE_IN)
	await tw.finished
	if is_instance_valid(model):
		model.queue_free()
	if is_inside_tree():
		release_both()
		_stow(false)


## hold_both'u bırakır: sol el iner, sağ el eski tutuşuna döner, eşya cepten çıkar.
func release_both() -> void:
	if _both_r == Vector3.INF:
		return
	_both_l = Vector3.INF
	_both_r = Vector3.INF
	_cubuk_r = 0.0
	_sol_r = 0.0
	_sag_eksen = Vector3.ZERO
	_avuc_ust = false
	_avuc_duz = false
	_both_target = null
	free_hold = Vector3.INF
	var bs := hand.get_node_or_null("BothSleeve") if hand else null
	if bs:
		bs.queue_free()
	if rig and rig.palm:
		rig.pose(_both_grip if _both_grip != "" else "open")
	tarayici_gorun()
	_sync_remote()
	if _both_acti:
		_both_acti = false
		if not _hand_shown:
			_sag_indir()


## Yalnız iki elli iş için çıkan sağ el aşağı iner, sonra gizlenir
func _sag_indir() -> void:
	if _instant() or not is_inside_tree():
		hand.visible = false
		return
	var tw := create_tween()
	_hand_tween = tw
	_goster_tw = tw
	tw.tween_property(hand, "position", _hand_base + Vector3(0, -0.4, 0), 0.25)
	tw.tween_callback(func() -> void:
		if not _hand_shown and _both_r == Vector3.INF and _sag_kip == "":
			hand.visible = false)


## İki elin gidebileceği kutu (kameranın yereli). Merdivende geniştir: ellerine bakan oyuncunun yumrukları iki basamağın
## arasında boşlukta kalıyor, yana sarkınca iki el tek elde birleşiyordu
const IKI_EL_KUTU := AABB(Vector3(-0.45, -0.42, -0.75), Vector3(0.9, 0.47, 0.45))
const IKI_EL_MERDIVEN := AABB(Vector3(-0.8, -0.85, -0.95), Vector3(1.6, 1.3, 0.75))      # tepede eller belin yanına iner
const EL_ERIM := Vector2(1.0, 1.16)   # merdivenin başı gözden bu kadar uzaklaşınca (m) el bırakır, yana iner: kol yetmeyince sırığın yanında boşluğu tutuyordu
const EL_YANDA := Vector3(0.32, -0.85, -0.3)      # bırakan elin yeri (sağ; kameranın yereli)
const EL_IZLE := 14.0                 # elin YENİ tuttuğu yere yetişme hızı (1/sn); tuttuğuyla birlikte gecikmesiz gider (tutan_el)
const EL_IZLE_MERDIVEN := 40.0        # merdivende uzanan el

## Yumruğun içindeki nokta (dünya): ip, halat buradan geçirilir. sol: sol el
func yumruk_yeri(sol: bool) -> Vector3:
	var h: Node3D = free_hand if sol else hand
	return h.global_transform * _yumruk(sol) if is_instance_valid(h) else camera.to_global(_both_l if sol else _both_r)


## Tutulan çubuğun yarıçapı (m; 0: ince sap, eski sıkı yumruk). Verilirse parmaklar çubuğu dışından sarar (HandRig.kavra)
var _cubuk_r := 0.0
var _sol_r := 0.0      # yalnız sol elin tuttuğu sapın yarıçapı (0: _cubuk_r geçerli)

func _yumruk(sol := false) -> Vector3:
	var yr := _sol_r if sol and _sol_r > 0.0 else _cubuk_r
	return HandRig.kavra_yeri(yr) if yr > 0.0 else YUMRUK


var _cubuk := [Vector3.ZERO, Vector3.ZERO]      # hold_both'a verilen çubuk yönleri: [sol, sağ]

## İki elin kameranın yerelindeki yeri: [sol, sağ] (INF: hedef silindi).
func _hold_both_points() -> Array:
	var l := _both_l
	var r := _both_r
	if _both_target != null:
		var tgt := _both_target.get_ref() as Node3D
		if tgt == null or not tgt.is_inside_tree():
			return [Vector3.INF, Vector3.INF]
		l = camera.to_local(tgt.to_global(_both_l))
		r = camera.to_local(tgt.to_global(_both_r))
		if _ladder_hands:
			_cubuk_r = Ladder.BASAMAK_R
		if _cubuk[0] != Vector3.ZERO and _cubuk[1] != Vector3.ZERO:
			var don := camera.global_basis.inverse() * tgt.global_basis
			free_eksen = (don * (_cubuk[0] as Vector3)).normalized()
			_sag_eksen = (don * (_cubuk[1] as Vector3)).normalized()
			var lt := l
			var rt := r
			for i in 4:
				l = lt - _sol_q(l, -20.0, 30.0, free_eksen) * _yumruk()
				r = rt - _sag_q(r, _sag_eksen) * _yumruk()
	var out: Array = []
	for q: Vector3 in [l, r]:
		# Ekranın alt yarısında, kolun uzanabileceği kutuda (el kameraya girmez, kadrajdan uçmaz)
		var kutu := IKI_EL_MERDIVEN if _ladder_hands else IKI_EL_KUTU
		var u := q.clamp(kutu.position, kutu.end)
		if _ladder_hands:
			u = u.lerp(Vector3(EL_YANDA.x * (-1.0 if out.is_empty() else 1.0), EL_YANDA.y, EL_YANDA.z), smoothstep(EL_ERIM.x, EL_ERIM.y, q.length()))
		out.append(u)
	free_hold = out[0]
	return out


## Sağ elin iki elli tutuştaki duruşu (yumruk ya da altına giren avuç)
func _sag_dur_q(pos: Vector3) -> Quaternion:
	if not _avuc_ust:
		return _sag_q(pos, _sag_eksen)
	return Quaternion(Basis.looking_at((pos - Vector3(0.2, -0.45, 0.12)).normalized(), Vector3.UP)) * AVUC_SAG


func _hold_both_tick(delta: float) -> void:
	var pts := _hold_both_points()
	if pts[1] == Vector3.INF:
		release_both()
		return
	tutan_el()
	if hand == null or not (_hand_shown or _both_acti) or (_hand_tween and _hand_tween.is_running()):
		return
	var w := clampf(delta * (EL_IZLE_MERDIVEN if _ladder_hands else EL_IZLE), 0.0, 1.0)
	hand.position = hand.position.lerp(pts[1], w)
	if (hand.position - Vector3(0.2, -0.45, 0.12)).length() > 0.01:        # sağ omuz (FREE_SHOULDER'ın aynası)
		_kol_don(hand, _sag_dur_q(hand.position), w)
	if rig and rig.palm and _cubuk_r > 0.0:
		rig.kavra(_cubuk_r)
	elif rig and rig.palm:
		rig.curl(DAYAN_KIVRIM if _avuc_duz else (-85.0 if not _avuc_ust else -22.0))

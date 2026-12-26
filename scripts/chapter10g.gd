extends Node3D
## Bölüm 10G — Galata (Tolga · 25 Nisan 1453). CHAPTERS Bölüm 10, STORY_BRANCHES Son 7.
##
## 9.3'te Çandarlı'nın mühürlü mektubu Galata'ya götürülüyor: "Ceneviz tüccarı Lomellino'yu bul."
## Galata tarafsızdır; herkes iki tarafa da mal satar. Herkes Tolga'yı başka birine yollar:
##   balıkçı → şarapçı → noter → "Bu mektup Venedik kaptanına gider, gemi çan çalınca kalkar!"
## Noterden sonra ⏱ gemi çanı: iskeleye yetiş.
##   İskelede: ⏱ "Gemiye bin" → 10G.1 Venedik'e Elçi (W6): gemi Haliç'ten çıkarken burunda Fatih,
##             Tolga'yla göz göze gelir, başını hafifçe eğer. Bölüm 11 atlanır (Nihat izini kaybeder).
##             "Mektubu Fatih'e götür" → 10G.2 (Merak +1, dürüstlük) → 11 → 12
##   Gemi kaçırılırsa mektup yine Fatih'e gider (10G.2).
##   --autotest[=fatih|late|next]   (varsayılan: 10G.1)

const BELL_TIME := 20.0          # sahibinin kararı: koşturan süre (45 sn'de kimse koşmuyordu)
const Serbest := preload("res://scripts/ui/serbest_soz.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
const SPEAKERS := {"fishmonger": "SPK_FISHMONGER", "wine": "SPK_WINE", "notary": "SPK_NOTARY", "double": "SPK_DOUBLE",
	"captain": "SPK_CAPTAIN"}

var galata: Galata
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _busy := false
var _step := 0                  # 0 balıkçı, 1 şarapçı, 2 noter, 3 kaptan
var _bell := -1.0
var _sailing := false
var _yolcu := false             # gemi giderken oyuncu güvertede
var _yol_t := 0.0
var _bak_f := false             # güverteden Fatih'e bakış: gemi geçerken yumuşakça izler
var _can_t := 0.0
var _talked: Dictionary = {}


func _ready() -> void:
	GameState.snapshot(10)
	(GameState.flags.get("alinan", {}) as Dictionary).erase("wine")      # yeniden oynanınca eski alışveriş sayılmasın
	_apply_autotest_setup()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	galata = Galata.new()
	galata.rowboat = true      # Tolga'nın teşekkür ettiği kayık ve kürekçi (yalnız bu bölümde)
	add_child(galata)
	preload("res://scripts/level/galata_rihtim.gd").kur(galata)      # rıhtımın kıyısı boştu: ağ, denk, halat, sepet, martı
	for id in galata.npcs:
		(galata.npcs[id] as Person).look_target = player
	_tayfa()
	_halat_kur()
	_ip_kur()
	_can_kur()
	_kayikci_hazirla()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	GameState.chapter_outcomes[9] = "9.3"
	GameState.chapter_outcomes[6] = "6a.4"
	GameState.flags["letter_route"] = "galata"


## Şarapçıyla pazarlıkta anlaşıldıysa fıçı iskeleye iner: kaptan yükü beklerken Tolga'ya birkaç saniye kazandırır
func _sarap_payi() -> float:
	return 8.0 if (GameState.flags.get("alinan", {}) as Dictionary).has("wine") else 0.0


## Fıçı, oyuncu noterle konuşurken denklerin yanına taşınır (çan çalınca gözünün önünden yok olup kaptanın bacaklarında beliriyordu)
var _fici: Node3D

func _sarap_tasi() -> void:
	if _sarap_payi() <= 0.0:
		return
	var s: Vector3 = galata.npcs["wine"].global_position
	var b: Vector3 = galata.npcs["double"].global_position
	for n in get_tree().get_nodes_in_group("alinan_mal"):
		# Yalnız şarap: barutçudan alınan fıçı alındığı yerde kalır (ikisi iskelede iç içe duruyordu)
		if n is Node3D and (n as Node3D).global_position.distance_to(player.global_position) > 5.0 \
				and (n as Node3D).global_position.distance_to(s) < (n as Node3D).global_position.distance_to(b):
			_fici = n
			_fici.global_position = Vector3(13.6, 0.0, 0.2)
			return


func _process(delta: float) -> void:
	# Çan sayacı yalnız oyuncu serbestken işler (barutçuyla konuşurken 45 sn'nin 15'i gidiyordu)
	# Pazarlık oyunu açıkken de beklenir: süre oyunun arkasında dolup kaçırma sahnesini başlatıyordu
	if _bell >= 0.0 and phase == "free" and not _busy and not player.frozen:
		_bell -= delta
		_can_t -= delta
		if _can_t <= 0.0:      # kaptan el eder, halat ve gövde gıcırdar. Çan arada çalmaz: "ikinci kez çalınca kalkıyoruz"
			_can_t = 5.0 if _bell > 9.0 else 2.6
			var k: Person = galata.npcs["captain"]
			Audio.sfx_at("wood_creak", k, -2.0, 0.85)
			k.emote("wave")
		hud.set_chase(tr("UI_CH10G_BELL") % maxi(0, int(ceil(_bell))), clampf(1.0 - _bell / BELL_TIME, 0.0, 1.0))
		if _bell <= 0.0:
			_bell = -1.0
			hud.set_chase("", 0.0)
			_missed()
	if _sailing:
		_gemi_yuru(delta)
	if _bak_f:
		var h: Vector3 = galata.fatih.global_position + Vector3(0, 1.6, 0)
		var e := player.camera.global_position
		var on := -player.camera.global_basis.z
		player.face(e + on.lerp((h - e).normalized(), 1.0 - exp(-3.5 * delta)).normalized() * 10.0)


## Rota: rıhtımdan açılır, demirli neflerin önünden Haliç'in ağzındaki burna; zincire varmadan ağırlaşıp durur (Bölüm 13:
## "Zincire kadar gitti, döndü"). Başı gidişine döner; güvertedeki oyuncu gemiyle taşınır, güvertenin dışına çıkamaz
const DURAK_X := 146.0
var _bagli := false             # halatlar çözülmeden gemi kımıldamaz
func _rota_z(x: float) -> float:
	# Kıyı iskelelerinin (GalataView._rihtim) ucu x 75'te z 10'a, x 112 ve 150'de z 23'e uzanır: gemi ikisinin içinden geçiyordu.
	# Fatih'in önünden yakın geçer, sonra iskele ile demirli iki nefin (82, 29 ve 133, 27) arasından açık Haliç'e döner
	return lerpf(7.0, 14.0, smoothstep(19.0, 60.0, x)) + 44.0 * smoothstep(88.0, 146.0, x)


## Burun dünyanın kıyı yamacının altında kalıyordu: Fatih ile muhafızları 3,5 m toprağa gömülüydü, ne gemiden ne kıyıdan
## görünüyorlardı. Üçü de suya bakan yamaca, toprağın kendi yüksekliğine çıkar; gemiden göz göze gelinir
const F_GEMI := 97.0       # gemi geçerken: burnun su kenarındaki batı ucu
const F_TESLIM := 106.0    # mektup teslimi: burnun içi (oyuncu yamaçtan yürüyerek gelir)
var _f_yer := Galata.FATIH_POINT
func _zemin(p: Vector3) -> float:
	var z := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
		galata.to_global(Vector3(p.x, 30.0, p.z)), galata.to_global(Vector3(p.x, -8.0, p.z)), 1, [player.get_rid()]))
	var y: float = galata.to_local(z["position"]).y if not z.is_empty() else p.y
	# Dünyanın zemini karelere yayılarak katılaşır (WorldWalk): görünen yüzeyin kendisi de sorulur
	var bolge := World1453.region("galata")
	var d := bolge * p
	return maxf(y, (bolge.affine_inverse() * Vector3(d.x, HornWorld.north_surf(d.x, d.z), d.z)).y)


func _fatih_yerine(x: float) -> void:
	for i in 2:
		await get_tree().physics_frame
	var y := Vector3(x, 0, Galata.FATIH_POINT.z)
	var k := 12.0
	while k >= 0.0:      # sudan karaya doğru, sudan bir buçuk metre yüksek ilk yer
		if _zemin(y + Vector3(0, 0, k)) >= Galata.WATER_Y + 1.6:
			y.z += k
			break
		k -= 0.5
	_f_yer = Vector3(y.x, _zemin(y), y.z)
	galata.fatih.position = _f_yer + Vector3(0, -0.04, 0)
	for i in galata.fatih_guards.size():
		_muhafiz_yeri(galata.fatih_guards[i], Vector3(-1.6 if i == 0 else 1.6, 0, -0.8))


## "Kırmızı kaftan": modelin dokusunda kırmızı zeminin üstünü sık altın sırma kaplıyor, iki adım öteden kaftan turuncu görünüyordu.
## Zemin koyu kırmızıya boyanır, sırma kısılır; kenar bordürü, ten, kürk ve sarık olduğu gibi kalır. Ekran kartı bir kez boyar
const KAFTAN_SH := """shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D doku : filter_linear_mipmap, repeat_disable;
float doygun(vec3 c) { float u = max(c.r, max(c.g, c.b)); return (u - min(c.r, min(c.g, c.b))) / max(u, 0.001); }
float kumas(vec3 c) {
	return smoothstep(0.56, 0.66, doygun(c)) * (1.0 - smoothstep(0.60, 0.68, c.g / max(c.r, 0.001))) * smoothstep(0.32, 0.42, c.r);
}
void fragment() {
	vec3 c = textureLod(doku, UV, 0.0).rgb;
	float gr = c.g / max(c.r, 0.001);
	float s = doygun(c);
	float zemin = (1.0 - smoothstep(0.42, 0.52, gr)) * smoothstep(0.66, 0.76, s) * smoothstep(0.30, 0.42, c.r);
	float m = max(max(kumas(textureLod(doku, UV, 4.0).rgb), kumas(textureLod(doku, UV, 6.0).rgb)), zemin);
	m *= smoothstep(0.45, 0.6, s) * smoothstep(0.12, 0.25, c.r) * (1.0 - smoothstep(0.85, 1.0, gr));
	float sirma = smoothstep(0.42, 0.66, gr) * 0.5;
	vec3 kirmizi = vec3(0.533 * (0.35 + 1.01 * c.r), 0.0645 * (0.4 + 1.3 * c.r), 0.0731 * (0.4 + 1.3 * c.r));
	COLOR = vec4(mix(c, mix(kirmizi, c * vec3(0.8, 0.6, 0.5), sirma), m), 1.0);
}
"""
var _kaftan_eski: Array = []      # [malzeme, özellik, eski doku]: malzeme bölümler arasında ortak, çıkarken geri verilir

func _kaftan_boya() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var yer: Array = []
	var src: Texture2D = null
	for i in 80:      # model geç yüklenebilir
		for n: Node in galata.fatih.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null or not mi.has_meta("gderi"):
				continue
			for k in mi.mesh.get_surface_count():
				var m := mi.get_active_material(k)
				for ad: String in ["albedo_texture", "emission_texture", "shader_parameter/texture_albedo", "shader_parameter/texture_emission"]:
					var t := m.get(ad) as Texture2D if m else null
					if t and t.resource_path.get_file().begins_with("fatih_Color"):
						src = t
						yer.append([m, ad, t])
		if src:
			break
		await get_tree().create_timer(0.5, false).timeout
	if src == null:
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(src.get_size())
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := ColorRect.new()
	r.size = src.get_size()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = KAFTAN_SH
	sm.set_shader_parameter("doku", src)
	r.material = sm
	vp.add_child(r)
	add_child(vp)
	for i in 2:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	vp.queue_free()
	if im == null or im.is_empty():
		return
	im.generate_mipmaps()
	var yeni := ImageTexture.create_from_image(im)
	for y: Array in yer:
		(y[0] as Material).set(y[1], yeni)
	_kaftan_eski = yer


func _exit_tree() -> void:
	for y: Array in _kaftan_eski:
		if y[0]:
			(y[0] as Material).set(y[1], y[2])


func _muhafiz_yeri(m: Node3D, fark: Vector3) -> void:
	var p := _f_yer + fark
	m.position = Vector3(p.x, _zemin(p) - 0.04, p.z)


func _gemi_yuru(delta: float) -> void:
	var s: Node3D = galata.ship
	if not _bagli:
		_yol_t += delta
	# Burnun önünde ağırlaşır: bakışma tam karşısında olur (32 m öteden başlıyor, selam 17 m'de veriliyordu)
	var agir := lerpf(0.32, 1.0, clampf((absf(_f_yer.x - player.global_position.x) - 4.0) / 14.0, 0.0, 1.0)) if _yolcu else 1.0
	var egim := _rota_z(s.position.x + 0.5) - _rota_z(s.position.x - 0.5)
	var x := s.position.x + (0.0 if _bagli else 3.4 / sqrt(1.0 + egim * egim)) * agir * clampf(_yol_t / 3.0, 0.15, 1.0) * clampf((DURAK_X - s.position.x) / 14.0, 0.0, 1.0) * delta
	var lp := s.to_local(player.global_position)
	var yaw := s.rotation.y
	# Yol alırken hafifçe inip kalkar ve yatar (bağlıyken durgun: iskele tahtası bordaya oturur)
	var sal := 0.0 if _bagli else smoothstep(1.0, 6.0, _yol_t)
	s.position = Vector3(x, Galata.WATER_Y + 0.05 * sin(_yol_t * 1.05) * sal, _rota_z(x))
	s.rotation.y = -(PI / 2.0 + atan2(_rota_z(x + 0.5) - _rota_z(x - 0.5), 1.0))
	s.rotation.z = 0.011 * sin(_yol_t * 0.78) * sal
	if _yolcu:
		player.global_position = s.to_global(Vector3(clampf(lp.x, -1.25, 1.25), 2.5, clampf(lp.z, -7.9, 4.6)))
		player.rotation.y += s.rotation.y - yaw


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


func _wait(sec: float) -> void:
	await get_tree().create_timer(_d(sec), false).timeout      # duraklatmada beklemez


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH10G_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH10G_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	await _fatih_yerine(F_GEMI)
	_kaftan_boya()
	player.global_position = Galata.SPAWN + Vector3(0, 0.1, 0)
	# Teşekkür kayıkçıya: rıhtımın önündeki kayığa dönük açılır (yayma P2: kayıkçı oyuncunun arkasında kalıyordu)
	player.face(Vector3(Galata.SPAWN.x + 3.0, Galata.WATER_Y + 0.9, 2.8))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	if "chickpeas" in GameState.bag:
		player.show_prop("chickpeas", 3.2)      # "Bahşiş olarak... leblebi": uzattığı elde görünür
	_kayikci_istemez()
	await _t("D10G_T_01" if "chickpeas" in GameState.bag else "D10G_T_01_CARD")
	if GameState.autotest:
		player.face(Vector3(0, 1.6, -6.0))
		await _t("D10G_T_02")
	phase = "free"
	Lore.scatter(self, "10g")
	# Serbest dolaşma: duvara, çatıya tırmanılır (kule meydanı ve sokaklar, liman); gemiye binince ya da kaçırınca kapanır
	player.enable_climb([Rect2(-48.0, -76.0, 84.0, 84.0)])
	player.frozen = false
	_update_objective()
	if GameState.autotest:
		await _auto()
	else:
		hud.say_chain([["SPK_TOLGA", "D10G_T_02"]])      # rıhtımda yürürken
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _end_chapter()


func _update_objective() -> void:
	var who: String = ["fishmonger", "wine", "notary", "captain"][clampi(_step, 0, 3)]
	hud.set_objective(tr("UI_OBJ10G_%d" % _step), galata.npcs.get(who))


# ---------------------------------------------------------------- sokak

func _talk(id: String) -> void:
	if _busy or phase != "free":
		return
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	if id == "captain" and _step >= 3 and hud.chain_busy():      # koşup vardı: noterin yarım kalan sözü bırakılır
		hud.zincir_birak()
		while hud.chain_busy():
			await get_tree().process_frame
	var p: Person = galata.npcs[id]
	if not GameState.autotest:
		await galata.tezgah_onu(player, p)
	player.face(p.global_position + Vector3(0, 1.5, 0))
	var spk: String = SPEAKERS[id]
	match id:
		"fishmonger":
			if _step == 0:
				await Serbest.soyle(self, p, [[spk, "D10G_F_1"], ["SPK_TOLGA", "D10G_T_F_2"], [spk, "D10G_F_3"]])
				_step = 1
			else:
				await _say(spk, "D10G_F_AGAIN")
		"wine":
			if _step == 1:
				await _say(spk, "D10G_W_1")
				var c := await hud.choose(["UI_CH10G_W_BUY", "UI_CH10G_W_INSURE", "UI_CH10G_W_ASK"], 0.0, 1)
				if c == 1 and not Handover.instant():
					p.look_target = _ficilar()      # "Fıçılarınızı": şarapçı dönüp fıçılarını gösterir
					p.emote("point")
				await _t("D10G_T_W_%d" % (maxi(c, 0) + 1))
				p.look_target = player
				if c == 0 and not Handover.instant():      # "parasını ödedin": kese şarapçının eline geçer
					Audio.sfx("tea_stir", -12.0, 1.7)
					await Handover.pass_to(self, player, p, load("res://scripts/ui/pazarlik_sonu.gd").call("_kese"))
					Handover.release(p)
					_kadeh_ver(p)
				await Serbest.soyle(self, p, [[spk, "D10G_W_R%d" % (maxi(c, 0) + 1)], [spk, "D10G_W_2"]])
				_step = 2
			elif _step == 0:
				await _say(spk, "D10G_W_EARLY")
			else:
				await _say(spk, "D10G_W_AGAIN")
		"notary":
			if _step == 2:
				if not GameState.autotest:
					await _noter(p, spk)      # çan çalınca oyuncuyu kendi bırakır, sonrasına dokunulmaz
					return
				player.show_prop("letter", 3.0)
				await _say(spk, "D10G_N_1")
				await _t("D10G_T_N_2")
				await _say(spk, "D10G_N_3")
				await _t("D10G_T_N_4")
				await _say(spk, "D10G_N_5")
				_can_basla()
			elif _step < 2:
				await _say(spk, "D10G_N_EARLY")
			else:
				await _say(spk, "D10G_N_AGAIN")
		"double":
			if not _talked.has(id):
				await Serbest.soyle(self, p, [[spk, "D10G_D_1"], ["SPK_TOLGA", "D10G_T_D_2"], [spk, "D10G_D_3"]])
			else:
				await _say(spk, "D10G_D_AGAIN" if GameState.flags.get("has_kaftan", false) else "D10G_D_AGAIN_NOKAFTAN")
		"captain":
			if _step < 3:
				await _say(spk, "D10G_C_EARLY")
			else:
				await _gangway()
	_talked[id] = true
	if phase == "free":
		_update_objective()
		Lore.scatter(self, "10g")
		player.frozen = false
	_busy = false


## "(Mührü inceler)": mektup noterin eline geçer, "Venedik içindir" deyince geri verir; oyuncu bu sırada serbesttir.
## "Çan... (Çan çalar) ...şimdi çaldı. Koş": hedef, sayaç ve kaptanla konuşma çanın çaldığı an başlar (hedef "koş" derken dokuz saniye
## kaptanla konuşulamıyor, süre ondan sonra işliyordu)
func _noter(p: Person, spk: String) -> void:
	_sarap_tasi()
	await Handover.pass_to(self, player, p, Handover.letter_model(), true)
	player.frozen = false
	await hud.soz_akisi([[spk, "D10G_N_1"], ["SPK_TOLGA", "D10G_T_N_2"], [spk, "D10G_N_3"]], {"konusan": p, "menzil": 4.5})
	if player.global_position.distance_to(p.global_position) > 2.6:
		await Stage.walk_player(player, p.global_position, 1.8, p.global_position + Vector3(0, 1.5, 0), 3.0)
	player.frozen = true
	await Handover.take_from(self, player, p, Handover.letter_model(), "letter", 1.4)
	player.frozen = false
	await hud.soz_akisi([["SPK_TOLGA", "D10G_T_N_4"]])
	_talked["notary"] = true
	hud.soz_akisi([[spk, "D10G_N_5"]])
	await get_tree().process_frame
	while hud.line_open:
		var d: Array = hud.ses_durum()
		if float(d[2]) > 0.0 and float(d[1]) > float(d[2]) * 0.72:
			break
		await get_tree().process_frame
	_can_basla()
	_update_objective()
	Lore.scatter(self, "10g")
	_busy = false
	player.odak_yenile()


func _can_basla() -> void:
	_can_cal()
	_step = 3
	_bell = BELL_TIME + _sarap_payi()
	_can_t = 4.0
	if is_instance_valid(_fici) and not Stage.fast():      # kaptan gelen fıçıya bakar: yük daha alınacak
		var k: Person = galata.npcs["captain"]
		k.look_target = _fici
		await get_tree().create_timer(5.0, false).timeout
		if is_instance_valid(k):
			k.look_target = player


## İskele başındaki gemi çanı: ağaç direkte küçük tunç çan (kilise çanı yönsüz çalıyordu, iskelede çan yoktu)
var _can: Node3D
var _can_ses: AudioStreamPlayer3D

func _can_kur() -> void:
	var y := Vector3(14.5, 0, 0.78)
	Mutfak.direkler(self, [[y, y + Vector3(0, 2.05, 0), 0.06], [y + Vector3(0, 1.93, 0.05), y + Vector3(0, 1.93, -0.42), 0.038], [y + Vector3(0, 1.62, 0.0), y + Vector3(0, 1.9, -0.24), 0.026]],
		Color("5e4630"), 44)
	Mutfak.kati(self, Vector3(0.16, 2.0, 0.16), y + Vector3(0, 1.0, 0))
	_can = Node3D.new()
	add_child(_can)
	_can.position = y + Vector3(0, 1.88, -0.34)
	var o := Ofis.new()
	var tunc := Color("9a7436")
	o.torna(Transform3D(Basis.IDENTITY, Vector3(0, -0.27, 0)), [[0.098, 0.0], [0.103, 0.010], [0.086, 0.040], [0.070, 0.095], [0.064, 0.150], [0.050, 0.185], [0.020, 0.200], [0.016, 0.235], [0.001, 0.240]], tunc, 26, "metal")
	o.torna(Transform3D(Basis.IDENTITY, Vector3(0, -0.262, 0)), [[0.094, 0.0], [0.070, 0.05], [0.001, 0.06]], Color("2c2114"), 20)
	o.boru(Vector3(0, -0.06, 0), Vector3(0.0, -0.285, 0), 0.007, Color("3a3632"), "metal", 7)
	o.torna(Transform3D(Basis.IDENTITY, Vector3(0, -0.305, 0)), [[0.001, 0.0], [0.020, 0.010], [0.021, 0.024], [0.001, 0.034]], Color("3a3632"), 12, "metal")
	o.kur(_can)
	Stage.rope(_can, Vector3(0, -0.30, 0), Vector3(0.015, -0.62, 0.0), 0.0, 0.007, Color("a08256"))
	_can_ses = AudioStreamPlayer3D.new()
	_can_ses.stream = Audio._load(Audio.SFX_DIR + "church_bell.ogg", false)
	_can_ses.pitch_scale = 1.35
	_can_ses.unit_size = 14.0
	_can_ses.max_distance = 140.0
	_can_ses.bus = "SFX"
	_can.add_child(_can_ses)


func _can_cal() -> void:
	_can_ses.play()
	var tw := _can.create_tween()
	for k in 5:
		tw.tween_property(_can, "rotation:x", (0.34 - k * 0.07) * (1.0 if k % 2 == 0 else -1.0), 0.28).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_can, "rotation:x", 0.0, 0.25).set_trans(Tween.TRANS_SINE)


## Şarapçının fıçıları (tezgâhının solundaki yığın): bakış için
func _ficilar() -> Node3D:
	var n := get_node_or_null("FiciBakis") as Node3D
	if n == null:
		n = Node3D.new()
		n.name = "FiciBakis"
		add_child(n)
		n.position = Galata.WINE + Vector3(-2.2, 0.9, -0.9)
	return n


## Parası ödenen kadeh gelir: şarapçının elinden Tolga'nın sol eline, bir yudumluk durur (kese veriliyor, karşılığı gelmiyordu)
func _kadeh_ver(p: Person) -> void:
	var kd := Node3D.new()
	kd.name = "Kadeh"
	var b: RefCounted = Mutfak.Boya.new()
	Mutfak.kase(b, Vector3(0, -0.035, 0), 0.0, 0.82)
	b.kur(kd, "Kase")
	var sr := Props.cyl(kd, 0.060, 0.003, Vector3(0, 0.0, 0), Color("4a1018"), Vector3.ZERO, 18)
	sr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Props.strip_outlines(kd)
	p.rig.hold_item(kd, false, false)
	await get_tree().create_timer(0.5, false).timeout
	p._uzat(player.camera.global_transform * Vector3(-0.1, -0.2, -0.8), Person.DEVIR_UZAN)
	await get_tree().create_timer(Person.DEVIR_UZAN, false).timeout
	if not is_instance_valid(kd) or not is_instance_valid(p):
		return
	kd.reparent(player.camera)
	p.rig.release_item()
	if p._devir_veren:
		p._el_karis_bas(Person.DEVIR_BIRAK)
		p._uzat_birak(Person.DEVIR_BIRAK, true)
	var yer := Vector3(-0.21, -0.16, -0.50)
	var tw := kd.create_tween().set_parallel()
	tw.tween_property(kd, "position", yer, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(kd, "quaternion", Quaternion.IDENTITY, 0.4).set_trans(Tween.TRANS_SINE)
	player.sol_tut(yer + Vector3(0, -0.01, 0), Vector3.UP)
	await get_tree().create_timer(4.0, false).timeout
	if is_instance_valid(kd):
		kd.queue_free()
	player.free_hold = Vector3.INF


## Kayıkçı bahşişi istemez: küreği bırakmış, kayıkta rıhtıma dönük durur, başını iki yana sallar (Tolga ensesine konuşuyordu)
var _kayikci: Person

func _kayikci_hazirla() -> void:
	for n in galata.find_children("*", "Node3D", true, false):
		if n is Person and (n as Person).activity == "row":
			_kayikci = n
	if _kayikci == null:
		return
	var kayik := _kayikci.get_parent() as Node3D
	var kurek: Array[Node3D] = []
	for g in _kayikci.find_children("*", "", true, false) + kayik.get_children():
		if g is OarGrip:
			for e: Dictionary in (g as OarGrip).oars:
				kurek.append(e["node"])
			g.queue_free()
	for k in kurek:
		OarGrip.rest(k, Galata.WATER_Y)
	_kayikci.set_activity("")      # ayakta: oturunca rıhtım kenarı başından aşağısını örtüyordu
	var d := Galata.SPAWN - (kayik.position + _kayikci.position)
	_kayikci.rotation.y = atan2(d.x, d.z)
	_kayikci.look_target = player


func _kayikci_istemez() -> void:
	if _kayikci == null or Stage.fast():
		return
	await get_tree().process_frame
	while hud.line_open:      # "...leblebi kabul ediyor musunuz?" ile "Etmiyorsunuz" arasında
		var d: Array = hud.ses_durum()
		if float(d[2]) > 0.0 and float(d[1]) > float(d[2]) * 0.62:
			break
		await get_tree().process_frame
	var rg := _kayikci.rig
	if rg == null or rg.head == null:
		return
	rg.lock += 1
	rg.emote_govde += 1
	var y0 := rg.head.rotation.y
	var tw := _kayikci.create_tween().set_trans(Tween.TRANS_SINE)
	for a: float in [0.42, -0.42, 0.36, -0.30, 0.0]:
		tw.tween_property(rg.head, "rotation:y", y0 + a, 0.24)
	await tw.finished
	rg.lock -= 1
	rg.emote_govde -= 1


## Gemide üç denizci: başta gözcü, direğin dibinde halatçı (elinde kangal), kıçta dümenci (yekede). İşsiz ayakta duruyorlardı
func _tayfa() -> void:
	for q: Array in [[Vector3(0.75, 2.41, -7.5), 2.6, "", "none"], [Vector3(0.95, 2.41, 0.4), -1.2, "", "none"], [Vector3(0.50, 2.41, 7.05), PI + 0.45, "", "none"]]:
		var p := Person.new({"coat": [Color("3a5a6a"), Color("6a4a3a"), Color("4a5a3a")][_gemici.size()], "pants": Color("3a3a3a"), "hat": q[3], "mustache": _gemici.size() != 1})
		p.set_meta("gderi_tip", "venedik_denizci")
		p.set_meta("gderi_tohum", _gemici.size() * 7 + 1)
		p.position = q[0]
		p.rotation.y = q[1]
		galata.ship.add_child(p)
		_gemici.append(p)
	Mutfak.kati(galata.ship, Vector3(0.44, 2.2, 0.44), Vector3(0, 3.5, -1.0))      # direk
	# Yeke: dümen palasının başından güverteye uzanan kol; dümencinin iki eli üstünde
	Mutfak.direkler(galata.ship, [[Vector3(0.0, 3.46, 9.1), Vector3(0.06, 3.38, 6.45), 0.042]], Color("6a4c30"), 12)
	var d := _gemici[2]
	Stage.grip_hold(d, galata.ship, [Vector3(0.063, 3.385, 6.62), Vector3(0.056, 3.395, 6.92)], -1.0, 0.0, {"eksen": Vector3(0.02, 0.03, 1.0), "r": 0.04})
	_kangal(_gemici[1])


## Denizcinin iki elinde kendir kangalı (17'deki gibi)
func _kangal(g: Person) -> void:
	var h := Node3D.new()
	h.name = "Kangal"
	h.position = Vector3(0, 1.02, 0.34)
	h.rotation = Vector3(-0.35, 0, 0)
	g.add_child(h)
	if EsyaModel.k38_el(h, "halat_kangali") == null:
		h.queue_free()
		return
	Stage.grip_hold(g, h, [Vector3(-0.186, 0.02, 0), Vector3(0.186, 0.02, 0)], -1.0, 0.0, {"eksen": Vector3.UP, "r": 0.028})


## Gemiyi rıhtıma bağlayan iki halat: baştan x 32'deki, kıçtan x 8'deki babaya. [halat, gemideki uç, babadaki uç]
var _halat: Array = []

func _halat_kur() -> void:
	for q: Array in [[Vector3(26.6, 1.80, 5.92), Vector3(32.0, 0.42, 0.9)], [Vector3(11.9, 1.92, 5.35), Vector3(8.0, 0.42, 0.9)]]:
		_halat.append([Stage.rope(self, q[0], q[1], 0.32, 0.026), q[0], q[1]])
		Stage.rope_wrap(self, (q[1] as Vector3) * Vector3(1, 0, 1), 0.215, 0.34, 0.48, 2.5)


## İskele tahtasının ağzı kaptan izin verene dek iple kapalı: konuşmadan güverteye çıkan oyuncu, çan süresi dolunca giden geminin
## üstünde kalıyordu
const IP_A := Vector3(16.12, 0.86, 0.12)
const IP_B := Vector3(17.92, 0.86, 0.12)
var _ip: MeshInstance3D
var _ip_kati: Node3D

func _ip_kur() -> void:
	Mutfak.direkler(self, [[Vector3(IP_A.x, -0.05, IP_A.z), Vector3(IP_A.x, 0.98, IP_A.z), 0.05], [Vector3(IP_B.x, -0.05, IP_B.z), Vector3(IP_B.x, 0.98, IP_B.z), 0.05]], Color("6a5038"), 1453)
	Stage.rope_wrap(self, Vector3(IP_A.x, 0, IP_A.z), 0.058, 0.80, 0.90, 2.5)
	_ip = Stage.rope(self, IP_A, IP_B, 0.10, 0.018)
	_ip_kati = Mutfak.kati(self, Vector3(1.9, 1.05, 1.2), Vector3(17.02, 0.52, 0.72))      # tahtanın alçak yanlarından da çıkılmaz


## İpin bir ucu çözülür, direğin dibine düşer
func _ip_ac() -> void:
	if not is_instance_valid(_ip_kati):
		return
	_ip_kati.queue_free()
	Audio.sfx("cloth", -12.0, 0.8)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var u := IP_B.lerp(IP_A + Vector3(0.34, -0.83, 0.05), smoothstep(0.0, 1.0, t))
		u.y -= 0.12 * sin(t * PI)
		Stage.rope_to(_ip, Stage.sag_points(IP_A, u, lerpf(0.10, 0.02, t), 8)), 0.0, 1.0, _d(0.7))


## Halatlar babadan kurtulur, ucu suya düşer, denizciler gemiye çeker
func _halat_coz(sn: float) -> void:
	Audio.sfx("wood_creak", -6.0, 0.8)
	for i in 2:
		var g := _gemici[0 if i == 0 else 1]
		if i == 0:
			g.set_activity("haul")
	var cek := func(t: float) -> void:
		for h: Array in _halat:
			var a: Vector3 = h[1]
			var b: Vector3 = h[2]
			var u := a + Vector3(0, -0.9 * (1.0 - smoothstep(0.7, 1.0, t)), 0)
			var p := b.lerp(u, smoothstep(0.12, 1.0, t))
			p.y = minf(p.y, lerpf(b.y, Galata.WATER_Y + 0.05, smoothstep(0.0, 0.25, t)) + maxf(0.0, t - 0.55) * 4.5)
			Stage.rope_to(h[0], Stage.sag_points(a, p, lerpf(0.32, 0.12, t), 8))
	var tw := create_tween()
	tw.tween_method(cek, 0.0, 1.0, sn)
	get_tree().create_timer(sn * 0.2, false).timeout.connect(Audio.sfx.bind("splash", -12.0, 1.1))
	await tw.finished
	for h: Array in _halat:
		(h[0] as Node3D).visible = false
	_gemici[0].set_activity("")


var _gemici: Array[Person] = []
func _kaptan_gemide() -> void:
	var k: Person = galata.npcs["captain"]
	k.reparent(galata.ship)
	k.position = Vector3(-0.7, 2.41, 3.4)
	k.look_target = player


## İskelede: gemiye bin (10G.1) ya da mektubu Fatih'e götür (10G.2).
func _gangway() -> void:
	player.disable_climb()
	_bell = -1.0
	hud.set_chase("", 0.0)
	hud.set_objective("")      # "iskeleye koş" hedefi gemide ya da mektup sahnesinde kalmasın
	var cap: String = SPEAKERS["captain"]
	player.show_prop("letter", 3.0)      # "Çandarlı'nın mührü!": mektup Tolga'nın elinde
	await Serbest.soyle(self, galata.npcs["captain"], [[cap, "D10G_C_1"], ["SPK_TOLGA", "D10G_T_C_2"], [cap, "D10G_C_3"]])
	var pick := 1 if GameState.autotest_variant == "fatih" else 0
	var c := await hud.choose(["UI_CH10G_BOARD", "UI_CH10G_TO_FATIH"], 10.0, pick)
	if c < 0:      # süreli kararlar açıkken süre doldu: gemi beklemez (kendiliğinden biniliyordu)
		phase = "missed"
		player.frozen = GameState.autotest
		await _kacti()
		return
	if c == 1:
		player.show_prop("letter", 2.5)
		await _t("D10G_T_TO_FATIH")
		await _say(cap, "D10G_C_TO_FATIH")
		await _to_fatih()
		return
	phase = "sailing"
	await _sail()


func _missed() -> void:
	# Çan sayacı konuşma sırasında da bitebilir: konuşma bitene kadar beklenir (yoksa kayıp sessizce iptal olur)
	while _busy:
		await get_tree().process_frame
	if phase != "free":
		return
	phase = "missed"
	hud.set_objective("")         # "iskeleye koş" kalmıyordu
	await _kacti()


## Gemi kaçar: kaptan iskeleden çıkar, tahta çekilir, halatlar çözülür, gemi Haliç'in ağzına yol alır. Oyuncu serbesttir, rıhtıma
## koşar; kaptanın sözü gemiyi gördüğünde gelir (olduğu yerde donuyor, gemi bir evin arkasındayken bağırılıyordu)
func _kacti() -> void:
	_pazar_kapat()
	_can_cal()
	var k: Person = galata.npcs["captain"]
	if Stage.fast():
		player.face(galata.ship.global_position + Vector3(0, 3.0, 0))
		_kaptan_gemide()
		await _t("D10G_T_MISSED")
	else:
		var esik := Mutfak.kati(self, Vector3(1.6, 1.6, 0.3), Vector3(17.0, 0.8, 0.1))      # tahta çekilirken üstüne çıkılmasın
		_ip_ac()
		hud.say_chain([["SPK_TOLGA", "D10G_T_MISSED"]])
		await _kaptan_biner(2.7)
		await _halat_coz(1.6)
		esik.queue_free()
	galata.iskele_al(_d(1.8))
	await _wait(1.0)
	_yol_t = 0.0
	_sailing = true
	var t := 0.0
	while not Stage.fast() and t < 13.0 and (hud.chain_busy() or not _gemi_gorunur()):
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	await _say("SPK_CAPTAIN", "D10G_C_MISSED")
	await _t("D10G_T_MISSED_2")
	await _to_fatih()


## Pazarlık noktaları kapanır: gemi kaçarken açılan oyun, sahne burna geçtikten sonra bitiyordu
func _pazar_kapat() -> void:
	for b: Node in get_tree().get_nodes_in_group("interact_govde"):
		if str(b.get_meta("interact_id", "")).begins_with("mg:") and is_ancestor_of(b) and b is StaticBody3D:
			(b as StaticBody3D).collision_layer = 0


## Oyuncu gemiyi görüyor mu: bakışına yakın ve arada ev, duvar yok
func _gemi_gorunur() -> bool:
	var g := player.camera.global_position
	var h: Vector3 = galata.ship.global_position + Vector3(0, 4.2, 0)
	if rad_to_deg((-player.camera.global_basis.z).angle_to((h - g).normalized())) > 34.0:
		return false
	var v := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g, h, 1, [player.get_rid()]))
	return v.is_empty() or galata.ship.is_ancestor_of(v["collider"]) or (v["position"] as Vector3).distance_to(h) < 4.0


## İskele tahtasının ve güvertenin yüksekliği
static func _tahta_y(_x: float, z: float) -> float:
	return lerpf(0.05, 1.84, clampf((z - 0.25) / 5.2, 0.0, 1.0)) if z < 5.5 else 1.25


## Kaptan tahtadan gemiye çıkar, kıçtaki yerini alır
var _kaptan_bindi := false

func _kaptan_biner(hiz: float) -> void:
	var k: Person = galata.npcs["captain"]
	k.look_target = null
	for q: Vector3 in [Vector3(17.0, 0, 0.35), Vector3(17.0, 0, 6.3), Vector3(15.6, 0, 6.3)]:
		await Stage.approach(k, q, 0.0, hiz, Vector3.ZERO, _tahta_y)
		if not is_instance_valid(k) or not is_inside_tree():
			return
	_kaptan_gemide()
	_kaptan_bindi = true


## Fatih'in durduğu burnun batısında açılır; mektubu oyuncu götürüp verir (üç metre önüne ışınlanıyor, el kendiliğinden uzanıyordu)
func _to_fatih() -> void:
	_pazar_kapat()
	# Açık kalan pazarlık bitince oyuncuyu başladığı rıhtıma geri koyuyordu (surun içinde, Fatih'e yol yok): önce oyun, sonra kesenin ve
	# malın elden ele geçmesi biter
	var t := 0.0
	while hud.mini_oyun_acik() or (phase == "missed" and player.frozen and not GameState.autotest and t < 8.0):
		await get_tree().process_frame
		t += 0.0 if hud.mini_oyun_acik() or get_tree().paused else get_process_delta_time()
	await hud.fade_to(1.0, 0.8)
	_sailing = false
	player.disable_climb()
	player.frozen = true
	await hud.card([[tr("UI_CH10G_BURUN"), 28, Color("f2e6c9")], [tr("UI_CH10G_BACK_SUB"), 18, Color(1, 1, 1, 0.75)]], 2.8)
	hud.clear_card()
	await _fatih_yerine(F_TESLIM)
	var f := galata.fatih
	var once := Stage.fast()
	var yer: Vector3 = _f_yer + (Vector3(-3.2, 0, 0.0) if once else Vector3(-8.4, 0, -2.4))
	yer.y = _zemin(yer) + 0.08
	player.global_position = yer
	# Soldaki muhafız bir adım geri çekilir (Tolga ile Fatih'in arasında kalıyordu)
	var mh: Node3D = null if galata.fatih_guards.is_empty() else galata.fatih_guards[0]
	if mh:
		_muhafiz_yeri(mh, Vector3(-1.5, 0, -2.4) if once else Vector3(-1.7, 0, 1.15))
	f.look_target = player
	player.face(f.global_position + Vector3(0, 1.6, 0))
	await hud.fade_to(0.0, 0.8)
	if not once:
		phase = "sultan"
		Props.interactable(f, "sultan", Vector3(1.6, 2.0, 1.6), Vector3(0, 1.0, 0))
		hud.set_objective(tr("UI_OBJ10G_SULTAN"), f, 2.1)
		player.frozen = false
		var cikti := false
		while phase == "sultan":
			await get_tree().process_frame
			if not cikti and mh and player.global_position.distance_to(f.global_position) < 6.0:
				cikti = true      # muhafız bir adım öne çıkar
				Stage.face(mh, player.global_position)
				var tw := mh.create_tween()
				var on := mh.position + Vector3(-0.62, 0, -0.12)
				on.y = _zemin(on + Vector3(-0.35, 0, 0)) - 0.04      # kendi bedenine değil önündeki toprağa göre
				tw.tween_property(mh, "position", on, 0.7)
		player.frozen = true
		hud.set_objective("")
		hud.set_prompt("")
		await Stage.walk_player(player, f.global_position, 1.7, f.global_position + Vector3(0, 1.55, 0), 2.0)
	# Mektup Tolga'nın elinden Fatih'e geçer; Fatih onu okur gibi tutar ("(Mektubu okur)": elde hiç görünmüyordu)
	player.show_prop("letter", 1.2)
	await get_tree().create_timer(0.05 if Handover.instant() else 1.0, false).timeout
	# Elden ele: Fatih uzanır, yaprak Tolga'nın parmaklarındayken tutar (kâğıt havada uçuyordu)
	await Handover.pass_to(self, player, f, Handover.letter_model(), true)
	await _wait(3.0)      # "Uzun bir süre sonra": önce sessizce okur
	f.talking = true
	await hud.say("SPK_FATIH", "D10G_F_LETTER")
	f.talking = false
	await _t("D10G_T_LETTER")
	f.release_item()
	GameState.flags["letter_route"] = "fatih"
	GameState.flags["ch12_candarli"] = true      # mektup burada teslim edildi; huzurda yeniden verilmez
	GameState.flags["merak"] = int(GameState.flags.get("merak", 0)) + 1
	phase = "done"
	_outcome = "10G.2"


## Gemiye biniş ve kalkış: oyuncu tahtadan kendisi çıkar, güverteye basınca halatlar çözülür, tahta çekilir, gemi yerinden kalkar
## (kararıp yol alan geminin güvertesinde açılıyor, "Halatları çözün!" yoldayken söyleniyordu)
func _bin() -> void:
	var s := galata.ship
	hud.set_objective(tr("UI_OBJ10G_GEMI"), Vector3(17.0, 2.9, 6.6))
	player.frozen = false
	_ip_ac()
	_kaptan_biner(1.9)
	while true:
		await get_tree().process_frame
		var lp := s.to_local(player.global_position)
		if player.global_position.z > 5.8 and lp.y > 2.15 and absf(lp.x) < 1.8 and absf(lp.z) < 8.5:
			break
	hud.set_objective("")
	player.gravity_on = false
	_bagli = true
	_yolcu = true
	_sailing = true
	while not _kaptan_bindi:
		await get_tree().process_frame
	(galata.npcs["captain"] as Person).emote("point")
	hud.say_chain([["SPK_CAPTAIN", "D10G_C_SAIL"]])
	await _wait(0.7)
	await _halat_coz(2.0)
	_can_cal()      # "Çan ikinci kez çalınca kalkıyoruz"
	await galata.iskele_al(1.6)
	Audio.sfx("wood_creak", -6.0, 0.8)       # gemi iskeleden ayrılır: halat, gövde, dalga
	Audio.sfx("splash", -10.0, 0.7)
	_yol_t = 0.0
	_bagli = false
	while hud.chain_busy():
		await get_tree().process_frame


## Gemi kalkar. Haliç'in ağzında, burunda Fatih.
func _sail() -> void:
	var k: Person = galata.npcs["captain"]
	if GameState.autotest:
		player.frozen = true
		await hud.fade_to(1.0, 0.5)
		player.gravity_on = false
		galata.iskele_al()
		for h: Array in _halat:
			(h[0] as Node3D).visible = false
		_kaptan_gemide()
		galata.ship.position = Vector3(32.0, Galata.WATER_Y, _rota_z(32.0))
		player.global_position = galata.ship.to_global(Vector3(0.3, 2.5, 1.6))
		_yol_t = 2.0
		_yolcu = true
		_sailing = true
		await hud.fade_to(0.0, 0.8)
		await _say("SPK_CAPTAIN", "D10G_C_SAIL")
		await _t("D10G_T_SAIL")
		galata.ship.position = Vector3(92.0, Galata.WATER_Y, _rota_z(92.0))
	else:
		await _bin()
		# Oyuncu güvertede serbest: konuşma sürerken başa yürür, burnu oradan görür (on beş saniye kilitli bekliyordu)
		hud.say_chain([["SPK_TOLGA", "D10G_T_SAIL"]])
		var bas := Node3D.new()
		galata.ship.add_child(bas)
		bas.position = Vector3(-0.3, 3.0, -7.4)
		hud.set_objective(tr("UI_OBJ10G_BAS"), bas, 0.6)
		var varildi := false
		while _f_yer.x - player.global_position.x > 23.0:
			await get_tree().process_frame
			if not varildi and Vector2(player.global_position.x - bas.global_position.x, player.global_position.z - bas.global_position.z).length() < 1.6:
				varildi = true
				hud.set_objective("")      # başa geçildi: hedef biter (varınca silinmiyordu)
		while hud.chain_busy() and _f_yer.x - player.global_position.x > 12.0:
			await get_tree().process_frame
		hud.set_objective("")
		player.frozen = true
	galata.fatih.look_target = player
	_bak_f = true
	if not Stage.fast():
		player._fov_to(0.42, 1.4)      # gözü ona takılır: yüzü ve selamı seçilsin (1080 satırın 85'i kadardı)
		_kaptan_yanina(k)
	await _t("D10G_T_FATIH_1")
	while not Stage.fast() and _f_yer.x - player.global_position.x > 2.5:      # selam tam karşısından
		await get_tree().process_frame
	await _wait(0.5)
	await galata.fatih.rig.egil(0.35, _d(0.8), _d(0.9))
	if not Stage.fast():
		player.duck(0.12, 0.7)      # "Tolga da eğer"
	await _t("D10G_T_FATIH_2")
	await _wait(0.8)
	_bak_f = false
	if Stage.fast():
		await _say("SPK_CAPTAIN", "D10G_C_VENICE")
	else:
		player._fov_to(1.0, 0.8)
		player.face(k.global_position + Vector3(0, 1.5, 0))      # kaptan yanına geldi: söz arkadan geliyordu
		await _guvertede([["SPK_CAPTAIN", "D10G_C_VENICE"]])
		player.frozen = true
	if not Stage.fast():      # "(Küpeşteye eğilir)": açık su yanındaki küpeşteye geçer, denize bakar (kıyıya bakıyordu)
		var yon := 1.0 if galata.ship.global_basis.x.z > 0.0 else -1.0
		var yan: Vector3 = galata.ship.global_basis.x * yon
		player.face(player.global_position + yan * 4.0 + Vector3(0, 0.6, 0))
		var gt := 0.0
		while gt < 1.6 and absf(1.2 * yon - galata.ship.to_local(player.global_position).x) > 0.06:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			gt += dt
			player.global_position += galata.ship.global_basis.x * clampf(1.2 * yon - galata.ship.to_local(player.global_position).x, -1.7 * dt, 1.7 * dt)
		player.face(player.global_position + yan * 2.4 + Vector3(0, -0.6, 0))
		player.duck(0.35, 3.0)
	await _t("D10G_T_SEASICK")
	if await _radio_ok():
		var kr: Node3D = null if Stage.fast() else _kurek_uzat(k)
		if Stage.fast():
			await hud.say("SPK_HIKMET", "D10G_H_RADIO")
		else:
			await _guvertede([["SPK_HIKMET", "D10G_H_RADIO"]])
		if kr:
			await _kurek_bekle(k)
			await _kurek_al(k, kr)
		await _t("D10G_T_RADIO")
	GameState.flags["world10"] = "W6"
	GameState.paradox += 15
	# Nihat Tolga'yı bu gece bulamaz: Bölüm 11 atlanır
	GameState.chapter_outcomes[11] = "11.4"
	_outcome = "10G.1"


## Fatih geçtikten sonra oyuncu güvertede serbesttir, söz o yürürken akar (kırk saniye donuk dinleniyordu)
func _guvertede(soz: Array) -> void:
	player.frozen = false
	hud.say_chain(soz)
	while hud.chain_busy():
		await get_tree().process_frame


## Kaptan küreği uzatmış bekler: oyuncu yanına gelip alır
func _kurek_bekle(k: Person) -> void:
	if GameState.autotest:
		return
	hud.set_objective(tr("UI_OBJ10G_KUREK"), k, 1.9)
	var yakin := false
	while is_inside_tree():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var y := player.global_position.distance_to(k.global_position) < 2.4
		if y or yakin:
			hud.set_prompt(tr("UI_PROMPT10G_KUREK") if y else "")
		yakin = y
		if y and Input.is_action_just_pressed("interact"):
			break
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true


## Kaptan güvertede oyuncunun yanına yürür (gemi giderken: yerel). Direğin iskele yanından geçer
func _kaptan_yanina(k: Person) -> void:
	var lp := galata.ship.to_local(player.global_position)
	var son := Vector3(clampf(lp.x - signf(lp.x + 0.01) * 0.75, -0.9, 0.9), 2.41, minf(lp.z + 1.25, 4.4))
	k.look_target = null
	var bas := k.position
	for q: Vector3 in [Vector3(-0.72, 2.41, minf(son.z + 1.0, 3.4)), son]:
		var d := q - bas
		if d.length() < 0.2:
			continue
		var y := atan2(d.x, d.z)
		var tw := k.create_tween()
		tw.tween_property(k, "rotation:y", k.rotation.y + wrapf(y - k.rotation.y, -PI, PI), 0.25)
		tw.parallel().tween_property(k, "position", q, d.length() / 1.25)
		await tw.finished
		if not is_instance_valid(k):
			return
		bas = q
	k.look_target = player


## "Kaptan bana kürek çektirmeye başladı": kaptan borda istifinden aldığı küreği iki eliyle uzatır, Tolga alır
func _kurek_uzat(k: Person) -> Node3D:
	var kr := Node3D.new()
	kr.name = "Kurek"
	k.add_child(kr)
	if Mutfak.esya(kr, "esya_kayik_kuregi", Vector3(0, -0.03, 0), Vector3(0.17, 0.06, 2.2)) == null:
		kr.queue_free()
		return null
	kr.position = Vector3(0, 1.08, 0.40)
	kr.rotation = Vector3(0, PI * 0.5, 0) + Vector3(0, 0, 0.12)
	Stage.grip_hold(k, kr, [Vector3(0, 0, -0.24), Vector3(0, 0, 0.24)], -1.0, 0.0, {"eksen": Vector3.BACK, "r": 0.022})
	return kr


func _kurek_al(k: Person, kr: Node3D) -> void:
	player.face(k.global_position + Vector3(0, 1.3, 0))
	await _wait(0.9)
	Stage.grip_release(k)
	k.emote("nod")
	kr.reparent(player.camera)
	var son := Transform3D(Basis.from_euler(Vector3(0.62, 0.52, 0.0)), Vector3(0.02, -0.33, -0.60))
	var tw := kr.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(kr, "position", son.origin, 0.5)
	tw.tween_property(kr, "quaternion", son.basis.get_rotation_quaternion(), 0.5)
	await tw.finished
	Audio.sfx("wood_creak", -10.0, 1.2)
	var e := son.basis.z.normalized()
	player.iki_tut(son.origin - e * 0.20, e, son.origin + e * 0.12, e)


# ---------------------------------------------------------------- otomatik test

func _auto() -> void:
	for id in ["fishmonger", "wine", "double", "notary"]:
		await _talk(id)
	if GameState.autotest_variant == "late":
		_bell = 0.01
		while _outcome == "":
			await get_tree().process_frame
		return
	await _talk("captain")


# ================================================================ bölüm sonu

func _next_scene() -> String:
	return Siege.gate("res://scenes/chapter13.tscn", "elsewhere") if _outcome == "10G.1" else "res://scenes/chapter11.tscn"


func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	hud.set_chase("", 0.0)
	GameState.set_outcome(10, _outcome)
	await hud.fade_to(1.0, 0.8)
	_sailing = false
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=10g -> %s outcome=%s" % [_next_scene().get_file(), _outcome])
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file(_next_scene())
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene(_next_scene())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW10G_TITLE")
	c.nodes = [
		{"id": "fish", "key": "FLOW10G_FISH", "pos": Vector2(0.12, 0.16)},
		{"id": "wine", "key": "FLOW10G_WINE", "pos": Vector2(0.37, 0.16)},
		{"id": "notary", "key": "FLOW10G_NOTARY", "pos": Vector2(0.62, 0.16)},
		{"id": "bell", "key": "FLOW10G_BELL", "pos": Vector2(0.87, 0.16)},
		{"id": "10G.1", "key": "FLOW_10G_1", "pos": Vector2(0.3, 0.5), "outcome": true},
		{"id": "10G.2", "key": "FLOW_10G_2", "pos": Vector2(0.7, 0.5), "outcome": true},
	]
	c.edges = [["fish", "wine"], ["wine", "notary"], ["notary", "bell"], ["bell", "10G.1"], ["bell", "10G.2"]]
	for id in ["fish", "wine", "notary", "bell", _outcome]:
		c.taken[id] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH10G_STATS") % [int(GameState.flags.get("merak", 0)), GameState.paradox],
		tr("UI_FLOW_LEGEND"),
		Siege.next_line("UI_FLOW10G_NEXT_1") if _outcome == "10G.1" else tr("UI_FLOW10G_NEXT_2"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	var p := ""
	if not _busy and phase == "free" and SPEAKERS.has(id):
		p = tr("UI_PROMPT3_TALK") % tr(SPEAKERS[id])
	elif phase == "sultan" and id == "sultan":
		p = tr("UI_PROMPT10G_VER")
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if phase == "sultan" and id == "sultan":
		phase = "teslim"
		return
	if _busy or phase != "free":
		return
	if SPEAKERS.has(id):
		await _talk(id)
	_on_focus(player.focus_id)


# ================================================================ yardımcılar

func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _say(speaker: String, key: String) -> void:
	var who: Person = null
	for id in SPEAKERS:
		if SPEAKERS[id] == speaker:
			who = galata.npcs[id]
	if who:
		who.talking = true
	await hud.say(speaker, key)
	if who and is_instance_valid(who):
		who.talking = false


## Hikmet telsizi: 8.4'te Hikmet zaten 1453'te Tolga'yla, telsizden konuşmaz. Bağ sıfırsa yalnız "telsiz sessiz".
func _radio_ok() -> bool:
	# 8.4'te Hikmet 1453'te, Urban'ın atölyesinde: telsizden konuşur (_H1453 replikleri; Bölüm 9 "çok yakından")
	if GameState.telsiz_bag <= 0:
		if str(GameState.chapter_outcomes.get(8, "")) == "8.4":
			return false        # Hikmet ordugâhta, Tolga'nın yanında: "ses yok" denmez, telsiz sahnesi atlanır
		await _t("D9_T_RADIO_DEAD")
		return false
	return true


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "10G.1", "fatih": "10G.2", "late": "10G.2", "next": "10G.1"}[v]
	var ok: bool = _outcome == expected and GameState.chapter_outcomes.get(10, "") == _outcome
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=10g variant=%s outcome=%s step=%d merak=%d" % ["PASS" if ok else "FAIL", v, _outcome, _step,
		int(GameState.flags.get("merak", 0))])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await _fatih_yerine(F_GEMI)
	_kaftan_boya()
	await get_tree().create_timer(0.8, false).timeout
	player.global_position = Galata.WINE + Vector3(-3.5, 0.1, 5.0)
	player.face(Galata.WINE + Vector3(4.0, 2.0, -6.0))
	hud.bark("SPK_WINE", "D10G_W_1", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c10g_01_galata.png")
	player.gravity_on = false
	galata.ship.position = Vector3(98.0, Galata.WATER_Y, _rota_z(98.0))
	player.global_position = galata.ship.to_global(Vector3(-0.3, 2.5, -6.5))
	player.face(galata.fatih.global_position + Vector3(0, 1.6, 0))
	hud.bark("SPK_TOLGA", "D10G_T_FATIH_1", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c10g_02_fatih.png")
	get_tree().quit()

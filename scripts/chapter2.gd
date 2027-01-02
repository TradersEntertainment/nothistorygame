extends Node3D
## Bölüm 2 — Yağlı Kızaklar (CHAPTERS.md, Bölüm 2).
## Gökten düşüş → telsiz (Telsiz Bağı) → kızak kaçışı (şerit, zıplama, kadırga kovalar,
## iade garantisi geri sayar) → Haliç: kıyı mı zincir mi (süreli) → sonuç → akış şeması.
##
## Sonuçlar: 2.1 kıyıda yakalandı · 2.2 kıyıya gizlice çıktı (hiç tökezlemeden)
##           2.3 zincire ulaştı · 2.4 zincirden düştü · 2.5 kırmızı düğme (garanti içinde)
##
## Test: --chapter=2 --autotest[=perfect|chain|chainfail|red|swimshore|swimkac|swimsneak|swimchain|bos]

const Kaygan := preload("res://scripts/player/kaygan.gd")
const Kovalayan := preload("res://scripts/npc/kovalayan.gd")
const OkUcusu := preload("res://scripts/combat/ok_ucusu.gd")
const YonSecimi := preload("res://scripts/ui/yon_secimi.gd")
const OnunuAc := preload("res://scripts/level/onunu_ac.gd")
const Su := preload("res://scripts/player/su.gd")
const BOW := 9.9                 # kadırga merkezinden pruvaya
const LAND_S := -32.0            # gökten düştüğü yer: kızağın yukarı ucu
const ILK_ARA := 7.4             # Tolga düştüğünde pruva ile arası (m); açılışta kadırga dura kalka sokulur
const CHASE_SHOW := 26.0         # KADIRGA çubuğu bu aralıkta boş
const RED_HOLD_SECONDS := 3.0

var level: Slipway
var player: Player
var hud: Hud

var _underwater := false
var _dive_uw := false       # suya çarpış anından yüzeye dönene dek: kamera yüzeyde dururken de sualtı sisi/tonu açık (ilk karede beyaz dip görünüyordu)
var phase := "intro"        # intro, run, caught, swim, done
var ship_s := 0.0
var stumble_t := 0.0
var hits := 0
var red_hold := 0.0
var warranty := true
var _warned := false
var _edge_said := false
var _after_warranty_said := false
var _red_son := -10.0
var _stumble_i := 0
var _outcome := ""
## Yakalayan askerlerin durduğu yer (oyuncuya göre: ileri, yan) ve bkz. _seize
const GRIP_PTS := [Vector3(0, 0.035, 0.07)]      # oyuncunun görünen bileğinde tutuş noktası (el çerçevesinde)
const GRIP_TUT := {"eksen": Vector3.BACK, "r": 0.032}      # bilek: el çerçevesinin z ekseninde
const SEIZE_STAND_Y := 0.1       # askerin zemini, oyuncunun ayağından bu kadar yüksek olursa omuz bileğe yetişir
const SEIZE_LIFT_MAX := 0.35     # alçak zemini en çok bu kadar kabartır (ayak havada görünmez)
const FREE_HOLD := Vector3(-0.24, -0.2, -0.45)   # Tolga'nın sol elinin kameradaki yeri (_grab_arms)
const SEIZE_BACK := 0.72         # askerin gövde merkezi, bileğin ışın üzerinde bu kadar ötesinde
const GRIP_MAX := 0.10                            # avuç-bilek hatası sınırı (m); _seize_audit denetler
var _arrow_hits := 0
var _shore_props: Array = []
var _priority_until := 0.0   # önemli telsiz satırı (garanti) bitene dek tökezleme repliği onu kesmez
var _stowed := false
var _rumble_t := 0.0


func _stow(on: bool) -> void:
	if on != _stowed:
		_stowed = on
		player.stow_hands(on)


func _ready() -> void:
	GameState.snapshot(2)
	level = Slipway.new()
	add_child(level)
	level.yol_kapat(true)      # kovalamacada yolun iki yanı kapalı; suya düşünce açılır
	player = Player.new()
	add_child(player)
	hud = Hud.new()
	add_child(hud)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	hud.line_shown.connect(_on_line)
	player.outfit_enabled = false      # dış kamera oyuncuyu 2,6-3,2 sn donduruyor, kadırga ve oklar beklemiyordu (bkz. _input)
	player.show_remote(true)
	_boat_place()
	if GameState.autotest:
		# bos: kovalamacanın sayıları ölçülür; 2,5 kat hızda düşük karede tökezleme 0,9 sn yerine tek kare sürüyordu
		Engine.time_scale = 1.0 if GameState.autotest_variant == "bos" else 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## Koşarken ve yüzerken "kendine bak" (V, kolda sağ çubuğa basış) ve selfie dış kamera açmaz: oyuncu donuyor, kadırga
## gelmeye, oklar düşmeye devam ediyordu (koşunun ilk 6 saniyesinde her basış yakalanmaydı). Selfie'nin sesi ve sözü kalır.
var _selfie_until := 0.0


func _input(event: InputEvent) -> void:
	if player == null or hud == null or player.frozen or hud.is_bag_open():
		return
	if event.is_action_pressed("outfit"):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_item") and player.held_item() == "selfie":
		get_viewport().set_input_as_handled()
		if _now() >= _selfie_until:
			_selfie_until = _now() + 3.0
			Audio.sfx("camera", -8.0)
			if _now() >= _priority_until:
				hud.bark("SPK_TOLGA", "ITEM_SELF_SELFIE", 3.0)


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_place_watchers()      # kıyıdakiler baştan yerlerinde: suya düşünce 12 m ötede birden beliriyorlardı
	await hud.card([[tr("UI_CH2_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH2_SUB"), 20, Color(1, 1, 1, 0.7)]], 1.8)
	hud.clear_card()

	# Gökten düşüş
	var hizli := Stage.fast()
	_gemi_basa()
	player.global_position = level.s_to_world(LAND_S, 0.0, 6.0)
	player.face(level.s_to_world(LAND_S + 25.0, 0.0, -4.0))
	_capture_mouse()
	await hud.fade_to(0.0, 0.5)
	await _wait(0.8)
	player.shake(1.2)
	await _wait(0.3)
	# İndiği yer yağlı: ayağı kayar, bakışı tepedeki kadırgaya döner. Bakmak ve A/D ile dengelenmek baştan serbest
	_kay = Kaygan.kur(self, {"alan": level.yagda, "tasi": false, "tepki": 1.7, "istem": [GameState.tr_pad("UI_QTE_KAY_SOL"), GameState.tr_pad("UI_QTE_KAY_SAG")]})
	_kay.dustu.connect(_kayip_dustu)
	player.move_mode = "script"
	player.script_velocity = Vector3.ZERO
	player.frozen = false
	var burun := level.s_to_world(LAND_S - ILK_ARA, 0.0, 4.4)
	if hizli:
		player.face(burun)
	else:
		_turn_to(burun, 0.7, 0.32, true)
		_kay.kay(1.0)
	# Göz kadırgaya kilitlenir (dar bakış, kamera yerinde); koşu başlarken bakış olağan genişliğine döner
	_intro_zoom(0.6 if hizli else 0.88, 1.4)

	await _t("D2_T_01")
	await _h("D2_H_02")
	var radio := await hud.choose(["UI_CHOICE_RADIO_YES", "UI_CHOICE_RADIO_NO"], 4.0, 0)
	GameState.flags["ch2_radio_answered"] = radio == 0
	if radio == 0:
		GameState.telsiz_bag = mini(5, GameState.telsiz_bag + 1)
		hud.set_signal(GameState.telsiz_bag)
	# Yavaş makinede diyaloglar fizikten önce bitebilir: oyuncu yere inmeden koşu başlamasın
	var wait := 0
	while not player.is_on_floor() and wait < 120:
		await get_tree().physics_frame
		wait += 1
	# Hedef çıktığı an kadırga kaymaya başlar; geri kalan sözlerin hepsi koşarken söylenir
	_sozler = [["SPK_HIKMET", "D2_H_RADIO_YES" if radio == 0 else "D2_H_RADIO_NO"], ["SPK_TOLGA", "D2_T_03"], ["SPK_HIKMET", "D2_H_04"],
		["SPK_TOLGA", "D2_T_05"], ["SPK_SOLDIER", "D2_S_06"], ["SPK_HIKMET", "D2_H_07"]]
	_intro_zoom(1.0, 0.5)
	hud.konusurken_is = true      # koşuda Boşluk yalnız zıplar, sözü geçmez
	_kosu_bas()
	_kosu_sozleri()
	while phase in ["run", "caught"]:
		await get_tree().process_frame
	hud.konusurken_is = false
	_bot_birak()
	_kay.dur()
	if phase == "done":
		return
	await _swim()
	await _end_chapter()


func _gemi_basa(durak := LAND_S) -> void:
	ship_s = durak - ILK_ARA - BOW
	level.set_ship_s(ship_s)
	level.chase_gap = ILK_ARA


## Koşunun başı (yakalanan da buradan yeniden başlar): kadırga ağırdan kalkar, üç buçuk saniyede hızını bulur
func _kosu_bas() -> void:
	phase = "run"
	_kos_v = 0.0
	_gemi_t = 0.0
	_koptu = false
	_atladi = false
	_takili = false
	stumble_t = 0.0
	player.speed_mult = 1.0
	player.move_mode = "script"
	player.frozen = false
	hud.set_objective(tr("UI_OBJ_RUN"), level.end_point() + Vector3(0, 1.4, 0))
	hud.show_controls(true, "UI_WARRANTY_HINT" if _warned and warranty else "UI_RUN2_HINT")
	Audio.sfx("zorlan", 4.0)
	Audio.sfx("wood_creak", 0.0, 0.7)
	var asagi := player.global_position + level.down_dir() * 40.0
	if Stage.fast():
		player.face(asagi)
	else:
		_turn_to(asagi, 0.55, -0.08, true)


var _sozler: Array = []
var _soz_i := 0
var _kesik := -1
var _ara_soz := ""         # sözlerin arasına girecek tökezleme repliği


## Koşarken söylenen sözler sırayla; yakalanınca kalınan yerden sürer (baştan dinletilmez)
func _kosu_sozleri() -> void:
	while _soz_i < _sozler.size() and phase in ["run", "caught"]:
		if phase == "caught":
			await get_tree().process_frame
			continue
		if _ara_soz != "":
			var k := _ara_soz
			_ara_soz = ""
			await hud.soz_akisi([["SPK_TOLGA", k]], {"is": true})
			continue
		var i := _soz_i
		_soz_i += 1
		var kez := _kac_kez
		await hud.soz_akisi([_sozler[i]], {"is": true})
		if _kac_kez > kez and _kesik != i:      # yakalanınca yarıda kesilen söz bir kez yeniden söylenir
			_kesik = i
			_soz_i = i


func _sozler_bitti() -> bool:
	return _soz_i >= _sozler.size() and not hud.chain_busy()


var _zoom_tw: Tween


## Açılışta oyuncunun gözünün kadırgaya kilitlenmesi: bakış açısı ayarlanan değerin mult katına iner (kamera yerinde).
func _intro_zoom(mult: float, t: float) -> void:
	if _zoom_tw and _zoom_tw.is_valid():
		_zoom_tw.kill()
	var fov := float(GameState.settings.get("fov", 72.0)) * mult
	if t <= 0.0 or GameState.autotest and not GameState.pace:
		player.camera.fov = fov
		return
	_zoom_tw = create_tween()
	_zoom_tw.tween_property(player.camera, "fov", fov, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ================================================================ koşu

func _process(delta: float) -> void:
	if hud == null:
		return
	hud.fez.motion = player.horizontal_speed() * 0.6
	_su_alti_bak()
	if phase not in ["done"] and Input.is_action_just_pressed("fez"):
		var on: bool = not GameState.flags.get("fez", true)
		GameState.flags["fez"] = on
		hud.set_fez(on)
	if phase == "run":
		_run_step(delta)
		_red_button(delta)
	elif phase == "intro" and not player.frozen:
		_giris_adim(delta)
	if _karada:
		_kara_adim(delta)
	if _tara_on:
		_tara_adim(delta)
	_boat_tick(delta)
	_swim_fx()
	_archers_tick(delta)
	_watchers_tick(delta)


## Sualtı görünümü kameranın gerçek yüksekliğine bağlı (dalış, düşüş)
func _su_alti_bak() -> void:
	var uw := _dive_uw or player.camera.global_position.y < level.water_y - 0.02
	if uw != _underwater:
		_underwater = uw
		hud.set_underwater(uw)
		level.set_underwater(uw)


## Yüzüşün görüntüsü ve sesi ortak yerde (scripts/player/yuzme.gd: kulaç, su çırpma, köpük, V dalgası, su çizgisi, damla,
## soluk); burası suyun yüzünü ve kalan nefesi verir.
func _swim_fx() -> void:
	player.su_y = level.water_y
	if player.yuzme:
		player.yuzme.nefes = _breath


## Tuşun yönü bakışa göredir: yokuş yukarı, kadırgaya bakanın sağı kızağın soludur
func _yan_tus(side: Vector3) -> float:
	return Input.get_axis("move_left", "move_right") * (1.0 if player.camera.global_basis.x.dot(side) >= 0.0 else -1.0)


## Açılış: konuşurken yağlı kütüklerin üstünde yavaşça aşağı kayar, A/D ile yana adım atar, dengesini bulur
const SOKUL_SN := 2.6            # açılışta kadırganın her yüklenişi (sn)
const SOKUL_ARA := 6.0           # pruva açılışta bundan fazla sokulmaz (m)
var _sokul_t := 0.0
var _sokuluyor := false

func _giris_adim(delta: float) -> void:
	var side := level.track.global_transform.basis.x.normalized()
	var x := level.world_to_x(player.global_position)
	var vx: float = _kay.egim * 1.1 if _kay.kayiyor else _yan_tus(side) * 1.8
	if absf(x) > 3.4:
		vx = -signf(x)
	var asagi := 0.35 if level.world_to_s(player.global_position) < LAND_S + 2.0 else 0.0
	player.script_velocity = side * vx + level.down_dir() * asagi
	# İtenler yüklendikçe kadırga gıcırdayarak bir karış iner: tehlike koşudan önce de yaklaşır
	_sokul_t += delta
	var it := maxf(0.0, sin(_sokul_t * TAU / SOKUL_SN))
	if it > 0.0 and level.world_to_s(player.global_position) - ship_s - BOW > SOKUL_ARA:
		if not _sokuluyor:
			_sokuluyor = true
			Audio.sfx("wood_creak", -4.0, 0.75)
			player.shake(0.12)
		ship_s += it * 0.62 * delta
		level.set_ship_s(ship_s)
	elif it <= 0.0:
		_sokuluyor = false


## Fizik adımında: halatın üstünden havada geçildiyse işaretle (kare takılsa bile adil olsun);
## test botu da burada karar verir, yavaş makinede kare atlanınca engeli kaçırmasın.
var _air_t := 0.0


func _physics_process(delta: float) -> void:
	if phase != "run" or hud == null:
		return
	var s := level.world_to_s(player.global_position)
	if GameState.autotest:
		_auto_step(s, delta)
	# Gerçek sıçrama: en az 0,3 sn havada (sıçrama ~0,96 sn sürer). Kızağın ek yerlerinde (s≈23,5 ve s≈95) koşan oyuncu
	# zıplamadan 0,2 sn havalanıyor; tek adımlık kopma da "halatı aştı" sayılıyordu (halat 24 m'ye alınınca ölçüldü)
	_air_t = 0.0 if player.is_on_floor() else _air_t + delta
	for o in level.obstacles:
		if not o["resolved"] and o["kind"] in ["rope", "kutuk"] and o["s"] - s <= 0.8 and o["s"] - s > -1.5 and _air_t >= 0.3:
			o["cleared"] = true


## Koşu hızı (m/sn), kızağın neresinde: yağlı bölgede ayak tutmaz, yavaşlar
const HIZ := [[-99.0, 4.8], [42.0, 4.1], [84.0, 4.6]]
const YAN_HIZ := 3.4
const ISTEM_M := 5.5            # ilk kez karşılaşılan engelin tuşu bu kadar kala yazılır (engel çok önceden görünür)
const GARANTI_PAY := 2.8        # "Garanti bitiyor" sözü bittikten sonra düğmeyi basılı tutmaya kalan süre
const KOPMA_S := 115.0          # çekme halatı burada kopar
const ATLA_M := 5.0             # kızağın ucuna bu kadar kala zıplayan suya temiz dalar
const SON_ARA := 1.5            # halat kopunca pruva kaçanın ensesine bu kadar sokulur

var _kay: Node                  # Kaygan parçası (yağda ayak kayması)
var _kos_v := 0.0
var _gemi_t := 0.0
var _koptu := false
var _atladi := false            # uçta zamanında zıpladı
var _takili := false            # kereste istifine dayandı
var _ogrenildi := {}            # hangi engelin tuşu bir kez gösterildi
var _istem := ""
var _garanti_son := INF


func _kosu_hizi(s: float) -> float:
	var v := 0.0
	for h: Array in HIZ:
		if s >= float(h[0]):
			v = h[1]
	return v


func _istem_yaz(t: String) -> void:
	if t != _istem and not _kay.kayiyor:
		_istem = t
		hud.set_qte(t)


func _run_step(delta: float) -> void:
	var s := level.world_to_s(player.global_position)
	var x := level.world_to_x(player.global_position)
	var side := level.track.global_transform.basis.x.normalized()
	stumble_t = maxf(0.0, stumble_t - delta)
	var tam := _kosu_hizi(s)
	var ileri := clampf(Input.get_axis("move_back", "move_forward"), 0.0, 1.0)
	var hedef := tam * ileri * (0.35 if stumble_t > 0.0 else 1.0)
	_kos_v = move_toward(_kos_v, hedef, delta * (8.0 if hedef > _kos_v else 11.0))
	var vx := _yan_tus(side) * YAN_HIZ * (0.5 if stumble_t > 0.0 else 1.0)
	if _kay.kayiyor:
		vx = _kay.egim * 1.7
	var sol := -Slipway.WIDTH / 2.0 + 0.45
	var sag := level.sag_sinir(s)
	_takili = false
	for o in level.obstacles:
		if o["kind"] == "istif" and s > float(o["s"]) - 0.6 and s < float(o["son"]) + 0.3:
			var xa := float(o["x"][0]) - 0.4
			var xb := float(o["x"][1]) + 0.4
			if x <= xa + 0.05:
				sag = minf(sag, xa)
			elif x >= xb - 0.05:
				sol = maxf(sol, xb)
			elif s < float(o["s"]) + 0.6:      # istife dayandı: yana kaymadan geçemez
				_takili = true
				if not o.get("carpti", false):
					o["carpti"] = true
					_stumble(o)
			else:
				vx = -5.0 if x - xa < xb - x else 5.0
	if x < sol:
		vx = maxf(vx, minf((sol - x) * 8.0, 5.0))
	elif x > sag:
		vx = minf(vx, maxf((sag - x) * 8.0, -5.0))
	# Çapraz koşan daha hızlı gitmez: cepten dolanan yol gerçekten uzun sürer
	var on := 0.0 if _takili else maxf(sqrt(maxf(_kos_v * _kos_v - vx * vx, 0.0)), _kos_v * 0.75)
	player.script_velocity = level.down_dir() * on + side * vx

	_gemi_adim(delta, s, tam)
	var gap := s - (ship_s + BOW)

	# Engeller: tuş yalnız türünün ilkinde yazılır, engelin kendisi uzaktan görünür
	var prompt := ""
	for o in level.obstacles:
		if o["resolved"]:
			continue
		var tur: String = o["kind"]
		var ds: float = o["s"] - s
		if tur == "istif":
			o["resolved"] = s > float(o["son"])
			# Yolu kapatan yığının tuşu yazmıyordu: önünde duran oyuncu arka arkaya 17 kez yakalandı
			if prompt == "" and ds < ISTEM_M + 2.0 and ds > -0.6 and x > float(o["x"][0]) - 0.35 and x < float(o["x"][1]) + 0.35:
				prompt = GameState.tr_pad("UI_QTE_DODGE")
			continue
		var onunde := _engel_onde(o, x)
		if ds <= 0.0:
			o["resolved"] = true
			if onunde and (tur not in ["rope", "kutuk"] or (player.is_on_floor() and not o.get("cleared", false))):
				_ogrenildi.erase(tur)
				_stumble(o)
			else:
				_ogrenildi[tur] = true
		elif onunde and prompt == "" and not _ogrenildi.has(tur) and tur != "cekilen" and ds < ISTEM_M:
			prompt = GameState.tr_pad("UI_QTE_JUMP" if tur in ["rope", "kutuk"] else "UI_QTE_DODGE")
	# Kızağın ucu: halat kopar, kadırga savrulur; son metrelerde zıplayan suya temiz dalar
	var uc := Slipway.LENGTH - 1.0
	if not _koptu and s >= KOPMA_S:
		_koptu = true
		level.halat_kop()
		player.shake(0.7)
	if s > uc - ATLA_M - 3.5 and not _atladi:
		prompt = GameState.tr_pad("UI_QTE_ATLA")
		if s > uc - ATLA_M and Input.is_action_just_pressed("jump"):
			_atladi = true
	_istem_yaz(prompt)
	_garanti_adim(s)

	# "Yokuş bitiyor... Yokuş bitti!" tam kenarda biter, çığlık havada başlar (_plunge)
	if not _edge_said and s >= uc - tam * _edge_lead():
		_edge_said = true
		if GameState.autotest:
			print("EDGELINE s=%.1f lead=%.2f" % [s, _edge_lead()])
		hud.bark("SPK_TOLGA", "D2_T_FALL", 1.6)

	if gap < 0.8 and s < uc:
		_caught(s)
	elif s >= uc:
		phase = "swim"


func _engel_onde(o: Dictionary, x: float) -> bool:
	match o["kind"]:
		"kutuk":
			return x < float(o["x"][1]) + 0.3
		"cekilen":
			return not o.get("acik", false) and absf(x + 1.2) < 2.6
		"rope":
			return true
	var yari := 0.8 if o["kind"] == "block" else 1.5
	return (o["lanes"] as Array).any(func(l: int) -> bool: return absf(x - float(Slipway.LANES[l])) < yari)


## Kadırga: ağırdan kalkar, kaçanla arasını kollar (çok açılırsa hızlanır, ensesindeyken biraz ağırlaşır); duranı ezer.
## Sesi (kızakta gümbürtü), kaçanın önüne düşen gölgesi ve yerin sarsıntısı ne kadar yakın olduğunu anlatır.
func _gemi_adim(delta: float, s: float, tam: float) -> void:
	_gemi_t += delta
	var gap := s - (ship_s + BOW)
	var v := tam * lerpf(0.86, 1.28, smoothstep(4.5, 14.0, gap)) * maxf(0.15, smoothstep(0.0, 3.6, _gemi_t))
	if _koptu:
		var kalan := (Slipway.LENGTH - 1.0 - s) / maxf(_kos_v, 1.0)
		v = maxf(tam, _kos_v + maxf(gap - SON_ARA, 0.0) / maxf(kalan, 0.35))
	# Halat koptuktan sonra durmadan koşan yakalanmaz: kare hızı düşünce 1,5 m'lik ara tek adımda kapanıyor, uca 1 m kala "yakalandın" çıkıyordu
	var en_ileri := maxf(ship_s, s - BOW - 1.0) if _koptu and _kos_v > tam * 0.8 else INF
	ship_s = maxf(minf(ship_s + v * delta, en_ileri), s - BOW - 22.0)
	level.set_ship_s(ship_s)
	gap = s - (ship_s + BOW)
	level.chase_gap = gap
	hud.set_chase(tr("UI_CHASE"), 1.0 - clampf(gap / CHASE_SHOW, 0.0, 1.0))
	_rumble_t -= delta
	if gap < 13.0 and _rumble_t <= 0.0:
		_rumble_t = 0.25
		player.shake((0.06 + 0.26 * (1.0 - clampf(gap / 13.0, 0.0, 1.0))) * (1.7 if _koptu else 1.0))


## İade garantisi: koşunun sözleri bitince uyarı, sonra düğmeyi basılı tutmaya yetecek süre
func _garanti_adim(s: float) -> void:
	if not _warned and (_sozler_bitti() or s > 92.0):
		_warned = true
		_garanti_son = _now() + PRIORITY_WAIT + _voice_len("D2_H_WARRANTY", 3.5) + GARANTI_PAY
		hud.bark("SPK_HIKMET", "D2_H_WARRANTY", 3.5)
		# Hikmet "düğmeyi basılı tut" der ama hangi tuş, ne olur söylemez: süre dolana kadar köşede yazar
		hud.show_controls(true, "UI_WARRANTY_HINT")
		_priority_until = _now() + PRIORITY_WAIT + _voice_len("D2_H_WARRANTY", 3.5)
	# Süre dolarken düğme basılıysa basış yarıda kesilmez: 3 saniyeyi tamamlar, bırakırsa garanti o an biter
	if warranty and _warned and (_now() > _garanti_son or s > 108.0) and not (red_hold > 0.0 and Input.is_action_pressed("red_button")):
		warranty = false
		preload("res://scripts/ui/tutanak.gd").yaz("iade", 1.2)
		hud.bark("SPK_HIKMET", "D2_H_WARRANTY_END", 3.0)
		hud.show_controls(true, "UI_RUN2_HINT")
		_priority_until = _now() + PRIORITY_WAIT + _voice_len("D2_H_WARRANTY_END", 3.0)
		# Basılı tutma yarıda kaldıysa çubuk ve tetik görseli sıfırlansın
		red_hold = 0.0
		hud.set_red_progress(0.0)
		player.press_red(0.0)


## Garanti satırı sırada bekleyebilir (asker bağırıyorsa hud.bark en çok 6 sn bekletir): öncelik beklerken de sürer,
## bitişi ses gerçekten başlayınca kurulur. Eskiden süre istek anından sayılıyor, uyarı geç başlayınca erken doluyordu.
const PRIORITY_WAIT := 6.0


func _on_line(key: String) -> void:
	for k: String in ["D2_H_WARRANTY", "D2_H_WARRANTY_END"]:
		if key == GameState.line_variant(k):
			_priority_until = _now() + _voice_len(k, 3.0)
			if k == "D2_H_WARRANTY":
				_garanti_son = _priority_until + GARANTI_PAY
	if key == GameState.line_variant("D2_H_SWIM_BOAT"):
		_kayik_soz = _voice_len("D2_H_SWIM_BOAT", 2.5) + 0.1


## "Yokuş bitti!" kenarda bitsin diye replik kenardan bu kadar saniye önce başlar (kaydın uzunluğu).
func _edge_lead() -> float:
	var vs := hud.voice_stream("D2_T_FALL")
	return clampf(GameState.voice_len(vs), 1.0, 4.8) if vs else 1.4


## Yağda toparlanamayan yüzükoyun kapaklanır
func _kayip_dustu() -> void:
	if phase == "run":
		_stumble({"kind": "yag", "s": level.world_to_s(player.global_position)})
	elif phase == "intro":      # açılışta düşen en yakın kütüğe tutunup doğrulur
		player.sit_view(true)
		player.hand_gesture("reach", 0.8)
		await _wait(0.8)
		player.sit_view(false)


func _stumble(o: Dictionary) -> void:
	hits += 1
	if GameState.autotest:
		print("STUMBLE kind=%s s=%.1f x=%.1f floor=%s fps=%d" % [o["kind"], o["s"], level.world_to_x(player.global_position), player.is_on_floor(), Engine.get_frames_per_second()])
	stumble_t = 0.9
	player.shake(1.0)
	player.flail(0.7)
	Audio.sfx("dus_govde", -13.0, 1.04)
	var lines := ["D2_T_STUMBLE_1", "D2_T_STUMBLE_2", "D2_T_STUMBLE_3"]
	var line: String = lines[_stumble_i % lines.size()]
	# Koşunun sözleri sürüyorsa araya girer (yalnız başlarda: sona doğru garantiye ve "Yokuş bitiyor"a yer kalsın)
	if not _sozler_bitti():
		if float(o["s"]) < 45.0 and _ara_soz == "":
			_ara_soz = line
			_stumble_i += 1
		return
	# Garanti uyarısı sürerken üstüne konuşulmaz
	if _now() < _priority_until or _edge_said:
		return
	_stumble_i += 1
	# Önce asker bağırır (halat, kütük, yol kesen asker), Tolga'nın repliği onun bitişine bağlanır
	var shout: String = {"rope": "D2_S_ROPE", "log": "D2_S_LOG", "kutuk": "D2_S_LOG", "block": "D2_S_BLOCK"}.get(o["kind"], "")
	if shout != "" and _stumble_i <= 2:
		hud.bark("SPK_SOLDIER", shout, 1.4)
		_stumble_line(_voice_len(shout, 1.2) + 0.1, line)
	else:
		hud.bark("SPK_TOLGA", line, 2.2)


## Tökezleme sözü askerin bağırışından sonra gelir; o arada garanti uyarısı başladıysa hiç söylenmez, bir sonraki
## tökezlemeye kalır (eskiden sıraya girip 5,7 sn sonra çalıyor, "Garanti bitti"yi ve "Yokuş bitiyor"u da itiyordu).
func _stumble_line(delay: float, line: String) -> void:
	await _wait(delay)
	if phase != "run" or _now() < _priority_until or _edge_said:
		_stumble_i = maxi(0, _stumble_i - 1)
		return
	hud.bark("SPK_TOLGA", line, 2.2)


var _kac_kez := 0          # kadırgaya kaç kez yakalandı

## Yakalanan yokuşun başına değil geçtiği son durağa döner (124 m geriden, bütün yolu baştan koşuyordu). Duraklar engellerin
## arasındaki kuru yerler; ilki koşunun başı
const DURAKLAR := [LAND_S + 1.0, 20.0, 40.0, 70.0, 84.0]
const DURAK_PAY := 3.0     # duraktan bu kadar ileride yakalanan bir öncekine döner


func _son_durak(s: float) -> float:
	var son: float = DURAKLAR[0]
	for d: float in DURAKLAR:
		if d <= s - DURAK_PAY:
			son = d
	return son


## Aynı durakta ikinci kez yakalanan, önü açık şeritte başlar: hep aynı engelin karşısında açılıp aynı yerde yakalanmasın
var _onceki_durak := INF
var _ayni_durak := 0

func _baslangic_x(durak: float) -> float:
	_ayni_durak = _ayni_durak + 1 if durak == _onceki_durak else 0
	_onceki_durak = durak
	var en := 0.0
	if _ayni_durak == 0:
		return en
	var en_az := INF
	for x: float in [0.0, Slipway.LANES[0] + 0.4, Slipway.LANES[2] - 0.4]:
		var n := 0.0
		for o in level.obstacles:
			if o["s"] <= durak or o["s"] > durak + 16.0 or o["kind"] in ["rope", "kutuk"]:
				continue
			if o["kind"] == "istif":
				n += 2.0 if x > float(o["x"][0]) - 0.4 and x < float(o["x"][1]) + 0.4 else 0.0
			elif _engel_onde(o, x):
				n += 1.0
		if n < en_az:
			en_az = n
			en = x
	return en


func _caught(s: float) -> void:
	_kac_kez += 1
	if GameState.autotest:
		print("YAKALANDI s=%.1f" % s)
	phase = "caught"
	hits += 1
	_ara_soz = ""
	player.frozen = true
	_bot_birak()
	_kay.birak()
	_istem_yaz("")
	_edge_said = false
	hud.cut_voice()      # söz siyah ekranda sürmesin
	var durak := _son_durak(s)
	var bastan: bool = durak == DURAKLAR[0]
	if GameState.autotest:
		print("DURAK %.1f -> %.1f" % [s, durak])
	await hud.fade_to(1.0, 0.3)
	await hud.card([[tr(GameState.line_variant("UI_CAUGHT_SHIP")), 24, Color(1, 1, 1, 0.9)]], 2.4 if _kac_kez == 1 else 1.4)
	hud.clear_card()
	_gemi_basa(durak - 1.0)
	var bas_x := _baslangic_x(durak)
	player.global_position = level.s_to_world(durak, bas_x, 0.4)
	player.velocity = Vector3.ZERO
	player.face(level.s_to_world(durak + 29.0, bas_x if _ayni_durak > 0 else 0.0, -2.0))
	if GameState.autotest:
		print("DURAK x=%.1f ayni=%d" % [bas_x, _ayni_durak])
	level.reset_obstacles_after(-99.0 if bastan else durak)
	for o in level.obstacles:
		if bastan or o["s"] > durak:
			o.erase("carpti")
	await hud.fade_to(0.0, 0.5)
	_kosu_bas()


func _red_button(delta: float) -> void:
	var pressed := Input.is_action_pressed("red_button")
	if GameState.autotest and GameState.autotest_variant == "red" and _warned:
		pressed = true
	if not warranty:
		# Garanti sonrası basış: sinyal Hikmet'e bir kez gider (Bölüm 4 ile aynı bayrak; §2.2 "en fazla bir kez")
		if pressed and not _after_warranty_said:
			_after_warranty_said = true
			player.press_red(1.0)
			get_tree().create_timer(0.3, false).timeout.connect(func(): player.press_red(0.0))
			if GameState.flags.get("red_after_warranty", false):
				hud.bark("SPK_HIKMET", "D4_H_RED_AGAIN", 3.0)
			else:
				GameState.flags["red_after_warranty"] = true
				GameState.telsiz_bag = mini(5, GameState.telsiz_bag + 1)
				hud.set_signal(GameState.telsiz_bag)
				hud.bark("SPK_HIKMET", "D4_H_RED", 3.5)
			_red_son = _now()
		elif Input.is_action_just_pressed("red_button") and _now() - _red_son > 6.0:
			# Sonraki basışlar da karşılıksız kalmaz (Bölüm 4'teki gibi)
			_red_son = _now()
			player.press_red(1.0)
			get_tree().create_timer(0.3, false).timeout.connect(func(): player.press_red(0.0))
			hud.bark("SPK_HIKMET", "D4_H_RED_AGAIN", 3.0)
		return
	if pressed:
		red_hold += delta
	else:
		red_hold = maxf(0.0, red_hold - delta * 2.0)
	hud.set_red_progress(red_hold / RED_HOLD_SECONDS)
	player.press_red(red_hold / RED_HOLD_SECONDS)
	if red_hold >= RED_HOLD_SECONDS:
		red_hold = 0.0
		_early_end()


func _early_end() -> void:
	phase = "done"
	level.yol_kapat(false)
	hud.show_controls(false)
	player.frozen = true
	_kay.birak()
	hud.cut_voice()
	hud.set_red_progress(0.0)
	hud.set_qte("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	await hud.fade_to(1.0, 0.3, Color.WHITE)
	await _wait(0.6)
	await hud.fade_to(1.0, 0.4)
	await _h("D2_H_24")
	_outcome = "2.5"
	GameState.set_last_final("red_button")
	await hud.card([[tr("UI_EARLY_END"), 26, Color(1, 1, 1, 0.9)]], 3.0)
	hud.clear_card()
	await _end_chapter()


# ================================================================ Haliç

func _swim() -> void:
	level.chase_gap = 99.0
	level.yol_kapat(false)
	_boat_on = true
	player.frozen = true
	player.move_mode = "walk"
	player.gravity_on = false
	player.velocity = Vector3.ZERO
	hud.set_chase("", 0.0)
	hud.set_qte("")
	hud.set_objective("")
	hud.set_red_progress(0.0)
	await _plunge(_atladi)
	# Yokuşta hiç tökezlemeyen suya görülmeden girer: okçular yalnız suyu tarar (_tara_adim)
	_gorundu = hits > 0
	if _gorundu:
		_muhafiz_kos()
	_tara_on = not _gorundu
	_tara_t = 0.0
	if _scripted_swim():
		await _t("D2_T_08")
		await _h("D2_H_09")
		if GameState.autotest_variant in ["chain", "chainfail"]:
			await _zincir(await _chain_scripted(level.swim_start(), level.chain_point()))
		else:
			await _swim_to(_water(_shore_water(_shore_landing())), 3.0)
			await _kiyi()
		return
	# Söz beklenmez: başı sudan çıkar çıkmaz yüzer, Hikmet o sırada anlatır; hangi yana yüzerse o yol
	hud.soz_akisi([["SPK_TOLGA", "D2_T_08"], ["SPK_HIKMET", "D2_H_09"]], {"is": true})
	var temiz := await _swim_free()
	if _yol == "chain":
		await _zincir(temiz)
	else:
		await _kiyi()


var _turn_no := 0

## Bakışı secs saniyede noktaya çevirir. Dönüş eklemelidir (_glance gibi): farenin o sıradaki bakışıyla çekişmez.
## Yeni dönüş süren dönüşü bırakır: ikisi üst üste binince yüzme, hedeften 136 dereceye kadar sapmış bakışla başlıyordu.
## egim: verilirse baş bu eğime de gelir (radyan). serbest: oyuncu serbestken de döner.
func _turn_to(p: Vector3, secs: float, egim := INF, serbest := false) -> void:
	_turn_no += 1
	var no := _turn_no
	var to := p - player.global_position
	var turn := wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI)
	var kalk := 0.0 if egim == INF else egim - player.camera.rotation.x
	var last := {"e": 0.0}
	var tw := create_tween()
	tw.tween_method(func(e: float) -> void:
		if is_instance_valid(player) and (player.frozen or serbest) and no == _turn_no:
			player.rotation.y += (e - float(last["e"])) * turn
			player.camera.rotation.x += (e - float(last["e"])) * kalk
		last["e"] = e, 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


## Devriye kayığı: yüzme boyunca açıkta, kıyıya paralel ağır ağır gidip gelir (kürek çekiyor ama yerinde duruyordu).
## Noktalar kızağın ucuna göre. Zincir yolundaki geçişte yolu _swim_free verir.
const BOAT_START := Vector3(14, 0, -26)
const BOAT_ROUTE := [Vector3(-10, 0, -37), Vector3(-42, 0, -40)]
const BOAT_SPEED := 1.5
var _boat_on := false
var _boat_i := 0


func _boat_point(p: Vector3) -> Vector3:
	var e := level.end_point()
	return Vector3(e.x + p.x, level.water_y, e.z + p.z)


func _boat_place() -> void:
	level.boat.global_position = _boat_point(BOAT_START)
	level.boat.look_at(_boat_point(BOAT_ROUTE[0]), Vector3.UP)


func _boat_tick(delta: float) -> void:
	if not _boat_on or level.boat == null:
		return
	var b := level.boat
	var to: Vector3 = _boat_point(BOAT_ROUTE[_boat_i]) - b.global_position
	to.y = 0.0
	if to.length() < 5.0:
		_boat_i = (_boat_i + 1) % BOAT_ROUTE.size()
		return
	b.rotation.y = rotate_toward(b.rotation.y, atan2(-to.x, -to.z), delta * 0.4)
	b.global_position += -b.global_basis.z * BOAT_SPEED * delta
	_boat_push()


## Kayık oyuncunun içinden geçmesin (kamera gövdeye girip kayık "kayboluyordu"): suyun üstündeyken gövdenin (5.6 m boy,
## küreklerle 3 m en) yanına iter.
func _boat_push() -> void:
	if not player.floating or player.frozen or _dive_t > 0.0:
		return
	var local := level.boat.global_transform.affine_inverse() * player.global_position
	if absf(local.z) < 3.2 and absf(local.x) < 1.7:
		local.x = 1.7 * (1.0 if local.x >= 0.0 else -1.0)
		var out := level.boat.global_transform * local
		player.global_position = Vector3(out.x, player.global_position.y, out.z)


## Geçişin yolu: kayık bulunduğu yerden (gözden kaybolup başka yerde belirmez) yüzenin önündeki noktaya gelir, önünden
## dik geçip geldiği tarafın karşısına açılır, sonra kıyıyla demirli kadırgaların arasından uzaklaşır (düz devam edince karaya çıkıyordu).
## Eskiden noktadan sonra yüzenin üstüne kıvrılıyordu: uyarıyı duyup duran oyuncuya da çarpıyordu. go: yüzenin yönü
func _boat_path(go: Vector3, ahead: Vector3) -> Curve3D:
	var from := level.boat.global_position
	from.y = level.water_y
	var d := from.distance_to(ahead)
	var end_z := level.end_point().z
	var out := Vector3(-go.z, 0.0, go.x)
	if (from - ahead).dot(out) > 0.0:
		out = -out
	var bend := 8.0 if out.z <= 0.0 else clampf((end_z - 6.0 - ahead.z) / maxf(out.z, 0.2), 2.0, 8.0)
	var away := -1.0 if out.x + go.x * 0.8 < 0.0 else 1.0
	var c := Curve3D.new()
	c.bake_interval = 0.4
	c.add_point(from, Vector3.ZERO, -level.boat.global_basis.z * minf(6.0, d * 0.3))
	c.add_point(ahead, -out * minf(20.0, d * 0.75), out * bend)
	c.add_point(Vector3(ahead.x + away * 60.0, level.water_y, clampf(ahead.z + out.z * bend * 0.7, end_z - 32.0, end_z - 13.0)), Vector3(-away * 30.0, 0.0, 0.0))
	return c


## Geçiş: yol ve yüzenin önündeki noktaya kadar uzunluğu. Nokta yüzenin 7 m önünde; 26 m'den uzaktan gelen kayık 3,5
## sn'de yetişemez, nokta yüzenin o sürede varacağı yere kayar.
func _boat_cross(pos: Vector3, goal: Vector3) -> Dictionary:
	var at := Vector3(pos.x, level.water_y, pos.z)
	var go := Vector3(goal.x - pos.x, 0.0, goal.z - pos.z).normalized()
	var ahead := at + go * 7.0
	var path := _boat_path(go, ahead)
	var ln := path.get_closest_offset(ahead)
	if ln > 26.0:
		ahead = at + go * minf(7.0 + (ln - 26.0) * 0.22, 12.0)
		path = _boat_path(go, ahead)
		ln = path.get_closest_offset(ahead)
	return {"path": path, "len": ln}


## Devriyenin dibinde yüzene uyarıyla aynı anda çarpmasın: yol yüzenin üstünden geçiyorsa kayık açılana dek beklenir.
func _boat_clear(pos: Vector3, goal: Vector3) -> bool:
	var at := Vector3(pos.x, level.water_y, pos.z)
	return (_boat_cross(pos, goal)["path"] as Curve3D).get_closest_point(at).distance_to(at) > 5.5


## Kızağın ucundan Haliç'e: fırlayış, havada süzülme, suya çarpma, sualtı, yüzeye çıkış.
## Kesme yok: kamera baştan sona oyuncunun gözünde kalır.
## Kızağın ucundan suya. temiz: zamanında zıpladı, ayaküstü dalar, nefesi tamdır; geç kalan savrularak çakılır, daha derine
## batar, yüzmeye az nefesle başlar.
func _plunge(temiz: bool) -> void:
	hud.show_controls(false)
	# İki el boş: kumanda fırlayışta cebe girer (düşerken, sualtında, yüzerken elde duruyordu); karaya çıkınca geri
	_stow(true)
	var p0 := player.global_position
	var fwd := level.down_dir()
	fwd.y = 0.0
	fwd = fwd.normalized()
	var land := level.swim_start()
	var surf := Vector3(land.x, level.water_y - Player.EYE, land.z)
	var under := surf + Vector3(0, -1.2 if temiz else -2.0, 0) + fwd * 1.2
	var peak := p0.lerp(surf, 0.35) + Vector3(0, 2.4 if temiz else 1.5, 0)
	var yan := 1.0 if randf() < 0.5 else -1.0
	# Çığlık kalkışta başlar, suya çarpınca yarıda kesilir; kollar havada savrulur
	hud.bark("SPK_TOLGA", "D2_T_FALL_SCREAM", 3.0, true)
	if not temiz:
		player.flail(1.4)
	player.dusus_hissi(1.25)      # ortak düşüş hissi: rüzgâr, hafif sarsıntı (çığlık yukarıda)
	# Kadırga da kızağın ucuna kadar gelir, burnu suyun üstünde durur
	var ship_tw := create_tween()
	ship_tw.tween_method(func(v: float):
		ship_s = v
		level.set_ship_s(v), ship_s, Slipway.LENGTH - BOW + 1.5, 4.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	ship_tw.tween_callback(level.stop_haul)
	# Havada: yay çizerek düşer, kamera suya bakar; geç kalanın başı yana savrulur
	var pitch0 := player.camera.rotation.x
	var air := create_tween()
	air.tween_method(func(t: float):
		var a := p0.lerp(peak, t)
		var b := peak.lerp(surf, t)
		player.global_position = a.lerp(b, t)
		# Göz su yüzeyine değdiği an sualtı rengi gelir: bir kare boyunca dip, suyun dışındaymış gibi parlak kum görünüyordu
		_dive_uw = t > 0.6 and a.lerp(b, t).y + Player.EYE < level.water_y + 0.14
		_su_alti_bak()      # aynı karede: tween _process'ten sonra koşar
		player.camera.rotation.x = lerpf(pitch0, -0.8 if temiz else -0.35, smoothstep(0.1, 0.9, t))
		if not temiz:
			player.camera.rotation.z = yan * 0.55 * smoothstep(0.0, 0.8, t), 0.0, 1.0, 1.25).set_trans(Tween.TRANS_LINEAR)
	await air.finished
	# Şap! Çığlık suyla kesilir
	_dive_uw = true
	level.halat_bat()
	hud.cut_voice()
	Audio.sfx("dalis", 0.5 if temiz else 5.5, lerpf(1.0, 1.0 if temiz else 0.8, 0.35))
	level.splash(surf + fwd * 1.8, not temiz)      # çarpış sütunu gözün dibinde değil, biraz önde (iri damlalar kameraya yapışıyordu)
	# Çarpışın halkaları: biri hızla, biri yavaşça açılır (köpük suyun yüzünde bir süre kalır)
	level.ripple(surf + fwd * 0.5, 0.4, 2.6, 1.1, 0.55)
	level.ripple(surf + fwd * 0.5, 0.3, 3.8, 1.9, 0.35)
	player.shake(0.3 if temiz else 1.2)
	var down := create_tween()
	down.tween_property(player, "global_position", under, 0.4 if temiz else 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	down.parallel().tween_property(player.camera, "rotation:x", -0.2, 0.4)
	await down.finished
	level.bubbles(under + Vector3(0, Player.EYE, 0) + fwd * 0.6, 1.0 if temiz else 1.8)
	# Suyun altında dönüp yüzeye kızağa bakarak çıkar: kovalayan kadırganın pruvası kızağın ucunda, tepesinde durur
	var look := level.end_point() + Vector3(0, 3.4, 1.5)
	var to := look - surf
	var yaw := atan2(-to.x, -to.z)
	var yaw0 := player.rotation.y
	var don := create_tween()
	don.tween_method(func(t: float) -> void: player.rotation.y = lerp_angle(yaw0, yaw, t), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	don.parallel().tween_property(player.camera, "rotation:z", 0.0, 0.9)
	await _wait(0.35 if temiz else 0.9)
	_dive_uw = false      # bundan sonrası gözün gerçek yüksekliği: baş sudan çıkmışken gemi de gökyüzü de mavi camın ardındaydı
	var up := create_tween()
	up.tween_property(player, "global_position", _water(land), 0.7).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	up.parallel().tween_property(player.camera, "rotation:x", atan2(look.y - level.water_y, Vector2(to.x, to.z).length()), 0.7)
	up.parallel().tween_method(func(_k: float) -> void: _su_alti_bak(), 0.0, 1.0, 0.7)
	await up.finished
	_breath = 1.0 if temiz else 0.35
	level.splash(surf - fwd * 0.9)
	level.ripple(surf, 0.4, 2.6, 1.8, 0.55)
	Audio.sfx("dok", -5.0, 1.10)
	player.floating = true
	player.camera.rotation.z = 0.0
	# Başı sudan çıktı: saçından gözünün önüne su damlar
	level.drips(player, 2.5, player.camera)


func _water(p: Vector3) -> Vector3:
	return Vector3(p.x, level.water_y - Player.EYE + 0.25, p.z)


func _swim_to(target: Vector3, seconds: float) -> void:
	player.face(Vector3(target.x, level.water_y + 1.0, target.z))
	if GameState.autotest:
		player.global_position = target
		await get_tree().process_frame
		return
	var tw := create_tween()
	tw.tween_property(player, "global_position", target, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished


# ---------------------------------------------------------------- kıyı

const KACIS_SN := 11.0           # kıyıda kovalanan bu kadar süre açık alanda kaçabilir; sonra askerler hızlanır (yakalanma hikâyedir)
const KIYI_X := [6.8, 49.0]      # kaçılan kumsal: kızağın ucuna göre (batıda kızağın duvarı, doğuda dik yar)
const KIYI_SU := -2.3            # kızağın ucunun bu kadar açığından öteye (derine) gidemez
const SAKLAN := Vector2(9.6, 2.2)      # kaçışın sonu: kızağın dibindeki fıçıların arkası (kızağın ucuna göre x, z)
const SAKLAN_M := 2.7            # bu kadar yaklaşan çömelebilir (fıçıların önünden de)
const SAKLAN_FICI := [[Vector3(0.95, 0, -0.32), false, 15.0], [Vector3(1.02, 0, 0.38), false, 80.0], [Vector3(0.93, 0, 1.08), false, 140.0], [Vector3(1.75, 0, 0.75), true, 70.0]]      # [yer, yatık, dönüş]; suya bakan yanı kızağın kendi fıçıları kapatır
const ENSEDE := 4.5              # en yakın asker bundan yakınsa çömelmek işe yaramaz: önce arayı açmalı
const KESEN_BEKLE := 8.0         # önünü kesen asker bu kadar yaklaşınca fırlar: düz üstüne koşan tutulur, son anda yana kaçan geçer

var _guards: Array[Soldier] = []  # kıyı karakolunun iki askeri: baştan yerlerinde (_place_watchers)
var _karada := false
var _son_kuru := Vector3.ZERO
var _teslim := false
var _kiyida_kacti := false       # görüldü, kovalandı ama fıçıların ardında izini kaybettirdi


func _saklan_yeri() -> Vector3:
	var e := level.end_point()
	return Vector3(e.x + SAKLAN.x, _kum_y(e.x + SAKLAN.x, e.z + SAKLAN.y) + 0.03, e.z + SAKLAN.y)


## Karaya çıkış ve sonrası: görülmeden çıkan fıçıların ardına çömelir (2.2); görülenin peşine karakolun iki askeri düşer: tutulursa
## 2.1, kızağın dibindeki fıçılara varıp saklanırsa o da 2.2
func _kiyi() -> void:
	GameState.flags["ch2_route"] = "shore"
	var landing := _shore_landing()
	if _scripted_swim():
		player.global_position = landing
	elif not _gorundu:
		await _wade(landing)
	_kiyiya_bas(landing, not _gorundu)
	if not _gorundu:
		_outcome = "2.2"
		GameState.flags["ch2_sneaked"] = true
		# Hasan ile Hüseyin ilerde kendi aralarında konuşur (yüzerken de oradaydılar); Tolga'yı görmezler
		if Stage.fast():
			player.face(_shore_look(landing))
		_hide_out(landing)
		await _wait(0.6)
		await _say("SPK_HASAN", "D2_HA_11")
		await _say("SPK_HUSEYIN", "D2_HU_12")
		await _say("SPK_HASAN", "D2_HA_13")
		await _t("D2_T_10")
		player.sit_view(false)
		return
	_outcome = "2.1"
	var tutan := await _kovalamaca()
	if tutan == null:
		await _fici_ardi()
		return
	await _yakala(tutan, "D2_S_16", 4.0, 0.6)


## Kaçtı (2.2): fıçıların ardına çömelir; iki asker fıçıların önüne dek gelir, bakınır, görmemiş olmaya karar verip döner
func _fici_ardi() -> void:
	_outcome = "2.2"
	_kiyida_kacti = true
	GameState.flags["ch2_sneaked"] = true
	var yer := _saklan_yeri()
	player.sit_view(true)
	Audio.sfx("cloth", -6.0, 0.9)
	if Stage.fast():
		player.global_position = yer
	else:
		var tw := create_tween()
		var p := player.global_position
		if p.x - yer.x > 0.5:      # fıçıların önünden geldi: yanlarından dolanır
			var yan := Vector3(yer.x + 0.7, 0.0, yer.z + 1.85)
			yan.y = _kum_y(yan.x, yan.z) + 0.03
			tw.tween_property(player, "global_position", yan, maxf(p.distance_to(yan) / 5.0, 0.1))
			p = yan
		tw.tween_property(player, "global_position", yer, maxf(p.distance_to(yer) / 4.0, 0.15)).set_ease(Tween.EASE_OUT)
		_turn_to(yer + Vector3(6.0, 1.2, 1.6), 0.8, deg_to_rad(-3.0))
		await tw.finished
	var gel := [0]
	for i in 2:
		var g := _guards[i]
		g.look_target = null
		var q := yer + (Vector3(3.3, 0.0, 0.9) if i == 0 else Vector3(4.3, 0.0, 2.1))
		(func() -> void:
			await _wait(0.35 * i)
			await Stage.walk_on_ground(g, q, _kum_y, 3.6, yer + Vector3(0.0, 1.0, 0.0) if i == 0 else yer + Vector3(-2.0, 1.4, 6.0))
			gel[0] += 1).call()
	while gel[0] < 2:
		await get_tree().process_frame
	await _wait(0.7)
	(_guards[1] as Soldier).look_target = _guards[0]
	await _say("SPK_SOLDIER", "D_WIT_3")
	for i in 2:      # geldikleri yere dönerler
		_guards[i].look_target = null
		Stage.walk_on_ground(_guards[i], yer + Vector3(17.0 + 1.6 * i, 0.0, 0.3 * i), _kum_y, 1.7)
	await _wait(1.6)
	await _t("D2_T_10")
	player.sit_view(false)


## Karakolun askerlerinden biri çıkanın ardında, öteki yolunun ortasında bekler (_muhafiz_git). Tolga kumsal boyunca kızağın dibindeki
## fıçılara koşar: düz üstüne koşan tutulur, son anda yana sapan geçer; varınca E ile çömelir ve izini kaybettirir.
## E ile ellerini kaldıran, köşeye sıkışan ya da KACIS_SN dolunca yetişilen yakalanır. Döner: tutan asker; kaçtıysa null.
func _kovalamaca() -> Node3D:
	for w in _watchers():
		w.look_target = player
	for g in _guards:
		g.look_target = player
		Stage.face(g, player.global_position)
	if Stage.fast() and GameState.autotest_variant != "swimkac":
		await _say("SPK_SOLDIER", "D2_S_14" if GameState.flags.get("fez", true) else "D2_S_14_NOFEZ")
		await _t("D2_T_15")
		return _guards[0]
	(_guards[0] as Soldier).emote("point")
	# Ateşin başındaki ikizler irkilip yoldan çekilir
	for w in _watchers():
		Stage.walk_on_ground(w, w.global_position + Vector3(0.4, 0.0, 1.9), _kum_y, 2.6, player.global_position)
	hud.soz_akisi([["SPK_SOLDIER", "D2_S_14" if GameState.flags.get("fez", true) else "D2_S_14_NOFEZ"], ["SPK_TOLGA", "D2_T_15"]], {"is": true})
	var yer := _saklan_yeri()
	hud.set_objective(tr("UI_OBJ2_KIYI2"), yer + Vector3(0, 0.9, 0), 0.0)
	player.gravity_on = false      # yüksekliği _kara_adim verir: görünen kum çarpışma yüzeyiyle aynı değil
	player.move_mode = "walk"
	player.speed_mult = 1.0
	player.frozen = false
	_son_kuru = player.global_position
	_son_kuru.y = _kum_y(_son_kuru.x, _son_kuru.z)
	_karada = true
	_teslim = false
	var e := level.end_point()
	var k: Node = Kovalayan.kur(self, _guards, {"kes": yer, "basla": 1.3, "arali": 0.7, "kesen_bekle": KESEN_BEKLE,
		"hiz": 4.1, "kesen_hiz": 4.3, "zemin": func(x: float, z: float) -> float: return _alcak_ust(Vector3(x, 0.0, z), _kum_y(x, z)), "engel": 1, "gor": 14.0})
	var yol := _okcular_cekil()
	var tutan := [null]
	k.yakaladi.connect(func(kim: Node3D) -> void: tutan[0] = kim)
	var t := 0.0
	var bot := GameState.autotest
	var saklandi := false
	while tutan[0] == null and not _teslim and not saklandi:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		var q := player.global_position
		var ara := minf(_guards[0].global_position.distance_to(q), _guards[1].global_position.distance_to(q))
		var fici := Vector2(q.x - yer.x, q.z - yer.z).length() < SAKLAN_M
		hud.set_chase(tr("UI_CHASE2_ASKER"), k.yakinlik)
		if fici:
			hud.set_prompt(tr("UI_E_COMEL2" if ara > ENSEDE else "UI_OBJ2_YAKIN"))
		else:
			hud.set_prompt(tr("UI_E_EL_KALDIR") if t > 1.5 else "")
		if t > KACIS_SN:
			k.ayar["hiz"] = float(k.ayar["hiz"]) + 0.45 * dt
			k.ayar["kesen_hiz"] = float(k.ayar["kesen_hiz"]) + 0.45 * dt
		if t > 1.5 and Input.is_action_just_pressed("interact") or bot and fici:
			if fici and ara > ENSEDE:
				saklandi = true
			elif not fici:
				_teslim = true
		if bot:
			_kacis_botu(t)
	k.dur()
	yol.queue_free()
	if bot:
		for a in ["move_forward", "sprint"]:
			Input.action_release(a)
		print("KACIS sure=%.1f teslim=%s saklandi=%s yer=%s" % [t, _teslim, saklandi, (player.global_position - e).snapped(Vector3.ONE * 0.1)])
	hud.set_prompt("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	player.frozen = true
	_karada = false
	if saklandi:
		player.velocity = Vector3.ZERO
		return null
	if tutan[0] == null:      # elini kaldırdı: en yakındaki gelir
		player.free_hold = FREE_HOLD
		tutan[0] = _guards[0] if _guards[0].global_position.distance_to(player.global_position) < _guards[1].global_position.distance_to(player.global_position) else _guards[1]
	while hud.chain_busy():      # "Ben casus değilim…" bitsin
		await get_tree().process_frame
	return tutan[0]


## Karaya çıkanı askerler kovalar: okçular yayı indirip arkasından bakar, koştuğu çizgide duran kenara çekilir (dar kumsalda yolun
## ortasında heykel gibi duruyor, kaçanın yüzüne giriyorlardı)
func _okcular_cekil() -> Node:
	var l: Array = []
	for a: Dictionary in _archers:
		if is_instance_valid(a["sol"]):
			_archer_lock(a, false)
			a["state"] = "birak"
			(a["sol"] as Soldier).look_target = player
			l.append(a["sol"])
	return OnunuAc.kur(self, player, func() -> Vector3:
		var v := player.velocity * Vector3(1, 0, 1)
		return player.global_position + (v.normalized() if v.length() > 1.0 else Vector3.LEFT) * 11.0, l, {"en": 1.0, "bosluk": 0.45, "arka": 0.0, "hiz": 3.0, "bak": player,
		"zemin": _kum_y, "uygun": func(q: Vector3) -> bool:
			var y := _kum_y(q.x, q.z)
			return y > level.water_y + 0.05 and absf(y - player.global_position.y) < 1.8 and _hat_bos(q, q)})


## Bot kaçışı: dümdüz fıçılara koşar (önündeki asker onu tutar: swimshore 2.1); "swimkac" askere 5 m kala yana sapar, geçer, saklanır (2.2)
func _kacis_botu(t: float) -> void:
	var e := level.end_point()
	var q := player.global_position
	var yer := _saklan_yeri()
	var hedef := yer
	if q.distance_to(yer) > 5.0:
		for dz: float in [2.6, 1.9, 1.0, 3.4, 0.2, -0.6, -1.4]:      # oyuncu gibi kuru kumdan koşar (sığ su yavaşlatır)
			var p := Vector3(q.x - 3.0, q.y, e.z + dz)
			if _hat_bos(q, p):
				hedef = p
				break
	if GameState.autotest_variant == "swimkac":
		var v := _guards[1].global_position - q
		if v.x < 0.5 and v.x > -5.0:
			var yan := 1.0 if v.z < 0.0 else -1.0
			var kiyi := e.z + (KIYI_SU + 1.6 if yan < 0.0 else 6.5)
			if absf(kiyi - _guards[1].global_position.z) < 2.4:      # o yan dar: öbür yandan
				yan = -yan
			hedef = Vector3(q.x - 1.8, q.y, _guards[1].global_position.z + yan * 3.2)
	player.face(Vector3(hedef.x, player.camera.global_position.y, hedef.z))
	Input.action_press("move_forward")
	if t > 0.6:
		Input.action_press("sprint")


## Karada her kare: oyuncunun yüksekliği görünen kumdan; derin suya, dik yara ve kumsalın dışına çıkamaz
func _kara_adim(delta: float) -> void:
	var q := player.global_position
	var e := level.end_point()
	q.x = clampf(q.x, e.x + KIYI_X[0], e.x + KIYI_X[1])
	q.z = maxf(q.z, e.z + KIYI_SU)
	var y := _kum_y(q.x, q.z)
	var yol := Vector2(q.x - _son_kuru.x, q.z - _son_kuru.z).length()
	if yol > 0.1:
		if y - _son_kuru.y > yol * 1.1:
			q.x = _son_kuru.x
			q.z = _son_kuru.z
			y = _son_kuru.y
		else:
			_son_kuru = Vector3(q.x, y, q.z)
	var derin := level.water_y - y
	player.speed_mult = lerpf(1.0, 0.5, smoothstep(0.1, 0.8, derin))
	y = _alcak_ust(q, y, Vector3(player.velocity.x, 0.0, player.velocity.z).normalized() * 0.42)
	player.global_position = Vector3(q.x, move_toward(q.y, y + 0.03, delta * 3.5), q.z)


## Yolun üstündeki alçak şeye (iskelenin rampası, kalas) koşarken basılır: kaçan, dizinden alçak iskeleye toslayıp kalıyordu
func _alcak_ust(q: Vector3, y: float, ileri := Vector3.ZERO) -> float:
	var uz := get_world_3d().direct_space_state
	for p: Vector3 in [q, q + ileri]:
		var r := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.55, p.z), Vector3(p.x, y + 0.02, p.z), 1, [player.get_rid()])
		var h := uz.intersect_ray(r)
		if not h.is_empty() and (h["normal"] as Vector3).y > 0.7 and not hud._is_person_part(h["collider"]):
			y = maxf(y, (h["position"] as Vector3).y)
	return y


## Kumsalda basılan yer: çardağın damı, kayığın üstü gibi yüksek örtüler zemin sayılmaz
func _kum_y(x: float, z: float) -> float:
	var h := level.surface_h(x, z)
	var g := _ground_y(x, z)
	return g if g - h < 0.6 else h


## Suda yakalanan kolundan kuma çekilir: asker suyun içinde, boyu Tolga'nın göğsünde kalıyordu
func _kuma_cek(tutan: Node3D) -> void:
	var q := player.global_position
	for i in 14:
		if _kum_y(q.x, q.z) > level.water_y + 0.12:
			break
		q.z += 0.4
	q.y = _kum_y(q.x, q.z) + 0.03
	var uz := q.distance_to(player.global_position)
	if uz < 0.3:
		return
	if Stage.fast():
		player.global_position = q
		return
	Stage.walk_on_ground(tutan, q + (tutan.global_position - q).normalized() * 1.1, _kum_y, 2.4, q)
	player.shake(0.4)
	Audio.sfx("dok", -4.5, 1.04)
	var tw := create_tween()
	tw.tween_property(player, "global_position", q, uz / 2.2).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Tutanın duracağı yan: ona en yakın yönler içinde zemini oyuncununkiyle aynı yükseklikte ve boş olanı
func _duz_yan(at: Vector3, tutan: Node3D) -> Vector3:
	var v := (tutan.global_position - at) * Vector3(1, 0, 1)
	v = v.normalized() if v.length() > 0.05 else _cam_fwd(at)
	var en := v
	var en_p := INF
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var y := v.rotated(Vector3.UP, a)
		var q := at + y * 1.15
		var gy := _kum_y(q.x, q.z)
		var puan := absf(gy - at.y) * 4.0 + absf(a) * 0.25 + (1.5 if gy < level.water_y + 0.05 else 0.0) + (3.0 if not _hat_bos(q, q) else 0.0)
		if puan < en_p:
			en_p = puan
			en = y
	return en


## Yakalanış: tutan asker önüne gelip bir kolundan kavrar, öbürü iki adım geride durur (ikisi birden kameranın dibine
## girince biri yüzüyle öbürü göğsüyle ekranı kapatıyordu)
func _yakala(tutan: Node3D, soz: String, tut_sn: float, bekle: float) -> void:
	await _kuma_cek(tutan)
	var at := player.global_position
	var oteki: Node3D = _guards[1] if tutan == _guards[0] else _guards[0]
	if not Stage.fast():
		await _turn_to(at + _duz_yan(at, tutan) * 3.0 + Vector3(0, 1.3, 0), 0.4, -0.06)
	player.look_lock = true       # asker yerleşene dek (en çok ~3 sn) bakış sabit; sonra _seize_release_lock
	_lock_t0 = Time.get_ticks_msec()
	var fwd := _cam_fwd(at)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var geri := at + fwd * 3.1 + side * 1.35
	for o: Vector2 in [Vector2(3.1, 1.35), Vector2(3.1, -1.35), Vector2(3.6, 0.9), Vector2(3.6, -1.6), Vector2(2.6, 1.7)]:
		var q := at + fwd * o.x + side * o.y
		q.y = _kum_y(q.x, q.z)
		if absf(q.y - at.y) < 0.9 and _hat_bos(q, q):
			geri = q
			break
	Stage.walk_on_ground(oteki, geri, _kum_y, 3.0, at + Vector3(0, 1.4, 0))
	var bir: Array[Node3D] = [tutan]
	_seize(bir, at)
	await _seize_done(bir)
	_grab_arms(bir, tut_sn)
	player.shake(0.15)
	await _say("SPK_SOLDIER", soz)
	await Handover.wait(self, 0.05 if Stage.fast() else bekle)
	await _budget()
	_seize_report()
	player.free_hold = Vector3.INF
	player.look_lock = false
	for g in _guards:
		g.queue_free()
	_guards.clear()


## Kıyıya varınca ekran sudayken kararmaz: Tolga'nın ayağı kuma değer, sudan doğrulup kumsala doğru yürür.
func _wade(landing: Vector3) -> void:
	if Stage.fast():
		return
	var a := player.global_position
	var yol := _cikis_yolu(a, landing)
	var kiyi := _shore_look(landing)
	player.pinned = true
	player.look_lock = true
	var i := 0
	while i < yol.size() and is_instance_valid(player):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		var q := player.global_position
		var to := Vector3(yol[i].x - q.x, 0.0, yol[i].z - q.z)
		var kalan := to.length()
		# Baş yürünen yöne döner, son adımlarda kıyıya bakar (yan yan kayıyordu)
		var bak := to
		if i == yol.size() - 1 and kalan < 2.0:
			bak = Vector3(kiyi.x - q.x, 0.0, kiyi.z - q.z)
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-bak.x, -bak.z), 1.0 - exp(-dt * 3.0))
		player.camera.rotation.x = lerpf(player.camera.rotation.x, -0.08, 1.0 - exp(-dt * 3.0))
		var adim := (1.5 if player.floating else 2.0) * dt
		if kalan <= adim + 0.05:
			i += 1
			continue
		q += to / kalan * adim
		var y := maxf(a.y, _ground_y(q.x, q.z) + 0.03)
		if player.floating and y > a.y + 0.12:
			player.floating = false
			Audio.sfx("splash", -14.0, 0.95)
			level.ripple(Vector3(q.x, 0, q.z), 0.4, 2.2, 1.5, 0.5)
		player.global_position = Vector3(q.x, move_toward(player.global_position.y, y, dt * 2.5), q.z)
	player.look_lock = false
	player.pinned = false


## Sudan çıkış yolu: eşyanın (çardak, sedir, ağ, çekili kayık) içinden geçmeyen düz ya da tek dirsekli çizgi.
func _cikis_yolu(a: Vector3, b: Vector3) -> Array[Vector3]:
	if _hat_bos(a, b):
		return [b]
	var yon := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
	var yan := Vector3(-yon.z, 0.0, yon.x)
	for u: float in [2.0, -2.0, 3.0, -3.0, 4.5, -4.5, 6.0, -6.0, 7.5, -7.5]:
		for t: float in [0.6, 0.35, 0.8]:
			var v := a.lerp(b, t) + yan * u
			if _hat_bos(a, v) and _hat_bos(v, b):
				return [v, b]
	return [b]


## a'dan b'ye yürüyen birinin gövdesi bir şeye değer mi (görünen küçük eşya ve katılar; kişiler ve arazi sayılmaz)
func _hat_bos(a: Vector3, b: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var sq := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.38
	sq.shape = ball
	sq.exclude = [player.get_rid()]
	var n := maxi(1, int(ceilf(Vector2(b.x - a.x, b.z - a.z).length() / 0.4)))
	var esya := _yakin_esya((a + b) * 0.5, Vector2(b.x - a.x, b.z - a.z).length() * 0.5 + 2.0)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var y := maxf(_ground_y(p.x, p.z), level.water_y - 0.9)
		var kutu := AABB(Vector3(p.x - 0.36, y + 0.3, p.z - 0.36), Vector3(0.72, 1.5, 0.72))
		for k: AABB in esya:
			if k.intersects(kutu):
				return false
		sq.transform = Transform3D(Basis(), Vector3(p.x, y + 1.0, p.z))
		for h: Dictionary in space.intersect_shape(sq, 8):
			if h["collider"] is Node3D and not hud._is_person_part(h["collider"]):
				return false
	return true


func _yakin_esya(orta: Vector3, r: float) -> Array[AABB]:
	var out: Array[AABB] = []
	for n: GeometryInstance3D in _kiyi_esyasi():
		if not is_instance_valid(n) or not n.is_visible_in_tree() or n is MultiMeshInstance3D:
			continue
		var b := n.global_transform * n.get_aabb()
		if b.size.x > 25.0 or b.size.z > 25.0:
			continue
		if b.grow(r).has_point(Vector3(orta.x, b.get_center().y, orta.z)):
			out.append(b)
	return out


## Kıyıda yer seçerken bakılan görünür parçalar. Gezen kişiler, kuşlar ve kayık sayılmaz: çıkış yeri her koşuda aynı olsun
## (geçen bir asker yüzünden çardağın altı seçiliyordu).
func _kiyi_esyasi() -> Array:
	if _shore_props.is_empty():
		for n in level.find_children("*", "GeometryInstance3D", true, false):
			var u: Node = n
			while u != null and u != level and not (u is Soldier or u is Person or u == level.boat or u == level.ship):
				u = u.get_parent()
			if u == level or u == null:
				_shore_props.append(n)
	return _shore_props.filter(func(n) -> bool: return is_instance_valid(n))


## Kıyıda konuşan Hasan ile Hüseyin yakalama sırasında silinmez: kenara çekilip dönüp bakarlar (askerlerin yolunu ve
## kadrajı kapatmadan). Yer bulunamazsa görünmezler.
func _gozcu_cekil(landing: Vector3, guards: Array[Node3D]) -> void:
	var fwd := _cam_fwd(landing)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var dolu: Array[Vector3] = []
	for g in guards:
		dolu.append(g.global_position)
	if _watch_fire:
		dolu.append(_watch_fire.global_position)
	for w in _watchers():
		var kondu := false
		for o: Vector2 in [Vector2(5.4, 2.5), Vector2(5.4, -2.5), Vector2(6.6, 2.7), Vector2(6.6, -2.7), Vector2(4.6, 2.9), Vector2(4.6, -2.9), Vector2(8.0, 2.2), Vector2(8.0, -2.2)]:
			var p := landing + fwd * o.x + side * o.y
			p.y = _ground_y(p.x, p.z)
			if absf(p.y - landing.y) > 1.2 or p.y < level.water_y + 0.1 or not _hat_bos(p, p):
				continue
			var yakin := false
			for d in dolu:
				if Vector2(d.x - p.x, d.z - p.z).length() < 1.2:
					yakin = true
			if yakin:
				continue
			w.global_position = p
			w.look_target = player
			w.face_toward(landing)
			dolu.append(p)
			kondu = true
			break
		w.visible = kondu


## Gizlice çıkış (2.2): Tolga kıyıdaki fıçıların ardına çömelir; okçular onu yitirmiş, uzakta suyu arar. Eskiden az önce
## ok atanlar 9 m ötede yayı gerili ona bakarken ayakta "Kimse görmedi" diyordu.
func _hide_out(landing: Vector3) -> void:
	var fwd := _shore_look(landing) - landing
	fwd.y = 0.0
	fwd = fwd.normalized()
	player.sit_view(true)
	_turn_to(landing + fwd * 6.0, 0.5, deg_to_rad(-2.0))
	var w := _watchers()
	if w.size() >= 2:
		w[0].face_toward(w[1].global_position)
		w[1].face_toward(w[0].global_position)
	_archers_lose(landing, fwd)


## Okçular yüzeni yitirir: gerili yay iner, oldukları yerde suyu tararlar (sırtları çıkış yerine dönük).
func _archers_lose(landing: Vector3, fwd: Vector3) -> void:
	for i in _archers.size():
		var a: Dictionary = _archers[i]
		var sol: Soldier = a["sol"]
		if not is_instance_valid(sol):
			continue
		_archer_lock(a, false)
		a["state"] = "lost"
		var away := signf((sol.global_position - landing).dot(fwd))
		a["yaw"] = atan2(fwd.x * away * 0.8, fwd.z * away * 0.8 - 0.75)
		sol.global_rotation = Vector3(0, a["yaw"], 0)
		a["t"] = randf() * TAU


## Kıyıya çıkış: oyuncu kuru zemine oturur ve yer çekimi açılır (suda kapalı kalmıştı). Sudan çıkan ıslaktır:
## giysisinden ve saçından su damlar, ayağının altında su birikir, sudan buraya ıslak ayak izleri uzanır (eskiden
## kararmadan kupkuru çıkıyordu).
func _land_on_shore() -> Vector3:
	var landing := _shore_landing()
	player.global_position = landing
	_kiyiya_bas(landing)
	return landing


## iz: sudan çıkış yerine kadar ıslak ayak izleri (kovalanan başka yöne koşar, izi olmaz)
func _kiyiya_bas(landing: Vector3, iz := true) -> void:
	player.floating = false
	player.gravity_on = true
	_stow(false)
	level.drips(player, 9.0, player.camera)
	if not iz:
		return
	level.wet_spot(Vector3(landing.x, _ground_y(landing.x, landing.z), landing.z), Vector2(1.1, 0.8), randf() * TAU, 40.0)
	var from := _shore_water(landing)
	var dir := Vector3(landing.x - from.x, 0.0, landing.z - from.z)
	if dir.length() > 0.5:
		var n := dir.normalized()
		var lat := Vector3(-n.z, 0.0, n.x)
		var yaw := atan2(n.x, n.z)
		# Islak ayak izleri: çıplak ayak biçimi (topuk, taban, parmaklar), sol-sağ sırayla, adım 0,58 m, yürüyüş yönünde,
		# zemine yatık; sudan çıkış çizgisinden çıkış yerine, sonra kururlar
		var k := 0
		var ln := Vector3(landing.x - from.x, 0, landing.z - from.z).length()
		var d := 0.3
		while d < ln - 0.2:
			var q := from + n * d + lat * (0.1 if k % 2 == 0 else -0.1)
			var gy := _ground_y(q.x, q.z)
			if gy > level.water_y + 0.05:
				var nr := Vector3(_ground_y(q.x - 0.25, q.z) - _ground_y(q.x + 0.25, q.z), 0.5, _ground_y(q.x, q.z - 0.25) - _ground_y(q.x, q.z + 0.25)).normalized()
				level.wet_foot(Vector3(q.x, gy, q.z), yaw + (0.08 if k % 2 == 0 else -0.08), k % 2 == 0, 45.0, nr)
			k += 1
			d += 0.58


var _landing := Vector3.INF

## Kıyıda çıkılacak yer (bir kez seçilir). Kızağın ucunun yanındaki kıyı dik ve tezgâhlarla dolu: suyun hemen
## üstündeki, düz, üstü ve önü boş ilk yer seçilir (eskiden su altındaki kuma, sonra yamaca ve tezgâh altına iniliyordu).
func _shore_landing() -> Vector3:
	if _landing != Vector3.INF:
		return _landing
	var sp := level.shore_point()
	var first := Vector3.INF
	# Önce karakolun ötesi: 45 m'lik yüzüş kıyıdaki okçuların önünden geçer, çıkınca önünde koşulacak kumsal kalır
	for dx: float in [30.5, 29.0, 32.0, 27.5, 1.5, -1.5, 4.5, 7.5, 10.5, 13.5, 16.5, 19.5, -27.0, -30.0, -24.0, -33.0, -21.0, -36.0]:
		var p := Vector3(sp.x + dx, 0.0, sp.z + 3.2)
		if absf(p.x - level.end_point().x - 33.0) < 4.5:
			continue      # kıyı karakolunun içi: çardağın, sedirin ve ağın arasından çıkılıyordu
		for i in 60:
			if _ground_y_path(p.x, p.z) > level.water_y + 0.25:
				break
			p.z += 0.5
		p.z += 1.0
		p.y = _ground_y_path(p.x, p.z) + 0.05
		if first == Vector3.INF:
			first = p
		if _spot_clear(p):
			_landing = p
			break
	if _landing == Vector3.INF:
		_landing = first
	if GameState.autotest:
		print("SHORE landing=%s fallback=%s" % [_landing, _landing == first and not _spot_clear(first)])
	return _landing


## Çıkış yerinin önündeki su (yüzme hedefi): kıyıdan suya doğru (-z) yeterince derin ilk nokta.
func _shore_water(landing: Vector3) -> Vector3:
	var p := landing
	for i in 40:
		if _ground_y_path(p.x, p.z) < level.water_y - 0.6:
			break
		p.z -= 0.5
	return p + Vector3(0, 0, -1.5)


## Kıyıdaki Hasan ile Hüseyin (Slipway'in kıyı askerleri): çıkış yerinin 4-5 m önünde, birbirlerine dönük konuşur.
## Yüzerken de orada görünürler.
func _place_watchers() -> void:
	var landing := _shore_landing()
	var fwd := _shore_look(landing) - landing
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var pos: Array[Vector3] = []
	# Kıyı boyunca çapraz (aynı yükseklik çizgisine yakın): tam yan yana dururlarsa yamaçta biri ötekinin metrelerce altında kalıyordu
	for o: Vector2 in [Vector2(4.0, -0.45), Vector2(4.9, 0.85)]:
		var p := landing + fwd * o.x + side * o.y
		pos.append(Vector3(p.x, _ground_y(p.x, p.z), p.z))
	var w := _watchers()
	for i in mini(2, w.size()):
		w[i].global_position = pos[i]
		w[i].face_toward(pos[1 - i])
	# Konuşurken de birbirlerine bakarlar (HUD konuşanı oyuncuya çeviriyordu: "kimse görmedi" derken Tolga'ya bakıyorlardı)
	if w.size() >= 2:
		w[0].look_target = w[1]
		w[1].look_target = w[0]
		# Hüseyin'in karıştırdığı küçük ateş: taş halka, kütükler, alev ve ince duman (Hasan suyu gözlerken)
		if _watch_fire == null:
			var f: Vector3 = pos[1] + (pos[0] - pos[1]).normalized().rotated(Vector3.UP, 1.2) * 0.75
			f.y = _ground_y(f.x, f.z)
			_watch_fire = Node3D.new()
			level.add_child(_watch_fire)
			_watch_fire.global_position = f
			if load("res://scripts/level/mutfak.gd").acik():      # köz, taş halkası, öbek alev (altı küre, üç çapraz çubuk ve düz alev levhasıydı)
				load("res://scripts/level/mutfak.gd").yer_ocagi(_watch_fire, 0.27, 21)
			else:
				for a in 6:
					var ang := TAU * a / 6.0
					Props.ball(_watch_fire, 0.09, Vector3(cos(ang) * 0.28, 0.04, sin(ang) * 0.28), Color("7a766c"), Vector3(1, 0.7, 1), 6)
				for a in 3:
					Props.cyl(_watch_fire, 0.04, 0.5, Vector3(0, 0.08, 0), Color("4a3422"), Vector3(80, a * 60.0, 0), 6)
				Props.bake_static(_watch_fire, _watch_fire.get_children())
				Flame.add(_watch_fire, Vector3(0, 0.12, 0), 0.28, 0.42)
			Vfx.smoke_wisp(_watch_fire, f + Vector3(0, 0.55, 0), 2.6)
			# Elinde ateşi karıştırdığı değnek (her karede elden közün içine)
			_watch_stick = Node3D.new()
			level.add_child(_watch_stick)
			Props.cyl(_watch_stick, 0.018, 0.95, Vector3(0, 0, 0), Color("5a3e26"), Vector3.ZERO, 5)
			EsyaModel.k38_el(_watch_stick, "degnek", Transform3D(Basis.from_scale(Vector3(0.85, 0.63, 0.85)), Vector3.ZERO))
			_watch_stick.visible = false
	_place_archers(landing, fwd)
	_karakol_askerleri()
	# Görülmeden çıkanın ardına çömeldiği fıçılar baştan orada (kararmada beliriyorlardı)
	_fici(landing + fwd * 1.35 - side * 0.62, false, 20.0)
	_fici(landing + fwd * 1.5 + side * 0.2, false, 75.0)
	_fici(landing + fwd * 2.0 + side * 0.58, true, 100.0)      # su yanı açık kalır: kovalanan kızağa oradan koşar
	# Kovalananın saklandığı yer: kızağın dibinde dizili fıçılar (_saklan_yeri'nin önü ve yanı)
	if landing.x - level.end_point().x > 30.0:
		var sy := _saklan_yeri()
		for o: Array in SAKLAN_FICI:
			_fici(sy + (o[0] as Vector3), o[1], o[2])
	# Kameranın ve karakterlerin durduğu yerlerden 1,3 m içinde ot/çalı kalmaz (tur 3: kameranın dibinde dev yaprak)
	if not _cleared:
		_cleared = true
		var pts: Array = [landing]
		var wat := _shore_water(landing)
		for i in 12:
			pts.append(wat.lerp(landing, i / 11.0))
		for i in 8:
			pts.append(landing + fwd * (0.8 * i))
		pts.append_array(pos)
		for a: Dictionary in _archers:
			pts.append((a["sol"] as Node3D).global_position)
		if _watch_fire:
			pts.append(_watch_fire.global_position)
		var n := level.clear_detail_near(pts, 1.3)
		if GameState.autotest:
			print("SHORE cleared %d grass" % n)


## Kıyıya fıçı koyar; içinden geçilmez (yalnız görüntüydü: kaçan da kovalayan da fıçının içinden koşuyordu)
func _fici(yer: Vector3, yatik: bool, donus: float) -> void:
	level._shore_barrel(yer, yatik, donus)
	var y := level.surface_h(yer.x, yer.z)
	var g := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = Vector3(0.8, 0.66, 0.62) if yatik else Vector3(0.58, 0.8, 0.58)
	s.shape = k
	s.position = Vector3(0.4 if yatik else 0.0, k.size.y * 0.5, 0.0)
	g.add_child(s)
	level.add_child(g)
	g.position = Vector3(yer.x, y - 0.02, yer.z)
	g.rotation_degrees.y = donus


## Kıyıdaki okçular: kıyı yolunda suya düşen oklar bunların yayından çıkar. Çıkış yerinin iki yanında, yüzerken bakılan
## kıyıda, suyun kenarında dururlar. Atış: sadaktan ok çeker, oku kirişe takar, yay dik, sol kol hedefe uzanır, sağ el
## kirişi çenesine çeker (kiriş V olur), bırakınca ok elden kavisle uçar. Atış aralarında da sadağa uzanırlar.
## Eskiden yay yatay duruyor, ok yayın yanında asılı kalıyor, çeken el kirişe gitmiyordu.
var _archers: Array = []      # [{sol, bow, bow_xf, string, nock, ropes, state, t, at, dur, fetch}]


func _place_archers(landing: Vector3, fwd: Vector3) -> void:
	if not _archers.is_empty():
		return
	var coats := [Color("b3262d"), Color("3f7a3a"), Color("c98a3a"), Color("2f5fa8")]
	var k := 0
	# Yüzüş yolu boyunca dizilirler: yüzenin önünde hep bir okçu vardır (hepsi çıkış yerinin dibindeydi)
	var alongs := [36.0, 26.5, 17.0, 8.5] if landing.x - level.end_point().x > 37.5 else [-5.5, -8.5, 7.5, 10.5]
	for ai in alongs.size():
		var p := _archer_spot(landing, fwd, alongs[ai])
		if p == Vector3.INF:
			continue
		var sol := Soldier.new(coats[k % coats.size()], "stand", "azap" if k % 2 == 0 else "bork")
		sol.set_meta("no_talk", true)
		level.add_child(sol)
		sol.global_position = p
		sol.equip("bow")
		var el: Node3D = sol.rig.elbow_l if sol.rig else null
		var bow: Node3D = el.get_child(el.get_child_count() - 1) if el else null
		var string: Node3D = bow.get_child(bow.get_child_count() - 1) if bow else null
		# Kirişe yatırılan ok ve çekili kirişin iki kolu (çekişte görünür)
		var nock := MeshInstance3D.new()
		nock.mesh = Assault.arrow_mesh()
		nock.material_override = Crowd.material()
		level.add_child(nock)
		nock.visible = false
		var ropes: Array = []
		for r in 2:
			var rp := Stage.rope(level, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.008, Color("e8e0cc"))
			rp.visible = false
			ropes.append(rp)
		sol.face_toward(p + Vector3(0, 0, -10.0))
		_archers.append({"sol": sol, "bow": bow, "bow_xf": bow.transform if bow else Transform3D(), "string": string, "nock": nock,
			"ropes": ropes, "k": ai, "state": "idle", "t": randf_range(1.0, 3.0), "at": Vector3.ZERO, "dur": 0.45, "fetch": 0.2})
		k += 1
	if GameState.autotest:
		var hs: Array = []
		for a: Dictionary in _archers:
			hs.append("%.1f" % ((a["sol"] as Node3D).global_position.y - level.water_y))
		print("ARCHERS n=%d above_water=%s" % [_archers.size(), hs])


## Okçunun yeri: kumsalda, suyun 0,8 m gerisinde, görünen kuma basarak (tur 3: eskiden çarpışma yüzeyi görünen yamacın
## altında kalıyordu, okçu yamaca gömülüp yalnız fesi görünüyordu); kumsal dar ya da doluysa kıyı boyunca kayar.
## along: çıkış yerinden kıyı boyunca uzaklık. Uygun yer yoksa Vector3.INF.
func _archer_spot(landing: Vector3, fwd: Vector3, along: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	for shift: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6, 4.8, -4.8]:
		var b0 := landing + fwd * (along + shift)
		var p := Vector3(b0.x, 0.0, landing.z - 7.0)
		var wet := true
		for i in 50:
			if _ground_y(p.x, p.z) > level.water_y + 0.12:
				wet = false
				break
			p.z += 0.3
		if wet:
			continue
		p.z += 0.8
		p.y = _ground_y(p.x, p.z)
		var flat := true
		for o: Vector2 in [Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0, 0.45), Vector2(0, -0.45)]:
			if absf(_ground_y(p.x + o.x, p.z + o.y) - p.y) > 0.18:
				flat = false
		var sq := PhysicsShapeQueryParameters3D.new()
		var cap := SphereShape3D.new()
		cap.radius = 0.45
		sq.shape = cap
		sq.transform = Transform3D(Basis(), p + Vector3(0, 1.1, 0))
		sq.exclude = [player.get_rid()]
		if flat and space.intersect_shape(sq, 1).is_empty() and p.y - level.water_y < 0.9:
			return p
	return Vector3.INF


## Ok at: en uygun boştaki okçu hedefe döner, sadaktan ok çeker, kirişe takıp gerer, fire saniye sonra bırakır; ok kavis
## çizip hedefe dur saniyede varır. Okçu yoksa false (eski düşen ok).
func _archer_shoot(at: Vector3, fire: float, dur: float) -> bool:
	var best: Dictionary = {}
	var bd := INF
	for a: Dictionary in _archers:
		var sol: Soldier = a["sol"]
		if a["state"] not in ["idle", "touch", "aim"] or not is_instance_valid(sol) or not sol.is_visible_in_tree():
			continue
		var d := sol.global_position.distance_to(at)
		if d < bd and d < 60.0 and _archer_sees(sol, at):
			bd = d
			best = a
	if best.is_empty():
		return false
	var s: Soldier = best["sol"]
	s.face_toward(at)
	_archer_lock(best, true)
	# Gerip nişan alan okçu hemen bırakır (ok zaten kirişte); boştaki sadaktan çeker
	best["fetch"] = 0.0 if best["state"] == "aim" and float(best.get("drawn", 0.0)) > 0.0 else minf(0.22, fire * 0.35)
	best["state"] = "fetch"
	best["t"] = fire
	best["at"] = at
	best["dur"] = dur
	return true


## Okçunun gözünden suyun yüzündeki başa bakış: arada kütük yığını, tekne ya da yamaç varsa atmaz
func _archer_sees(sol: Node3D, at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(sol.global_position + Vector3(0, 1.55, 0), Vector3(at.x, level.water_y + 0.25, at.z))
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(q.to) < 1.5 or (hit["position"] as Vector3).distance_to(q.from) < 0.6


func _archer_lock(a: Dictionary, on: bool) -> void:
	var sol: Soldier = a["sol"]
	if sol.rig == null or bool(a.get("locked", false)) == on:
		return
	a["locked"] = on
	if on:
		sol.rig.lock += 1
	else:
		sol.rig.lock = maxi(0, sol.rig.lock - 1)
		# Kollar ve yay kendi duruşuna döner (IK'nin yazdığı dönüşler kalmasın: T-pozu)
		for n: Node3D in [sol.rig.arm_l, sol.rig.arm_r, sol.rig.elbow_l, sol.rig.elbow_r]:
			if n:
				n.rotation = Vector3.ZERO
		if a["bow"]:
			(a["bow"] as Node3D).transform = a["bow_xf"]
		if a["string"]:
			(a["string"] as Node3D).visible = true
		(a["nock"] as Node3D).visible = false
		for rp: Node3D in a["ropes"]:
			rp.visible = false


## Okçunun çekiş duruşu (her kare): sol el hedefe uzanır, yay dik ve hedefe dönük; sağ el sadağa (fetch) ya da çeneye
## (draw); çekişte kiriş iki koldan ele gelir, ok kirişte.
func _archer_pose(a: Dictionary, draw: bool) -> void:
	var sol: Soldier = a["sol"]
	var rg := sol.rig
	if rg == null or rg.arm_l == null or rg.arm_r == null:
		return
	var at: Vector3 = a["at"]
	var flat := at - sol.global_position
	flat.y = 0.0
	var aim := flat.normalized() if flat.length() > 0.1 else -sol.global_basis.z
	var up := Vector3.UP
	var right := aim.cross(up).normalized()
	var aim_up := (aim + Vector3(0, 0.16, 0)).normalized()
	var sh_l := rg.arm_l.global_position
	var bow_hand := sh_l + aim_up * 0.6 + right * 0.08
	Rig.reach(rg.arm_l, rg.elbow_l, bow_hand, Vector3.DOWN - right)
	var head := sol.global_position + Vector3(0, 1.52, 0)
	var chin := head + aim * 0.06 + right * 0.03 - up * 0.06
	var hand_r: Vector3 = chin if draw else sol.to_global(Vector3(0.2, 1.62, -0.24))
	Rig.reach(rg.arm_r, rg.elbow_r, hand_r, Vector3.DOWN + right * 0.8)
	var bow: Node3D = a["bow"]
	if bow == null:
		return
	var palm := rg.elbow_l.to_global(rg.elbow_l.get_meta("hand", Vector3(0, -0.26, 0.01)))
	var bz := aim_up
	var by := (up - bz * up.dot(bz)).normalized()
	bow.global_transform = Transform3D(Basis(by.cross(bz), by, bz), palm)
	var nock: Node3D = a["nock"]
	var string: Node3D = a["string"]
	if draw:
		if string:
			string.visible = false
		var top := bow.to_global(Vector3(0, 0.46, -0.055))
		var bot := bow.to_global(Vector3(0, -0.46, -0.055))
		var hand := rg.elbow_r.to_global(rg.elbow_r.get_meta("hand", Vector3(0, -0.26, 0.01)))
		Stage.rope_to(a["ropes"][0], [level.to_local(top), level.to_local(hand)])
		Stage.rope_to(a["ropes"][1], [level.to_local(bot), level.to_local(hand)])
		for rp: Node3D in a["ropes"]:
			rp.visible = true
		var dir := (palm - hand).normalized()
		var ny := (up - dir * up.dot(dir)).normalized()
		nock.global_transform = Transform3D(Basis(ny.cross(dir), ny, dir), hand + dir * 0.42)
		nock.visible = true
	else:
		nock.visible = false


## Yüzenin geride bıraktığı okçu yerinde kalmaz, onun çıkacağı yere koşar: kumsalın kızak yanı boşalır (kaçan oraya saklanır)
func _okcu_kos(a: Dictionary) -> void:
	a["kostu"] = true
	_archer_lock(a, false)
	a["state"] = "kos"
	var sol: Soldier = a["sol"]
	var l := _shore_landing()
	for o: Vector2 in [Vector2(-3.0, 3.0), Vector2(-1.4, 3.3), Vector2(-4.4, 3.6), Vector2(0.2, 3.5), Vector2(-2.2, 4.4), Vector2(1.6, 3.2)]:      # çardakla dik yarın arası, çıkış yerinin yukarısı
		var q := Vector3(l.x + o.x, 0.0, l.z + o.y)
		q.y = _kum_y(q.x, q.z)
		if q.y < level.water_y + 0.1 or absf(q.y - l.y) > 1.6 or not _hat_bos(q, q):
			continue
		if _archers.any(func(b: Dictionary) -> bool: return b != a and is_instance_valid(b["sol"]) and ((b["sol"] as Node3D).global_position.distance_to(q) < 1.3 or (b.get("yer", Vector3.INF) as Vector3).distance_to(q) < 1.3)):
			continue
		a["yer"] = q
		await Stage.walk_on_ground(sol, q, _kum_y, 3.4, player.global_position)
		break
	if a["state"] == "kos":
		a["state"] = "idle"
		a["t"] = 0.8


func _archers_tick(delta: float) -> void:
	for a: Dictionary in _archers:
		var sol: Soldier = a["sol"]
		if not is_instance_valid(sol):
			continue
		a["t"] = float(a["t"]) - delta
		if _tara_on and player.floating:
			_archer_tara(a, delta)
			continue
		if a["state"] == "kos":
			continue
		if _gorundu and player.floating and _yol != "chain" and not a.has("kostu") and a["state"] in ["idle", "touch"] \
				and player.global_position.x - sol.global_position.x > 12.0 and _shore_landing().x - sol.global_position.x > 16.0:
			_okcu_kos(a)
			continue
		match a["state"]:
			"lost":
				# Yüzeni yitirdi: başını suyun üstünde ağır ağır gezdirir
				sol.global_rotation.y = float(a["yaw"]) + sin(float(a["t"]) * 0.45) * 0.45
			"fetch":
				# Sağ el sırttaki sadağa uzanır, bir ok çeker
				_archer_pose(a, false)
				a["fetch"] = float(a["fetch"]) - delta
				if float(a["fetch"]) <= 0.0:
					a["state"] = "draw"
			"draw":
				_archer_pose(a, true)
				if float(a["t"]) <= 0.0:
					var nock: Node3D = a["nock"]
					var from := nock.global_position + nock.global_basis.z * 0.3
					OkUcusu.at(level, from, a["at"], {"sure": float(a["dur"]), "su": level.water_y, "vurdu": _ok_dustu})
					a["state"] = "loose"
					a["t"] = 0.35
					nock.visible = false
					for rp: Node3D in a["ropes"]:
						rp.visible = false
					if a["string"]:
						(a["string"] as Node3D).visible = true
			"loose":
				if float(a["t"]) <= 0.0:
					_archer_lock(a, false)
					a["state"] = "idle"
					a["t"] = randf_range(2.5, 4.5)
			"touch":
				# Atış arası: sadaktan yedek ok yoklar
				_archer_pose(a, false)
				if float(a["t"]) <= 0.0:
					_archer_lock(a, false)
					a["state"] = "idle"
					a["t"] = randf_range(3.0, 6.0)
			"aim":
				# Yüzeni izleyip yayı gerer, nişanda bekler (ok kirişte, çeken el çenede), sonra gevşer: atış anı kısa
				# olduğundan oynanış karesinde germe pozu hiç görünmüyordu (tur 3)
				a["at"] = player.global_position
				sol.face_toward(player.global_position)
				a["drawn"] = float(a.get("drawn", 0.0)) + delta
				_archer_pose(a, float(a["drawn"]) > 0.25)
				if float(a["t"]) <= 0.0:
					_archer_lock(a, false)
					a["state"] = "idle"
					a["drawn"] = 0.0
					a["t"] = randf_range(0.8, 2.0)
			_:
				# Boştayken yüzen adamı gözler; çoğu zaman yayı gerip nişan alır, arada sadağa uzanır
				if float(a["t"]) <= 0.0 and player.floating:
					sol.face_toward(player.global_position)
					var r := randf()
					a["at"] = player.global_position
					if r < 0.6:
						_archer_lock(a, true)
						a["state"] = "aim"
						a["drawn"] = 0.0
						a["t"] = randf_range(1.6, 2.6)
					elif r < 0.85:
						_archer_lock(a, true)
						a["state"] = "touch"
						a["t"] = 0.5
					else:
						a["t"] = 0.6


## Suyu tarayan okçu: yay inik, sağ el alnında siper, gövdesi gezinen noktaya döner
func _archer_tara(a: Dictionary, delta: float) -> void:
	var sol: Soldier = a["sol"]
	if a["state"] != "tara":
		_archer_lock(a, false)
		_archer_lock(a, true)
		a["state"] = "tara"
	var to := _tara_yer - sol.global_position
	sol.global_rotation.y = lerp_angle(sol.global_rotation.y, atan2(to.x, to.z), 1.0 - exp(-delta * 6.0))
	var rg := sol.rig
	if rg and rg.arm_r and rg.elbow_r:
		var on := sol.global_basis.z.normalized()
		var sag := Vector3.UP.cross(on).normalized()
		Rig.reach(rg.arm_r, rg.elbow_r, sol.global_position + Vector3(0, 1.74, 0) + on * 0.2 - sag * 0.02, Vector3.DOWN - sag)


var _watch_fire: Node3D
var _cleared := false
var _watch_stick: Node3D
var _watch_lock := false
var _watch_t := 0.0


## Kıyıdaki iki gözcü yüzerken iş başında (tur 3: eskiden hiç kıpırdamıyorlardı): Hasan sağ elini alnına siper edip
## suya, yüzene bakar, sol eli belinde; Hüseyin ateşin başında öne eğilmiş, değnekle közü karıştırır. Kıyıya çıkılınca
## (konuşma, yakalama) bırakırlar.
func _watchers_tick(delta: float) -> void:
	var w := _watchers()
	var on := player.floating and phase != "done" and w.size() >= 2 and _watch_fire != null and (w[0] as Node3D).is_visible_in_tree()
	if on != _watch_lock:
		_watch_lock = on
		for s: Soldier in w:
			if s.rig == null:
				continue
			if on:
				s.rig.lock += 1
			else:
				s.rig.lock = maxi(0, s.rig.lock - 1)
				for n: Node3D in [s.rig.arm_l, s.rig.arm_r, s.rig.elbow_l, s.rig.elbow_r]:
					if n:
						n.rotation = Vector3.ZERO
				if s.rig.body:
					s.rig.body.rotation = Vector3.ZERO
				s.rig.bel_egim = 0.0
				s.rig.bel_cok = 0.0
		if _watch_stick:
			_watch_stick.visible = on
		# İş başındayken birbirlerine dönmezler; bırakınca yine konuşmaya dönük
		if w.size() >= 2:
			w[0].look_target = null if on else (player if _gorundu else w[1])
			w[1].look_target = null if on else (player if _gorundu else w[0])
	if not on:
		return
	_watch_t += delta
	var h: Soldier = w[0]
	var u: Soldier = w[1]
	# Hasan: suya döner, eli alnında siper
	var to := player.global_position - h.global_position
	to.y = 0.0
	# Suyu tarar (bakışı yüzenin iki yanında gezinir): gözünü dikip bakınca ardından "Az önce bir fes kaymadı mı?" tutmuyordu
	if to.length() > 0.5:
		h.global_rotation.y = lerp_angle(h.global_rotation.y, atan2(to.x, to.z) + sin(_watch_t * 0.5) * 0.6, clampf(delta * 2.0, 0.0, 1.0))
	var hf := h.global_basis.z.normalized()
	var hr := Vector3.UP.cross(hf).normalized()
	var head := h.global_position + Vector3(0, 1.62, 0)
	if h.rig.arm_r and h.rig.elbow_r:
		Rig.reach(h.rig.arm_r, h.rig.elbow_r, head + hf * 0.2 - hr * 0.02 + Vector3(0, 0.12 + sin(_watch_t * 0.7) * 0.01, 0), Vector3.DOWN - hr)
	if h.rig.arm_l and h.rig.elbow_l:
		Rig.reach(h.rig.arm_l, h.rig.elbow_l, h.global_position + Vector3(0, 0.98, 0) + hr * 0.3 + hf * 0.04, hr - hf)
	if h.rig.body:
		h.rig.body.rotation.x = 0.06 + sin(_watch_t * 0.5) * 0.02
	# Hüseyin: ateşe dönük, öne eğik, değnekle közü karıştırır (küçük daireler)
	var fp := _watch_fire.global_position
	var tf := fp - u.global_position
	tf.y = 0.0
	if tf.length() > 0.2:
		u.global_rotation.y = lerp_angle(u.global_rotation.y, atan2(tf.x, tf.z), clampf(delta * 3.0, 0.0, 1.0))
	# Belden eğilir (gövdenin tümü çevrilince topukları havada, kalas gibi ateşe devriliyordu)
	if u.rig.body:
		u.rig.body.rotation.x = 0.07
	u.rig.bel_egim = move_toward(u.rig.bel_egim, 0.42 + sin(_watch_t * 0.9) * 0.04, delta * 0.8)
	u.rig.bel_cok = u.rig.bel_egim * 0.1
	var uf := tf.normalized() if tf.length() > 0.2 else u.global_basis.z
	var ur := Vector3.UP.cross(uf).normalized()
	var stir := Vector3(cos(_watch_t * 2.6), 0, sin(_watch_t * 2.6)) * 0.08
	var hand := u.global_position + uf * 0.42 + Vector3(0, 0.98, 0) + stir + ur * 0.08
	if u.rig.arm_r and u.rig.elbow_r:
		Rig.reach(u.rig.arm_r, u.rig.elbow_r, hand, Vector3.DOWN + ur)
	if u.rig.arm_l and u.rig.elbow_l:
		Rig.reach(u.rig.arm_l, u.rig.elbow_l, u.global_position + Vector3(0, 0.62, 0) + uf * 0.3 - ur * 0.16, Vector3.DOWN - ur)
	if _watch_stick and u.rig.elbow_r:
		var hp := u.rig.elbow_r.to_global(u.rig.elbow_r.get_meta("hand", Vector3(0, -0.26, 0.01)))
		var gd := u.get_node_or_null("GDeri")
		var kay: Array = gd.bel_kaymasi("r") if gd != null else []
		if kay.size() == 2:      # eğilen omuzla el de öne gelir: değnek avuçta kalır
			hp += kay[1]
		var tip := fp + Vector3(0, 0.1, 0) + stir * 0.6
		var d := (tip - hp)
		if d.length() > 0.05:
			var dn := d.normalized()
			var side := dn.cross(Vector3.UP if absf(dn.y) < 0.95 else Vector3.RIGHT).normalized()
			_watch_stick.global_transform = Transform3D(Basis(side, dn, side.cross(dn)), hp + dn * 0.4)


func _watchers() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for spk in ["SPK_HASAN", "SPK_HUSEYIN"]:
		for c in level.get_children():
			if c is Soldier and c.get_meta("spk", "") == spk:
				out.append(c)
				break
	return out


## Zeminin gerçek yüksekliği (çarpışma yüzeyi: kumsal döşemesi, tepe); bulunmazsa çizilen arazi.
## Görünmeyen çarpışma kutuları ve insanlar atlanır (zemin denetimi gibi: hud._ground_audit).
func _ground_y(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, level.water_y + 40.0, z), Vector3(x, level.water_y - 6.0, z))
	q.exclude = [player.get_rid()]
	var space := get_world_3d().direct_space_state
	for tries in 8:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var col = hit["collider"]
		if col is CollisionObject3D and (hud._is_person_part(col) or (not hud._is_visible_occluder(col) and not (col as Node).has_meta("ground"))):
			q.exclude = q.exclude + [(col as CollisionObject3D).get_rid()]
			continue
		# Görünen arazi (kumsal dahil) çarpışma yüzeyinden yüksekse ona basılır: okçular yamaca gömülüyordu (tur 3)
		return maxf((hit["position"] as Vector3).y, level.surface_h(x, z))
	return level.surface_h(x, z)


## Çıkış yeri ve yüzme hedefi seçimi için zemin (tur 2'deki ölçümün aynısı: oynanış yolu değişmesin). Kumsal artık
## arazinin kendisi ve kum kutusunun yalnız çarpışması kaldı; eski ölçüm kutunun üstünü (suyun 20 cm üstü) görüyordu.
func _ground_y_path(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, level.water_y + 40.0, z), Vector3(x, level.water_y - 6.0, z))
	q.exclude = [player.get_rid()]
	var space := get_world_3d().direct_space_state
	for tries in 8:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var col = hit["collider"]
		if col is CollisionObject3D and (hud._is_person_part(col) or (not hud._is_visible_occluder(col) and not (col as Node).has_meta("ground"))):
			q.exclude = q.exclude + [(col as CollisionObject3D).get_rid()]
			continue
		return (hit["position"] as Vector3).y
	var end := level.end_point()
	if absf(x - end.x) <= 40.0 and z >= end.z - 3.0 and z <= end.z + 7.0:
		return level.water_y + 0.2
	if absf(x - end.x) < 46.0 and z < end.z - 3.0 and z > end.z - 10.0:
		return level.water_y - 1.6
	return level.surface_h(x, z)


## Oyuncunun durduğu yerin üstü ve önündeki 5 m boş mu (tezgâh, çatı, ağaç yok).
func _spot_clear(p: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var sq := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.8
	sq.shape = ball
	sq.transform = Transform3D(Basis(), p + Vector3(0, 1.4, 0))
	sq.exclude = [player.get_rid()]
	if not space.intersect_shape(sq, 1).is_empty():
		return false
	# Düz zemin: yamaçta askerler oyuncunun bir metre altında kalıyor, yamaç kadrajın yarısını kapatıyordu
	var fwd0 := _shore_look(p) - p
	fwd0.y = 0.0
	fwd0 = fwd0.normalized()
	var side0 := Vector3(-fwd0.z, 0.0, fwd0.x)
	for o: Vector3 in [fwd0 * 2.6 + side0 * 0.9, fwd0 * 2.6 - side0 * 0.9, fwd0 * 4.0 - side0 * 0.45, fwd0 * 4.9 + side0 * 0.85]:
		if absf(_ground_y_path(p.x + o.x, p.z + o.z) - p.y) > 0.6:
			return false
	# Önündeki askerlerin duracağı şerit: diz, bel ve göz hizasında, ortada ve iki yanda (tezgâh damı göz hizasının altında kalabiliyor)
	var fwd := _shore_look(p) - p
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	for h: float in [0.5, 1.0, Player.EYE]:
		for k: float in [-1.0, 0.0, 1.0]:
			var from := p + Vector3(0, h, 0) + side * (k * 0.9)
			var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 5.5)
			q.exclude = [player.get_rid()]
			var vur := space.intersect_ray(q)
			if not vur.is_empty() and not hud._is_person_part(vur["collider"]):
				return false
	# Çarpışması olmayan görünür nesneler (tezgâh damı, sundurma): önündeki 5 m'lik kutuya giren küçük bir model var mı
	var box := AABB(p + Vector3(0, 0.25, 0), Vector3.ZERO)
	for f: float in [0.6, 5.5]:
		for k: float in [-1.3, 1.3]:
			box = box.expand(p + fwd * f + side * k + Vector3(0, 0.25, 0))
			box = box.expand(p + fwd * f + side * k + Vector3(0, 2.3, 0))
	for n: GeometryInstance3D in _kiyi_esyasi():
		if not is_instance_valid(n) or not n.is_visible_in_tree():
			continue
		var b := n.global_transform * n.get_aabb()
		# Arazi, su, kızak gibi büyük yüzeyler sayılmaz
		if b.size.x > 25.0 or b.size.z > 25.0:
			continue
		if b.intersects(box):
			return false
	return true


## Kameranın anlık yatay bakış yönü (birim); kamera yoksa kıyı bakışı.
func _cam_fwd(at: Vector3) -> Vector3:
	var fwd := Vector3.ZERO
	if is_instance_valid(player) and player.camera:
		fwd = -player.camera.global_transform.basis.z
	if Vector2(fwd.x, fwd.z).length() < 0.2:
		fwd = _shore_look(at) - at
	fwd.y = 0.0
	return fwd.normalized()


## _cam_fwd yönünde, _shore_look ile aynı uzaklıkta nokta (askerlerin diziliş yönü).
func _cam_look(at: Vector3) -> Vector3:
	var d := (_shore_look(at) - at)
	d.y = 0.0
	return at + _cam_fwd(at) * maxf(d.length(), 1.0) + Vector3(0, _shore_look(at).y - at.y, 0)


## Kıyıda bakılacak nokta: kıyı boyunca, göz hizasının biraz altı (eskiden göğe bakıyordu).
## Yakalama: askerler bağırarak koşup gelir, biri Tolga'yı kolundan tutar (eskiden 2.6 m önde belirip bağırıyor,
## sonra göz önünde siliniyorlardı; QA_DERSLER "yakalama yüz yüze").
func _seize(guards: Array[Node3D], at: Vector3) -> void:
	player.look_lock = true
	var fwd := _cam_fwd(at)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	# Kol boyuna gelirler: ayakları her adımda kuma/çimene basar (eskiden doğrusal tween eğimde havada yürütüyordu, bazen
	# 6 m'de kalıp boşluğa uzanıyorlardı). Oyuncunun önünde, 1 m ileride ve 0,55 m yanda dururlar: yüzleri kadrajda,
	# yolları oyuncuya varmadan biter. Tur 4'te oyuncunun hizasında (0,3 m önde, 1,05 m yanda) duruyorlardı; tutarken
	# 0,4 rad eğilince başları kameranın 15 cm önüne ve 45 cm yanına, omuzları kameranın arkasına geçiyordu: fragmanda
	# askerler kameranın içinden geçiyordu (sonuç 2.1 ve 2.4; denetim _seize_audit).
	for i in guards.size():
		var spot := _seize_spot(at, fwd, i)
		Stage.walk_on_ground(guards[i], spot, _seize_ground, 3.2, at + Vector3(0, 1.4, 0))
	_seize_release_lock(guards)
	await Handover.wait(self, 0.05 if Stage.fast() else 0.3)


## Bakış kilidi yalnız askerlerin yürüyerek yerleştiği kısa pencerede tutulur (en çok 2,6 sn; eskiden yakalamanın
## sonuna dek 8-14 sn'ydi). Sonra oyuncu bakışını çevirebilir: askerler her karede bileğin ışınına yumuşakça taşınır ve
## kollar bileğe yetişir (_seize_spot). Ölçüm: SEIZE_LOCK satırı (yalnız testte).
var _seize_following := false
var _lock_t0 := 0

func _seize_release_lock(guards: Array[Node3D]) -> void:
	var t := 0.0
	while t < 2.6:
		var busy := false
		for g in guards:
			if is_instance_valid(g) and g.get_meta("stage_walk", false):
				busy = true
		if not busy or not is_instance_valid(player):
			break
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
	if is_instance_valid(player):
		player.look_lock = false
	_seize_following = true
	if GameState.autotest:
		print("SEIZE_LOCK walk_secs=%.2f total_secs=%.2f" % [t, (Time.get_ticks_msec() - _lock_t0) / 1000.0])
	while _seize_following and is_instance_valid(player):
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		var k := clampf(get_process_delta_time() * 8.0, 0.0, 1.0)
		for i in guards.size():
			var g := guards[i]
			if not is_instance_valid(g):
				continue
			var sp := _seize_spot(player.global_position, Vector3.ZERO, i)
			g.global_position = g.global_position.lerp(sp, k)
			Stage.face(g, player.global_position)


## Yakalayan askerin duruş yeri: bileğin kameradan geçen ışını üzerinde, bileğin SEIZE_BACK ötesinde. Eskiden sabit
## "1 m önde, 0,55 m yanda" idi: omuz bileğe yamaçta ve bakış 90°/180° iken kol boyundan (~0,5 m) uzak kalıyordu, yumruk
## bileğin yanında havada duruyordu (hata 0,25 m). Omuz ışının üstünde olunca hem bileğe yakın hem kameradan uzaktır.
func _seize_spot(at: Vector3, fwd: Vector3, i: int) -> Vector3:
	var cam := player.camera.global_position
	var w: Vector3
	if i == 0:
		w = player.camera.to_global(FREE_HOLD + Vector3(0, 0.035, 0.07))
	else:
		w = player.hand.to_global(GRIP_PTS[0]) if player.hand else cam + fwd * 0.45 + Vector3(-fwd.z, 0, fwd.x) * 0.3
	var d := Vector3(w.x - cam.x, 0.0, w.z - cam.z)
	var wr := d.length()
	d = d.normalized() if wr > 0.05 else fwd
	var q := Vector3(cam.x, 0.0, cam.z) + d * (wr + SEIZE_BACK)
	return Vector3(q.x, _seize_ground(q.x, q.z), q.z)


## Yakalayanların basacağı yer: zemin, oyuncunun ayağından alçaksa en çok SEIZE_LIFT_MAX kadar yükseltilmiş.
func _seize_ground(x: float, z: float) -> float:
	var gy := _ground_y(x, z)
	if is_instance_valid(player):
		gy += clampf(player.global_position.y + SEIZE_STAND_Y - gy, 0.0, SEIZE_LIFT_MAX)
	return gy


## Askerler varana dek bekler (en çok 4 sn).
func _seize_done(guards: Array[Node3D]) -> void:
	var t := 0.0
	while t < 4.0:
		var busy := false
		for g in guards:
			if is_instance_valid(g) and g.get_meta("stage_walk", false):
				busy = true
		if not busy:
			return
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()


## İki asker Tolga'yı iki bileğinden tutar: Tolga'nın sol eli de görünür (yarı kalkık), sağdaki asker sağ bileği,
## soldaki sol bileği kavrar; askerler öne eğilir, eller bileklerin üstünde her karede yerinde kalır (Stage.grip_hold).
## Eskiden hedef kameranın önünde boşluktaydı: kol boşluğa uzanıyor, yumruk havada kalıyordu.
func _grab_arms(guards: Array[Node3D], hold: float, lean := 0.22) -> void:
	player.free_hold = FREE_HOLD
	var hands: Array[Node3D] = []
	for i in mini(2, guards.size()):
		var g := guards[i]
		if g is Soldier:
			(g as Soldier).pose = "stand"
		Stage.face(g, player.global_position)
		var hand: Node3D = player.free_hand if i == 0 else player.hand
		hands.append(hand)
		if hand:
			Stage.grip_hold(g, hand, GRIP_PTS, hold + 4.0, lean, GRIP_TUT)
	if GameState.autotest:
		_seize_audit(guards, hold, hands)


## Yakalayan askerin gövdesi kameranın içinden ya da yanından geçiyor mu (test). Baş, omuzlar ve dirsekler kameranın
## yerelinde: kameranın 25 cm önünden geride ve görüş ekseninden 0,8 m'den yakınsa asker kameranın içinde/yanındadır.
## Unclip.walk_audit (WALKTHRU) bunu göremez: yalnız görünen StaticBody3D'lere ışın atar (oyuncu CharacterBody3D) ve
## testte (PACE dışı) askerler yürümeden varır (Stage.fast); tutarken öne eğilme de yürüme sayılmaz.
var _seize_worst := {}       # "asker:parça" (sabit ad) -> süre boyunca en kötü (en derin) kayıt
var _seize_closest := INF    # kameraya en yakın parça uzaklığı (bilgi)
var _seize_grip := [0.0, 0.0]    # asker başına süre boyunca en büyük avuç-bilek hatası (m)


func _seize_audit(guards: Array[Node3D], seconds: float, hands: Array[Node3D] = []) -> void:
	var t := 0.0
	_seize_worst = {}
	_seize_closest = INF
	_seize_grip = [0.0, 0.0]
	while t < seconds:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
		if not is_instance_valid(player) or player.camera == null:
			break
		# Avuç-bilek hatası (Stage.grip kolu aynı pozda yeniden kurar; grip_hold her karede aynısını yapıyor)
		if t > 0.2:
			for gi in mini(guards.size(), hands.size()):
				if is_instance_valid(guards[gi]) and is_instance_valid(hands[gi]):
					_seize_grip[gi] = maxf(_seize_grip[gi], Stage.grip(guards[gi], hands[gi], GRIP_PTS, GRIP_TUT))
		for gi in guards.size():
			var g := guards[gi]
			if not is_instance_valid(g):
				continue
			var rg := Handover.rig_of(g)
			if rg == null:
				continue
			var parts := {"head": rg.head, "arm_l": rg.arm_l, "arm_r": rg.arm_r, "elbow_l": rg.elbow_l, "elbow_r": rg.elbow_r}
			for pn: String in parts:
				var part: Node3D = parts[pn]
				if part == null:
					continue
				var lp := player.camera.to_local(part.global_position)
				_seize_closest = minf(_seize_closest, lp.length())
				if lp.z > -0.25 and Vector2(lp.x, lp.y).length() < 0.8:
					var key := "%d:%s" % [gi, pn]
					if not _seize_worst.has(key) or lp.z > _seize_worst[key][1].z:
						_seize_worst[key] = [g.get_meta("speaker", g.name), lp, part.global_position]


## Süre boyunca en kötü değeri parça başına bir kez basar (yalnız testte; iki çağrı yeri askerleri silmeden önce çağırır).
func _seize_report() -> void:
	_seize_following = false
	if not GameState.autotest:
		return
	print("SEIZE_GRIP err=%.3f/%.3f max=%.2f %s" % [_seize_grip[0], _seize_grip[1], GRIP_MAX, "ok" if maxf(_seize_grip[0], _seize_grip[1]) <= GRIP_MAX else "OVER"])
	if _seize_worst.is_empty():
		print("SEIZE_AUDIT ok closest=%.2f" % _seize_closest)
		return
	for key: String in _seize_worst:
		var w: Array = _seize_worst[key]
		print("WALKTHRU scene=chapter2.tscn who=%s at=%s by=player/camera part=%s local=%s src=chapter2.gd:_seize" % [
			w[0], (w[2] as Vector3).snapped(Vector3.ONE * 0.1), key.get_slice(":", 1), (w[1] as Vector3).snapped(Vector3.ONE * 0.01)])
	_seize_worst = {}


## Kızaktan uzağa, kıyı boyunca bakar (kadırga arkada kalır).
func _shore_look(landing: Vector3) -> Vector3:
	var u := landing.x - level.end_point().x
	var away := 1.0 if u >= 0.0 and u < 37.5 else -1.0      # karakolun ötesine çıkan geriye, karakola ve kızağa bakar
	return Vector3(landing.x + away * 4.0, landing.y + Player.EYE - 0.45, landing.z - 0.4)


## Kıyı karakolunun iki askeri: baştan çardağın önünde durur, yüzerken de görünürler
func _karakol_askerleri() -> void:
	if not _guards.is_empty():
		return
	var e := level.end_point()
	for k in 2:
		var g := Soldier.new(Color("b3262d") if k == 0 else Color("2f5fa8"), "stand", "bork" if k == 0 else "turban")
		g.set_meta("speaker", "SPK_SOLDIER")       # "Yakalayın!" diyen bu: portre ve sahneleme denetimi onu bulsun
		level.add_child(g)
		var p := Vector3(e.x + 34.0 - 3.2 * k, 0.0, e.z + 2.0)
		for o: Vector2 in [Vector2.ZERO, Vector2(0, -0.8), Vector2(0, 0.8), Vector2(1.0, 0), Vector2(-1.0, 0), Vector2(1.2, -0.8), Vector2(-1.2, -0.8), Vector2(0, 1.6)]:
			var q := Vector3(p.x + o.x, 0.0, p.z + o.y)
			if _ground_y(q.x, q.z) > level.water_y + 0.1 and _hat_bos(q, q):
				p = q
				break
		g.global_position = Vector3(p.x, _ground_y(p.x, p.z), p.z)
		_guards.append(g)
	_guards[0].look_target = _guards[1]
	_guards[1].look_target = _guards[0]
	_guards[0].face_toward(_guards[1].global_position)
	_guards[1].face_toward(_guards[0].global_position)


## Yüzen görülünce karakolun iki askeri yerini alır: biri çıkacağı yerin ötesinde (arkası kapalı kalır), öteki kaçacağı yolun
## ortasında, uzakta (kızağa koşan onu yandan geçmelidir). Uzak çıkış yeri yoksa ikisi de arkada
func _muhafiz_kos() -> void:
	if _kosuldu or _guards.size() < 2:
		return
	_kosuldu = true
	var l := _shore_landing()
	for i in 2:
		_muhafiz_git(_guards[i], l, i)


var _kosuldu := false
const ON_YERLER := [Vector2(20.0, 2.4), Vector2(21.0, 2.4), Vector2(19.0, 2.4), Vector2(20.0, 1.6), Vector2(22.0, 2.2), Vector2(18.0, 2.6), Vector2(20.0, 3.4)]

func _muhafiz_git(g: Soldier, l: Vector3, i: int) -> void:
	var e := level.end_point()
	if i == 1 and l.x - e.x > 30.0:
		for o: Vector2 in ON_YERLER:
			var q := Vector3(e.x + o.x, 0.0, e.z + o.y)
			q.y = _kum_y(q.x, q.z)
			if q.y > level.water_y + 0.1 and _hat_bos(q, q):
				g.look_target = null
				await _wait(0.6)
				if is_instance_valid(g) and not _karada and _yol != "chain":
					await Stage.walk_on_ground(g, q, _kum_y, 4.2, player.global_position)
				if is_instance_valid(g):
					g.look_target = player
				return
	var yer := l + Vector3(4.2, 0.0, 1.4)
	for o: Vector2 in [Vector2(4.2 - 0.6 * i, 1.0 + 1.5 * i), Vector2(3.6, 1.8 + 1.2 * i), Vector2(3.0, 2.2 + 1.2 * i), Vector2(2.6, 3.0 + 1.0 * i)]:
		var q := l + Vector3(o.x, 0.0, o.y)
		q.y = _kum_y(q.x, q.z)
		if absf(q.y - l.y) < 1.1 and q.y > level.water_y + 0.05 and _hat_bos(q, q):
			yer = q
			break
	g.look_target = null
	await _wait(0.6 + 0.5 * i)
	# Çardaktan iner, ateşle fıçıların kara yanından dolanır
	for q: Vector3 in [Vector3(l.x - 6.0, 0.0, l.z + 3.2 + 0.8 * i), yer]:
		if not is_instance_valid(g) or _karada or _yol == "chain":
			return
		await Stage.walk_on_ground(g, q, _kum_y, 4.2, player.global_position)
	if is_instance_valid(g):
		g.look_target = player


## Zincirden düşüp kıyıya sürüklenen Tolga'nın başına gelirler (kararmada, 6,5 m önüne)
func _shore_guards(at: Vector3, look_at_p: Vector3) -> void:
	_karakol_askerleri()
	var fwd := look_at_p - at
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	for i in 2:
		var k := -1.0 if i == 0 else 1.0
		# Koşup geldikleri çizgi ne ateşin ne ağın içinden geçer (sarıklı alevin ortasından yürüyordu)
		var p := at + fwd * 6.5 + side * (k * 1.6)
		for o: Vector2 in [Vector2(7.5, 1.6), Vector2(6.5, 1.6), Vector2(7.5, 0.9), Vector2(6.5, 0.9), Vector2(6.5, 2.4), Vector2(5.5, 1.6), Vector2(5.5, 0.8)]:
			var q := at + fwd * o.x + side * (k * o.y)
			var son := at + fwd * 1.2 + side * (k * 0.55)
			if _ates_uzak(q, son) and _hat_bos(q, son):
				p = q
				break
		var g := _guards[i]
		g.look_target = player
		g.global_position = Vector3(p.x, _ground_y(p.x, p.z), p.z)
		g.face_toward(at)


func _ates_uzak(a: Vector3, b: Vector3) -> bool:
	if _watch_fire == null:
		return true
	var f := _watch_fire.global_position
	var c := Geometry2D.get_closest_point_to_segment(Vector2(f.x, f.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	return c.distance_to(Vector2(f.x, f.z)) > 0.75


## Haliç'in ağzı: zincir 550 m ötede, arası tek kısa kararmayla geçilir; son 26 metreyi oyuncu yüzer, kütüğe E ile tutunur.
func _zincir(dived: bool) -> void:
	GameState.flags["ch2_route"] = "chain"
	var cp := level.chain_point()
	if level.in_world:
		if not hud.is_faded():      # yüzerken karardıysa sürer
			await hud.fade_to(1.0, 0.6)
		cp = level.world_chain()
		# Zincirin (yüzen kütük hattının) yanında, ona çaprazdan bakarak: eskiden hattın tam içine konuyordu,
		# kamera kütüklerin oluşturduğu tüpün içinden karanlığa bakıyordu
		var along := level.world_chain_city() - cp
		along.y = 0.0
		along = along.normalized()
		var side := along.cross(Vector3.UP).normalized()
		# Tur 4: kütük kadrajı kaplıyordu (2,3 m yanında, sonra %40 yaklaşıp 1,4 m'ye iniyordu): biraz geride ve yanda,
		# zincire çaprazdan bakar (pull %30 → son uzaklık ≈2,3 m); kütük sol altta, uzakta zincirin devamı kalır
		var aim := Vector3(cp.x, level.water_y + 0.6, cp.z) + along * 12.0 - side * 1.0
		if _scripted_swim():
			player.global_position = _water(cp + side * 2.8 - along * 1.8)
			player.face(aim)
			await hud.fade_to(0.0, 0.6)
		else:
			player.global_position = _water(cp + side * 26.0 - along * 3.0)
			player.face(Vector3(cp.x, level.water_y + 0.9, cp.z) + along * 4.0)
			hud.fade_to(0.0, 0.8)
			await _zincire_yuz(cp)
			_turn_to(aim, 0.8, 0.02)
			# Tutunduğu yer hep aynı: kütükten bir kol boyu. Dibine dek yüzenin ekranını kütük duvar gibi kaplıyor, uzaktan E'ye
			# basanın eli boşluğu tutuyordu
			var yerles := create_tween()
			yerles.tween_property(player, "global_position", _water(cp + side * 1.07 - along * 1.1), 0.45).set_trans(Tween.TRANS_SINE)
			await yerles.finished
	else:
		player.face(cp + Vector3(20, 1.0, -60))
	# Zincire uzanıp tutunur: sol el kütüğü kavrar, Tolga kendini ona doğru çeker
	var to_me := Vector3(player.global_position.x - cp.x, 0.0, player.global_position.z - cp.z).normalized()
	var grip := Vector3(cp.x, level.water_y + 0.3, cp.z) + to_me * 0.45
	await player.reach_grab(grip)
	# El ıslak kütüğe şaplar: suda iki halka, sıçrayan damlalar, kütüğün çevresinde köpük (tur 3: belirgin)
	# (halkalar kütüğün oyuncu tarafında: kütüğün ardında kalınca görünmüyordu)
	var near_side := grip + to_me * 0.55
	level.ripple(near_side, 0.25, 2.2, 1.6, 0.75)
	level.ripple(near_side, 0.6, 3.6, 2.6, 0.45)
	level.drops(near_side, 14, 2.4)
	level.splash(grip + to_me * 0.3)
	var pull := player.global_position.lerp(Vector3(grip.x, player.global_position.y, grip.z), 0.3)
	if GameState.autotest:
		player.global_position = pull
	else:
		var tw := create_tween()
		tw.tween_property(player, "global_position", pull, 0.45).set_trans(Tween.TRANS_SINE)
		await tw.finished
	if await _zincir_tutun(dived):
		_outcome = "2.3"
		await _t("D2_T_18")
		await _h("D2_H_19")
		await _t("D2_T_20")
	else:
		_outcome = "2.4"
		GameState.flags["wet"] = true
		# Tutunduğu kütük döner, el kayar: kollar savrulur, Tolga suya gömülüp çıkar
		await _wait(0.5)
		player.release_grab()
		player.flail(1.0)
		player.shake(0.8)
		# Suya gömülüş: büyük sıçrama, üç halka, kabarcıklar (tur 3: su tepkisi seçilmiyordu)
		var fwd0 := -player.global_transform.basis.z
		fwd0.y = 0.0
		var fall_at := player.global_position + fwd0.normalized() * 1.4
		level.splash(fall_at, true)
		level.ripple(player.global_position, 0.4, 2.6, 1.3, 0.55)
		level.ripple(player.global_position, 0.6, 3.8, 2.0, 0.35)
		level.ripple(grip, 0.3, 2.0, 1.4, 0.5)
		level.drops(fall_at, 18, 3.0)
		level.bubbles(Vector3(fall_at.x, level.water_y - 1.0, fall_at.z), 1.2)
		Audio.sfx("splash", -6.0)
		await _t("D2_T_22")
		await hud.fade_to(1.0, 0.8)
		# Zincirden düşen oyuncu akıntıyla kıyıya sürüklenir: kararmada bu geçiş açıklanır
		await hud.card([[tr("UI_CH2_CURRENT_BACK"), 24, Color(1, 1, 1, 0.85)]], 2.0)
		hud.clear_card()
		var landing := _land_on_shore()
		player.face(_shore_look(landing))
		_shore_guards(landing, _cam_look(landing))
		_gozcu_cekil(landing, [_guards[0], _guards[1]])
		await hud.fade_to(0.0, 0.8)
		await _yakala(_guards[0], "D2_S_23", 3.5, 1.65)


## Zincire yüzüş: işaret gerçek kütükte, metre yazar; yanına varınca E ile tutunur
const TUTUN_M := 3.1

func _zincire_yuz(cp: Vector3) -> void:
	player.floating = true
	player.gravity_on = false
	player.move_mode = "walk"
	player.speed_mult = SWIM_SPEED
	player.frozen = false
	_dive_t = 0.0
	hud.marker.set("metre", true)
	hud.set_objective(tr("UI_OBJ2_TUTUN"), Vector3(cp.x, level.water_y + 0.9, cp.z))
	var bot := GameState.autotest
	var t := 0.0
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		_yuz_adim(dt, bot)
		var v := Vector3(cp.x - player.global_position.x, 0.0, cp.z - player.global_position.z)
		if t > 60.0:      # yolunu yitireni akıntı kütüğe taşır
			player.global_position += v.normalized() * 1.5 * dt
		var yakin := v.length() < TUTUN_M and _dive_t <= 0.0
		hud.set_prompt(tr("UI_E_TUTUN") if yakin else "")
		if bot:
			player.rotation.y = atan2(-v.x, -v.z)
			Input.action_press("move_forward")
		if yakin and (bot or Input.is_action_just_pressed("interact")):
			break
	if bot:
		Input.action_release("move_forward")
		print("ZINCIRE %.1f sn" % t)
	hud.set_prompt("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	player.frozen = true
	player.speed_mult = 1.0


var _kayik_soz := -1.0      # "Kayık geliyor" sözü: -1 daha istenmedi, >0 sürüyor (kalan sn), 0 bitti (kayık geçişe başlar)
var _devriye: Label


func _devriye_yazisi(on: bool) -> void:
	if _devriye:
		_devriye.queue_free()
		_devriye = null
	if not on:
		return
	_devriye = Label.new()
	_devriye.text = GameState.pad_text(tr("UI_BOAT_PATROL") % GameState.key_hint("CTRL"))
	_devriye.add_theme_font_size_override("font_size", 24)
	_devriye.add_theme_color_override("font_color", Color("ff5a4a"))
	_devriye.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_devriye.add_theme_constant_override("outline_size", 8)
	_devriye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_devriye.visible = false
	hud.add_child(_devriye)


## Kayığın üstünde durur; kayık kadrajın dışındaysa o yandaki kenarda (yarısı ekrandan taşıyordu)
func _devriye_yerlestir() -> void:
	var vp := get_viewport().get_visible_rect().size
	var yer := level.boat.global_position + Vector3(0, 2.4, 0)
	var en := _devriye.get_minimum_size()
	var p := player.camera.unproject_position(yer) - Vector2(en.x * 0.5, en.y)
	if player.camera.is_position_behind(yer):
		p = Vector2(0.0 if player.camera.to_local(yer).x < 0.0 else vp.x, vp.y * 0.4)
	_devriye.position = Vector2(clampf(p.x, 16.0, vp.x - en.x - 16.0), clampf(p.y, vp.y * 0.2, vp.y * 0.6))


## Ufukta, gerçek zincirin yönünde bir nokta (hedef işareti; metre yazmaz)
func _ufuk_zincir() -> Vector3:
	var g := player.camera.global_position
	var y := level.world_chain() - g
	y.y = 0.0
	return g + y.normalized() * 300.0


# ---------------------------------------------------------------- görülmeden yüzmek

var _gorundu := false        # okçular yüzeni gördü mü: görülünce oklar başlar, kıyıda yakalanır (2.1); yoksa 2.2
var _hedef_yer := Vector3.ZERO
var _agir_t := 0.0           # ok ya da kürek yiyince kısa yavaşlama
var _tara_on := false
var _tara_t := 0.0
var _tara_c := 0.0           # bakışın gezindiği yerin ortası (yüzeni gecikerek izler: suda bir şey seziyorlar)
var _tara_yer := Vector3.ZERO
var _tara_uyari := false
var _tara_d := 99.0
var _fark := 0.0
const TARA_EN := 16.0        # okçuların bakışı yüzenin iki yanında bu kadar gezinir
const TARA_SURE := 11.0      # gidip gelme (sn): bakış 5,5 sn'de bir yüzenin üstünden geçer
const FARK_SN := 0.35        # bakışın içinde suyun üstünde bu kadar kalan görülür


## Okçular hep birlikte suyu tarar: dördü de aynı gezinen noktaya bakar (_archers_tick "tara")
func _tara_adim(delta: float) -> void:
	if get_tree().paused:
		return
	_tara_t += delta
	var px := player.global_position.x
	_tara_c = px if _tara_t <= delta * 1.5 else lerpf(_tara_c, px, 1.0 - exp(-delta * 1.6))
	_tara_yer = Vector3(_tara_c + TARA_EN * cos(_tara_t * TAU / TARA_SURE), level.water_y, player.global_position.z)


## Yüzerken: bakış yaklaşınca "DAL!" çıkar; dalan görülmez, suyun üstünde kalan görülür
func _tara_gor(dt: float) -> void:
	var d := absf(_tara_yer.x - player.global_position.x)
	var yaklasiyor := d < _tara_d
	_tara_d = d
	_tara_uyari = _dive_t <= 0.0 and (d < 3.0 or (yaklasiyor and d < 9.0))
	hud.set_qte(_dive_prompt() if _tara_uyari else "")
	if d < 3.0 and _dive_t <= 0.0 and _goren() != null:
		_fark += dt
	else:
		_fark = maxf(0.0, _fark - dt * 0.7)
	if _fark >= FARK_SN:
		_gorul()


func _goren() -> Soldier:
	var en: Soldier = null
	for a: Dictionary in _archers:
		var sol: Soldier = a["sol"]
		if is_instance_valid(sol) and _archer_sees(sol, player.global_position) \
				and (en == null or sol.global_position.distance_to(player.global_position) < en.global_position.distance_to(player.global_position)):
			en = sol
	return en


func _gorul() -> void:
	var g := _goren()
	_gorundu = true
	_tara_on = false
	_tara_uyari = false
	hud.set_qte("")
	hud.set_objective(tr("UI_OBJ_SWIM_SHORE"), _hedef_yer)
	for a: Dictionary in _archers:
		_archer_lock(a, false)
		a["state"] = "idle"
		a["t"] = randf_range(0.6, 1.2)
	if g:
		g.face_toward(player.global_position)
		g.emote("point")
	hud.bark("SPK_SOLDIER", "D2_S_BLOCK", 1.4)
	_muhafiz_kos()
	if GameState.autotest:
		print("SWIM gorundu")


## Ok isabeti: söz sırayla, her biri bir kez; sonrakinde yalnız ses ve sarsıntı. Nefesin dörtte biri gider, fes yana kayar,
## kulaç bir an bozulur; kıyıdaki bir okçu yüzeni ötekilere gösterir.
func _ok_yedi() -> void:
	hits += 1
	_arrow_hits += 1
	_breath = maxf(0.0, _breath - 0.25)
	_agir_t = 0.7
	player.shake(0.6)
	Audio.sfx("darbe", -11.0)
	if GameState.flags.get("fez", true):
		hud.fez.knock(0.6)
	if _arrow_hits <= 3:
		hud.bark("SPK_TOLGA", "D2_T_ARROW_%d" % _arrow_hits, 2.2)
	for a: Dictionary in _archers:
		var sol: Soldier = a["sol"]
		if a["state"] in ["idle", "touch"] and is_instance_valid(sol):
			_archer_lock(a, false)
			a["state"] = "idle"
			a["t"] = 1.8
			sol.face_toward(player.global_position)
			sol.emote("point")
			break


## Zincirde tutunma: ıslak kütük döner, A/D ile 5 sn dengede kalınır. Kayığa çarpan daha zor tutunur; bırakan kayıp düşer.
func _zincir_tutun(kolay: bool) -> bool:
	if _scripted_swim():
		return kolay
	var m := BalanceMeter.new()
	m.label_text = tr("UI_BALANCE")
	m.show_keys = true
	hud.add_child(m)
	var vp := get_viewport().get_visible_rect().size
	m.position = Vector2((vp.x - m.size.x) / 2.0, vp.y * 0.24)
	hud.set_objective(tr("UI_OBJ_CHAIN_HOLD"))
	var yer := player.global_position
	var yan := player.global_basis.x
	var zor := 1.0 if kolay else 1.35
	var faz := randf() * TAU
	var v := 0.3 if randf() < 0.5 else -0.3
	var hiz := 0.0
	var t := 0.0
	while t < 5.0 and absf(v) < 1.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := minf(get_process_delta_time(), 0.05)
		t += dt
		var rz := sin(t * 1.1 + faz) * 0.9 + sin(t * 2.3 + 1.0 + faz) * 0.4
		var g := Input.get_axis("move_left", "move_right")
		if GameState.autotest:
			g = -clampf(v * 3.0 + hiz, -1.0, 1.0)
		hiz += ((rz * 2.2 + v * 2.0) * zor * minf(1.0, t / 0.8) + g * 4.0) * dt
		hiz *= pow(0.94, dt * 60.0)
		v += hiz * dt
		m.value = v
		player.camera.rotation.z = -v * 0.24
		player.global_position = yer + yan * v * 0.14 + Vector3(0, -absf(v) * 0.05, 0)
	m.queue_free()
	hud.set_objective("")
	var tw := create_tween()
	tw.tween_property(player.camera, "rotation:z", 0.0, 0.4)
	if GameState.autotest:
		print("ZINCIR tuttu=%s v=%.2f t=%.1f" % [absf(v) < 1.0, v, t])
	return absf(v) < 1.0


## Otomatik test: eski senaryolu zincir yolu (kayık yandan geçer, zamanında dalış).
func _chain_scripted(start: Vector3, cp: Vector3) -> bool:
	_boat_on = false
	var mid := start.lerp(cp, 0.55)
	await _swim_to(_water(start.lerp(cp, 0.25)), 2.2)
	# Kayık yandan geçer: zamanında dal
	var side := (cp - start).cross(Vector3.UP).normalized()
	level.boat.global_position = Vector3(mid.x, level.water_y, mid.z) + side * 28.0
	level.boat.look_at(Vector3(mid.x, level.water_y, mid.z), Vector3.UP)
	var boat_tw := create_tween()
	boat_tw.tween_property(level.boat, "global_position", Vector3(mid.x, level.water_y, mid.z) - side * 28.0, 3.6)
	var swim_tw := create_tween()
	swim_tw.tween_property(player, "global_position", _water(mid), 3.6)
	var dived := false
	var t := 0.0
	while t < 3.6:
		var dt := get_process_delta_time()
		t += dt
		var in_window := t > 1.2 and t < 2.6
		hud.set_qte(_dive_prompt() if t > 0.9 and t < 2.6 else "")
		var want := Input.is_action_just_pressed("dive") or (GameState.autotest and GameState.autotest_variant == "chain")
		if in_window and want and not dived:
			dived = true
			hud.set_qte("")
			Audio.sfx("dalis", 0.5)
			level.splash(player.global_position + Vector3(0, Player.EYE, 0))
			swim_tw.kill()
			var down := create_tween()
			down.tween_property(player, "global_position", _water(mid) + Vector3(0, -1.4, 0), 0.3)
			level.bubbles(_water(mid) + Vector3(0, Player.EYE - 1.2, 0), 1.2)
			await _wait(1.4)
			var up := create_tween()
			up.tween_property(player, "global_position", _water(mid) + Vector3(0, -0.35, 0), 0.3)
			await up.finished
			level.splash(_water(mid) + Vector3(0, Player.EYE, 0))
			var rise := create_tween()
			rise.tween_property(player, "global_position", _water(mid), 0.2)
			await rise.finished
			break
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
	hud.set_qte("")
	if not dived:
		player.shake(1.2)
		await _say("SPK_ROWER", "D2_R_21")
	await _swim_to(_water(cp + Vector3(1.5, 0, 1.5)), 2.6)
	return dived


# ================================================================ serbest yüzme

const SWIM_SPEED := 0.62         # WALK ile çarpılır: ≈2 m/sn
const CURRENT := Vector3(0.35, 0, 0.12)   # Haliç akıntısı, oyuncuyu yavaşça sürükler
const DIVE_SECONDS := 1.6

var _breath := 1.0
var _dive_t := 0.0
var _dal_t := 0.0              # "DAL!" yazısının kalan süresi (ilk yaylımlar)
var _kurek := false            # devriye kayığının küreği sıyırdı
var _swim_found := {}
var _swim_sure := 0.0          # bot: serbest yüzüş kaç sn sürdü


## Otomatik testte eski senaryolu yüzme; --autotest=swimshore / swimchain serbest yüzmeyi botla dener.
func _scripted_swim() -> bool:
	return GameState.autotest and not GameState.autotest_variant.begins_with("swim")


var _yol := ""                 # suda seçilen yol: "" daha seçmedi, "shore", "chain"
var _yuz_t0 := Vector3.ZERO
var _ogrendi := [false]


## Yüzüşün her karesi: hız, nefes, dalış, akıntı, suyun yüzündeki yükseklik
func _yuz_adim(dt: float, bot := false) -> void:
	# Player Shift'te RUN kullanır: çarpan aynı kalır (≈3.2 m/sn); nefes bitince Shift yavaşlığa döner
	var shift := Input.is_action_pressed("sprint")
	var sprinting := shift and _breath > 0.08 and _dive_t <= 0.0
	_agir_t = maxf(0.0, _agir_t - dt)
	player.speed_mult = (SWIM_SPEED if (sprinting or not shift) else SWIM_SPEED * Player.WALK / Player.RUN) * (0.4 if _agir_t > 0.0 else 1.0) * (0.85 if _kurek else 1.0)
	if _dive_t > 0.0:
		_dive_t -= dt
		_breath = maxf(0.0, _breath - dt * 0.3)
		if _dive_t <= 0.0 or _breath <= 0.0:
			_dive_t = 0.0
			Audio.sfx("sicrama", -5.0)      # yüze çıkar
			level.splash(player.global_position)
	elif sprinting:
		_breath = maxf(0.0, _breath - dt * 0.2)
		if player.global_position.distance_to(_yuz_t0) > 4.0:
			_ogrendi[0] = true
	else:
		_breath = minf(1.0, _breath + dt * 0.14)
	# Çubuk yalnız baş suyun altındayken: yüzeyde soluk alan adamın üstünde nefes çubuğu duruyordu (Shift'in yorgunluğu eskisi gibi işler)
	var basi_altta := _dive_t > 0.0 or player.camera.global_position.y < level.water_y - 0.02
	hud.set_chase(tr("UI_SWIM_BREATH") if basi_altta else "", _breath, false)
	var dive_now := Input.is_action_just_pressed("dive") or (bot and Input.is_action_pressed("dive"))
	if bot:
		Input.action_release("dive")
	if dive_now and _dive_t <= 0.0:
		if _breath > 0.25:
			_dive_t = DIVE_SECONDS
			_ogrendi[0] = true
			level.splash(player.global_position)
			level.bubbles(player.global_position + Vector3(0, Player.EYE - 1.4, 0), 1.2)
		else:
			hud.bark("SPK_TOLGA", "D2_T_SWIM_NOAIR", 2.0)
	# Akıntı ve derinlik
	player.global_position += CURRENT * dt
	var target_y := _water(Vector3.ZERO).y - (1.55 if _dive_t > 0.0 else 0.17 * level.iskele_alti(player.global_position))      # iskelenin altından baş eğip geçilir
	_altta_t = _altta_t + dt if _dive_t <= 0.0 and player.global_position.y < target_y - 0.3 else 0.0
	player.global_position.y = move_toward(player.global_position.y, target_y, dt * 5.0)
	if _altta_t > 0.45:      # kayığın, iskelenin altında yüzeye çıkamıyor: açık suya kayar
		player.global_position += Su.acik_yon(player, target_y) * 1.9 * dt


var _altta_t := 0.0

const YAYLIM_SN := 4.6         # okçuların yaylımları arası (sn): kıyı yolunda en az üç dört yaylım
const YAY_GER := 0.8           # halka belirince okçu bu kadar gerer, ok OK_UCUS saniyede gelir: dalmaya 1,25 sn
const OK_UCUS := 0.45

## Yaylım: ilk ok yüzenin gittiği yere (olduğu gibi yüzmeyi sürdüreni bulur), ikincisi yanına. Halka okçu yayı gererken
## suda daralır, kapandığı an ok suya girer.
func _yaylim(gorulen: Vector3) -> bool:
	var v := Vector3(player.velocity.x, 0.0, player.velocity.z)
	var at := gorulen + v * (YAY_GER + OK_UCUS) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	if not _archer_shoot(at, YAY_GER, OK_UCUS):
		return false
	OkUcusu.halka(level, at, YAY_GER + OK_UCUS, {"su": level.water_y})
	var yan := v.normalized().cross(Vector3.UP) if v.length() > 0.3 else player.global_basis.x
	var at2 := at + yan * (randf_range(2.2, 3.2) * (1.0 if randf() < 0.5 else -1.0))
	if _archer_shoot(at2, YAY_GER + 0.25, OK_UCUS):
		OkUcusu.halka(level, at2, YAY_GER + 0.25 + OK_UCUS, {"su": level.water_y})
	return true


## Ok suya girdi: halkanın içinde, suyun üstünde olan yer
func _ok_dustu(yer: Vector3) -> void:
	if player.floating and _dive_t <= 0.0 and Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length() < 1.3:
		_ok_yedi()


## Serbest yüzme: WASD yüz, Shift hızlan (nefes yer), CTRL dal (oklardan ve kayıktan korur). Yol seçim kutusuyla değil,
## yüzülen yönle seçilir (ui/yon_secimi.gd). Kıyı yolunda okçular ok atar, zincir yolunda devriye kayığı geçer.
## Hedefe varınca döner. Dönüş: kayığa yakalanmadan geçti mi (zincir yolu için).
func _swim_free() -> bool:
	player.floating = true
	player.gravity_on = false
	player.move_mode = "walk"
	player.speed_mult = SWIM_SPEED
	player.frozen = false
	_dive_t = 0.0
	_yol = ""
	_kurek = false
	_capture_mouse()
	var landing := _shore_landing()
	var goal := _water(_shore_water(landing))
	var zy := level.world_chain() - player.global_position
	zy.y = 0.0
	zy = zy.normalized()
	_hedef_yer = landing + Vector3(0, 1.2, 0)
	hud.marker.set("metre", false)
	var secim: Node = YonSecimi.kur(self, hud, tr("UI_OBJ_SWIM"), [[_hedef_yer, tr("UI_CHOICE_SHORE")], [_ufuk_zincir, tr("UI_CHOICE_CHAIN")]])
	var secti := [-1]
	secim.secildi.connect(func(i: int) -> void: secti[0] = i)
	# Başı kızağa dönük çıktı: kıyı bir yanında, zincir öbür yanında; iki işaret ekranın iki kenarında yönü gösterir
	var start := player.global_position
	_yuz_t0 = start
	# Yüzme tuşlarının tek gösterildiği yer: süreyle değil, oyuncu yüzüp bir kez hızlanınca ya da dalınca kalkar
	_ogrendi = [false]
	var og := _ogrendi
	hud.ogret(_swim_hint(), func() -> bool: return og[0])
	var total := 1.0
	var arrow_in := 1.8
	var yaylim := 0
	var seen_at := player.global_position
	var boat_state := "idle"        # idle, crossing, done
	var boat_path: Curve3D
	var boat_s := 0.0               # yolda gidilen (m)
	var boat_v := 0.0
	var boat_len := 0.0             # yüzenin önündeki noktaya kadar (sonrası uzaklaşma)
	var boat_acc := 0.0
	var ikinci := false             # "Altından dal" sözü söylendi mi
	_kayik_soz = -1.0
	var bump_cd := 0.0
	var elapsed := 0.0
	var help_said := false
	var bot := GameState.autotest
	var bot_yol := 1 if GameState.autotest_variant == "swimchain" else 0
	if bot:
		Input.action_press("move_forward")
	while true:
		# Menü ya da harita açıkken yüzme durur (kayık, oklar, akıntı, nefes, yardım sayacı)
		if get_tree().paused:
			await get_tree().process_frame
			continue
		var dt := get_process_delta_time()
		if bot:
			var varis := goal
			if (bot_yol == 0 if _yol == "" else _yol == "shore") and player.global_position.x < level.end_point().x + 24.0:
				varis = level.end_point() + Vector3(24.5, 0.0, -6.4)      # iskelenin iki kazığının ortasından
			var to := zy if bot_yol == 1 and _yol == "" else varis - player.global_position
			player.rotation.y = atan2(-to.x, -to.z)
			if boat_state == "crossing" and _dive_t <= 0.0 and Vector2(player.global_position.x - level.boat.global_position.x, player.global_position.z - level.boat.global_position.z).length() < 5.0:
				Input.action_press("dive")

		elapsed += dt
		# Yukarıdaki pruvadan başını çevirince bakış ufka iner (kıyı ve işaret ekranın dibinde kalıyordu)
		if elapsed < 5.0 and player.camera.rotation.x > 0.02:
			var pruva := level.end_point() - player.global_position
			if absf(wrapf(atan2(-pruva.x, -pruva.z) - player.rotation.y, -PI, PI)) > 0.6:
				player.camera.rotation.x = lerpf(player.camera.rotation.x, 0.0, 1.0 - exp(-dt * 2.2))
		bump_cd = maxf(0.0, bump_cd - dt)
		var pos := player.global_position
		if _yol == "":
			# Bir türlü karar veremeyeni akıntı kıyıya verir
			if secti[0] < 0 and elapsed > 15.0 and not hud.chain_busy():
				secti[0] = 0
				secim.queue_free()
				hud.bark("SPK_TOLGA", "D2_T_CURRENT", 2.5)
			if secti[0] >= 0:
				_yol = "chain" if secti[0] == 1 else "shore"
				start = pos
				arrow_in = 1.8
				if _yol == "chain":
					goal = _water(pos + zy * 45.0)
					hud.set_objective(tr("UI_OBJ_SWIM_CHAIN"), _ufuk_zincir)      # işaret gerçek zincirin yönünde, ufukta; uzaklık yazmaz
				else:
					hud.marker.set("metre", true)
					hud.set_objective(tr("UI_OBJ_SWIM_SHORE" if _gorundu else "UI_OBJ_SWIM_SNEAK"), _hedef_yer)
				total = Vector2(start.x - goal.x, start.z - goal.z).length()
				if bot:
					print("SWIM yol=%s t=%.1f" % [_yol, elapsed])
		var flat_d := Vector2(pos.x - goal.x, pos.z - goal.z).length()
		if _yol == "shore" and (flat_d < 2.6 or (pos.z > goal.z - 1.0 and absf(pos.x - goal.x) < 9.0)):      # kumsala biraz yandan yanaşan da varmıştır
			break
		# Zincir yolu: kayık geçtikten sonra Tolga ağza doğru yüzerken kararır (boş bir işarete varınca değil)
		if _yol == "chain" and boat_state == "done" and _dive_t <= 0.0 and 1.0 - flat_d / maxf(total, 0.1) > 0.72:
			hud.set_qte("")
			hud.fade_to(1.0, 0.8)
			await _wait(0.8)
			break
		if _yol == "chain" and flat_d < 8.0:      # kayık daha geçmedi: yol aynı yönde sürer
			goal += zy * 6.0
		# Yardım: 70 sn sonra akıntı hedefe taşır
		if elapsed > 70.0 and _yol != "":
			if not help_said:
				help_said = true
				hud.bark("SPK_HIKMET", "D2_H_SWIM_HELP", 3.5)
			player.global_position += (Vector3(goal.x, pos.y, goal.z) - pos).normalized() * 2.5 * dt
		_yuz_adim(dt, bot)
		# Oklar: önce halka, sonra ok (dalınca isabet etmez)
		arrow_in -= dt
		if _dive_t <= 0.0:
			seen_at = player.global_position      # okçu yalnız başı suyun üstündeyken görür; dalana, daldığı yere atar
		if _yol == "shore" and not _gorundu:
			arrow_in = 1.2      # görülünce ilk ok bu kadar sonra
			_tara_gor(dt)
			if bot and GameState.autotest_variant == "swimsneak" and _tara_uyari and _dive_t <= 0.0:
				Input.action_press("dive")
		elif _yol == "shore" and arrow_in <= 0.0:
			if _yaylim(seen_at):
				yaylim += 1
				arrow_in = YAYLIM_SN * randf_range(0.9, 1.15)
				_dal_t = 1.0 if yaylim <= 2 else 0.0      # tuş yalnız ilk iki yaylımda yazılır
				if bot and yaylim % 2 == 0:
					Input.action_press("dive")
			else:
				arrow_in = 0.3      # gören okçu yok: ok gökten düşmez, ilk gören atar
		if _dal_t > 0.0:
			_dal_t -= dt
			hud.set_qte(_dive_prompt() if _dal_t > 0.0 and _dive_t <= 0.0 else "")
		# Yüzen kütüğe çarpan geri itilir; hafif fıçı yana kayar
		Su.yana_it(player, level.swim_debris.filter(func(n: Node3D) -> bool: return not n.has_meta("kutuk")), dt)
		for node in level.swim_debris:
			if not node.has_meta("kutuk"):
				continue
			var dn := Vector2(player.global_position.x - node.global_position.x, player.global_position.z - node.global_position.z)
			if dn.length() < 1.25 and bump_cd <= 0.0 and _dive_t <= 0.0:
				bump_cd = 1.2
				player.global_position += Vector3(dn.x, 0, dn.y).normalized() * 0.8
				player.shake(0.35)
				Audio.sfx("inis", -13.0, 1.10)
				if not _swim_found.has("bump"):
					_swim_found["bump"] = true
					hud.bark("SPK_TOLGA", "D2_T_SWIM_BUMP", 2.2)
		# Kayıp fes
		if level.fez_float and level.fez_float.visible and not _swim_found.has("fez"):
			var fd := Vector2(player.global_position.x - level.fez_float.global_position.x, player.global_position.z - level.fez_float.global_position.z).length()
			if fd < 1.6:
				_swim_found["fez"] = true
				level.fez_float.visible = false
				Audio.sfx("ui_confirm", -6.0)
				# Tolga'nın kendi fesi başında ya da cebinde (H ile çıkarılır, kaybolmaz): bu yedek fes cebe girer
				# (4a'da Hüseyin'e verilebilir; docs/BRANCHING_V2.md §4)
				GameState.pocket_add("spare_fez", "fez_halic_2")
				hud.bark("SPK_TOLGA", "D2_T_FEZ_SPARE", 3.0)
		# Amfora: dalınca yakınındaysan (yolun altındaki tek amfora ya da batık kadırganın kendisi, çevresi amfora dolu)
		if _dive_t > 0.0 and not _swim_found.has("amphora"):
			var am := level.amphora_spot
			var bt := level.wreck_spot
			if Vector2(player.global_position.x - am.x, player.global_position.z - am.z).length() < 3.0 \
					or Vector2(player.global_position.x - bt.x, player.global_position.z - bt.z).length() < 7.0:
				_swim_found["amphora"] = true
				GameState.flags["amphora_seen"] = true
				hud.bark("SPK_TOLGA", "D2_T_AMPHORA", 3.5)
		# Zincir yolu: yolun yarısına gelince devriye kayığı önünden geçer
		if _yol == "chain":
			var prog := 1.0 - flat_d / maxf(total, 0.1)
			# Söz önce, kayık sonra: uyarı yolun başında söylenir, geçiş o söz bitince başlar (Tolga'nın kütük sözünü bekleyen
			# uyarı kayık geçtikten sonra çalıyordu)
			if _kayik_soz == -1.0 and prog > 0.15:
				_kayik_soz = 9.0      # söz başlayınca gerçek süresine iner (_on_line)
				hud.bark("SPK_HIKMET", "D2_H_SWIM_BOAT", 2.5)
			elif _kayik_soz > 0.0:
				_kayik_soz = maxf(_kayik_soz - dt, 0.0)
			if boat_state == "idle" and _kayik_soz == 0.0 and prog > 0.3 and (prog > 0.6 or _boat_clear(pos, goal)):
				boat_state = "crossing"
				_boat_on = false
				boat_s = 0.0
				var cross := _boat_cross(pos, goal)
				boat_path = cross["path"]
				# Yüzenin önüne en erken 3,5 sn'de, eski geçişin hızıyla (7,4 m/sn) varır; yakındaysa ağırdan hızlanır
				var cl: float = cross["len"]
				boat_len = cl
				boat_v = clampf(cl / 1.75 - 7.4, minf(1.5, cl / 3.5), 7.4)
				boat_acc = (minf(7.4, cl / 1.75 - boat_v) - boat_v) / 3.5
				# Kayığın üstünde uyarı: binilecek bir kayık değil, altından dalınacak devriye (ekranın kenarında kesilmez)
				_devriye_yazisi(true)
			if boat_state == "crossing":
				boat_v = minf(7.4, boat_v + boat_acc * dt)
				boat_s += boat_v * dt
				var bp := boat_path.sample_baked(boat_s)
				var bn := boat_path.sample_baked(boat_s + 0.8)
				level.boat.global_position = bp
				if bp.distance_to(bn) > 0.3:
					level.boat.look_at(bn, Vector3.UP)
				var away := Vector3(player.global_position.x - level.boat.global_position.x, 0.0, player.global_position.z - level.boat.global_position.z)
				var bd := away.length()
				# İkinci söz kayık yaklaşırken; dalan ya da kayığı geçiren oyuncuya bayat bayat söylenmez
				if not ikinci and bd < 15.0 and bd > 4.0 and _dive_t <= 0.0 and boat_s < boat_len and not hud.is_talking():
					ikinci = true
					hud.bark("SPK_HIKMET", "D2_H_SWIM_BOAT_2", 3.0)
				hud.set_qte(_dive_prompt() if bd < 7.0 and _dive_t <= 0.0 and not _kurek else "")
				if bd < 2.4 and _dive_t <= 0.0 and not _kurek:
					_kurek = true
					player.shake(1.2)
					level.splash(player.global_position)
					Audio.sfx("dalis", 1.5)
					hud.set_qte("")
					# Kürek sıyırır: nefes boşalır, kol savrulur, kalan yolda ağır çeker; zincirde de zor tutunur
					_breath = 0.0
					_agir_t = 1.2
					player.flail(0.9)
					hud.bark("SPK_ROWER", "D2_R_21", 2.5)
				_boat_push()
				if _devriye:
					# Dalınca ve kayık geçince söner ("altından dal" yazısı uzaklaşan kayığın üstünde, NEFES çubuğuna binerek duruyordu)
					_devriye.visible = bd < 30.0 and not _kurek and _dive_t <= 0.0 and boat_s < boat_len + 1.0
					_devriye_yerlestir()
				if boat_s >= boat_path.get_baked_length() - 1.0 or (boat_s > boat_len + 12.0 and bd > 14.0):
					boat_state = "done"
					_boat_on = true      # devriyesine döner (görüş alanında birden silinmesin)
					_devriye_yazisi(false)
					hud.set_qte("")
		await get_tree().process_frame
	if bot:
		Input.action_release("move_forward")
		print("SWIM route=%s hits=%d boat_hit=%s time=%.1f found=%s" % [_yol, hits, _kurek, elapsed, _swim_found.keys()])
		_swim_sure = elapsed
	# Hedefe kayık açılmadan varıldıysa: uyarı yazısı (uzaktan, her şeyin önünde görünür) gider, kayık devriyesine döner
	_devriye_yazisi(false)
	_boat_on = true
	_ogrendi[0] = true
	_dal_t = 0.0
	_dive_t = 0.0
	if _yol == "chain" or not _gorundu:      # kıyıda kovalanan oyuncu bir an bile durmaz
		player.frozen = true
		player.speed_mult = 1.0
	hud.set_chase("", 0.0)
	hud.set_qte("")
	hud.set_objective("")
	hud.marker.set("metre", true)
	return not _kurek


func _swim_hint() -> String:
	var t := tr("UI_SWIM_HINT")
	if GameState.pad:
		for k in ["WASD", "Shift", "CTRL"]:
			t = t.replace(k, GameState.key_hint(k))
	return t


## "CTRL: DAL!" kolda LT olarak görünür
func _dive_prompt() -> String:
	return tr("UI_QTE_DIVE").replace("CTRL", GameState.key_hint("CTRL"))


func _budget() -> void:
	await hud.fade_to(1.0, 0.6)
	_delayed_bark(1.2, "SPK_HIKMET", "D2_H_17", 3.0)
	await hud.budget_map(tr("UI_BUDGET_TITLE"), tr("UI_BUDGET_FROM"), tr("UI_BUDGET_TO"), 4.0, true)


func _delayed_bark(delay: float, speaker: String, key: String, seconds: float) -> void:
	await _wait(delay)
	hud.bark(speaker, key, seconds)


# ================================================================ son

func _end_chapter() -> void:
	_stow(false)
	player.frozen = true
	player.release_grab()
	hud.set_objective("")
	GameState.set_outcome(2, _outcome)
	GameState.flags["ch2_stumbles"] = hits - _arrow_hits      # suda yenen ok tökezleme değildir
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, _outcome != "2.5")
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		# Bölüm geçişi testi: Bölüm 2'nin sonucuyla Bölüm 3'e geç
		print("AUTOTEST chapter=2 -> 3 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter3.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter3.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW2_TITLE")
	c.nodes = [
		{"id": "fall", "key": "FLOW2_FALL", "pos": Vector2(0.5, 0.17)},
		{"id": "radio", "key": "FLOW2_RADIO", "pos": Vector2(0.5, 0.27)},
		{"id": "clean", "key": "FLOW2_CLEAN", "pos": Vector2(0.37, 0.38)},
		{"id": "stumble", "key": "FLOW2_STUMBLE", "pos": Vector2(0.63, 0.38)},
		{"id": "2.5", "key": "FLOW_2_5", "pos": Vector2(0.88, 0.38), "outcome": true},
		{"id": "horn", "key": "FLOW2_HORN", "pos": Vector2(0.5, 0.5)},
		{"id": "2.1", "key": "FLOW_2_1", "pos": Vector2(0.13, 0.63), "outcome": true},
		{"id": "2.2", "key": "FLOW_2_2K" if _kiyida_kacti else "FLOW_2_2", "pos": Vector2(0.38, 0.63), "outcome": true},
		{"id": "2.3", "key": "FLOW_2_3", "pos": Vector2(0.62, 0.63), "outcome": true},
		{"id": "2.4", "key": "FLOW_2_4", "pos": Vector2(0.87, 0.63), "outcome": true},
	]
	c.edges = [["fall", "radio"], ["radio", "clean"], ["radio", "stumble"], ["radio", "2.5"],
		["clean", "horn"], ["stumble", "horn"], ["horn", "2.1"], ["horn", "2.2"], ["horn", "2.3"], ["horn", "2.4"]]
	c.taken["fall"] = true
	c.taken["radio"] = true
	if _outcome != "2.5":
		c.taken["clean" if hits - _arrow_hits == 0 else "stumble"] = true      # alttaki "Tökezleme: N" ile aynı sayı
		c.taken["horn"] = true
	c.taken[_outcome] = true
	for id in ["2.1", "2.2", "2.3", "2.4", "2.5"]:
		if GameState.has_seen(id):
			c.seen[id] = true
	var fez_on: bool = GameState.flags.get("fez", true)
	c.footer_lines = [
		tr("UI_FLOW_STATS") % GameState.telsiz_bag + "     ·     " + tr("UI_STUMBLES") % (hits - _arrow_hits) + "     ·     " + tr("UI_FLOW_FEZ") % ("✓" if fez_on else "✗"),
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW2_NEXT") if _outcome != "2.5" else tr("UI_EARLY_END"),
		GameState.tr_pad("UI_FLOW_CONTINUE") if _outcome != "2.5" else GameState.tr_pad("UI_FLOW2_REPLAY"),
	]
	return c


# ================================================================ yardımcılar

func _h(key: String) -> void:
	await hud.say("SPK_HIKMET", key)


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _say(speaker: String, key: String) -> void:
	await hud.say(speaker, key)


func _wait(s: float) -> void:
	if Stage.fast():      # film koşusunda (PACE) beklemeler gerçek
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout


func _now() -> float:
	return GameState.play_time      # duraklatmada akmaz (söz de duruyor, öncelik onunla biter)


## Replik sesinin süresi (yoksa verilen yedek süre).
func _voice_len(key: String, fallback: float) -> float:
	var vs := hud.voice_stream(GameState.line_variant(key))
	return GameState.voice_len(vs) if vs else fallback


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


# ================================================================ otomatik test

## Test oyuncusu: W'yi basılı tutar, engelden A/D ile kaçar, halatta ve kütükte zıplar, kayınca toparlanır.
## Varsayılan varyant ilk halatı bilerek kaçırır (en az bir tökezleme -> 2.1); "bos" bir kez yakalanana dek kıpırdamaz.
var _bot_kay := 0.0

func _auto_step(s: float, delta: float) -> void:
	var tur := GameState.autotest_variant
	if tur == "bos" and _kac_kez == 0:
		return
	Input.action_press("move_forward")
	var x := level.world_to_x(player.global_position)
	var hedef := clampf(x, -3.6, 3.6)
	for o in level.obstacles:
		var ds: float = o["s"] - s
		if o["resolved"] or ds > 15.0:
			continue
		var k: String = o["kind"]
		if k == "istif":      # yol ayrımı: zincir botu soldan (kısa, kütüklü), ötekiler sağdaki cepten
			hedef = float(o["x"][0]) - 1.0 if tur.contains("chain") else float(o["x"][1]) + 1.4
			if tur == "yigin":      # yığını anlamayan oyuncu: ortadan toslar, durakta açıldığı yerden dümdüz koşar
				hedef = 1.5 if _kac_kez == 0 else x
			break
		if k in ["rope", "kutuk"]:
			var atlama: bool = tur == "" and k == "rope" and o["s"] < 30.0
			if _engel_onde(o, x) and ds < 2.6 and ds > 0.0 and not atlama:
				player.jump()
			if k == "kutuk":
				hedef = x
			continue
		if ds < 0.0 or k == "cekilen" and o.get("acik", false):
			continue
		var en := INF
		for a: float in [-3.4, -2.2, 0.0, 2.2, 3.4]:
			if not _engel_onde(o, a) and absf(a - x) < en:
				en = absf(a - x)
				hedef = a
		break
	var sag_x := signf(player.camera.global_basis.x.dot(level.track.global_transform.basis.x))
	var fark := (hedef - x) * (sag_x if sag_x != 0.0 else 1.0)
	for a: Array in [["move_right", fark > 0.15], ["move_left", fark < -0.15]]:
		if a[1]:
			Input.action_press(a[0], clampf(absf(fark) * 2.0, 0.2, 1.0))
		else:
			Input.action_release(a[0])
	_bot_kay = _bot_kay + delta if _kay.kayiyor else 0.0
	_kay.tus = -signf(_kay.egim) if _bot_kay > 0.45 else 0.0
	if s > Slipway.LENGTH - 1.0 - ATLA_M + 1.0 and tur != "" and not _atladi:
		_atladi = true
		player.jump()


func _bot_birak() -> void:
	if GameState.autotest:
		for a in ["move_forward", "move_left", "move_right", "sprint"]:
			Input.action_release(a)


func _autotest_report() -> void:
	var expected: String = {"": "2.1", "perfect": "2.2", "chain": "2.3", "chainfail": "2.4", "red": "2.5", "bos": "2.1"}.get(GameState.autotest_variant, "?")
	var ok := _outcome == expected
	# Serbest yüzmede oklar rastgele: kıyıda 2.1 ya da 2.2; zincirde bot kayığın altından dalar
	if GameState.autotest_variant == "swimshore":      # bakış geçerken dalmayan görülür ve yakalanır
		ok = _outcome == "2.1" and _gorundu
	elif GameState.autotest_variant == "swimkac":      # görülür, kovalanır, önündeki askeri yandan geçip saklanır
		ok = _outcome == "2.2" and _gorundu and _kiyida_kacti
	elif GameState.autotest_variant == "swimsneak":      # her uyarıda dalan görülmeden çıkar
		ok = _outcome == "2.2" and not _gorundu
	elif GameState.autotest_variant == "swimchain":
		ok = _outcome == "2.3"
	if _swim_sure > 65.0:      # akıntı yardımı 70 sn'de gelir: ona kalan yüzücü bir yere takılmıştır (iskele kazığı)
		ok = false
		printerr("AUTOTEST: yüzüş %.0f sn sürdü, yolda takılıyor" % _swim_sure)
	if not ok:
		printerr("AUTOTEST: beklenen sonuç %s, gelen %s" % [expected, _outcome])
	if GameState.autotest_variant == "bos":      # boş duran en az bir kez kadırganın altında kalır
		ok = _outcome == "2.1" and _kac_kez > 0
	if GameState.autotest_variant == "yigin":      # aynı durakta sonsuz döngü yok: ikinci yakalanmadan sonra önü açık başlar
		ok = _kac_kez == 2
		if not ok:
			printerr("AUTOTEST: yığında %d kez yakalandı, 2 bekleniyordu" % _kac_kez)
	if GameState.autotest_variant == "perfect" and hits != 0:
		ok = false
		printerr("AUTOTEST: kusursuz koşuda %d tökezleme" % hits)
	if GameState.autotest_variant == "" and hits == 0:
		ok = false
		printerr("AUTOTEST: tökezleme bekleniyordu")
	if GameState.chapter_outcomes.get(2, "") != _outcome:
		ok = false
		printerr("AUTOTEST: bölüm sonucu kaydedilmedi")
	if GameState.chapter_outcomes.has(1) and GameState.bag.size() != 5:
		ok = false
		printerr("AUTOTEST: Bölüm 1'in çantası Bölüm 2'ye taşınmadı")
	print("AUTOTEST %s chapter=2 variant=%s outcome=%s stumbles=%d telsiz=%d" % ["PASS" if ok else "FAIL", GameState.autotest_variant, _outcome, hits, GameState.telsiz_bag])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(file_name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(0.6, false).timeout
	# 1. Varış: arkadaki kadırgaya bakış
	_gemi_basa()
	player.global_position = level.s_to_world(LAND_S, 0.0, 0.3)
	player.face(level.s_to_world(ship_s + BOW - 2.0, 0.0, 2.8))
	hud.bark("SPK_TOLGA", "D2_T_03", 30.0)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c2_01_varis.png")

	# 1b. Kadırga yandan
	hud.bark("SPK_SOLDIER", "D2_S_06", 30.0)
	player.global_position = level.s_to_world(ship_s + 4.0, 4.2, 0.3)
	player.face(level.s_to_world(ship_s - 1.0, 0.0, 3.0))
	await _shot("c2_08_kadirga.png")

	# 2. Koşu: yağlı bölge, yol ayrımı, kızağın ucu; kadırga ardında
	hud.set_objective(tr("UI_OBJ_RUN"))
	hud.bark("SPK_SOLDIER", "D2_S_ROPE", 30.0)
	for k: Array in [[-20.0, 0.0, "a_bas"], [14.0, 0.0, "b_halat"], [40.0, 0.0, "c_yag"], [78.0, 0.0, "d_ayrim"], [90.0, 6.6, "e_cep"], [92.0, -2.6, "f_sol"], [116.0, 0.0, "g_uc"]]:
		ship_s = float(k[0]) - 9.0 - BOW
		level.set_ship_s(ship_s)
		hud.set_chase(tr("UI_CHASE"), 0.65)
		player.global_position = level.s_to_world(k[0], k[1], 0.3)
		player.face(level.s_to_world(float(k[0]) + 22.0, float(k[1]) * 0.6, -1.0))
		await get_tree().create_timer(0.4, false).timeout
		await _shot("c2_02_kosu_%s.png" % k[2])
	player.global_position = level.s_to_world(60.0, 0.0, 0.3)
	player.face(level.s_to_world(ship_s, 0.0, 3.0))
	await _shot("c2_02_kosu_h_arka.png")

	# 3. Aşağıda Haliç ve karşıda şehir
	hud.set_qte("")
	player.global_position = level.s_to_world(110.0, 2.4, 0.3)
	player.face(level.end_point() + Vector3(10, 4, -120))
	hud.bark("SPK_HIKMET", "D2_H_WARRANTY_END", 30.0)
	await _shot("c2_03_halic.png")

	# 3a. Koşarken arkaya bakış: tepe, kızak yolu, solda Galata (tek harita)
	player.global_position = level.s_to_world(70.0, 0.0, 0.3)
	player.face(level.s_to_world(0.0, -30.0, 6.0))
	await _shot("c2_13_arka.png")
	# 3a'. Sudan kıyıya bakış: kızak, kıyıya çekilmiş kadırgalar, Galata
	player.global_position = _water(level.swim_start() + Vector3(-10.0, 0, -25.0))
	player.face(level.end_point() + Vector3(-40.0, 12.0, 30.0))
	await _shot("c2_14_sudan.png")
	# 3a''. Sudan Haliç'in ağzına: zincir, Galata, karşıda Ayasofya
	player.face(level.world_chain() + Vector3(0, 8.0, 0))
	await _shot("c2_15_agiz.png")

	# 3a-4. Kıyı: tomruk havuzu ve okçular, karakolun ötesindeki çıkış yeri, kaçılacak kumsal
	_place_watchers()
	hud.set_objective("")
	hud.set_chase("", 0.0)
	var e := level.end_point()
	var ly := _shore_landing()
	for k: Array in [["a_tomruk", Vector3(4, 0, -9), Vector3(22, 0.6, 2)], ["b_iskele", Vector3(30, 0, -8), Vector3(36, 0.8, 3)], ["c_cikis", ly - e + Vector3(1, 0, -7), ly - e + Vector3(-3, 0.8, 0)]]:
		player.gravity_on = false
		player.global_position = _water(e + (k[1] as Vector3))
		player.face(Vector3(e.x, level.water_y, e.z) + (k[2] as Vector3))
		await get_tree().create_timer(0.4, false).timeout
		await _shot("c2_16_%s.png" % k[0])
	player.global_position = ly
	player.face(_shore_look(ly))
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c2_16_d_kumsal.png")
	player.global_position = Vector3(e.x + 26.0, _ground_y(e.x + 26.0, e.z + 2.0), e.z + 2.0)
	player.face(e + Vector3(6.0, 2.0, 2.5))
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c2_16_e_kizaga.png")

	# 3b. Kızağın ucundan Haliç'e uçuş
	hud.set_qte("")
	hud.set_objective("")
	hud.set_chase("", 0.0)
	var land := level.swim_start()
	var fly := level.end_point().lerp(land, 0.35) + Vector3(0, 2.4, 0)
	player.gravity_on = false
	player.global_position = fly
	player.face(land + Vector3(0, -1.0, -10))
	hud.bark("SPK_TOLGA", "D2_T_FALL_SCREAM", 30.0)
	await get_tree().create_timer(0.35, false).timeout
	await _shot("c2_09_ucus.png")

	# 3c. Sualtı
	player.global_position = Vector3(land.x, level.water_y - Player.EYE - 1.4, land.z)
	player.face(land + Vector3(-6, -0.4, -20))
	level.bubbles(player.global_position + Vector3(1.2, Player.EYE - 1.0, -4.0), 2.0)
	hud.bark("SPK_HIKMET", "D2_H_09", 30.0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c2_10_sualti.png")
	# 3d. Sualtı: yosun ormanı, balıklar ve batık kadırga (zincir yolu)
	var cp0 := level.chain_point()
	var uw := land.lerp(cp0, 0.45)
	player.global_position = Vector3(uw.x, level.water_y - Player.EYE - 1.5, uw.z)
	var wk := land.lerp(cp0, 0.62) + Vector3(-4.0, 0, 3.0)
	player.face(Vector3(wk.x, level.water_y - 3.6, wk.z))
	level.bubbles(player.global_position + Vector3(0.5, Player.EYE - 0.6, -1.0), 2.0)
	hud.bark("SPK_TOLGA", "D2_T_AMPHORA", 30.0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c2_11_batik.png")
	# 3e. Serbest yüzme: ok uyarısı, yüzen kütük, kayıp fes, demirli kadırgalar
	player.global_position = _water(land.lerp(level.shore_point(), 0.1))
	player.face(level.fez_float.global_position + Vector3(-2, 0.2, -6))
	OkUcusu.halka(level, player.global_position + Vector3(-1.2, 0, -3.0), 5.0, {"su": level.water_y})
	hud.set_objective(tr("UI_OBJ_SWIM_SHORE"))
	hud.set_chase(tr("UI_SWIM_BREATH"), 0.7, false)
	hud.set_prompt(_swim_hint())
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c2_12_yuzme.png")
	hud.set_prompt("")
	player.global_position = _water(land)

	# 4. Suda: karar
	hud.set_chase("", 0.0)
	hud.set_objective(tr("UI_OBJ_SWIM"))
	player.gravity_on = false
	player.global_position = _water(level.swim_start())
	player.face(level.swim_start() + Vector3(-12, 2.0, -60))
	YonSecimi.kur(self, hud, tr("UI_OBJ_SWIM"), [[_shore_landing() + Vector3(0, 1.2, 0), tr("UI_CHOICE_SHORE")], [_ufuk_zincir, tr("UI_CHOICE_CHAIN")]])
	await get_tree().create_timer(1.0, false).timeout
	await _shot("c2_04_karar.png")

	# 5. Kayık geliyor: dal!
	hud.set_objective("")
	var cp := level.chain_point()
	var mid := level.swim_start().lerp(cp, 0.55)
	player.global_position = _water(level.swim_start().lerp(cp, 0.45))
	var far := level.swim_start().lerp(cp, 0.75)
	level.boat.visible = true
	level.boat.global_position = Vector3(far.x + 6, level.water_y, far.z + 2)
	level.boat.look_at(Vector3(far.x - 20, level.water_y, far.z), Vector3.UP)
	player.face(level.boat.global_position + Vector3(0, 0.3, 0))
	hud.bark("SPK_ROWER", "D2_R_21", 30.0)
	hud.set_qte(_dive_prompt())
	await _shot("c2_05_kayik.png")

	# 6. Bütçe haritası
	hud.set_qte("")
	var m := BudgetMap.new()
	m.title = tr("UI_BUDGET_TITLE")
	m.from_label = tr("UI_BUDGET_FROM")
	m.to_label = tr("UI_BUDGET_TO")
	m.progress = 1.0
	hud.add_child(m)
	hud.bark("SPK_HIKMET", "D2_H_17", 30.0)
	await _shot("c2_06_butce.png")
	m.queue_free()

	# 7. Akış şeması
	_outcome = "2.3"
	hits = 1
	GameState.seen_outcomes = {"2.1": true}
	var chart := _make_chart()
	hud.add_child(chart)
	await _shot("c2_07_akis.png")
	get_tree().quit()


extends Node3D
## Bölüm 3 — Vaka 1453-T (Nihat · Zaman Bürosu ve Hikmet'in garajı). CHAPTERS §7, Bölüm 3.
##
## Akış: Nihat'ın odası (pnömatik tüpten dosya, Form Z-1) → Başdenetçi Saniye Hanım'ın
## brifingi → kostüm deposu (fötr şapka) → saha asansörü → 2026, Hikmet'in garajı →
## Paradoks İzi (isteğe bağlı: leblebi kabukları, fes püskülü, koli bandı + tekmenin
## hologramı) → Hikmet'in sorgusu (doğruyu söyletme olasılığı %) → yalanı yakala ya da
## geç → ⏱ makineye ne yapılacak → 5 sonuç ve akış şeması.
##
## Sonuçlar: 3.1 el konuldu · 3.2 mühürlendi · 3.3 bırakıldı, kartvizit · 3.4 eli boş ·
## 3.5 çay içildi.
##   --autotest[=tea|confiscate|seal|lie|radio]   (varsayılan: 3.3)

const PERSUADE_BASE := 30.0
const TRACE_BONUS := 15.0
const REL_NAMES := {-2: "UI_REL_ENEMY", -1: "UI_REL_COLD", 0: "UI_REL_NEUTRAL", 1: "UI_REL_FRIEND", 2: "UI_REL_PARTNER"}

var bureau: Bureau
var garage: Garage
var hikmet: Hikmet
var player: Player
var hud: Hud
var phase := "intro"    # intro, office, bureau, garage, interro, done
var _outcome := ""
var _done: Dictionary = {}
var _clues: Dictionary = {}
var _approach := ""
var _persuade := PERSUADE_BASE
var _busy := false
var _flavor_idx: Dictionary = {}
var _clue_nodes: Dictionary = {}
var _seconds_told := false          # Saniye'nin "beş kayıp saniye" sözü (ikinci konuşmada)
var _lost: Dictionary = {}          # Hikmet'in süpürüp kararttığı ipuçları
var _clock := -1.0                  # Büro alarmı: asansöre kalan süre (sn); -1 kapalı
var _obj := ["", null, 1.6]         # geçerli hedef (süre eki için yeniden yazılır)
var _obj_tick := 0.0
var _alarm_lights: Array[OmniLight3D] = []
var _sab_on := false                # garajda Hikmet delil karartıyor
var _sab_tw: Tween
var _sab_target := ""
var _sab_cd := 0.0
var _sab_uyari_t := -1.0            # "Delile gidiyor" bu süpürmede söyleneli geçen süre (sn); -1 henüz söylenmedi
var _kayip_soz := false             # ipucu gitti, "tertemiz oldu" ve "Delil karartıldı" sözleri sürüyor
var _perde_soz := 0                 # görünmezliğin sırada bekleyen ya da çalan sözleri (şaşırma, kendi kendine plan, not)
var _radio: Node3D
var _hikmet_saw_fly := false        # Hikmet, Nihat'ı uçarken gördü (İkna +10)
var _garaj_hazir := false           # garaj girişi bitti: Hikmet sorgulanabilir
var _istem_hal := -1                # istemin yazıldığı andaki hal (iş sürüyor / Hikmet konuşuyor)
var _masa: Node3D                   # sorgu masası (sandık): garajla birlikte kurulur
var _eaves := false                 # görünmez Nihat, Hikmet'in kendi kendine söylendiğini duydu (yalan önceden bilinir)


func _ready() -> void:
	GameState.snapshot(3)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	player.hand_style = "nihat"   # Nihat oynanır: Tolga'nın çantası elde olmaz
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	# Paradoks Tarayıcısı elde (eskiden bölüm boyunca el görünmüyordu: tarama ışını boşluktan çıkıyordu)
	player.show_remote(true)
	hud.set_nihat_mode(true)
	hud.set_fez(false)
	hud.meters.loyalty = _loyalty()
	hud.meters._shown_loyalty = _loyalty()
	_load_bureau()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _process(delta: float) -> void:
	# Büro alarmı: süre azalır, hedef satırında geri sayım; kırmızı ışıklar yanıp söner
	# Sayaç yalnız oyuncu serbestken işler: brifing ve depo konuşmaları (oyuncu donuk, ~66 sn) 150 sn'lik sürenin
	# %40'ını yiyordu; oyuncu geçemeyeceği repliklerle cezalandırılıyordu
	if _clock > 0.0 and not _busy:
		_clock = maxf(0.0, _clock - delta)
		_obj_tick -= delta
		if _obj_tick <= 0.0:
			_obj_tick = 0.5
			_show_objective()
	for i in _alarm_lights.size():
		var l := _alarm_lights[i]
		if is_instance_valid(l):
			var yanik := fmod(Time.get_ticks_msec() / 1000.0 + i * 0.3, 0.9) < 0.45
			l.light_energy = 6.0 if yanik else 0.6
			(_cakarlar[i][1] as Node3D).visible = yanik
	if phase == "garage" and player and player.tarayici and player.tarayici.isi:
		player.set_scanner(_iz_yakin())
	# Delil karartma: Hikmet süpürürken yakalanırsa bırakır
	_sab_cd = maxf(0.0, _sab_cd - delta)
	if _sab_uyari_t >= 0.0:
		_sab_uyari_t += delta
	# (Zaman Perdesi inikken Hikmet yanındaki Nihat'ı görmez: görünmez oyuncu onu durduramaz)
	if _sab_on and _sab_target != "" and hikmet and player and not _busy and not _gorunmez():
		var d := Vector2(player.global_position.x - hikmet.global_position.x, player.global_position.z - hikmet.global_position.z).length()
		if d < 1.7:
			_sab_caught()
	# İstem yalnız bakış değişince yazılıyordu: iş ya da konuşma biterken zaten Saniye'ye, Hikmet'e bakan oyuncu
	# "[E] Konuş"u hiç görmüyordu
	var hal := int(_busy) + 2 * int(phase == "garage" and _hikmet_mesgul())
	if hal != _istem_hal:
		_istem_hal = hal
		if not _busy and player:
			_on_focus(player.focus_id)


## Garajda konuşma sürüyor: E o sırada altyazıyı geçer. Aynı basış Hikmet'in geri dönüşsüz sorgusunu da başlatıyor,
## repliği geçmek isteyen oyuncu kalan ipuçlarını kaybediyordu.
func _hikmet_mesgul() -> bool:
	if not _garaj_hazir or _holo_var:
		return true
	if _clues.size() + _lost.size() >= 3:
		return false      # iz bitti, hedef "Hikmet'i sorgula" diyor: kaybedilecek ipucu yok, son yorum yürürken sürer
	return hud.line_open or hud.chain_busy() or hud._say_waiting > 0


func _gorunmez() -> bool:
	return player.powers != null and player.powers.cloaked


## Hikmet oyuncuya döner; görünmezse bakmaz, perde inince NihatPowers bakışı geri verir (işaret onun okuduğu işaret).
func _hikmet_bak() -> void:
	if _gorunmez():
		hikmet.look_target = null
		hikmet.set_meta("veil_prev_look", true)
	else:
		hikmet.look_target = player


func _objective(key: String, target: Variant = null, h := 1.6) -> void:
	_obj = [key, target, h]
	_show_objective()


func _show_objective() -> void:
	var text: String = tr(_obj[0]) if _obj[0] != "" else ""
	if text != "" and _clock >= 0.0 and phase in ["office", "bureau"]:
		text += "\n" + tr("UI_CH3_ALARM_CLOCK") % [int(_clock) / 60, int(_clock) % 60]
	hud.set_objective(text, _obj[1], _obj[2])


func _loyalty() -> float:
	return float(GameState.flags.get("sadakat", 60))


func _add_loyalty(d: int) -> void:
	GameState.flags["sadakat"] = clampi(int(_loyalty()) + d, 0, 100)
	hud.meters.set_loyalty(_loyalty())


func _set_persuade(v: float) -> void:
	_persuade = clampf(v, 0.0, 100.0)
	hud.meters.set_persuade(_persuade)


# ================================================================ sahneler

func _load_bureau() -> void:
	bureau = Bureau.new()
	add_child(bureau)
	player.global_position = Bureau.SPAWN_POS
	player.face(Vector3(0, 1.2, 4.3))
	bureau.mufide.look_target = player
	bureau.riza.look_target = player
	# 1815 kapısının önündeki çamurlu izler: burada yalnız bakılır, izler durur; kimin olduğu Bölüm 17'de anlaşılır
	load("res://scripts/uc_sekme_1815.gd").izleri_kur(bureau)
	_paket_kur()


func _load_garage() -> void:
	bureau.get_parent().remove_child(bureau)      # aynı karede kurulan garajla üst üste binmesin (queue_free kare sonunda siler)
	bureau.queue_free()
	bureau = null
	garage = Garage.new()
	add_child(garage)
	garage.spin = 0.3
	# Tolga'nın aldığı eşyalar raflarda yok
	for id in GameState.bag:
		if garage.items.has(id):
			garage.set_item_visible(id, false)
	for id in garage.items:
		(garage.items[id]["body"] as StaticBody3D).collision_layer = 0
	if GameState.flags.get("panel_cracked", false):
		garage.panel_screen.modulate = Color("ff5a4a")
		garage.panel_catlat()      # Bölüm 1'de tekmelenen cam burada da çatlak
	garage.panel_screen.text = "14:53"
	hikmet = Hikmet.new()
	hikmet.position = Garage.HIKMET_POS
	add_child(hikmet)
	hikmet.look_target = player
	_build_clues()
	# Sorgu masası, üstündeki telsiz ve tezgâhtaki çay takımı baştan yerinde (72 cm'lik sandık E'ye basılınca, telsiz
	# cızırdayınca, ocak ve tepsi Hikmet tezgâha varınca oyuncunun gözü önünde bir karede beliriyordu)
	_masa = masa_kur(self, tepsi_dur())
	_telsiz_koy()
	_cay_kur()
	player.global_position = Garage.SPAWN_POS + Vector3(0.6, 0, 0.3)
	player.face(hikmet.global_position + Vector3(0, 1.3, 0))


## Paradoks İzi ipuçları: leblebi kabukları, fes püskülü ipi, koli bandı parçaları.
func _build_clues() -> void:
	var shells := Node3D.new()
	shells.position = Vector3(-2.85, 0.0, 1.0)
	garage.add_child(shells)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var ok := Ofis.new()
	for i in 22:      # soyulmuş zar: ince, içi boş yarım kabuk (yassı top idi); arada üç dane düşmüş
		var t := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0, TAU), PI if i % 3 == 0 else rng.randf_range(-0.5, 0.5))),
			Vector3(rng.randf_range(-0.25, 0.25), 0.0055, rng.randf_range(-0.2, 0.2)))
		var c := Color("d8b27a").lerp(Color("b98a52"), rng.randf())
		var boy := rng.randf_range(0.0075, 0.0095)
		if i < 3:
			ok.torna(t, [[0.0, -0.005], [0.0045, -0.0042], [0.0062, 0.0], [0.0048, 0.0042], [0.0014, 0.0062], [0.0, 0.0064]], c.lightened(0.15), 12)
			continue
		for ters: bool in [false, true]:
			ok.kabuk(t, func(u: float, v: float) -> Vector3:
				var a := 0.12 + u * 1.45
				var r := boy * (1.0 + 0.10 * sin(v * TAU * 3.0 + i) * u) * (0.96 if ters else 1.0)
				return Vector3(sin(a) * cos(v * TAU) * r, -cos(a) * r * 0.8, sin(a) * sin(v * TAU) * r), 4, 12, func(_u, _v): return c.lightened(0.12) if ters else c, true, ters, "mat")
	ok.kur(shells)
	_clue(shells, "clue:shells", Vector3(0.7, 0.4, 0.6))
	var tassel := Node3D.new()
	tassel.position = Garage.PLATFORM_POS + Vector3(0.45, 0.133, 0.35)      # platformun sacı 0,13'te: püskül de halkası da sacın altında kalıyor, hiç görünmüyordu
	garage.add_child(tassel)
	# Fesin püskülü: kopuk ibrişim kordon, düğüm, yere yayılan siyah ipek teller (bir çubukla bir top idi)
	var op := Ofis.new()
	var ip := Color("1c1a20")
	var onceki := Vector3(-0.13, 0.004, -0.05)
	for i in range(1, 9):
		var k := i / 8.0
		var n := Vector3(lerpf(-0.13, 0.02, k), 0.004, -0.05 + sin(k * 5.0) * 0.028)
		op.boru(onceki, n, 0.0028, ip.lightened(0.06), "parlak", 6)
		onceki = n
	op.torna(Transform3D(Basis(Vector3.BACK, -PI / 2.0), onceki + Vector3(-0.006, 0.004, 0)), [[0.0, 0.0], [0.006, 0.001], [0.0092, 0.007], [0.0088, 0.014], [0.0062, 0.018], [0.0078, 0.024], [0.0, 0.026]], ip.lightened(0.10), 14, "parlak")
	for i in 46:
		var a := rng.randf_range(-0.42, 0.42)
		var boy := rng.randf_range(0.085, 0.115)
		var a1 := a + rng.randf_range(-0.16, 0.16)
		var bas := onceki + Vector3(0.016, rng.randf_range(0.002, 0.009), rng.randf_range(-0.005, 0.005))
		var orta := bas + Vector3(cos(a), 0, sin(a)) * boy * 0.5
		orta.y = rng.randf_range(0.002, 0.006)
		var son := orta + Vector3(cos(a1), 0, sin(a1)) * boy * 0.5
		son.y = 0.0015
		var c := ip.lightened(rng.randf() * 0.14)
		op.boru(bas, orta, 0.0011, c, "parlak", 4)
		op.boru(orta, son, 0.0009, c, "parlak", 4)
	op.kur(tassel)
	_clue(tassel, "clue:fez", Vector3(0.6, 0.4, 0.6))
	var tape := Node3D.new()
	tape.position = garage.panel_node.global_position + Vector3(-0.35, 0.0, 0.35)
	garage.add_child(tape)
	var ob := Ofis.new()
	for i in 6:      # yırtılmış koli bandı: kenarı tırtıklı, ucu kıvrılmış ince şerit (düz tahta parçası gibiydi)
		var t := Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)), Vector3(rng.randf_range(-0.17, 0.17), 0.0015 + i * 0.0006, rng.randf_range(-0.14, 0.14)))
		var boy := rng.randf_range(0.07, 0.13)
		var kiv := rng.randf_range(0.35, 1.5)
		var c := Garage.C_TAPE.darkened(rng.randf() * 0.18)
		for ters: bool in [false, true]:
			ob.kabuk(t, func(u: float, v: float) -> Vector3:
				var uc := 0.004 * sin(v * 40.0 + i) if u < 0.01 or u > 0.99 else 0.0
				var k := maxf(u - 0.62, 0.0) / 0.38      # uç yukarı kıvrılır
				var x := (minf(u, 0.62) - 0.5) * boy
				if k > 0.0:
					x += sin(k * kiv) / kiv * boy * 0.38
				return Vector3(x + uc, (1.0 - cos(k * kiv)) / kiv * boy * 0.38, (v - 0.5) * 0.048), 14, 8, func(_u, _v): return c.lightened(0.10) if ters else c, false, ters, "parlak")
	ob.kur(tape)
	_clue(tape, "clue:tape", Vector3(0.7, 0.5, 0.7))


func _clue(node: Node3D, id: String, size: Vector3) -> void:
	_clue_nodes[id] = node
	for mi in node.find_children("*", "MeshInstance3D", true, false):      # dağınık parçalar tek ağda: ortak temas gölgesi altlarına koca siyah bir leke koyuyordu
		mi.set_meta("is_golgesiz", true)
	Props.interactable(node, id, size, Vector3(0, size.y / 2.0, 0))
	# Tarayıcı işareti: hafifçe parlayan halka
	# (ince çizgi: kalın ve çok parlakken yerde beyaz bir tabak gibi duruyordu)
	var ring := Props.ring(node, 0.262, 0.27, Vector3(0, 0.006, 0), Color("3fd8a8"), Vector3.ZERO, 0.9)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.name = "Marker"


# ================================================================ ana akış

const YururSoz := preload("res://scripts/level/yurur_soz.gd")
const BuroKoridor := preload("res://scripts/level/buro_koridor.gd")
const Ofis := preload("res://scripts/level/ofis.gd")


func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH3_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH3_SUB"), 20, Color(1, 1, 1, 0.7)]], 1.8)
	hud.clear_card()
	_cakar_kur()
	_capture_mouse()
	await hud.fade_to(0.0, 0.6)

	# Nihat'ın odası: pnömatik tüp
	phase = "office"
	player.frozen = false      # ilk iki söz odada gezerken duyulur (dosyaya dek 15 sn donuktu)
	await _n("D3_N_01")
	bureau.capsule.visible = true
	var tw := create_tween()
	tw.tween_property(bureau.capsule, "position:y", 0.98, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tw.finished
	player.shake(0.3)
	bureau.file_node.visible = true
	bureau.dosya_katman(2)
	_objective("UI_OBJ3_FILE2", hud.spot("file"), 0.3)
	await _n("D3_N_02")
	await _step("file", _take_file)
	_objective("UI_OBJ3_MUFIDE", hud.spot("mufide"), 0.9)
	phase = "bureau"
	await _step("mufide", _briefing)
	# Büro'da beş kayıp saniye saklı (Büro'nun nesneleri; koridordaki panoda sayılır): daveti Saniye ikinci konuşmada söyler
	_objective("UI_OBJ3_DEPOT", hud.spot("riza"), 0.9)
	await _step("riza", _depot)
	_objective("UI_OBJ3_LIFT", hud.spot("lift"), 0.6)
	await _step("lift", _lift)

	# 2026: garaj
	phase = "garage"
	await _garage_intro()
	_garaj_hazir = true
	_trace_objective()
	if not _busy:
		player.frozen = false      # o an ipucu taranıyorsa taramanın ortasında çözülmesin
	if not GameState.autotest:
		_sabotage()
	await _step("hikmet", _interrogation)
	await _end_chapter()


## Etkileşimle tamamlanan adım. Otomatik testte adım doğrudan oynatılır.
## İki yol aynı anda işaretli: Hikmet'i sorgula (altın) ya da kalan ipuçlarını tara (her biri kendi renginde)
func _trace_objective() -> void:
	# Adları olan işaretler: hedef kutusunun altında renkli açıklama satırı çıkar (adsızken renkli baklavaların ne olduğu
	# anlaşılmıyordu). Taranan ya da süpürülen ipucunun adı boş kalır: listeden düşer, renkler yerinde durur
	if _clues.size() + _lost.size() >= 3:
		# Üçü de bitti: "tara (3/3)" 16 sn asılı kalıyordu. Hologram oynayacaksa hedef ondan sonra yazılır (E o zaman çalışır)
		if _holo_var:
			hud.set_objective("")
		else:
			hud.set_objective(tr("UI_OBJ3_HIKMET"), hud.spot("hikmet"), 0.9)
		return
	var adlar := {"clue:shells": tr("UI_CLUE3_SHELLS"), "clue:fez": tr("UI_CLUE3_FEZ"), "clue:tape": tr("UI_CLUE3_TAPE")}
	for id: String in adlar:
		if _clues.has(id) or _lost.has(id):
			adlar[id] = ""
	var clues := hud.spots(["clue:shells", "clue:fez", "clue:tape"], func(id): return _clues.has(id) or _lost.has(id), adlar, 0.4)
	hud.set_objective(tr("UI_TARA_DENE") % Player.Tarayici.tus() if _deneme else tr("UI_OBJ3_TRACE") % _clues.size(), hud.spot("hikmet"), 0.9, clues, tr("SPK_HIKMET"))


func _step(id: String, handler: Callable) -> void:
	if GameState.autotest:
		# Oyuncu depoyla tezgâhın önünden konuşur; testte de oradan (kapıdan bakınca Asır duvarın ardında kalır)
		if id == "riza":
			player.global_position = Vector3(1.2, 0, -12.6)
		if id == "mufide" and bureau and bureau.mufide:
			# Testte de Saniye'nin yanında konuşulur (kareler koridorun ucundan çekiliyordu)
			# Masanın önünde (masa artık doğudaki odasında, koridora bakıyor)
			var mp: Vector3 = bureau.mufide.global_position
			player.global_position = bureau.to_global(Bureau.VISITOR_POS)
			player.face(mp + Vector3(0, 1.4, 0))
		if id == "hikmet" and GameState.autotest_variant != "lie":
			for c in ["clue:shells", "clue:fez", "clue:tape"]:
				await _scan(c)
		await handler.call()
		return
	while not _done.has(id):
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame


# ---------------------------------------------------------------- Büro

func _take_file() -> void:
	_busy = true
	bureau.file_node.visible = false
	bureau.dosya_katman(0)
	Audio.sfx("newspaper", -12.0, 1.2)
	player.show_prop("form", 3.0)        # alınan dosya bir süre elde görünür (yalnız masadan kayboluyordu)
	_tavuk_birak()
	# Dosya elde: hedef hemen sonraki adıma geçer (alarm ve replikler boyunca "dosyayı al" kalıyordu)
	_objective("UI_OBJ3_MUFIDE", hud.spot("mufide"), 0.9)
	# Nihat kendini tanıtır (v0.99.109: oyuncu Tolga'dan Nihat'a geçtiğini yalnız bölüm kartından anlıyordu), sonra
	# kontrol oyuncuda: alarm ve dosyanın ayrıntısı yolda çalar. "Rapor ver" yazar yazmaz Saniye'nin istemi de çalışır (sözler
	# bitene dek 32 sn çalışmıyordu, yol 9 sn'ydi); erken varan, kalan sözleri masanın önünde dinler
	_done["file"] = true
	_busy = false
	_yol_sozu()
	while GameState.autotest and _yolda:
		await get_tree().process_frame


## Dosyadan Başdenetçi'ye giderken duyulanlar. Alarm Nihat'ın ilk sözünden sonra başlar; süre duyuru bitince işler
var _yolda := false
var _duyuruldu := false      # Saniye alarmı duyurdu

func _yol_sozu() -> void:
	_yolda = true
	await hud.soz_akisi([["SPK_NIHAT", "D3_N_03"], ["SPK_NIHAT", "D3_N_ALARM", _alarm_yak],
		["SPK_MUFIDE", "D3_M_ALARM", _anons.bind(true)], ["SPK_NIHAT", "D3_N_04", _anons.bind(false)]], {"is": true})
	if _duyuruldu:
		_anons(false)
	_yolda = false


## Saniye duyuruyu masasındaki mikrofondan yapar (hoparlörden duyulur; karşısına varan oyuncu mikrofonun ışığını görür)
func _anons(acik: bool) -> void:
	if acik:
		_anons_izle()
	if is_instance_valid(_mikrofon):
		(_mikrofon.get_node("Isik") as Node3D).visible = acik
	if not acik and _clock < 0.0 and phase != "garage":
		_clock = 150.0 if not GameState.autotest else 999.0


## Duyuru ancak gerçekten duyulunca duyurulmuş sayılır: sırada beklerken oyuncu Saniye'ye E basınca söz düşüyor, süreyi
## söyleyen tek cümle hiç duyulmadan 2,5 dakika işlemeye başlıyordu
func _anons_izle() -> void:
	while is_inside_tree() and not _duyuruldu:
		_duyuruldu = GameState.autotest or (hud.line_open and hud.acik_anahtar == "D3_M_ALARM")
		if _duyuruldu or not hud.chain_busy():
			return
		await get_tree().process_frame


func _briefing() -> void:
	_busy = true
	# Söz sırası E'ye basılınca istenir, yürüyüş konuşmanın içindedir: önce masaya yürüyüp sonra istendiği için bu arada
	# başlayan yol sözünün bitmesi de bekleniyor, Saniye 11 sn sonra cevap veriyordu
	await hud.kisiyle_konus(bureau.mufide, func() -> void:
		await _masaya_yanas()
		await _brifing_sozu(), {"ad": "SPK_MUFIDE", "hedef": func() -> void:
		_objective("UI_OBJ3_DEPOT", hud.spot("riza"), 0.9)})      # eski hedef bir an geri görünmesin
	_busy = false
	_on_focus(player.focus_id)


func _masaya_yanas() -> void:
	# Yandan yanaşan oyuncu kâğıt dağlarının arkasında kalıyor, Saniye'yi brifing boyunca görmüyordu: masanın önüne bir iki adım
	var yer := bureau.to_global(Bureau.VISITOR_POS)
	yer.y = player.global_position.y
	var yol := player.global_position.distance_to(yer)
	if yol > 0.35 and not GameState.autotest:
		player.frozen = true
		player.velocity = Vector3.ZERO
		var sure := clampf(yol / 1.8, 0.4, 1.4)
		var tw := create_tween()
		tw.tween_property(player, "global_position", yer, sure).set_trans(Tween.TRANS_SINE)
		for k in ceili(sure / 0.45):
			get_tree().create_timer(k * 0.45, false).timeout.connect(Audio.sfx.bind("footstep_wood_%d" % (k % 4 + 1), -12.0))
		await tw.finished
		await _yavas_bak(bureau.mufide.global_position + Vector3(0, 1.4, 0), 0.35)
		player.frozen = false


func _brifing_sozu() -> void:
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.face(bureau.mufide.global_position + Vector3(0, 1.4, 0))
	if not _duyuruldu:
		# Duyurudan önce gelen: Saniye alarmı onun karşısında, masasındaki mikrofondan duyurur (süreyi söyleyen tek söz bu)
		if _alarm_lights.is_empty():
			_alarm_yak()
		_anons(true)
		_duyuruldu = true
		await _m("D3_M_ALARM")
		_anons(false)
	await _m("D3_M_05")
	# Brifing donuk dinlenmez (30 sn'ydi): söz akarken odada gezilir, yalnız seçimde durulur; Saniye'den uzaklaşana söz bekler
	await YururSoz.oyna(hud, player, [["SPK_NIHAT", "D3_N_06"], ["SPK_MUFIDE", "D3_M_07"], ["SPK_MUFIDE", "D3_M_08"]], bureau.mufide)
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.face(bureau.mufide.global_position + Vector3(0, 1.4, 0))
	var c := await hud.choose(["UI_CH3_TONE_RULE", "UI_CH3_TONE_SOFT"], 10.0, 0)
	_add_loyalty(-5 if c == 1 else 5)
	player.frozen = false
	_brifing_sonu("D3_M_09B" if c == 1 else "D3_M_09A")
	while GameState.autotest and _saniye_soyler:
		await get_tree().process_frame
	bureau.fedora_node.visible = true      # oyuncu daha depoya varmadan tezgâhta (şapka E'ye basılınca gözünün önünde beliriyordu)
	_paket.visible = true
	_done["mufide"] = true


## Saniye'nin son sözleri ve mührü Nihat depoya yürürken arkasından duyulur; Asır'la konuşma başlarsa kalanı söylenmez
var _saniye_soyler := false
var _depoda := false      # Asır'la konuşma başladı

func _brifing_sonu(cevap: String) -> void:
	_saniye_soyler = true
	await hud.soz_akisi([["SPK_MUFIDE", cevap]], {"is": true})
	await bureau.mufide.stamp()
	if not _depoda:
		await hud.soz_akisi([["SPK_MUFIDE", "D3_M_10"]], {"is": true})
	_saniye_soyler = false
	_on_focus(player.focus_id)


func _asir_sozu() -> void:
	await _yavas_bak(bureau.riza.global_position + Vector3(0, 1.4, 0), 0.3)
	# Paket tezgâhta, Asır saymaya başlamadan önce (eskiden şapka replikten sonra beliriyordu)
	bureau.fedora_node.visible = true
	await YururSoz.oyna(hud, player, [["SPK_RIZA", "D3_R_11"], ["SPK_NIHAT", "D3_N_12"], ["SPK_RIZA", "D3_R_13"]], bureau.riza)


## Şapkayı tezgâhtan oyuncu kendi alır (E)
var _sapka_bekle := false

func _depot() -> void:
	_busy = true
	_depoda = true
	# Koridordan gelen sözün yalnız açık cümlesi beklenir (Saniye mührünü basıp bitirene dek Asır susuyordu)
	if not await hud.kisiyle_konus(bureau.riza, _asir_sozu, {"ad": "SPK_RIZA", "hedef": func() -> void: hud.set_objective("")}):
		_depoda = false
		_busy = false
		_on_focus(player.focus_id)
		return
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.face(bureau.riza.global_position + Vector3(0, 1.4, 0))
	var c := await hud.choose(["UI_CH3_TAKE_HAT", "UI_CH3_ASK_FEZ"], 10.0, 0)
	await YururSoz.oyna(hud, player, ([["SPK_RIZA", "D3_R_14B"]] if c == 1 else []) + [["SPK_NIHAT", "D3_N_14"]], bureau.riza)
	if not GameState.autotest:
		var tut := Props.interactable(bureau.fedora_node, "sapka", Vector3(0.5, 0.4, 0.5), Vector3(0, 0.12, 0))
		var kapali := YururSoz.yalniz_bu(tut)
		_sapka_bekle = true
		hud.set_objective(tr("UI_OBJ3_HAT"), bureau.fedora_node, 0.3)
		_on_focus(player.focus_id)
		while _sapka_bekle:
			await get_tree().process_frame
		tut.queue_free()
		YururSoz.ac(kapali)
		hud.set_prompt("")
		_objective("")      # saat işlerken eski hedef ("dönem kıyafeti al") şapkadan sonra bir an geri geliyordu
	player.frozen = true
	player.velocity = Vector3.ZERO
	# Şapkayı alır ve başına koyar: tezgâhtan kameraya doğru kalkar
	var hat_home := bureau.fedora_node.global_position
	# Tezgâha bir adım: şapka kol boyunda alınır (2,6 m öteden başa uçuyordu)
	var reach := Vector3(hat_home.x, player.global_position.y, hat_home.z)
	if player.global_position.distance_to(reach) > 1.2:
		var step_to := reach + (player.global_position - reach).normalized() * 1.0
		var st := create_tween()
		st.tween_property(player, "global_position", step_to, 0.05 if GameState.autotest else 0.6)
		for k in 2:
			get_tree().create_timer(k * 0.3, false).timeout.connect(Audio.sfx.bind("footstep_wood_%d" % (k + 1), -10.0))
		await st.finished
	# Hedef gövdeden (göz yüksekliği): kamera ara değerlemesi az önceki adımın gerisinde kalabiliyor; yavaş makinede
	# (CI) kamera ~1 m geride ölçülüp şapka 2,3 m "uçmuş" sayılıyordu (WARN_FLY_ITEM, v0.99.104)
	var head := player.global_position + Vector3(0, player.eye_height + 0.25, 0)
	Handover.audit_distance(bureau.fedora_node, hat_home, head)
	var ht := create_tween()
	ht.tween_property(bureau.fedora_node, "global_position", head, 0.05 if GameState.autotest else 0.45).set_trans(Tween.TRANS_SINE)
	await ht.finished
	bureau.fedora_node.visible = false
	bureau.fedora_node.global_position = hat_home
	Audio.sfx("cloth", -10.0)
	hud.set_fez(true)
	await YururSoz.oyna(hud, player, [["SPK_RIZA", "D3_R_15"]])
	# Yeni yönetmelik paketi: Kaldırma Formu Z-9 (uçuş) ve Zaman Perdesi (görünmezlik). Güçler hemen elde; Asır
	# anlatırken oyuncu yürüyüp deneyebilir (eskiden üç replik boyunca donuk dinleniyordu)
	var pw := player.enable_nihat_powers(3)
	pw.witnessed.connect(_on_witnessed)
	pw.eavesdrop.connect(_on_eavesdrop)
	pw.veil_changed.connect(_on_veil)
	hud.say_chain([["SPK_RIZA", "D3_R_KIT_1"], ["SPK_NIHAT", "D3_N_KIT_2"], ["SPK_RIZA", "D3_R_KIT_3"]])
	# "Deneyelim. Koridorda." daveti kaldırıldı (v0.99.109): sayaç işlerken üçüncü bir istek oluyordu; tuşlar panelde yazıyor
	_done["riza"] = true
	_busy = false


var _binis_bekle := false


## Kabine giren oyuncuya hâlâ "Asansöre bin" denmesin: içerideyken hedef kapıyı beklemek olur, çıkarsa eskisine döner
func _binis_hedefi() -> void:
	var icte := false
	while _binis_bekle and is_inside_tree():
		if bureau.in_cabin(player) != icte:
			icte = not icte
			if icte:
				hud.set_objective(tr("UI_OBJ_LIFT_IN"))
			else:
				hud.set_objective(tr("UI_OBJ_LIFT"), bureau.to_global(Bureau.LIFT_IN) + Vector3(0, 1.0, 0))
		await get_tree().process_frame


func _lift() -> void:
	_busy = true
	player.frozen = true
	hud.set_objective("")
	if player.powers:
		player.powers.set_flying(false)
		player.powers.set_cloak(false)
	var late := _clock == 0.0
	_clock = -1.0
	if late:
		_add_loyalty(-5)
	elif not GameState.autotest:
		_add_loyalty(3)
	for l in _alarm_lights:
		if is_instance_valid(l):
			l.queue_free()
	_alarm_lights.clear()
	await bureau.open_lift()
	# Asır yeni paketi hâlâ anlatıyorsa kapı açık, oyuncu serbest bekler (kabine binebilir): depodan doğruca gelen 18-21 sn
	# donuk kalıyor, "Zamanında..." sözü de sırada bayatlayıp hiç söylenmiyordu
	# Binmeden önceki iki söz de kapının önünde serbestken (12 sn donuktu)
	hud.set_objective(tr("UI_OBJ_LIFT"), bureau.to_global(Bureau.LIFT_IN) + Vector3(0, 1.0, 0))
	player.frozen = false
	_binis_bekle = true
	_binis_hedefi()
	while hud.chain_busy():
		await get_tree().process_frame
	var son: Array = [["SPK_NIHAT", "D3_N_16"]]
	if late:
		son.push_front(["SPK_MUFIDE", "D3_M_LATE"])
	elif not GameState.autotest:
		son.push_front(["SPK_NIHAT", "D3_N_ONTIME"])
	await hud.say_chain(son)
	_binis_bekle = false
	player.frozen = true
	player.velocity = Vector3.ZERO
	hud.set_objective("")
	if player.powers:
		player.powers.set_flying(false)
		player.powers.set_cloak(false)
	# Asansör (v0.99.6): kabine girilir, kadran 2026'yı bulur, kapı kapanır, girdap; eskiden yalnız ağarıyordu
	await bureau.ride_lift(player, hud, null, "2026", "", tr("UI_JUMP_CAP_3"), false)
	await hud.fade_to(1.0, 0.1, Color.WHITE)
	GameState.kurulum_perdesi_ac(scene_file_path, "garaj", false)      # beyaz kararma altında: yalnız nabız
	_load_garage()
	GameState.kurulum_perdesi_kapat()
	await hud.card([[tr("UI_CH3_GARAGE"), 30, Color("1d2330")]], 1.8)
	hud.clear_card()
	await _arrival()
	_done["lift"] = true
	_busy = false


# ---------------------------------------------------------------- garaj

## Nihat'ın garaja ışınlanması: Hikmet'in omzunun üstünden, ışık sütunu, genişleyen zaman halkaları, havada uçuşan
## formlar; ışık sönünce fötr şapkalı denetçi orada. Sonra birinci şahsa dönülür.
func _arrival() -> void:
	var at := player.global_position
	var cam := Camera3D.new()
	garage.add_child(cam)
	cam.fov = 58.0
	cam.global_position = Garage.HIKMET_POS + Vector3(-0.75, 2.05, -1.45)
	cam.look_at(at + Vector3(0, 1.1, 0))
	cam.current = true
	hikmet.look_target = null
	var nih := Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
		"hair": Color("3a2a1e"), "skin": Color("ecb892")})
	garage.add_child(nih)
	nih.global_position = at
	nih.look_at_from_position(at, Vector3(hikmet.global_position.x, at.y, hikmet.global_position.z), Vector3.UP)
	nih.rotate_y(PI)
	nih.visible = false
	var fx := Node3D.new()
	garage.add_child(fx)
	fx.global_position = at
	var cyan := Color(0.55, 0.95, 1.0, 0.55)
	var pillar := Props.cyl(fx, 0.6, 3.2, Vector3(0, 1.6, 0), cyan, Vector3.ZERO, 20)
	pillar.material_override = Props.mat(cyan, 2.5, true, "", false)
	pillar.scale = Vector3(0.05, 1, 0.05)
	var rings: Array = []
	for i in 3:
		var r := Props.ring(fx, 0.5, 0.58, Vector3(0, 0.15 + i * 1.0, 0), Color("7ff2ff"), Vector3.ZERO, 3.0)
		r.material_override = Props.mat(Color("7ff2ff"), 3.0, false, "", false)
		r.scale = Vector3.ONE * 0.2
		rings.append(r)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.4, 0)
	light.light_color = Color("7ff2ff")
	light.light_energy = 0.0
	light.omni_range = 6.0
	fx.add_child(light)
	await hud.fade_to(0.0, 0.4, Color.WHITE)
	Audio.sfx("machine_spin", -4.0, 1.3)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pillar, "scale", Vector3(1, 1, 1), 0.5).set_trans(Tween.TRANS_BACK)
	tw.tween_property(light, "light_energy", 5.0, 0.5)
	for i in rings.size():
		tw.tween_property(rings[i], "scale", Vector3.ONE * (2.2 + i * 0.4), 0.9).set_delay(0.15 * i)
	await tw.finished
	# Işık patlaması: denetçi belirir, havada formlar uçuşur
	Audio.sfx("machine_jump", 0.0)
	Audio.sfx("esinti", -1.0)
	nih.visible = true
	for i in 6:
		var paper := Props.box(fx, Vector3(0.21, 0.004, 0.29), Vector3(randf_range(-0.4, 0.4), 2.3 + randf() * 0.5, randf_range(-0.4, 0.4)),
			Color("f4f1e6"), Vector3(randf() * 40, randf() * 180, randf() * 40))
		var pt := create_tween().set_parallel(true)
		pt.tween_property(paper, "position", paper.position + Vector3(randf_range(-1.2, 1.2), -2.2, randf_range(-1.2, 1.2)), 1.6).set_trans(Tween.TRANS_SINE)
		pt.tween_property(paper, "rotation_degrees", paper.rotation_degrees + Vector3(randf_range(-200, 200), randf_range(-200, 200), 0), 1.6)
	var out := create_tween().set_parallel(true)
	out.tween_property(pillar, "scale", Vector3(0.02, 1.2, 0.02), 0.35)
	out.tween_callback(pillar.hide).set_delay(0.35)      # sahne bitene dek havada ince beyaz bir çubuk kalıyordu
	out.tween_property(light, "light_energy", 0.0, 0.8)
	for r in rings:
		out.tween_property(r, "scale", Vector3.ONE * 0.01, 0.4)
	hikmet.emote("surprise")
	await _wait(1.6)
	Audio.sfx("stamp", -10.0)
	await _wait(0.4)
	fx.queue_free()
	nih.queue_free()
	cam.queue_free()
	player.camera.current = true
	hikmet.look_target = player


## Tarayıcı ilk kez iş görür: cepten çıkar, adı ve işi bir kartta yazar, hedef satırı ilk dalgayı denetir
var _deneme := false

func _tarayici_cikar() -> void:
	player.tarayici_ac(true)
	var t := player.tarayici
	if t == null or GameState.autotest:
		return
	t.izler = _kalan_izler
	t.tanit(hud)
	_deneme = true
	# Süreyle kapanmaz: ilk dalga, ilk tarama ya da sorgu
	while phase == "garage" and t.dalga_oldu == 0 and _clues.is_empty() and not _done.has("hikmet"):
		await get_tree().process_frame
		if not is_instance_valid(t):
			return
	_deneme = false
	if phase == "garage" and not _done.has("hikmet") and _clues.size() + _lost.size() < 3:
		_trace_objective()


func _kalan_izler() -> Array:
	var l: Array = []
	for id: String in _clue_nodes:
		if not (_clues.has(id) or _lost.has(id)):
			l.append(_clue_nodes[id])
	return l


## En yakın kalan ize yakınlık (0 uzak .. 1 dibinde): garaj küçük, ölçek 5,5 m
func _iz_yakin() -> float:
	var en := INF
	for n: Node3D in _kalan_izler():
		en = minf(en, Vector2(n.global_position.x - player.global_position.x, n.global_position.z - player.global_position.z).length())
	return 0.0 if en == INF else clampf(1.0 - (en - 0.9) / 4.6, 0.0, 1.0)


func _garage_intro() -> void:
	player.frozen = true
	await _h("D3_H_17")
	await _n("D3_N_18")
	# Konuşma sürerken Nihat serbest (iz taramaya başlayabilir)
	player.frozen = false
	# Garaj 8×6 m, ipuçları 3-4 m ötede: 4 m'lik gizleme mesafesinde yalnız Hikmet'in altın işareti görünüyordu
	hud.marker.hide_near = 1.0
	# Söz ile sahne birlikte: "Kimliğim" derken kimlik elde (bir önceki sözde gösterilip iniyordu, elde tarayıcı vardı), Hikmet
	# eğilip bakar, "...Gerçekmiş" der; tarayıcı o zaman çıkar. "Çay koyayım" deyince tezgâha gider (ocağı çoktan yakmıştı)
	await hud.say_chain([["SPK_HIKMET", "D3_H_19"], ["SPK_NIHAT", "D3_N_20", _kimlik_goster],
		["SPK_HIKMET", "D3_H_21", _iz_baslat], ["SPK_HIKMET", "D3_H_22", _cay_koy]])
	while _cay_yolda:
		await get_tree().process_frame
	if _clues.is_empty() and _lost.is_empty():      # ipucunu zaten tarayana "halkalar ipucu" denmez
		hud.bark("SPK_NIHAT", "D3_N_23", 4.0)
	# Görünmezliğin burada bir işi var: arkası dönük Hikmet kendi kendine konuşur, yalanını önceden duyarız
	if player.powers and player.powers.can_cloak:
		_eaves_hint_later()


func _kimlik_goster() -> void:
	player.show_badge(3.6)
	await _wait(1.0)
	if phase == "garage" and not GameState.autotest:
		hikmet.look_target = player
		hikmet.emote("lean")


## Kimlik cebe inince tarayıcı aynı ele gelir
func _iz_baslat() -> void:
	while is_instance_valid(player._prop_item) and not GameState.autotest:
		await get_tree().process_frame
	if phase == "garage":
		_tarayici_cikar()
		_trace_objective()


var _cay_yolda := false

func _cay_koy() -> void:
	_cay_yolda = true
	await _wait(0.2)      # Hud konuşanı oyuncuya çevirdikten sonra: yan yan yürümesin
	var tw := _walk_hikmet(TEPSI_AL_DUR if K38_TEPSI else Vector3(-2.7, 0, -0.9), 1.6)       # tezgâhın önünde (içine girmeden)
	await tw.finished
	hikmet.rotation.y = -PI / 2
	_brew_tea()
	_cay_yolda = false


## Hikmet bir yere yürür: gideceği yöne döner (eskiden sabit açıyla geri geri yürüyordu), bakışı serbest.
## yavasla: hız başta ve sonda doğal (SINE/EASE_IN_OUT; atılıp durma)
func _walk_hikmet(to: Vector3, secs: float, yavasla := false) -> Tween:
	hikmet.look_target = null
	if hikmet.has_meta("veil_prev_look"):
		hikmet.remove_meta("veil_prev_look")      # yolda perde inerse oyuncuya dönüp yan yan yürümesin
	hikmet.face_toward(Vector3(to.x, hikmet.global_position.y, to.z))
	var tw := create_tween()
	var pt := tw.tween_property(hikmet, "position", to, secs)
	if yavasla:
		pt.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


## W19K2 (plan adım 17; W18D: Hikmet telsize atılınca kol koşu pozundan bebek pozuna tek karede ~1,3 m, el 9,5-10,2 m/s):
## atılış 0,35 sn'lik doğrusal konum tween'iydi (koşu hızında ani duruş) ve eğilme + replik aynı karede başlıyordu. Şimdi
## 0,6 sn SINE/EASE_IN_OUT (hız sonda söner, koşu yürüyüşe döner), eğilme duruştan 0,15 sn sonra. W19K2 tur 1 EASE_OUT'tu:
## atılış en yüksek hızla (ortalamanın π/2'si) başlıyordu (çürütücü k2v2; Hikmet sağ ayak kayması 117 -> 149 mm/sn).
## GDERI_HIKATIL0=1: eski.
static var HIK_ATIL := not OS.has_environment("GDERI_HIKATIL0")


## Görünmezlik ipucu: Hikmet arkasını dönünce, konuşma bitince söylenir (eskiden 4,6 sn sonra konuşma hâlâ sürüyorsa
## hiç söylenmiyordu).
func _eaves_hint_later() -> void:
	await _wait(4.6)
	var t := 0.0
	# (Oyuncu ipucunu beklemeden görünmez olduysa "Q ile görünmez olur" denmez; perde inince hâlâ duymadıysa söylenir)
	while (hud.is_talking() or _yorumda or (_busy and phase == "garage") or _gorunmez() or _perde_soz > 0) and t < 25.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	if phase == "garage" and not _eaves and not _busy and not _gorunmez() and _perde_soz == 0:
		_tezgaha_don()
		hud.bark("SPK_NIHAT", "D3_N_EAVES_HINT", 6.0)


## "Arkasını döndü" derken gerçekten dönük olsun: Hud konuşan Hikmet'i oyuncuya çeviriyor, geri çeviren yoktu
func _tezgaha_don() -> void:
	if _sab_target != "" or (_sab_tw and _sab_tw.is_valid() and _sab_tw.is_running()):
		return      # süpürmeye gidiyor ya da dönüyor: sırtı zaten dönük
	hikmet.look_target = null
	var y0 := hikmet.rotation.y
	create_tween().tween_property(hikmet, "rotation:y", y0 + wrapf(-PI / 2 - y0, -PI, PI), 0.5).set_trans(Tween.TRANS_SINE)


## Tezgâhta çay: ocak, çift demlik, buhar. "Çay koyayım" deyip boş el dönmesin.
const TEA_STOVE := Vector3(-3.7, 0.9, -1.75)
const TEA_TABLE := Vector3(-0.45, 0.0, 0.7)
var _tea: Array[Node3D] = []


var _ocak: Node3D


## Hikmet tezgâha varınca ocağı yakar: göz kızarır, buhar çıkar
func _brew_tea() -> void:
	_cay_kur()
	if _ocak.visible:
		return
	_ocak.visible = true
	Vfx.steam(get_node("TeaStation") as Node3D, Vector3(0.1, 0.5, 0.14))
	Audio.sfx("kap", -8.0, 0.93)


## Atölyenin ocağı: mavi piknik tüpü, üstünde ızgaralı bek; yanınca bekin çevresinde mavi alev (düz kutu ve koniydi)
func _piknik_tupu(st: Node3D) -> void:
	var o := Ofis.new()
	var x := Transform3D()
	var mavi := Color("2c64a6")
	o.torna(x, [[0.0, 0.0], [0.082, 0.0], [0.086, 0.012], [0.080, 0.016], [0.094, 0.030], [0.102, 0.058], [0.102, 0.120], [0.094, 0.148], [0.070, 0.166], [0.030, 0.174], [0.0, 0.175]], mavi, 32, "parlak")
	o.torna(x, [[0.0, 0.172], [0.020, 0.172], [0.020, 0.196], [0.012, 0.200], [0.012, 0.216], [0.040, 0.222], [0.046, 0.232], [0.044, 0.240], [0.0, 0.242]], Color("8b8f96"), 24, "metal")
	o.boru(Vector3(0.012, 0.188, 0.0), Vector3(0.062, 0.188, 0.0), 0.005, Color("8b8f96"), "metal", 8)
	o.torna(Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0.060, 0.188, 0.0)), [[0.0, 0.0], [0.013, 0.0], [0.014, 0.012], [0.0, 0.014]], Color("b5352c"), 14)      # vana
	for i in 4:      # ızgara ayakları
		var d := Vector3(cos(TAU * i / 4.0 + 0.4), 0, sin(TAU * i / 4.0 + 0.4))
		o.boru(d * 0.040 + Vector3(0, 0.226, 0), d * 0.098 + Vector3(0, 0.246, 0), 0.0045, Color("3a3c42"), "metal", 6)
		o.boru(d * 0.098 + Vector3(0, 0.246, 0), d * 0.060 + Vector3(0, 0.259, 0), 0.0045, Color("3a3c42"), "metal", 6)
	o.kur(st)
	_ocak = Node3D.new()
	_ocak.visible = false
	st.add_child(_ocak)
	for i in 14:
		var a := TAU * i / 14.0
		var al := Props.cyl(_ocak, 0.0055, 0.022, Vector3(cos(a) * 0.048, 0.245, sin(a) * 0.048), Color("58a8ff"), Vector3.ZERO, 6, 0.0005, 3.0)
		al.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _cay_kur() -> void:
	if get_node_or_null("TeaStation"):
		return
	var st := Node3D.new()
	st.name = "TeaStation"
	st.position = TEA_STOVE
	add_child(st)
	_piknik_tupu(st)
	BuroKoridor.caydanlik(st, Vector3(0, 0.262, 0), Color("b9bec6"), 0.82, deg_to_rad(35.0))
	for i in 2:
		var g := _tea_glass()
		g.position = TEA_STOVE + Vector3(0.18, 0.0, 0.25 + i * 0.12)
		add_child(g)
		_tea.append(g)
	if K38_TEPSI:
		_tepsi = tepsi_kur(self, _tea)


## G38 (A3) TEPSİNİN ALINIŞI: tepsi _serve_tea'da Hikmet'in iki elinin arasında yoktan beliriyordu; eller (boşta, kalça yanında)
## K1 karışımıyla 0,2 sn sonra yetişiyordu (tests/_fxe/tepsi_yuru al t 0,07-0,13: el tepsinin 9 cm dışında) ve o sırada
## yürüyüş de başlıyordu (#1-#2 parmaklar tabanın 3-5 cm altında). Şimdi tepsi çay demlenirken tezgâhın ön kenarında, bardaklar
## üstünde durur; Hikmet tezgâha dönük, ellerini tepsinin yakın iki köşesinin altına sokar, yakın kenarı kaldırır, tepsiyi
## alıp taşıma yerine çeker (tepsi_al3: bırakışın tersi), sonra yürür. GDERI_K38TEPSI0=1: eskisi
const TEPSI_AL_DUR := Vector3(-2.68, 0, -0.9)
const TEZGAH_ON := -3.05          # garaj tezgâhının ön kenarı (x) ve üstü (garage.gd _build_furniture)
const TEZGAH_Y := 0.9
var _tepsi: Node3D

static func tepsi_kur(ev: Node3D, bardaklar: Array) -> Node3D:
	var t := Node3D.new()
	t.name = "CayTepsisi"
	ev.add_child(t)
	t.add_child(tepsi_model())
	t.position = Vector3(TEZGAH_ON - (TEPSI_R * 1.05 - KOY3_TASMA), TEZGAH_Y, TEPSI_AL_DUR.z)
	t.rotation.y = -PI / 2
	for i in bardaklar.size():
		(bardaklar[i] as Node3D).reparent(t, false)
		(bardaklar[i] as Node3D).transform = Transform3D(Basis(), Vector3(-0.07 + i * 0.14, 0.003, 0))
	t.set_meta("iki_el_tepsi", TEPSI_R * 1.05)
	return t


func _tea_glass() -> Node3D:
	return cay_bardagi()


## İnce belli bardak, tabağıyla. G38 (KUTU YASAĞI): üç silindir yerine katalog modeli (esya_cay_bardagi), aynı boyda
static func cay_bardagi() -> Node3D:
	var g := Node3D.new()
	Props.cyl(g, 0.045, 0.006, Vector3(0, 0.003, 0), Color("e8e0d0"), Vector3.ZERO, 14)
	Props.cyl(g, 0.02, 0.07, Vector3(0, 0.04, 0), Color("9a2a14"), Vector3.ZERO, 10, 0.016)
	var glass := Props.cyl(g, 0.023, 0.085, Vector3(0, 0.048, 0), Color(1, 1, 1, 0.25), Vector3.ZERO, 12, 0.018)
	glass.material_override = Props.mat(Color(0.9, 0.95, 1.0, 0.25), 0.0, true, "", false)
	EsyaModel.degistir(g, "esya_cay_bardagi", {"e": EsyaModel._DUZ_E, "k": Vector3(0, 1, 0)})
	return g


## Sorgu masası: bir sandık, üstünde iki bardak; bardaklar tezgâhtan süzülerek gelir.
func _serve_tea() -> void:
	if _tea.is_empty():
		_brew_tea()
	if not is_instance_valid(_masa):
		_masa = masa_kur(self, tepsi_dur())
	Audio.sfx("tea_stir", -10.0)
	if K38_TEPSI and hikmet.get("rig") and is_instance_valid(_tepsi):
		await _tepsi_servis()
		return
	# Tepsi: iki bardak Hikmet'in elinde gelir (eskiden bardaklar ocaktan masaya havada süzülüyordu)
	var tray := Node3D.new()
	add_child(tray)
	if FXE_TEPSI:
		tray.add_child(tepsi_model())      # W20 FX-E: onaylı bakır sininin tepsisi (Props.box levha KUTU idi)
	else:
		Props.box(tray, Vector3(0.3, 0.012, 0.18), Vector3.ZERO, Color("b8bcc4"))
	for i in _tea.size():
		_tea[i].reparent(tray, false)
		_tea[i].position = Vector3(-0.07 + i * 0.14, 0.003 if FXE_TEPSI else 0.006, 0)
	if FX3E_TEPSI:
		tray.set_meta("iki_el_tepsi", TEPSI_R * 1.05)      # GDeri: iki elle, iki yanından
	if hikmet.get("rig"):
		hikmet.rig.hold_item(tray, false, false)
	var dur := tepsi_dur() if FXE_TEPSI else Vector3(-1.2, 0, 0.2)
	# W20 FX-E (3. tur): 1 sn'de 2-2,8 m/sn ile KOŞUYORDU (elinde iki bardak çay); şimdi yürüyüş hızında (TEPSI_HIZ)
	var sure := 1.0
	if FX3E_TEPSI:
		sure = maxf(1.0, (dur - hikmet.position).length() / TEPSI_HIZ)
	var tw := _walk_hikmet(dur, sure)
	await tw.finished
	hikmet.face_toward(TEA_TABLE)
	if FXE_TEPSI and hikmet.get("rig") and is_instance_valid(hikmet.rig._held) and tray.get_parent() == hikmet.rig._held:
		await _tepsi_koy(tray, tepsi_yeri(hikmet.global_position))
		return
	tray.reparent(self)
	if hikmet.get("rig"):
		hikmet.rig.release_item()
	hikmet.emote("lean")
	var put := create_tween()
	put.tween_property(tray, "global_position", TEA_TABLE + Vector3(0, 0.46, 0), 0.35).set_trans(Tween.TRANS_SINE)
	put.parallel().tween_property(tray, "global_rotation", Vector3.ZERO, 0.35)
	Audio.sfx("bardak", -11.5, 1.07)
	await put.finished


## G38 (A3): tezgâhtan al, taşı, masaya koy
func _tepsi_servis() -> void:
	var al := TEPSI_AL_DUR
	if hikmet.position.distance_to(al) > 0.04:
		var twa := _walk_hikmet(al, maxf(0.3, hikmet.position.distance_to(al) / TEPSI_HIZ))
		await twa.finished
	hikmet.look_target = null
	hikmet.face_toward(Vector3(_tepsi.global_position.x, hikmet.global_position.y, _tepsi.global_position.z))
	await tepsi_al3(self, hikmet, _tepsi)
	var dur := tepsi_dur()
	var tw := _walk_hikmet(dur, maxf(1.0, (dur - hikmet.position).length() / TEPSI_HIZ))
	await tw.finished
	hikmet.face_toward(TEA_TABLE)
	await _tepsi_koy(_tepsi, tepsi_yeri(hikmet.global_position))


## W20 FX-E (#5): Hikmet tepsiyi masaya ELİYLE koyar. Eskiden release_item'dan sonra tepsi ayakta duran Hikmet'in elinden
## masaya 0,35 sn'de havada süzülüyordu (masa diz hizasında, el bel hizasında). Şimdi Person.put_carry gibi: diz kırıp öne
## eğilir (adım adım, bebeğin eli tepsiyi masaya indirecek kadar), aynı sürede tepsi taşıma yerinden masaya iner (kadro
## modelinde GDeri FX-C yassı taşıma yeri "fxe_koy" ile masaya karışır, el tepsinin altında kalır); masaya değince bırakır,
## doğrulur. GDERI_FXE0=1 / GDERI_FXETEPSI0=1: eski yol (Props.box tepsi, sandık kutusu, süzülme)
static var FXE_TEPSI := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXETEPSI0")
const TEPSI_R := 0.165
## W20 FX-E onarım (çürütücü: "prosedürel beyaz disk, onaylı model değil"): tepsi onaylı edirne_bakir_sini modelinin kendi
## tepsisi (EsyaModel.sini_tepsi: ayaklık, ibrik, fincanlar ayıklanmış dövme bakır sini). Model yoksa ya da
## GDERI_FXESINI0=1: önceki döner kesit (EsyaModel.cay_tepsisi)
static var FXE_SINI := FXE_TEPSI and not OS.has_environment("GDERI_FXESINI0")

static func tepsi_model() -> Node3D:
	var m: Node3D = EsyaModel.sini_tepsi(TEPSI_R) if FXE_SINI else null
	return m if m != null else EsyaModel.cay_tepsisi(TEPSI_R)
## Masanın önünde durulan yer (eskisi 0,25 m geride: eğilen kolun eriminin dışında)
## (sandığın ön yüzü 0,47 m önde: çömelen dizler sandığa girmez; kol kalçadan eğilerek yetişir)
const TEPSI_DUR := Vector3(-1.05, 0.0, 0.3)
## Tepsinin konduğu yer: masanın ortasından Hikmet'e doğru (m)
const TEPSI_ICERI := 0.07
const TEPSI_IN := 0.85
const TEPSI_KALK := 0.7
## Çömelme ve eğilme adımları (kalça inişi m, öne eğilme rad): tepsi masaya 2 cm'den yakın olana dek derinleşir
## Garson gibi kalçadan eğilir, dizini az kırar (ilk denemede 0,24 m çömelip 0,6 rad eğiliyordu: stüdyoda çömelik, dizler sandığın
## içinde)
const TEPSI_COMEL := [Vector2(0.0, 0.15), Vector2(0.02, 0.3), Vector2(0.03, 0.45), Vector2(0.04, 0.6), Vector2(0.05, 0.72),
	Vector2(0.06, 0.82), Vector2(0.07, 0.9), Vector2(0.08, 0.97), Vector2(0.1, 1.05)]
## Bebeğin kolu modelinkinden kısa: modelin kolu (GDeri yassı IK tepsiye gider) bebeğin eli tepsi yerine bu kadar yakınken yetişir
## (stüdyo tepsi_kare: 1,10'da avuç tepsinin altında 2 mm)
const TEPSI_ERIM := 0.05

func _tepsi_koy(tray: Node3D, yer: Vector3) -> void:
	await tepsi_koy(self, hikmet, tray, yer)


## W20 FX-E onarım (çürütücü, 3 Hikmet koyuşu: "gövde kalçadan 80-90° katlanıyor, dizler ve pantolon sandığın ön üst köşesine
## giriyor, öbür el bel arkasında, tutan el tepsinin altında değil üstünde/kenarında"; ölçü stüdyo tepsi_kare t0: gövde
## (kalça → boyun) 58°, diz eklemi sandıktan 4,6 cm (diz kapağı ve paça içinde), boş el kalça hizasında (0,61 m) gövdenin
## arkasında, bırakınca avuç tepsi tabanının 6,4 cm ALTINDA = sandığın içinde). Kök: sorgu masası diz hizasında (0,45 m)
## bir sandık; ayakta karşılıklı sorguda (bölümün kendi kurgusu) bir tepsiyi diz hizasına koymak bel kırmayı zorunlu kılıyor,
## Hikmet de sandığa çapraz yaklaşıyordu (sandık eksene dik değil: önündeki köşe). Masa bel hizasında (MASA_Y_YENI: dik
## duran sandık; aynı onaylı model) ve yüzü Hikmet'in geldiği yere dönük: koymak hafif öne eğilme + az diz bükme ister.
## GDERI_FXEMASA0=1: eski masa (0,45 m, eksene hizalı) ve eski koyuş
static var FXE_MASA := FXE_TEPSI and not OS.has_environment("GDERI_FXEMASA0")
const MASA_Y_YENI := 0.72
const MASA_YARI := 0.25

static func masa_y() -> float:
	return MASA_Y_YENI if FXE_MASA else 0.45


## Sorgu masasını kurar (yuz: masanın ön yüzünün döneceği yer, Hikmet'in durduğu yer). Döner: masa düğümü
static func masa_kur(ev: Node3D, yuz: Vector3) -> Node3D:
	var h := masa_y()
	var masa := Props.solid(ev, Vector3(0.5, h, 0.5), TEA_TABLE + Vector3(0, h * 0.5, 0), Color("8a6440"))
	if FXE_TEPSI:
		# W20 FX-E (KUTU): sorgu masası sandığı onaylı sandık modeli (Person.carry "crate" ile aynı: seri/sandik); çarpışma kalır
		EsyaModel.degistir(masa, "seri/sandik", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1),
			"doygunluk": 0.3, "ton": Color(0.85, 0.75, 0.62)})
	if FXE_MASA:
		var d := yuz - TEA_TABLE
		d.y = 0.0
		if d.length() > 0.01:
			masa.rotation.y = atan2(d.x, d.z)
	return masa


## Tepsinin konacağı yer (tabanın altının ortası). Yeni yolda tepsinin yakın kenarı masanın ön kenarından TEPSI_TASMA taşar
## (avuç onun altında; bırakınca itilir)
static func tepsi_yeri(kisi_pos: Vector3) -> Vector3:
	var yon := kisi_pos - TEA_TABLE
	yon.y = 0.0
	yon = yon.normalized()
	if FXE_MASA:
		# W20 FX-E (3. tur): sandık modelinin çerçevesi 0,715'te (kutusunun üstü 0,72): tepsi 5 mm havada duruyordu
		return TEA_TABLE + Vector3(0, masa_y() - (0.005 if FX3E_TEPSI else 0.0), 0) + yon * (MASA_YARI - (TEPSI_R * 1.05 - (KOY3_TASMA if FX3E_TEPSI else TEPSI_TASMA)))
	return TEA_TABLE + Vector3(0, 0.45, 0) + yon * TEPSI_ICERI


## W20 FX-E onarım: bel hizasındaki masaya koyuş (garsonun tepsiyi avucundan kaydırarak bırakışı). Adımlar:
## A (TEPSI_IN) hafif öne eğilip dizini az büker (TEPSI_EGIL: bebeğin avucu masanın TEPSI_HAVA üstüne yetişene dek), boş kol
##   dikeyde sarkar (gövdenin eğimini omuzda geri alır: eskiden bel arkasında kalıyordu), tepsi taşıma yerinden masanın
##   hemen üstüne iner (yatay);
## B (TEPSI_DEGME) tepsinin uzak kenarı masaya değer: tepsi o kenar üstünde TEPSI_EGIK kadar eğilir (yakın yanı kalkık; avuç
##   altında, bardaklar hafif eğik);
## C (TEPSI_CEK) avuç tepsinin altından yakın kenara ve dışına kayar (parmak uçları kenardan çıkana dek, TEPSI_R + TEPSI_PARMAK;
##   el tepsinin eğik tabanının hemen altında: GDeri kavrama "duz" fxe_el); son çeyrekte tepsi masaya yatar;
## D tepsi bırakılır (masada, yatay); model eli bıraktığı yerden (Person reach: _uzan_hedef) geri-yukarı çekilir, Hikmet
##   doğrulur. Masaya hiçbir an girilmez (diz, el), tepsi hiçbir an elden ya da masadan ayrı değildir.
const TEPSI_EGIL := [Vector2(0.0, 0.05), Vector2(0.01, 0.1), Vector2(0.015, 0.15), Vector2(0.02, 0.2), Vector2(0.03, 0.25),
	Vector2(0.04, 0.3), Vector2(0.05, 0.35), Vector2(0.06, 0.4), Vector2(0.07, 0.45), Vector2(0.08, 0.5)]
const TEPSI_HAVA := 0.03
const TEPSI_DEGME := 0.2
const TEPSI_CEK := 0.45
const TEPSI_EGIK := 0.14
const TEPSI_PARMAK := 0.14
## Tepsinin yakın kenarının masanın ön kenarından taşması (m)
const TEPSI_TASMA := 0.01

## W20 FX-E (3. tur, #3a) İKİ ELLE BIRAKIŞ (GDeri FX3E_TEPSI). Çürütücü: "bırakırken yen ve bilek tepsiyi deliyor, yarı çömelik
## + 35-40° öne yatma". Hikmet masaya bir adım daha yakın durur (tepsi_dur), dizini kırıp (KOY3 adımları: kalça inişi m, gövde
## eğimi rad; sırt en çok KOY3_EGIM_EN) iki kolunun erimi yetene dek alçalır (GDeri.tepsi_erim). Adımlar:
## A tepsi yatay, masanın KOY3_HAVA üstüne; B uzak kenar masaya değer, yakın kenar KOY3_EGIK kadar kalkık (eller altında);
## C tepsi masaya yatarken eller parmak yönünün tersine, geriye ve dışa kayıp çıkar (GDeri "fxe_el"); D bırakır, doğrulur.
## GDERI_FX3E0=1 / GDERI_FX3ETEPSI0=1: tek avuçlu tepsi_koy2
static var FX3E_TEPSI := FXE_MASA and not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3ETEPSI0")
const TEPSI_HIZ := 1.15
const KOY3_UZAK := 0.62           # masanın ortasından Hikmet'in durduğu yere (m)
static var K38_TEPSI := FX3E_TEPSI and not OS.has_environment("GDERI_K38TEPSI0")
static var KOY3_TASMA := 0.11 if K38_TEPSI else 0.075         # tepsinin yakın kenarının masanın ön kenarından taşması (eller masanın önünde kalır; m)
## G38: ellerin parmak uçları sandığın önüne çıkana dek kayışı (m), tepsinin yatış aralığı (çekilişin oranı), parmak uçlarının
## tabana değmesi için avucun kalkışı (m). Ölçü birak_iz 60 fps: eğik tepsi ile parmak arası 1,6 -> 0,0 cm, sandığa giren köşe
## 27 -> 0 (sağ elin ilk duruşundaki 18 köşe aynı)
const KOY3_EL1 := 0.1
const KOY3_YAT1 := Vector2(0.25, 0.55)
const KOY3_KALKIS := 0.02
const KOY3_HAVA := 0.06
const KOY3_EGIK := 0.2
const KOY3_EGIM_EN := 0.3
const KOY3_ERIM := 0.965
const KOY3_IN := 0.8
const KOY3_DEGME := 0.25
const KOY3_CEK := 0.5
const KOY3_PARMAK := 0.2
const KOY3_KALK := 0.7
## Tepsinin arka kenarı parmaklar altından çıkarken iner: ellerin çekilişinin bu aralığında, hızlanarak (düşen 5 cm). Eskiden 0,45-1,0
## arasında yumuşak iniyordu: el 0,55'te çıkmış, tepsi 0,1-0,2 sn elsiz ve 8-1° eğik asılıydı. Daha erken (0-0,5) yatınca parmaklar
## sandığın tahtasına giriyor (270 köşe)
const KOY3_YAT := Vector2(0.36, 0.62)
const KOY3_DIZ := 0.62            # kalkışta dizlerin açılışı bu anda biter (gövde eğimi 1,0'da)
static var FX3E_YAT := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EBIRAK0")

static func tepsi_dur() -> Vector3:
	if not FX3E_TEPSI:
		return TEPSI_DUR
	var d := TEPSI_DUR - TEA_TABLE
	d.y = 0.0
	return TEA_TABLE * Vector3(1, 0, 1) + d.normalized() * KOY3_UZAK


## Ellerin tepsinin altından çekilişi (m) ve o çekilişte parmak uçlarını tabana değdiren kalkış
static func _tepsi_eli(hn: Node3D, el: float) -> void:
	hn.set_meta("fxe_el", el)
	hn.set_meta("fxe_kalk", KOY3_KALKIS * smoothstep(0.03, 0.09, el) * (1.0 - smoothstep(0.11, 0.15, el)))


static func tepsi_koy3(ev: Node3D, kisi: Node3D, tray: Node3D, yer: Vector3) -> void:
	var rg: Rig = kisi.rig
	var hn: Node3D = rg._held
	var gd = kisi.get_node_or_null("GDeri")
	rg.lock += 1
	var dugum: Array[Node3D] = [rg.body, rg.leg_l, rg.leg_r, rg.knee_l, rg.knee_r]
	var once: Array = []
	var simdi: Array = []
	for n in dugum:
		simdi.append([n.position, n.rotation])
		once.append(rg.dik_poz(n))
	var L := -rg.knee_l.position.y * 2.0
	var h := rg.leg_l.position.y
	var fz := yer - kisi.global_position
	fz.y = 0.0
	fz = fz.normalized()
	var Rt := TEPSI_R * 1.05
	var hava := yer + Vector3(0, KOY3_HAVA, 0)
	var son: Array = []
	var poz := func(in_y: float, egim: float) -> void:
		var a := acos(clampf(1.0 - in_y / maxf(L, 0.1), -1.0, 1.0))
		rg.body.position.y = (once[0][0] as Vector3).y - in_y + h * (1.0 - cos(egim))
		rg.body.position.z = (once[0][0] as Vector3).z - h * sin(egim) * 1.35
		rg.body.rotation.x = egim
		rg.leg_l.rotation.x = -(a + egim)
		rg.leg_r.rotation.x = -(a + egim)
		rg.knee_l.rotation.x = 2.0 * a
		rg.knee_r.rotation.x = 2.0 * a
	var coz := Vector2.ZERO      # [dizle iniş (m), gövde eğimi (rad)]
	for i in 16:
		coz = Vector2(i * 0.012, minf(KOY3_EGIM_EN, 0.06 + i * 0.03))
		poz.call(coz.x, coz.y)
		son = []
		for n in dugum:
			son.append([n.position, n.rotation])
		if gd.tepsi_erim(yer, fz, Rt) < KOY3_ERIM:
			break
	for i in dugum.size():
		dugum[i].position = simdi[i][0]
		dugum[i].rotation = simdi[i][1]
	var tw := ev.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in dugum.size():
		tw.tween_property(dugum[i], "position", son[i][0], KOY3_IN)
		tw.tween_property(dugum[i], "rotation", son[i][1], KOY3_IN)
	if rg.head:
		tw.tween_property(rg.head, "rotation:x", 0.3, KOY3_IN)
	tw.tween_method(func(w: float):
		if is_instance_valid(hn):
			hn.set_meta("fxe_koy", [hava, w, 0.0, Rt]), 0.0, 1.0, KOY3_IN)
	await tw.finished
	if is_instance_valid(tray) and is_instance_valid(hn):
		var twb := ev.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		twb.tween_method(func(k: float):
			if is_instance_valid(hn):
				hn.set_meta("fxe_koy", [yer + Vector3(0, KOY3_HAVA * (1.0 - k), 0), 1.0, KOY3_EGIK * k, Rt]), 0.0, 1.0, KOY3_DEGME)
		await twb.finished
	if is_instance_valid(tray) and is_instance_valid(hn):
		Audio.sfx("bardak", -14.0, 1.10)
		# Bebeğin (görünmeyen) kolları dinlenmeye: bırakınca model eli bebeğin taşıma pozundan (önde, bardakların üstünden)
		# geçiyordu (stüdyo t0 1,70: yen bardakların 24 cm üstünde)
		rg.arm_r.rotation = Vector3(0, 0, rg.arm_rest_z)
		rg.elbow_r.rotation = Vector3(-0.14, 0, 0)
		rg.arm_l.rotation = Vector3(0, 0, -rg.arm_rest_z)
		rg.elbow_l.rotation = Vector3(-0.14, 0, 0)
		var twc := ev.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		twc.tween_method(func(k: float):
			if is_instance_valid(hn):
				if K38_TEPSI:
					# G38 (A3, "bırakışta yakın el ayrılmışken tepsi ~0,1 sn eğik"; birak_iz 60 fps: eğim 11,5-8,1° iken parmaklar
					# tabandan 1,0-1,6 cm ayrık): eller parmak uçları sandığın önüne çıkana dek kayar (KOY3_EL1), yakın kenar ellerin
					# üstünde masaya iner, sonra eller tepsinin taşan kenarının altından çekilir
					_tepsi_eli(hn, KOY3_EL1 * smoothstep(0.0, KOY3_YAT1.x + 0.1, k) + (KOY3_PARMAK - KOY3_EL1) * smoothstep(KOY3_YAT1.y - 0.1, 1.0, k))
					hn.set_meta("fxe_koy", [yer, 1.0, KOY3_EGIK * (1.0 - smoothstep(KOY3_YAT1.x, KOY3_YAT1.y, k)), Rt])
					return
				hn.set_meta("fxe_el", KOY3_PARMAK * k)
				# W20 FX-E onarım: tepsi eller altından çıkmadan yatar; eskiden 0,45'ten sonra yatıyor, el çekildikten sonra 0,1-0,2 sn
				# elsiz ve 9-11° eğik kalıyordu
				hn.set_meta("fxe_koy", [yer, 1.0, KOY3_EGIK * (1.0 - (pow(clampf(inverse_lerp(KOY3_YAT.x, KOY3_YAT.y, k), 0.0, 1.0), 2.0) if FX3E_YAT else smoothstep(0.45, 1.0, k))), Rt]), 0.0, 1.0, KOY3_CEK)
		await twc.finished
	if not is_instance_valid(tray):
		rg.lock = maxi(0, rg.lock - 1)
		return
	var olcu := tray.global_basis.get_scale()
	tray.reparent(ev)
	if is_instance_valid(hn):
		hn.remove_meta("fxe_koy")
		hn.remove_meta("fxe_el")
		hn.remove_meta("fxe_kalk")
	rg.release_item()
	tray.global_transform = Transform3D(Basis.from_euler(Vector3(0, atan2(fz.x, fz.z), 0)).scaled(olcu), yer)
	var tw2 := ev.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if FX3E_YAT:
		# W20 FX-E onarım: önce dizler açılır, gövde sonra doğrulur (yerden kalkan insan). Hepsi birlikte kapanınca gövde eğimi 0,12
		# rad'ın altına indiği karede (GDeri._bacak_anim_mi bacağı klibe verir) kalça hâlâ 2-4 cm alçaktı: bütün gövde tek karede
		# 1,6-4 cm yukarı sıçrıyordu. Eğim eşiği geçerken iniş artık 0
		tw2.set_trans(Tween.TRANS_LINEAR)
		tw2.tween_method(func(k: float):
			if not is_instance_valid(rg) or rg.body == null:
				return
			poz.call(coz.x * (1.0 - smoothstep(0.0, KOY3_DIZ, k)), coz.y * (1.0 - smoothstep(0.0, 1.0, k)))
			# Başlangıç duruşunun kendi açıları (boşta salınım) sona doğru geri gelir (sonunda tek karede konmaz)
			var b := smoothstep(0.35, 1.0, k)
			for i in dugum.size():
				dugum[i].position = dugum[i].position.lerp(once[i][0], b)
				dugum[i].rotation = dugum[i].rotation.lerp(once[i][1], b), 0.0, 1.0, KOY3_KALK)
		if rg.head:
			tw2.tween_property(rg.head, "rotation:x", 0.0, KOY3_KALK).set_trans(Tween.TRANS_SINE)
		await tw2.finished
		for i in dugum.size():
			dugum[i].position = once[i][0]
			dugum[i].rotation = once[i][1]
		rg.lock = maxi(0, rg.lock - 1)
		return
	for i in dugum.size():
		tw2.tween_property(dugum[i], "position", once[i][0], KOY3_KALK)
		tw2.tween_property(dugum[i], "rotation", once[i][1], KOY3_KALK)
	if rg.head:
		tw2.tween_property(rg.head, "rotation:x", 0.0, KOY3_KALK)
	await tw2.finished
	rg.lock = maxi(0, rg.lock - 1)


## G38 (A3): yerinde (tezgâhın ön kenarında) duran tepsiyi iki elle alış: tepsi_koy3'ün tersi. Kişi tepsinin önünde, ona dönük
## durur. Eller boştan tepsinin yakın köşelerinin önüne gelir (KOY3_PARMAK geride), altına kayarken yakın kenar kalkar, tepsi
## KOY3_HAVA kadar yükselip yatay olur, taşıma yerine çekilir. Tepsi hiçbir an elsiz havada değildir.
const AL3_UZAN := 0.3
const AL3_GIR := 0.34
const AL3_KALDIR := 0.2
const AL3_CEK := 0.5
const AL3_EGIM := 0.12

static func tepsi_al3(ev: Node3D, kisi: Node3D, tray: Node3D) -> void:
	var rg: Rig = kisi.rig
	var yer := tray.global_position
	var olcu := tray.global_basis.get_scale()
	rg.lock += 1
	rg.hold_item(tray, false, false)
	var hn: Node3D = rg._held
	if hn == null:
		rg.lock = maxi(0, rg.lock - 1)
		return
	tray.scale = olcu / hn.global_basis.get_scale()
	var Rt := TEPSI_R * 1.05
	var koy := func(y: Vector3, w: float, egik: float, el: float) -> void:
		if is_instance_valid(hn):
			hn.set_meta("fxe_koy", [y, w, egik, Rt])
			_tepsi_eli(hn, el)
	koy.call(yer, 1.0, 0.0, KOY3_PARMAK)
	var h := rg.leg_l.position.y
	var g0 := [rg.body.position, rg.body.rotation.x, rg.leg_l.rotation.x, rg.leg_r.rotation.x]
	var g1 := [rg.dik_poz(rg.body)[0], rg.body.rotation.x, (rg.dik_poz(rg.leg_l)[1] as Vector3).x, (rg.dik_poz(rg.leg_r)[1] as Vector3).x]
	var egil := func(k: float, giris := false) -> void:
		var e := AL3_EGIM * k
		var a := k if giris else 1.0      # yürüyüşten kalan gecikme ve bacak açısı girişte söner
		rg.body.position = (g0[0] as Vector3).lerp(g1[0], a) + Vector3(0, h * (1.0 - cos(e)), -h * sin(e))
		rg.body.rotation.x = float(g0[1]) + e
		rg.leg_l.rotation.x = lerpf(g0[2], g1[2], a) - e
		rg.leg_r.rotation.x = lerpf(g0[3], g1[3], a) - e
	var tw := ev.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(k: float): egil.call(k, true), 0.0, 1.0, AL3_UZAN)
	tw.tween_method(func(k: float):
		koy.call(yer, 1.0, KOY3_EGIK * smoothstep(1.0 - KOY3_YAT1.y, 1.0 - KOY3_YAT1.x, k),
			KOY3_PARMAK - (KOY3_PARMAK - KOY3_EL1) * smoothstep(0.0, 1.1 - KOY3_YAT1.y, k) - KOY3_EL1 * smoothstep(0.9 - KOY3_YAT1.x, 1.0, k)), 0.0, 1.0, AL3_GIR)
	tw.tween_method(func(k: float):
		koy.call(yer + Vector3(0, KOY3_HAVA * k, 0), 1.0, KOY3_EGIK * (1.0 - k), 0.0), 0.0, 1.0, AL3_KALDIR)
	tw.tween_method(func(k: float):
		koy.call(yer + Vector3(0, KOY3_HAVA, 0), 1.0 - k, 0.0, 0.0)
		egil.call(1.0 - k), 0.0, 1.0, AL3_CEK)
	await tw.finished
	if is_instance_valid(hn):
		hn.remove_meta("fxe_koy")
		hn.remove_meta("fxe_el")
		hn.remove_meta("fxe_kalk")
	rg.lock = maxi(0, rg.lock - 1)


static func tepsi_koy2(ev: Node3D, kisi: Node3D, tray: Node3D, yer: Vector3) -> void:
	var rg: Rig = kisi.rig
	var hn: Node3D = rg._held
	if rg.body == null or rg.leg_l == null or rg.leg_r == null or rg.knee_l == null or rg.knee_r == null or rg.arm_r == null \
			or rg.elbow_r == null or rg.arm_l == null or rg.elbow_l == null or hn == null:
		tray.reparent(ev)
		rg.release_item()
		tray.global_position = yer
		return
	rg.lock += 1
	var dugum: Array[Node3D] = [rg.body, rg.leg_l, rg.leg_r, rg.knee_l, rg.knee_r, rg.arm_r, rg.elbow_r, rg.arm_l, rg.elbow_l]
	var once: Array = []
	var simdi: Array = []
	for n in dugum:
		simdi.append([n.position, n.rotation])
		once.append(rg.dik_poz(n))
	var L := -rg.knee_l.position.y * 2.0
	var h := rg.leg_l.position.y
	var x := kisi.global_transform.basis.x.normalized()
	var fz := yer - kisi.global_position
	fz.y = 0.0
	fz = fz.normalized()
	var Rt := TEPSI_R * 1.05
	var hava := yer + Vector3(0, TEPSI_HAVA, 0)
	var son: Array = []
	var el_h: Vector3 = rg.elbow_r.get_meta("hand", Vector3(0, rg.elbow_r.position.y - 0.01, 0.01))
	for cm: Vector2 in TEPSI_EGIL:
		var a := acos(clampf(1.0 - cm.x / maxf(L, 0.1), -1.0, 1.0))
		rg.body.position.y = (once[0][0] as Vector3).y - cm.x + h * (1.0 - cos(cm.y))
		rg.body.position.z = (once[0][0] as Vector3).z - h * sin(cm.y)
		rg.body.rotation.x = cm.y
		rg.leg_l.rotation.x = -(a + cm.y)
		rg.leg_r.rotation.x = -(a + cm.y)
		rg.knee_l.rotation.x = 2.0 * a
		rg.knee_r.rotation.x = 2.0 * a
		# Boş kol dikeyde sarkar: omuz gövdenin öne eğimini geri alır (bebekte -x kolu öne kaldırır), dirsek hafif bükük
		rg.arm_l.rotation = Vector3(-cm.y * 0.9, 0.0, -rg.arm_rest_z)
		rg.elbow_l.rotation = Vector3(-0.22, 0.0, 0.0)
		var hedef_el := rg.elbow_r.global_transform * el_h + (hava - hn.global_position)
		var kalan := INF
		for k in 3:
			Rig.reach(rg.arm_r, rg.elbow_r, hedef_el, Vector3.DOWN - x * 0.6)
			var fark := hava - hn.global_position
			kalan = fark.length()
			if kalan < 0.02:
				break
			hedef_el += fark
		son = []
		for n in dugum:
			son.append([n.position, n.rotation])
		if kalan < TEPSI_ERIM:
			break
	for i in dugum.size():
		dugum[i].position = simdi[i][0]
		dugum[i].rotation = simdi[i][1]
	var tw := ev.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in dugum.size():
		tw.tween_property(dugum[i], "position", son[i][0], TEPSI_IN)
		tw.tween_property(dugum[i], "rotation", son[i][1], TEPSI_IN)
	if rg.head:
		tw.tween_property(rg.head, "rotation:x", 0.25, TEPSI_IN)
	# A: taşıma yerinden masanın hemen üstüne (GDeri yassı fxe_koy: [taban yeri, ağırlık, eğim, yarıçap])
	tw.tween_method(func(w: float):
		if is_instance_valid(hn):
			hn.set_meta("fxe_koy", [hava, w, 0.0, Rt]), 0.0, 1.0, TEPSI_IN)
	await tw.finished
	if not is_instance_valid(tray) or not is_instance_valid(hn):
		rg.lock = maxi(0, rg.lock - 1)
		return
	# B: uzak kenar masaya değer, tepsi o kenar üstünde eğilir (yakın yanı kalkar)
	var twb := ev.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	twb.tween_method(func(k: float):
		if is_instance_valid(hn):
			hn.set_meta("fxe_koy", [yer + Vector3(0, TEPSI_HAVA * (1.0 - k), 0), 1.0, TEPSI_EGIK * k, Rt]), 0.0, 1.0, TEPSI_DEGME)
	await twb.finished
	if not is_instance_valid(tray) or not is_instance_valid(hn):
		rg.lock = maxi(0, rg.lock - 1)
		return
	Audio.sfx("bardak", -14.0, 1.10)
	# C: avuç tepsinin altından yakın kenarın dışına kayar; son çeyrekte tepsi masaya yatar
	var cek := Rt + TEPSI_PARMAK
	var twc := ev.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	twc.tween_method(func(k: float):
		if is_instance_valid(hn):
			hn.set_meta("fxe_el", cek * k)
			hn.set_meta("fxe_koy", [yer, 1.0, TEPSI_EGIK * (1.0 - smoothstep(0.75, 1.0, k)), Rt]), 0.0, 1.0, TEPSI_CEK)
	await twc.finished
	if not is_instance_valid(tray):
		rg.lock = maxi(0, rg.lock - 1)
		return
	# D: bırakır. Model eli bıraktığı yerden reach ile sürer (bebeğin kolu modelinkinden kısa: bırakınca model eli bebeğin
	# avucuna değil, kol açısına göre sandığın içine düşüyordu, stüdyo t0 0,85: avuç tepsinin 6,4 cm altında)
	var gd = kisi.get_node_or_null("GDeri")
	var el0 := Vector3.INF
	if gd != null and gd.has_method("avuc") and gd.giyili():
		var av: Array = gd.avuc("r")
		el0 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
	if el0 != Vector3.INF and kisi.get("_uzan_w") != null:
		kisi.set("_uzan_hedef", el0)
		kisi.set("_uzan_sol", false)
		kisi.set("_uzan_w", 1.0)
	tray.reparent(ev)
	if is_instance_valid(hn):
		hn.remove_meta("fxe_koy")
		hn.remove_meta("fxe_el")
		hn.remove_meta("fxe_kalk")
	rg.release_item()
	tray.global_transform = Transform3D(Basis.from_euler(Vector3(0, atan2(fz.x, fz.z), 0)).scaled(tray.global_basis.get_scale()), yer)
	var tw2 := ev.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if el0 != Vector3.INF and kisi.get("_uzan_w") != null:
		tw2.tween_method(func(k: float):
			if is_instance_valid(kisi):
				kisi.set("_uzan_hedef", el0 + Vector3(0, 0.12, 0) * k - fz * 0.12 * k), 0.0, 1.0, TEPSI_KALK * 0.6)
		tw2.tween_property(kisi, "_uzan_w", 0.0, TEPSI_KALK * 0.5).set_delay(TEPSI_KALK * 0.5)
	for i in dugum.size():
		var r1: Vector3 = once[i][1]
		if dugum[i] == rg.arm_r:
			r1 = Vector3(0, 0, rg.arm_rest_z)          # tepsi bırakıldı: taşıma kolu dinlenmeye
		elif dugum[i] == rg.elbow_r:
			r1 = Vector3(-0.14, 0, 0)
		tw2.tween_property(dugum[i], "position", once[i][0], TEPSI_KALK)
		tw2.tween_property(dugum[i], "rotation", r1, TEPSI_KALK)
	if rg.head:
		tw2.tween_property(rg.head, "rotation:x", 0.0, TEPSI_KALK)
	await tw2.finished
	if is_instance_valid(kisi) and kisi.get("_uzan_w") != null:
		kisi.set("_uzan_w", 0.0)
	rg.lock = maxi(0, rg.lock - 1)


## Bölümden bağımsız (stüdyo sınaması tests/_fxe/tepsi_kare de çağırır): ev = tepsinin bırakıldığı düğüm
static func tepsi_koy(ev: Node3D, kisi: Node3D, tray: Node3D, yer: Vector3) -> void:
	if FXE_MASA:
		var gd = kisi.get_node_or_null("GDeri")
		var r3: Rig = kisi.rig
		if FX3E_TEPSI and gd != null and gd.giyili() and gd.has_method("tepsi_erim") and tray.has_meta("iki_el_tepsi") and r3._held != null \
				and r3.leg_l != null and r3.leg_r != null and r3.knee_l != null and r3.knee_r != null and r3.elbow_l != null and r3.arm_l != null:
			await tepsi_koy3(ev, kisi, tray, yer)
		else:
			await tepsi_koy2(ev, kisi, tray, yer)
		return
	var rg: Rig = kisi.rig
	var hn: Node3D = rg._held
	if rg.body == null or rg.leg_l == null or rg.leg_r == null or rg.knee_l == null or rg.knee_r == null or rg.arm_r == null \
			or rg.elbow_r == null:
		tray.reparent(ev)
		rg.release_item()
		tray.global_position = yer
		return
	rg.lock += 1
	var dugum: Array[Node3D] = [rg.body, rg.leg_l, rg.leg_r, rg.knee_l, rg.knee_r, rg.arm_r, rg.elbow_r]
	var once: Array = []
	var simdi: Array = []
	for n in dugum:
		simdi.append([n.position, n.rotation])
		once.append(rg.dik_poz(n))
	var L := -rg.knee_l.position.y * 2.0
	var h := rg.leg_l.position.y
	var x := kisi.global_transform.basis.x.normalized()
	var son: Array = []
	var el_h: Vector3 = rg.elbow_r.get_meta("hand", Vector3(0, rg.elbow_r.position.y - 0.01, 0.01))
	for cm: Vector2 in TEPSI_COMEL:
		var a := acos(clampf(1.0 - cm.x / maxf(L, 0.1), -1.0, 1.0))
		rg.body.position.y = (once[0][0] as Vector3).y - cm.x + h * (1.0 - cos(cm.y))
		rg.body.position.z = (once[0][0] as Vector3).z - h * sin(cm.y)
		rg.body.rotation.x = cm.y
		rg.leg_l.rotation.x = -(a + cm.y)
		rg.leg_r.rotation.x = -(a + cm.y)
		rg.knee_l.rotation.x = 2.0 * a
		rg.knee_r.rotation.x = 2.0 * a
		# Bebeğin eli öyle konur ki tutuş düğümü (dirseğe bağlı; tepsinin kökü) masaya gelsin (üç yinelemede)
		var hedef_el := rg.elbow_r.global_transform * el_h + (yer - hn.global_position)
		var kalan := INF
		for k in 3:
			Rig.reach(rg.arm_r, rg.elbow_r, hedef_el, Vector3.DOWN - x * 0.6)
			var fark := yer - hn.global_position
			kalan = fark.length()
			if kalan < 0.02:
				break
			hedef_el += fark
		son = []
		for n in dugum:
			son.append([n.position, n.rotation])
		if kalan < TEPSI_ERIM:
			break
	for i in dugum.size():
		dugum[i].position = simdi[i][0]
		dugum[i].rotation = simdi[i][1]
	var tw := ev.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in dugum.size():
		tw.tween_property(dugum[i], "position", son[i][0], TEPSI_IN)
		tw.tween_property(dugum[i], "rotation", son[i][1], TEPSI_IN)
	if rg.head:
		tw.tween_property(rg.head, "rotation:x", 0.3, TEPSI_IN)
	# Kadro modelinde tepsi bebeğin kolunu değil taşıma yerini izler (GDeri FX-C yassı): taşıma yerinden masaya aynı sürede
	tw.tween_method(func(w: float):
		if is_instance_valid(hn):
			hn.set_meta("fxe_koy", [yer, w]), 0.0, 1.0, TEPSI_IN)
	await tw.finished
	if not is_instance_valid(tray):
		rg.lock = maxi(0, rg.lock - 1)
		return
	tray.reparent(ev)
	if is_instance_valid(hn):
		hn.remove_meta("fxe_koy")
	rg.release_item()
	# Tepsi çizildiği yerde kalır: masada, yatay, gövdenin yönünde (GDeri yassı fxe_koy son karesi). reparent süreçteki
	# bebek pozunu alıyordu (eğilen dirsekle 30° yatık: stüdyo tepsi_kare 1,30), sonra 0,12 sn'de düzeliyordu
	tray.global_transform = Transform3D(Basis.from_euler(Vector3(0, kisi.global_rotation.y, 0)).scaled(tray.global_basis.get_scale()), yer)
	Audio.sfx("bardak", -11.5, 1.07)
	await ev.get_tree().create_timer(0.2, false).timeout
	var tw2 := ev.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in dugum.size():
		tw2.tween_property(dugum[i], "position", once[i][0], TEPSI_KALK)
	tw2.tween_property(rg.body, "rotation", Vector3.ZERO, TEPSI_KALK)
	for n: Node3D in [rg.leg_l, rg.leg_r, rg.knee_l, rg.knee_r]:
		tw2.tween_property(n, "rotation", Vector3.ZERO, TEPSI_KALK)
	tw2.tween_property(rg.arm_r, "rotation", Vector3(0, 0, rg.arm_rest_z), TEPSI_KALK)
	tw2.tween_property(rg.elbow_r, "rotation", Vector3(-0.14, 0, 0), TEPSI_KALK)
	if rg.head:
		tw2.tween_property(rg.head, "rotation:x", 0.0, TEPSI_KALK)
	await tw2.finished
	rg.lock = maxi(0, rg.lock - 1)


## Bir ipucunu tara: kısa bir tarama, Nihat'ın yorumu. Koli bandı tekmenin hologramını oynatır.
func _scan(id: String) -> void:
	if _clues.has(id) or _lost.has(id) or _busy:
		return
	_busy = true
	while is_instance_valid(player._prop_item) and not GameState.autotest:
		await get_tree().process_frame      # kimlik hâlâ elde: tarayıcı aynı ele gelir
	player.frozen = true
	var node: Node3D = _clue_nodes[id]
	player.face(node.global_position + Vector3(0, 0.1, 0))
	var t := player.tarayici
	if t:
		player.tarayici_ac(true)
		t.tara_basla(node)
	hud.set_prompt("")
	for i in 5:
		hud.set_red_progress((i + 1) / 5.0, tr("UI_SCANNING"))
		Audio.sfx("radio_beep", -16.0, 1.0 + i * 0.12)
		if is_instance_valid(t):
			t.tara_ilerle((i + 1) / 5.0)
		await _wait(0.24)
	hud.set_red_progress(0.0)
	# Bulundu: çıt sesi; izin adı tarayıcının ekranında yazar
	Audio.sfx("zil_kucuk", -8.0)
	if is_instance_valid(t):
		t.tara_bitti(tr({"clue:shells": "UI_CLUE3_SHELLS", "clue:fez": "UI_CLUE3_FEZ", "clue:tape": "UI_CLUE3_TAPE"}[id]))
	_clues[id] = true
	var marker := node.get_node_or_null("Marker")
	if marker:
		marker.queue_free()
	if id == "clue:tape":
		_holo_var = true
		GameState.flags["ch3_holo"] = _tekmeci()
	var bitti := _clues.size() + _lost.size() == 3
	var son_soz := ""
	if bitti:
		_sab_stop(true)
		if _clues.size() == 3:
			GameState.flags["ch3_trace"] = true
			son_soz = "D3_N_TRACE_DONE"
		elif _partial_trace():
			son_soz = "D3_N_TRACE_PARTIAL"
	_trace_objective()       # sayaç hemen artar (replik bitene dek eski kalıyordu)
	# Tarama bitti, oyuncu serbest: Nihat'ın yorumu yürürken duyulur (ilk ipucu hemen taranınca yorum Hikmet'in dört sözünü
	# bekliyor, oyuncu 24 sn donuk kalıyordu)
	player.frozen = false
	_busy = false
	_yorum(_ipucu_sozu.bind(id))
	if bitti:
		_yorum(_iz_kapa.bind(son_soz))
	while GameState.autotest and _yorumda:
		await get_tree().process_frame


## Nihat'ın tarama yorumları sıraya girer, oyuncu serbestken birer birer söylenir
var _yorum_sira: Array[Callable] = []
var _yorumda := false
var _holo_var := false              # koli bandı tarandı, tekmenin hologramı daha oynamadı ya da oynuyor

func _yorum(soz: Callable) -> void:
	_yorum_sira.append(soz)
	if _yorumda:
		return
	_yorumda = true
	while not _yorum_sira.is_empty():
		await _yorum_sira.pop_front().call()
	_yorumda = false


func _ipucu_sozu(id: String) -> void:
	match id:
		"clue:shells":
			await _n("D3_N_SHELLS" if "chickpeas" in GameState.bag else "D3_N_SHELLS_NO")
		"clue:fez":
			await _n("D3_N_FEZ" if GameState.flags.get("fez_at_departure", true) else "D3_N_FEZ_POCKET")
		"clue:tape":
			# "Kalkış anını yeniden kuruyorum..." derken görüntü panelin önünde kurulur
			var holo := await _holo_kur()
			await _n("D3_N_TAPE")
			await _replay_kick(holo)
			_holo_var = false
			_trace_objective()


## Aranacak iz kalmadı: tarayıcı cebe, son söz
func _iz_kapa(soz: String) -> void:
	player.tarayici_ac(false)
	if soz != "":
		await _n(soz)


## Eksik iz de kanıt sayılır (v0.99.109, sahibinin kararı): üç ipucundan ikisi tarandıysa ve biri koli bandıysa (tekme
## hologramı ondan çıkar; sorgudaki "panele tekme atmış" kanıtı ona dayanır). Eskiden tek ipucunu Hikmet'in süpürgesine
## kaptıran yeni oyuncu bütün iz ödülünü (ikna +15, kanıtla yalanı yakalama) kaybediyordu.
## Döner: iz kanıt sayıldı mı ("İz eksik ama yeterince gördüm" yalnız o zaman söylenir; hiç ipucu taramayana da söyleniyordu)
func _partial_trace() -> bool:
	if _clues.size() >= 2 and _clues.has("clue:tape"):
		GameState.flags["ch3_trace"] = true
		return true
	return false


func _tekmeci() -> String:
	return "tolga" if GameState.chapter_outcomes.get(1, "1.1") == "1.2" else "hikmet"


func _holo_yeri() -> Vector3:
	return garage.panel_node.global_position + Vector3(-0.75, 0, 0.35)


## Kalkış anının hologramı: Bölüm 1'de tekmeyi kim attıysa o.
func _holo_kur() -> Node3D:
	var k := garage.panel_node.global_position
	var spot := _holo_yeri()
	var holo: Node3D
	if _tekmeci() == "tolga":
		var p := Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"),
			"hat": "fez" if GameState.flags.get("fez_at_departure", true) else "none"})
		holo = p
	else:
		holo = Hikmet.new()
	holo.position = spot
	add_child(holo)
	holo.rotation.y = atan2(k.x - spot.x, k.z - spot.z)
	await get_tree().process_frame
	Person.make_hologram(holo)
	_no_interact(holo)
	holo.scale = Vector3(1, 0.01, 1)
	create_tween().tween_property(holo, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	return holo


## Tekme, söz sürdükçe yeniden oynar ve görüntü sözle birlikte söner ("...pijamalı biri" dendiğinde panelin önü boştu)
func _replay_kick(holo: Node3D) -> void:
	while _busy:
		await get_tree().process_frame      # o an başka bir ipucu taranıyor
	_busy = true
	player.frozen = true
	player.velocity = Vector3.ZERO
	var k := garage.panel_node.global_position
	var spot := _holo_yeri()
	await _yavas_bak(spot + Vector3(0.3, 0.9, 0), 0.4)
	holo.connect("kick_hit", func():
		player.shake(0.3)
		Audio.sfx_at("kapi_demir", garage.panel_node, -7.0, 1.07))      # izin tekmesi: aynı panel, uzaktan gelir gibi
	hud.bark("SPK_NIHAT", "D3_N_HOLO_TOLGA" if holo is Person else "D3_N_HOLO_HIKMET", 3.5)
	for tur in 2:
		if holo is Person:
			await (holo as Person).kick()
		else:
			await (holo as Hikmet).kick(k, spot)
		await _wait(0.3)
		if GameState.autotest or not hud.street_busy():
			break
	var t := 0.0
	while not GameState.autotest and hud.street_busy() and t < 5.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	player.frozen = false
	_busy = false
	var tw := create_tween()
	tw.tween_property(holo, "scale", Vector3(1, 0.01, 1), 0.3)
	await tw.finished
	holo.queue_free()


# ---------------------------------------------------------------- sorgu

const SORGU_YERI := Vector3(0.3, 0, 1.2)      # oyuncunun masanın karşısında durduğu yer


## Sorgu yerine yürüyüş; yol sandığa çarpıyorsa çevresinden dolaşır. Bakış oyuncuda kalır.
func _sorgu_yerine() -> void:
	if Stage.fast():
		player.global_position = SORGU_YERI
		return
	var yol := SORGU_YERI - player.global_position
	yol.y = 0.0
	if yol.length() > 0.25:
		var yon := yol.normalized()
		var masaya := TEA_TABLE - player.global_position
		masaya.y = 0.0
		var t := clampf(masaya.dot(yon), 0.0, yol.length())
		var acik := yon * t - masaya      # masanın ortasından yola en kısa çizgi
		if acik.length() < 0.75 and t > 0.1:
			var yan := acik.normalized() if acik.length() > 0.02 else Vector3(-yon.z, 0, yon.x)
			await _yuru(TEA_TABLE + yan * 0.85, 3.0)
		await _yuru(SORGU_YERI, 3.5)
	player.script_velocity = Vector3.ZERO
	player.move_mode = "walk"
	player.frozen = true
	if player.powers:
		player.powers.set_flying(false)
		player.powers.set_cloak(false)


func _yuru(hedef: Vector3, en_cok: float) -> void:
	player.move_mode = "script"
	player.frozen = false
	var t := 0.0
	while t < en_cok:
		var fark := hedef - player.global_position
		fark.y = 0.0
		if fark.length() < 0.12:
			break
		player.script_velocity = fark.normalized() * minf(Player.WALK * 0.6, fark.length() * 4.0 + 0.3)
		await get_tree().physics_frame
		if not get_tree().paused:
			t += get_physics_process_delta_time()


## "Buyurun. Çay." derken uzattığı bardak tepsidekilerden biridir (tepside ikisi dururken elinde üçüncüsü beliriyordu).
## Hareket (Rig "offer_cup") replik ekrana gelince başlar, 1,4 sn sürer.
func _ikram_bardagi() -> void:
	if GameState.autotest or _tea.size() < 2:
		return
	var satir := ""
	while satir != "D3_H_24":
		satir = await hud.line_shown
	var sag := player.global_basis.x
	var b: Node3D = _tea[0] if sag.dot(_tea[0].global_position) > sag.dot(_tea[1].global_position) else _tea[1]
	b.visible = false
	await _wait(1.45)
	b.visible = true


## Çay yolu: bardağı tepsiden oyuncu alır (E), Nihat "Çayınızı alırım" derken yudumlar. Seçimden bölüm sonuna 50 sn boyunca
## oyuncunun yapacağı hiçbir şey yoktu; bardak elinde kendiliğinden beliriyordu. Süre yok (8 sn sonra kendiliğinden alıyordu):
## oyalanana Hikmet çayı gösterir.
func _bardak_al() -> void:
	var bardak: Node3D
	for g in _tea:
		if is_instance_valid(g) and g.is_inside_tree() and (bardak == null
				or g.global_position.distance_to(player.global_position) < bardak.global_position.distance_to(player.global_position)):
			bardak = g
	if bardak and not GameState.autotest:
		await _yavas_bak(bardak.global_position + Vector3(0, 0.12, 0), 0.45)
		player.free_look = true
		await hud.e_bekle(tr("UI_BUR_TAKE"), {"hatirla": func() -> void: Stage.reach(hikmet, bardak.global_position + Vector3(0, 0.1, 0), 1.2)})
		player.free_look = false
		await _yavas_bak(bardak.global_position + Vector3(0, 0.12, 0), 0.25)
		await player.reach_grab(bardak.global_position + Vector3(0, 0.05, 0))
		bardak.visible = false
		player.release_grab()
		# Yudumdan sonra tepsiye geri konur
		get_tree().create_timer(5.6, false).timeout.connect(func() -> void:
			if is_instance_valid(bardak):
				bardak.visible = true)
	player.show_prop("tea", 5.0)
	await _yavas_bak(hikmet.global_position + Vector3(0, 1.35, 0), 0.4)


## Bakışı bir noktaya yumuşakça çevirir (player.face bir karede çeviriyor)
func _yavas_bak(nokta: Vector3, sure: float) -> void:
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	player.face(nokta)
	if Stage.fast():
		return
	var y1 := y0 + wrapf(player.rotation.y - y0, -PI, PI)
	var x1 := player.camera.rotation.x
	player.rotation.y = y0
	player.camera.rotation.x = x0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "rotation:y", y1, sure)
	tw.tween_property(player.camera, "rotation:x", x1, sure)
	await tw.finished


func _interrogation() -> void:
	_sab_stop()
	_busy = true
	phase = "interro"
	player.tarayici_ac(false)
	if player.powers:
		player.powers.set_flying(false)
		player.powers.set_cloak(false)
	player.frozen = true
	hud.set_objective("")
	var trace: bool = GameState.flags.get("ch3_trace", false)
	# Hikmet çayı elinde getirir (tabakla iki bardak), sandığın üstüne koyar; ayakta karşılıklı
	# Oyuncu bu sırada masanın karşısına yürür (servis bitince kararma olmadan oraya sıçrıyordu)
	var yerinde := [false]
	var yurut := func() -> void:
		await _sorgu_yerine()
		yerinde[0] = true
	yurut.call()
	await _serve_tea()
	while not yerinde[0] or _yorumda:      # iz yorumunun sonu çay gelirken duyulur, sorgu onun ardından başlar
		await get_tree().process_frame
	hikmet.look_target = player
	var sapma := player.global_position - SORGU_YERI
	if Vector2(sapma.x, sapma.z).length() > 0.5:
		# Yolu kapandı (yürüyüş yarım kaldı): kısa kararmayla yerine geçer
		await hud.fade_to(1.0, 0.2)
		player.global_position = SORGU_YERI
		player.face(hikmet.global_position + Vector3(0, 1.35, 0))
		await hud.fade_to(0.0, 0.25)
	await _yavas_bak(hikmet.global_position + Vector3(0, 1.35, 0), 0.35)
	_set_persuade(PERSUADE_BASE + (TRACE_BONUS if trace else 0.0))
	if trace:
		hud.bark("SPK_NIHAT", "D3_N_TRACE_BONUS", 2.5)
	_ikram_bardagi()
	await _h("D3_H_24")
	if _hikmet_saw_fly:
		await _h("D3_H_SAW_FLY_2")
		_set_persuade(_persuade + 10)
	var pick: int = {"tea": 2, "confiscate": 0, "seal": 0}.get(GameState.autotest_variant, 1)
	var c := await hud.choose(["UI_CH3_APP_RULE", "UI_CH3_APP_KIND", "UI_CH3_APP_TEA"], 12.0, pick)
	if c == -1:
		await _n("D3_N_FREEZE")
		c = 0
	match c:
		0:
			_approach = "rule"
			_set_persuade(_persuade + 10)
			await _sorgu_sozu([["SPK_NIHAT", "D3_N_RULE"], ["SPK_HIKMET", "D3_H_RULE"], ["SPK_HIKMET", "D3_H_LIE_RULE"]])
		1:
			_approach = "kind"
			_set_persuade(_persuade + 15)
			await _sorgu_sozu([["SPK_NIHAT", "D3_N_KIND"], ["SPK_HIKMET", "D3_H_KIND"], ["SPK_HIKMET", "D3_H_LIE_KIND"],
				["SPK_NIHAT", "D3_N_LIE_KIND_SLIP"]])
		_:
			_approach = "tea"
			_set_persuade(_persuade + 20)
			_add_loyalty(-15)
			await _bardak_al()
			await _otur_dinle([["SPK_NIHAT", "D3_N_TEA"], ["SPK_HIKMET", "D3_H_TEA_1"], ["SPK_HIKMET", "D3_H_TEA_2"],
				["SPK_HIKMET", "D3_H_TEA_3"]])
			_set_persuade(100)
			await _rule_7c()
			_outcome = "3.5"
			await _n("D3_N_END_35")
			await _h("D3_H_END_35")
			_busy = false
			return

	# Telsiz cızırdar: 1453'ten Tolga. Hikmet panikle "radyo tiyatrosu" der.
	var heard := await _radio_interrupt()
	if heard:
		_set_persuade(100)
	# Yalan: yakala ya da geç (⏱) · bıyık titrer, kalp atışı, kamera yaklaşır
	var caught := heard
	var call := 0
	if not heard:
		await _lie_zoom(true)
		var lie_pick := 1 if GameState.autotest_variant == "lie" else 0
		call = await hud.choose(["UI_CH3_CALL_LIE", "UI_CH3_ACCEPT_LIE"], 7.0, lie_pick)
		_lie_zoom(false)
	# Samimi yolda yalan Antalya'dır; kurutma makinesi replikleri yalnız kural yolunda geçer.
	var kind_lie := _approach == "kind"
	if call == 0 and not heard:
		if _eaves:
			# Kulak misafiri: Hikmet kendi kendine iki yalanı da söylemişti (kurutma makinesi, Antalya)
			await _n("D3_N_EAVES_CALL_KIND" if kind_lie else "D3_N_EAVES_CALL")
			caught = true
		elif trace:
			var ev := "TOLGA" if GameState.flags.get("ch3_holo", "hikmet") == "tolga" else "HIKMET"
			if ev == "TOLGA" and not GameState.flags.get("fez_at_departure", true):
				ev = "TOLGA_BARE"      # fes cepteydi: hologramda redingotlu biri tekme atar
			if ev == "HIKMET" and kind_lie:
				ev = "HIKMET_KIND"
			elif ev.begins_with("TOLGA") and not kind_lie:
				ev += "_RULE"          # kural yolunda yalan "kurutma makinesi"ydi, Antalya değil
			_set_persuade(100)       # kanıt: zar atılmaz, gösterge de bunu söylesin
			await _n("D3_N_EVIDENCE_" + ev)
			caught = true
		else:
			var roll := randf() * 100.0
			if GameState.autotest:
				roll = 0.0
			caught = roll < _persuade
			await _n("D3_N_CALL_PARTIAL" if _clues.size() > 0 else "D3_N_CALL")
		if not caught:
			await _h("D3_H_DOUBLE_DOWN_KIND" if kind_lie else "D3_H_DOUBLE_DOWN")
	if not caught:
		_outcome = "3.4"
		GameState.flags["buro_baskisi"] = int(GameState.flags.get("buro_baskisi", 0)) + 1
		_set_persuade(-1)
		await _n("D3_N_END_34_KIND" if kind_lie else "D3_N_END_34")
		await _h("D3_H_END_34")
		# Nihat çıkar (karartma: kapı, merdiven, ne varsa); Hikmet artık yalnızken telsize fısıldar
		await hud.fade_to(1.0, 0.8)
		hud.meters.set_persuade(-1)      # Nihat gitti: yalnız kalan Hikmet'in üstünde "Doğruyu söyletme %0" duruyordu
		await _fisilti_kadraji()
		await _h("D3_H_END_34B_KIND" if kind_lie else "D3_H_END_34B")
		_busy = false
		return

	_set_persuade(100)
	await _otur_dinle([["SPK_HIKMET", "D3_H_CONFESS_1"], ["SPK_HIKMET", "D3_H_CONFESS_2"]])
	await _rule_7c()
	# ⏱ Makineye ne yapılacak?
	var keys := ["UI_CH3_CONFISCATE", "UI_CH3_SEAL"] if _approach == "rule" else ["UI_CH3_CARD", "UI_CH3_SEAL"]
	var dpick: int = {"confiscate": 0, "seal": 1}.get(GameState.autotest_variant, 0)
	var d := await hud.choose(keys, 8.0, dpick)
	var action := "seal"
	if d == 0:
		action = "confiscate" if _approach == "rule" else "card"
	match action:
		"confiscate":
			_outcome = "3.1"
			_add_loyalty(10)
			await _n("D3_N_END_31")
			await _machine_resists(true)
			await _confiscate_fx()
			await _h("D3_H_END_31")
			await _n("D3_N_END_31B")
		"card":
			_outcome = "3.3"
			_add_loyalty(-10)
			# Kartvizit Nihat'ın elinden Hikmet'e geçer; Hikmet kartı okur (numara yok)
			# Kart Nihat'ın elinden Hikmet'in eline geçer (eskiden kart 1.8 m öteden
			# Hikmet'in eline ışınlanıyordu)
			await _n("D3_N_END_33")
			var card := _card_model()
			remove_child(card)
			# Nihat Hikmet'e bir adım yaklaşır (aradaki çay sandığına takılarak; Hikmet yürüyünce sandığa giriyordu)
			await Stage.walk_player(player, hikmet.global_position, 1.1, hikmet.global_position + Vector3(0, 1.3, 0), 2.0)
			# Hikmet kartı okur ("Kartta telefon numarası yok"): okuma pozu (gösterme tutuşunda küçük kart elinde yan duruyordu)
			await Handover.pass_to(self, player, hikmet, card, true)
			await _h("D3_H_END_33")
			await _n("D3_N_END_33B")
			if hikmet.get("rig"):
				hikmet.rig.release_item()
		_:
			_outcome = "3.2"
			await _n("D3_N_END_32")
			await _machine_resists()
			await _seal_fx()
			await _h("D3_H_END_32")
	_busy = false


# ================================================================ heyecan: alarm, karartma, telsiz, direnen makine

## Büro'da kırmızı alarm: paradoks sızıntısı. Koridorda 1453'ten kaçmış bir tavuk, yanıp sönen kırmızı ışıklar,
## asansöre yetişmek için süre. Geç kalırsa Saniye Hanım hoparlörden laf sokar (Sadakat −5).
func _alarm_yak() -> void:
	Audio.sfx("ear_ring", -14.0, 0.6)
	for c: Array in _cakarlar:
		(c[0] as OmniLight3D).visible = true
		_alarm_lights.append(c[0])


## Çakarlar bölüm başında duvarda sönük asılıdır, alarmda yanar (koridordaki oyuncunun önünde duvarda beliriyorlardı)
var _cakarlar: Array = []           # [ışık, yanan cam]
var _mikrofon: Node3D               # Saniye'nin masasındaki duyuru mikrofonu

func _cakar_kur() -> void:
	# G26c (Büro "tavanda çift armatür"): çakarlar tavanın ortasında floresanlarla aynı hatta (z −8'de üstüne biniyor,
	# −2/−14/−32'de bir metre yanında ikinci armatür) duruyordu. Artık duvarda, lambri üstünde, sırayla iki yanda; floresanların
	# arasına denk gelir; koridorda yükseklik 3,1 (lento ve duvar bandı 2,85–3,4: her z'de arkası dolu). Işık ortada (aynı aydınlatma).
	var zi := 0
	for z in [3.0, -0.5, -5.5, -10.5, -15.5, -20.5, -25.5, -30.5]:
		var l := OmniLight3D.new()
		l.light_color = Color("ff2a1a")
		l.omni_range = 9.0
		l.omni_attenuation = 0.7
		l.position = Vector3(0, 2.9, z)
		# Duvarda dönen kırmızı çakar (yarım küre duvara yaslı: duvar yüzü x ±COR_W/2) ve pirinç kaidesi
		var sx := 1.0 if zi % 2 == 0 else -1.0
		zi += 1
		var wx: float = sx * Bureau.COR_W * 0.5
		var hy := 3.1
		if z > 0.0:      # Nihat'ın odası 6 m enli, 3 m yüksek: koridor ölçüsüyle tavanın içinde kalıyordu. Batı duvarında, saatin üstünde
			sx = -1.0
			wx = -Bureau.OFFICE_W * 0.5
			hy = 2.74
		# (odada kapkara bir daire gibi duruyordu: odanın lambası yalnız kendi katmanını aydınlatır)
		var b := Bureau.Esya.cakar(bureau, Vector3(wx, hy, z), -90.0 * sx, Bureau.BuroKisi.KATMAN | 1 if z > 0.0 else 1)
		l.visible = false
		bureau.add_child(l)
		_cakarlar.append([l, b])
	_mikrofon = Node3D.new()
	_mikrofon.name = "Mikrofon"
	bureau._desk_root.add_child(_mikrofon)
	_mikrofon.position = Vector3(0.2, 0.84, 0.34)
	Props.cyl(_mikrofon, 0.055, 0.03, Vector3(0, 0.015, 0), Color("22262a"), Vector3.ZERO, 14)
	Props.cyl(_mikrofon, 0.007, 0.3, Vector3(0, 0.165, -0.055), Color("9a9ea4"), Vector3(-20, 0, 0), 8)
	Props.cyl(_mikrofon, 0.024, 0.07, Vector3(0, 0.32, -0.125), Color("2c3034"), Vector3(-65, 0, 0), 12)
	var isik := Props.ball(_mikrofon, 0.012, Vector3(0, 0.036, 0.034), Color("ff3a2a"), Vector3.ONE, 8, 3.0)
	isik.name = "Isik"
	isik.visible = false


## 1453'ten kaçan tavuk: oyuncu odasında dosyayı alırken koridorda yerini alır (alarmda gözünün önünde beliriyordu)
func _tavuk_birak() -> void:
	var ch := Chicken.new()
	bureau.add_child(ch)
	ch.position = Vector3(0.4, 0, -6.0)
	ch.yard = Rect2(Vector2(-1.5, -31.0), Vector2(3.0, 26.0))
	Props.interactable(ch, "bchicken", Vector3(0.5, 0.6, 0.5), Vector3(0, 0.3, 0))


## "Fötr şapka, yelek, daktilo. Paket bu.": üçü de tezgâhta (yalnız şapka vardı)
## Büro yüklenirken kurulur, brifing bitince görünür (ağı örmek sözün ardında bir an takılma yapmasın)
var _paket: Node3D

func _paket_kur() -> void:
	_paket = Node3D.new()
	_paket.visible = false
	bureau.add_child(_paket)
	var y := bureau.fedora_node.position + Vector3(0, -0.005, 0)
	BuroKoridor.daktilo(_paket, y + Vector3(0.02, 0, 0.62), -PI / 2)
	var o := Ofis.new()
	var x := Transform3D(Basis(Vector3.UP, -PI / 2), y + Vector3(0.02, 0, -0.5))
	BuroKoridor.yelek(o, x, Color("5a4a3a"))
	o.kur(_paket)


## Garajda delil karartma: çay demlenirken Hikmet "ortalık dağınık" diye ipuçlarını süpürmeye gider. Önce tararsan
## ya da yanına varırsan (1.7 m) bırakır; varırsa ipucu kaybolur.
func _sabotage() -> void:
	if phase != "garage":
		return
	_sab_on = true
	# Süpürme, tarama anlatıldıktan sonra başlar: Nihat'ın "parlayan halkalar" açıklaması (D3_N_23) ~21. sn'de geliyor,
	# Hikmet 7. sn'de süpürmeye başlıyordu; yeni oyuncu ne olduğunu anlamadan bir ipucunu kaybediyordu
	while hud.chain_busy() and _sab_on:
		await get_tree().process_frame
	await _wait(7.0)
	for id in ["clue:shells", "clue:fez", "clue:tape"]:
		# Söz sürerken süpürmeye gitmez: görünmezlik ipucu 13,5. sn'ye kadar çalıyor, 7. sn'de atılan süpürme sözü ile
		# "Delile gidiyor" uyarısı sırada bayatlayıp siliniyor, ilk ipucu habersiz gidiyordu. Oyuncu o ipucuna uyup görünmez olursa
		# Hikmet'in şaşırması ve kendi kendine planı da (her biri bir kez) biter: 10 sn'lik sınır onların ortasında doluyor,
		# Hikmet konuşa konuşa süpürüyordu. Sınır yalnız öbür sözleri sayar (art arda atılan sözlerle süpürme ertelenmesin)
		var soz := 0.0
		while _sab_on and (_busy or _yorumda or _perde_soz > 0 or (hud.street_busy() and soz < 20.0)):
			await get_tree().process_frame
			if not _busy and not _yorumda and _perde_soz == 0 and not get_tree().paused:
				soz += get_process_delta_time()
		if not _sab_on:
			return
		if _clues.has(id) or _lost.has(id):
			continue
		var node: Node3D = _clue_nodes[id]
		var to := node.global_position + (hikmet.global_position - node.global_position).normalized() * 0.5
		to.y = 0.0
		_sab_target = id
		_sab_uyari_t = -1.0
		garage.occupied = id == "clue:fez"
		var dir := to - hikmet.global_position
		hud.bark("SPK_HIKMET", "D3_H_SWEEP_" + str(randi() % 3 + 1), 3.0)
		_sab_uyar(id)
		_supurge_al()
		_sab_tw = _walk_hikmet(to, maxf(1.5, dir.length() / 0.9))
		await _sab_yol()
		if not _sab_on:
			return
		if _sab_target != id:
			# Yakalandı: tezgâha döndü, çay bahanesi sürer (dönmeden ikinci ipucuna yürüyor, yakalama beklemesi dolmadığı
			# için o süpürme durdurulamıyordu)
			await _wait(5.0)
			continue
		# Süpürür: ipucuna döner, eğilir, eliyle süpürür; ipucu ayağının dibine kayar
		hikmet.face_toward(node.global_position)
		hikmet.set_activity("sweep")
		if is_instance_valid(_supurge):
			_supurge.remove_meta("tool_frozen")
		var slide := node.global_position.lerp(Vector3(hikmet.global_position.x, node.global_position.y, hikmet.global_position.z), 0.5)
		# Dört vuruş; "Delile gidiyor" uyarısı en az bir saniyedir duyulmuyorsa sürer: ipucu habersiz gitmez (İngilizcede süpürme sözü
		# 3,9 sn, yol ve dört vuruş 3,96 sn: uyarı ancak ipucu giderken başlıyordu)
		var k := 0
		while k < 4 or (_sab_uyari_t < 1.0 and not _busy):
			if not _sab_on or _sab_target != id or _clues.has(id):
				break
			Audio.sfx("paper_tear", -16.0, 0.6 + mini(k, 5) * 0.1)
			k += 1
			var st := create_tween()
			st.tween_property(node, "global_position", node.global_position.lerp(slide, 0.3), 0.5)
			await _wait(0.6)
		if not _sab_on:
			return
		if _sab_target != id:
			await _sab_yol()
			await _wait(5.0)
			continue
		if not _clues.has(id) and not _busy:
			_lost[id] = true
			_supurme_bitti()
			_sab_target = ""      # ipucu gitti: bundan sonra yanına varmak "yakalamak" sayılmaz
			node.visible = false
			for c in node.get_children():
				if c is StaticBody3D:
					c.queue_free()
			# Son ipucuysa iz hemen bağlanır (sorgu ch3_trace'i okumadan önce) ve Hikmet tezgâha döner
			var son := _clues.size() + _lost.size() == 3
			var yeter := son and _partial_trace()
			if son:
				_sab_stop(true)
				player.tarayici_ac(false)
			# Uyarının sesi bitsin: o sürerken atılan "tertemiz oldu", ardındaki repliğe yol verip sırada bayatlıyor, hiç duyulmuyordu
			_kayip_soz = true
			while phase == "garage" and (get_tree().paused or hud._voice.playing):      # menüde duran ses bitmiş sayılmaz
				await get_tree().process_frame
			if phase == "garage":
				hud.bark("SPK_HIKMET", "D3_H_SWEPT", 3.0)
				await _n("D3_N_CLUE_LOST")
			_kayip_soz = false
			if phase != "garage" or not (son or _sab_on):
				return      # bu sırada sorgu başladı ya da oyuncu izi tamamladı
			_trace_objective()
			if son:
				if yeter:
					await _n("D3_N_TRACE_PARTIAL")
					if phase != "garage":
						return
				hud.set_objective(tr("UI_OBJ3_HIKMET"), hud.spot("hikmet"), 0.9)
				return
		_sab_target = ""
		garage.occupied = false
		# Ocağa döner, bir süre çay bahanesi
		_hikmet_eve(1.6)
		await _sab_yol()
		if not _sab_on:
			return
		await _wait(5.0)


## Nihat'ın uyarısı, Hikmet'in süpürme sözünün sesi bitince. O arada Hikmet yakalandıysa söylenmez ("Ben mi? Süpürmüyordum"un
## önünde bayat bir "Delile gidiyor" çalıyordu).
func _sab_uyar(id: String) -> void:
	while (get_tree().paused or hud._voice.playing or hud.line_open) and _sab_target == id:
		await get_tree().process_frame
	if _sab_target == id and phase == "garage":
		_sab_uyari_t = 0.0
		hud.bark("SPK_NIHAT", "D3_N_SWEEP_WARN", 3.0)


## Süpürme yürüyüşü bitene ya da ölene dek bekler (öldürülen tween finished yaymaz: _sab_caught ve _sab_stop kill eder)
func _sab_yol() -> void:
	while _sab_tw and _sab_tw.is_valid() and _sab_tw.is_running():
		await get_tree().process_frame


## "Bir süpüreyim şurayı": süpürge elinde gider, ipucunun üstünde süpürür (boş elle dikilip duruyordu, ipucu kendi kayıyordu)
var _supurge: Node3D

func _supurge_al() -> void:
	if not is_instance_valid(_supurge):
		_supurge = Items.attach_tool(hikmet, "broom", {"phase": 0.0, "frozen": true, "aim": Vector3(0.06, 0.02, 0.62)})


func _supurge_birak() -> void:
	hikmet.set_activity("")
	if is_instance_valid(_supurge):
		_supurge.queue_free()
	_supurge = null


func _supurme_bitti() -> void:
	hikmet.set_activity("")
	if is_instance_valid(_supurge):
		_supurge.set_meta("tool_frozen", true)      # elde, yolda sallanmaz


## Hikmet tezgâha döner, varınca oyuncuya bakar. Yürüyüş _sab_tw'dedir: sorgu başlarsa _sab_stop onu da durdurur.
func _hikmet_eve(sure: float) -> void:
	_supurme_bitti()
	_sab_tw = _walk_hikmet(Vector3(-2.7, 0, -0.9), sure)
	_sab_tw.finished.connect(_supurge_birak)
	_sab_tw.finished.connect(_hikmet_bak)


func _sab_caught() -> void:
	if _sab_cd > 0.0:
		return
	_sab_cd = 6.0
	_sab_target = ""
	garage.occupied = false
	if _sab_tw and _sab_tw.is_valid():
		_sab_tw.kill()
	hikmet.look_target = player
	hikmet.emote("surprise")
	hud.bark("SPK_HIKMET", "D3_H_SWEEP_CAUGHT", 3.5)
	_add_loyalty(2)
	_hikmet_eve(1.4)


## eve: iz bitti, Hikmet kaldığı yerden tezgâha döner (sorgu başlıyorsa değil: yolunu çay servisi belirler)
func _sab_stop(eve := false) -> void:
	if garage:
		garage.occupied = false
	var disarida := _sab_on and hikmet != null and hikmet.global_position.distance_to(Vector3(-2.7, 0, -0.9)) > 0.3
	_sab_on = false
	_sab_target = ""
	if _sab_tw and _sab_tw.is_valid():
		_sab_tw.kill()
	if eve and disarida:
		_hikmet_eve(1.6)
	elif hikmet != null:
		_supurge_birak()


## Kol/el ekibi (kör tur a1/a2: "sol el sandıktaki tepsinin içine giriyor"): Hikmet telsize atılırken sandığın 17 cm yakınına
## yürüyor, eli sandıktan 11 cm taşan tepsinin içinden geçiyordu. Çayı bıraktığı yerden telsiz zaten kol eriminde (0,73 m): telsize
## döner ve olduğu yerden üstüne eğilir. Telsiz de Tolga'nınkinin eşi (onaylı model; düz kutuydu). GDERI_K43TELSIZ0=1: eskisi
static var K43_TELSIZ := FX3E_TEPSI and not OS.has_environment("GDERI_K43TELSIZ0")

static func telsiz_kur() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.08, 0.14, 0.04), Vector3(0, 0.07, 0), Color("2a2a2a"))
	Props.cyl(n, 0.006, 0.18, Vector3(0.025, 0.22, 0), Color("444444"), Vector3.ZERO, 4)
	Props.ball(n, 0.015, Vector3(-0.02, 0.12, 0.022), Color("ff3a2a"), Vector3.ONE, 5, 2.0)
	if K43_TELSIZ:
		EsyaModel.degistir(n, "esya_telsiz_kumanda2", {"e": [Vector3(-1, 0, 0), Vector3(0, 0, 1)], "k": Vector3(0, 1, 0),
			"kutu": AABB(Vector3(-0.04, 0.0, -0.02), Vector3(0.08, 0.24, 0.04))})
	return n


func _telsiz_koy() -> void:
	if _radio == null:
		_radio = telsiz_kur()
		add_child(_radio)
		_radio.position = TEA_TABLE + Vector3(0.18, masa_y(), -0.12)
		if FXE_MASA and is_instance_valid(_masa):
			# Sandığın oyuncu tarafındaki üst tahtasında durur, yüzü oyuncuya (tahta üstü 0,670; eskisi kenar pervazının dışında,
			# 4 cm havadaydı). Sandığın +Z'si Hikmet'e bakar
			var ust := Transform3D(Basis(Vector3.UP, _masa.rotation.y), TEA_TABLE)
			_radio.position = ust * Vector3(-0.1, masa_y() - 0.05, -0.085)
			_radio.rotation.y = _masa.rotation.y + PI


## Sorgunun ortasında tezgâhtaki Telsiz-Kumanda cızırdar: 1453'ten Tolga. Hikmet "radyo tiyatrosu" diye atlar.
## Telsizi al → itiraf kendiliğinden gelir. Duymamış gibi yap → İkna +10, Sadakat −5, yalan sahnesi sürer.
func _radio_interrupt() -> bool:
	_telsiz_koy()
	Audio.sfx("radio_static", -6.0)
	var shake := create_tween()
	for k in 6:
		shake.tween_property(_radio, "rotation:z", 0.12 * (1 if k % 2 == 0 else -1), 0.05)
	shake.tween_property(_radio, "rotation:z", 0.0, 0.05)
	# Dönüm anı kadrajda: ses gelince bakış telsize iner (yüzde kilitliydi, telsiz altyazı kutusunun arkasındaydı). Seçime dek
	# orada kalır: Hikmet'in telsize kapanan eli de, eğilen yüzü de görünür
	player.set_meta("bakis_tut", true)
	await _yavas_bak(_telsiz_bakisi(), 0.45)
	# Tolga o an nerede: kıyıda yakalandıysa herkes ona bakıyor; gizlice çıktıysa tezgâh altında, zincirdeyse Haliç'te
	var o2 := str(GameState.chapter_outcomes.get(2, "2.1"))
	await hud.say("SPK_TOLGA", {"2.2": "D3_T_RADIO_1_HIDE", "2.3": "D3_T_RADIO_1_CHAIN"}.get(o2, "D3_T_RADIO_1"))
	# Hikmet telsize atılır
	# Masanın kenarına girmeden, telsizin karşı yanına
	if K43_TELSIZ:
		hikmet.look_target = null
		hikmet.face_toward(_radio.global_position)
		await get_tree().create_timer(0.3, false).timeout
	else:
		var lunge := _walk_hikmet(Vector3(_radio.global_position.x - 0.6, 0.0, _radio.global_position.z + 0.15), 0.6 if HIK_ATIL else 0.35, HIK_ATIL)
		await lunge.finished
		if HIK_ATIL:
			await get_tree().create_timer(0.15, false).timeout
	hikmet.face_toward(_radio.global_position)
	var birak := [false]
	_telsize_kapan(birak)
	await _wait(0.3)
	await _h("D3_H_RADIO_2")
	var pick := 0 if GameState.autotest_variant == "radio" else 1
	var c := await hud.choose(["UI_CH3_RADIO_GRAB", "UI_CH3_RADIO_IGNORE"], 6.0, pick)
	birak[0] = true
	player.remove_meta("bakis_tut")
	if c == 0:
		await _wait(0.35)      # Hikmet elini çeker
		hikmet.look_target = player
		# Nihat uzanır, telsizi alır: telsiz sol elinde kulağına yakın durur, sonra masaya geri konur
		await player.reach_grab(_radio.global_position + Vector3(0, 0.08, 0))
		var radio_home := _radio.global_transform
		_radio.reparent(player.free_hand, false)
		_radio.position = Vector3(-0.02, -0.12, -0.06)
		_radio.rotation = Vector3.ZERO
		player._grab_local = Vector3(-0.2, -0.08, -0.38)
		await _yavas_bak(hikmet.global_position + Vector3(0, 1.35, 0), 0.4)
		await _n("D3_N_RADIO_GRAB")
		Audio.sfx("radio_beep", -8.0)
		await hud.say("SPK_TOLGA", "D3_T_RADIO_3")
		Audio.sfx("radio_static", -10.0, 0.7)
		await _h("D3_H_RADIO_4")
		_radio.reparent(self, false)
		_radio.global_transform = radio_home
		player.release_grab()
		player.face(hikmet.global_position + Vector3(0, 1.35, 0))
		GameState.flags["ch3_radio"] = true
		return true
	_set_persuade(_persuade + 10)
	_add_loyalty(-5)
	hikmet.look_target = player
	await _yavas_bak(hikmet.global_position + Vector3(0, 1.35, 0), 0.45)
	await _n("D3_N_RADIO_IGNORE")
	return false


## Telsiz altyazı kutusunun üstünde, Hikmet'in yüzü kadrajın üstünde kalacak bakış: telsizin 12° yukarısı
func _telsiz_bakisi() -> Vector3:
	var goz := player.global_position + Vector3(0, player.eye_height, 0)
	var f := _radio.global_position + Vector3(0, 0.12, 0) - goz
	var yatay := Vector2(f.x, f.z).length()
	return goz + Vector3(f.x, tan(atan2(f.y, yatay) + deg_to_rad(12.0)) * yatay, f.z)


## "(Telsize atılır)": Hikmet telsizin üstüne eğilir, tepsiden uzak elini üstüne kapar; birak[0] olana dek öyle kalır
const ATILMA := 0.64      # gövdenin öne eğimi: 0,44'te el telsize 20 cm kala duruyordu
func _telsize_kapan(birak: Array) -> void:
	var r: Rig = hikmet.rig
	if r == null or GameState.autotest:
		hikmet.emote("lean")
		return
	r.lock += 2      # biri eğilen gövdenin (emote_govde), biri kolun: tek kilitte kollar boşta sayılıyor, el belinde kalıyordu
	r.emote_govde += 1
	var b0 := [r.body.position.y, r.govde_gecikme(), r.leg_l.rotation, r.leg_r.rotation, r.knee_l.rotation.x, r.knee_r.rotation.x]
	# Tepsiden uzak el (çayların içinden geçmez); bebeğin kolu da hedefte (Stage.reach gibi)
	var ust := _radio.global_position + Vector3(0, 0.15, 0)
	var cay: Vector3 = (_tea[0] as Node3D).global_position if not _tea.is_empty() and is_instance_valid(_tea[0]) else ust
	var sol := r.arm_l.global_position.distance_to(cay) > r.arm_r.global_position.distance_to(cay)
	var kol := r.arm_l if sol else r.arm_r
	var dir := r.elbow_l if sol else r.elbow_r
	var k0 := [kol.rotation, dir.rotation]
	hikmet._uzan_sol = sol
	hikmet._uzan_hedef = ust
	var kutup := Vector3.DOWN + hikmet.global_basis.x * (-0.6 if sol else 0.6)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(w: float) -> void:
		r._egil_poz(w, ATILMA, b0, true)
		Rig.reach(kol, dir, ust, kutup)
		kol.rotation = (k0[0] as Vector3).lerp(kol.rotation, w)
		dir.rotation = (k0[1] as Vector3).lerp(dir.rotation, w), 0.0, 1.0, 0.32)
	tw.tween_property(hikmet, "_uzan_w", 1.0, 0.28)
	await tw.finished
	while not birak[0]:
		await get_tree().process_frame
	var tg := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tg.tween_property(hikmet, "_uzan_w", 0.0, 0.3)
	tg.tween_method(r._egil_poz.bind(ATILMA, b0, false), 1.0, 0.0, 0.4)
	tg.tween_property(kol, "rotation", k0[0], 0.35)
	tg.tween_property(dir, "rotation", k0[1], 0.35)
	await tg.finished
	hikmet._uzan_w = 0.0
	r.lock = maxi(0, r.lock - 2)
	r.emote_govde -= 1


## Yalan anı: kamera Hikmet'e yaklaşır, bıyığı titrer, kalp atışı.
func _lie_zoom(on: bool) -> void:
	if GameState.autotest or player.camera == null:
		return
	# Oyuncunun görüş açısı ayarı (varsayılan 72; yakınlaşma onun 42/72'si): sabit 75'e dönüp bölüm sonuna dek öyle kalıyordu
	var ayar := float(GameState.settings.get("fov", 72.0))
	var tw := create_tween()
	tw.tween_property(player.camera, "fov", ayar * 42.0 / 72.0 if on else ayar, 0.6 if on else 0.4).set_trans(Tween.TRANS_SINE)
	if on:
		for k in 3:
			get_tree().create_timer(0.35 * k, false).timeout.connect(func(): Audio.sfx("timer_tick", -6.0, 0.7))
		var wob := create_tween()
		for k in 8:
			wob.tween_property(hikmet, "rotation:z", 0.04 * (1 if k % 2 == 0 else -1), 0.07)
		wob.tween_property(hikmet, "rotation:z", 0.0, 0.07)
		await tw.finished


## 3.4'ün son sözü: Nihat gitti, ekran bir daha açılır; Hikmet telsize eğilmiş, yalnız (kapkara ekranda fısıldıyordu).
## Kamera odadan bakar; bölüm sonu kararmayı kendisi yapar
func _fisilti_kadraji() -> void:
	if GameState.autotest or not is_instance_valid(_radio):
		return
	player.visible = false
	hikmet.look_target = null
	var on := _radio.global_position - hikmet.global_position
	on.y = 0.0
	if on.length() > 0.7:      # karanlıkta telsizin başına gelir: masanın önünde durur
		var g := hikmet.global_position + Vector3(0, 0.45, 0)
		var m := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g, g + on, 1))
		var yol: float = on.length() - 0.5 if m.is_empty() else g.distance_to(m["position"]) - 0.3
		hikmet.global_position += on.normalized() * maxf(yol, 0.0)
	hikmet.face_toward(_radio.global_position)
	var bas := hikmet.global_position + Vector3(0, 1.45, 0)
	on = on.normalized() if on.length() > 0.05 else hikmet.global_basis.z
	var yer := bas + on * 1.7
	var acik := -1.0
	for a: float in [50.0, -50.0, 75.0, -75.0, 30.0, -30.0]:      # önü en açık yan
		var q := bas + on.rotated(Vector3.UP, deg_to_rad(a)) * 1.9 + Vector3(0, 0.1, 0)
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(bas, q, 1))
		var u: float = 1.9 if h.is_empty() else bas.distance_to(h["position"]) - 0.25
		if u > acik + 0.05:
			acik = u
			yer = bas + (q - bas).normalized() * u
	var kam := Camera3D.new()
	garage.add_child(kam)
	kam.fov = 50.0
	kam.global_position = yer
	kam.look_at(bas.lerp(_radio.global_position, 0.25))
	kam.current = true
	_telsiz_elde()
	await _wait(0.9)
	await hud.fade_to(0.0, 0.6)


## Telsiz Hikmet'in elinde, ağzının önünde: "(Telsize, fısıltıyla)" derken telsiz sandıkta duruyor, o boş elini sallıyordu
func _telsiz_elde() -> void:
	var r: Rig = hikmet.rig
	if r == null or r.arm_r == null or r.elbow_r == null:
		return
	_radio.visible = false
	var n := Node3D.new()
	var t := telsiz_kur()
	n.add_child(t)
	t.rotation.z = PI      # anten başparmak yanından yukarı çıkar (baş aşağı tutuyordu)
	t.position = Vector3(0, 0.07, 0)
	r.hold_item(n, false, false)
	r.lock += 2      # fısıldarken el kol oynatmaz (bir kilidi tutulan eşya düşüyor): konuşma jesti telsizi ağzından çekiyor, öbür kolu havaya kaldırıyordu. Bölümün son sahnesi, bırakılmaz
	var sayac := Node3D.new()      # GDeri tuttuğunu dirseğin çocuk sayısı değişince arar (tepsiden kalan sayıyla aynı olmasın)
	sayac.set_meta("not_held", true)
	r.elbow_r.add_child(sayac)
	if is_instance_valid(r._held):
		r._held.set_meta("esya_tur", "sise")      # yumruk gövdesini sarar (1'deki kumanda gibi)
	await _wait(0.4)
	hikmet.set_meta("jestsiz", true)      # "(Telsize, fısıltıyla)" notu öbür elini başının üstüne kaldırıyordu
	r.arm_l.rotation = Vector3(0, 0, -r.arm_rest_z)      # öbür kol yanında (son sözün jestinde, ileri uzanmış kalıyordu)
	r.elbow_l.rotation = Vector3(-0.25, 0, 0)
	r.arm_r.rotation = Vector3(-1.05, 0, -0.3)      # eli çenesinde ("think" tepkisinin ölçülü kolu): telsiz ağzının önünde. Ekran karanlıkken kurulur
	r.elbow_r.rotation = Vector3(-2.05, 0, 0)


## El koyarken ya da mühürlerken makine direnir: kendi kendine döner, girdap açılır, 1453'ten bir tavuk ve bir ok
## fırlar. Nihat mührü (E) basılı tutarak basar.
func _machine_resists(seize := false) -> void:
	garage.alarm = true
	garage.spin = 7.0
	Audio.sfx("machine_spin", -4.0)
	_yavas_bak(Garage.PLATFORM_POS + Vector3(0, 1.3, 0), 0.5)      # olan makinede: bakış Hikmet'in yüzünde kalıyordu
	var pt := create_tween()
	pt.tween_property(garage, "portal", 0.85, 0.8)
	player.shake(0.4)
	await _wait(0.8)
	var core := Garage.PLATFORM_POS + Vector3(0, 1.3, 0)
	# Ok: girdaptan çıkar, arka duvara saplanır
	var arrow := MeshInstance3D.new()      # oyunun kendi oku (tüysüz bir çubuktu)
	arrow.mesh = Assault.arrow_mesh()
	arrow.material_override = Scenery._vc_mat()
	add_child(arrow)
	arrow.global_position = core
	var hit := Vector3(2.6, 1.7, 2.95)
	arrow.look_at_from_position(core, hit, Vector3.UP)
	arrow.rotate_object_local(Vector3.UP, PI)
	Audio.sfx("ok_gec", 0.5, 1.14)
	var at := create_tween()
	at.tween_property(arrow, "global_position", hit - (hit - core).normalized() * 0.3, 0.25)
	at.tween_callback(func(): Audio.sfx("kick_metal", -8.0, 1.6))
	# Tavuk: girdaptan fırlar, garajda kaçışır
	var ch := Chicken.new()
	add_child(ch)
	ch.global_position = core
	ch.flapping = true
	var ct := create_tween()
	ct.tween_property(ch, "global_position", Vector3(-1.4, 0.0, 1.8), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ct.tween_callback(func():
		ch.yard = Rect2(Vector2(-3.4, -0.2), Vector2(4.5, 2.6))
		Audio.sfx("chicken", -4.0))
	await _n("D3_N_RESIST_SEIZE" if seize else "D3_N_RESIST")
	# Mührü basılı tut
	if not GameState.autotest:
		# Mührü oyuncu basar: on saniye sonra kendiliğinden basılıyordu. Basmadıkça makine sarsılır, sesi yükselir
		var held := 0.0
		var hatirlat := hud.hatirlatici(func() -> void:
			Audio.sfx("machine_spin", -7.0, 1.15)
			player.shake(0.3), 6.0)
		while held < 1.6:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			var dt := get_process_delta_time()
			if Input.is_action_pressed("interact"):
				held += dt
				player.shake(0.05)
			else:
				held = maxf(0.0, held - dt * 0.5)
			hatirlat.call()
			hud.set_prompt(GameState.tr_pad("UI_CH3_HOLD_SEIZE" if seize else "UI_CH3_HOLD_STAMP"))
			hud.set_red_progress(held / 1.6, " ")
		hud.set_red_progress(0.0)
		hud.set_prompt("")
	Audio.sfx("stamp", 0.0)
	player.shake(0.5)
	var off := create_tween()
	off.tween_property(garage, "portal", 0.0, 0.5)
	garage.alarm = false
	garage.spin = 0.3
	await _h("D3_H_RESIST")


## Nihat uçarken görüldü: Hikmet görürse şaşırır, sorguda İkna +10 (uçan memura yalan zor).
func _on_witnessed(node: Node3D) -> void:
	if node == hikmet and _sab_tw and _sab_tw.is_valid() and _sab_tw.is_running():
		hikmet.look_target = null      # yolda: oyuncuya dönüp yan yan yürümesin (varınca _hikmet_bak)
	if node == hikmet and not _hikmet_saw_fly and phase == "garage":
		_hikmet_saw_fly = true
		hikmet.emote("surprise")
		hud.bark("SPK_HIKMET", "D3_H_SAW_FLY", 4.0)


## Görünmez Nihat, Hikmet'in yanına sokuldu: Hikmet kendi kendine plan yapar; yalan önceden duyulur.
## Hikmet'in gözü önünde görünmez olunca: denetçi bir anda yok olmuştur (görünmezlik hissedilsin).
var _veil_seen := false


func _on_veil(on: bool) -> void:
	if not on or _veil_seen or phase != "garage" or hikmet == null or _busy:
		return
	if hikmet.global_position.distance_to(player.global_position) > 9.0:
		return
	_veil_seen = true
	hikmet.emote("lean")      # (Çaydanlığı bırakır)
	Audio.sfx("kap", -8.5, 0.96)
	_perde_soz += 1
	if await _perde_sirasi():
		await hud.bark("SPK_HIKMET", "D3_H_VANISH", 4.0)
	else:
		_veil_seen = false      # söylenemeden perde indi: sonraki görünmezlikte şaşırır
	_perde_soz -= 1


## Görünmezliğin sözü sırasını bekler. Hemen atılırsa, görünmezlik ipucu (9 sn) sürerken Q'ya basan oyuncuda sırada bayatlayıp
## siliniyordu: plan duyulmadan Nihat "Kurutma makinesi. Not ettim." diyor, sorguda da duyulmamış söz kanıt sayılıyordu.
## Döner: sıra geldi ve Nihat hâlâ görünmez (perde indiyse "Nereye gitti bu adam?" denmez)
func _perde_sirasi() -> bool:
	while phase == "garage" and _gorunmez() and (hud.street_busy() or _busy or _sab_target != "" or _kayip_soz):
		await get_tree().process_frame
	return phase == "garage" and _gorunmez()


func _on_eavesdrop(node: Node3D) -> void:
	if node != hikmet or phase != "garage" or _eaves:
		return
	_perde_soz += 1
	if await _perde_sirasi() and hikmet.global_position.distance_to(player.global_position) < 4.5:
		_eaves = true
		await hud.bark("SPK_HIKMET", "D3_H_EAVES", 6.5)
		if phase == "garage":
			await hud.bark("SPK_NIHAT", "D3_N_EAVES", 3.5)
	else:
		player.powers._near.erase(hikmet.get_instance_id())      # duyulmadı: yeniden sokulunca söylenir
	_perde_soz -= 1


## Hologramın etkileşim alanını kapatır (hologram Hikmet'e "konuş" denmesin).
func _no_interact(node: Node) -> void:
	for c in node.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 0
		_no_interact(c)


## İtirafın ardından 7/c: oyuncu serbest, sözü edilen makineye yürür; Hikmet de ona döner (42 sn tek kadrajda dinleniyordu).
## Karar için ikisi yine masanın iki yanındadır. Güçler bu arada kapalı: sorgu sürüyor.
func _rule_7c() -> void:
	hikmet.look_target = null
	hikmet.set_meta("no_turn", true)
	_makineye_don()
	hud.set_objective(tr("UI_OBJ3_7C"), Garage.PLATFORM_POS, 1.5)
	_7c_bak = true
	_makineye_vardi()
	await _otur_dinle([["SPK_NIHAT", "D3_N_7C_1"], ["SPK_NIHAT", "D3_N_7C_2"], ["SPK_HIKMET", "D3_H_7C"], ["SPK_NIHAT", "D3_N_7C_3"]])
	_7c_bak = false
	hud.set_objective("")
	hikmet.remove_meta("no_turn")
	hikmet.look_target = player
	await _sorgu_yerine()
	await _yavas_bak(hikmet.global_position + Vector3(0, 1.35, 0), 0.35)


## Sorgudaki uzun söz (itiraf, yönetmelik) serbestken dinlenir: garajda gezilir, Hikmet'ten uzaklaşanı söz bekler. Güçler kapalı
## (sorgu sürüyor); biterken oyuncu yine donuktur. Çay yolunda bardaktan sonra 50 sn kıpırdamadan dinleniyordu.
func _otur_dinle(satirlar: Array) -> void:
	var guc := [false, false]
	if player.powers:
		guc = [player.powers.can_fly, player.powers.can_cloak]
		player.powers.can_fly = false
		player.powers.can_cloak = false
	if hud._hedef_ham == "":
		_dinle_hedefi()
	await YururSoz.oyna(hud, player, satirlar, hikmet, 5.5)
	hud.set_objective("")
	player.frozen = true
	player.velocity = Vector3.ZERO
	if player.powers:
		player.powers.can_fly = guc[0]
		player.powers.can_cloak = guc[1]


## Sorgunun sözleri de serbestken dinlenir (ilk cevaptan telsize dek 20 sn donuktu); gezinen, seçimden önce masaya döner
func _sorgu_sozu(satirlar: Array) -> void:
	await _otur_dinle(satirlar)
	await _sorgu_yerine()
	await _yavas_bak(hikmet.global_position + Vector3(0, 1.35, 0), 0.35)


func _dinle_hedefi() -> void:
	hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr("SPK_HIKMET"), hikmet, 1.9)


var _7c_bak := false

## "Makineye bak": iş bakmaktır. Yakında durmak yetiyordu (sorgu yeri makineye 2 m: hedef 0,4 sn'de siliniyordu). Oyuncu makineye
## bakınca halkaları hızlanır, çekirdeği parlar; bir saniye bakınca hedef düşer. Yakından makine geniş görünür: neresine baksa sayılır.
func _makineye_vardi() -> void:
	var bakti := 0.0
	var sesli := false
	var sakin := garage.spin
	while _7c_bak and is_inside_tree() and is_instance_valid(garage):
		await get_tree().process_frame
		if get_tree().paused or player.camera == null:
			continue
		var dt := get_process_delta_time()
		var fark := Garage.PLATFORM_POS + Vector3(0, 1.3, 0) - player.camera.global_position
		var genis := clampf(atan(0.9 / maxf(fark.length(), 0.1)), deg_to_rad(18.0), deg_to_rad(50.0))
		var goruyor := fark.length() < 4.5 and (-player.camera.global_basis.z).angle_to(fark.normalized()) < genis
		garage.spin = move_toward(garage.spin, 5.0 if goruyor or bakti >= 1.0 else sakin, dt * 5.0)
		if goruyor and not sesli:
			sesli = true
			Audio.sfx("machine_spin", -14.0, 0.8)
		if bakti < 1.0 and goruyor:
			bakti += dt
			if bakti >= 1.0:
				_dinle_hedefi()
	if is_instance_valid(garage):
		garage.create_tween().tween_property(garage, "spin", sakin, 0.8)


func _makineye_don() -> void:
	var f := Garage.PLATFORM_POS - hikmet.global_position
	var y0 := hikmet.rotation.y
	create_tween().tween_property(hikmet, "rotation:y", y0 + wrapf(atan2(f.x, f.z) - y0, -PI, PI), 0.6).set_trans(Tween.TRANS_SINE)


## 3.1: makineye "EL KONULDU" etiketi, parlayıp Büro deposuna ışınlanır.
func _confiscate_fx() -> void:
	var m := garage.get_node("Zamanator") as Node3D
	await _yavas_bak(Garage.PLATFORM_POS + Vector3(0, 1.3, 0), 0.4)
	garage.muhurle(tr("UI_CH3_TAG_CONFISCATED"))      # bant ve künye makineye bağlı (yazı önünde havada asılıydı)
	Audio.sfx("bant", -2.0, 0.93)
	await _wait(1.1)
	(_clue_nodes["clue:fez"] as Node3D).visible = false      # platformun üstündeki iz de onunla gider (yerden 13 cm yukarıda asılı kalıyordu)
	var tw := create_tween()
	tw.tween_property(garage.machine_light, "light_energy", 12.0, 0.5)
	tw.parallel().tween_property(m, "scale", Vector3(0.01, 1.4, 0.01), 0.6).set_ease(Tween.EASE_IN)
	await tw.finished
	m.visible = false
	garage.panel_node.visible = false
	garage.machine_light.light_energy = 0.0
	Audio.sfx("atla", -6.0)      # makine sessizce yok oluyordu
	player.shake(0.6)
	GameState.flags["machine"] = "confiscated"


func _card_model() -> Node3D:
	var c := Handover.card_model("buro")
	add_child(c)
	return c


## 3.2: halkalara çapraz kırmızı "MÜHÜRLÜDÜR" bantları (Garage.muhurle).
func _seal_fx() -> void:
	await _yavas_bak(Garage.PLATFORM_POS + Vector3(0, 1.3, 0), 0.4)
	garage.muhurle(tr("UI_CH3_TAG_SEALED"))
	Audio.sfx("muhur", -4.0)      # mühür şeridi vurulur
	player.shake(0.3)
	GameState.flags["machine"] = "sealed"
	await _wait(0.5)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	hud.meters.set_persuade(-1)
	var rel: int = {"3.1": -2, "3.2": -1, "3.3": 0, "3.4": 0, "3.5": 1}[_outcome]
	GameState.flags["hn_rel"] = rel
	if not GameState.flags.has("machine"):
		GameState.flags["machine"] = "free"
	if _outcome == "3.3":      # kartvizit yalnız 3.3'te bırakılır (3.5'te Hikmet zaten her şeyi anlattı)
		GameState.flags["nihat_card"] = true
	GameState.set_outcome(3, _outcome)
	# Nihat raporunu daktiloya geçer
	await hud.fade_to(1.0, 0.8)
	var report_key := "UI_CH3_REPORT_" + _outcome.replace(".", "_")
	if _outcome == "3.4" and _approach == "kind":
		report_key += "_KIND"
	var report := tr(report_key)
	await hud.card([[tr("UI_CH3_REPORT_HEAD"), 26, Color("f2e6c9")], [report, 20, Color(1, 1, 1, 0.85)]], 3.2)
	hud.clear_card()
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=3 -> 4 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter4.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter4.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW3_TITLE")
	c.nodes = [
		{"id": "brief", "key": "FLOW3_BRIEF", "pos": Vector2(0.5, 0.16)},
		{"id": "depot", "key": "FLOW3_DEPOT", "pos": Vector2(0.5, 0.25)},
		{"id": "trace", "key": "FLOW3_TRACE", "pos": Vector2(0.36, 0.35)},
		{"id": "skip", "key": "FLOW3_SKIP", "pos": Vector2(0.64, 0.35)},
		{"id": "interro", "key": "FLOW3_INTERRO", "pos": Vector2(0.5, 0.45)},
		{"id": "rule", "key": "FLOW3_RULE", "pos": Vector2(0.3, 0.55)},
		{"id": "kind", "key": "FLOW3_KIND", "pos": Vector2(0.7, 0.55)},
		{"id": "3.1", "key": "FLOW_3_1", "pos": Vector2(0.1, 0.68), "outcome": true},
		{"id": "3.2", "key": "FLOW_3_2", "pos": Vector2(0.3, 0.68), "outcome": true},
		{"id": "3.4", "key": "FLOW_3_4", "pos": Vector2(0.5, 0.68), "outcome": true},
		{"id": "3.3", "key": "FLOW_3_3", "pos": Vector2(0.7, 0.68), "outcome": true},
		{"id": "3.5", "key": "FLOW_3_5", "pos": Vector2(0.9, 0.68), "outcome": true},
	]
	c.edges = [["brief", "depot"], ["depot", "trace"], ["depot", "skip"], ["trace", "interro"], ["skip", "interro"],
		["interro", "rule"], ["interro", "kind"], ["interro", "3.5"],
		["rule", "3.1"], ["rule", "3.2"], ["rule", "3.4"], ["kind", "3.3"], ["kind", "3.2"], ["kind", "3.4"]]
	if _approach == "kind":
		for node in c.nodes:
			if node["id"] == "3.4":
				node["key"] = "FLOW_3_4_KIND"
	for id in ["brief", "depot", "interro"]:
		c.taken[id] = true
	c.taken["trace" if GameState.flags.get("ch3_trace", false) else "skip"] = true
	if _approach in ["rule", "kind"]:
		c.taken[_approach] = true
	c.taken[_outcome] = true
	for id in ["3.1", "3.2", "3.3", "3.4", "3.5"]:
		if GameState.has_seen(id):
			c.seen[id] = true
	var rel: int = GameState.flags.get("hn_rel", 0)
	c.footer_lines = [
		tr("UI_FLOW3_STATS") % [int(_loyalty()), tr(REL_NAMES[rel]), int(GameState.flags.get("buro_baskisi", 0))],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW3_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	var p := ""
	if _sapka_bekle and id == "sapka":
		p = tr("UI_PROMPT3_HAT")
	elif not _busy and phase in ["office", "bureau", "garage"]:
		if id == "file" and not _done.has("file"):
			p = tr("UI_PROMPT3_FILE")
		elif id == "mufide" and not _saniye_soyler and _done.has("file") and (not _done.has("mufide") or not _seconds_told):
			p = tr("UI_PROMPT3_TALK") % tr("SPK_MUFIDE")
		elif id == "riza" and _done.has("mufide") and not _done.has("riza"):
			p = tr("UI_PROMPT3_TALK") % tr("SPK_RIZA")
		elif id == "lift" and _done.has("riza"):
			p = tr("UI_PROMPT3_LIFT")
		elif id.begins_with("clue:") and not _clues.has(id):
			p = tr("UI_PROMPT3_SCAN")
		elif id == "hikmet" and phase == "garage" and not _hikmet_mesgul():
			# Sorgu başlayınca tarama biter: taranmamış ipucu varsa istem bunu söyler (geri dönüşü yok)
			var left := 3 - _clues.size() - _lost.size()
			p = tr("UI_PROMPT3_INTERRO") if left <= 0 else tr("UI_PROMPT3_INTERRO_EARLY") % left
		elif id in ["formz1", "clock", "window", "plant", "fezshelf", "bchicken"]:
			p = tr("UI_PROMPT3_LOOK")
	# Büro'nun kendi nesneleri ve memurları: istemi yalnız bakış değişince yazılıyor; burada boş yazmak Cemal'e, Napolyon'a bakan
	# oyuncunun istemini iş bitince siliyor, başka yere bakıp dönene dek geri gelmiyordu
	if p == "" and bureau:
		p = bureau.prompt_for(id)
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if _sapka_bekle and id == "sapka":
		_sapka_bekle = false
		return
	if _busy or (id == "mufide" and _saniye_soyler):
		return
	if id == "file" and not _done.has("file"):
		_take_file()
	elif id == "mufide" and _done.has("file") and not _done.has("mufide"):
		_briefing()
	elif id == "mufide" and _done.has("mufide"):
		# Kayıp saniyeler: meraklı oyuncuya ikinci konuşmada (brifingin ardından, asansör sayacı işlerken söyleniyordu:
		# "acele et" ile "etrafı ara" aynı anda geliyordu)
		if not _seconds_told:
			_seconds_told = true
			hud.bark("SPK_MUFIDE", "D3_M_SECONDS", 5.5)
		else:
			hud.bark("SPK_MUFIDE", "D3_M_IDLE", 3.0)
	elif id == "riza" and _done.has("mufide") and not _done.has("riza"):
		_depot()
	elif id == "riza":
		hud.bark("SPK_RIZA", "D3_R_IDLE", 3.0)
	elif id == "lift" and _done.has("riza"):
		_lift()
	elif id == "lift":
		hud.bark("SPK_NIHAT", "D3_N_LIFT_EARLY", 3.0)
	elif id.begins_with("clue:"):
		_scan(id)
	elif id == "hikmet" and phase == "garage":
		if _hikmet_mesgul():
			return      # bu basış altyazıyı geçti
		_done["hikmet"] = true
		_interrogation()
	elif id == "bchicken":
		hud.bark("SPK_NIHAT", "D3_N_CHICKEN", 3.5)
	elif id in ["formz1", "clock", "window", "plant", "fezshelf"]:
		hud.bark("SPK_NIHAT", "D3_N_LOOK_" + id.to_upper(), 4.5)
		if id == "formz1":
			GameState.flags["seen_z1"] = true
	_on_focus(player.focus_id)


# ================================================================ yardımcılar

func _n(key: String) -> void:
	await hud.say("SPK_NIHAT", key)


func _h(key: String) -> void:
	hikmet.talking = true
	await hud.say("SPK_HIKMET", key)
	hikmet.talking = false


func _m(key: String) -> void:
	bureau.mufide.talking = true
	await hud.say("SPK_MUFIDE", key)
	bureau.mufide.talking = false


func _say(speaker: String, key: String) -> void:
	var who: Person = bureau.riza if speaker == "SPK_RIZA" and bureau else null
	if who:
		who.talking = true
	await hud.say(speaker, key)
	if who:
		who.talking = false


func _wait(s: float) -> void:
	if GameState.autotest:
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


# ================================================================ otomatik test

func _autotest_report() -> void:
	var expected: String = {"": "3.3", "next": "3.3", "tea": "3.5", "confiscate": "3.1", "seal": "3.2", "lie": "3.4", "radio": "3.3"}[GameState.autotest_variant]
	var ok := _outcome == expected
	if not ok:
		printerr("AUTOTEST: beklenen sonuç %s, gelen %s" % [expected, _outcome])
	if GameState.chapter_outcomes.get(3, "") != _outcome:
		ok = false
		printerr("AUTOTEST: bölüm sonucu kaydedilmedi")
	if GameState.autotest_variant == "radio" and not GameState.flags.get("ch3_radio", false):
		ok = false
		printerr("AUTOTEST: telsiz sahnesi oynanmadı")
	var trace_expected := GameState.autotest_variant != "lie"
	if GameState.flags.get("ch3_trace", false) != trace_expected:
		ok = false
		printerr("AUTOTEST: Paradoks İzi durumu yanlış")
	print("AUTOTEST %s chapter=3 variant=%s outcome=%s sadakat=%d rel=%d baski=%d machine=%s" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, _outcome, int(_loyalty()),
		int(GameState.flags.get("hn_rel", 0)), int(GameState.flags.get("buro_baskisi", 0)), GameState.flags.get("machine", "")])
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
	await get_tree().create_timer(0.6, false).timeout
	# 1. Nihat'ın odası: Form Z-1
	bureau.file_node.visible = true
	player.global_position = Vector3(0.6, 0, 2.2)
	player.face(Vector3(0, 1.7, 6.0))
	_objective("UI_OBJ3_FILE2", hud.spot("file"), 0.3)
	hud.bark("SPK_NIHAT", "D3_N_LOOK_FORMZ1", 30.0)
	await _shot("c3_01_oda.png")
	# 2. Sonsuz koridor
	_objective("UI_OBJ3_MUFIDE", hud.spot("mufide"), 0.9)
	player.global_position = Vector3(0.9, 0, -2.0)
	player.face(Vector3(0, 1.4, -40.0))
	hud.bark("SPK_NIHAT", "D3_N_DOOR", 30.0)
	await _shot("c3_02_koridor.png")
	# 3. Başdenetçi
	player.global_position = Vector3(1.2, 0, Bureau.DESK_Z - 0.6)
	player.face(bureau.mufide.global_position + Vector3(0, 1.3, 0))
	hud.bark("SPK_MUFIDE", "D3_M_05", 30.0)
	await _shot("c3_03_mufide.png")
	# 4. Kostüm deposu
	hud.set_fez(true)
	bureau.fedora_node.visible = true
	_paket.visible = true
	player.global_position = Vector3(1.2, 0, -12.6)
	player.face(bureau.riza.global_position + Vector3(0.3, 1.2, -1.2))
	hud.bark("SPK_RIZA", "D3_R_13", 30.0)
	await _shot("c3_04_depo.png")
	# 5. Garaj: hologram tekme
	_load_garage()
	await get_tree().create_timer(0.3, false).timeout
	# 5a. İpucu işaretleri: garajın girişinden bakış (adlı, renkli işaretler; yakında da görünür)
	hud.marker.hide_near = 1.0
	_trace_objective()
	var was_frozen := player.frozen
	player.frozen = false      # işaretler oyuncu serbestken görünür
	player.global_position = Vector3(0.0, 0, 2.2)
	player.face(Vector3(0.0, 0.8, -1.5))
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c3_05a_ipuclari.png")
	player.frozen = was_frozen
	hud.set_objective(tr("UI_OBJ3_TRACE") % 2)
	var k := garage.panel_node.global_position
	var spot := k + Vector3(-0.75, 0, 0.35)
	var holo := Hikmet.new()
	holo.position = spot
	add_child(holo)
	holo.rotation.y = atan2(k.x - spot.x, k.z - spot.z)
	await get_tree().process_frame
	Person.make_hologram(holo)
	player.global_position = Vector3(0.35, 0, 1.25)
	player.face(spot + Vector3(0.2, 0.8, 0))
	holo.kick(k, spot)
	await holo.kick_hit
	Engine.time_scale = 0.0
	hud.bark("SPK_NIHAT", "D3_N_HOLO_HIKMET", 30.0)
	await _shot("c3_05_iz.png")
	Engine.time_scale = 1.0
	holo.queue_free()
	# 6. Sorgu
	hud.set_objective("")
	hikmet.position = Vector3(-1.2, 0, 0.2)
	player.global_position = Vector3(0.3, 0, 1.2)
	player.face(hikmet.global_position + Vector3(0, 1.35, 0))
	_set_persuade(45)
	hud.meters.set_persuade(60)
	hud.choose(["UI_CH3_APP_RULE", "UI_CH3_APP_KIND", "UI_CH3_APP_TEA"], 12.0)
	await get_tree().create_timer(1.2, false).timeout
	await _shot("c3_06_sorgu.png")
	hud.choose_cancel()
	# 7. Mühür
	_seal_fx()
	hud.meters.set_persuade(-1)
	player.global_position = Vector3(0.9, 0, 1.4)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.2, 0))
	hud.bark("SPK_HIKMET", "D3_H_END_32", 30.0)
	await get_tree().create_timer(0.6, false).timeout
	await _shot("c3_07_muhur.png")
	# 8. Akış şeması
	_outcome = "3.3"
	_approach = "kind"
	GameState.flags["ch3_trace"] = true
	GameState.flags["hn_rel"] = 0
	GameState.seen_outcomes["3.5"] = true
	hud.set_fez(false)
	hud.add_child(_make_chart())
	await _shot("c3_08_akis.png")
	get_tree().quit()

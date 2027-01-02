extends Node3D
## Bölüm 8 — Hırdavatçı (Hikmet · 2026, pazartesi 05:00). CHAPTERS Bölüm 8, §3.3.
##
## Hikmet, makineyi tamir etmek için gece açık tek hırdavatçıya gider: Nöbetçi Hırdavat, Cemil'in
## dükkânı. Büro'nun minibüsü peşindedir; iki ajan dükkâna girip el fenerleriyle reyonları gezer.
## ⏱ Servis saatine iki buçuk saat var (05:00 → 07:30). Ajanların ışığına yakalanırsan 10 dakika
## kaybedersin; üçüncüde sepete el konur.
##   Tamir listesi: 1453 µF kondansatör, anten (+ panel camı, Bölüm 1'de panel çatladıysa)
##   Depo planı (makineye el konulduysa): cıvata makası, laminasyon makinesi, gri yağmurluk
##   Tolga koli bandını götürdüyse: son bant, ajanların mühür çantasında.
## Nihat'ı ara (kartvizit varsa): Sadakat −5, ilişki +1. Nihat Kuralsızsa (7.5a) ajanları geri çağırır.
## Tamir tamamsa garajda ⏱ büyük karar: makineye kendin bin (8.4, H3) ya da kal (8.1).
##   8.1 tamir edildi · 8.2 parça bulunamadı · 8.3 Büro deposu planı · 8.4 Hikmet makineye bindi
## Bölüm 5'te minibüsün ışığına üç kez yakalanıldıysa (van_suspicion) ajanlar Hikmet'i tanır ve daha dikkatlidir;
## hiç yakalanılmadıysa tanımazlar, dikkatleri gevşektir.
##   --autotest[=ride|caught|late|heist|call|rulefree|tea|known|unknown]   (varsayılan: 8.1)

const Sepet := preload("res://scripts/level/hirdavat_sepet.gd")
const SagUzan := preload("res://scripts/player/sag_uzan.gd")
const Esya := preload("res://scripts/level/buro_esya.gd")
const Yakalanma := preload("res://scripts/level/yakalanma.gd")
const START_MIN := 300.0            # 05:00
const END_MIN := 450.0              # 07:30
const MIN_PER_SEC := 1.0
const CAUGHT_PENALTY := 10.0
const MAX_CATCHES := 3
const YANINA_SN := 3.0      # yakalanınca konuşan ajan en çok bu sürede yanına gelir (uzaktaysa adımını sıklaştırır); donuk bekleme uzamasın
const YANINA_HIZ := Vector2(2.4, 4.4)
const VIEW_DIST := 7.0
const VIEW_ANGLE := 32.0
const KASA_PAYI := 1.5       # tezgâhın önündeki müşteri suç işlemiyor: burada dikkat dolmaz ("Kasaya buyurun" denen yer)
const KASA := Vector3(3.2, 0.05, -1.8)      # yakalanan buraya, kasanın önüne "buyur" edilir
const PART_KEYS := {"capacitor": "UI_PART8_CAPACITOR", "antenna": "UI_PART8_ANTENNA", "glass": "UI_PART8_GLASS",
	"tape": "UI_PART8_TAPE", "cutter": "UI_PART8_CUTTER", "laminator": "UI_PART8_LAMINATOR", "raincoat": "UI_PART8_RAINCOAT"}

var store: HardwareStore
var garage: Garage
var _wall_gun: Node3D          # garajın duvarındaki çifte (1453'e giderken alınır)
var player: Player
var hud: Hud
var phase := "intro"                # intro, street, store, checkout, garage, done
var machine := "free"
var _outcome := ""
var _busy := false
var _clock := START_MIN
var _needed: Array = []
var _have: Dictionary = {}
var _catches := 0
var _met_cemil := false
var _called := false
var _leaving: Array = []     # geri çağrılıp dükkândan çıkan ajanlar
var _agents: Array[Person] = []
## Devriye durakları (her ajan sırayla dolaşır, durakta 1,4 sn bakınır). Aralarındaki yol HardwareStore.path ile
## reyonların, tezgâhın ve masanın çevresinden geçer (v0.91: eskiden düz çizgiydi, rafların içinden geçiyordu).
## Ajan 1: 1. reyonun çevresi (2. koridor yukarı, arka geçit, sol koridor aşağı); ajan 2: 3. reyonun çevresi ters yönde.
const POSTS := [
	[Vector3(-1.75, 0, -5.0), Vector3(-1.75, 0, -13.5), Vector3(-5.45, 0, -13.5), Vector3(-5.45, 0, -5.0)],
	[Vector3(5.45, 0, -13.5), Vector3(1.75, 0, -13.5), Vector3(1.75, 0, -5.0), Vector3(5.45, 0, -5.0)],
]
var _state: Array = []              # her ajan için {"post": durak, "path": yol, "wait": s, "aware": 0..1, "tea": yol}
var _through_solid := 0             # testte: ajan bir engelin içine girdi (kare sayısı)
var _alert := 1.0                   # ajanların dikkati (Bölüm 5'teki minibüs şüphesine göre 0,7 / 1 / 1,4)
var _saat_acik := false             # saat ve yakalanma ajanlar girince başlar
var _bant_acik := false             # bandın yerini Cemil söyledi: çantadan alınabilir
var _ajan_hazir := false            # akan sözlerin hepsi söylendi
var _saat_kutu: PanelContainer      # sağ üstte küçük saat ve yakalanma sayısı
var _sepet: Node3D                  # tel sepet: tezgâhta, sonra sol elde
var _sepet_elde := false
## Tezgâhın ön kenarında, yazarkasayla defter arasında
const SEPET_YER := HardwareStore.COUNTER_POS + Vector3(-0.31, 1.108, -0.62)
var _lamps: Array[SpotLight3D] = []


func _ready() -> void:
	GameState.snapshot(8)
	_apply_autotest_setup()
	machine = GameState.flags.get("machine", "free")
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	player.hand_style = "hikmet"
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	# Birinci şahıs el görünür (gizliydi: jestler oynamıyor, gösterilen eşya havada asılı kalıyordu). Telsiz-Kumanda
	# Tolga'da: Hikmet'in eli boş, Bölüm 5'te yedek kumanda bulunduysa onu tutar
	player.show_remote(true)
	player.set_holding_remote(GameState.flags.get("backup_remote", false))
	hud.set_signal(GameState.telsiz_bag)
	hud.set_fez(false)
	store = HardwareStore.new()
	add_child(store)
	if machine == "confiscated":
		_needed = ["cutter", "laminator", "raincoat"]
	else:
		_needed = ["capacitor", "antenna"]
		if GameState.flags.get("panel_cracked", false):
			_needed.append("glass")
	if "tape" in GameState.bag and machine != "confiscated":     # soygun yolunda bant işe yaramıyor (listede vardı)
		_needed.append("tape")
	for id in HardwareStore.PARTS:
		if not id in _needed:
			store.hide_part(id)
	_sepet = Sepet.kur()
	store.add_child(_sepet)
	_sepet.position = SEPET_YER
	_sepet.rotation.y = PI * 0.5 + 0.12
	_saat_kur()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	match GameState.autotest_variant:
		"heist":
			GameState.flags["machine"] = "confiscated"
		"call":
			GameState.flags["nihat_card"] = true
		"rulefree":
			GameState.flags["nihat_card"] = true
			GameState.flags["nihat_rulefree"] = true
		"known":
			GameState.flags["van_suspicion"] = 3     # Bölüm 5: kapı çalındı
		"unknown":
			GameState.flags["van_suspicion"] = 0     # Bölüm 5: minibüsün ışığına hiç yakalanmadı


func _process(delta: float) -> void:
	if hud == null:
		return
	_process_space()
	_e_cemilin()
	if store != null:
		store.gun_agar((_clock - 375.0) / 75.0)      # 06:15'ten sonra dışarısı ağarır (07:30'da servis gelirken hâlâ geceydi)
	if phase == "store":
		if not _busy and _saat_acik:
			_clock += delta * MIN_PER_SEC
			_saat_yaz()
			if _clock >= END_MIN and not GameState.autotest:
				_fail("late")
				return
		_patrol(delta)


## Sokakta gece şehri ve açık hava yankısı; dükkânın içinde floresan ve oda (sokak floresanla çalıyordu)
var _space := ""
func _process_space() -> void:
	if store == null or player == null:
		return
	var inside := player.global_position.z < HardwareStore.DOOR_Z
	var s := "room" if inside else "outdoor"
	if s != _space:
		_space = s
		Audio.voice_space(s)
		Audio.ambience("fluorescent" if inside else "city_2026")


## Saat ve yakalanma sayısı: sağ üstte küçük kutu, hedefin içinde değil (hedef kutusu altı satıra çıkıyordu)
func _saat_kur() -> void:
	_saat_kutu = hud._panel()
	var sb := _saat_kutu.get_theme_stylebox("panel") as StyleBoxFlat
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	var l := Label.new()
	l.name = "Yazi"
	l.add_theme_font_size_override("font_size", 17)
	_saat_kutu.add_child(l)
	hud.add_child(_saat_kutu)
	_saat_kutu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_saat_kutu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_saat_kutu.offset_right = -24
	_saat_kutu.offset_left = -24
	_saat_kutu.offset_top = 70
	_saat_kutu.visible = false


func _saat_yaz() -> void:
	_saat_kutu.visible = _saat_acik and phase == "store"
	var y := tr("UI_CH8_CLOCK") % ["%02d:%02d" % [int(_clock / 60.0), int(_clock) % 60], _catches, MAX_CATCHES]
	var l := _saat_kutu.get_node("Yazi") as Label
	if l.text != y:
		l.text = y
		l.modulate = Color("ff9a6a") if _clock > END_MIN - 20.0 or _catches >= MAX_CATCHES - 1 else Color.WHITE
		var en := _saat_kutu.get_combined_minimum_size()      # sağ kenara yaslı kalır (reset_size kutuyu ekranın dışına büyütüyordu)
		_saat_kutu.offset_left = -24.0 - en.x
		_saat_kutu.offset_bottom = _saat_kutu.offset_top + en.y


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH8_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH8_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	# Hikmet kaldırımın ucundan yürür: minibüsün yanından geçer, sözler yürürken söylenir (dükkânın önünde 25 sn donuk dinleniyordu)
	player.global_position = Vector3(-12.4, 0.05, 1.0) if HardwareStore.Hirdavat.acik() else HardwareStore.SPAWN
	player.face(Vector3(0, 2.0, 1.4) if HardwareStore.Hirdavat.acik() else Vector3(0, 2.8, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	phase = "street"
	player.frozen = false
	_update_objective()
	if GameState.autotest:
		await _sokak_sozu()
		await _auto()
	else:
		_sokak_sozu()
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _end_chapter()


## Sokak sözleri yerinde söylenir: yürümeye başlar başlamaz ilerideki minibüsün hoparlörü ve Hikmet'in cevabı, vitrinin önünde ya da
## içeride dükkân ile pijama (hepsi başta sıraya giriyordu: Cemil'in önünde 15 sn bekleniyordu). Cemil'le konuşma başlayınca kesilir
func _sokak_sozu() -> void:
	var kalan: Array[String] = ["VAN", "DUKKAN", "PIJAMA"]
	while phase == "street" and not _busy and not kalan.is_empty():
		var p := player.global_position
		var iceri := p.z < -0.3
		var sira: Array[String] = []
		if GameState.autotest:
			sira = kalan.duplicate()
		elif iceri:
			if player.focus_id == "cemil":      # önünde yeni söz başlamaz: E onunla konuşur
				await get_tree().process_frame
				continue
			sira = ["DUKKAN", "PIJAMA"]
		elif p.x > -3.4:
			sira = ["DUKKAN"]
		else:
			sira = ["VAN"]
		var ad := ""
		for a in sira:
			if ad == "" and a in kalan:
				ad = a
		if ad == "":
			if iceri:
				return
			await get_tree().process_frame
			continue
		kalan.erase(ad)
		match ad:
			"VAN":      # durmadan yürüyen oyuncu da ikisini duyar ("motoru çalışıyor": rölanti)
				await hud.soz_akisi([["SPK_VAN", "D8_V_01"], ["SPK_HIKMET", "D8_H_VAN", Audio.sfx.bind("rumble", -16.0, 0.6)]])
			"DUKKAN":
				await hud.soz_akisi([["SPK_HIKMET", "D8_H_01"]])
			"PIJAMA":
				await hud.soz_akisi([["SPK_HIKMET", "D8_H_PAJAMA"]])


func _physics_process(_delta: float) -> void:
	# Tanışma oyuncu tezgâha gelip Cemil'le konuşunca başlar (eşikten içeri adım atınca kendiliğinden tezgâha yürütülüyordu)
	if phase != "street" or _busy:
		return
	var iceri := player.global_position.z < ICERI_Z
	if iceri != _iceride:
		_iceride = iceri
		_update_objective()
	if GameState.autotest and iceri:
		_enter_store()
	elif player.focus_id == "cemil":
		_on_focus("cemil")


const ICERI_Z := -0.4             # eşiği geçen içeridedir; işaret 1,2 m'de gizlendiğinden sınır ondan önce gelir
var _iceride := false


func _update_objective() -> void:
	var head := tr("UI_OBJ8_PARTS_HEIST" if machine == "confiscated" else "UI_OBJ8_PARTS")
	# Eksik parçaların hepsi aynı anda, her biri kendi renginde ve adıyla; alınanın adı ✓ ile kalır, işareti kalkar
	var ids: Array = []
	var names := {}
	for id in _needed:
		if not _alinabilir(id):
			continue        # bandın yerini Cemil daha söylemedi
		ids.append("part:" + id)
		names["part:" + id] = ("✓ " if _have.has(id) else "") + tr(PART_KEYS[id])
	var target: Variant = null
	var choices: Array = hud.spots(ids, func(pid): return _have.has(str(pid).trim_prefix("part:")), names, 0.3)
	var th := 0.3
	if phase == "street" and not _met_cemil:
		head = tr("UI_OBJ8_CEMIL" if _iceride else "UI_OBJ8_ENTER")
		target = Vector3(0, 1.4, HardwareStore.DOOR_Z - 1.6)      # içeride: işarete varan girmiş olur (tam eşikteydi, varan oyuncu bekliyordu)
		if _iceride:
			target = hud.spot("cemil")
			th = 0.7
		choices = []
	elif _all_parts():
		head = tr("UI_OBJ8_PAY")
		target = hud.spot("cemil")
		choices = []
		th = 0.7
	elif _bant_kaldi() and not _bant_acik and not _bant_one:
		# Listedeki her şeyin yanında ✓ varken "Parçaları topla" 20 sn boş duruyordu: bandı Cemil'e sormaya gidebilir
		head = tr("UI_OBJ8_CEMIL")
		target = hud.spot("cemil")
		choices = []
		th = 0.7
	hud.set_objective(head, target, th, choices)
	_saat_yaz()


## Parça şimdi alınabilir mi: bant, ajanlar girip Cemil "çantalarına koydular" deyince
func _alinabilir(id: String) -> bool:
	return id != "tape" or _bant_acik


func _all_parts() -> bool:
	for id in _needed:
		if not _have.has(id):
			return false
	return true


func _enter_store() -> void:
	_busy = true
	hud.zincir_birak()             # yolda süren söz bırakılır: Cemil'in önünde beklenmez
	player.frozen = true
	hud.set_prompt("")
	hud.set_objective("")          # içerideyken "Nöbetçi Hırdavat'a gir" kalıyordu
	store.cemil.look_target = player
	# Kapı eşiğinden 6 m öteden sohbet edilmesin: tezgâhın önüne kadar yürünür (sahneleme raporu SAYDIST)
	await Stage.walk_player(player, store.cemil.global_position, 2.2, store.cemil.global_position + Vector3(0, 1.5, 0), 4.0)
	player.face(store.cemil.global_position + Vector3(0, 1.5, 0))
	await _say("SPK_CEMIL", "D8_C_01")
	_ajanlar_gelir()
	await _h("D8_H_C_02")
	await _say("SPK_CEMIL", "D8_C_03")
	# Liste sayılırken oyuncu serbest ve parçalar alınır (hedef ve işaretler, E çalışmazken bir dakika erken çıkıyordu)
	_met_cemil = true
	await _sepet_al()
	hud.marker.hide_near = 1.5     # dar reyonlarda küçük parçalar: işaret son 4 m'de kayboluyordu
	phase = "store"
	_update_objective()
	player.frozen = false
	_busy = false
	_sira_kur()
	_dukkan_sozu()
	_on_focus(player.focus_id)


# ---------------------------------------------------------------- sepet

## Tezgâhtaki tel sepeti sol eline alır; el sepete uzanır, onunla geri gelir
func _sepet_al() -> void:
	if not is_instance_valid(_sepet) or _sepet_elde:
		return
	_sepet_elde = true
	var gt := _sepet.global_transform
	player.hold_model(_sepet)
	_sepet.global_transform = gt
	Sepet.kulp(_sepet, true)
	var son := Transform3D(Basis.from_euler(Vector3(0.10, 0.16, 0.0)), Vector3(-0.33, -0.475, -0.60))
	if Stage.fast():
		_sepet.transform = son
		return
	Audio.sfx("al", -14.5, 1.18)
	await _tasi(_sepet, son, 0.5)


## Sepeti elden bırakır: yer (kok'un yerelinde) tezgâh, garaj zemini
func _sepet_birak(kok: Node3D, yer: Vector3, yaw: float) -> void:
	if not is_instance_valid(_sepet) or not _sepet_elde:
		return
	_elden_cikar()
	_sepet.reparent(kok)
	Sepet.kulp(_sepet, false)
	await _tasi(_sepet, Transform3D(Basis(Vector3.UP, yaw), yer), 0.45)
	Audio.sfx("land_pot", -16.0, 1.5)


func _elden_cikar() -> void:
	_sepet_elde = false
	if player._prop_item == _sepet:
		player._prop_item = null


func _tezgaha_koy() -> void:
	await _sepet_birak(store, SEPET_YER, PI * 0.5 + 0.12)


## Düğümü bulunduğu yerden son'a (ebeveyninin yerelinde) yumuşakça götürür
func _tasi(n: Node3D, son: Transform3D, sure: float) -> void:
	if Stage.fast():
		n.transform = son
		return
	var bas := n.transform
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(n):
			n.transform = bas.interpolate_with(son, k), 0.0, 1.0, sure).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Aynısı, sağ elin önünden (el noktası) geçen yayla
func _ucur(n: Node3D, son: Transform3D, el: Vector3, sure: float) -> void:
	var bas := n.transform
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(n):
			var x := bas.interpolate_with(son, k)
			x.origin = bas.origin.lerp(el, k).lerp(el.lerp(son.origin, k), k)
			n.transform = x, 0.0, 1.0, sure).set_trans(Tween.TRANS_SINE)
	await tw.finished


# ---------------------------------------------------------------- ajanlar

## Ajanların gelişi: Cemil'le konuşma sürerken minibüsün arkasından çıkıp kaldırımdan ağır ağır kapıya yürürler, oyuncu serbest kalınca
## hızlanıp içeri girerler (kapının önünde yoktan beliriyorlardı; geç gelince alışveriş kimse görmeden bitiyordu)
func _ajanlar_gelir() -> void:
	# Bölüm 5: garajda minibüsün ışığına kaç kez yakalanıldı. Kapı çalındıysa (3+) ajanlar Hikmet'i tanır, gözleri
	# üstündedir; hiç yakalanmadıysa garajdaki adamın o olduğunu bilmezler, dikkatleri gevşektir
	var sus := int(GameState.flags.get("van_suspicion", 1))
	_alert = 1.4 if sus >= 3 else (0.7 if sus == 0 else 1.0)
	_spawn_agents(true)
	if not Stage.fast():
		var van := HardwareStore.van_yeri()
		var yolda: Array[Tween] = []
		for k in 2:
			var yol: Array[Vector3] = [Vector3(van.x + 3.15, -0.15, van.z + 1.35), Vector3(van.x + 3.2, -0.15, 2.3), Vector3(van.x + 3.5, 0, 1.72), Vector3(-0.35 + k * 0.7, 0, 1.1)]
			yolda.append(_yuru(_agents[k], yol, 1.1))
		while yolda.any(func(tw: Tween) -> bool: return tw.is_valid() and tw.is_running()):
			if phase == "store":
				for tw in yolda:
					if tw.is_valid():
						tw.set_speed_scale(1.8)
			await get_tree().process_frame
	while phase == "street":           # kapının önünde: oyuncu daha Cemil'le konuşuyor
		await get_tree().process_frame
	if phase != "store":
		return
	Audio.sfx("kapi_oda", 0.0)
	store.arka_isik(0.5, Stage.fast())
	for k in 2:
		if k < _agents.size() and is_instance_valid(_agents[k]):
			var ic: Array[Vector3] = [Vector3(-0.4 + k * 0.8, 0, -1.15 + k * 0.75)]
			var tw := _yuru(_agents[k], ic, 1.5)
			if k == 1:
				await _varsin(tw)
	if phase != "store":
		return
	for a in _agents:
		if is_instance_valid(a):
			a.look_target = store.cemil
	_ajan_icerde = true
	if _uzandi:
		_ajan_ac(0)


# ---------------------------------------------------------------- akan sözler

## Dükkânda sözlerin tek sırası. Oyuncu sözü beklemez, söz ona yetişir: liste biter bitmez (ajanlar girince) fener uyarısı gelir, sonra
## selam ve o an işine yarayan söz. Cemil'le ya da telefonla konuşma, yakalanma süren sözü keser; yarıda kalan sonra baştan söylenir.
## [ad, konuşan, anahtar]
var _sira: Array = []
var _aldim: Array[String] = []      # alınan parçaların sözleri: sırası gelince
var _suren: Array = []
var _suren_kesildi := false
var _dendi: Array[String] = []      # sonuna dek söylenenler
var _soylenen := 0                  # başlayan söz sayısı (test: yakalanmanın üstüne söz binmesin)
var _ajan_icerde := false
var _uzandi := false                # oyuncu ilk parçaya uzandı
var _uyarildi := false              # fener uyarısı söylendi: ceza bundan sonra
var _selamlasti := false
var _bant_one := false              # Cemil'e gidip bant soruldu


func _sira_kur() -> void:
	var soygun := machine == "confiscated"
	_sira = [["liste", "SPK_HIKMET", "D8_H_LIST_HEIST" if soygun else "D8_H_LIST"]]
	# Bölüm 5'in sonucu: 5.2 yedek kumanda (soygunun anlamı), 5.1 bodruma saklanan parçalar
	if soygun and GameState.flags.get("backup_remote", false):
		_sira.append(["once", "SPK_HIKMET", "D8_H_BACKUP"])
	elif not soygun and GameState.flags.get("machine_hidden", false):
		_sira.append(["once", "SPK_HIKMET", "D8_H_HIDDEN"])
	_sira.append(["uyari", "SPK_HIKMET", "D8_H_AGENTS"])
	_sira.append(["selam", "SPK_AGENT1", "D8_A1_ENTER"])
	_sira.append(["nerede", "SPK_CEMIL", "D8_C_WHERE_HEIST" if soygun else "D8_C_WHERE"])
	if "tape" in _needed:      # listeden sonra: "Bir de bant lazım" / "Bant mı? Bitti." (liste okunmadan, sokakta söyleniyordu)
		_sira.append(["bant", "SPK_HIKMET", "D8_H_TAPE"])
		_sira.append(["bant", "SPK_CEMIL", "D8_C_TAPE"])
	_sira.append(["cay", "SPK_CEMIL", "D8_C_TEA"])
	_sira.append(["cay", "SPK_AGENT2", "D8_A2_ENTER"])
	var sus := int(GameState.flags.get("van_suspicion", 1))
	if sus >= 3:
		_sira.append(["cay", "SPK_AGENT1", "D8_A1_KNOWN"])
	elif sus == 0:
		_sira.append(["cay", "SPK_AGENT2", "D8_A2_UNKNOWN"])


func _sirada(ad: String) -> Array:
	for s: Array in _sira:
		if s[0] == ad:
			return s
	return []


## Banttan başka her şey sepette mi
func _bant_kaldi() -> bool:
	for id in _needed:
		if id != "tape" and not _have.has(id):
			return false
	return true


## Şimdi söylenecek söz; [] = yok. Bayatlayan söz düşer (alınmış parçanın yeri, gitmiş ajanın selamı)
func _siradaki() -> Array:
	if _ajan_icerde and _agents.is_empty():
		_sira = _sira.filter(func(s: Array) -> bool: return not s[0] in ["uyari", "selam", "cay"])
	if _bant_kaldi():
		_sira = _sira.filter(func(s: Array) -> bool: return s[0] != "nerede")
	if _have.has("antenna"):
		_sira = _sira.filter(func(s: Array) -> bool: return s[2] != "D8_H_HIDDEN")      # "Anten paslanmış; yenisi lazım"
	if (_catches > 0 or _tea_used) and not _sirada("selam").is_empty():      # yakaladıkları ya da çay içtikleri adama "Siz devam edin, biz yokuz" demezler
		_sira.erase(_sirada("selam"))
		_selamlasti = true
		_ajan_ac(1)
	if not _sirada("ceza").is_empty():      # yakalandıktan sonra kasada: bekletilmez
		return _sirada("ceza")
	var alinan: Array = ["aldim", "SPK_HIKMET", _aldim[0]] if not _aldim.is_empty() else []
	if not _sirada("liste").is_empty():
		return _sirada("liste")
	if _bant_one and _ajan_icerde and not _sirada("bant").is_empty():      # tezgâha gelip sordu: cevap öbür sözleri beklemez
		return _sirada("bant")
	if not _sirada("uyari").is_empty():
		if not alinan.is_empty() and not str(_dendi[-1] if not _dendi.is_empty() else "").begins_with("D8_H_GOT"):      # parçanın sözü 28 sn sonra geliyordu; üst üste ikisi ajanları bekletmez
			return alinan
		if _ajan_icerde and (_uzandi or _sirada("once").is_empty()):
			return _sirada("uyari")
		return alinan if _uzandi else _sirada("once")
	if not _sirada("selam").is_empty():
		return _sirada("selam")
	if not alinan.is_empty() and not str(_dendi[-1] if not _dendi.is_empty() else "").begins_with("D8_H_GOT"):
		return alinan
	if not _sirada("bant").is_empty() and (_bant_one or _bant_kaldi()):
		return _sirada("bant")
	if not alinan.is_empty():
		return alinan
	if not _sirada("once").is_empty():
		return _sirada("once")
	return _sira[0] if not _sira.is_empty() else []


var _yarim_kalan := {}


func _dukkan_sozu() -> void:
	while phase == "store":
		var s: Array = []
		# Ödemeye gelen oyuncunun önünde yeni söz başlamaz
		if not _busy and not hud.chain_busy() and not hud.line_open and not (_all_parts() and player.focus_id == "cemil"):
			s = _siradaki()
			_ajan_hazir = _ajan_icerde and _sira.is_empty() and _aldim.is_empty()
		if s.is_empty():
			await get_tree().process_frame
			continue
		if s[0] == "aldim":
			_aldim.pop_front()
		else:
			_sira.erase(s)
		_suren = s
		_suren_kesildi = false
		_soylenen += 1
		if s[0] == "uyari":
			_ajan_ac(0)
		elif s[2] == "D8_C_TAPE":
			_bant_ac()
		await hud.soz_akisi([[s[1], s[2]]])
		_suren = []
		if phase != "store":
			return
		if _suren_kesildi and not s[0] in ["selam", "ceza"]:
			if s[0] == "aldim":
				if not _yarim_kalan.has(s[2]):      # bir kez daha denenir; konuşmaya her girişte aynı söz dört kez baştan başlıyordu
					_yarim_kalan[s[2]] = true
					_aldim.push_front(s[2])
			else:
				_sira.push_front(s)
			continue
		_dendi.append(s[2])
		if s[0] == "uyari":
			_uyarildi = true
		elif s[0] == "selam":
			_selamlasti = true
			_ajan_ac(1)
		_on_focus(player.focus_id)


## Süren söz bırakılır; yarıdan çoğu duyulmadıysa sonra yeniden söylenir
func _sozu_kes() -> void:
	if not _suren.is_empty() and hud.chain_busy():
		_suren_kesildi = hud.satir_konum() < 0.6 * float(hud.simdiki.get("sure", 0.0))
	hud.zincir_birak()


## Akan söz sürerken Cemil'e bakan oyuncunun E'si sözü geçmez, onunla konuşur (22 sn önünde bekleniyordu). Sözü Cemil söylüyorsa
## E yine sözü geçer; ödeme her an açıktır
var _cemil_e := false


func _e_cemilin() -> void:
	var e := false
	if not _busy and not player.frozen and player.focus_id == "cemil":
		e = phase == "street" or phase == "store" and _tezgah_acik() \
			and (_all_parts() or (_suren.is_empty() or _suren[1] != "SPK_CEMIL" and _suren[0] != "bant"))
	if e != _cemil_e:
		_cemil_e = e
		hud.konusurken_is = e


## Ajan k devriyeye başlar: görüşü ve saat onunla açılır
func _ajan_ac(k: int) -> void:
	if phase != "store" or k >= _agents.size() or not is_instance_valid(_agents[k]) or _state[k]["aktif"]:
		return
	_agents[k].look_target = null
	_state[k]["path"] = HardwareStore.path(_agents[k].position, POSTS[k][_state[k]["post"]])
	_state[k]["aktif"] = true
	_saat_acik = true
	_saat_yaz()


func _bant_ac() -> void:
	if _bant_acik or phase != "store":
		return
	_bant_acik = true
	_update_objective()
	_on_focus(player.focus_id)


## Kişi noktaların üstünden yürür (y de yolla değişir: kaldırım, yol), gittiği yöne döner. Yeni yol eskisini bırakır
func _yuru(a: Person, noktalar: Array[Vector3], hiz: float) -> Tween:
	var eski: Tween = a.get_meta("yuru_tw") if a.has_meta("yuru_tw") else null      # get_meta(ad, null) hata yazar
	if eski and eski.is_valid():
		eski.kill()
	var tw := a.create_tween()
	a.set_meta("yuru_tw", tw)
	var at := a.position
	for p in noktalar:
		var yon := atan2(p.x - at.x, p.z - at.z)
		var sn := 0.02 if Stage.fast() else maxf(at.distance_to(p) / hiz, 0.02)
		tw.tween_property(a, "position", p, sn)
		tw.parallel().tween_method(func(v: float) -> void: a.rotation.y = lerp_angle(a.rotation.y, yon, minf(1.0, v)), 0.0, 1.0, minf(0.35, sn))
		at = p
	return tw


func _varsin(tw: Tween) -> void:
	while tw.is_valid() and tw.is_running():
		await get_tree().process_frame


## Ajanlar dükkândan çıkıp minibüsün arkasına geçer ve biner (geri çağrı, ödeme)
func _ajanlar_gider() -> void:
	var van := HardwareStore.van_yeri()
	for k in _agents.size():
		var a := _agents[k]
		if not is_instance_valid(a):
			continue
		_cay_birak(k)
		a.look_target = null
		if Stage.fast():
			a.queue_free()
			continue
		var yol: Array[Vector3] = []
		if a.position.z < 0.9:           # daha kapıya varmadıysa doğruca geri döner
			for p: Vector3 in HardwareStore.path(a.position, Vector3(-0.3 + k * 0.6, 0, 1.25)):
				yol.append(p)
		yol.append_array([Vector3(van.x + 3.5, 0, 1.72), Vector3(van.x + 3.2, -0.15, 2.3), Vector3(van.x + 3.15, -0.15, van.z + 1.35), Vector3(van.x + 1.0, -0.15, van.z + 1.4)])
		_yuru(a, yol, 1.8).tween_callback(a.queue_free)
		_leaving.append(a)
	_agents.clear()
	_state.clear()
	_lamps.clear()
	_tea_left = 0.0
	hud.set_chase("", 0.0)
	store.arka_isik(1.0, Stage.fast())


## Giden ajanlar kapıdan çıkana dek bekler (en çok sn)
func _disari_ciksinlar(sn: float) -> void:
	var t := 0.0
	while t < sn:
		var iceride := false
		for a in _leaving:
			if is_instance_valid(a) and a.global_position.z < 0.7:
				iceride = true
		if not iceride:
			return
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()


func _spawn_agents(minibusten := false) -> void:
	var names := ["SPK_AGENT1", "SPK_AGENT2"]
	for k in 2:
		var a := Person.new({"coat": Color("6a6e76"), "pants": Color("4a4e56"), "hat": "fedora", "glasses": k == 0,
			"mustache": k == 1, "hair": Color("2a2a2e"), "skin": Color("e8b894") if k == 0 else Color("c89070")})
		a.set_meta("gderi_tip", "buro_ajan")      # G25b: kadro modeli tipi
		if k == 1:
			a.set_meta("gderi_model", "fotrlu_1920")      # bıyıklı ajan: ikisi aynı modeldi, hangisinin konuştuğu seçilmiyordu
		a.position = Vector3(-0.4 + k * 0.8, 0, 1.2)
		if minibusten and not Stage.fast():      # minibüsün yola bakan yanı: dükkândan görünmez
			a.position = HardwareStore.van_yeri() + Vector3(1.2 - k * 1.0, 0.05, 1.35)
		a.set_meta("speaker", names[k])
		a.set_meta("no_talk", true)      # hikâye ajanı: "E · Konuş: yoldan geçen" alanı açılmasın (SideEvents)
		add_child(a)
		# Kapıdan girer girmez dükkânın içine, tezgâhtaki Cemil'e döner (sırtları oyuncuya değil)
		a.face_toward(HardwareStore.CEMIL_POS)
		# El feneri sağ elde (kol öne uzanır); ışık ve görüş konisi fenerin camına bağlı, elle birlikte döner.
		# Fener ön kolun doğrultusunda yanar (Flashlight düğümünün -y'si): ışık -z'ye yandığı için x'te -90°.
		a.equip("flashlight")
		var lens := a.find_child("Lens", true, false) as Node3D
		var lamp := SpotLight3D.new()
		lamp.rotation_degrees = Vector3(-90, 0, 0)
		lamp.spot_angle = VIEW_ANGLE
		lamp.spot_range = VIEW_DIST + 1.0
		lamp.light_energy = 7.0
		lamp.light_color = Color("fff0c8")
		lamp.shadow_enabled = false
		lens.add_child(lamp)
		# Görüş konisi görünsün: fenerden yayılan saydam ışık hüzmesi (oyuncu nereden görüleceğini okur). Silindirin dar
		# ucu (+y) camda, geniş ucu ileride (-y). Kenarı erir (düz renkli koni ekranı gri perde gibi kaplıyordu).
		preload("res://scripts/level/isik_huni.gd").kur(lens, VIEW_DIST * 0.85, VIEW_ANGLE * 0.6)
		_agents.append(a)
		_lamps.append(lamp)
		_state.append({"post": 0, "path": [], "wait": 0.0, "aware": 0.0, "gel": [], "gel_hiz": YANINA_HIZ.x, "aktif": false})
	if GameState.autotest:
		_check_routes()


## Testte bütün yollar baştan denetlenir (devriye uzun sürmese de): kapıdan ilk durağa, durak durak bir tur, her duraktan
## çay yerine ve çaydan devriyeye, her duraktan kapıya (geri çağrı). Yol 5 cm'de bir örneklenir; engele 15 cm'den
## fazla yaklaşan nokta _through_solid sayılır.
func _check_routes() -> void:
	var legs: Array = []
	for k in 2:
		var door := Vector3(-0.4 + k * 0.8, 0, 1.2)
		var tea: Vector3 = CAY_YERI[k]
		legs.append([door, POSTS[k][0]])
		for i in POSTS[k].size():
			var p: Vector3 = POSTS[k][i]
			legs.append([p, POSTS[k][(i + 1) % POSTS[k].size()]])
			legs.append([p, tea])
			legs.append([tea, p])
			legs.append([p, Vector3(-0.3 + k * 0.6, 0, 3.0)])
	var bad := 0
	for leg: Array in legs:
		var at: Vector3 = leg[0]
		for q: Vector3 in HardwareStore.path(leg[0], leg[1]):
			var n := maxi(1, ceili(at.distance_to(q) / 0.05))
			for j in n + 1:
				if HardwareStore.in_obstacle(at.lerp(q, float(j) / n), 0.15):
					bad += 1
			at = q
		if at.distance_to(Vector3(leg[1].x, 0, leg[1].z)) > 0.01:
			bad += 1
	if bad > 0:
		printerr("AUTOTEST: ajan yollarında %d nokta engelin içinde" % bad)
		_through_solid += bad


## a, path boyunca speed ile yürür (yalnız kod içinden taşınan ajanlar: çay molası, geri çağrı). true: yol bitti.
func _walk(a: Person, path: Array, speed: float, delta: float) -> bool:
	var left := speed * delta
	while left > 0.0 and not path.is_empty():
		var to: Vector3 = path[0] - a.position
		to.y = 0.0
		var d := to.length()
		if d <= left:
			a.position = Vector3(path[0].x, a.position.y, path[0].z)
			path.pop_front()
			left -= d
		else:
			a.position += to / d * left
			a.rotation.y = lerp_angle(a.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 6.0))
			left = 0.0
	return path.is_empty()


func _patrol(delta: float) -> void:
	var worst := 0.0
	if _tea_left > 0.0:
		if not player.frozen:      # telefonda ya da Cemil'le konuşurken mola yanmaz (18 sn'lik mola 32 sn'lik aramada bitiyordu)
			_tea_left -= delta
		# Tezgâha yürür (reyonların çevresinden), varınca tezgâha döner, başı Cemil'de (gövdesi Cemil'e dönünce ikisinin kolu çakışıyordu)
		for k in _agents.size():
			var a := _agents[k]
			if is_instance_valid(a) and _walk(a, _state[k]["tea"], 1.6, delta):
				a.rotation.y = lerp_angle(a.rotation.y, PI * 0.5, minf(1.0, delta * 5.0))
				if is_instance_valid(store.cemil):
					Person.Donus.bak(a, store.cemil)
				_cay_ic(k, delta)
		hud.set_chase(tr("UI_CH8_TEA_TIME") % ceili(_tea_left), 0.0, false, false)     # çay süresi: kovalamaca müziği yok
		if _tea_left <= 0.0:
			hud.bark("SPK_AGENT2", "D8_A2_TEA_DONE", 3.0)
			# Çay bitti: kaldıkları duraktan devriyeye dönerler
			for k in _agents.size():
				if is_instance_valid(_agents[k]):
					_cay_birak(k)
					_state[k]["path"] = HardwareStore.path(_agents[k].position, POSTS[k][_state[k]["post"]])
					_state[k]["wait"] = 0.0
		return
	for k in _agents.size():
		var a := _agents[k]
		if not is_instance_valid(a):
			continue
		var st: Dictionary = _state[k]
		if not st["aktif"]:
			continue        # daha kapıda, sözünü söylüyor
		if k == 0 and not _suren.is_empty() and _suren[0] == "selam":      # oyuncuya bakarak selam verir (alet panosuna "İyi sabahlar" diyordu)
			Person.Donus.bak_yaz(a, player.camera.global_position, 0.3)
		if not (st["gel"] as Array).is_empty():
			_walk(a, st["gel"], st["gel_hiz"], delta)      # yakaladığı oyuncunun yanına (_caught)
		elif st["wait"] > 0.0:
			st["wait"] -= delta
			if a.look_target == null:
				a.rotation.y += sin(GameState.play_time * 2.0 + k) * delta * 1.2
		elif _walk(a, st["path"], 1.6 if st.get("ayrildi", false) else 1.25, delta):
			st["ayrildi"] = false
			# Durakta biraz durup bakınır, sonra bir sonraki durağa (reyonların çevresinden dolanarak)
			st["post"] = (int(st["post"]) + 1) % POSTS[k].size()
			st["path"] = HardwareStore.path(a.position, POSTS[k][st["post"]])
			st["wait"] = 1.5      # Nihat'ın ipucu: "durakta bir buçuk saniye"
		if GameState.autotest and HardwareStore.in_obstacle(a.position, 0.15):
			_through_solid += 1
			if _through_solid == 1:
				printerr("AUTOTEST: ajan %d rafın/tezgâhın içinde: (%.2f, %.2f)" % [k, a.position.x, a.position.z])
		# Görüş: mesafe, açı ve raflar
		# Devriyeye çıkan görür. Uyarı sözü bitene dek dikkat en çok 0,9'a dolar: çubuk uyarır, ceza gelmez
		if not _busy and not GameState.autotest:
			var eye := a.global_position + Vector3(0, 1.5, 0)
			var p := player.global_position
			var dv := p - a.global_position
			dv.y = 0
			var fwd := Vector3(sin(a.rotation.y), 0, cos(a.rotation.y))
			var seen: bool = dv.length() < VIEW_DIST and rad_to_deg(fwd.angle_to(dv.normalized())) < VIEW_ANGLE * 0.6 \
				and not HardwareStore.blocked(eye, p) and _yatay(p, HardwareStore.COUNTER_POS + Vector3(-1.3, 0, 0.3)) > KASA_PAYI \
				and not st.get("ayrildi", false)
			st["aware"] = clampf(float(st["aware"]) + (delta * 1.5 * _alert if seen else -delta * 0.6), 0.0, 1.0 if _uyarildi else 0.9)
			worst = maxf(worst, st["aware"])
			if st["aware"] >= 1.0:
				st["aware"] = 0.0
				_caught(a)
	hud.set_chase(tr("UI_CH8_AWARE") if worst > 0.01 else "", worst)


## Ajan durduğu yerde kalır: devriye döngüsü onu yürütmez (_devriye'ye dek)
func _dur(a: Person) -> void:
	var k := _agents.find(a)
	if k >= 0:
		_state[k]["wait"] = INF


## Duran ajanlar bulundukları yerden devriyelerini sürdürür
func _devriye() -> void:
	for k in _agents.size():
		if is_instance_valid(_agents[k]):
			_agents[k].look_target = null
			_state[k]["aware"] = 0.0
			_state[k]["wait"] = 1.0
			_state[k]["path"] = HardwareStore.path(_agents[k].position, POSTS[k][_state[k]["post"]])


static func _yatay(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Oyuncu bu noktadaki kişiyi görmüyor mu: gövdesinin iki yanı da rafın ardında ya da nokta oyuncunun arkasında
func _gorunmez(p: Vector3) -> bool:
	var pp := player.global_position
	var d := Vector3(p.x - pp.x, 0, p.z - pp.z)
	if d.length() < 1.0:
		return false
	if (-player.global_transform.basis.z).angle_to(d) > deg_to_rad(80.0):
		return true
	var yan := d.normalized().cross(Vector3.UP) * 0.35
	return HardwareStore.blocked(pp, p) and HardwareStore.blocked(pp, p + yan) and HardwareStore.blocked(pp, p - yan)


## Yakalayanın yürüyüşü: rafların, tezgâhın çevresinden dolanır, oyuncunun 1,3 m önünde biter (düz çizgide yürüyüp rafları
## delerek geliyordu). Konuşacak olan öteki koridordaysa oyuncunun göremediği en yakın köşeden başlar: donuk bekleyiş kısa
## sürer. Boş dönerse zaten yanındadır.
func _yanina(a: Person) -> Array:
	var pp := player.global_position
	var iz: Array = [Vector3(a.global_position.x, a.position.y, a.global_position.z)]      # 20 cm'de bir nokta
	var hedef := pp
	for r: float in [0.0, 0.3, 0.6, 0.9, 1.2]:      # oyuncu askıya, vitrine, duvara sokulduysa en yakın yürünür yer
		var bulundu := false
		for i in 8:
			hedef = pp + Vector3(0, 0, r).rotated(Vector3.UP, TAU * i / 8.0)
			if not HardwareStore.in_obstacle(hedef, 0.05):
				bulundu = true
				break
		if bulundu:
			break
	if _yatay(iz[0], pp) <= 1.35 and not HardwareStore.blocked(iz[0], pp):
		return []
	for q: Vector3 in HardwareStore.path(iz[0], hedef):
		var bas: Vector3 = iz[-1]
		var n := maxi(1, ceili(_yatay(bas, q) / 0.2))
		var bitti := false
		for j in range(1, n + 1):
			var r := bas.lerp(Vector3(q.x, bas.y, q.z), float(j) / n)
			iz.append(r)
			if _yatay(r, pp) <= 1.3 and not HardwareStore.blocked(r, pp):
				bitti = true
				break
		if bitti:
			break
	if iz.size() > 23 and _gorunmez(iz[0]):      # 4,5 m'den uzun yol
		for i in range(iz.size() - 9, 2, -1):
			if _gorunmez(iz[i]) and _gorunmez(iz[i - 2]):
				var once: Vector3 = iz[i - 2]
				a.discount_move(once - a.global_position)      # ışınlama yürüme sayılmaz
				a.global_position = once
				iz = iz.slice(i - 2)
				break
	return iz.slice(1)


## Konuşacak ajan rafın ardındaysa görünen ilk yere yürür, oyuncu ona döner (ses boş reyondan geliyordu)
func _gorunsun(a: Person) -> void:
	var k := _agents.find(a)
	if k < 0 or Stage.fast():
		player.face(a.global_position + Vector3(0, 1.5, 0))
		return
	if HardwareStore.blocked(a.global_position, player.global_position):
		var yol := _yanina(a)
		var son := 0
		while son < yol.size() - 1 and HardwareStore.blocked(yol[son], player.global_position):
			son += 1
		yol = yol.slice(0, son + 3)      # rafın ucunu iki adım geçer: bütün gövdesi görünür
		_state[k]["gel_hiz"] = clampf(yol.size() * 0.2 / 1.6, 1.8, YANINA_HIZ.y)
		_state[k]["gel"] = yol
		if not yol.is_empty():
			Stage.oyuncu_don(player, yol[-1] + Vector3(0, 1.5, 0), 0.6)
		var sn := 0.0
		while is_instance_valid(a) and not (_state[k]["gel"] as Array).is_empty() and sn < YANINA_SN:
			await get_tree().process_frame
			sn += get_process_delta_time()
		_state[k]["gel"] = []
	if is_instance_valid(a):
		await Stage.oyuncu_don(player, a.global_position + Vector3(0, 1.5, 0), 0.35)


func _caught(agent: Person) -> void:
	if _busy:
		return
	_busy = true
	_sozu_kes()
	for st: Dictionary in _state:
		st["aktif"] = true
	player.frozen = true
	_catches += 1
	_clock += CAUGHT_PENALTY
	_update_objective()            # sayaç ve saat yakalanma anında (bir adım geride kalıyordu: oyun 2/3 ile bitiyordu)
	player.shake(0.3)
	# Konuşan, repliğin kaydedildiği ajandır (altyazıda Ajan 12/b, seste Ajan 7/c çıkıyordu): o ajana dönülür
	var key := _basket_key("D8_A_CAUGHT_%d" % mini(_catches, MAX_CATCHES))
	var spk := "SPK_AGENT2" if key.begins_with("D8_A_CAUGHT_2") and key != "D8_A_CAUGHT_2_EMPTY" else "SPK_AGENT1"
	# Gören ajan ışığını oyuncunun üstünde tutup yerinde durur (konuşan ötekiyse devriyesine devam edip gidiyordu)
	agent.look_target = player
	player.face(agent.global_position + Vector3(0, 1.5, 0))
	for a in _agents:
		_dur(a)
		if is_instance_valid(a) and a.get_meta("speaker", "") == spk:
			agent = a
	# Konuşan yürüyüp karşına gelir, omzuna dokunur (7 m öteden bağırıyordu; Bölüm 4 dersi)
	var yol := _yanina(agent)
	if not yol.is_empty():
		_clear_line(agent, yol[-1])
		var k := _agents.find(agent)
		if Stage.fast() or k < 0:
			agent.discount_move(yol[-1] - agent.global_position)
			agent.global_position = yol[-1]
		else:
			var st: Dictionary = _state[k]
			agent.look_target = null      # yürürken yoluna bakar, varınca oyuncuya döner
			var boy := _yatay(agent.global_position, yol[0])
			for i in yol.size() - 1:
				boy += _yatay(yol[i], yol[i + 1])
			st["gel_hiz"] = clampf(boy / YANINA_SN, YANINA_HIZ.x, YANINA_HIZ.y)
			st["gel"] = yol
			var sn := 0.0
			while is_instance_valid(agent) and not (st["gel"] as Array).is_empty():
				await get_tree().process_frame
				sn += get_process_delta_time()
				if sn > YANINA_SN * 2.0:      # yolu kapandı: olduğu yerden konuşur, oyuncu beklemez
					st["gel"] = []
					break
				# Gelen ajan gözle izlenir (kamera ilk gördüğü yöne bakıp kalıyordu, ajan kadraja yandan giriyordu)
				if is_instance_valid(agent) and not HardwareStore.blocked(agent.global_position, player.global_position):
					var y := _bakis_acisi(agent.global_position + Vector3(0, 1.5, 0))
					var w := 1.0 - exp(-5.0 * get_process_delta_time())
					player.rotation.y = lerp_angle(player.rotation.y, y.x, w)
					player.camera.rotation.x = lerpf(player.camera.rotation.x, y.y, w)
	agent.look_target = player
	await Stage.oyuncu_don(player, agent.global_position + Vector3(0, 1.5, 0), 0.35)
	Stage.reach(agent, Stage.player_arm(player, true), 0.6, true)      # boş eliyle: fener tutan eli uzanıyor, cam parmaklarını yakıyordu
	if _catches >= MAX_CATCHES:
		_sepete_el_koy(agent)
	var once := _soylenen
	await _say(spk, key)
	if GameState.autotest and _soylenen != once:
		_bot_kusur("akan söz yakalanmanın üstüne bindi")
	if _catches >= MAX_CATCHES:
		_busy = false
		await _fail("caught", agent)
		return
	# "Kasaya buyurun": ajan kolundan tutup reyonlardan yürütür (kararıp 3 m öteye ışınlanıyordu). "Kasadayım" sözü kasada söylenir
	if Stage.fast():
		player.global_position = KASA
		player.face(Vector3(0, 1.4, -8.0))
	else:
		_fener(agent, false)      # fenerini cebine koyar, o eliyle kolundan tutar (fener elinden kopup havada kalıyor, camı parmaklara giriyordu)
		await Yakalanma.geri(self, KASA, {"tutan": agent, "doner": false, "kisa": 60.0, "bak": Vector3(0, 1.4, -8.0)})
		if is_instance_valid(agent):
			_fener(agent, true)
	_kasayi_bosalt()
	# "Kasadayım..." yürürken söylenir (oyuncu kendi sözü bitene dek donuk bekliyordu)
	_sira = _sira.filter(func(s: Array) -> bool: return s[0] != "ceza")
	_sira.push_front(["ceza", "SPK_HIKMET", "D8_H_CAUGHT_%d" % _catches])
	_devriye()
	for k in _agents.size():      # kasadan ayrılan ajan durağına varana dek arkasına bakmaz
		_state[k]["ayrildi"] = not Stage.fast() and is_instance_valid(_agents[k]) and _yatay(_agents[k].global_position, KASA) < VIEW_DIST + 0.5
	_update_objective()
	player.frozen = false
	_busy = false


## "Sepetinize el konulmuştur": sepet Hikmet'in elinden ajanın sol eline geçer, kulbundan tutulur; feneri cebine koyar (sağ eli kolunda)
func _sepete_el_koy(agent: Person) -> void:
	await _bekle_sn(1.1)
	if not is_instance_valid(agent) or not is_instance_valid(_sepet) or not _sepet_elde:
		return
	_elden_cikar()
	_fener(agent, false)
	var kol := Node3D.new()
	kol.name = "SepetTut"
	kol.set_meta("esya_tur", "bucket")      # Kavrama: kulpu saran yumruk
	agent._elbow_l.add_child(kol)
	kol.position = Vector3(0, -0.285, 0.02)
	kol.rotation.y = PI * 0.5
	Sepet.kulp(_sepet, true)
	_sepet.reparent(kol)
	Audio.sfx("al", -12.5, 1.14)
	await _tasi(_sepet, Transform3D(Basis(), Vector3(0, -Sepet.KULP_UST, 0)), 0.6)


## p'ye bakmak için gereken dönüş (x: gövdenin yönü, y: başın eğimi); bakışı değiştirmez
func _bakis_acisi(p: Vector3) -> Vector2:
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	player.face(p)
	var son := Vector2(player.rotation.y, player.camera.rotation.x)
	player.rotation.y = y0
	player.camera.rotation.x = x0
	return son


## Kasanın önünü gören ajan kendi devriyesinin arka durağına yollanır. Yoksa oyuncu bırakılır bırakılmaz, daha kımıldayamadan
## bir kez daha yakalanıyordu. Görüş, süre ve ceza aynı
func _kasayi_bosalt() -> void:
	for k in _agents.size():
		var a := _agents[k]
		if not is_instance_valid(a):
			continue
		a.look_target = null
		if _yatay(a.global_position, KASA) > VIEW_DIST + 0.5 or HardwareStore.blocked(a.global_position, KASA):
			continue
		for i in POSTS[k].size():
			var d: Vector3 = POSTS[k][i]
			if d.z < -13.0:
				if Stage.fast():
					a.discount_move(Vector3(d.x, a.position.y, d.z) - a.position)
					a.position = Vector3(d.x, a.position.y, d.z)
					a.rotation.y = PI
				_state[k]["post"] = i
				break


# ---------------------------------------------------------------- ürünler

func _pick(id: String) -> void:
	if _busy or _have.has(id) or not id in _needed or not _alinabilir(id):
		return
	_busy = true                   # yalnız uzanıp sepete koyarken (bir saniye): görüş ve saat söz boyunca durmaz
	if not _uzandi:                # ilk uzanışta ajanlar içerideyse görmeye başlar, uyarı sözü sıradakinin önüne geçer
		_uzandi = true
		if _ajan_icerde:
			_ajan_ac(0)
	hud.set_prompt("")
	await _sepete_koy(id)
	_have[id] = true
	_busy = false
	_update_objective()
	_aldim.append("D8_H_GOT_" + id.to_upper())      # yürürken, sırası gelince söylenir
	_ajan_hazir = false
	_on_focus(player.focus_id)


## Raftan alır: sağ el parçaya uzanır, parça elin önünden geçip koldaki sepete iner ve orada kalır
func _sepete_koy(id: String) -> void:
	var n: Node3D = store.part_nodes.get(id)
	if n == null or not is_instance_valid(n) or Stage.fast() or not _sepet_elde:
		store.take_part(id)
		if is_instance_valid(_sepet):
			Sepet.koy(_sepet, id)
		return
	if GameState.autotest:
		player.face(n.global_position)
	SagUzan.tasi(player, n, Sepet.tutus(id, n, player.camera), 0.26 + 0.56)      # parça elinde gider (tek başına uçuyordu)
	await _bekle_sn(0.26)
	store.part_nodes.erase(id)
	Audio.sfx("esya_koy", -10.5, 1.07)
	store.bare_part(n)
	n.reparent(_sepet)
	await _ucur(n, Sepet.yer(id), _sepet.transform.affine_inverse() * Vector3(0.08, -0.12, -0.50), 0.6)
	Sepet.otur(_sepet, id, n)
	Audio.sfx("land_pot", -16.0, 1.4)


## Testin gerçek hızlı koşusunda da süren bekleme (_wait testte tek kare)
func _bekle_sn(s: float) -> void:
	if Stage.fast():
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout


func _talk_cemil() -> void:
	if _busy:
		return
	_sozu_kes()
	if phase == "store" and _all_parts():
		await _checkout()
		return
	# Bandın yeri daha söylenmediyse önce onu söyler (oyuncu serbest): "Bir de bant lazım" / "Bant mı? Bitti."
	if not _sirada("bant").is_empty() and not _bant_one:
		_bant_one = true
		_update_objective()
		return
	_busy = true
	player.frozen = true
	await hud.soz_bitsin()
	if phase == "store" and not _tea_used and _agents.size() > 0:
		var c := await hud.choose(["UI_CH8_TEA", "UI_CH8_HINT"], 0.0, 0 if GameState.autotest else 1)
		if c == 0:
			await _tea_break()
			player.frozen = false
			_busy = false
			return
	# Cemil yalnız bu gece rafta olan parçaları tarif eder (hepsini anıyordu, kaldırılanları da)
	for id in _needed:
		if not _have.has(id) and _alinabilir(id) and tr("D8_C_HINT_" + id.to_upper()) != "D8_C_HINT_" + id.to_upper():
			await _say("SPK_CEMIL", "D8_C_HINT_" + id.to_upper())
	await _say("SPK_CEMIL", "D8_C_HINT_END")
	player.frozen = false
	_busy = false


## Cemil ajanlara çay ikram eder (bir kez): ikisi tezgâha gider, TEA_SECONDS boyunca sırtları reyonlara dönük
## çay içer; fenerler tezgâha bakar. Oyuncu bu arada rahat toplar.
const TEA_SECONDS := 18.0
## Tezgâhın kapı tarafı: ödeme yapılacak yer boş kalır
const CAY_YERI := [Vector3(4.05, 0, -1.17), Vector3(4.05, 0, -2.2)]      # 0,8 m'de kolları birbirinin göğsüne giriyordu
var _bardak: Array = [null, null]
var _tea_used := false
var _tea_left := 0.0


func _tea_break() -> void:
	_tea_used = true
	_bardak_koy()
	await _say("SPK_CEMIL", "D8_C_TEA_OFFER")
	await _say("SPK_AGENT1", "D8_A1_TEA")
	_tea_left = TEA_SECONDS
	for k in _agents.size():
		var a := _agents[k]
		if is_instance_valid(a):
			_state[k]["tea"] = HardwareStore.path(a.position, CAY_YERI[k])
			a.look_target = null
	if GameState.autotest:
		await hud.say("SPK_HIKMET", "D8_H_TEA")
	else:      # oyuncu serbest: söz raflara dönerken akar (mola zaten yalnız serbestken yanar, 18 sn aynıdır)
		hud.soz_akisi([["SPK_HIKMET", "D8_H_TEA"]], {"is": true})


## Cemil iki ince belli bardağı tezgâhın kapı tarafına koyar
func _bardak_koy() -> void:
	Audio.sfx("tea_stir", -10.0)
	for k in 2:
		if is_instance_valid(_bardak[k]):
			continue
		var b := Handover.tea_glass()
		store.add_child(b)
		_bardak[k] = b
		var son := Vector3(4.64, 1.112, CAY_YERI[k].z - 0.05)
		if Stage.fast():
			b.position = son
			continue
		# Cemil tezgâhın altından çıkarıp tablanın üstünde müşteri kenarına iter (havada uçmaz)
		b.position = Vector3(5.42, 0.96, -2.36)
		var tw := b.create_tween()
		tw.tween_interval(0.5 + k * 0.9)
		if k == 0:
			tw.tween_callback(func() -> void: Stage.reach(store.cemil, store.to_global(Vector3(4.98, 1.16, -2.30)), 1.2))
		tw.tween_property(b, "position", Vector3(5.34, 1.112, -2.34), 0.22).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "position", Vector3(4.70, 1.112, -2.28), 0.40).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "position", son, 0.12 + absf(son.z + 2.28) * 0.35).set_trans(Tween.TRANS_SINE)


## Tezgâha varan ajan fenerini söndürüp cebine koyar, bardağını alır, yudum yudum içer
func _cay_ic(k: int, delta: float) -> void:
	var st: Dictionary = _state[k]
	var a := _agents[k]
	if a.rig == null:
		return
	if not st.get("cayda", false):
		st["cayda"] = true
		st["yudum"] = 1.3 + k * 0.8
		_fener(a, false)
		# Bardak tezgâhtan sağ eline geçer, mola bitene dek orada (el boş kalkıyordu)
		var b: Node3D = _bardak[k]
		if is_instance_valid(b):
			var yer := b.global_position
			b.set_meta("esya_tur", "duz")
			a.rig.hold_item(b, false, false)
			if b.is_inside_tree():
				b.global_position = yer
				b.create_tween().tween_property(b, "position", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_SINE)
	st["yudum"] = float(st["yudum"]) - delta
	if float(st["yudum"]) > 0.0 or _tea_left < 1.6:
		return
	st["yudum"] = 3.6 + k * 0.5
	a.rig.emote("sip")


func _cay_birak(k: int) -> void:
	if k >= _state.size() or not _state[k].get("cayda", false):
		return
	_state[k]["cayda"] = false
	var b: Node3D = _bardak[k]
	if is_instance_valid(b) and is_instance_valid(store):
		b.reparent(store)
		_tasi(b, Transform3D(Basis(), Vector3(4.64, 1.112, CAY_YERI[k].z - 0.05)), 0.3)
	if is_instance_valid(_agents[k]):
		if _agents[k].rig:
			_agents[k].rig.release_item()
		_fener(_agents[k], true)


func _fener(a: Person, yanik: bool) -> void:
	var f := a.find_child("Flashlight", true, false) as Node3D
	if f:
		f.visible = yanik
	if a.rig:
		a.rig.beam_arm = yanik


## Sabit hattan Nihat'ı ara (kartvizit Bölüm 3'te bırakıldıysa).
func _phone(auto_pick := -1) -> void:
	if _busy or _called:
		return
	_busy = true
	_sozu_kes()
	await hud.soz_bitsin()
	if not GameState.flags.get("nihat_card", false):
		hud.bark("SPK_HIKMET", "D8_H_NO_CARD", 3.0)
		_busy = false
		return
	player.frozen = true
	var ph := store.get_node_or_null("Phone") as Node3D
	if ph:
		player.face(ph.global_position)         # tezgâhtaki sabit hat (kamera kapıya bakıyordu)
	await _tezgaha_koy()                   # sepet tezgâha: el karta ve ahizeye kalır (kart çıkınca sepet elsiz, havada kalıyordu)
	await _h("D8_H_PHONE")
	var c := await hud.choose(["UI_CH8_CALL", "UI_CH8_NO_CALL"], 0.0, auto_pick if auto_pick >= 0 else 1)
	if c != 0:
		await _sepet_al()
		player.frozen = false
		_busy = false
		return
	_called = true
	player.show_prop("card", 1.6)          # Nihat'ın kartvizitindeki numara
	# Tezgâhtaki ahize kalkar, kulağa gider (el boştu, ahize tezgâhta duruyordu; kart elde olunca el hareketi de çıkmıyordu)
	var hs := ph.get_node_or_null("Ahize") as Node3D if ph else null
	if hs:
		hs.visible = false
	player.show_prop("handset", 60.0)
	Audio.sfx("radio_beep", -14.0, 0.7)   # çevir sesi
	GameState.flags["ch8_called"] = true
	GameState.flags["hn_rel"] = mini(2, int(GameState.flags.get("hn_rel", 0)) + 1)
	GameState.flags["sadakat"] = int(GameState.flags.get("sadakat", 60)) - 5
	await _h("D8_H_CALL_1")
	await _say("SPK_NIHAT", "D8_N_CALL_2")
	await _h("D8_H_CALL_3")
	if GameState.flags.get("nihat_rulefree", false):
		await _say("SPK_NIHAT", "D8_N_RULEFREE")
		# Çağrıyı alan ajanlar durur; çay molasındalarsa mola biter ("Ajanlar çayda" sayacı onlar gittikten sonra da kalıyordu)
		_tea_left = 0.0
		hud.set_chase("", 0.0)
		for a in _agents:
			_dur(a)
		for a in _agents:
			if is_instance_valid(a) and a.get_meta("speaker", "") == "SPK_AGENT1":
				await _gorunsun(a)     # geri çağrılan ajanlar konuşurken kadrajda
		await _say("SPK_AGENT1", "D8_A1_RECALL")
		await _say("SPK_AGENT2", "D8_A2_RECALL_TEA" if _tea_used else "D8_A2_RECALL")     # çay içildiyse "sonra içeriz" denmez
		_ajanlar_gider()                   # kapıdan çıkıp minibüse binerler
		GameState.flags["ch8_agents_recalled"] = true
	else:
		await _say("SPK_NIHAT", "D8_N_HINT")
		await _h("D8_H_CALL_END")
	player.drop_prop()                     # ahize yerine
	if is_instance_valid(hs):
		hs.visible = true
	Audio.sfx("land_pot", -16.0, 1.6)
	hud.set_prompt("")         # arama bitince "telefon" istemi kalıyordu
	await _sepet_al()
	player.frozen = false
	_busy = false


# ---------------------------------------------------------------- sonlar

func _checkout() -> void:
	_busy = true
	phase = "checkout"
	player.frozen = true
	hud.set_chase("", 0.0)
	_saat_yaz()
	hud.set_objective("")          # "Hepsi tamam: Cemil'e öde" garajda ve rozet sahnesinde kalıyordu
	if GameState.autotest and player.global_position.distance_to(store.cemil.global_position) > 3.0:
		player.global_position = HardwareStore.COUNTER_POS + Vector3(-1.3, 0.05, 0.4)     # bot tezgâha gelir
	player.face(store.cemil.global_position + Vector3(0, 1.34, 0))      # Cemil de önündeki defter de kadrajda
	# İki eli de iş görüyor (sepet, tezgâh): yedek kumanda cepte (Cemil'e kumanda uzatıyor gibi duruyordu)
	player.set_holding_remote(false)
	# Müşteri ödüyor, kontrol bitti: ajanlar minibüse döner (soygun planı onların yanında yüksek sesle anlatılıyordu)
	_ajanlar_gider()
	await _tezgaha_koy()
	# Cemil sepette ne görüyorsa onu sayar: soygun yolunda makas/laminasyon/yağmurluk, bandı olmayan için bant yok
	var pay := "D8_C_PAY"
	if machine == "confiscated":
		pay = "D8_C_PAY_HEIST"
	elif not "tape" in _needed:
		pay = "D8_C_PAY_NOTAPE"
	await _say("SPK_CEMIL", pay)
	# "Yazar mısın? Veresiye.": Cemil önündeki defteri açar, kalemi alır; "Kırk yıldır yazıyorum" derken yazar. Para yok, kasa kapalı
	if store.defter != null:
		store.defter.ac()
	await _h("D8_H_PAY")
	if store.defter != null:
		store.defter.yaz()
	if machine != "confiscated" and not GameState.autotest:
		await _kapidan_cik()
		return
	await _say("SPK_CEMIL", "D8_C_PAY2")
	if store.defter != null:
		store.defter.birak()
	if machine == "confiscated":
		await _disari_ciksinlar(9.0)
		await _heist_finale()
	else:
		await _sepet_al()
		await _garage_finale()
	_busy = false


## "Git Hikmet, ne yapıyorsan yap": Cemil yazarken Hikmet sepetini alır, dükkândan kendi ayağıyla çıkar (tezgâhta donuk dinleyip
## karartmayla garaja konuyordu)
func _kapidan_cik() -> void:
	hud.soz_akisi([["SPK_CEMIL", "D8_C_PAY2"]], {"is": true})
	await _sepet_al()
	hud.set_objective(tr("UI_OBJ8_GARAJ"), Vector3(0, 1.4, HardwareStore.DOOR_Z + 1.4))
	player.frozen = false
	while player.global_position.z < HardwareStore.DOOR_Z + 0.7:
		await get_tree().process_frame
	hud.set_objective("")
	await hud.soz_bitsin()
	player.frozen = true
	if store.defter != null:
		store.defter.birak()
	await _garage_finale()
	_busy = false


## Makineye el konulmuştu: laminasyonla sahte Büro kartı. 8.3
func _heist_finale() -> void:
	await _h("D8_H_BADGE_1")
	await hud.fade_to(1.0, 0.5)
	var foto := await _vesikalik()
	await hud.card([[tr("UI_CH8_BADGE"), 34, Color("f2e6c9")], [tr("UI_CH8_BADGE_SUB"), 20, Color(1, 1, 1, 0.75)]], 2.4)
	hud.clear_card()
	# Laminasyondan çıkan kart elde: pijamalı fotoğraf, "AJAN H.", mühür yerine bardak izi. Sözler bitene dek elde kalır
	var kart := Sepet.kart(foto)
	player.hold_model(kart)
	kart.position = Vector3(0.06, -0.50, -0.42)
	kart.rotation_degrees = Vector3(-10, 10, 5)
	await hud.fade_to(0.0, 0.5)
	var hz := 0.05 if Stage.fast() else 1.0
	var tw := create_tween()
	tw.tween_property(kart, "position", Vector3(-0.17, -0.055, -0.36), 0.4 * hz).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(kart, "rotation_degrees", Vector3(0, 12, 1), 0.4 * hz)
	await _say("SPK_CEMIL", "D8_C_BADGE")
	# "Bu gece depolarına giriyorum": camın ardındaki minibüse bakar; kart aşağı iner, elde kalır
	create_tween().tween_property(kart, "position", Vector3(-0.24, -0.17, -0.42), 0.5 * hz).set_trans(Tween.TRANS_SINE)
	Stage.oyuncu_don(player, HardwareStore.van_yeri() + Vector3(0.6, 1.5, 0), 0.8, 30.0)
	await _h("D8_H_BADGE_2")
	await _h("D8_H_BADGE_3")
	if player.has_meta("bakis_tut"):
		player.remove_meta("bakis_tut")
	player.drop_prop()
	await _sepet_al()      # yazılan malzeme tezgâhta kalmaz
	GameState.flags["depot_plan"] = true
	_outcome = "8.3"


## Karttaki fotoğraf: portre stüdyosundaki Hikmet (gözlüklü, pijamalı) tek kare çekilir. Testte portre yok
func _vesikalik() -> Texture2D:
	return null if GameState.autotest or hud._studio == null else await hud._studio.vesikalik("SPK_HIKMET")


## Tamir tamam: garaj, 07:10. ⏱ Makineye bin ya da kal.
func _garage_finale() -> void:
	phase = "garage"
	await hud.fade_to(1.0, 0.6)
	await GameState.kurulum_perdesi_bekle(scene_file_path, "garaj")
	var gone: Array = []
	gone.append_array(_agents)
	gone.append_array(_leaving)
	for a in gone:
		if is_instance_valid(a):
			a.queue_free()      # geri çağrılıp kapıya yürüyenler de (garajın duvarının içinde kalıyorlardı)
	_agents.clear()
	_leaving.clear()
	store.queue_free()
	store = null
	garage = Garage.new()
	add_child(garage)
	player.set_holding_remote(GameState.flags.get("backup_remote", false))      # tezgâhta cebe girmişti
	_wall_gun = garage.add_shotgun()
	garage.spin = 0.0
	garage.panel_screen.text = "----"
	if "glass" in _needed:
		garage.panel_catlat()          # Bölüm 1'de tekmeyle çatlayan cam: yenisi takılacak
	garage.gidenler_rafta_yok()
	_garaj_esyasi()
	player.global_position = Garage.SPAWN_POS + Vector3(0, 0.05, 0)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	await GameState.kurulum_perdesi_kapat()
	# Kartta oyuncunun gerçek saati: dükkândan çıkış + 15 dk yol + 40 dk tamir ("Kırk dakikada" sözü). En geç 07:10 (Bölüm 13
	# aynı sabah 07:15'te başlar), ama dükkândan çıkış saatinden geri kalmaz
	var at := maxf(minf(_clock + 55.0, 430.0), minf(_clock, END_MIN - 1.0))
	await hud.card([[tr("UI_CH8_GARAGE") % ["%02d:%02d" % [int(at) / 60, int(at) % 60], int(END_MIN) - int(at)], 30, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	hud.set_objective("")          # dükkânın "Cemil'e öde" hedefi garajda kalıyordu
	await hud.fade_to(0.0, 0.8)
	await _parcalari_tak()
	await _kol_cek()
	garage.machine_light.light_energy = 1.5
	garage.panel_screen.text = "1453"
	# Halkalar hızlanırken konuşulur, oyuncu serbest: telsizi kendisi açar, makinenin başına döner (karara dek 21 sn hedefsiz dinleniyordu)
	if not Stage.fast():
		create_tween().tween_property(garage, "spin", 2.0, 14.0)
	player.frozen = false
	if GameState.autotest:
		await hud.soz_akisi([["SPK_HIKMET", "D8_H_G2"]])
	else:
		hud.soz_akisi([["SPK_HIKMET", "D8_H_G2"]])
	await _telsiz_ac()
	hud.set_objective(tr("UI_OBJ8_BACK"), Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	hud.soz_akisi([["SPK_HIKMET", "D8_H_G4"]])
	while not GameState.autotest and _yatay(player.global_position, Garage.PLATFORM_POS) > 2.3:
		await get_tree().process_frame
	hud.set_objective("")          # vardı: söz sürerken "başına dön" yazısı 6 sn daha duruyordu
	await hud.soz_bitsin()
	player.frozen = true
	# ⏱ Büyük karar
	var pick := 0 if GameState.autotest_variant == "ride" else 1
	var c := await hud.choose(["UI_CH8_RIDE", "UI_CH8_STAY"], 10.0, pick)
	if c == 0:
		await _ride()
		_outcome = "8.4"
	else:
		await _h("D8_H_STAY")
		_outcome = "8.1"


var _telsiz: Node3D
var _terlik: Node3D


## Tezgâhtaki telsiz (Bölüm 5'teki yerinde) ve sandalyenin yanındaki yedek terlik
func _garaj_esyasi() -> void:
	_telsiz = Node3D.new()
	_telsiz.position = Vector3(-3.35, 0.9, -0.35)
	_telsiz.rotation_degrees.y = 90
	garage.add_child(_telsiz)
	Esya.telsiz(_telsiz)
	_terlik = Sepet.terlik_cifti()
	garage.add_child(_terlik)
	_terlik.position = Vector3(-1.76, 0.004, -0.66)
	_terlik.rotation.y = 0.35


## Bakılan kutuda E'ye basılana dek bekler (testte bot oraya geçer). tik: beklerken her karede
func _e_bekle(id: String, istem: String, bot: Vector3, bak: Vector3, tik := Callable()) -> void:
	if GameState.autotest:
		player.global_position = bot
		player.face(bak)
		await _bekle_sn(0.7)
		await _bot_odak(id)
		return
	while not (player.focus_id == id and Input.is_action_just_pressed("interact")):
		hud.set_prompt(istem if player.focus_id == id else "")
		if tik.is_valid():
			tik.call()
		await get_tree().process_frame
	hud.set_prompt("")


## Bot, gerçek oyuncunun E'ye basacağı kutunun odak aldığını denetler: almazsa oyuncu orada sonsuza dek takılır
func _bot_odak(id: String) -> void:
	for i in 30:
		if player.focus_id == id:
			return
		await get_tree().physics_frame
	_bot_kusur("'%s' kutusu odak almıyor (odak: '%s')" % [id, player.focus_id])


var _kusur := 0


func _bot_kusur(ne: String) -> void:
	_kusur += 1
	printerr("AUTOTEST: ", ne)


## Sepetteki parçaları oyuncu kendi eliyle takar: kondansatör sol bobine, anten ve cam panele, bant sağ bobine. Her parça makinede
## kalır, yerine oturunca makine kıvılcım atar. "Yerine... yerine..." sözü ilk parçada başlar
func _parcalari_tak() -> void:
	var soz := "D8_H_G1" if "tape" in _needed else "D8_H_G1_NOTAPE"
	var panel_kutu := garage.panel_node.find_child("Interact_panel", false, false) as StaticBody3D
	if panel_kutu:
		panel_kutu.collision_layer = 0
	var kutular := {}
	var takildi := {}
	for id: String in _needed:
		var b := Vector3(0.55, 0.34, 0.30) if id in ["antenna", "glass"] else Vector3(0.56, 0.75, 0.50)
		kutular[id] = Props.interactable(garage, "tak:" + id, b, Sepet.takma_yeri(id, garage))
	var basladi := false
	player.frozen = false
	if Stage.fast():
		for id: String in _needed:
			var y := Sepet.takma_yeri(id, garage)
			player.global_position = Vector3(y.x * 0.8, 0.05, y.z + 1.25)
			player.face(y)
			await _bot_odak("tak:" + id)
			(kutular[id] as Node).queue_free()
		await _h(soz)
		for id: String in _needed:
			Sepet.bitir(id, garage)
		await _sepet_birak(garage, Vector3(2.2, 0.0, -0.25), 0.4)
		if panel_kutu:
			panel_kutu.collision_layer = 2
		return
	_takma_hedefi(takildi)
	while takildi.size() < _needed.size():
		var id := ""
		if GameState.autotest:
			for q: String in _needed:
				if id == "" and not takildi.has(q):
					id = q
			var y := Sepet.takma_yeri(id, garage)
			await _e_bekle("tak:" + id, "", Vector3(y.x * 0.8, 0.05, y.z + 1.25), y)
		else:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			if player.focus_id.begins_with("tak:"):
				id = player.focus_id.trim_prefix("tak:")
			if id == "" or takildi.has(id):
				hud.set_prompt("")
				continue
			hud.set_prompt(tr("UI_PROMPT8_MOUNT") % tr(PART_KEYS[id]))
			if not Input.is_action_just_pressed("interact"):
				continue
		hud.set_prompt("")
		takildi[id] = true
		(kutular[id] as Node).queue_free()
		if not basladi:
			basladi = true
			hud.soz_akisi([["SPK_HIKMET", soz]], {"is": true})
		await _tak(id)
		_takma_hedefi(takildi)
	hud.set_objective("")
	await _sepet_birak(garage, _bos_zemin(), player.rotation.y + 0.4)
	await hud.soz_bitsin()
	if panel_kutu:
		panel_kutu.collision_layer = 2


func _takma_hedefi(takildi: Dictionary) -> void:
	var ids: Array = []
	var names := {}
	for id: String in _needed:
		ids.append("tak:" + id)
		names["tak:" + id] = ("✓ " if takildi.has(id) else "") + tr(PART_KEYS[id])
	hud.set_objective(tr("UI_OBJ8_MOUNT"), null, 0.0, hud.spots(ids, func(q): return takildi.has(str(q).trim_prefix("tak:")), names, 0.0))


## Boş sepetin konacağı yer: iki açık noktadan oyuncuya yakın olanı
func _bos_zemin() -> Vector3:
	var a := Vector3(2.2, 0.0, -0.25)
	var b := Vector3(-1.75, 0.0, 0.35)
	return a if _yatay(player.global_position, a) < _yatay(player.global_position, b) else b


func _tak(id: String) -> void:
	var n := Sepet.parca(_sepet, id)
	var yer := Sepet.takma_yeri(id, garage)
	if n == null:
		Sepet.bitir(id, garage)
		return
	var bant := id == "tape"
	SagUzan.tasi(player, n, Sepet.tutus(id, n, player.camera), 0.26 + 0.55 + (0.95 + 0.38 if bant else 0.0))      # el parçayı sepetten alır, yerine götürür
	await _bekle_sn(0.26)
	n.reparent(garage)
	Audio.sfx("esya_koy", -12.5, 1.07)
	await _ucur(n, Sepet.takili(id, garage), garage.to_local(player.camera.to_global(Vector3(0.10, -0.14, -0.52))), 0.55)
	if bant:
		# Rulo sütunun çevresinde iki tur döner, sargı arkasında kalır
		Audio.sfx("bant", -3.0)
		var t0 := n.transform
		var m := Sepet.SUTUN_SAG
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			var r := Basis(Vector3.UP, k * TAU * 2.0)
			n.transform = Transform3D(r * t0.basis, m + r * (t0.origin - m) + Vector3(0, sin(k * TAU) * 0.07, 0)), 0.0, 1.0, 0.95)
		await tw.finished
	Sepet.bitir(id, garage)
	if bant:            # rulo elle sepete döner
		n.reparent(_sepet)
		await _ucur(n, Sepet.yer(id), _sepet.transform.affine_inverse() * Vector3(0.08, -0.12, -0.50), 0.4)
		n.name = "Rulo"
	elif id == "glass":         # cam çerçevesine oturdu: karton köşeleri çıktı
		n.queue_free()
	Audio.sfx("demir_kucuk", -12.5, 1.21)
	garage._arc(Garage.PLATFORM_POS + Vector3(0, 1.3, 0), yer + Vector3(0, 0.12, -0.10))
	garage.machine_light.light_energy = minf(1.5, garage.machine_light.light_energy + 0.25)


## Telsizi oyuncu açar; Tolga'dan ses gelir ya da gelmez
func _telsiz_ac() -> void:
	var yer := _telsiz.position + Vector3(0, 0.12, 0)
	var kutu := Props.interactable(garage, "telsiz8", Vector3(0.45, 0.50, 0.50), yer)
	hud.set_objective(tr("UI_OBJ8_RADIO"), yer, 0.35)
	await _e_bekle("telsiz8", tr("UI_PROMPT8_RADIO"), Vector3(-2.45, 0.05, -0.1), yer)
	kutu.queue_free()
	hud.set_objective("")
	SagUzan.uzan(player, garage.to_global(yer))
	Audio.sfx("radio_static", -14.0)
	await _bekle_sn(0.5)
	await hud.soz_bitsin()           # "Halkalar dönüyor. Panel: 1453" yarıda kesilmez, telsiz cızırdar
	if GameState.telsiz_bag > 0:
		hud.set_objective(tr("UI_OBJ8_DINLE"), yer, 0.35)      # 8 sn hedefsiz dinleniyordu
		var ch6: String = GameState.chapter_outcomes.get(6, "6a.1")
		await hud.soz_akisi([["SPK_TOLGA", "D8_T_RADIO_B" if ch6.begins_with("6b") else "D8_T_RADIO_A"]])
		hud.set_objective("")
		await hud.soz_akisi([["SPK_HIKMET", "D8_H_G3"]])
	else:
		await hud.soz_akisi([["SPK_HIKMET", "D8_H_G3_NO"]])


## Tamir ettiği makineyi Hikmet kendisi çalıştırır: E basılı tutuldukça kol iner, halkalar hızlanır
func _kol_cek() -> void:
	if Stage.fast():
		garage.spin = 1.0
		return
	var panel_kutu := garage.panel_node.find_child("Interact_panel", false, false) as StaticBody3D
	if panel_kutu:
		panel_kutu.collision_layer = 0
	var kutu := Props.interactable(garage.lever, "lever", Vector3(0.42, 0.7, 0.55), Vector3(-0.06, 0.26, 0.12))
	hud.set_objective(tr("UI_OBJ1_LEVER"), garage.lever, 0.62)
	player.frozen = false
	var k := 0.0
	var tutuyor := false
	while k < 1.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		var basili := GameState.autotest or (Input.is_action_pressed("interact") and (tutuyor or player.focus_id == "lever"))
		if basili != tutuyor:
			tutuyor = basili
			if tutuyor:
				Audio.sfx("machine_spin", -8.0)
			else:
				player.release_grab()
		if tutuyor and not GameState.autotest:
			player.reach_grab(garage.lever.to_global(Vector3(-0.1, 0.39, 0)))
		k = clampf(k + (dt / 1.6 if tutuyor else -dt * 0.9), 0.0, 1.0)
		garage.lever.rotation.z = deg_to_rad(-70.0) * smoothstep(0.0, 1.0, k)
		garage.spin = k
		hud.set_red_progress(k, tr("UI_CH13_LEVER_BAR"))
		hud.set_prompt(tr("UI_CH13_LEVER") if player.focus_id == "lever" or tutuyor else "")
	hud.set_red_progress(0.0)
	hud.set_prompt("")
	hud.set_objective("")
	player.release_grab()
	Audio.sfx("kick_metal", -10.0, 0.7)
	kutu.queue_free()
	if panel_kutu:
		panel_kutu.collision_layer = 2


func _ride() -> void:
	GameState.flags["hikmet_1453"] = true
	await _h("D8_H_RIDE_1")
	await _take_gun()
	# Platforma kendisi çıkar (oda boyunca kendiliğinden süzülüyordu)
	if not GameState.autotest:
		player.frozen = false
		# Çifte ile terliğin sözü bitmeden kalkılmaz; platforma erken varan orada serbest bekler (13 sn donuk dinliyordu)
		var ustunde := true
		while not ustunde or _ardindan_n > 0 or hud.chain_busy() or _yatay(player.global_position, Garage.PLATFORM_POS) > Garage.PLATFORM_BIN:
			_halka_cekil()
			var u := _yatay(player.global_position, Garage.PLATFORM_POS) <= Garage.PLATFORM_BIN
			if u != ustunde:
				ustunde = u
				if u:      # erken varan neyi beklediğini görür (12 sn hedef boştu)
					hud.set_objective(tr("UI_OBJ1_ISIN"))      # "Dinle: Hikmet Amca" yazıyordu, oyuncu zaten Hikmet
				else:
					hud.set_objective(tr("UI_OBJ8_BOARD"), Garage.PLATFORM_POS + Vector3(0, 0.4, 0), 0.5)
			await get_tree().process_frame
		hud.set_objective("")
		player.frozen = true
	garage.takildi = false
	garage.occupied = true        # halkalar Hikmet'in çevresinde yatık döner (Bölüm 1'deki kalkış gibi)
	player.frozen = true
	player.gravity_on = false
	var tw := create_tween()
	tw.tween_property(player, "global_position", Garage.PLATFORM_POS + Vector3(0, 0.12, 0), 0.6)
	var tw2 := create_tween()
	tw2.tween_property(garage, "spin", 6.0, 2.2)
	Audio.sfx("machine_spin", -4.0, 1.2)
	await tw.finished
	await Stage.oyuncu_don(player, Garage.PLATFORM_POS + Vector3(0, 1.6, 4.0), 0.7)
	await _h("D8_H_RIDE_2")
	player.shake(0.8)
	Audio.sfx("machine_jump", -2.0)
	await hud.fade_to(1.0, 0.8, Color.WHITE)
	await hud.card([[tr("UI_CH8_RIDE_CARD"), 34, Color("2a2a30")], [tr("UI_CH8_RIDE_SUB"), 20, Color(0.2, 0.2, 0.25, 0.8)]], 2.4)
	hud.clear_card()


## "Ne olacağı belli olmaz": Hikmet babasının çiftesini duvardan indirir (fişeksiz), bir de yedek terlik.
## Oyuncu işine yürürken söylenen söz: önceki söz bitince başlar, sırası bozulmaz
var _ardindan_n := 0

func _ardindan(anahtar: String) -> void:
	_ardindan_n += 1
	while hud.chain_busy():
		await get_tree().process_frame
	await hud.soz_akisi([["SPK_HIKMET", anahtar]], {"is": true})
	_ardindan_n -= 1


func _take_gun() -> void:
	if _wall_gun == null or not is_instance_valid(_wall_gun):
		return
	await Stage.oyuncu_don(player, _wall_gun.global_position, 0.4)
	if GameState.autotest:
		await _h("D8_H_GUN_1")
	else:
		_ardindan("D8_H_GUN_1")      # söz çifteye yürürken akar (çifte ve terlik boyunca 19 sn donuk dinleniyordu)
	# Çifte arka duvarda, 5,5 m ötede: oyuncu yanına yürüyüp kendisi indirir (karartmayla önüne konuyordu)
	var kutu := Props.interactable(garage, "wallgun", Vector3(1.4, 0.7, 0.5), _wall_gun.position + Vector3(0.55, 0, 0.12))
	hud.set_objective(tr("UI_OBJ8_GUN"), _wall_gun.to_global(Vector3(0, 0.55, 0.2)))
	player.frozen = false
	await _e_bekle("wallgun", tr("UI_PROMPT8_GUN"), Vector3(_wall_gun.global_position.x - 0.06, 0.05, -1.60), _wall_gun.to_global(Vector3(0, 0.45, 0)), _halka_cekil)
	kutu.queue_free()
	hud.set_objective("")
	player.frozen = true
	# Çifte sol sütunun ardındaki duvarda: sütunun soluna, duvarın dibine geçer (sütunun önünden alınca çifte içinden geçiyordu)
	if not Stage.fast():
		var adim := create_tween()
		adim.tween_property(player, "global_position", Vector3(-2.02, player.global_position.y, -1.80), 0.55).set_trans(Tween.TRANS_SINE)
		Audio.sfx("footstep_stone_1", -14.0)
		await adim.finished
	await Stage.oyuncu_don(player, _wall_gun.to_global(Vector3(0, 0.45, 0)), 0.25)
	# Hikmet uzanıp duvardan indirir (çifte kendi kendine süzülüyordu); boynundan tutar
	player.reach_grab(_wall_gun.to_global(Vector3(0, 0.38, 0)))
	player.hand_gesture("reach")
	await Handover.wait(self, 0.35)
	player.release_grab()
	# Duvardan doğruca iki eline geçer, söz çifte elindeyken söylenir (söz boyunca önünde ellerden kopuk duruyordu). Çifte Hikmet'in elinde kalır, makineye onunla biner: namlu sol yukarı çapraz, sağ el dipçiğin boynunda, sol el ön kundakta
	var gt := _wall_gun.global_transform
	player.hold_model(_wall_gun)
	_wall_gun.global_transform = gt
	_wall_gun.set_meta("tutus_sap", [Vector3(0, 0.66, 0.035), Vector3.UP])
	var yon := Vector3(-0.52, 0.76, -0.39).normalized()
	var ust := Vector3(-0.29, 0.41, 0.87)
	ust = (ust - yon * ust.dot(yon)).normalized()
	var b := Basis(yon.cross(ust), yon, ust)
	var el := Vector3(0.25, -0.29, -0.50)
	player.iki_tut(el + yon * 0.27, yon, el, yon)
	await _tasi(_wall_gun, Transform3D(b, el - b * Vector3(0, 0.39, 0.02)), 0.6)
	if GameState.autotest:
		await _h("D8_H_GUN_2")
	else:
		_ardindan("D8_H_GUN_2")
	await _terlik_al(yon, el)
	if GameState.autotest:
		player.global_position = Garage.PLATFORM_POS + Vector3(0, 0.05, 2.0)


## Yedek terlik sandalyenin yanında durur: oyuncu eğilip alır, kalkışa dek sol elinde kalır (yoktan belirip siliniyordu)
func _terlik_al(yon: Vector3, el: Vector3) -> void:
	var kutu := Props.interactable(garage, "terlik8", Vector3(0.6, 0.45, 0.6), _terlik.position + Vector3(0, 0.12, 0))
	hud.set_objective(tr("UI_OBJ8_SLIPPERS"), _terlik.position + Vector3(0, 0.1, 0), 0.25)
	player.frozen = false
	await _e_bekle("terlik8", tr("UI_PROMPT8_SLIPPERS"), Vector3(-1.75, 0.05, 0.1), _terlik.global_position, _halka_cekil)
	hud.set_objective("")
	kutu.queue_free()
	var gt := _terlik.global_transform
	player.hold_model(_terlik)
	_terlik.global_transform = gt
	_terlik.set_meta("tutus_sap", [Vector3(0, 0.03, 0.10), Vector3(1, 0, 0)])      # iki topuğu birden kavrar
	# Çifte tek elde kalınca dikilir: namlu ekranın ortasını, nişan noktasını boydan boya kesiyordu
	yon = Vector3(0.10, 0.94, -0.33).normalized()
	var ust := Vector3(-0.25, 0.36, 0.90)
	ust = (ust - yon * ust.dot(yon)).normalized()
	var b := Basis(yon.cross(ust), yon, ust)
	el = Vector3(0.30, -0.30, -0.50)
	_tasi(_wall_gun, Transform3D(b, el - b * Vector3(0, 0.39, 0.02)), 0.5)
	player.iki_tut(Vector3(-0.28, -0.26, -0.50), Vector3.RIGHT, el, yon)
	Audio.sfx("al", -12.5)
	# Burunlar yukarı, üstleri oyuncuya
	_tasi(_terlik, Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, deg_to_rad(74.0)), Vector3(-0.29, -0.17, -0.54)), 0.5)
	_ardindan("D8_H_GUN_3")
	if GameState.autotest:
		await hud.soz_bitsin()


## Makinenin ardındaki çifteye giderken dönen halkalar gözün önünden geçip duvarı kapatıyordu: yaklaşınca diz boyuna iner
func _halka_cekil() -> void:
	var yakin := _yatay(player.global_position, Garage.PLATFORM_POS) < 1.8
	garage.occupied = yakin
	garage.takildi = yakin


func _fail(reason: String, ajan: Person = null) -> void:
	if _outcome != "":
		return
	_busy = true
	phase = "checkout"
	player.frozen = true
	hud.set_chase("", 0.0)
	hud.zincir_birak()
	_saat_yaz()
	if reason == "caught":
		# "Beni dükkândan çıkardılar": ajan kolundan tutup kapıdan çıkarır (kararıp sokağa ışınlanıyordu)
		hud.set_objective("")
		if is_instance_valid(ajan):
			_fener(ajan, false)
		await Yakalanma.geri(self, HardwareStore.SPAWN, {"tutan": ajan, "doner": false, "kisa": 60.0, "bak": Vector3(0, 1.6, HardwareStore.DOOR_Z)})
		await _say_basket("SPK_HIKMET", "D8_H_FAIL_CAUGHT")
	else:
		_clock = END_MIN
		hud.set_objective("")
		await Stage.walk_player(player, store.cemil.global_position, 2.2, store.cemil.global_position + Vector3(0, 1.5, 0), 3.0)
		await _say("SPK_CEMIL", "D8_C_LATE")
		if machine == "confiscated":
			await _h("D8_H_FAIL_LATE_HEIST")      # soygun yolunda makine yarım değil, Büro deposunda
		else:
			await _h("D8_H_FAIL_LATE_PARTS" if _all_parts() else "D8_H_FAIL_LATE")     # parçalar sepetteyse "eksik" denmez
	await _h("D8_H_FAIL_END_HEIST" if machine == "confiscated" else "D8_H_FAIL_END")
	GameState.flags["ch8_heist"] = machine == "confiscated"
	GameState.flags["ch8_reason"] = reason
	_outcome = "8.2"
	_busy = false


# ---------------------------------------------------------------- otomatik test

func _auto() -> void:
	await get_tree().process_frame
	player.global_position = Vector3(0, 0.05, -2.0)
	var v := GameState.autotest_variant
	# Yakalanma, ajanların giriş sözleri akarken denenir: söz çakışması yalnız o anda çıkıyordu
	# Gerçek hızda bot, oyuncu gibi sözler akarken toplar
	while phase != "store" or not (_ajan_hazir or v == "caught" and _uyarildi or GameState.pace and not v in ["caught", "call", "rulefree", "tea"]):
		await get_tree().process_frame
	if v in ["call", "rulefree"]:
		await _phone(0)
	if v == "tea":
		await _talk_cemil()
		if not _tea_used:
			printerr("AUTOTEST: çay molası açılmadı")
			get_tree().quit(1)
	if v == "caught":
		for i in MAX_CATCHES:
			if _agents.size() > 0:
				await _caught(_agents[i % _agents.size()])
			# Kesilen giriş sözleri ve kasadaki "yakalandım" sözü sürer; sonraki yakalanma oyundaki gibi onlardan sonra gelir
			while i < MAX_CATCHES - 1 and not (_sira.is_empty() and _aldim.is_empty() and _suren.is_empty()):
				await get_tree().process_frame
		for n in range(1, MAX_CATCHES):
			if not "D8_H_CAUGHT_%d" % n in _dendi:
				_bot_kusur("%d. yakalanmanın kasadaki sözü söylenmedi" % n)
		_soz_denetle()
		return
	if v == "late":
		await _pick(_needed[0])
		await _fail("late")
		return
	for id in _needed:
		while not _alinabilir(id):
			await get_tree().process_frame
		await _bot_yanina(id)      # Cemil'e bakarken alınırsa kalan "aldım" sözü bekletilir (oyuncu ödemeye gelmiş sayılır), bot takılırdı
		await _pick(id)
	while phase == "store" and not (_ajan_hazir and _suren.is_empty()):
		await get_tree().process_frame
	_soz_denetle()
	if _outcome == "":
		await _checkout()


## Testte: sıradaki her söz ve alınan her parçanın sözü sonuna dek söylendi mi
func _soz_denetle() -> void:
	if not _uyarildi or not _selamlasti:
		_bot_kusur("fener uyarısı ya da selam söylenmedi")
	for id: String in _have:
		if not "D8_H_GOT_" + id.to_upper() in _dendi:
			_bot_kusur("'%s' parçasının sözü söylenmedi" % id)
	if not _sira.is_empty() or not _aldim.is_empty():
		_bot_kusur("%d akan söz söylenmedi" % (_sira.size() + _aldim.size()))


## Bot parçanın önüne geçer (12 m öteden alıyordu)
func _bot_yanina(id: String) -> void:
	var n: Node3D = store.part_nodes.get(id)
	if n == null:
		return
	for r: float in [0.95, 1.2, 1.5]:
		for i in 12:
			var p := n.global_position + Vector3(0, 0, r).rotated(Vector3.UP, TAU * i / 12.0)
			p.y = 0.05
			if not HardwareStore.in_obstacle(p, 0.32) and absf(p.x) < HardwareStore.HALF_W and p.z > HardwareStore.BACK_Z \
					and not HardwareStore.blocked(p, n.global_position.lerp(p, 0.4)):
				player.global_position = p
				player.face(n.global_position)
				await _bekle_sn(0.6)
				return


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	hud.set_chase("", 0.0)
	GameState.set_outcome(8, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=8 -> 9 outcome=%s" % _outcome)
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


## Sıradaki sahne: Bizans yolunda (Bölüm 6 sonucu 6b.*) önce Ara Bölüm "Beyaz Havlu" (chapter8y: surlardan ordugâha
## yürüyüş), o da Bölüm 9'u açar. Ordugâh yolunda (6a.*) eskisi gibi doğrudan Bölüm 9.
func _next_scene() -> String:
	if str(GameState.chapter_outcomes.get(6, "")).begins_with("6b") and ResourceLoader.exists("res://scenes/chapter8y.tscn"):
		return "res://scenes/chapter8y.tscn"
	return "res://scenes/chapter9.tscn"


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW8_TITLE")
	c.nodes = [
		{"id": "store", "key": "FLOW8_STORE", "pos": Vector2(0.5, 0.15)},
		{"id": "call", "key": "FLOW8_CALL", "pos": Vector2(0.84, 0.15)},
		{"id": "parts", "key": "FLOW8_PARTS", "pos": Vector2(0.3, 0.32)},
		{"id": "heist", "key": "FLOW8_HEIST", "pos": Vector2(0.72, 0.32)},
		{"id": "8.2", "key": "FLOW_8_2", "pos": Vector2(0.5, 0.48), "outcome": true},
		{"id": "8.3", "key": "FLOW_8_3", "pos": Vector2(0.84, 0.48), "outcome": true},
		{"id": "garage", "key": "FLOW8_GARAGE", "pos": Vector2(0.24, 0.52)},
		{"id": "8.1", "key": "FLOW_8_1", "pos": Vector2(0.1, 0.72), "outcome": true},
		{"id": "8.4", "key": "FLOW_8_4", "pos": Vector2(0.38, 0.72), "outcome": true},
	]
	c.edges = [["store", "call"], ["store", "parts"], ["store", "heist"], ["parts", "8.2"], ["heist", "8.2"],
		["heist", "8.3"], ["parts", "garage"], ["garage", "8.1"], ["garage", "8.4"]]
	c.taken["store"] = true
	c.taken["heist" if machine == "confiscated" else "parts"] = true
	if _outcome in ["8.1", "8.4"]:
		c.taken["garage"] = true
	if _called:
		c.taken["call"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	var h := int(_clock / 60.0)
	c.footer_lines = [
		tr("UI_CH8_STATS") % [GameState.telsiz_bag, "%02d:%02d" % [h, int(_clock) % 60], _catches],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW8_NEXT_8Y" if _next_scene().ends_with("chapter8y.tscn") else "UI_FLOW8_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

## Cemil: ajanlar selam verene dek zaten konuşuluyor (istem çıkmaz); kasaya "buyur" edilene ve parçaları tamamlayana hep açık.
## Telefon fener uyarısından sonra açılır ("iki ajanınız beni kovalıyor"); basınca süren söz kesilir, beklenmez
func _tezgah_acik() -> bool:
	return _selamlasti or _all_parts() or _catches > 0


func _on_focus(id: String) -> void:
	var p := ""
	if phase == "street" and not _busy and id == "cemil":
		p = tr("UI_PROMPT3_TALK") % tr("SPK_CEMIL")
	elif not _busy and phase == "store":      # tanışmadan önce camın arkasından telefon açılıyor, Cemil'le konuşuluyordu
		if id == "cemil" and _tezgah_acik():
			p = tr("UI_PROMPT3_TALK") % tr("SPK_CEMIL")
		elif id == "phone" and _uyarildi:
			p = tr("UI_PROMPT8_PHONE")
		elif id.begins_with("part:") and _alinabilir(id.trim_prefix("part:")):
			p = tr("UI_PROMPT5_PICK") % tr(PART_KEYS[id.trim_prefix("part:")])
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if phase == "street" and not _busy and id == "cemil":
		_enter_store()
		return
	if _busy or phase != "store":
		return
	if id == "cemil" and _tezgah_acik():
		_talk_cemil()
	elif id == "phone" and _uyarildi:
		_phone()
	elif id.begins_with("part:"):
		_pick(id.trim_prefix("part:"))
	_on_focus(player.focus_id)


# ================================================================ yardımcılar

func _h(key: String) -> void:
	await hud.say("SPK_HIKMET", key)


func _say(speaker: String, key: String) -> void:
	var who: Person = null
	if speaker == "SPK_CEMIL" and store:
		who = store.cemil
	else:
		for a in _agents:
			if is_instance_valid(a) and a.get_meta("speaker", "") == speaker:
				who = a
	if who:
		who.talking = true
	await hud.say(speaker, key)
	if who and is_instance_valid(who):
		who.talking = false


## Sepetin içeriğine bakan replik: "...Bir kondansatör?" yalnız sepette kondansatör varken söylenir; sepet boşsa
## _EMPTY, başka bir parça varsa _ITEM (%s: o parçanın adı) sürümü. Sürümü olmayan anahtar olduğu gibi söylenir.
## Yakalayan ajanla Hikmet'in arasındaki öteki ajan bir adım yana çekilir (konuşanın önünde duruyordu).
## at: konuşan oraya yürüyecekse varacağı yer (orada duran öteki ajan da çekilir).
func _clear_line(agent: Node3D, at := Vector3.INF) -> void:
	var eye := player.global_position + Vector3(0, 1.6, 0)
	var head := (agent.global_position if at == Vector3.INF else at) + Vector3(0, 1.6, 0)
	var seg := head - eye
	for o in _agents:
		if o == agent or not is_instance_valid(o):
			continue
		var q := o.global_position + Vector3(0, 1.4, 0)
		var t := clampf((q - eye).dot(seg) / seg.length_squared(), 0.0, 1.0)
		if t > 0.05 and t < 0.95 and (eye + seg * t).distance_to(q) < 0.8 or at != Vector3.INF and _yatay(o.global_position, at) < 0.8:
			var side := Vector3(-seg.z, 0, seg.x).normalized()
			if side.dot(q - (eye + seg * t)) < 0.0:
				side = -side
			# Rafın/tezgâhın içine çekilmesin: önce o yan, olmazsa öteki yan; ikisi de kapalıysa yerinde kalır
			var dest := Vector3.INF
			for sd: Vector3 in [side, -side]:
				var c := o.global_position + sd * 1.3
				if not HardwareStore.in_obstacle(c, 0.4) and HardwareStore.walk_clear(Vector2(o.global_position.x, o.global_position.z),
						Vector2(c.x, c.z), HardwareStore.obstacles()):
					dest = c
					break
			if dest == Vector3.INF:
				continue
			var tw := o.create_tween()
			tw.tween_property(o, "global_position", dest, 0.05 if GameState.autotest else 0.5)
			var ki := _agents.find(o)
			if ki >= 0 and ki < _state.size():
				var st: Dictionary = _state[ki]
				st["path"] = HardwareStore.path(dest, POSTS[ki][st["post"]])      # devriye yeni yerinden sürer


## Sepete göre replik: boşsa _EMPTY, kondansatör yoksa ilk parçanın kendi anahtarı (seslendirilebilsin diye
## parça adı repliğin içinde; biçimli replik mırıltıyla okunuyordu).
func _basket_key(key: String) -> String:
	if tr(key + "_EMPTY") == key + "_EMPTY":
		return key
	if _have.is_empty():
		return key + "_EMPTY"
	if not _have.has("capacitor"):
		var k: String = key + "_" + String(_have.keys()[0]).to_upper()
		if tr(k) != k:
			return k
	return key


func _say_basket(speaker: String, key: String) -> void:
	var k := _basket_key(key)
	if speaker == "SPK_HIKMET":
		await _h(k)
	else:
		await _say(speaker, k)


func _wait(s: float) -> void:
	if GameState.autotest:
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var expected: String = {"": "8.1", "ride": "8.4", "caught": "8.2", "late": "8.2", "heist": "8.3", "tea": "8.1",
		"call": "8.1", "rulefree": "8.1", "next": "8.1", "known": "8.1", "unknown": "8.1"}[GameState.autotest_variant]
	var ok := _outcome == expected
	match GameState.autotest_variant:
		"ride":
			ok = ok and GameState.flags.get("hikmet_1453", false)
		"call":
			ok = ok and _called and not GameState.flags.get("ch8_agents_recalled", false)
		"rulefree":
			ok = ok and GameState.flags.get("ch8_agents_recalled", false)
		"caught":
			ok = ok and _catches == MAX_CATCHES
		"known":
			ok = ok and is_equal_approx(_alert, 1.4)
		"unknown":
			ok = ok and is_equal_approx(_alert, 0.7)
	if GameState.chapter_outcomes.get(8, "") != _outcome:
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	if _kusur > 0:
		ok = false
	# Ajanlar devriyede, çay molasında hiçbir karede rafın, tezgâhın, masanın ya da duvarın içine girmez
	if _through_solid > 0:
		printerr("AUTOTEST: ajanlar %d karede bir engelin içindeydi" % _through_solid)
		ok = false
	print("AUTOTEST %s chapter=8 variant=%s machine=%s outcome=%s parts=%s catches=%d called=%s solid=%d" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, machine, _outcome, str(_have.keys()), _catches, str(_called),
		_through_solid])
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
	await get_tree().create_timer(0.8, false).timeout
	phase = "street"
	_update_objective()
	player.global_position = Vector3(2.0, 0.05, 8.5)
	player.face(Vector3(-1.5, 2.4, 0))
	hud.bark("SPK_HIKMET", "D8_H_01", 30.0)
	await _shot("c8_01_hirdavat.png")
	player.global_position = Vector3(2.6, 0.05, -1.4)
	player.face(store.cemil.global_position + Vector3(0, 1.5, 0))
	store.cemil.look_target = player
	store.cemil.talking = true
	hud.bark("SPK_CEMIL", "D8_C_03", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c8_02_cemil.png")
	store.cemil.talking = false
	_spawn_agents()
	phase = "store"
	_clock = 352.0
	_update_objective()
	set_process(false)
	_agents[0].position = Vector3(-1.75, 0, -11.5)
	_agents[0].rotation.y = 0.0
	_agents[1].position = Vector3(5.3, 0, -12.0)
	_agents[1].rotation.y = PI
	hud.set_chase(tr("UI_CH8_AWARE"), 0.55)
	player.global_position = Vector3(-1.2, 0.05, -12.8)
	player.face(Vector3(-1.75, 1.3, -9.0))
	_agents[0].position = Vector3(-1.75, 0, -7.4)
	_agents[0].rotation.y = PI
	hud.bark("SPK_HIKMET", "D8_H_AGENTS", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c8_04_ajan.png")
	hud.set_chase("", 0.0)
	# Garaj: büyük karar
	for a in _agents:
		a.queue_free()
	_agents.clear()
	store.queue_free()
	store = null
	garage = Garage.new()
	add_child(garage)
	garage.spin = 1.0
	garage.machine_light.light_energy = 1.5
	garage.panel_screen.text = "1453"
	player.global_position = Garage.SPAWN_POS + Vector3(0, 0.05, 0)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	phase = "garage"
	hud.set_objective("")
	hud.bark("SPK_HIKMET", "D8_H_G4", 30.0)
	hud.choose(["UI_CH8_RIDE", "UI_CH8_STAY"], 10.0, 0)
	await get_tree().create_timer(1.0, false).timeout
	await _shot("c8_05_karar.png")
	get_tree().quit()

extends Node3D
## Bölüm 1 — Zamanatör (CHAPTERS.md, Bölüm 1).
## Açılış uyarısı → giriş → kostüm → çanta (5/10) → Telsiz-Kumanda →
## panel (1453 → 14:53) → platform → makine takılır (süreli karar) → akış şeması.
## Erken son: Telsiz-Kumanda verildikten sonra kırmızı düğmeyi 3 sn basılı tutmak.
##
## Komut satırı modları (GameState):
##   --autotest[=red|kick]  Bölümü kendi kendine oynatır, sonucu yazdırır ve çıkar.
##   --shots=KLASÖR         Tanıtım ekran görüntülerini alır ve çıkar.

const Esya := preload("res://scripts/level/buro_esya.gd")
const SapTutus := preload("res://scripts/npc/sap_tutus.gd")
const RED_HOLD_SECONDS := 3.0
const YAKIN := 1.5          # hedef işareti bu kadar yakında gizlenir (m)
const HIKMET_ISARET := Vector3(0, 2.1, 0)      # Hikmet'in başının üstü: 1,6'da işaret yüzüne biniyordu

## Bu bölümün Tolga'sı: Hikmet uzatana kadar Telsiz-Kumanda onda yoktur. Player kumandayı hep elde/cepte sayar: çanta
## boşken tekerlek onu yatak odasında bile ele getiriyor, köşede "Elde: Telsiz-Kumanda" yazıyordu. Verilene dek
## eşya sırasının 0. gözü boş eldir.
class IlkTolga extends Player:
	var kumanda_var := false

	func remote_out() -> bool:
		return kumanda_var and super()

	func select_item(i: int, take := true) -> void:
		if not kumanda_var and clampi(i, 0, GameState.bag.size()) == 0:
			if _hand_shown:
				toggle_hands_free()
			return
		super(i, take)

	signal dugmeye_basti

	## Kumandanın öbür düğmeleri televizyonun kanalını değiştirir (Hikmet'in dediği gibi): uzun söz yerine iş olur
	func _use_held() -> void:
		if remote_out() and not hands_free and held_item() == "" and focus_id == "" and not _item_busy:
			dugmeye_basti.emit()
			return
		super()

	func toggle_hands_free() -> void:
		super()
		if not kumanda_var:
			hands_free = false      # cepte kumanda yok: ikinci basış boş eli kaldırmaz


var garage: Garage
var hikmet: Hikmet
var player: IlkTolga
var hud: Hud

var phase := "intro"   # intro, explore, bag, remote, panel, platform, departing, done
var fez_on := false
var fez_unlocked := false
var remote_given := false
var red_hold := 0.0
var _panel_busy := false
var _idle_idx := 0
var _outcome := ""


func _ready() -> void:
	GameState.reset_run()
	garage = Garage.new()
	garage.outside = true       # gece üç, yağmurlu sokak; kepenk yarıya kadar açık
	add_child(garage)
	garage.set_item_visible("phone", false)      # telefon Tolga'nın: yatak odasında elindeydi, kostümle birlikte tezgâha konur
	hikmet = Hikmet.new()
	hikmet.position = Garage.HIKMET_POS
	add_child(hikmet)
	player = IlkTolga.new()
	player.position = Garage.SPAWN_POS
	add_child(player)
	hikmet.look_target = player
	_ayaga_terlik()
	hud = Hud.new()
	add_child(hud)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.dugmeye_basti.connect(_kanal_degistir)
	_tv_kur()
	player.frozen = true
	# Bölümün başından kostüm kararmasına kadar Tolga pijamalı (kol, ayna, V, fotoğraf modu); _dress_up kapatır
	player.set_pyjama(true)
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ ana akış

func _run() -> void:
	player.face(hikmet.global_position + Vector3(0, 1.3, 0))
	var jump := 0
	var fresh := false
	if GameState.skip_title:
		GameState.skip_title = false
	else:
		jump = await hud.title_screen()
		fresh = true
	if jump < 0:
		return
	# Yeni oyun: önce soğuk açılış (29 Mayıs 1453 gecesi, gedik; Bölüm 0), oradan "Beş hafta önce" garaja dönülür.
	# (Eskiden burada kararlar ve sonlar üstüne bir yazı ekranı vardı; oyunun ilk dakikası artık oynanır.)
	if jump == 0 and fresh and not GameState.autotest and GameState.shots_dir == "":
		GameState.change_scene("res://scenes/chapter0.tscn", false)
		return
	GameState.snapshot(1)
	if jump >= 99:
		# Yaratıcı Menüsü · kuşatma sayfası: 99 = Büro önsözü; 1xx Bizans, 2xx Osmanlı tarafı bölüm xx
		GameState.ensure_defaults_for(12)
		GameState.flags["siege_return"] = "res://scenes/chapter13.tscn"
		if jump == 99:
			GameState.change_scene(Siege.PROLOGUE, false)
			return
		GameState.flags["siege_side"] = "O" if jump >= 200 else "B"
		GameState.flags["siege_bureau_done"] = true
		GameState.change_scene(Siege.scene_path(jump % 100), false)
		return
	if jump > 1:
		# Gizli Yaratıcı Menüsü: doğrudan seçilen bölüme (varsayılan çanta ve sonuçlarla)
		GameState.ensure_defaults_for(jump)
		GameState.change_scene("res://scenes/chapter%d.tscn" % jump, false)
		return
	hud.set_fade(1.0)
	var card := [[tr("UI_CH1_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH1_SUB"), 20, Color(1, 1, 1, 0.7)]]
	if GameState.after_prologue:
		GameState.after_prologue = false
		# Başlığın altında: hud.card bölüm başlığını ilk satırdan tanır (44 punto); üstteyken kapak resmi çıkmıyordu
		card.insert(1, [tr("UI_CH0_BACK"), 30, Color("ffd24a")])
	await hud.card(card, 1.8)
	hud.clear_card()
	_capture_mouse()
	hud.marker.hide_near = YAKIN      # oda ve garaj küçük: 4 m'lik gizlemede hedeflerin hiçbiri işaretlenmiyordu
	garage.panel_screen.text = "1453"      # kadran baştan beri 1453'te: Hikmet sonradan fark eder (söz ortasında kendiliğinden yazılıyordu)
	# Önce yatak odası: gece üçte Hikmet arar, Tolga'yı yatağından kaldırır (terlik pencereden gelir)
	await _bedroom()
	player.global_position = Garage.SPAWN_POS
	player.face(hikmet.global_position + Vector3(0, 1.3, 0))
	# Açılış: yağmurlu sokaktan, yarı açık kepengin altından garaja süzülen kamera
	await _intro_camera()

	# Giriş. Hikmet "hele bir yaklaş" derken oyuncu donuktu (söz ile yapılabilen çelişiyordu; varıştan çantaya 85 sn
	# girdisiz): artık yanına yürünür, konuşma orada başlar.
	player.frozen = false
	hud.show_controls(true, "UI_CONTROLS_CH1")
	hud.set_objective(tr("UI_OBJ_HIKMET"), hikmet.global_position + HIKMET_ISARET)
	# Zincirle: "Hele bir yaklaş", Tolga'nın süren sözü bitince söylenir; koşup yanına varan oyuncuda sıraya girip
	# terlik verilirken (dört söz sonra) çıkıyordu
	hud.say_chain([["SPK_HIKMET", "D1_H_01"]])
	_hatirlat("intro", "D1_H_01", 20.0)
	await _wait_near(Garage.HIKMET_POS, 1.9)
	while hud.chain_busy():
		await get_tree().process_frame
	# Konuşma oyuncu serbestken akar: Hikmet anlatırken makineye yürünür, çevresinde dolaşılır (23 sn donuk dinleniyordu)
	phase = "explore"
	hud.set_objective(tr("UI_OBJ_MACHINE"), Garage.PLATFORM_POS + Vector3(0, 1.4, 0))
	if GameState.autotest:
		player.face(hikmet.global_position + Vector3(0, 1.3, 0))      # test botu konuşana baksın (oyuncu serbest: kendi bakar)
	var sira := func(i: int) -> Callable: return func() -> void: _halka_sira = i
	hud.say_chain([["SPK_HIKMET", "D1_H_02"], ["SPK_TOLGA", "D1_T_03", sira.call(1)], ["SPK_HIKMET", "D1_H_04", sira.call(2)],
		["SPK_TOLGA", "D1_T_05", sira.call(3)], ["SPK_HIKMET", "D1_H_06", sira.call(4)]])
	# 1,7 m: makinenin dibine kadar yürünür (2,6 m'ydi: tek adımda bitiyordu)
	await _wait_near(Garage.PLATFORM_POS, 1.7)
	await _halka_yokla()
	# Kanıtı oyuncu kendi eliyle yapar: terliği verir, kolu çeker, geri dönen terliği eline alır
	await _slipper_demo()

	# Terlik ve kostüm: konuşma oyuncu serbestken, oklu terlik elindeyken akar
	phase = "explore"
	hud.show_controls(false)
	if GameState.autotest:
		player.face(hikmet.global_position + Vector3(0, 1.3, 0))
	# İngilizce seslendirmede Tolga belgesel lafını ilk replikte söylüyor ("I've watched twenty
	# documentaries!"); bu iki ara replik yalnız Türkçede var
	# Ok, elindeyken konuşulur; tezgâh işi ondan sonra açılır (terlik hemen bırakılıyor, "bu gerçek ok" boş elle deniyordu)
	hud.say_chain([["SPK_TOLGA", "D1_T_DEMO_3"], ["SPK_HIKMET", "D1_H_DEMO_4"]])
	while hud.chain_busy():
		await get_tree().process_frame
	_hikmet_git(HIKMET_KENAR, 0.0)      # tezgâhın yolundan çekilir: platformla tezgâhın tam arasında duruyor, yüzü ekranı ve hedef işaretini kaplıyordu
	_tezgah_kutu = Props.interactable(garage, "tezgah_terlik", Vector3(0.9, 0.7, 1.0), TERLIK_YERI + Vector3(0.1, 0.2, 0))
	hud.set_objective(tr("UI_OBJ1_BENCH"), garage.to_global(TERLIK_YERI), 0.35)
	var costume: Array = [["SPK_TOLGA", "D1_T_07"]]
	if not TranslationServer.get_locale().begins_with("en"):
		costume.append_array([["SPK_HIKMET", "D1_H_07B"], ["SPK_TOLGA", "D1_T_07C"]])
	costume.append_array([["SPK_HIKMET", "D1_H_08", func() -> void: _ayna_vakti = true], ["SPK_TOLGA", "D1_T_09"]])
	hud.say_chain(costume)
	await _aynaya_gec()
	player.frozen = true
	hud.set_objective("")
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_FADE_5MIN"), 28, Color(1, 1, 1, 0.85)]], 1.8)
	hud.clear_card()
	_terlik_tezgaha()
	_dress_up()
	garage.panel_screen.text = "----"      # terlik denemesinin yılı silinir: panele yılı oyuncu girecek
	# Karartma aynanın önünde açılır: "Hiç yakışmadı" denirken Tolga kostümünü görür
	player.global_position = AYNA_ONU
	player.face(AYNA + Vector3(0, 1.3, 0))
	player.show_sleeves(1.8)      # karartma açılınca kol takım kolu: değişim fark edilsin
	await hud.fade_to(0.0, 0.6)
	# Çanta: kostüm şakaları oyuncu çantayı doldururken akar (eskiden dört replik boyunca donuk bekleniyordu)
	hud.last_blackout_ms = -100000      # kararmadan sonraki kendiliğinden dönüş (Player._on_released) oyuncuyu aynadan çevirmesin
	player.frozen = false
	_fes_satiri()
	# "Şimdi çanta..." talimatı ikinci sırada (sondaydı: hedef çıktıktan ~12 sn sonra söyleniyordu). Seslendirilmiş sıra: değiştirme.
	# Çanta gözleri, hedef ve işaretler bu sözle açılır: ondan önce ekranda yalnız aynadaki kostüm (on ok şakanın önüne biniyordu)
	hud.say_chain([["SPK_HIKMET", "D1_H_10"], ["SPK_HIKMET", "D1_H_13", _canta_ac], ["SPK_TOLGA", "D1_T_11"], ["SPK_HIKMET", "D1_H_12"]])
	while phase != "bag":
		await get_tree().process_frame
	_hikmet_calis()
	await _wait_bag_full()
	hud.marker.hide_near = YAKIN

	# Telsiz-Kumanda
	phase = "remote"
	hud.set_objective("")
	hud.bag_locked = true
	hud.toggle_bag(false)
	hud.update_bag(GameState.bag)
	player.frozen = true
	player.face(hikmet.global_position + Vector3(0, 1.3, 0))
	var geldi := [false]
	var gel := func() -> void:
		await _hikmet_gel()
		geldi[0] = true
	gel.call()
	await _h("D1_H_15")
	while not geldi[0]:
		await get_tree().process_frame
	await _kumanda_teslim()
	remote_given = true
	hud.set_signal(GameState.telsiz_bag)
	# Düğmelerin anlatımı oyuncu serbestken (29 sn donuktu); aşama "remote" kaldıkça R, panel ve çanta etkisiz:
	# anlatım bitmeden yanlışlıkla erken dönüş olmaz
	player.frozen = false
	hud.say_chain([["SPK_HIKMET", "D1_H_17"]])
	while hud.chain_busy():
		await get_tree().process_frame
	# "Televizyonun kanalını değiştiriyor olabilir": oyuncu raftaki televizyonda dener (kumandayı doğrultup kullanmayı öğrenir).
	# Hedef bu söz başlarken çıkar (kırmızı düğme anlatılırken çıkıyordu, "hangi televizyon?" dedirtiyordu)
	hud.say_chain([["SPK_HIKMET", "D1_H_18"]])
	_hikmet_git(Garage.HIKMET_POS, 0.0)      # makinenin önündeki yerine döner: tekmeye oradan çıkar
	await _tv_dene()
	while hud.chain_busy():
		await get_tree().process_frame
	# Panel uyarılar başlarken açılır, söz iş sürerken akar (15 sn hedef boş duruyor, panel çalışmıyordu)
	_uyarida = true
	hud.soz_akisi([["SPK_HIKMET", "D1_H_19"], ["SPK_TOLGA", "D1_T_20"],
		["SPK_HIKMET", "D1_H_21"], ["SPK_HIKMET", "D1_H_SPARE"]], {"is": true})     # yedek kumanda (Bölüm 5'te aranır) burada anılır
	# Uyarılar sürerken televizyon açık kalır: "belgesel" kanalı bulunana ya da söz bitene dek başka kanala bakılır
	if not GameState.autotest:
		_tv_deniyor = _tv_kanal > 0 and _tv_kanal < 4
		_panel_ac(not _tv_deniyor)
		if _tv_deniyor:
			hud.set_objective(tr("UI_OBJ1_TV3"), garage.to_global(TV_YER), 0.0)
	while hud.chain_busy():
		await get_tree().process_frame
		if _tv_deniyor and _tv_kanal >= 4:
			_tv_deniyor = false
			if phase == "panel" and not _panel_busy:
				_panel_ac()
	_tv_deniyor = false
	_uyarida = false

	# Panel
	if phase in ["remote", "panel"]:
		if not _panel_busy:
			_panel_ac()
			hud.bark("SPK_HIKMET", "D1_H_22", 3.5)
		_tus_yazdi = true
		hud.show_controls(true, "UI_RED_HINT")
		_hatirlat("panel", "D1_H_22", 24.0)
	if GameState.autotest:
		await _use_panel()
	var satir_burada := phase == "panel"
	while phase == "panel":
		await get_tree().process_frame
	if satir_burada:
		hud.show_controls(false)      # tuş satırı panel başına gelinene dek durur (10 sn'de kendiliğinden siliniyordu)
	if phase == "done":
		return

	# Platform (Hikmet "çık platforma" derken oyuncu zaten yürür; önce varan, sözün sonunu platformun üstünde serbestçe bekler)
	hud.set_objective(tr("UI_OBJ_PLATFORM"), Garage.PLATFORM_POS + Vector3(0, 0.3, 0))
	while true:
		await _wait_on_platform()
		if phase == "done":
			return
		if not _panel_sozde and not hud.chain_busy():
			break
		await _makine_isinir()
	await _departure()


## Hikmet sözünü bitirmeden platforma çıkan: üstünde durduğu hâlde hedef "Platforma çık" diyor, 17 sn hiçbir şey olmuyordu. Makine ısınır
## (halkalar hızlanır, ışık artar), hedef kalmasını söyler; inerse makine söner, hedef geri gelir
const ISINMA := {"hiz": 3.4, "isik": 2.0, "sn": 9.0}

func _makine_isinir() -> void:
	hud.set_objective(tr("UI_OBJ1_ISIN"))
	var h0 := garage.spin
	var i0 := garage.machine_light.light_energy
	while phase == "platform" and (_panel_sozde or hud.chain_busy()) \
			and Vector2(player.global_position.x - Garage.PLATFORM_POS.x, player.global_position.z - Garage.PLATFORM_POS.z).length() <= Garage.PLATFORM_BIN + 0.2:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time() / float(ISINMA["sn"])
		garage.spin = move_toward(garage.spin, ISINMA["hiz"], dt * (float(ISINMA["hiz"]) - h0))
		garage.machine_light.light_energy = move_toward(garage.machine_light.light_energy, ISINMA["isik"], dt * (float(ISINMA["isik"]) - i0))
	if phase == "platform" and (_panel_sozde or hud.chain_busy()):      # platformdan indi
		garage.spin = h0
		garage.machine_light.light_energy = i0
		hud.set_objective(tr("UI_OBJ_PLATFORM"), Garage.PLATFORM_POS + Vector3(0, 0.3, 0))


## Yıl girildi: "Saat mi kurdun evlât?" oyuncu platforma yürürken akar (panelin başında 10 sn donuktu). Uyarılar sürüyorsa onların ardından
var _panel_sozde := false

func _panel_sozu() -> void:
	_panel_sozde = true
	while hud.chain_busy():
		await get_tree().process_frame
	await hud.soz_akisi([["SPK_HIKMET", "D1_H_23"], ["SPK_TOLGA", "D1_T_24"], ["SPK_HIKMET", "D1_H_25"]], {"is": true})
	_panel_sozde = false


var _uyarida := false         # Hikmet'in kırmızı düğme uyarısı sürüyor: düğme henüz etkisiz (yanlışlıkla erken dönüş olmaz)

var _tus_yazdi := false      # kırmızı düğmenin tuş satırı bir kez gösterildi

func _panel_ac(hedef := true) -> void:
	phase = "panel"
	player.frozen = false
	if hedef:
		hud.set_objective(tr("UI_OBJ_PANEL"), garage.panel_node, 1.1)
	_on_focus(player.focus_id)


func _canta_ac() -> void:
	phase = "bag"
	hud.update_bag(GameState.bag)
	_yakin_esya()
	_update_bag_objective()
	hud.marker.hide_near = 1.2      # eşyalar küçük ve yan yana: işaret biraz daha yakına kadar kalır


## Fes tuşu alt sol satırda, tuşa bir kez basılana ya da çanta dolana dek (ekranın ortasında, bakılan şeyin istemi gibi duruyordu)
func _fes_satiri() -> void:
	if GameState.autotest:
		return
	hud.show_controls(true, "UI_FEZ_HINT")
	while is_inside_tree() and phase in ["explore", "bag"] and not Input.is_action_just_pressed("fez"):
		await get_tree().process_frame
	hud.show_controls(false)


## İşaret yalnız alınmamış en yakın üç eşyada durur (on ok birden çıkıyordu); oyuncu yürüdükçe değişir
var _yakin_uc: Array = []
var _yakin_t := 0.0


func _yakin_esya() -> void:
	var hepsi: Array = []
	for id: String in Items.IDS:
		if not id in GameState.bag:
			hepsi.append([player.global_position.distance_to((garage.items[id]["node"] as Node3D).global_position), id])
	hepsi.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_yakin_uc = hepsi.slice(0, 3).map(func(a: Array) -> String: return a[1])


## "Bak: bu taraf telsiz, bu taraf kumanda": kumanda Hikmet'in elinde görünür (boş kolunu uzatıyordu); uzatır, Tolga'nın
## sağ eli boş kalkar, kumanda avucuna geçer (show_remote açık ele bir şey yapmıyordu: elde çanta eşyası kalıyordu).
func _kumanda_teslim() -> void:
	var kumanda := _kumanda_kopya()
	player.select_item(0)         # elde çanta eşyası varsa cebe girer (kumanda daha yok: el boşalır)
	hikmet.rig.hold_item(kumanda, false, false)
	# GDeri tuttuğu eşyayı dirseğin çocuk sayısı değişince arar: terlikten kalan sayıyla aynı olmasın (el boş kalıyordu)
	var sayac := Node3D.new()
	sayac.set_meta("not_held", true)
	hikmet.rig.elbow_r.add_child(sayac)
	if is_instance_valid(hikmet.rig._held):
		hikmet.rig._held.set_meta("esya_tur", "sise")      # yumruk gövdeyi sarar (Kavrama; türsüz eşya açık avucun üstünde duruyor)
	await _h("D1_H_16")
	Stage.reach(hikmet, Stage.player_arm(player), 0.6)
	await Handover.wait(self, 0.4)
	player._stow(true)            # avuç, kumanda gelene kadar boş
	player.kumanda_var = true
	player.select_item(0)
	if is_instance_valid(kumanda) and kumanda.is_inside_tree():
		kumanda.reparent(self)
		hikmet.rig.release_item()
		var from := kumanda.global_position
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			kumanda.global_position = from.lerp(player.camera.global_transform * Vector3(0.19, -0.15, -0.5), smoothstep(0.0, 1.0, k)),
			0.0, 1.0, 0.05 if Handover.instant() else 0.35)
		await tw.finished
		kumanda.queue_free()
	player._stow(false)
	sayac.queue_free()


## Karşıdakinin elinde duran kumanda: gövdesinin altından tutulur, tuşları ve kırmızı düğmesi yumruğun üstünde.
func _kumanda_kopya() -> Node3D:
	var n := Node3D.new()
	var govde := player._remote_model.duplicate() as Node3D
	govde.visible = true
	govde.rotation_degrees = Vector3(76, 0, 0)
	govde.position = -(govde.basis * Vector3(0, -0.026, -0.03))
	n.add_child(govde)
	return n


## Hikmet'in ayağında fırlattığı terliğin eşi (mavi ekose): Tolga'nın getirdiği terlik onun (iki ayağında da gri terlik vardı).
## Öbür teki Tolga'da olduğu için o ayağına ayakkabı giymiş; terlikli ayağında ayakkabı yok, çıplak ayak var (terlik ayakkabının üstüne geçmişti)
func _ayaga_terlik() -> void:
	for i in 12:
		await get_tree().process_frame
	var gd := hikmet.get_node_or_null("GDeri") if is_instance_valid(hikmet) else null
	if gd == null:
		return
	for z: Dictionary in gd._zincir:
		if z["tur"] != "bacak" or z["yan"] != "l":
			continue
		var ba := BoneAttachment3D.new()
		gd.skel.add_child(ba)
		ba.bone_idx = z["kem"][2]
		ba.global_transform = gd.skel.global_transform * gd.skel.get_bone_global_pose(z["kem"][2])
		var t := _slipper_model()
		ba.add_child(t)
		# Ayakkabının üstüne, onun yönünde ve boyunda: yön ve ölçü ayakkabının köşelerinden okunur (kemik yönü ayakkabıya uymuyor)
		var kutu := AABB()
		for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
			kutu = m.get_aabb() if kutu.size == Vector3.ZERO else kutu.merge(m.get_aabb())
		var ad := str(gd.skel.get_bone_name(z["kem"][2]))
		var olcu := _ayakkabi_olc(gd.skel, [z["kem"][2], gd.skel.find_bone(ad.replace("Foot", "ToeBase"))])
		if olcu.is_empty():
			ba.queue_free()
			return
		var ileri: Vector3 = olcu["ileri"]
		var olc := Vector3(float(olcu["en"]) * 1.14 / maxf(kutu.size.x, 0.01), 1.3, float(olcu["boy"]) * 1.07 / maxf(kutu.size.z, 0.01))
		var taban := Basis(Vector3.UP.cross(ileri).normalized(), Vector3.UP, ileri) * Basis.from_scale(olc)
		var orta: Vector3 = olcu["orta"]
		orta.y = hikmet.global_position.y + 0.003
		var k := kutu.get_center()
		t.global_transform = Transform3D(taban, orta - taban * Vector3(k.x, kutu.position.y, k.z))
		var el := -1
		for e: Dictionary in gd._zincir:
			if e["tur"] == "kol":
				el = e["kem"][2]
		var kac: int = preload("res://scripts/npc/ayak_ciplak.gd").uygula(gd.skel, [z["kem"][2], gd.skel.find_bone(ad.replace("Foot", "ToeBase"))],
				el, hikmet.global_position.y, olcu)
		print("TERLIKLI AYAK kose=%d" % kac)
		return


## Verilen kemiklere bağlı köşelerden (yerden 10 cm'ye kadar) ayakkabının ortası, yönü, boyu ve eni (dünya)
func _ayakkabi_olc(skel: Skeleton3D, kemikler: Array) -> Dictionary:
	var p := PackedVector2Array()
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null:
			continue
		var bagli := {}
		for b in mi.skin.get_bind_count():
			var kb := mi.skin.get_bind_bone(b)
			if kb < 0:
				kb = skel.find_bone(mi.skin.get_bind_name(b))
			if kb >= 0 and kb in kemikler:
				bagli[b] = skel.global_transform * skel.get_bone_global_pose(kb) * mi.skin.get_bind_pose(b)
		if bagli.is_empty():
			continue
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			@warning_ignore("integer_division")
			var n := bo.size() / maxi(1, v.size())
			for i in v.size():
				if w[i * n] > 0.5 and bagli.has(bo[i * n]):
					var q: Vector3 = (bagli[bo[i * n]] as Transform3D) * v[i]
					if q.y < hikmet.global_position.y + 0.1:
						p.append(Vector2(q.x, q.z))
	if p.size() < 12:
		return {}
	var o := Vector2.ZERO
	for q in p:
		o += q / p.size()
	var xx := 0.0
	var yy := 0.0
	var xy := 0.0
	for q in p:
		xx += (q.x - o.x) * (q.x - o.x)
		yy += (q.y - o.y) * (q.y - o.y)
		xy += (q.x - o.x) * (q.y - o.y)
	var yon := Vector2.from_angle(0.5 * atan2(2.0 * xy, xx - yy))
	var on := Vector2(hikmet.global_basis.z.x, hikmet.global_basis.z.z)
	if yon.dot(on) < 0.0:
		yon = -yon
	var a := Vector2(INF, -INF)
	var e := Vector2(INF, -INF)
	for q in p:
		var d := q - o
		a = Vector2(minf(a.x, d.dot(yon)), maxf(a.y, d.dot(yon)))
		e = Vector2(minf(e.x, d.dot(yon.orthogonal())), maxf(e.y, d.dot(yon.orthogonal())))
	var c := o + yon * (a.x + a.y) * 0.5 + yon.orthogonal() * (e.x + e.y) * 0.5
	print("AYAKKABI boy=%.3f en=%.3f kose=%d" % [a.y - a.x, e.y - e.x, p.size()])
	return {"orta": Vector3(c.x, 0, c.y), "ileri": Vector3(yon.x, 0, yon.y), "boy": a.y - a.x, "en": e.y - e.x}


## Kırmızı düğme bırakılır: çubuk söner, başparmak kalkar (R basılıyken panele ya da platforma geçilirse çubuk donuyordu).
func _kirmizi_birak() -> void:
	red_hold = 0.0
	hud.set_red_progress(0.0)
	player.press_red(0.0)


func _departure() -> void:
	phase = "departing"
	# Bölüm 3'te Nihat'ın Paradoks İzi kalkış anını görür: fes başta mıydı, cepte mi
	GameState.flags["fez_at_departure"] = fez_on
	# Finaldeki "Eşyaların Akıbeti" garajdan çıkan çantayla başlar (docs/BRANCHING_V2.md)
	GameState.flags["start_bag"] = GameState.bag.duplicate()
	player.frozen = true
	hud.set_objective("")
	hud.show_controls(false)
	hud.toggle_bag(false)         # açık çanta kalkış boyunca ekranda kalıyordu (Tab bu aşamada çalışmaz)
	_kirmizi_birak()
	# Önce platformun tam ortasına çıkar, sonra halkalar çevresinde yükselir: kenarda donunca iç halka gözünün içinden geçiyordu
	garage.occupied = true
	garage.takildi = true
	player.gravity_on = false
	var orta := create_tween()
	orta.tween_property(player, "global_position", Garage.PLATFORM_POS + Vector3(0, 0.12, 0), 0.05 if GameState.autotest else 0.5).set_trans(Tween.TRANS_SINE)
	await orta.finished
	garage.takildi = false
	if Stage.fast():
		player.face(garage.panel_node.global_position + Vector3(0, 1.2, 0))
	else:
		await Stage.oyuncu_don(player, garage.panel_node.global_position + Vector3(0, 1.2, 0), 0.4)
	# Makine ısınır
	var tw := create_tween().set_parallel()
	tw.tween_property(garage, "spin", 6.0, 1.5)
	tw.tween_property(garage.machine_light, "light_energy", 3.0, 1.5)
	await _wait_seconds(1.6)
	# ...ve takılır
	tw.kill()
	garage.spin = 0.0
	garage.takildi = true         # halkalar diz boyuna düşer: panel, Hikmet ve tekme açıkta
	garage.machine_light.light_energy = 0.4
	garage.alarm = true
	Vfx.dust(garage, Garage.PLATFORM_POS + Vector3(1.38, 2.2, -0.3), 0.8)
	Audio.sfx("ark", -4.0)
	player.shake(0.8)
	hud.bark("SPK_HIKMET", "D1_H_26", 5.0)
	hud.set_objective(tr("UI_OBJ1_STUCK"))
	# Önce bağıran Hikmet, sonra takılan panel: karar, tekmenin vurulacağı yere bakarken verilir (bakış duvarda kalıyordu)
	if not Stage.fast():
		await Stage.oyuncu_don(player, hikmet.global_position + Vector3(0, 1.4, 0), 0.4)
		await _wait_seconds(1.0)
		await Stage.oyuncu_don(player, garage.panel_node.global_position + Vector3(0, 0.95, 0), 0.45)
	var pick := 0 if GameState.autotest_variant == "kick" else 1
	var choice := await hud.choose(["UI_CHOICE_KICK_ME", "UI_CHOICE_KICK_HIKMET"], 5.0, pick)
	hud.set_objective("")
	if choice == 0 and await _player_kick():
		_outcome = "1.2"
		garage.panel_screen.modulate = Color("ff5a4a")
		garage.panel_catlat()
		GameState.telsiz_bag = mini(5, GameState.telsiz_bag + 1)
		hud.set_signal(GameState.telsiz_bag)
		GameState.flags["panel_cracked"] = true
		# Konuşma Hikmet'e dönük: platformun ortasından panele bakınca kamera bobinlerin ve ışık sütununun içinde kalıyordu
		player.face(hikmet.global_position + Vector3(0, 1.3, 0))
		await _t("D1_T_28")
		await Stage.oyuncu_don(player, garage.panel_screen.global_position, 0.4, 6.0)      # "Paneli çatlattın": çatlağa bakar
		await _h("D1_H_29")
	else:      # Hikmet'e bırakıldı ya da Tolga üç kez tutturamadı: işi Hikmet bitirir
		_outcome = "1.1"
		phase = "departing"
		await _hikmet_kick()
		player.face(hikmet.global_position + Vector3(0, 1.3, 0))
		await _h("D1_H_27")
	GameState.set_outcome(1, _outcome)
	garage.alarm = false
	garage.takildi = false

	# Kalkış
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(garage, "spin", 14.0, 2.0)
	tw2.tween_property(garage.machine_light, "light_energy", 8.0, 2.0)
	hud.bark("SPK_HIKMET", "D1_H_30", 3.0)
	player.shake(0.6)
	# Girdap açılır: kâğıtlar, terlik ve ufak eşyalar içine çekilir, oda sarsılır
	create_tween().tween_property(garage, "portal", 1.0, 1.2)
	_suck_papers()
	for i in 4:
		get_tree().create_timer(i * 0.35, false).timeout.connect(func(): player.shake(0.5 + i * 0.15))
	await _wait_seconds(1.4)
	# Zaman tüneli: garaj girdaba döner, yıl sayacı 2026'dan 1453'e akar, beyaz patlama. Çanta, telsiz ve istemler
	# tünelin üstünde kalmasın
	hud.set_cinematic(true)
	hud.set_prompt("")
	hud.set_red_progress(0.0)
	var vortex := preload("res://scripts/ui/time_vortex.gd").new()
	add_child(vortex)
	vortex.layer = TimeVortex.SOZ_ALTI      # Hikmet'in son sözü sürüyor: altyazı ve başarım yazısı girdapla burulup okunmuyordu
	await vortex.play(2026, 1453, 0.4 if GameState.autotest else 3.4)
	hud.set_fade(1.0, Color.WHITE)
	vortex.queue_free()
	await _wait_seconds(0.4)
	await _end_chapter()


# ---------------------------------------------------------------- açılış, kanıt, kalkış

## Gece 03.00, Tolga'nın yatak odası: telefon çalar (E ile açılır), Hikmet garaja çağırır; Tolga "beş dakika daha"
## deyip yorganı çekince Hikmet'in terliği aralık pencereden kafasına gelir. Tolga kalkar, terliği alır, kapıdan çıkar.
var _bed_slipper_taken := false


func _bedroom() -> void:
	var bed := Bedroom.new()
	add_child(bed)
	garage.visible = false      # duvarın ardında kalan garaj ve sokak boşuna çizilmesin
	var fast := GameState.autotest
	# Bakış iki katlı: "bas" sahnenin çevirdiği yön, "cam" oyuncunun yastıkta başını çevirmesi (_yatak_bakis)
	var bas := Node3D.new()
	bed.add_child(bas)
	var cam := Camera3D.new()
	bas.add_child(cam)
	cam.fov = 62.0
	var eye := bed.world(Bedroom.PILLOW + Vector3(0.05, 0.1, 0.1))
	bas.global_position = eye
	# Açılış: yastıktan yağmurlu pencereye (dümdüz boş tavana bakmak bozuk görüntü gibi duruyordu)
	bas.look_at(bed.world(Bedroom.LIE_LOOK))
	cam.make_current()
	_yatak_cam = cam
	_yatak_ac = Vector2.ZERO
	hud.set_cinematic(true)
	hud.set_objective("")
	# Karanlık, yağmur; saat 03:00. Telefon titremeye başlar, kamera (Tolga'nın gözü) komodine döner.
	hud.set_fade(1.0)
	await hud.card([[tr("UI_BED_TIME"), 30, Color("ffd24a")]], 0.2 if fast else 1.6)
	hud.clear_card()
	hud.fade_to(0.0, 1.4)
	if not fast:
		await get_tree().create_timer(1.2, false).timeout
	bed.set_ringing(true)
	var ph := bed.world(Bedroom.PHONE)
	var look := func(to: Vector3, secs: float) -> void:
		var q0 := bas.global_transform.basis.get_rotation_quaternion()
		var q1 := Transform3D().looking_at(to - bas.global_position, Vector3.UP).basis.get_rotation_quaternion()
		var tw := create_tween()
		tw.tween_method(func(k: float): bas.global_basis = Basis(q0.slerp(q1, smoothstep(0.0, 1.0, k))), 0.0, 1.0, secs)
		await tw.finished
	await look.call(ph, 0.2 if fast else 1.3)
	hud.set_prompt(tr("UI_PROMPT_BED_PHONE"))
	var t := 0.0
	while not fast and t < 9.0:
		if get_tree().paused:      # süre akmaz, menüde basılan E telefonu açmaz (ilk replik menünün arkasında çalıyordu)
			await get_tree().process_frame
			continue
		if hud._pressed("interact"):
			break
		t += get_process_delta_time()
		await get_tree().process_frame
	hud.set_prompt("")
	bed.set_ringing(false)
	Audio.sfx("ui_select", -8.0)
	# Replik geçmek hiç öğretilmiyordu (ipucu altyazı kutusunda küçük gri yazı): oyunun ilk repliğinde ortada da durur
	if not fast:
		hud.set_qte(GameState.tr_pad("UI_CONTINUE"))
	await _t("D1P_T_01")
	hud.set_qte("")
	# Telefon komodinde hoparlörde: Hikmet cevap verirken Tolga kalkar, konuşma sürerken odada yürür, pencereden karşıdaki garaja
	# bakar, "sabah konuşsak" deyince yatağa döner (oyunun ilk yarım dakikası yatakta donuk dinleniyordu)
	hud.soz_akisi([["SPK_HIKMET", "D1P_H_02"], ["SPK_TOLGA", "D1P_T_03"], ["SPK_HIKMET", "D1P_H_04"], ["SPK_TOLGA", "D1P_T_05"],
		["SPK_HIKMET", "D1P_H_06"]])
	_yatak_cam = null
	await _yataktan_kalk(bed, cam, Bedroom.WINDOW)
	await _odada_gez(bed)
	# "Beş dakika daha": yatağa uzanır, pencereye döner, gözlerini kapatır (ekran kararır)...
	bas.look_at(bed.world(Bedroom.LIE_LOOK))
	var goz := player.camera.global_transform
	cam.global_transform = goz
	cam.make_current()
	hud.set_cinematic(true)
	player.global_position = Garage.SPAWN_POS
	var yat := create_tween()
	yat.tween_method(func(k: float) -> void: cam.global_transform = goz.interpolate_with(bas.global_transform, k), 0.0, 1.0, 0.2 if fast else 1.1).set_trans(Tween.TRANS_SINE)
	await yat.finished
	_yatak_ac = Vector2.ZERO
	_yatak_cam = cam
	_goz_kapa()
	await hud.soz_bitsin()
	Audio.sfx("radio_beep", -12.0, 0.6)
	await _t("D1P_T_07")
	_goz_son = true
	while not _goz_kapandi:
		await get_tree().process_frame
	# ...pencereden terlik: kafaya çarpar, ekran açılır, sarsılır
	hud.fade_to(0.0, 0.08)
	var win := bed.world(Bedroom.WINDOW)
	_yatak_cam = null
	cam.rotation = Vector3.ZERO
	bas.look_at(win)
	Audio.sfx("whoosh_fly", -4.0, 1.4)
	bed.throw_slipper(eye + Vector3(0.05, 0.02, -0.12))
	if not fast:
		await get_tree().create_timer(0.55, false).timeout
	var shake := create_tween()
	for k in 6:
		shake.tween_property(cam, "rotation:z", 0.08 * (1.0 if k % 2 == 0 else -1.0) * (1.0 - k / 6.0), 0.04)
	shake.tween_property(cam, "rotation:z", 0.0, 0.05)
	await _h("D1P_H_08")
	# Kalkar: terliği alıp kapıya
	await _yataktan_kalk(bed, cam, Bedroom.SLIPPER_REST)
	bas.queue_free()
	player.show_sleeves(1.6)      # ayağa kalkınca kolun pijama olduğu görünsün
	# Kontrol kalkar kalkmaz oyuncuda: Tolga söylenirken ("...kravatımı takayım") terliğe yürünür (eskiden bu söz de
	# donuk beklenirdi; yatak odası 40 sn girdisizdi). Yürüme tuşları burada da görünür (ilk kez garajda, 90. sn'de çıkıyordu).
	_bed_slipper_taken = false
	player.frozen = false
	hud.bark("SPK_TOLGA", "D1P_T_09", 6.3)
	hud.show_controls(true, "UI_CONTROLS_CH1")
	hud.set_objective(tr("UI_OBJ1P_SLIPPER"), bed.world(Bedroom.SLIPPER_REST) + Vector3(0, 0.2, 0), 0.3)
	var took := func(id: String) -> void:
		if id == "bed_slipper" and not _bed_slipper_taken:
			_bed_slipper_taken = true
			var sl := bed.get_children().filter(func(n): return n is Node3D and n.find_child("Interact_bed_slipper", false, false) != null)
			for n in sl:
				(n as Node3D).queue_free()
			Audio.sfx("al", -13.5, 1.28)
			_hold_slipper()
	player.interacted.connect(took)
	var prompt := func(id: String) -> void:
		if id == "bed_slipper" and not _bed_slipper_taken:
			hud.set_prompt(tr("UI_PROMPT_BED_SLIPPER"))
		elif id == "bed_door" and _bed_slipper_taken:
			hud.set_prompt(tr("UI_PROMPT_BED_DOOR"))
		elif id.begins_with("bed_"):
			hud.set_prompt("")
	player.focus_changed.connect(prompt)
	if fast:
		took.call("bed_slipper")
	while not _bed_slipper_taken:
		await get_tree().process_frame
	hud.set_prompt("")
	hud.bark("SPK_TOLGA", "D1P_T_10", 3.0)
	hud.set_objective(tr("UI_OBJ1P_DOOR"), bed.world(Bedroom.DOOR) + Vector3(0, 1.2, -0.2))
	# Kapının 0,6 m içi: test oyuncuyu noktanın 0,5 m ötesine koyar, kapı eşiğinin dışı zeminsizdi (WARN_VOID_TELEPORT)
	await _wait_near(bed.world(Bedroom.DOOR - Vector3(0, 0, 0.6)), 1.0)
	player.frozen = true
	hud.show_controls(false)
	hud.set_prompt("")
	hud.set_objective("")
	Audio.sfx("door_metal", -12.0)
	await hud.fade_to(1.0, 0.2 if fast else 0.6)
	player.interacted.disconnect(took)
	player.focus_changed.disconnect(prompt)
	# Ekran kararmışken oyuncu garaja alınır, sonra oda sökülür: kapının önünde zeminsiz kalmasın (PACE testinde
	# WARN_VOID_TELEPORT: oda sökülünce donmuş oyuncunun altı boşalıyordu)
	player.global_position = Garage.SPAWN_POS
	bed.queue_free()
	garage.visible = true


## Yataktan kalkar: kamera yastıktan oyuncunun gözüne geçer
func _yataktan_kalk(bed: Bedroom, cam: Camera3D, bak: Vector3) -> void:
	player.global_position = bed.world(Bedroom.STAND)
	player.face(bed.world(bak))
	var sit := create_tween()
	sit.tween_property(cam, "global_transform", player.camera.global_transform, 0.2 if GameState.autotest else 0.9).set_trans(Tween.TRANS_SINE)
	await sit.finished
	player.camera.make_current()
	hud.set_cinematic(false)


## Telefon konuşması sürerken oyuncu odada serbesttir: önce pencereden karşıdaki garaja bakar, "Sabah konuşsak olmaz mı?" sözüyle
## yatağa dönme işi açılır, E ile yatar
func _odada_gez(bed: Bedroom) -> void:
	var kutu := Props.interactable(bed, "bed_yat", Vector3(1.2, 0.7, 1.9), Vector3(-1.3, 0.45, -0.62))
	var pencere := bed.world(Bedroom.WINDOW)
	player.frozen = false
	hud.show_controls(true, "UI_CONTROLS_CH1")
	hud.set_objective(tr("UI_OBJ1P_WINDOW"), pencere + Vector3(0, 0.15, 0.1))
	var bakti := false
	var yatilir := false
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if GameState.autotest and not bakti:
			player.global_position = bed.world(Vector3(Bedroom.WINDOW.x - 0.1, 0, -0.75))
			player.face(pencere + Vector3(0, -0.25, 0))
			await _wait_seconds(2.5)
		var d := pencere - player.camera.global_position
		if not bakti and Vector2(d.x, d.z).length() < 1.7 and (-player.camera.global_basis.z).angle_to(d) < 0.6:
			bakti = true
			if not yatilir:
				hud.set_objective("")
		if not yatilir and (not hud.chain_busy() or str(hud.simdiki.get("anahtar", "")) in ["D1P_T_05", "D1P_H_06"]):
			yatilir = true
			hud.set_objective(tr("UI_OBJ1P_BED"), bed.world(Bedroom.PILLOW), 0.35)
		if not yatilir:
			continue
		if GameState.autotest:
			await _bot_e("bed_yat", bed.world(Bedroom.STAND), bed.world(Vector3(-1.2, 0.5, -0.6)))
			break
		var orada := player.focus_id == "bed_yat"
		hud.set_prompt(tr("UI_PROMPT_BED_LIE") if orada else "")
		if orada and Input.is_action_just_pressed("interact"):
			break
	player.frozen = true
	kutu.queue_free()
	hud.set_prompt("")
	hud.set_objective("")
	hud.show_controls(false)


## Bot, gerçek oyuncunun E'ye basacağı kutuya bakıp E'yi kullanır: kutu odak almazsa oyuncu orada sonsuza dek beklerdi
var _kusur := 0


func _bot_e(id: String, yer: Vector3, bak: Vector3) -> void:
	player.global_position = yer
	player.face(bak)
	for i in 40:
		await get_tree().physics_frame
		if player.focus_id == id:
			break
	if player.focus_id != id:
		_kusur += 1
		printerr("AUTOTEST: '%s' kutusu odak almıyor (odak: '%s')" % [id, player.focus_id])
	_on_interact(id)


## Yatarken baş yastıkta fareyle (kolda sağ çubukla) çevrilir: telefon konuşması 25 sn hiç oynanmadan izleniyordu
var _yatak_cam: Camera3D
var _yatak_ac := Vector2.ZERO


func _input(event: InputEvent) -> void:
	if _yatak_cam and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var ters := -1.0 if GameState.settings.get("invert_y", false) else 1.0
		_yatak_ac -= Vector2(event.relative.x, ters * event.relative.y) * Player.MOUSE_SENS * float(GameState.settings["mouse"])


func _yatak_bakis(delta: float) -> void:
	if not is_instance_valid(_yatak_cam):
		return
	_yatak_ac -= Input.get_vector("look_left", "look_right", "look_up", "look_down") * 1.8 * delta
	_yatak_ac = _yatak_ac.clamp(Vector2(-0.75, -0.42), Vector2(0.75, 0.5))
	_yatak_cam.rotation = Vector3(_yatak_ac.y, _yatak_ac.x, 0)


## "Beş dakika daha": gözleri oyuncu kapatır (basılı tut); bırakırsa aralanır. Uyumazsa da terlik gelir.
## Söz sürerken en çok 0,82 kararır (yazı ve oda seçilir); son söz bitince (_goz_son) tam kapanır.
var _goz_son := false
var _goz_kapandi := false


func _goz_kapa() -> void:
	if GameState.autotest:
		while not _goz_son:
			await get_tree().process_frame
		await hud.fade_to(0.85, 0.2)
		_goz_kapandi = true
		return
	hud.set_qte(GameState.tr_pad("UI_PROMPT1_SLEEP"), true)
	hud.konusurken_is = true      # E bu sürede gözün işi, repliği geçmez (Boşluk ve tık geçer)
	var k := 0.0
	var t := 0.0
	var tavan := 0.82
	while not (_goz_son and ((k >= 1.0 and tavan >= 0.95) or t > 5.0)):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		if _goz_son:
			t += dt
			tavan = move_toward(tavan, 0.96, dt * 0.5)
		k = clampf(k + (dt / 1.7 if Input.is_action_pressed("interact") else -dt * 0.8), 0.0, 1.0)
		hud.set_fade(smoothstep(0.0, 1.0, k) * tavan)
	hud.konusurken_is = false
	hud.set_qte("")
	if k >= 1.0:
		await get_tree().create_timer(0.7, false).timeout
	_goz_kapandi = true


## Yağmurlu sokaktan garaja: kamera kaldırımdan yarı açık kepengin altından süzülür, Hikmet'e varınca oyuncunun
## gözüne geçer. Otomatik testte atlanır.
func _intro_camera() -> void:
	if GameState.autotest or not garage.outside:
		await hud.fade_to(0.0, 1.2)
		return
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 60.0
	var a := Vector3(-1.2, 1.6, 10.0)
	var b := Vector3(0.0, 0.55, 3.6)
	var c := player.camera.global_position
	var look := hikmet.global_position + Vector3(0, 1.3, 0)
	cam.global_position = a
	cam.look_at(Vector3(0, 0.6, 3.0))
	cam.make_current()
	hud.fade_to(0.0, 1.0)
	var leg1 := func(k: float) -> void:
		cam.global_position = a.lerp(b, smoothstep(0.0, 1.0, k))
		cam.look_at(Vector3(0, 0.6, 3.0).lerp(look, smoothstep(0.5, 1.0, k)))
	var leg2 := func(k: float) -> void:
		cam.global_position = b.lerp(c, smoothstep(0.0, 1.0, k))
		cam.look_at(look)
	var tw := create_tween()
	tw.tween_method(leg1, 0.0, 1.0, 3.2)
	tw.tween_method(leg2, 0.0, 1.0, 1.4)
	await tw.finished
	player.camera.make_current()
	cam.queue_free()


## Yatak odasında alınan terlik garaja dek Tolga'nın elinde (kameranın sağ altında) görünür; demoda Hikmet'e uzatılır.
var _held_slipper: Node3D
const TERLIK_EL := Vector3(-0.31, -0.27, -0.55)
## Terlik topuğundan tutulur: [nokta, burun yönü, ekose yüz] (Tolga'nın eli de, Hikmet'in eli de)
const TERLIK_SAP := [Vector3(0, 0.02, -0.1), Vector3(0, 0, 1), Vector3(0, 1, 0)]


func _slipper_model() -> Node3D:
	if Bedroom.YENI:
		return preload("res://scripts/level/yatak_model.gd").terlik()
	var n := Node3D.new()
	Props.box(n, Vector3(0.12, 0.03, 0.28), Vector3(0, 0.015, 0), Color("3a5a8a"))
	Props.box(n, Vector3(0.13, 0.04, 0.08), Vector3(0, 0.05, 0.06), Color("2a4a7a"))
	EsyaModel.k38(n, "esya_terlik", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1)})
	return n


func _hold_slipper() -> void:
	if _held_slipper or player.camera == null:
		return
	_held_slipper = _slipper_model()
	# Topuğundan kavrar: burnu yukarı ve ileri, ekose yüzü oyuncuya; solda ve aşağıda (tabanı ekranın ortasını kaplıyordu,
	# parmaklar yanında boşluğu tutuyordu)
	_held_slipper.set_meta("tutus_sap", TERLIK_SAP.slice(0, 2))
	_held_slipper.position = TERLIK_EL
	player.hold_model(_held_slipper)      # sol el tutar, kumanda cebe girer (bir el iki şey tutmaz)
	var burun := Vector3(0.14, 0.42, -0.9).normalized()
	var yan := Vector3(0.0, 0.9, 0.45).cross(burun).normalized()
	_held_slipper.basis = Basis(yan, burun.cross(yan), burun)


## Kanıt, oyuncunun eliyle: terliği Hikmet'e verir, Hikmet platforma atar, Tolga kolu çeker; girdap, flaş, terlik yok.
## İki saniye sonra geri gelir, içinde bir ok saplı; Tolga onu eline alıp bakar. (Eskiden 13 sn donuk izleniyordu.)
var slipper: Node3D
var _terlik_verildi := false
var _ok_alindi := false
const KOL_SURE := 1.8


func _slipper_demo() -> void:
	phase = "ver"
	hud.show_controls(false)
	hud.set_objective(tr("UI_OBJ1_GIVE"), hikmet, HIKMET_ISARET.y)
	_on_focus(player.focus_id)
	if GameState.autotest:
		await _bot_e("hikmet", hikmet.global_position + Vector3(0.3, 0, 1.3), hikmet.global_position + Vector3(0, 1.2, 0))
	while not _terlik_verildi:
		await get_tree().process_frame
	phase = "lever"
	hud.set_prompt("")
	hud.set_objective("")
	slipper = _slipper_model()
	garage.add_child(slipper)
	# Teslim: Tolga yatak odasından getirdiği terliği Hikmet'e uzatır, Hikmet elinin içine alır
	await _hikmet_yanas()
	var toward := hikmet.global_position - player.global_position
	toward.y = 0.0
	slipper.global_position = player.global_position + Vector3(0, 1.0, 0) + toward.normalized() * 0.5
	if _held_slipper:
		slipper.global_transform = _held_slipper.global_transform
		_held_slipper.queue_free()
		_held_slipper = null
	slipper.visible = true
	# Hikmet uzanır, terlik uzanan avuca geçer, sonra göğüs hizasında tutar (kolu sarkarken terlik havada süzülüyordu)
	var elbow: Node3D = hikmet.rig.elbow_r
	Stage.reach(hikmet, hikmet.global_position + Vector3(0, 1.12, 0) - toward.normalized() * 0.5, 0.35)      # göğüs hizasında, bir kol boyu önü
	await _wait_seconds(0.42)
	var bas := slipper.global_transform
	var sapli := SapTutus.sar(slipper, TERLIK_SAP)      # topuğu yumrukta, burnu yukarı, ekosesi oyuncuya
	garage.add_child(sapli)
	bas = bas * slipper.transform.affine_inverse()
	sapli.global_transform = bas
	var al := func(k: float) -> void:
		var son := elbow.global_transform * SapTutus.dirsekte()
		sapli.global_transform = bas.interpolate_with(son.orthonormalized(), k)
	var hand_tw := create_tween()
	hand_tw.tween_method(al, 0.0, 1.0, 0.05 if GameState.autotest else 0.28).set_trans(Tween.TRANS_SINE)
	await hand_tw.finished
	sapli.reparent(elbow)
	await _wait_seconds(0.4)
	SapTutus.tut(hikmet, sapli)
	await _h("D1_H_DEMO_1")
	var pad := Garage.PLATFORM_POS + Vector3(0, 0.15, 0.2)
	await _hikmet_savur()
	SapTutus.cikar(slipper, garage)
	hikmet.rig.release_item()
	var from := slipper.global_position
	var arc := func(k: float) -> void:
		slipper.global_position = from.lerp(pad, k) + Vector3(0, sin(k * PI) * 0.8, 0)
		slipper.rotation = Vector3(0, k * TAU, 0)
	var fly := create_tween()
	fly.tween_method(arc, 0.0, 1.0, 0.05 if GameState.autotest else 0.7)
	await fly.finished
	Audio.sfx("land_thud", -10.0)
	_hikmet_git(Garage.HIKMET_POS, 0.0)      # kolu çekecek oyuncunun önünden çekilir (gövdesi ekranın yarısını kapatıyordu)
	await _kol_cek()
	await _terlik_gider()
	hud.set_fade(0.8, Color("d8f8ff"))
	hud.fade_to(0.0, 0.5, Color("d8f8ff"))
	Audio.sfx("esinti", -1.5, 0.90)
	slipper.visible = false
	slipper.scale = Vector3.ONE
	player.frozen = false
	# Dönüş sözden önce görülsün: işaret terlik kaybolur kaybolmaz platformda
	hud.set_objective(tr("UI_OBJ1_WATCH"), Garage.PLATFORM_POS + Vector3(0.2, 1.0, 0.2))
	player.shake(0.4)
	var down := create_tween().set_parallel()
	down.tween_property(garage, "spin", 1.0, 1.4)
	down.tween_property(garage, "portal", 0.0, 0.8)
	hikmet.emote("think")
	await _wait_seconds(2.2)
	# ...ve geri döner: içinde ok, üstünde toz
	create_tween().tween_property(garage, "portal", 0.7, 0.2)
	await _wait_seconds(0.25)
	hud.set_fade(0.6, Color("d8f8ff"))
	hud.fade_to(0.0, 0.4, Color("d8f8ff"))
	var arrow := MeshInstance3D.new()
	arrow.mesh = Assault.arrow_mesh()
	arrow.material_override = Crowd.material()
	slipper.add_child(arrow)
	arrow.rotation_degrees = Vector3(62, 20, 0)      # ucu (+z) terliğin tabanında, tüyü yukarıda (temreni havaya bakıyordu)
	arrow.position = Vector3(0, 0.02, 0.02) - arrow.basis.z * 0.49
	slipper.scale = Vector3.ONE * 1.6
	slipper.rotation = Vector3(0, 0.6, 0)
	slipper.visible = true
	# Girdabın ağzından düşer, platformun oyuncudan yana kenarına iner (kolun başında duran da görür)
	var agiz := Garage.PLATFORM_POS + Vector3(0.1, 1.35, 0.1)
	var inis := Garage.PLATFORM_POS + Vector3(0.38, 0.15, 0.36)
	var dus := create_tween()
	dus.tween_method(func(k: float) -> void:
		slipper.global_position = agiz.lerp(inis, k) + Vector3(0, (0.35 * k - 1.2 * k * k + 0.85 * k), 0) * 0.35
		slipper.rotation = Vector3(0, 0.6 + (1.0 - k) * 2.5, (1.0 - k) * 0.6), 0.0, 1.0, 0.05 if GameState.autotest else 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await dus.finished
	Vfx.dust(garage, inis, 0.15)
	Audio.sfx("land_thud", -6.0)
	create_tween().tween_property(garage, "portal", 0.0, 0.5)
	create_tween().tween_property(garage.lever, "rotation:z", 0.0, 0.05 if GameState.autotest else 0.6).set_trans(Tween.TRANS_BACK)
	# Oku saplı terliği Tolga eline alır; "bu gerçek ok" sözü (_run) elindekine bakarken söylenir. İşaret ve E, terlik iner
	# inmez açık; "...Döndü" sözü oyuncu terliği görünce (en geç 3 sn'de) başlar: yalnız altyazıdan öğreniliyordu
	phase = "ok"
	Props.interactable(slipper, "ok_terlik", Vector3(0.5, 0.6, 0.5), Vector3(0, 0.25, 0))
	hud.set_objective(tr("UI_OBJ1_ARROW"), slipper, 0.6)
	_on_focus(player.focus_id)
	await _wait_seconds(0.4)
	await _gorsun(slipper, 3.0)
	hud.say_chain([["SPK_HIKMET", "D1_H_DEMO_2"]])
	if GameState.autotest:
		await _bot_e("ok_terlik", Vector3(inis.x + 0.7, 0.0, inis.z + 1.0), inis + Vector3(0, 0.25, 0))
	while not _ok_alindi:
		await get_tree().process_frame
	hud.set_prompt("")
	hud.set_objective("")
	hikmet.look_target = player
	_oklu_terlik_ele()
	while hud.chain_busy():
		await get_tree().process_frame


## Oyuncu şeye bakana dek (en çok `en` sn) bekler; kamera çevrilmez
func _gorsun(n: Node3D, en: float) -> void:
	var t := 0.0
	while t < en and not GameState.autotest and not _ok_alindi:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var d := n.global_position + Vector3(0, 0.35, 0) - player.camera.global_position
		if (-player.camera.global_basis.z).angle_to(d) < 0.6:
			break


## "O kıyafetle mi?": terlik tezgâha konunca oyuncu boy aynasına geçer, sözler orada biter ve kostüm karartması aynanın
## önünde iner (eskiden terlik bırakıldıktan sonra 25 sn yapacak iş yoktu, kostüm de hiç görünmüyordu)
const AYNA := Vector3(Garage.W / 2.0 - 0.13, 0.0, 1.9)
const AYNA_ONU := Vector3(Garage.W / 2.0 - 1.8, 0.0, 1.8)      # yansıma camın ortasında (kutuların önünde)
var _ayna_vakti := false


func _aynaya_gec() -> void:
	var hedefte := false
	var vardi := false
	if GameState.autotest:
		await _bot_e("tezgah_terlik", garage.to_global(Vector3(-2.7, 0, -0.95)), garage.to_global(TERLIK_YERI))
	while true:
		if _terlik_birakildi and _ayna_vakti and not hedefte:
			hedefte = true
			hud.set_objective(tr("UI_OBJ1_MIRROR"), AYNA + Vector3(0, 1.75, 0))
		if hedefte and GameState.autotest:
			player.global_position = AYNA_ONU
			player.face(AYNA + Vector3(0, 1.3, 0))
		if hedefte and not vardi and Vector2(player.global_position.x - AYNA_ONU.x, player.global_position.z - AYNA_ONU.z).length() < 1.1:
			vardi = true
			hud.set_objective("")
		if not hud.chain_busy() and vardi:
			return
		await get_tree().process_frame


## Kolu oyuncu çeker: basılı tuttukça halkalar hızlanır, girdap açılır; erken bırakırsa makine söner, kol geri gelir.
func _kol_cek() -> void:
	var panel_kutu := garage.panel_node.find_child("Interact_panel", false, false) as StaticBody3D
	if panel_kutu:
		panel_kutu.collision_layer = 0      # aynı yerde duran panel istemi kolun önüne geçmesin
	var kutu := Props.interactable(garage.lever, "lever", Vector3(0.42, 0.7, 0.55), Vector3(-0.06, 0.26, 0.12))
	hud.set_objective(tr("UI_OBJ1_LEVER"), garage.lever, 0.62)
	var k := 0.0
	var tutuyor := false
	var ses := 0.0
	var yerde := slipper.global_position if is_instance_valid(slipper) else Vector3.INF
	while k < 1.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		ses -= dt
		var basili := Input.is_action_pressed("interact")
		if GameState.autotest:
			basili = true
			dt = maxf(dt, 0.4)
		elif not tutuyor and (player.focus_id != "lever" or _platformda()):
			basili = false
		if basili != tutuyor:
			tutuyor = basili
			if tutuyor and ses <= 0.0:
				ses = 2.0
				Audio.sfx("machine_spin", -2.0, 1.4)
			if not tutuyor:
				player.release_grab()
		if tutuyor and not GameState.autotest:
			player.reach_grab(garage.lever.to_global(Vector3(-0.1, 0.39, 0)))
		k = clampf(k + (dt / KOL_SURE if tutuyor else -dt * 0.9), 0.0, 1.0)
		garage.lever.rotation.z = deg_to_rad(-70.0) * smoothstep(0.0, 1.0, k)
		garage.spin = lerpf(1.0, 11.0, k)
		garage.portal = k * k
		if yerde != Vector3.INF:      # kol çekilirken terlik yalnız titrer, bir karış havalanır; gidişi kol oturunca (_terlik_gider)
			var h := smoothstep(0.3, 1.0, k)
			slipper.global_position = yerde + Vector3(randf_range(-0.012, 0.012), 0.22 * h, randf_range(-0.012, 0.012)) * minf(k * 2.0, 1.0)
			slipper.rotation.y += 1.4 * h * dt
		hud.set_red_progress(k, tr("UI_CH13_LEVER_BAR"))
		if tutuyor and randf() < dt * 9.0 * k:
			player.shake(0.12 + 0.2 * k)
		_on_focus(player.focus_id)
	hud.set_red_progress(0.0)
	hud.set_prompt("")
	hud.set_objective("")
	player.release_grab()
	Audio.sfx("kick_metal", -10.0, 0.7)      # kol yerine oturur
	kutu.queue_free()
	if panel_kutu:
		panel_kutu.collision_layer = 2


## Hikmet terliği almak için yanına gelir (2 m öteden uzanınca kolu başının üstüne kalkıyordu; makine aradaysa hiç gelmiyordu)
func _hikmet_yanas() -> void:
	var d := player.global_position - hikmet.global_position
	d.y = 0.0
	if absf(d.length() - ELDEN_ARA) < 0.12:
		return
	player.frozen = true
	await _hikmet_git(player.global_position, ELDEN_ARA)
	player.frozen = false


## Kol yerine oturunca bakış platforma döner, terlik girdaba girip kaybolur (oyuncu panele bakarken kadraj dışında gidiyordu)
func _terlik_gider() -> void:
	if GameState.autotest:
		return
	player.frozen = true
	var bas := slipper.global_position
	var agiz := Garage.PLATFORM_POS + Vector3(0, 1.3, 0.0)
	# Önce ışık küresinin önünde, oyuncudan yana döner (kürenin içinde seçilmiyordu), sonra içine çekilir
	var on := player.camera.global_position - agiz
	on.y = 0.0
	var once := agiz + on.normalized() * 0.62 + Vector3(0, -0.12, 0)
	await Stage.oyuncu_don(player, Garage.PLATFORM_POS + Vector3(0, 0.95, 0.1), 0.4)
	Audio.sfx("machine_jump", -12.0, 1.3)
	var r0 := slipper.rotation
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var e := smoothstep(0.0, 0.42, k)
		var ic := smoothstep(0.7, 1.0, k)
		var a := k * 13.0
		slipper.global_position = bas.lerp(once, e).lerp(agiz, ic * ic) + Vector3(0, 0.09 * sin(a), 0) * e * (1.0 - ic)
		slipper.rotation = r0 + Vector3(k * 4.0, a, k * 2.5)
		slipper.scale = Vector3.ONE * lerpf(lerpf(1.0, 1.5, e), 0.12, ic), 0.0, 1.0, 1.7)
	await tw.finished


## Hikmet makineye döner, kolunu geri çeker, savurur; terlik savuruşun ucunda elden çıkar (kolu kıpırdamadan uçuyordu)
func _hikmet_savur() -> void:
	if GameState.autotest:
		return
	hikmet.look_target = garage.rings[0]
	await _wait_seconds(0.45)
	var rg: Rig = hikmet.rig
	if rg.arm_r == null or rg.elbow_r == null:
		return
	var tw := create_tween()
	tw.tween_property(rg.arm_r, "rotation", Vector3(0.75, 0.0, -0.3), 0.34).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(rg.elbow_r, "rotation:x", -0.7, 0.34)
	tw.tween_interval(0.08)
	tw.tween_property(rg.arm_r, "rotation", Vector3(-1.45, 0.0, -0.12), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(rg.elbow_r, "rotation:x", -0.12, 0.17)
	await tw.finished


func _platformda() -> bool:
	return Vector2(player.global_position.x - Garage.PLATFORM_POS.x, player.global_position.z - Garage.PLATFORM_POS.z).length() < 1.12


## Oklu terlik sol elde: tabanı oyuncuya dönük, okun sapı yukarı uzanır
func _oklu_terlik_ele() -> void:
	slipper.scale = Vector3.ONE
	var govde := slipper.find_child("Interact_ok_terlik", false, false)
	if govde:
		govde.queue_free()
	slipper.position = Vector3(-0.16, -0.2, -0.55)
	slipper.rotation_degrees = Vector3(28, -35, 24)
	player.hold_model(slipper)
	Audio.sfx("al", -13.5, 1.28)


## Kostüm karartmasında oklu terlik tezgâhın ucuna bırakılır (kalkışta girdaba buradan savrulur)
func _terlik_tezgaha() -> void:
	if not is_instance_valid(slipper):
		return
	if _tezgah_kutu:
		_tezgah_kutu.queue_free()
		_tezgah_kutu = null
	if _terlik_birakildi:
		return
	slipper.reparent(garage, false)
	slipper.scale = Vector3.ONE
	slipper.position = TERLIK_YERI
	slipper.rotation = Vector3(0, 0.9, 0)


const TERLIK_YERI := Vector3(-3.55, 0.905, -1.05)
var _tezgah_kutu: Node
var _terlik_birakildi := false
var _halka_kutu: Node
var _halka_itildi := 0


## Oyuncu oklu terliği tezgâha kendisi bırakır (konuşma bu sırada akar; eskiden yalnız dinleniyordu)
func _terlik_birak() -> void:
	if _terlik_birakildi or not is_instance_valid(slipper):
		return
	_terlik_birakildi = true
	hud.set_prompt("")
	hud.set_objective("")
	var bas := slipper.global_transform
	slipper.reparent(garage)
	slipper.global_transform = bas
	var son := Transform3D(Basis(Vector3.UP, 0.9), TERLIK_YERI)
	var ilk := slipper.transform
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: slipper.transform = ilk.interpolate_with(son, k), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished
	Audio.sfx("land_thud", -14.0, 1.5)
	player.hold_default()


## Hikmet anlatırken oyuncunun eli boş durmaz: halkaya bastırır, halka bir tur döner, makine homurdanır
func _halka_yokla() -> void:
	if not hud.chain_busy():
		return
	_halka_kutu = Props.interactable(garage, "halka", Vector3(1.7, 1.9, 0.7), Garage.PLATFORM_POS + Vector3(0, 1.35, 0.25))
	hud.set_objective(tr("UI_OBJ1_RING3") % 0, Garage.PLATFORM_POS + Vector3(0, 1.4, 0.4))
	while hud.chain_busy():
		await get_tree().process_frame
		if _halka_bekle and _halka_t <= 0.0 and _halka_sira >= _halka_itildi * 2 and is_instance_valid(_halka_kutu):
			_halka_bekle = false
			(_halka_kutu as StaticBody3D).collision_layer = 2
			hud.set_objective(tr("UI_OBJ1_RING3") % _halka_itildi, Garage.PLATFORM_POS + Vector3(0, 1.4, 0.4))
		elif not get_tree().paused:
			_halka_t -= get_process_delta_time()
	_halka_bitti()


## Üç itiş konuşmaya yayılır: 1. hemen, 2. "Karşında Zamanatör 3000", 3. "tek bir arızası var: çalışıyor" sözünde (üçü 4 sn'de
## bitiyor, kalan 17 sn'de iş kalmıyordu). Her itişte makinenin bir yeri daha uyanır.
var _halka_sira := 0
var _halka_bekle := false
var _halka_t := 0.0


func _halka_uyan(n: int) -> void:
	if n == 2:      # bobinden sütunlara ark çakar
		for i in 5:
			var sx := -1.0 if i % 2 == 0 else 1.0
			garage._arc(garage._dome_pos, Garage.PLATFORM_POS + Vector3(sx * 1.38, randf_range(0.8, 2.0), -0.3))
			await _wait_seconds(0.16)
	elif n >= 3:      # girdabın ağzı bir an açılır, alarm lambası yanar
		garage.alarm = true
		var tw := create_tween()
		tw.tween_property(garage, "portal", 0.55, 0.3)
		tw.tween_property(garage, "portal", 0.0, 1.1)
		await _wait_seconds(1.4)
		garage.alarm = false


## Üç kez hızlandırınca (ya da söz bitince) iş kapanır: hedef ve istem kalkar (kaç kez çevrilse de ekranda kalıyordu)
func _halka_bitti() -> void:
	if not is_instance_valid(_halka_kutu):
		return
	_halka_kutu.queue_free()
	_halka_kutu = null
	hud.set_prompt("")
	hud.set_objective("")


func _halka_it() -> void:
	_halka_itildi += 1
	_terlikle_it()
	Audio.sfx("machine_spin", -9.0, 0.8 + 0.12 * mini(_halka_itildi, 4))
	if _halka_tw and _halka_tw.is_valid():
		_halka_tw.kill()
	_halka_tw = create_tween()
	_halka_tw.tween_property(garage, "spin", minf(3.5 + _halka_itildi * 1.2, 8.0), 0.25)
	_halka_tw.tween_property(garage, "spin", 1.0, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_halka_uyan(_halka_itildi)
	if _halka_itildi < 3:
		_halka_bekle = true
		_halka_t = 2.6
		(_halka_kutu as StaticBody3D).collision_layer = 0      # halka hızlıyken istem yok
		hud.set_prompt("")
		hud.set_objective(tr("UI_OBJ1_RING_WAIT") % _halka_itildi)
	else:      # hızlanınca makine silkinir
		_halka_bitti()
		player.shake(0.25)
		Vfx.dust(garage, Garage.PLATFORM_POS + Vector3(randf_range(-1.0, 1.0), 2.2, -0.3), 0.4)


var _halka_tw: Tween


## Halkayı elindeki terlikle dürter (sol el terliği tutuyor, sağ el ortada yok: halka kimse dokunmadan hızlanıyordu)
func _terlikle_it() -> void:
	if not is_instance_valid(_held_slipper) or _held_slipper.get_parent() != player.camera:
		player.hand_gesture("reach")
		return
	var tw := create_tween()
	tw.tween_property(_held_slipper, "position", TERLIK_EL + Vector3(0.17, 0.13, -0.24), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_held_slipper, "position", TERLIK_EL, 0.34).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- Hikmet'in elindeki iş, televizyon

## Oyuncu çantayı doldururken Hikmet boş durmaz: konuşması bitince makinenin sol sütununa döner, bandını sıkılar.
## Oyuncu yanına gelince ya da çanta dolunca işini bırakıp ona bakar.
const HIKMET_IS := Vector3(-1.72, 0.0, -1.28)
var _hikmet_isi := false


func _hikmet_calis() -> void:
	if GameState.autotest:
		return
	while hud.chain_busy() and phase == "bag":
		await get_tree().process_frame
	await get_tree().create_timer(1.0, false).timeout
	if phase != "bag" or GameState.bag.size() >= 5:
		return
	_hikmet_isi = true
	hikmet.look_target = null
	await _hikmet_yuru(HIKMET_IS, Garage.PLATFORM_POS + Vector3(-1.38, 0, -0.3))
	while phase == "bag" and _hikmet_isi:
		var yakin := player.global_position.distance_to(hikmet.global_position) < 2.0 or GameState.bag.size() >= 5
		hikmet.look_target = player if yakin else null
		hikmet.rig.activity = "" if yakin or hikmet.talking else "paint"
		if not yakin and hikmet.look_target == null:
			hikmet.rotation.y = lerp_angle(hikmet.rotation.y, atan2(0.34, -0.62), clampf(get_process_delta_time() * 4.0, 0.0, 1.0))
		await get_tree().process_frame
	hikmet.rig.activity = ""


const HIKMET_KENAR := Vector3(-1.35, 0.0, 0.85)      # platformla tezgâh, tezgâhla ayna arasındaki yolun kenarı
const ELDEN_ARA := 1.15            # m: elden ele eşya verirken aralarındaki açıklık (daha yakında yüzü ekranı kaplıyor)
const HIKMET_HIZ := 1.4              # m/sn, terlikle
const MAKINE_ACIK := 1.3             # m: halkaların çevresinde yürünmeyen yarıçap
const MAKINE_ONU := Vector3(0.0, 0.0, 0.05)

## İşi bırakır, oyuncunun yanına gelir (kendi yerine yürüyordu: çanta garajın öbür ucunda dolunca kumanda 5 m uçuyordu)
func _hikmet_gel() -> void:
	_hikmet_isi = false
	hikmet.rig.activity = ""
	if _hikmet_tw and _hikmet_tw.is_valid():
		_hikmet_tw.kill()
	await _hikmet_git(player.global_position, ELDEN_ARA)      # dibindeyse geri çekilir (Stage.approach)
	await Stage.oyuncu_don(player, hikmet.global_position + Vector3(0, 1.35, 0), 0.3)


## Hikmet yer'in dur metre önüne yürür, varınca oyuncuya bakar; düz yol dönen halkalardan geçiyorsa makinenin önünden dolaşır
func _hikmet_git(yer: Vector3, dur: float) -> void:
	hikmet.look_target = null
	var y := Garage.PLATFORM_POS.y
	var a := Vector3(hikmet.global_position.x, y, hikmet.global_position.z)
	var p := Geometry3D.get_closest_point_to_segment(Garage.PLATFORM_POS, a, Vector3(yer.x, y, yer.z))
	if p.distance_to(Garage.PLATFORM_POS) < MAKINE_ACIK:
		var v := Vector3(MAKINE_ONU.x - yer.x, 0, MAKINE_ONU.z - yer.z)
		if v.length() < dur and v.length() > 0.05:      # makinenin önü oyuncunun dibi: oraya girip geri çekilmez, varacağı yere yürür
			yer = Vector3(yer.x, 0, yer.z) + v.normalized() * dur
			dur = 0.0
		else:
			await Stage.approach(hikmet, MAKINE_ONU, 0.0, HIKMET_HIZ)
	await Stage.approach(hikmet, yer, dur, HIKMET_HIZ)
	hikmet.look_target = player


var _hikmet_tw: Tween


func _hikmet_yuru(yer: Vector3, bak: Vector3) -> void:
	var yol := yer - hikmet.global_position
	yol.y = 0.0
	var don := func(h: Vector3, sn: float) -> void:
		var y0 := hikmet.rotation.y
		var y1 := y0 + wrapf(atan2(h.x, h.z) - y0, -PI, PI)
		var td := create_tween()
		td.tween_property(hikmet, "rotation:y", y1, sn)
		await td.finished
	await don.call(yol, 0.35)
	if not _hikmet_isi:
		return
	_hikmet_tw = create_tween()
	_hikmet_tw.tween_property(hikmet, "global_position", Vector3(yer.x, hikmet.global_position.y, yer.z), maxf(0.3, yol.length() / 1.1))
	var tw := _hikmet_tw
	while tw.is_valid() and tw.is_running():      # yarıda bırakılırsa (_hikmet_gel) burada takılmaz
		await get_tree().process_frame
	if _hikmet_isi:
		await don.call(bak - hikmet.global_position, 0.35)


## Oyuncu bu evrede oyalanırsa Hikmet bir kez daha seslenir (var olan sözüyle)
func _hatirlat(evre: String, key: String, sn: float) -> void:
	if GameState.autotest:
		return
	await get_tree().create_timer(sn, false).timeout
	if is_inside_tree() and phase == evre and not hud.is_talking() and not player.frozen and not _panel_busy:
		hud.bark("SPK_HIKMET", key, 4.2)


## Raftaki eski televizyon: camı kendi yüzünde, kanalları gölgelendiricide (kar, renk çubukları, maç, "belgesel")
const TV_YER := Vector3(3.462, 2.29, -1.0)
var _tv_mat: ShaderMaterial
var _tv_kanal := 0
var _tv_istemde := false


func _tv_kur() -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.36, 0.28)
	q.mesh = qm
	q.position = TV_YER
	q.rotation_degrees = Vector3(0, -90, 0)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform int kanal = 0;
uniform float gecis = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float kar = h(floor(uv * vec2(150.0, 110.0)) + floor(TIME * 24.0));
	vec3 c = vec3(kar * 0.75);
	if (kanal == 2) {
		float i = floor(uv.x * 7.0);
		c = vec3(mod(i, 2.0) < 1.0 ? 1.0 : 0.1, i < 4.0 ? 0.95 : 0.1, mod(floor(i / 2.0), 2.0) < 1.0 ? 0.9 : 0.1) * 0.75;
		if (uv.y > 0.74) c = vec3(floor(uv.x * 9.0) / 9.0 * 0.8);
	} else if (kanal == 3) {
		c = mod(floor(uv.x * 9.0 + TIME * 0.25), 2.0) < 1.0 ? vec3(0.10, 0.42, 0.12) : vec3(0.14, 0.50, 0.15);
		c = mix(c, vec3(0.85), smoothstep(0.012, 0.004, abs(fract(uv.x * 0.5 + TIME * 0.0139) - 0.5) * 2.0));
		for (int i = 0; i < 7; i++) {
			float f = float(i);
			vec2 a = vec2(fract(0.13 * f + 0.2 + 0.06 * sin(TIME * (0.5 + 0.13 * f) + f)), 0.2 + 0.1 * f + 0.05 * cos(TIME * (0.7 + 0.1 * f)));
			c = mix(c, mod(f, 2.0) < 1.0 ? vec3(0.85, 0.15, 0.12) : vec3(0.92, 0.85, 0.2), step(length((uv - a) * vec2(1.6, 0.62)), 0.026));
		}
		vec2 t = vec2(0.5 + 0.36 * sin(TIME * 0.9), 0.5 + 0.28 * cos(TIME * 1.3));
		c = mix(c, vec3(1.0), step(length((uv - t) * vec2(1.3, 1.0)), 0.016));
	} else if (kanal == 4) {
		c = mix(vec3(0.95, 0.52, 0.22), vec3(0.22, 0.14, 0.34), smoothstep(0.75, 0.0, uv.y));
		float dis = step(0.5, fract(uv.x * 13.0)) * 0.035;
		float kule = step(fract(uv.x * 3.0 + 0.1), 0.24) * 0.16;
		if (uv.y > 0.72 - dis - kule) c = vec3(0.07, 0.05, 0.07);
		float at = fract(TIME * 0.45);
		vec2 g = vec2(0.72, 0.86) - vec2(at, 0.55 * sin(at * 3.1416)) * vec2(0.6, 1.0);
		c = mix(c, vec3(1.0, 0.8, 0.4), step(length((uv - g) * vec2(1.3, 1.0)), 0.014) * step(at, 0.96));
		c += vec3(1.0, 0.7, 0.3) * smoothstep(0.16, 0.0, length(uv - vec2(0.76, 0.88))) * step(at, 0.12);
	}
	c = mix(c, vec3(kar * 0.8), max(gecis, 0.10));
	c *= 0.88 + 0.12 * sin(uv.y * 340.0);
	vec2 k = abs(uv - 0.5) * 2.0;
	float kose = smoothstep(1.0, 0.93, pow(pow(k.x, 9.0) + pow(k.y, 9.0), 1.0 / 9.0));
	ALBEDO = kanal == 0 ? vec3(0.012, 0.015, 0.014) : c * kose;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = kanal == 0 ? 0.0 : 1.0;
}
"""
	_tv_mat = ShaderMaterial.new()
	_tv_mat.shader = sh
	q.material_override = _tv_mat
	garage.add_child(q)


func _tv_bakiyor() -> bool:
	if player == null or player.camera == null or not player.kumanda_var:
		return false
	var d := garage.to_global(TV_YER) - player.camera.global_position
	return (-player.camera.global_basis.z).angle_to(d) < 0.3


## Kumandanın düğmesi: televizyona doğrultulduysa kanal değişir, değilse yalnız öter
func _kanal_degistir() -> void:
	if phase not in ["remote", "panel", "platform"]:
		return
	Audio.sfx("radio_beep", -12.0, 1.6)
	player.press_red(0.35)
	get_tree().create_timer(0.16, false).timeout.connect(func(): if red_hold <= 0.0: player.press_red(0.0))
	if not _tv_bakiyor():
		return
	_tv_kanal = _tv_kanal % 4 + 1
	_tv_mat.set_shader_parameter("kanal", _tv_kanal)
	Audio.sfx("radio_static", -12.0, randf_range(0.9, 1.2))
	var tw := create_tween()
	tw.tween_method(func(v: float): _tv_mat.set_shader_parameter("gecis", v), 1.0, 0.0, 0.45)


func _tv_istem() -> void:
	var goster := phase in ["remote", "panel"] and player.kumanda_var and not player.frozen and player.focus_id == "" and _tv_deniyor and _tv_bakiyor()
	if goster != _tv_istemde:
		_tv_istemde = goster
		hud.set_prompt(GameState.tr_pad("UI_PROMPT1_TV") if goster else "")


var _tv_deniyor := false


## Oyuncu televizyonu dener; ilgilenmezse 18 sn sonra Hikmet anlatmayı sürdürür
func _tv_dene() -> void:
	if GameState.autotest:
		_kanal_degistir()
		return
	_tv_deniyor = true
	hud.set_objective(tr("UI_OBJ1_TV2"), garage.to_global(TV_YER), 0.0)
	var t := 0.0
	var acildi := 0.0
	while t < 18.0 and acildi < 2.6:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		if _tv_kanal > 0:
			if acildi == 0.0:
				hud.set_objective("")
			acildi += dt
			t = 0.0
	_tv_deniyor = false
	hud.set_objective("")


## Kalkışta odadaki kâğıtlar (mantar panodan kopan notlar) ve terlik girdaba savrulur.
func _suck_papers() -> void:
	var center := Garage.PLATFORM_POS + Vector3(0, 1.3, 0)
	var things: Array[Node3D] = []
	for k in 14:
		var pp := Node3D.new()
		garage.add_child(pp)
		var kr: Color = [Color("f2ecd8"), Color("f6e27a"), Color("bfe0f0")][k % 3]
		if Esya.acik():
			Esya.ucan_kagit(pp, kr, k)
		else:
			Props.box(pp, Vector3(0.18, 0.005, 0.14), Vector3.ZERO, kr)
		pp.global_position = Vector3(randf_range(-3.6, 3.6), randf_range(0.4, 2.8), randf_range(-1.0, 2.6))
		things.append(pp)
	if slipper and slipper.visible:
		things.append(slipper)
	for n in things:
		var from := n.global_position
		var dur := randf_range(0.8, 1.5)
		var swirl := func(k: float) -> void:
			var p := from.lerp(center, k * k)
			p += Vector3(cos(k * 12.0), sin(k * 9.0), 0) * (1.0 - k) * 0.4
			n.global_position = p
			n.rotation = Vector3(k * 11.0, k * 7.0, k * 5.0)
			n.scale = Vector3.ONE * maxf(0.05, 1.0 - k * k)
		var tw := create_tween()
		tw.tween_interval(randf_range(0.0, 0.6))
		tw.tween_method(swirl, 0.0, 1.0, dur)
		tw.tween_callback(n.hide)


# ---------------------------------------------------------------- tekme

## Tolga tekme atar: güç çubuğu gidip gelir, yeşilde basılırsa makine çalışır.
## Zayıf tekmede Hikmet laf sokar, makine biraz daha söner, tekrar denenir. Üçü de zayıfsa makineyi Hikmet tekmeler (false):
## üçüncü zayıf tekme kendiliğinden tutuyordu, oyuncunun yaptığının bir sonucu yoktu.
func _player_kick() -> bool:
	phase = "kick"
	var panel_top := garage.panel_node.global_position + Vector3(0, 0.9, 0)
	player.face(panel_top)
	hud.set_objective(tr("UI_OBJ_KICK"))
	var meter := KickMeter.new()
	meter.label_text = GameState.tr_pad("UI_KICK_HINT")
	hud.add_child(meter)
	var vp := get_viewport().get_visible_rect().size
	meter.position = Vector2((vp.x - meter.size.x) / 2.0, vp.y * 0.24)   # hedef kutusunun altında (üstüne biniyordu)
	var tries := 0
	var z := "weak"
	while true:
		tries += 1
		meter.visible = true
		var t := randf() * 0.3
		var v := 0.0
		var speed := 0.9 + tries * 0.2
		var auto_at := 0.3 if tries == 1 else 0.7
		await get_tree().process_frame      # repliği kapatan basış aynı karede tekme sayılmasın
		while true:
			if get_tree().paused:
				await get_tree().process_frame
				continue
			t += get_process_delta_time()
			v = pingpong(t * speed, 1.0)
			meter.value = v
			if GameState.autotest and absf(v - auto_at) < 0.06:
				break
			if hud._pressed("kick"):
				break
			await get_tree().process_frame
		meter.flash = 1.0
		z = KickMeter.zone(v)
		var power: float = {"weak": 0.15, "sweet": 0.7, "strong": 1.0}[z]
		await _wait_seconds(0.15)
		meter.visible = false
		await player.kick(garage.panel_node.global_position, power, func(): _panel_hit(power))
		if z != "weak":
			break
		Vfx.dust(garage, garage.panel_node.global_position + Vector3(0, 1.1, 0), 0.4 + 0.3 * tries)
		garage.panel_screen.modulate = Color("6ff2c8").darkened(0.28 * tries)      # ekran her zayıf tekmede biraz daha söner
		Audio.sfx("ark", -10.0, lerpf(1.0, 1.0 - 0.15 * tries, 0.35))
		if tries >= 3:
			break
		await _h("D1_H_KICK_WEAK" if tries == 1 else "D1_H_KICK_WEAK2")
		player.face(panel_top)
	meter.queue_free()
	hud.set_objective("")
	phase = "departing"
	if z == "weak":
		return false
	if z == "strong":
		await _h("D1_H_KICK_STRONG")
	return true


## Hikmet tekme atar: kamera onu takip eder.
func _hikmet_kick() -> void:
	await Stage.settle(hikmet)      # yerine dönüşü sürüyorsa biter
	hikmet.kick_hit.connect(func(): _panel_hit(0.8), CONNECT_ONE_SHOT)
	hikmet.kick(garage.panel_node.global_position, _hikmet_kick_spot())
	await get_tree().process_frame
	while hikmet.is_kicking():
		var head := hikmet.global_position + Vector3(0, 1.0, 0)
		_look_toward(head, get_process_delta_time())
		await get_tree().process_frame
	player.face(garage.panel_node.global_position + Vector3(0, 1.2, 0))


## Hikmet'in tekme noktası: panelin yanında, oyuncunun bakış çizgisine dik (profilden görünür).
func _hikmet_kick_spot() -> Vector3:
	var k := garage.panel_node.global_position
	var d := k - player.global_position
	d.y = 0.0
	var n := Vector3(-d.z, 0, d.x).normalized()
	if n.dot(hikmet.global_position - k) < 0.0:
		n = -n
	var yer := k + n * 0.95 - d.normalized() * 0.15      # 0,8 m'de baldırı panelin içine giriyor, 1,06'da ayağı panele değmiyordu
	# Hep panelin önünden: öbür yan bobin sütununun ve platformun içi
	if yer.z < -0.4 or Vector2(yer.x - Garage.PLATFORM_POS.x, yer.z - Garage.PLATFORM_POS.z).length() < 1.3:
		yer = Vector3(0.95, k.y, -0.2)
	return yer


func _look_toward(point: Vector3, delta: float) -> void:
	var to := point - player.global_position
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y - Player.EYE, Vector2(to.x, to.z).length())
	var k := clampf(delta * 6.0, 0.0, 1.0)
	player.rotation.y = lerp_angle(player.rotation.y, yaw, k)
	player.camera.rotation.x = lerpf(player.camera.rotation.x, pitch, k)


## Panele darbe: kıvılcım, panel sallanır, makine ışığı titrer. power 0..1.
func _panel_hit(power: float) -> void:
	# Oyunun ilk tekmesi sessizdi: sac panel gürler
	Audio.sfx_at("kapi_demir", garage.panel_node, lerpf(-5.0, 3.0, power), lerpf(1.12, 0.95, power))
	Audio.sfx_at("demir", garage.panel_node, lerpf(-12.0, -5.0, power))
	# Ortak kıvılcım (parlak, küçülerek söner): havada sarı altıgen pullar uçuşuyordu. Panelin önünden, tuşların üstünden çıkar
	var kv := garage.panel_node.to_global(Vector3(0, 1.0, 0.24))
	Vfx.sparks(self, kv, lerpf(0.8, 1.5, power))
	if power > 0.5:
		Vfx.sparks(self, kv + Vector3(0, 0.15, 0), 1.0)
	var base := garage.panel_node.rotation
	var tw := create_tween()
	tw.tween_property(garage.panel_node, "rotation:z", base.z + 0.12 * power, 0.06)
	tw.tween_property(garage.panel_node, "rotation:z", base.z - 0.08 * power, 0.1)
	tw.tween_property(garage.panel_node, "rotation:z", base.z, 0.15)
	garage.machine_light.light_energy = 0.4 + 4.0 * power
	var tw2 := create_tween()
	tw2.tween_property(garage.machine_light, "light_energy", 0.4, 0.4)
	if power < 0.3:
		garage.panel_screen.modulate = Color("ffd60a")
		get_tree().create_timer(0.3, false).timeout.connect(func(): garage.panel_screen.modulate = Color("6ff2c8"))
	player.shake(0.4 + power)


func _early_end() -> void:
	phase = "done"
	player.frozen = true
	hud.show_controls(false)
	hud.toggle_bag(false)
	_kirmizi_birak()
	hud.set_objective("")
	await hud.fade_to(1.0, 0.25, Color.WHITE)
	await _wait_seconds(0.8)
	player.face(hikmet.global_position + Vector3(0, 1.3, 0))
	await hud.fade_to(0.0, 0.6, Color.WHITE)
	await _h("D1_H_31")
	_outcome = "1.3"
	GameState.set_outcome(1, _outcome)
	garage.alarm = false
	GameState.set_last_final("red_button")
	await hud.fade_to(1.0, 1.0)
	await hud.card([[tr("UI_EARLY_END"), 26, Color(1, 1, 1, 0.9)]], 3.0)
	hud.clear_card()
	await _end_chapter()


func _end_chapter() -> void:
	hud.set_fez(false)
	hud.set_objective("")
	var chart := _make_chart(_outcome)
	var result := await hud.show_flowchart(chart, _outcome != "1.3")
	if GameState.autotest and GameState.autotest_variant == "next":
		# Bölüm geçişi testi: Bölüm 1'in sonucu ve çantasıyla Bölüm 2'ye geç
		print("AUTOTEST chapter=1 -> 2 outcome=%s bag=%s" % [_outcome, GameState.bag])
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter2.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter2.tscn")
		"replay":
			GameState.skip_title = true      # yoksa _run başlık ekranını açar, "Yeni oyun" da Bölüm 0'a gider
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart(outcome: String) -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW_TITLE")
	c.nodes = [
		{"id": "bed", "key": "FLOW_BED", "pos": Vector2(0.5, 0.12)},
		{"id": "garage", "key": "FLOW_GARAGE", "pos": Vector2(0.5, 0.21)},
		{"id": "costume", "key": "FLOW_COSTUME", "pos": Vector2(0.5, 0.30)},
		{"id": "bag", "key": "FLOW_BAG", "pos": Vector2(0.5, 0.39)},
		{"id": "remote", "key": "FLOW_REMOTE", "pos": Vector2(0.5, 0.48)},
		{"id": "panel", "key": "FLOW_PANEL", "pos": Vector2(0.37, 0.58)},
		{"id": "1.1", "key": "FLOW_1_1", "pos": Vector2(0.24, 0.7), "outcome": true},
		{"id": "1.2", "key": "FLOW_1_2", "pos": Vector2(0.5, 0.7), "outcome": true},
		{"id": "1.3", "key": "FLOW_1_3", "pos": Vector2(0.77, 0.7), "outcome": true},
	]
	c.edges = [["bed", "garage"], ["garage", "costume"], ["costume", "bag"], ["bag", "remote"], ["remote", "panel"],
		["panel", "1.1"], ["panel", "1.2"], ["remote", "1.3"]]
	for id in ["bed", "garage", "costume", "bag", "remote"]:
		c.taken[id] = true
	if outcome != "1.3":
		c.taken["panel"] = true
	c.taken[outcome] = true
	for id in ["1.1", "1.2", "1.3"]:
		if GameState.has_seen(id):
			c.seen[id] = true
	if GameState.has_seen("1.1") or GameState.has_seen("1.2"):
		c.seen["panel"] = true
	var names: Array[String] = []
	for id in GameState.bag:
		names.append(tr(Items.name_key(id)))
	c.footer_lines = [
		tr("UI_FLOW_STATS") % GameState.telsiz_bag + "     ·     " + tr("UI_FLOW_BAG") % ", ".join(names),
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW_NEXT") if outcome != "1.3" else tr("UI_EARLY_END"),
		GameState.tr_pad("UI_FLOW_CONTINUE") if outcome != "1.3" else GameState.tr_pad("UI_FLOW_REPLAY"),
	]
	return c


# ================================================================ her kare

var _was_talking := false
var _gate_hint := false


func _process(delta: float) -> void:
	if hud == null:
		return
	_yatak_bakis(delta)
	_tv_istem()
	if phase == "bag":
		_yakin_t -= delta
		if _yakin_t <= 0.0:
			_yakin_t = 0.3
			_yakin_esya()
	hud.fez.motion = player.horizontal_speed()
	# Kepengin açık altı görünür ama çıkılmaz (görünmez engel): yaklaşınca nedenini söyleyen istem
	var at_gate := garage.outside and not player.frozen and player.focus_id == "" \
			and phase in ["explore", "ver", "lever", "ok", "bag", "panel", "platform"] and player.global_position.z > Garage.D / 2.0 - 0.45
	if at_gate != _gate_hint:
		_gate_hint = at_gate
		hud.set_prompt(tr("UI_GATE_LOCKED") if at_gate else "")
	var talking := hud.is_talking()
	if talking != _was_talking:
		_was_talking = talking
		if player.focus_id in ["hikmet", "mirror"]:
			_on_focus(player.focus_id)

	if fez_unlocked and phase not in ["departing", "kick", "done"] and Input.is_action_just_pressed("fez"):
		_set_fez(not fez_on)

	if phase in ["bag", "panel", "platform"] and Input.is_action_just_pressed("bag"):
		hud.update_bag(GameState.bag)
		hud.toggle_bag(not hud.is_bag_open())
	if phase == "bag" and hud.is_bag_open():
		for i in 5:
			if Input.is_action_just_pressed("choice_%d" % (i + 1)) and i < GameState.bag.size():
				_put_back(i)

	# Tuş takımından çıkış: hud._input klavyenin her tuşunu yutuyor, Esc ne kapatıyor ne duraklatıyordu
	if _panel_busy and hud._keypad_active and Input.is_action_just_pressed("pause"):
		hud._keypad_value = ""
		hud._keypad_active = false

	# Kırmızı düğme: Telsiz-Kumanda verildikten sonra, kalkıştan önce ve diyalog sırasında değil
	if remote_given and phase in ["panel", "platform"] and not _panel_busy and not _uyarida:
		if Input.is_action_pressed("red_button"):
			red_hold += delta
			hud.set_red_progress(red_hold / RED_HOLD_SECONDS)
			player.press_red(red_hold / RED_HOLD_SECONDS)
			if red_hold >= RED_HOLD_SECONDS:
				red_hold = 0.0
				_early_end()
		elif red_hold > 0.0:
			red_hold = maxf(0.0, red_hold - delta * 2.0)
			hud.set_red_progress(red_hold / RED_HOLD_SECONDS)
			player.press_red(red_hold / RED_HOLD_SECONDS)
	elif remote_given and phase in ["remote", "panel"] and not _panel_busy and not GameState.autotest and Input.is_action_just_pressed("red_button"):
		_kirmizi_erken()

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused \
			and phase in ["explore", "ver", "lever", "ok", "bag", "remote", "panel", "platform"] and Input.is_action_just_pressed("advance"):
		_capture_mouse()


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	if id.begins_with("item:"):
		if phase != "bag":
			hud.set_prompt("")
		elif GameState.bag.size() >= 5:
			hud.set_prompt(GameState.tr_pad("UI_PROMPT_FULL"))
		else:
			var it := id.trim_prefix("item:")
			# Oyunun ilk gerçek kararı: eşya 1453'te ne işe yarar (yalnız yan görevin adı ve ipucu yazıyordu)
			hud.set_prompt(tr("UI_PROMPT_TAKE") % tr(Items.name_key(it)) + "\n" + tr("UI_ISE_" + it.to_upper()) + "\n" + tr("UI_PROMPT1_SIDE") % tr(Quests.title_key(it)))
	elif id == "hikmet" and phase == "ver":
		hud.set_prompt(tr("UI_PROMPT1_GIVE"))
	elif id == "lever" and phase == "lever":
		hud.set_prompt("[E] " + tr("UI_PROMPT1_OFFPAD") if _platformda() else tr("UI_CH13_LEVER"))
	elif id == "ok_terlik" and phase == "ok" and not _ok_alindi:
		hud.set_prompt(tr("UI_PROMPT_BED_SLIPPER"))
	elif id == "halka" and _halka_kutu:
		hud.set_prompt(tr("UI_PROMPT1_RING"))
	elif id == "tezgah_terlik" and not _terlik_birakildi:
		hud.set_prompt(tr("UI_PROMPT1_BENCH"))
	elif id == "panel" and phase == "panel" and not _panel_busy:      # tuş takımı açıkken istem altında kalıyordu
		hud.set_prompt(tr("UI_PROMPT_PANEL"))
	elif id == "hikmet" and phase == "bag" and GameState.bag.size() >= 5:
		hud.set_prompt(tr("UI_PROMPT_BAG_READY"))
	elif id == "hikmet" and phase not in ["intro", "lever", "ok", "departing", "done"] and not hud.is_talking():
		hud.set_prompt(tr("UI_PROMPT_HIKMET"))
	elif id == "mirror" and fez_unlocked and phase not in ["intro", "departing", "done"] and not hud.is_talking():
		hud.set_prompt(tr("UI_PROMPT_MIRROR"))
	else:
		hud.set_prompt("")


func _on_interact(id: String) -> void:
	if id.begins_with("item:") and phase == "bag":
		_pick(id.trim_prefix("item:"))
	elif id == "panel" and phase == "panel":
		_use_panel()
	elif id == "lever" and phase == "lever" and _platformda() and not player.frozen:
		await _panel_onune()
	elif id == "hikmet" and phase == "ver":
		_terlik_verildi = true
	elif id == "ok_terlik" and phase == "ok":
		_ok_alindi = true
	elif id == "halka" and _halka_kutu:
		_halka_it()
	elif id == "tezgah_terlik" and not _terlik_birakildi:
		_terlik_birak()
	elif id == "mirror" and fez_unlocked and phase not in ["intro", "departing", "done"] and not hud.is_talking():
		hud.bark("SPK_TOLGA", "D1_T_MIRROR_FEZ" if fez_on else "D1_T_MIRROR", 3.5)
	elif id == "hikmet" and phase == "bag" and GameState.bag.size() >= 5:
		_bag_ready = true
		hud.toggle_bag(false)      # çanta açıkken "Hazırım" tepkisiz kalıyordu (_wait_bag_full kapanmasını bekler)
	elif id == "hikmet" and phase not in ["intro", "lever", "ok", "departing", "done"] and not hud.is_talking():
		var lines := ["D1_H_IDLE_1", "D1_H_IDLE_2", "D1_H_IDLE_3"]
		if fez_on:
			lines.append("D1_H_IDLE_4")
		hud.bark("SPK_HIKMET", lines[_idle_idx % lines.size()])
		_idle_idx += 1
	_on_focus(player.focus_id)


func _pick(id: String) -> void:
	if GameState.bag.size() >= 5:
		_esya_sozu("D1_H_14", 4.0)
		return
	if id in GameState.bag:
		return
	GameState.bag.append(id)
	garage.set_item_visible(id, false, true)
	Audio.sfx("al", -13.5, 1.28)
	hud.update_bag(GameState.bag)
	_update_bag_objective()
	if GameState.bag.size() == 5:
		_esya_sozu("D1_H_14", 4.5)
	else:
		_esya_sozu(Items.comment_key(id), 4.5)


## Hikmet'in çanta sözü. Kostüm konuşması sürerken alınan eşyanın yorumu kayboluyordu (bark 6 sn'den uzun bekleyeni
## atar): son alınanınki saklanır, konuşma bitince söylenir.
var _bekleyen_soz: Array = []


func _esya_sozu(key: String, secs: float) -> void:
	if not hud.chain_busy():
		hud.bark("SPK_HIKMET", key, secs)
		return
	var bekleyen_var := not _bekleyen_soz.is_empty()
	_bekleyen_soz = [key, secs]
	if bekleyen_var:
		return
	while hud.chain_busy():
		await get_tree().process_frame
	var soz := _bekleyen_soz
	_bekleyen_soz = []
	if phase == "bag":
		hud.bark("SPK_HIKMET", soz[0], soz[1])


func _put_back(index: int) -> void:
	var id: String = GameState.bag[index]
	GameState.bag.remove_at(index)
	garage.set_item_visible(id, true)
	hud.update_bag(GameState.bag)
	_update_bag_objective()
	# Eldeki eşya geri konduysa el boşalır, sıra kaydıysa elde tutulan eşyanın gözü yenilenir (eşya hem rafta hem elde
	# duruyor, sağ tık başka eşyayı kullanıyordu). Sinyal değil doğrudan çağrı: "kaybettin" bildirimi çıkmasın
	player._on_bag_changed(id, "lose", "")
	_esya_sozu("HIKMET_ITEM_BACK", 3.0)


## Tuşların ve kolun önü. Platformdan kola uzanan iner (istem yazıyor ama tuşu yoktu), panele arkasından ya da yanından basan önüne
## dolanır (panelle bobinin arasında kalıyor, "Platforma çık" deyince panele toslayıp duruyordu)
func _panel_onune() -> void:
	player.frozen = true
	await Stage.walk_player(player, garage.panel_node.to_global(Vector3(0.0, 0.05, 1.3)), 0.0, garage.panel_node.global_position + Vector3(0, 1.1, 0), 3.0)
	player.frozen = false
	player.odak_yenile()


func _use_panel() -> void:
	if _panel_busy:
		return
	_panel_busy = true
	hud.set_prompt("")
	if not GameState.autotest and garage.panel_node.to_local(player.global_position).z < 0.35:
		await _panel_onune()
		hud.set_prompt("")
	player.frozen = true
	hud.toggle_bag(false)
	_kirmizi_birak()
	if not GameState.autotest:
		await Stage.oyuncu_don(player, garage.panel_screen.global_position + Vector3(0, -0.06, 0), 0.25)
	while true:
		# Rakamlar makinenin kendi ekranında yanar (koyu bir kutu ekranın önünü kapatıyordu)
		var v := await hud.keypad("1453", func(t: String) -> void: garage.panel_screen.text = t)
		if v == "":
			garage.panel_screen.text = "----"
			# Vazgeçti (Esc / Start, _process): aşama "panel" kalır, E ile yeniden girilir
			player.frozen = false
			_panel_busy = false
			_on_focus(player.focus_id)
			return
		if v == "1453":
			break
		elif v in ["1977", "2026"]:
			if hud.chain_busy():      # uyarılar sürerken tuşladı: sözün bitmesi beklenmez, araya girer
				hud.bark("SPK_HIKMET", "D1_H_YEAR_" + v, 3.0, true)
			else:
				await _h("D1_H_YEAR_" + v)
		else:
			await _t("D1_T_YEAR_OTHER")
	garage.panel_screen.text = "14:53"
	var kutu := garage.panel_node.find_child("Interact_panel", false, false) as StaticBody3D
	if kutu:
		kutu.collision_layer = 0      # yıl yazıldı: panelin işi bitti, bakınca nişan açılıp boş durmasın
	if not GameState.autotest:
		_panel_sozu()
		player.frozen = false
		_panel_busy = false
		if phase == "panel":
			phase = "platform"
			# Yılı uyarılar sürerken giren: hedef 9 sn daha "1453 yılını gir" diyordu, kırmızı düğmenin tuş satırı da hiç çıkmıyordu
			hud.set_objective(tr("UI_OBJ_PLATFORM"), Garage.PLATFORM_POS + Vector3(0, 0.3, 0))
			if not _tus_yazdi:
				_tus_yazdi = true
				hud.show_controls(true, "UI_RED_HINT")
				get_tree().create_timer(9.0, false).timeout.connect(func() -> void: hud.show_controls(false))
		return
	hud.set_objective("")
	player.face(garage.panel_screen.global_position)
	await _h("D1_H_23")
	await _t("D1_T_24")
	await _h("D1_H_25")
	player.frozen = false
	_panel_busy = false
	if phase == "panel":
		phase = "platform"


# ================================================================ yardımcılar

func _h(key: String) -> void:
	hikmet.talking = true
	await hud.say("SPK_HIKMET", key)
	hikmet.talking = false


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


## "5 dakika sonra": ekran karanlıkken Tolga pijamayı çıkarıp kostümü giyer (takım + fes). Pijama garajda katlı kalır.
func _dress_up() -> void:
	player.set_pyjama(false)
	garage.set_folded_pyjama(true)
	garage.set_item_visible("phone", true)      # pijamanın cebinden çıkanlar tezgâhta
	_set_fez(true)
	fez_unlocked = true
	if hud._studio != null:
		hud._studio.prewarm(["SPK_TOLGA"])      # kart da ekran karanlıkken takım ve fese geçer (ilk sözde kurulup takılmasın)


func _set_fez(on: bool) -> void:
	fez_on = on
	GameState.flags["fez"] = on
	hud.set_fez(on)


## Çanta hedefi: kalan eşyaların her biri işaretli (hedefin işaretçisi yoktu; eşyalar iki duvarda, küçük). Çanta dolunca
## hedef Hikmet'e döner: oyuncu "hazırım" diyene kadar eşya değiştirebilir (eskiden beşinci eşyada bir sonraki karede
## kilitleniyordu: "5/5" hiç görünmüyor, Tab ile geri koyma fırsatı kalmıyordu).
var _bag_ready := false


func _update_bag_objective() -> void:
	if phase != "bag":
		return
	if GameState.bag.size() >= 5:
		hud.set_objective(GameState.tr_pad("UI_OBJ_BAG_FULL"), hikmet, HIKMET_ISARET.y)      # Hikmet yer değiştirir: işaret onu izler
		return
	var ids: Array = []
	for id: String in Items.IDS:
		ids.append("item:" + id)
	hud.set_objective(tr("UI_OBJ1_BAG") % GameState.bag.size(), null, 1.6,
		hud.spots(ids, func(iid): return not str(iid).trim_prefix("item:") in _yakin_uc, {}, 0.25))


## Kırmızı düğmeye anlatım bitmeden basıldı: düğme cızırdar ve nedeni yazar (hiçbir şey olmuyordu, oyuncu bozuk sanıyordu)
var _erken_yaz := false

func _kirmizi_erken() -> void:
	if _erken_yaz:
		return
	_erken_yaz = true
	Audio.sfx("radio_static", -14.0, 0.8)
	player.press_red(0.35)
	hud.set_prompt(tr("UI_RED_BEKLE"))
	await _wait_seconds(0.25)
	if red_hold <= 0.0:
		player.press_red(0.0)
	await _wait_seconds(2.4)
	_erken_yaz = false
	_tv_istemde = false      # televizyonun istemi (varsa) yeniden yazılır
	_on_focus(player.focus_id)


func _flash_prompt(text: String, seconds: float) -> void:
	hud.set_prompt(text)
	await _wait_seconds(seconds)
	if hud and player.focus_id == "":
		hud.set_prompt("")


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _wait_seconds(s: float) -> void:
	if GameState.autotest:
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout


func _wait_near(point: Vector3, radius: float) -> void:
	if GameState.autotest:
		player.global_position = point + Vector3(0, 0, radius - 0.5)
	while true:
		var d := Vector2(player.global_position.x - point.x, player.global_position.z - point.z).length()
		if d <= radius:
			return
		await get_tree().process_frame


func _wait_bag_full() -> void:
	if GameState.autotest:
		for id in Items.IDS.slice(0, 5):
			_pick(id)
		_bag_ready = true
	while not _bag_ready or GameState.bag.size() < 5 or hud.is_bag_open():
		if GameState.bag.size() < 5:
			_bag_ready = false
		await get_tree().process_frame


func _wait_on_platform() -> void:
	if GameState.autotest:
		if GameState.autotest_variant == "red":
			# Kırmızı düğme testi: düğmeye basılıymış gibi tut
			for i in 400:
				# Bırakılmış düğmenin sönmesi (_process: 2 × delta) düşük kare hızında 0,05'lik basmayı yiyordu
				red_hold += 0.05 + get_process_delta_time() * 2.0
				hud.set_red_progress(red_hold / RED_HOLD_SECONDS)
				if red_hold >= RED_HOLD_SECONDS:
					red_hold = 0.0
					await _early_end()
					return
				await get_tree().process_frame
		player.global_position = Garage.PLATFORM_POS + Vector3(0, 0.1, 0)
	while phase == "platform":
		var d := Vector2(player.global_position.x - Garage.PLATFORM_POS.x, player.global_position.z - Garage.PLATFORM_POS.z).length()
		if d <= Garage.PLATFORM_BIN:
			return
		# Yaklaşınca halkalar diz boyuna iner: içlerine adım atılır (dik dönen halkanın içinden geçiliyordu)
		garage.occupied = d < 2.0
		garage.takildi = d < 2.0
		await get_tree().process_frame
	garage.occupied = false
	garage.takildi = false


func _autotest_report() -> void:
	var ok := true
	var expected: String = {"": "1.1", "kick": "1.2", "red": "1.3"}[GameState.autotest_variant]
	if _outcome != expected:
		ok = false
		printerr("AUTOTEST: beklenen sonuç %s, gelen %s" % [expected, _outcome])
	if GameState.bag.size() != 5:
		ok = false
		printerr("AUTOTEST: çantada %d eşya var" % GameState.bag.size())
	if GameState.chapter_outcomes.get(1, "") != _outcome:
		ok = false
		printerr("AUTOTEST: bölüm sonucu kaydedilmedi")
	if _outcome == "1.2" and GameState.telsiz_bag != 3:
		ok = false
		printerr("AUTOTEST: Telsiz Bağı 3 olmalıydı, %d" % GameState.telsiz_bag)
	if _kusur > 0 or not _terlik_verildi or not _ok_alindi or not _terlik_birakildi:
		ok = false
		printerr("AUTOTEST: terlik adımları eksik (verildi=%s, ok=%s, bırakıldı=%s, kusur=%d)" % [_terlik_verildi, _ok_alindi, _terlik_birakildi, _kusur])
	if not _bed_slipper_taken:
		ok = false
		printerr("AUTOTEST: yatak odası sahnesi oynanmadı (terlik alınmadı)")
	print("AUTOTEST %s variant=%s outcome=%s bag=%s telsiz=%d bed=%s" % ["PASS" if ok else "FAIL", GameState.autotest_variant, _outcome, GameState.bag, GameState.telsiz_bag, _bed_slipper_taken])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	await get_tree().create_timer(0.5, false).timeout
	# 1. Açılış uyarısı
	hud.set_fade(1.0)
	hud.add_card_line(tr("UI_DISCLAIMER_1"), 40)
	hud.add_card_line(tr("UI_DISCLAIMER_2"), 22, Color(1, 1, 1, 0.7))
	await _shot("01_acilis.png")
	hud.clear_card()
	hud.set_fade(0.0)

	# 2. Giriş: Hikmet ve makine
	player.global_position = Vector3(0.9, 0, 1.9)
	player.face(Vector3(-0.6, 1.2, -1.0))
	hikmet.talking = true
	hud.bark("SPK_HIKMET", "D1_H_06", 30.0)
	await _shot("02_giris.png")

	# 3. Tezgâh, fes ve çanta
	hikmet.talking = false
	_dress_up()
	phase = "bag"
	for id in ["phone", "tape"]:
		GameState.bag.append(id)
		garage.set_item_visible(id, false)
	hud.update_bag(GameState.bag)
	_update_bag_objective()
	player.global_position = Vector3(-2.5, 0, 0.35)
	player.face(Vector3(-3.4, 0.95, 0.4))
	hud.set_prompt(tr("UI_PROMPT_TAKE") % tr("ITEM_CHICKPEAS"))
	hud.bark("SPK_HIKMET", "HIKMET_ITEM_TAPE", 30.0)
	await _shot("03_canta.png")
	# 3b. Çanta işaretleri (kalan eşyalar) ve dolu çanta hedefi
	hud.set_prompt("")
	hud.marker.hide_near = 1.2
	var was_frozen := player.frozen
	player.frozen = false      # işaretler oyuncu serbestken görünür
	player.global_position = Vector3(0.4, 0, 1.6)
	player.face(Vector3(-2.6, 1.0, -0.6))
	await get_tree().create_timer(0.3, false).timeout
	await _shot("03b_canta_isaret.png")
	for id in ["lighter", "book", "chickpeas"]:
		GameState.bag.append(id)
		garage.set_item_visible(id, false)
	hud.update_bag(GameState.bag)
	_update_bag_objective()
	player.face(hikmet.global_position + Vector3(0, 1.3, 0))
	await get_tree().create_timer(0.3, false).timeout
	await _shot("03c_canta_dolu.png")
	hud.marker.hide_near = YAKIN
	player.frozen = was_frozen

	# 4. Zamanatör ve Telsiz-Kumanda
	hud.set_prompt("")
	phase = "panel"
	hud.set_objective(tr("UI_OBJ_PANEL"), garage.panel_node, 1.1)
	hud.set_signal(2)
	player.kumanda_var = true
	player.show_remote(true)
	player.global_position = Vector3(1.6, 0, 1.2)
	player.face(Vector3(-0.2, 1.3, -1.6))
	hud.bark("SPK_HIKMET", "D1_H_19", 30.0)
	await _shot("04_zamanator.png")

	# 5. Panel: 1453 → 14:53
	garage.panel_screen.text = "14:53"
	player.global_position = Vector3(1.0, 0, -0.1)
	player.face(garage.panel_screen.global_position)
	hud.set_objective("")
	hud.bark("SPK_HIKMET", "D1_H_23", 30.0)
	await _shot("05_panel.png")

	# 6. Makine takıldı: süreli karar
	garage.spin = 0.0
	player.global_position = Garage.PLATFORM_POS + Vector3(0.2, 0.1, 0.3)
	player.face(Vector3(-1.4, 1.3, -0.4))
	hud.set_objective(tr("UI_OBJ1_STUCK"))
	hud.bark("SPK_HIKMET", "D1_H_26", 30.0)
	hud.choose(["UI_CHOICE_KICK_ME", "UI_CHOICE_KICK_HIKMET"], 5.0)
	await get_tree().create_timer(1.2, false).timeout
	await _shot("06_secim.png")

	# 8. Arka duvar yakından: tabela ve patent afişi (yazılar panellere sığıyor mu?)
	hud.set_objective("")
	hud.choose_cancel()
	player.global_position = Vector3(2.2, 0, -1.3)
	player.face(Vector3(2.25, 2.3, -3.0))
	hud.bark("SPK_TOLGA", "D1_T_05", 30.0)
	await _shot("08_duvar.png")
	hud.bark("SPK_HIKMET", "D1_H_26", 30.0)

	# 9. Tolga panele tekme atıyor (güç çubuğu ve bacak)
	player.global_position = Garage.PLATFORM_POS + Vector3(0, 0.1, 0)
	var panel_top := garage.panel_node.global_position + Vector3(0, 0.9, 0)
	player.face(panel_top)
	hud.set_objective(tr("UI_OBJ_KICK"))
	var meter := KickMeter.new()
	meter.label_text = tr("UI_KICK_HINT")
	meter.value = 0.72
	hud.add_child(meter)
	var vp := get_viewport().get_visible_rect().size
	meter.position = Vector2((vp.x - meter.size.x) / 2.0, vp.y * 0.24)   # hedef kutusunun altında (üstüne biniyordu)
	player.kick(garage.panel_node.global_position, 0.7, func(): _panel_hit(0.7))
	while player.leg.rotation_degrees.x < 88.0:
		await get_tree().process_frame
	Engine.time_scale = 0.0     # fotoğraf birkaç kare sürer: tekme havada dursun
	await _shot("09_tekme.png")
	Engine.time_scale = 1.0
	meter.queue_free()
	hud.set_objective("")
	await get_tree().create_timer(0.8, false).timeout

	# 10. Hikmet tekme atıyor
	player.global_position = Garage.PLATFORM_POS + Vector3(0, 0.1, 0)
	hikmet.global_position = Garage.HIKMET_POS
	hikmet.kick_hit.connect(func(): _panel_hit(0.8), CONNECT_ONE_SHOT)
	hikmet.kick(garage.panel_node.global_position, _hikmet_kick_spot())
	await hikmet.kick_hit
	player.face(hikmet.global_position + Vector3(0, 0.8, 0))
	Engine.time_scale = 0.0
	await _shot("10_hikmet_tekme.png")
	Engine.time_scale = 1.0

	# 7. Akış şeması
	GameState.seen_outcomes = {"1.1": true}
	GameState.bag = ["phone", "tape", "chickpeas", "cube", "cologne"] as Array[String]
	GameState.telsiz_bag = 3
	# 11. Kapının altından yağmurlu sokak (içeriden)
	hud._sub_box.visible = false
	player.global_position = Vector3(-0.5, 0.05, 0.2)
	player.face(Vector3(0.8, 0.6, 8.0))
	await get_tree().create_timer(0.6, false).timeout
	await _shot("11_sokak.png")
	# 12. Girdap açık, halkalar hızlı (terlik anı)
	garage.spin = 10.0
	garage.portal = 1.0
	player.global_position = Vector3(0.6, 0.05, 1.6)
	player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))
	await get_tree().create_timer(0.8, false).timeout
	await _shot("12_girdap.png")
	garage.portal = 0.0
	garage.spin = 1.0
	hud.set_fez(false)
	var chart := _make_chart("1.2")
	hud.add_child(chart)
	await _shot("07_akis_semasi.png")
	get_tree().quit()


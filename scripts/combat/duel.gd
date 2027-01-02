class_name Duel
extends Control
## Kılıç ve kalkan dövüşü (Mount & Blade'in sade hâli), birinci şahıs. Kamera serbesttir (kilit yok).
##   Vuruş yönü hareket tuşundan: A basılıyken soldan, D basılıyken sağdan, ikisi de değilse yukarıdan (ekrandaki ok).
##   Sol tık (RT): vur. Rakibin mavi yayı o taraftaysa (muhafız) vuruş seker: başka yönden vur.
##   Sağ tık basılı (LT): kalkanı kaldır. Önden gelen her darbeyi tutar (dayanıklılık yer).
##   Rakibin kırmızı oku dolarken son anda (PARRY_WIN) kalkan kalkarsa → kalkanla karşılama: rakip sendeler, açık kalır.
##   Dayanıklılık biterse kalkan düşer (bir süre kaldırılamaz).
##   Boşluk + A / D / S: atıl (player/kacinma.gd). Darbe inmeden hemen önce yana atılan kurtulur: rakip boşa savurur, bir an açık kalır.
## Autotest: bot doğru yönde savuşturur ve açık rakibe muhafızsız yönden vurur.
## Tekme ve bitirici hissi (beklenti → darbe → takip; donma, sarsıntı, katmanlı ses, öldürme kamerası): docs/COMBAT_FEEL.md

signal finished(won: bool)
## Oyuncunun her vuruşunun sonucu (talim bölümleri dinler): dir Duelist.DIR_*, result "hit" | "kill" | "blocked" | "miss"
signal swung(dir: int, result: String, e: Duelist)
## Bitirici bitti (talim dersi hangi hamlenin yapıldığını dinler): kind "thrust" | "slash" | "bash" | "ground"
signal finished_move(kind: String, e: Duelist)

enum P { IDLE, WINDUP, STRIKE, RECOVER, STAGGER, KICK, FINISH }
const Kavrama := preload("res://scripts/npc/kavrama.gd")
const G := preload("res://scripts/ui/gosterge.gd")
const PARRY_WIN := 0.28      # normal zorluk; gerçek pencere parry_win (zorluğa göre)
var parry_win := PARRY_WIN
const P_WINDUP := 0.3
const P_STRIKE := 0.12
const P_RECOVER := 0.3
const P_DAMAGE := 26.0
const REACH := 2.8

var player: Player
var hud: Hud
var enemies: Array[Duelist] = []
var target: Duelist
var active := false
var blade := "kilij"
var hp := 100.0
var stamina := 100.0
var aim := Duelist.DIR_TOP
var blocking := false
var _block_t0 := -10.0
var pstate := P.IDLE
var _pdir := Duelist.DIR_TOP
var _pt := 0.0
var _mouse := Vector2.ZERO
var _guard_broken := 0.0
var _flash := 0.0
var _flash_col := Color.RED
var _msg := ""
var _msg_t := 0.0
var _basla_t := 0.0          # düellonun başladığı an (_now)
var _now := 0.0
var sword_pivot: Node3D
var sword: Node3D
var parries := 0
var shield_pivot: Node3D
var _shield_hit := 0.0
var hits_taken := 0
var blocks := 0
var kills := 0
var god := false             # öğretici / hikâye: oyuncu ölmez, en az 1 can kalır
## Hikâye: düellonun canı oyuncunun canıdır (darbeler player.hurt ile; can bitince düello kaybedilir, oyuncu yere
## düşer ama ölmez). Arena kendi canını tutar (link_player kapalı).
var link_player := false
## Dalga motoru: sırada bekleyen takviye sayısı. Son görünen rakip düşse de takviye varken düello bitmez.
var reserve := 0
## Tekme (F): sersemletir, kalkanı açar. Bitirici (E): sersemleyen rakibe tek darbe.
const KICK_CD := 2.5
const KICK_COST := 20.0
const KICK_REACH := 2.6     # adım + bacak: rakipler 2,4 m mesafede durur
var _kick_cd := 0.0
## Kalkanı kesintisiz kaldırılı tutma süresi (sn): usta rakip uzun süre kalkanın arkasına saklanan oyuncuyu tekmeler
var block_held := 0.0
## Arena değiştiricileri: dayanıklılık dolum hızı ve oyuncu darbesi çarpanı
var stamina_regen := 1.0
var dmg_mult := 1.0
var kicks := 0
var finishers := 0
## Atılma (Boşluk + yön). Karşılamadan ucuz değil: dayanıklılık yer, rakibi sersemletmez; zamanı karşılamanınkinden biraz geniş
const KACIS_BEDEL := 18.0
const KACIS_EN_ERKEN := 0.05     # darbe, atılmanın başından en az bu kadar sonra inmeli (sn)
const KACIS_PAY := 0.07          # … en çok karşılama penceresi + bu kadar sonra
var atilma_acik := true          # talim dersinde kapatılır (Drill)
var kacislar := 0                # boşa çıkarılan darbeler
var _kacis_t0 := -10.0
## Tekme zaman çizelgesi (sn): geriye yaslanıp bacağı toplama → darbe → bacak geri
const K_WIND := 0.14
const K_TOTAL := 0.5
var _kick_e: Duelist
var _kick_hit := false
var _cam_off := 0.0          # tekmenin kameraya eklediği eğim (rad); her karede farkı uygulanır, sonunda sıfırlanır
## Bitirici (öldürme kamerası, Skyrim/Assassin's Creed gibi): üçüncü şahıs yan açı, ağır çekim, kısa (~1,5 sn).
## Tuşla atlanmaz. Hareket hassasiyeti ayarı (fx 0) ya da dar yer: birinci şahısta oynanır.
var killcam := false
var _fin_lock := 0.0           # bu ana dek (_now) dövüş tuşları işlemez: bitiricinin ardından basılı kalan E/F
var _fin_cam: Camera3D
var _fin_was_frozen := false
var _fin_hud_cine := false
var _fin_e: Duelist
var _fin_pose := ""          # birinci şahıs bitiricide kılıç pozu
var _double: Person          # oyuncunun üçüncü şahıs ikizi (öldürme kamerasında görünür)
var _double_anim: LimbAnim
var last_finisher := ""
## Düello başlarken elde (kamerada) görünen öteki eşyalar: kılıçla kalkan gelince saklanır, düello bitince geri gelir
## (37o: iki el zil ve hasır kalkan dururken kılıç da geliyordu, "üç el")
var _stowed: Array[Node3D] = []
## Dövüş başında el açıktıysa bitince yeniden açılır (kuşatma bölümlerinde dövüşten sonra el bölüm sonuna dek kapalı kalıyordu)
var _hand_back := false
## Talim (41o, 42b): elde ve bitiricideki ikizin elinde tahta kılıç. Rakip practice ise bitirici öldürmez: aynı hamle
## oynanır, kan yok, rakip yere serilir ve kalkar ("savaşta burada ölürdü").
var wooden := false
## Vuruş hissi: toparlanırken basılan vuruş tuşu kısa süre bekletilir (tuş yutulmaz), tutulan vuruşta kılıç geri seker,
## can çubuklarında inen pay bir an soluk kalır, isabet imi, karşılama anında rakibin çeliğinde parıltı
const KUYRUK := 0.24
var _kuyruk := 0.0
var _sek := 0.0
var _yorgun := 0.0
var _msg_col := Color.WHITE
var _hp_iz := 100.0
var _hedef_iz := 100.0
var _iz_kim: Duelist
var _isabet := 0.0
var _isabet_col := Color.WHITE
var _parilti := 0.0
var _pencerede := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	# HUD'un çocuğu (HUD duraklatmada da çalışır): düello duraklatmada girdi ve süre işlemesin, sol tık menüye ulaşsın
	process_mode = Node.PROCESS_MODE_PAUSABLE


## Dövüşü başlat. p: oyuncu, h: HUD (bu denetleyici onun çocuğu olur), list: rakipler.
func start(p: Player, list: Array[Duelist], p_blade := "kilij") -> void:
	player = p
	blade = p_blade
	enemies = list
	for e in enemies:
		e.duel = self
		e.target = player
		if not e.died.is_connected(_on_died):         # talimde aynı rakiple düello yeniden başlar
			e.died.connect(_on_died)
	hp = player.hp if link_player else 100.0
	parry_win = GameState.diff("parry")
	_basla_t = _now
	_son_eylem = _now
	_sade(true)
	stamina = 100.0
	pstate = P.IDLE
	active = true
	visible = true
	player.combat = true
	if player._hand_shown:
		_hand_back = true
	_adopt_kept()
	player.show_remote(false)
	_bot_home = player.global_position
	add_to_group("active_duel")
	_stow_held()
	if not (sword_pivot and is_instance_valid(sword_pivot) and sword_pivot.get_meta("blade", "") == blade + str(wooden)):
		_build_sword()
	_make_double()
	_retarget()


## keep_drawn: dalgalı çarpışmada dalga arası (WaveRunner): kılıç ve kalkan elde kalır, saklanan eşyalar geri çıkmaz.
## Eskiden her dalga sonunda kılıç silinip sonraki dalgada yeniden yaratılıyordu: rakipler koşup gelirken ve giriş
## repliği sürerken Tolga'nın elinde kılıç yoktu, arada fener/kalkan bir an beliriyordu ("surda kılıç kayboluyor")
func draw_blade(p: Player, p_blade := "kilij") -> void:
	## Dövüş başlamadan kılıcı çek (WaveRunner: rakipler koşup gelirken, giriş repliği sürerken el boş kalmasın)
	player = p
	blade = p_blade
	# start() gibi: sağ el kılıca geçer. İndirilmeyince "saklanan eşya" sayılıyor, stop() onu geri açıyordu: aynı elde kılıç ve telsiz
	if player._hand_shown:
		_hand_back = true
		player.show_remote(false)
	_adopt_kept()
	_stow_held()
	if not (sword_pivot and is_instance_valid(sword_pivot) and sword_pivot.get_meta("blade", "") == blade + str(wooden)):
		_build_sword()


## Önceki dövüşten elde kalan kılıç (Player.keep_drawn_blade) bu dövüşe geçer: silinip yenisi kurulmaz. Saklanan
## eşyalar ve "el geri gelsin" bilgisi de devralınır (son dövüş bitince hepsi geri çıkar).
func _adopt_kept() -> void:
	if player == null or not is_instance_valid(player):
		return
	var kept := player.take_kept_blade()
	if kept.is_empty():
		return
	_hand_back = _hand_back or bool(kept.get("hand_back", false))
	for n in kept.get("stowed", []):
		if is_instance_valid(n) and not _stowed.has(n):
			_stowed.append(n)
	var ks = kept.get("sword")
	var kh = kept.get("shield")
	if is_instance_valid(ks) and (ks as Node3D).get_meta("blade", "") == blade + str(wooden) and not is_instance_valid(sword_pivot):
		sword_pivot = ks
		shield_pivot = kh if is_instance_valid(kh) else null
		# Model eller pivotlarla gelir (dalga arası): her karede yeniden yerleşsinler
		_kilic_el = sword_pivot.get_node_or_null("KilicEl") as HandRig
		if shield_pivot:
			_kalkan_el = shield_pivot.get_node_or_null("KalkanEl") as HandRig
			_kalkan_tut = shield_pivot.get_meta("kalkan_tut", Vector3.ZERO)
			_kalkan_eksen = shield_pivot.get_meta("kalkan_eksen", Vector3(-1, 0, 0))
		return
	for n in [ks, kh]:
		if is_instance_valid(n):
			(n as Node3D).queue_free()


func stop(keep_drawn := false) -> void:
	_end_killcam()
	_reset_kick()
	_bot_walk(Vector3.ZERO)
	# Test botu dövüşte rakibin peşinden yürüdüyse dövüşün başladığı yere döner (oyuncu da sözü dinlemek için döner;
	# bölümün dövüş sonrası replikleri oyuncuyu orada bekler)
	if GameState.autotest and player and is_instance_valid(player) and _bot_home != Vector3.INF \
			and player.global_position.distance_to(_bot_home) > 1.5:
		player.global_position = _bot_home
	_bot_home = Vector3.INF
	active = false
	visible = false
	_sade(false)
	if is_in_group("active_duel"):
		remove_from_group("active_duel")
	if player:
		player.combat = false
		player.lock_target = null
	if keep_drawn and sword_pivot and is_instance_valid(sword_pivot):
		sword_pivot.visible = true
		if shield_pivot and is_instance_valid(shield_pivot):
			shield_pivot.visible = true
		return
	# Savaş sürüyor: kılıç silinmez, indirilip elde kalır (Player.keep_drawn_blade); el başka işe gerekince kınına
	if player and is_instance_valid(player) and player.keep_blade and player.hp > 0.0 and not player.is_down \
			and sword_pivot and is_instance_valid(sword_pivot):
		# Sol eldekiler (fener, yük) eskisi gibi hemen geri çıkar; yalnız sağ el kılıçta kalır
		for n in _stowed:
			if is_instance_valid(n) and (n != player.hand or player._hand_shown):
				n.visible = true
		_stowed.clear()
		var kp: Node3D = shield_pivot if shield_pivot and is_instance_valid(shield_pivot) else null
		var sp := sword_pivot
		var ke: HandRig = _kilic_el if is_instance_valid(_kilic_el) else null
		var kk: HandRig = _kalkan_el if kp and is_instance_valid(_kalkan_el) else null
		var cam := player.camera
		var tut := _kalkan_tut
		var eks := _kalkan_eksen
		player.keep_drawn_blade(sp, kp, [], _hand_back, func():
			if ke:
				kilic_kolu(ke, sp, cam)
			if kk:
				kalkan_kolu(kk, kp, cam, tut, eks))
		sword_pivot = null
		shield_pivot = null
		_hand_back = false
		return
	if sword_pivot:
		sword_pivot.queue_free()
		sword_pivot = null
	if shield_pivot:
		shield_pivot.queue_free()
		shield_pivot = null
	for n in _stowed:
		if is_instance_valid(n):
			n.visible = true
	_stowed.clear()
	if _hand_back and player and is_instance_valid(player):
		_hand_back = false
		player.show_remote(true)


## Kameraya bağlı, görünen eşyaları (eldeki fener, taşınan yük, zil, kalkan) saklar; bacak, ışın ve ışık kalır
func _stow_held() -> void:
	# Dalga arasında elde kalan kılıçla yeniden başlayınca ilk saklananlar listede kalır (bitince hepsi geri çıkar)
	for i in range(_stowed.size() - 1, -1, -1):
		if not is_instance_valid(_stowed[i]):
			_stowed.remove_at(i)
	if player == null or player.camera == null:
		return
	var names: Array[String] = []
	for c in player.camera.get_children():
		if not c is Node3D or c is Light3D or c is RayCast3D or c is Camera3D or c == player.leg:
			continue
		var n := c as Node3D
		if n.visible and n != sword_pivot and n != shield_pivot:
			n.visible = false
			_stowed.append(n)
			names.append(str(n.name))
	if GameState.autotest and not names.is_empty():
		print("HANDS stowed=%s" % ",".join(names))


func player_aim() -> int:
	return aim


## Az kalmıştı: yenilen oyuncu, son rakibin canı AZ_KALDI'nın altındaysa ne kadar yaklaştığını görür. Sayı gerçektir, süslenmez;
## arkada bekleyen rakip varsa yazılmaz.
const AZ_KALDI := 0.4


func _yenildi() -> void:
	var kalan := alive_enemies()
	var pay := 1.0
	if kalan.size() == 1 and reserve <= 0:
		pay = kalan[0].hp / maxf(kalan[0].max_hp, 1.0)
	stop()
	if pay <= AZ_KALDI:
		var hud := get_tree().get_first_node_in_group("hud")
		if hud and hud.has_method("_toast"):
			hud._toast(tr("UI_DUEL_AZ_KALDI") % maxi(1, roundi(pay * 100.0)), Color("ffd070"), 4.5)
	if GameState.autotest:
		print("AZKALDI kalan=%d yedek=%d pay=%.2f" % [kalan.size(), reserve, pay])
	finished.emit(false)


## Rakip oyuncunun vuruş hazırlığını görünce kılıcını siper eder (görsel).
func blocking_visible_for(e: Duelist) -> bool:
	return pstate == P.WINDUP and target == e


func alive_enemies() -> Array[Duelist]:
	var out: Array[Duelist] = []
	for i in enemies.size():
		var e = enemies[i]
		if is_instance_valid(e) and e.alive():
			out.append(e)
	return out


func _on_died(d: Duelist) -> void:
	# Yenilgide ya da süre dolunca geri çekilen (withdraw) ne öldürülmüş sayılır ne de son rakip düştü diye zafer çalar
	if d.has_meta("withdrawn"):
		return
	# Dost askerin düşürdüğü (ya da kendi kendine düşen) oyuncunun hanesine yazılmaz
	if not d.npc_killed:
		kills += 1
		GameState.combat_add("kills")
		if not d._falling:
			_say_msg(tr("UI_DUEL_DOWN"), Color("ffd070"))
		_streak_kill()
	if alive_enemies().is_empty() and reserve <= 0:
		# Bitirici kamerası bitmeden zafer akışı başlamaz (bölüm kamerayı devralmasın)
		while killcam and active and is_inside_tree():
			await get_tree().process_frame
		# Son rakip düştü: ağır çekim ve zafer vurgusu
		Fx.slowmo(0.25, 0.9, 0.5)
		Audio.stinger("victory")
		await get_tree().create_timer(0.8, false).timeout
		if active:
			stop()
			finished.emit(true)
	else:
		_retarget()


## Düello sürerken yeni rakip katılır (dalga takviyesi, alarmla kalkan nöbetçi).
func add_enemy(e: Duelist) -> void:
	if e in enemies:
		return
	enemies.append(e)
	e.duel = self
	if e.target == null:
		e.target = player
	e.died.connect(_on_died)
	if target == null or not target.alive():
		_retarget()


## Oyuncunun darbesiyle bir rakip kenardan (sur yolu, küpeşte, mazgal) düştü.
func thrown(e: Duelist) -> void:
	thrown_off += 1
	_say_msg(tr("UI_DUEL_THROWN"), Color("ffb040"))
	Audio.stinger("kill")
	Fx.fov_punch(6.0, 0.4)
	if GameState.autotest:
		print("THROWN by=player at=%s" % e.global_position.snapped(Vector3.ONE * 0.1))


## Art arda düşürmeler (4 sn içinde): ikinci, üçüncü... kısa bir vurgu yazısı.
var _streak_n := 0
var _streak_at := -10.0
var thrown_off := 0


func _streak_kill() -> void:
	if _now - _streak_at > 4.0:
		_streak_n = 0
	_streak_n += 1
	_streak_at = _now
	if _streak_n >= 2:
		_say_msg(tr("UI_DUEL_STREAK") % _streak_n, Color("ffd070"))


## Hedef alınabilir: görünür, merdivende tırmanmıyor (sur yolunun altında, kılıç yetişmez)
func _targetable(e: Duelist) -> bool:
	return e.is_visible_in_tree() and not e.climbing()


# ---------------------------------------------------------------- karşıda rakip var mı

## Rakip oyuncunun karşısında: aynı düzeyde, KARSI_UZAK içinde, gözle gövdesi arasında duvar yok. Hedef, can çubuğu ve vuruş
## okları yalnız böyle biri varken vardır (20, 22o: hedef barikatın ya da kulenin ardındaydı, oyuncu 20-50 sn boş duvara bakıp
## havaya sallıyordu).
const NisanciK := preload("res://scripts/combat/nisanci.gd")
const KARSI_UZAK := 9.0
const KARSI_DUSEY := 2.4
const BAKIS_HIZ := 2.4         # rad/sn: boşta duran bakış yaklaşan rakibe bu hızla döner
var arayuz := 0.0              # göstergelerin görünürlüğü (0..1)
var _gor := {}                 # kişi no -> [son bakılan an, açık mı, son açık olduğu an]
var _karsi_t := -9.0           # hedefin son kez kadrajda olduğu an
var _bak_iz := Vector2.INF     # bakışın geçen karedeki yönü: değiştiyse oyuncu (fare, kol) çevirmiştir
var _bak_el := -9.0            # oyuncunun bakışı son çevirdiği an


func karsida(e: Duelist) -> bool:
	if e == null or not is_instance_valid(e) or not e.alive() or not _targetable(e):
		return false
	var to := e.global_position - player.global_position
	if absf(to.y) > KARSI_DUSEY or Vector2(to.x, to.z).length() > KARSI_UZAK + (1.5 if e == target else 0.0):
		return false
	return _goruluyor(e)


## Göz hattı açık mı (0,15 sn'de bir bakılır; araya bir an direk girince düşmesin diye 0,6 sn unutulmaz)
func _goruluyor(e: Duelist) -> bool:
	var id := e.get_instance_id()
	var k: Array = _gor.get(id, [-9.0, false, -9.0])
	if _now - float(k[0]) > 0.15:
		var ok := _hat_acik(e.global_position + Vector3(0, 1.2, 0)) or _hat_acik(e.global_position + Vector3(0, 1.6, 0))
		k = [_now, ok, _now if ok else k[2]]
		_gor[id] = k
	return bool(k[1]) or _now - float(k[2]) < 0.6


## Gözden noktaya katı (duvar, barikat, siper) girmiyor mu; insanlar ve görünmez sınırlar sayılmaz
func _hat_acik(p: Vector3, goz := Vector3.INF) -> bool:
	if goz == Vector3.INF:
		goz = player.camera.global_position
	var ex: Array[RID] = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	for _i in 6:
		var q := PhysicsRayQueryParameters3D.create(goz, p, 1, ex)
		var h := space.intersect_ray(q)
		if h.is_empty():
			return true
		var c := h["collider"] as CollisionObject3D
		if c == null or (not Duelist._is_person_part(c) and NisanciK._kati(c)):
			return false
		ex.append(c.get_rid())
	return true


func _kadrajda(p: Vector3, esik := 0.62) -> bool:
	return (-player.camera.global_basis.z).dot((p - player.camera.global_position).normalized()) > esik


func _arayuz_tick(delta: float) -> void:
	if killcam or (target != null and (_kadrajda(target.global_position + Vector3(0, 1.2, 0)) \
			or (target.target == player and target.state == Duelist.St.WINDUP))):
		_karsi_t = _now
	var var_mi := _now - _karsi_t < 0.5
	arayuz = move_toward(arayuz, 1.0 if var_mi else 0.0, delta * (6.0 if var_mi else 2.5))


## Dövüşün başında bakış: görünen ilk rakibe; hiçbiri görünmüyorsa geleceği yolun görünen ilk noktasına. Duvara dönülmez.
func gelene_bak() -> void:
	var l := alive_enemies()
	for e in l:
		if e.is_visible_in_tree() and _hat_acik(e.global_position + Vector3(0, 1.4, 0)):
			player.face(e.global_position + Vector3(0, 1.5, 0))
			return
	for e in l:
		for p: Vector3 in e.path:
			if p.distance_to(player.global_position) > 1.5 and _hat_acik(p + Vector3(0, 1.4, 0)):
				player.face(p + Vector3(0, 1.5, 0))
				return


## Karşıda kimse yokken bakış görünen, yaklaşan rakibe yumuşakça döner. Oyuncu bakışı kendi çeviriyorsa karışmaz.
func _bakis_tick(delta: float) -> void:
	var simdi := Vector2(player.rotation.y, player.camera.rotation.x)
	if _bak_iz != Vector2.INF and (absf(wrapf(simdi.x - _bak_iz.x, -PI, PI)) > 0.002 or absf(simdi.y - _bak_iz.y) > 0.002):
		_bak_el = _now
	_bak_iz = simdi
	if arayuz > 0.6 or killcam or blocking or pstate != P.IDLE or player.frozen or player.is_down or _now - _bak_el < 0.9 \
			or float(GameState.settings.get("fx", 1.0)) <= 0.0 or GameState.autotest:
		return
	var e := _yaklasan()
	if e == null or not _goruluyor(e):
		return
	var to := e.global_position + Vector3(0, 1.3, 0) - player.camera.global_position
	var yy := wrapf(atan2(-to.x, -to.z) - simdi.x, -PI, PI)
	var ey := atan2(to.y, Vector2(to.x, to.z).length()) - simdi.y
	if absf(yy) < 0.12:
		return
	var hiz := minf(BAKIS_HIZ, absf(yy) * 3.5 + 0.2)
	player.rotation.y += signf(yy) * minf(absf(yy), hiz * delta)
	player.camera.rotation.x += signf(ey) * minf(absf(ey), hiz * 0.5 * delta)
	_bak_iz = Vector2(player.rotation.y, player.camera.rotation.x)


## Oyuncuya gelen en yakın rakip (yolda koşan da)
func _yaklasan() -> Duelist:
	var best: Duelist = null
	var bd := INF
	for e in alive_enemies():
		if not _targetable(e):
			continue
		var d := e.global_position.distance_to(player.global_position) + (0.0 if e.target == player else 4.0)
		if d < bd:
			bd = d
			best = e
	return best


func _retarget_view() -> void:
	var fwd := -player.camera.global_transform.basis.z
	var best: Duelist = null
	var bs := -INF
	for e in alive_enemies():
		if not karsida(e):
			continue
		var to := e.global_position + Vector3(0, 1.2, 0) - player.camera.global_position
		var d := to.length()
		var score := fwd.dot(to.normalized()) * 4.0 - d * 0.15
		if score > bs:
			bs = score
			best = e
	target = best


func _retarget() -> void:
	var best: Duelist = null
	var bd := INF
	for e in alive_enemies():
		if not karsida(e):
			continue
		var d := e.global_position.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = e
	target = best


# ================================================================ girdi

func _input(event: InputEvent) -> void:
	if killcam and active:
		# Bitirici atlanmaz: E ve F'ye art arda basan (bitiriciyi tetikleyen tuş zaten E) animasyonu hiç göremiyordu.
		# Bu sırada basılan dövüş tuşları yutulur, bitiricinin ardından da kısa bir süre işlemez (yanlışlıkla tekme olmasın).
		if event.is_action_pressed("sword_attack") or event.is_action_pressed("sword_kick") or event.is_action_pressed("sword_finish"):
			get_viewport().set_input_as_handled()
		return
	if not active or player == null or player.frozen:
		return
	if _now < _fin_lock and (event.is_action_pressed("sword_attack") or event.is_action_pressed("sword_kick") \
			or event.is_action_pressed("sword_finish")):
		get_viewport().set_input_as_handled()
		return
	if GameState.yeni_basis(event, "sword_attack"):
		if pstate == P.IDLE and not blocking and not atiliyor():
			attack(aim)
		else:
			_kuyruk = KUYRUK
		get_viewport().set_input_as_handled()
	elif GameState.yeni_basis(event, "sword_block"):
		_block_t0 = _now
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("sword_kick"):
		kick()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("sword_finish") and _finish_ready():
		finish()
		get_viewport().set_input_as_handled()


## Vuruş yönü: A soldan, D sağdan, yoksa yukarıdan (kolda sol çubuk).
func _aim_from_keys() -> int:
	var x := Input.get_axis("move_left", "move_right")
	if x < -0.4:
		return Duelist.DIR_LEFT
	if x > 0.4:
		return Duelist.DIR_RIGHT
	return Duelist.DIR_TOP


## Atılma sürüyor mu (bu sırada vuruş, siper, tekme yok; tıklanan vuruş inişte çıkar)
func atiliyor() -> bool:
	return player != null and player.diving()


## Oyuncu atılmak istiyor (Kacinma sorar; yer olduğu denenmiştir). Bedelini alır, kolunu kaldırmış rakip artık onu izleyemez
func kacis_al() -> bool:
	if not active or killcam or pstate != P.IDLE or GameState.autotest:
		return false
	if stamina < KACIS_BEDEL:
		if _yorgun <= 0.0:
			Audio.sfx("cloth", -14.0, 0.7)
		_yorgun = 0.6
		return false
	stamina -= KACIS_BEDEL
	blocking = false
	block_held = 0.0
	_kacis_t0 = _now
	_son_eylem = _now
	for e in alive_enemies():
		if e.target == player and e.state == Duelist.St.WINDUP and e.time_to_impact() <= parry_win + KACIS_PAY:
			e.donme_kilit = e.time_to_impact() + 0.4
	return true


## Bu anda inen darbe atılana boşa mı gitti: süresi tutmalı ve gövde yerinden gerçekten ayrılmış olmalı. gec: darbenin karede
## geç işlenen payı (düşük kare hızı)
func _bosa_mi(gec := 0.0) -> bool:
	var sn := _now - _kacis_t0 - clampf(gec, 0.0, 0.5)
	return sn >= KACIS_EN_ERKEN and sn <= parry_win + KACIS_PAY and bool(player.kacinma.acildi())


## Tekme: menzil kısa (2,6 m: bir adım ve bacak), önde olmalı. Önce beklenti (oyuncu geriye yaslanır, bacağı toplar,
## kılıç dengede yukarı), K_WIND sonra darbe: kısa donma, sarsıntı, görüş darbesi, toz, katmanlı ses (gövde gümlemesi +
## bas + kalkanlıysa metal). Rakip sendeler ya da (saldırı hazırlığındaysa, sersemse, canı azsa) yere serilir.
func kick() -> void:
	if pstate != P.IDLE or blocking or _kick_cd > 0.0 or stamina < KICK_COST or atiliyor():
		return
	var e := target
	if e == null or not e.alive():
		return
	_kick_cd = KICK_CD
	stamina -= KICK_COST
	_kick_e = e
	_kick_hit = false
	pstate = P.KICK
	_pt = 0.0
	Audio.sfx("bez", -8.5, 0.96)      # bacak toplanırken kumaş hışırtısı


## Tekme darbe anı.
func _kick_impact() -> void:
	_kick_hit = true
	var e := _kick_e
	Audio.sfx("whoosh_fly", -7.0, 1.5)
	if e == null or not is_instance_valid(e) or not e.alive():
		return
	var to := e.global_position - player.global_position
	to.y = 0.0
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	if to.length() > KICK_REACH + 0.35 or fwd.normalized().dot(to.normalized()) < 0.4:
		_say_msg(tr("UI_DUEL_KICK_MISS"), Color(1, 1, 1, 0.8))
		return
	var shielded := e.shield != null
	var r := e.kicked(player.global_position)
	if r == "":
		return
	kicks += 1
	var down := r == "down"
	if GameState.autotest:
		print("KICK result=%s" % r)
	# Katmanlı ses: gövdeye oturan tok darbe + bas (ağırlık) + kalkan tangırtısı
	Audio.sfx("darbe", -5.5, lerpf(1.0, 0.8 if down else 0.95, 0.35))
	Audio.sfx("drum_boom", -9.0 if down else -12.0, 1.8)
	if shielded:
		Audio.sfx("kalkan_darbe", -6.0, 0.95)
	Audio.duck(-6.0, 0.4)
	Fx.hitstop(0.09 if down else 0.07)
	Fx.trauma(0.5 if down else 0.35)
	Fx.fov_punch(6.0 if down else 4.0, 0.3)
	var sc := get_tree().current_scene as Node3D
	if sc:
		Vfx.dust(sc, e.global_position + Vector3(0, 1.0, 0) - to.normalized() * 0.3, 0.16)
		Vfx.dust(sc, e.global_position + Vector3(0, 0.05, 0), 0.22)
	# Oyuncu tekmeyle yarım adım öne
	var push := to.normalized() * 0.22
	if player.move_and_collide(push, true) == null:
		player.global_position += push
	if player.camera:
		player.camera.rotation.z += deg_to_rad(2.5)
	_say_msg(tr("UI_DUEL_KICK"), Color("ffd070"))


func _reset_kick() -> void:
	if player and is_instance_valid(player) and player.camera:
		player.camera.rotation.x -= _cam_off
		if player.leg:
			player.leg.visible = false
	_cam_off = 0.0


## Tekmenin kamera eğimi (rad, + yukarı bakış): beklentide geriye yaslanma, darbede öne silkinme, sonra sıfır.
func _kick_cam(u: float) -> float:
	if u < K_WIND:
		return 0.075 * smoothstep(0.0, K_WIND, u)
	if u < K_WIND + 0.08:
		return lerpf(0.075, -0.05, (u - K_WIND) / 0.08)
	return lerpf(-0.05, 0.0, smoothstep(K_WIND + 0.08, K_TOTAL, u))


## Bitirici darbe hazır mı: hedef sersemlemiş (savuşturma ya da tekmeyle) ya da yerde yatıyor, yakında ve önde
## E başka bir işte (sura dayalı merdiveni itmek): bitirici o basışta gelmez, yazısı da çıkmaz (Melee yazar)
var e_iste := false
var isaret := Vector3.INF      # itilecek merdiven kadrajın dışında: soluk ok (Melee yazar)


func _finish_ready() -> bool:
	var e := target
	if e_iste or e == null or not e.alive() or pstate != P.IDLE or killcam or atiliyor() or e.has_meta("no_finish") or e.has_meta("fin_cool"):
		return false
	var down := e.state == Duelist.St.DOWN and e._t > 0.45 and e._t < Duelist.DOWN_LIE
	if e.state != Duelist.St.STAGGER and not down:
		return false
	var to := e.global_position - player.global_position
	to.y = 0.0
	# Tekme rakibi 1–2 m geri savurur: bitirici bir hamle öne atılarak o mesafeyi kapatır
	var reach := REACH + 1.6 if down else (REACH + 1.1 if e.stagger_kind == "kick" else REACH)
	return to.length() < reach


## Bitirici: bağlama göre bir hamle seçilir (araştırma: docs/COMBAT_FEEL.md).
##   yerde yatan → "ground" (üstüne eğilip aşağı saplama) · tekmeyle sendeleyen → "thrust" (öne atılıp gövdeden saplama)
##   nişan solda/sağda → "slash" (o yandan boydan boya kesiş) · yukarıda → "bash" (kabzayla yüze vurup yere serme,
##   yerdeyken saplama). Hikâyede de rakip gerçekten ölür (bitiriciyi oyuncu seçti); ceset yerde kalır.
func finish() -> void:
	var e := target
	if not _finish_ready():
		return
	finishers += 1
	stamina = maxf(0.0, stamina - 10.0)
	var kind := finish_kind(e)
	last_finisher = kind
	_run_finisher(kind, e)


## Şu an E'ye basılırsa hangi bitirici gelir (HUD'da adı yazar; talim dersi her birini ayrı öğretir)
func finish_kind(e: Duelist = null) -> String:
	if e == null:
		e = target
	if e == null:
		return ""
	if e.state == Duelist.St.DOWN:
		return "ground"
	if e.stagger_kind == "kick":
		return "thrust"
	if aim != Duelist.DIR_TOP:
		return "slash"
	return "bash"


func attack(d: int) -> void:
	if pstate != P.IDLE or blocking or atiliyor():
		return
	if stamina < 12.0:
		if _yorgun <= 0.0:          # yetmeyen dayanıklılık: çubuk yanıp söner, kol kalkmaz
			Audio.sfx("cloth", -14.0, 0.7)
		_yorgun = 0.6
		return
	_kuyruk = 0.0
	_pdir = d
	pstate = P.WINDUP
	_pt = 0.0
	stamina -= 16.0


func _process(delta: float) -> void:
	if not active:
		return
	_now += delta
	_flash = maxf(0.0, _flash - delta * 2.5)
	_msg_t = maxf(0.0, _msg_t - delta)
	_guard_broken = maxf(0.0, _guard_broken - delta)
	_kick_cd = maxf(0.0, _kick_cd - delta)
	if killcam:
		_killcam_occlusion(delta)
	if not GameState.autotest:
		aim = _aim_from_keys()
	blocking = (Input.is_action_pressed("sword_block") or (GameState.shots_dir != "" and blocking)) and _guard_broken <= 0.0 and pstate == P.IDLE and not atiliyor()
	block_held = block_held + delta if blocking else 0.0
	if pstate != P.IDLE or blocking:
		_son_eylem = _now
	_ipucu_a = move_toward(_ipucu_a, 1.0 if _now - _basla_t < 25.0 or _now - _son_eylem > 5.0 else 0.0, delta * 2.5)
	if GameState.autotest and not killcam:
		_bot()
	# Dayanıklılık yenilenir
	if pstate == P.IDLE and not blocking and not atiliyor():
		stamina = minf(100.0, stamina + delta * 22.0 * stamina_regen)
	# Hedef: bakılan yöndeki en yakın rakip (kamera kilidi yok)
	if not killcam:
		_retarget_view()
	_arayuz_tick(delta)
	# Tekmenin kamera eğimi: yalnız fark uygulanır (fareyle bakış bozulmaz), tekme bitince sıfıra döner
	if player.camera:
		var want := _kick_cam(_pt) if pstate == P.KICK else 0.0
		player.camera.rotation.x += want - _cam_off
		_cam_off = want
	_player_tick(delta)
	if _kuyruk > 0.0 and not atiliyor():      # atılırken tıklanan vuruş inişe dek bekler
		_kuyruk -= delta
		if pstate == P.IDLE and not blocking and not killcam:
			attack(aim)
	_his_tick(delta)
	_bakis_tick(delta)
	_pose_sword(delta)
	queue_redraw()


## Göstergelerin yumuşak sayaçları ve karşılama anının habercisi (rakibin çeliği parlar, kısa bir tınlama)
func _his_tick(delta: float) -> void:
	_sek = maxf(0.0, _sek - delta * 5.0)
	_yorgun = maxf(0.0, _yorgun - delta)
	_isabet = maxf(0.0, _isabet - delta * 4.5)
	_parilti = maxf(0.0, _parilti - delta * 4.0)
	_hp_iz = hp if _hp_iz < hp else move_toward(_hp_iz, hp, delta * (12.0 + absf(_hp_iz - hp) * 1.8))
	if target != _iz_kim:
		_iz_kim = target
		_hedef_iz = target.hp if target else 0.0
	elif target:
		_hedef_iz = target.hp if _hedef_iz < target.hp else move_toward(_hedef_iz, target.hp, delta * (12.0 + absf(_hedef_iz - target.hp) * 1.8))
	var ic := target != null and target.state == Duelist.St.WINDUP and target.target == player and target.time_to_impact() <= parry_win
	if ic and not _pencerede:
		_parilti = 1.0
		Audio.sfx("demir_kucuk", -13.0, 1.39)
	_pencerede = ic


## İki çeliğin değdiği yer: kamera ile rakibin göğsü arasında, darbenin geldiği yanda
func _temas(e: Duelist, d: int, pay := 0.5) -> Vector3:
	var cam := player.camera
	var bas := e.global_position + Vector3(0, 1.35, 0)
	var yan := {Duelist.DIR_LEFT: -0.26, Duelist.DIR_RIGHT: 0.26}.get(d, 0.0) as float
	return cam.global_position.lerp(bas, pay) + cam.global_basis.x * yan + Vector3(0, 0.2 if yan == 0.0 else 0.02, 0)


func _kivilcim(p: Vector3, boy: float) -> void:
	var sc := get_tree().current_scene as Node3D
	if sc:
		Vfx.sparks(sc, p, boy)


func _player_tick(delta: float) -> void:
	_pt += delta
	match pstate:
		P.WINDUP:
			if _pt >= P_WINDUP:
				pstate = P.STRIKE
				_pt = 0.0
				Audio.sfx("iska", -2.5, 1.28)
				_resolve_player_swing()
		P.STRIKE:
			if _pt >= P_STRIKE:
				pstate = P.RECOVER
				_pt = 0.0
		P.RECOVER, P.STAGGER:
			if _pt >= (P_RECOVER if pstate == P.RECOVER else 0.6):
				pstate = P.IDLE
				_pt = 0.0
		P.KICK:
			if not _kick_hit and _pt >= K_WIND:
				_kick_impact()
			if _pt >= K_TOTAL:
				pstate = P.IDLE
				_pt = 0.0


func _resolve_player_swing() -> void:
	var e := target
	if e == null or not e.alive():
		swung.emit(_pdir, "miss", null)
		return
	var to := e.global_position - player.global_position
	to.y = 0.0
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	if to.length() > REACH or fwd.normalized().dot(to.normalized()) < 0.45:
		swung.emit(_pdir, "miss", e)
		return
	# Başkasıyla (dost askerle) çarpışan rakibe yandan/arkadan: muhafızı oyuncuya dönük değil, darbe deler
	var flank := e.target != null and is_instance_valid(e.target) and e.target != player and e.global_transform.basis.z.dot(-to.normalized()) < 0.35
	var r := e.take_swing(_pdir, P_DAMAGE * dmg_mult, player.global_position, flank)
	swung.emit(_pdir, r, e)
	if flank and r in ["hit", "kill"]:
		_say_msg(tr("UI_DUEL_FLANK"), Color("ffb040"))
		Duel.blood(get_tree().current_scene as Node3D, _chest(e), to.normalized(), 0.8)
	match r:
		"blocked":
			_say_msg(GameState.pad_text(tr("UI_DUEL_BLOCKED")), Color("cfdcff"))
			pstate = P.STAGGER
			_pt = 0.0
			player.shake(0.15)
			# Çelik çeliğe: kıvılcım, kılıç geldiği yana geri seker
			_sek = 1.0
			_kivilcim(_temas(e, _pdir, 0.62), 0.8)
			if not wooden:
				Audio.sfx_at("kilic", _temas(e, _pdir, 0.62), 0.0)
			Fx.hitstop(0.045)
		"hit":
			_isabet = 1.0
			_isabet_col = Color("fff3d6")
			Audio.stinger("hit", -3.0)
			Fx.hitstop(0.06)
			Fx.trauma(0.25)
		"kill":
			# Son darbe: kısa donma, ağır çekim, görüş darbesi
			_isabet = 1.0
			_isabet_col = Color("ffb040")
			Audio.stinger("kill")
			Fx.hitstop(0.09)
			Fx.slowmo(0.3, 0.55, 0.35)
			Fx.fov_punch(8.0, 0.4)
			Fx.trauma(0.35)


## Rakibin darbesi indi.
func enemy_strike(e: Duelist, d: int) -> void:
	if not active:
		return
	var dist := e.global_position.distance_to(player.global_position)
	if _bosa_mi(e.strike_late) and dist < REACH + 1.6:
		_bosa(e)
		return
	if dist > REACH + 0.4:
		return
	# Kalkanın kalkışından darbenin asıl inme anına geçen süre: darbe karede geç işlenirse (düşük FPS) o fark düşülür;
	# yoksa 4 FPS'in altında kusursuz karşılama hiç olmuyordu (kare 0,3 sn > pencere 0,28 sn)
	var just := _now - _block_t0 - clampf(e.strike_late, 0.0, 0.5)
	var to := e.global_position - player.global_position
	to.y = 0.0
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	var facing := fwd.normalized().dot(to.normalized()) > 0.35
	if blocking and facing and just <= parry_win:
		parries += 1
		GameState.combat_add("parries")
		GameState.bump_stat("parries_total")
		e.parried()
		Audio.stinger("parry")
		_kivilcim(_temas(e, d, 0.42), 1.15)
		_shield_hit = 0.12
		# Parry: vuruş "oturur" (donma), rakip ağır çekimde sendeler, ekran kenarı altın
		Fx.hitstop(0.08)
		Fx.slowmo(0.4, 0.35, 0.25)
		Fx.edge(Color("ffc040"), 0.45, 0.35)
		Fx.fov_punch(4.0, 0.3)
		_say_msg(tr("UI_DUEL_PARRY"), Color("ffd070"))
		_flash = 0.6
		_flash_col = Color("ffd070")
		stamina = minf(100.0, stamina + 15.0)
		return
	if blocking and facing:
		blocks += 1
		stamina -= 14.0
		Audio.sfx_at("kilic_kalkan", e, -4.5, 1.10)
		_kivilcim(_temas(e, d, 0.36), 0.55)
		Fx.hitstop(0.03)
		player.shake(0.2)
		_say_msg(tr("UI_DUEL_BLOCK"), Color("cfdcff"))
		if stamina <= 0.0:
			stamina = 0.0
			_guard_broken = 1.2
			_say_msg(tr("UI_DUEL_GUARDBREAK"), Color("ff7a5a"))
		_shield_hit = 0.25
		return
	hits_taken += 1
	GameState.combat_add("hits_taken")
	if link_player:
		player.hurt(e.damage, e.global_position, true)
		hp = player.hp
	else:
		hp -= e.damage
	if god:
		hp = maxf(hp, 1.0)
	player.shake(0.6)
	_flash = 1.0
	_flash_col = Color("ff3a2a")
	Fx.hitstop(0.05)
	if not link_player:          # bağlıyken kenar, ses ve yatışı player.hurt verir
		Audio.stinger("hurt", -4.0)
		Fx.edge(Color("ff2a1a"), 0.7, 0.45)
		_recoil(to)
	if pstate == P.WINDUP:
		pstate = P.STAGGER
		_pt = 0.0
	if hp <= 0.0:
		hp = 0.0
		_yenildi()


## Darbe atılan oyuncunun eski yerine indi. Yana atıldıysa rakip kılıcının peşinden gider, açık kalır; geri sıçrayan yalnız kurtulur
func _bosa(e: Duelist) -> void:
	kacislar += 1
	if not GameState.stats.has("kacinma_ogrenildi"):
		GameState.bump_stat("kacinma_ogrenildi")
	if player.kacinma.yan != 0.0:
		e.bosa()
	Audio.sfx("whoosh_fly", -9.0, 1.35)
	_say_msg(tr("UI_DUEL_BOSA"), Color("cfe8ff"))


## Rakip oyuncuyu tekmeledi (kalkanın arkasına uzun süre saklandı): kalkan savrulur, bir an kaldırılamaz, dayanıklılık
## düşer, oyuncu yarım adım geri sendeler. Can gitmez. Tekme iki taraflı: oyuncu da aynısını yapabilir (F).
func player_kicked(by: Duelist) -> void:
	if not active or player == null:
		return
	var to := by.global_position - player.global_position
	to.y = 0.0
	if to.length() > KICK_REACH + 0.4:
		return
	if _bosa_mi():
		_say_msg(tr("UI_DUEL_KICK_MISS"), Color("cfe8ff"))
		return
	_guard_broken = 0.9
	blocking = false
	block_held = 0.0
	stamina = maxf(0.0, stamina - 20.0)
	_shield_hit = 0.45
	if pstate == P.WINDUP:
		pstate = P.STAGGER
		_pt = 0.0
	Audio.sfx("darbe", -7.5, 0.96)
	Audio.sfx_at("kalkan_darbe", by, -7.5, 0.93)
	Fx.hitstop(0.06)
	Fx.trauma(0.35)
	player.shake(0.5)
	var back := -to.normalized() * 0.35
	if player.move_and_collide(back, true) == null:
		player.global_position += back
	_say_msg(tr("UI_DUEL_KICKED"), Color("ff7a5a"))
	if GameState.autotest:
		print("KICKED by=%s" % by.name_key)


## Düello dışından gelen isabet (tüfekçi kurşunu): kalkan tutmaz, can düellonun canından gider
func external_hit(amount: float, from: Vector3) -> void:
	if not active:
		return
	hits_taken += 1
	GameState.combat_add("hits_taken")
	if link_player:
		player.hurt(amount, from, true)
		hp = player.hp
	else:
		hp -= amount * GameState.diff("hazard")
		Audio.stinger("hurt", -4.0)
		Fx.edge(Color("ff2a1a"), 0.7, 0.45)
	if god:
		hp = maxf(hp, 1.0)
	player.stagger(0.5)
	if hp <= 0.0:
		hp = 0.0
		_yenildi()


## Yenen darbe: kamera darbenin geldiği yana yatar (~4°); oyuncu kamerası yatışı her karede kendiliğinden düzeltir.
func _recoil(to_enemy: Vector3) -> void:
	if player == null or player.camera == null or float(GameState.settings.get("fx", 1.0)) <= 0.0:
		return
	var right := player.global_transform.basis.x
	var side := signf(right.dot(to_enemy)) if to_enemy.length() > 0.01 else 1.0
	player.camera.rotation.z += deg_to_rad(4.0) * side


func _say_msg(t: String, c: Color) -> void:
	_msg = t
	_msg_t = 0.9
	_msg_col = c


## Test botu: doğru yönde son anda siper (savuşturma), açık rakibe muhafızsız yönden vuruş.
var _bot_hold := 0.0
## Test botu hiçbir şey yapmaz (talimde kaybetme yolu: dayak yiyen kâtip)
var bot_idle := false
## Test botu tekme atmaz / vurmaz (talimin bitirici dersinde her adım kendi hamlesiyle denensin: kesiş dersinde
## karşılamadan sonra tekmeyle yere serip yerde bitiriyor, üç darbeyle sersemletip saplıyordu)
var bot_no_kick := false
var tekme_ipucu := true      # kol havadayken okun dışında yanıp sönen tekme tuşu; talimde tekme dersine kadar kapalı (Drill)
var bot_no_attack := false
func _bot() -> void:
	if bot_idle:
		blocking = false
		_bot_walk(Vector3.ZERO)
		return
	# Test "lose": oyuncu savunmasız durur (yenilginin sonucu bozduğu denetlenir)
	if GameState.autotest_variant.ends_with("lose") and link_player:
		blocking = false
		return
	var e := target
	if e == null:
		# Karşıda kimse yok: yaklaşana yürür; göremiyorsa duvara dönmez, havaya sallamaz
		blocking = false
		e = _yaklasan()
		if e == null:
			_bot_walk(Vector3.ZERO)
			return
		var yol := e.global_position - player.global_position
		yol.y = 0.0
		if _goruluyor(e):
			player.face(e.global_position + Vector3(0, 1.45, 0))
		_bot_walk(yol.normalized() * 3.2 if e.path.is_empty() and e._climb.is_empty() and yol.length() > REACH - 0.2 \
				and (_bot_home == Vector3.INF or e.global_position.distance_to(_bot_home) < 9.0) else Vector3.ZERO)
		return
	player.face(e.global_position + Vector3(0, 1.45, 0))
	# Uzaktaki rakibe (dostlarla çarpışan, sırasını bekleyen) yürür: oyuncu da öyle yapar
	var gap := e.global_position - player.global_position
	gap.y = 0.0
	var leash := _bot_home == Vector3.INF or e.global_position.distance_to(_bot_home) < 9.0
	# Kalkanlı rakibe ilk tekme için tekme menziline girer, dayanıklılığı tekmeye saklar. Eskiden 2,6 m'de duruyordu
	# (tekme menzili de 2,6 m) ve 30-40 dayanıklılıkla vurmayı sürdürüyordu: Osmanlı arenasında ara sıra hiç tekme yok
	# (CI'da kicks=0, kare hızı sınırsızken)
	var want_kick := bool(e.get_meta("with_shield", false)) and kicks == 0
	var stop_at := KICK_REACH - 0.4 if want_kick else REACH - 0.2
	_bot_walk(gap.normalized() * 3.2 if gap.length() > stop_at and e.path.is_empty() and e._climb.is_empty() and leash else Vector3.ZERO)
	# Bir kare payı: düşük kare hızında eşik iki kare arasında kalıyor, bot hiç siper almıyordu (talimde kesiş dersi)
	if e.state == Duelist.St.WINDUP and e.time_to_impact() < minf(parry_win * 0.7 + get_process_delta_time(), parry_win * 0.95):
		if not blocking:
			aim = e.dir
			_block_t0 = _now
		blocking = true
		_bot_hold = 0.3
		return
	if _bot_hold > 0.0:
		_bot_hold -= get_process_delta_time()
		blocking = true
		return
	blocking = false
	# Savuşturmayla sersemleyene tekme (bazen): yere serer, sonra yerdeki bitirici denenir
	if not bot_no_kick and pstate == P.IDLE and e.state == Duelist.St.STAGGER and e.stagger_kind == "parry" and _kick_cd <= 0.0 and stamina > 30.0 \
			and e.global_position.distance_to(player.global_position) < KICK_REACH and kicks % 2 == 1:
		kick()
		return
	if _finish_ready() and randf() < 0.5:
		finish()
		return
	if not bot_no_kick and pstate == P.IDLE and bool(e.get_meta("with_shield", false)) and e.state in [Duelist.St.IDLE, Duelist.St.RECOVER] \
			and _kick_cd <= 0.0 and stamina > 40.0 \
			and e.global_position.distance_to(player.global_position) < KICK_REACH and (kicks == 0 or randf() < 0.3):
		kick()
		return
	if not bot_no_attack and pstate == P.IDLE and gap.length() < REACH + 0.6 and e.state in [Duelist.St.STAGGER, Duelist.St.RECOVER, Duelist.St.IDLE] and stamina > (45.0 if want_kick else 30.0):
		var d := (e.guard + 1) % 3
		aim = d
		attack(d)


var _bot_walking := false
var _bot_home := Vector3.INF


## Test botu yürür (oyuncunun "script" hareketi); Vector3.ZERO durdurur.
func _bot_walk(v: Vector3) -> void:
	if player == null or not is_instance_valid(player):
		return
	if v == Vector3.ZERO:
		if _bot_walking:
			_bot_walking = false
			player.move_mode = "walk"
			player.script_velocity = Vector3.ZERO
		return
	_bot_walking = true
	player.move_mode = "script"
	player.script_velocity = v


# ================================================================ birinci şahıs kılıç

func _build_sword() -> void:
	if sword_pivot:
		sword_pivot.queue_free()
	if shield_pivot and is_instance_valid(shield_pivot):
		shield_pivot.queue_free()
	sword_pivot = Node3D.new()
	sword_pivot.set_meta("blade", blade + str(wooden))
	player.camera.add_child(sword_pivot)
	sword = Blades.kilic(sword_pivot, blade)
	if wooden and EsyaModel.k38_el(sword, Blades.bilgi(blade)["tahta"]) == null:      # G38
		TrainingYard.woodify(sword)
	# Tutan el (yumruk)
	var yumruk := Props.ball(sword_pivot, 0.045, Vector3(0, -0.01, 0.0), Color("e6ad88"), Vector3(1.1, 1.3, 1.0), 8)
	Props.strip_outlines(sword_pivot)
	sword_pivot.scale = Vector3.ONE * 0.62
	_model_kilic_el(yumruk)
	sword_pivot.position = Vector3(0.28, -0.25, -0.55)
	# Kalkan: sol elde; sağ tıkla kalkar, yüzü ve gövdeyi örter
	shield_pivot = Node3D.new()
	player.camera.add_child(shield_pivot)
	var sh := Blades.shield(shield_pivot, Blades.bilgi(blade)["kalkan_renk"])
	sh.rotation_degrees = Vector3(0, 180, 0)
	Props.strip_outlines(shield_pivot)
	shield_pivot.scale = Vector3.ONE * 0.55
	shield_pivot.position = Vector3(-0.42, -0.42, -0.6)
	_model_kalkan(sh)


## G28b (KARARLARIM 5, DÜZELTME 6): model kol açıkken kılıç gerçek model (kılıç: silah_kilic, Bizans: silah_spathion;
## prosedürel kılıcın kutusuna oturur; tahta talim kılıcı prosedürel kalır) ve tutan el oyuncunun kol modeli. El, ölçekli
## pivotun içinde ama ölçeği 1/0,62 (küresel 1): pivotla döner, boyu küçülmez (duel kamera altındaki öteki düğümleri
## gizlediği için ayrı bir kamera çocuğu olamaz). Yumruk saplı tutuşla (remote; GRIPS_MODEL) kabzayı sarar, başparmak
## balçağa doğru. Kalkan eli: kalan (rapor).
var _kilic_el: HandRig
## Oyuncunun elindeki silahların ölçüsü Blades.SILAH satırındaki "el" alanındadır (yeni silah oraya yazılır)
const KAY_ESKI := -0.02      # tutuşu uydurulmamış kol (kumanda tutuşu)


static func silah_el(ad: String) -> Dictionary:
	return Blades.bilgi(ad)["el"]


## Model yordamsal kılıcın KUTUSUNA ortalanır; kıvrık kılıçta kutunun ortası kabza değildir (kabza elden 4,6 cm açıkta
## duruyordu, el havayı tutuyordu). Kabzanın kendi ortası düğümün eksenine gelir.
static func _kabza_ortala(dugum: Node3D, model: Node3D, kabza: Vector2) -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	var inv := dugum.global_transform.affine_inverse()
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := inv * mi.global_transform
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var q := xf * v
				if q.y > kabza.x and q.y < kabza.y:
					lo = lo.min(Vector2(q.x, q.z))
					hi = hi.max(Vector2(q.x, q.z))
	if lo.x < INF:
		var o := (lo + hi) * 0.5
		model.position -= Vector3(o.x, 0, o.y)


func _model_kilic_el(yumruk: MeshInstance3D) -> void:
	if not GModel.acik() or player == null:
		return
	var ad: String = player._kol_adi()
	if ad == "":
		return
	var silah := silah_el(blade)
	if not wooden:
		var km := EsyaModel.degistir(sword, silah.model, {"e": silah.e, "golge": false})
		if km != null and not OS.has_environment("GDERI_YUMRUK0"):
			_kabza_ortala(sword, km, silah.kabza)
	var r := HandRig.new()
	r.kol = ad
	sword_pivot.add_child(r)
	if not r.model_mi():
		r.queue_free()
		return
	# Kumanda tutuşunda parmaklar kabzaya değmiyor, el yarı açık duruyordu: kabzaya uydurulmuş yumruk (GDERI_YUMRUK0=1: eskisi)
	var yumruk_mu := (HandRig.GRIPS_MODEL.get(HandRig.EL_KOLU.get(ad, ad), {}) as Dictionary).has(silah.tut) and not OS.has_environment("GDERI_YUMRUK0")
	r.pose(silah.tut if yumruk_mu else "remote")
	r.set_meta("sap_kay", silah.kay if yumruk_mu else KAY_ESKI)
	r.name = "KilicEl"
	_kilic_el = r
	yumruk.visible = false
	# Avuç çerçevesi (pivot yereli): kabza +Y; avucun eni (x) −Y (başparmak balçağa), el sırtı +X, ön kol +Z
	_kilic_el_yerles()
	for g in r.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Avuç kabzada sabit (pivot yereli); ön kol her karede kamera uzayında sağ omza doğru (savuruşta kameraya dönüp ekranı
## kapatıyordu): doğrultu pivot yereline çevrilir.
const KILIC_P := [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]
const SAG_OMUZ := Vector3(0.22, -0.55, 0.15)


func _kilic_el_yerles() -> void:
	kilic_kolu(_kilic_el, sword_pivot, player.camera)


## Dövüşten sonra elde kalan kılıç da kullanır (Player.keep_drawn_blade): kol son vuruşun açısında donup kalıyordu
static func kilic_kolu(el: HandRig, pivot: Node3D, cam: Camera3D) -> void:
	if el == null or not is_instance_valid(el) or pivot == null or not pivot.is_inside_tree():
		return
	var bilek: Vector3 = cam.to_local(pivot.global_transform * Vector3(0, -0.06, 0.04))
	var yon_cam := (SAG_OMUZ - bilek).normalized()
	var pb := pivot.global_transform.basis
	var yon := (pb.inverse() * (cam.global_transform.basis * yon_cam)).normalized()
	el.yerlestir(Basis(KILIC_P[0], KILIC_P[1], KILIC_P[2]), yon, Vector3(0, el.get_meta("sap_kay", KAY_ESKI), 0), 1.0 / 0.62)


## Kalkan (sahibi: "sol eldeki kalkan çok kötü"): model açıkken prosedürel kırmızı/yeşil diskin yerine gerçek kalkan
## modeli (Bizans kılıcıyla silah_bizans_kalkan, Osmanlı kılıcıyla silah_kalkan_osm2; o yoksa silah_kalkan) ve onu
## arka yüzündeki tutamaktan saplı tutuşla (yatay tutamakta bisiklet gidonu gibi: avuç aşağı, serçe parmak dışta; dikey
## tutamakta başparmak yukarı) tutan
## oyuncunun sol kol modeli (aynalı HandRig). El kalkan pivotunun içinde, ölçeği 1/0,55 (küresel 1): kalkanla döner, boyu
## küçülmez. Ön kol her karede kamera uzayında sol omza doğru. Tutamak modelin kendisinden ölçülür: ortanın çevresinde
## en arkada (oyuncuya en yakın) kalan köşeler tutamak kayışıdır.
var _kalkan_el: HandRig
var _kalkan_tut := Vector3.ZERO           # tutamak, kalkan pivotu yereli
const KALKAN_OLCEK := 0.55
## [model, boy (m), tutamak ekseni (kalkan pivotu yereli)]: Bizans kalkanı uzun (damla), tutamağı dikey; Osmanlı kalkanı
## yuvarlak (çap), tutamağı yatay (üstünde kol kayışı)
var _kalkan_eksen := Vector3(-1, 0, 0)
const SOL_OMUZ := Vector3(-0.22, -0.55, 0.15)


func _model_kalkan(sh: Node3D) -> void:
	if not GModel.acik() or player == null or sh == null:
		return
	var ks: Array = Blades.SILAH.get(blade, Blades.SILAH["kilij"])["kalkan_model"]
	var ad := str(ks[0])
	if not EsyaModel.var_mi(ad):
		ad = "silah/silah_kalkan"
	var H := float(ks[1])
	_kalkan_eksen = ks[2] if ad == str(ks[0]) else Vector3(-1, 0, 0)
	# Model: ön yüz +X, yukarı +Y → kalkan yereli: ön yüz +Z (prosedürel diskin göbeği), yukarı +Y; boy H'ye oturur
	var inst := EsyaModel.degistir(sh, ad, {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0), "y": "orta",
		"kutu": AABB(Vector3(-H * 0.5, -H * 0.5, -0.05), Vector3(H, H, 0.1)), "golge": false})
	if inst == null:
		return
	_kalkan_tut = sh.transform * _tutamak(sh, inst)      # sh pivotun doğrudan çocuğu (Blades.shield)
	shield_pivot.set_meta("kalkan_tut", _kalkan_tut)
	shield_pivot.set_meta("kalkan_eksen", _kalkan_eksen)
	var ad_kol: String = player._kol_adi()
	if ad_kol == "":
		return
	var r := HandRig.new()
	r.kol = ad_kol
	r.name = "KalkanEl"
	r.scale = Vector3(-1, 1, 1)
	shield_pivot.add_child(r)
	if not r.model_mi():
		r.queue_free()
		return
	r.pose("remote")
	_kalkan_el = r
	for g in r.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kalkan_el_yerles()


## Tutamak noktası (kalkan yereli; ön yüz +Z): ortadaki bölgede (en %24, boy %30) en arkadaki köşelerin ortası, kayışın
## kalınlığı kadar içeride
func _tutamak(sh: Node3D, inst: Node3D) -> Vector3:
	var pts := PackedVector3Array()
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != sh:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var p := xf * v
				pts.append(p)
				lo = lo.min(p)
				hi = hi.max(p)
	if pts.is_empty():
		return Vector3(0, 0, -0.06)
	var m := (lo + hi) * 0.5
	var w := hi - lo
	var zmin := INF
	for p in pts:
		if absf(p.x - m.x) < w.x * 0.12 and absf(p.y - m.y) < w.y * 0.15:
			zmin = minf(zmin, p.z)
	if zmin == INF:
		return Vector3(m.x, m.y, lo.z - 0.015)
	var top := Vector3.ZERO
	var say := 0
	for p in pts:
		if absf(p.x - m.x) < w.x * 0.12 and absf(p.y - m.y) < w.y * 0.15 and p.z < zmin + 0.01:
			top += p
			say += 1
	var g := top / maxf(say, 1)
	return Vector3(m.x, g.y, zmin + 0.012)


func _kalkan_el_yerles() -> void:
	kalkan_kolu(_kalkan_el, shield_pivot, player.camera, _kalkan_tut, _kalkan_eksen)


static func kalkan_kolu(el: HandRig, pivot: Node3D, cam: Camera3D, tut: Vector3, eksen: Vector3) -> void:
	if el == null or not is_instance_valid(el) or pivot == null or not pivot.is_inside_tree():
		return
	var bilek: Vector3 = cam.to_local(pivot.global_transform * tut)
	var yon_cam := (SOL_OMUZ - bilek).normalized()
	var pb := pivot.global_transform.basis
	var z := (pb.inverse() * (cam.global_transform.basis * yon_cam)).normalized()
	# Avuç çerçevesi (aynalı, det −1): x serçe parmak yanı = tutamak ekseni boyunca (yatay tutamakta dışa: pivotun −X'i,
	# bisiklet gidonu gibi; dikey tutamakta aşağı: başparmak yukarı), y el sırtı, z ön kol
	var x := eksen
	x = (x - z * z.dot(x)).normalized()
	el.yerlestir(Basis(x, x.cross(z), z), z, tut, 1.0 / KALKAN_OLCEK)


## [konum, açı(derece)] kamera uzayında.
func _sword_pose() -> Array:
	var d := _pdir if pstate in [P.WINDUP, P.STRIKE] else aim
	var side := {Duelist.DIR_LEFT: -1.0, Duelist.DIR_RIGHT: 1.0}.get(d, 0.0) as float
	if pstate == P.FINISH:
		# Birinci şahıs bitirici (dar yerde ya da fx kapalıyken): saplama, kesiş, aşağı saplama
		match _fin_pose:
			"thrust_wind":
				return [Vector3(0.32, -0.3, -0.12), Vector3(-90, 0, 0)]
			"thrust":
				return [Vector3(0.04, -0.14, -0.9), Vector3(-90, 0, 0)]
			"slash_wind_l", "slash_wind_r":
				var s1 := -1.0 if _fin_pose.ends_with("l") else 1.0
				return [Vector3(s1 * 0.5, 0.1, -0.3), Vector3(20, 0, -s1 * 70)]
			"slash_l", "slash_r":
				var s2 := -1.0 if _fin_pose.ends_with("l") else 1.0
				return [Vector3(-s2 * 0.4, -0.25, -0.65), Vector3(-60, 0, s2 * 80)]
			"bash_wind", "bash":
				return [Vector3(0.45, -0.1, -0.35), Vector3(-20, 0, -40)]
			"down_wind":
				return [Vector3(0.1, 0.28, -0.3), Vector3(30, 0, 0)]
			"down":
				return [Vector3(0.05, -0.45, -0.7), Vector3(-150, 0, 0)]
	match pstate:
		P.KICK:
			# Denge: kılıç kolu yukarı ve yana açılır
			return [Vector3(0.52, -0.02, -0.42), Vector3(15, 0, -50)]
		P.WINDUP:
			if d == Duelist.DIR_TOP:
				return [Vector3(0.08, 0.22, -0.32), Vector3(40, 0, 0)]
			return [Vector3(side * 0.42, 0.06, -0.36), Vector3(20, 0, -side * 62)]
		P.STRIKE:
			if d == Duelist.DIR_TOP:
				return [Vector3(0.05, -0.34, -0.66), Vector3(-80, 0, 0)]
			return [Vector3(-side * 0.32, -0.22, -0.62), Vector3(-60, 0, side * 72)]
		P.STAGGER:
			if _sek > 0.35:          # tutulan vuruş: kılıç indiği yana geri seker, sonra kol düşer
				var sy := {Duelist.DIR_LEFT: -1.0, Duelist.DIR_RIGHT: 1.0}.get(_pdir, 0.0) as float
				return [Vector3(0.12 + sy * 0.34, 0.1, -0.34), Vector3(38, 0, -sy * 58)]
			return [Vector3(0.36, -0.4, -0.45), Vector3(-30, 0, -40)]
	if blocking:
		return [Vector3(0.42, -0.34, -0.5), Vector3(-30, 0, -20)]
	if d == Duelist.DIR_TOP:
		return [Vector3(0.4, -0.18, -0.55), Vector3(-10, 0, 22)]
	return [Vector3(side * 0.36, -0.3, -0.55), Vector3(-25, 0, -side * 35)]


func _pose_sword(delta: float) -> void:
	if sword_pivot == null:
		return
	# Merdivende iki el basamakta: kılıç kında, kalkan sırtta (basamağı tutan iki elin yanında kılıçlı ve kalkanlı iki el daha görünüyordu)
	if not killcam:
		sword_pivot.visible = player == null or player.ladder == null
		if shield_pivot:
			shield_pivot.visible = sword_pivot.visible
	if shield_pivot:
		_shield_hit = maxf(0.0, _shield_hit - delta)
		var up := blocking
		var sp := Vector3(-0.2, -0.2, -0.62) if up else Vector3(-0.42, -0.4, -0.6)
		var sr := Vector3(0, 25, 0) if up else Vector3(-35, 40, 10)
		if pstate == P.KICK:
			sp = Vector3(-0.55, -0.28, -0.5)
			sr = Vector3(-20, 60, 20)
		elif pstate == P.FINISH and _fin_pose.begins_with("bash"):
			sp = Vector3(-0.3, -0.2, -0.75) if _fin_pose == "bash_wind" else Vector3(-0.08, -0.12, -0.42)
			sr = Vector3(0, 20, 0)
		if _shield_hit > 0.0:
			sp += Vector3(0, 0, 0.08)
		var ks := clampf(delta * 16.0, 0.0, 1.0)
		shield_pivot.position = shield_pivot.position.lerp(sp, ks)
		shield_pivot.rotation_degrees = shield_pivot.rotation_degrees.lerp(sr, ks)
		_kalkan_el_yerles()
	_pose_leg()
	var pose := _sword_pose()
	var fast := pstate == P.STRIKE or _sek > 0.35 or (pstate == P.FINISH and _fin_pose in ["thrust", "slash_l", "slash_r", "down", "bash"])
	var k := clampf(delta * (28.0 if fast else 14.0), 0.0, 1.0)
	sword_pivot.position = sword_pivot.position.lerp(pose[0], k)
	var r: Vector3 = pose[1]
	sword_pivot.rotation_degrees = sword_pivot.rotation_degrees.lerp(r, k)
	_kilic_el_yerles()


## Birinci şahıs tekme bacağı: toplanır (beklenti), hızla açılır (darbe), bir an tutulur (donma), geri iner.
func _pose_leg() -> void:
	var leg: Node3D = player.leg if player else null
	if leg == null:
		return
	leg.visible = pstate == P.KICK
	if not leg.visible:
		return
	var u := _pt
	# Bacak kalçadan (kameranın altı) öne-aşağı açılır: ayak rakibin karnı hizasında, görüşün alt yarısında kalır
	var rest := Vector3(0.12, -0.55, 0.15)
	var chamber := Vector3(0.11, -0.5, 0.12)
	var out := Vector3(0.07, -0.58, -0.08)
	if u < K_WIND:
		var a := smoothstep(0.0, K_WIND, u)
		leg.rotation_degrees.x = lerpf(5.0, -28.0, a)
		leg.position = rest.lerp(chamber, a)
	elif u < K_WIND + 0.06:
		var b := (u - K_WIND) / 0.06
		leg.rotation_degrees.x = lerpf(-28.0, 96.0, b * b)
		leg.position = chamber.lerp(out, b)
	elif u < 0.3:
		leg.rotation_degrees.x = 96.0
		leg.position = out
	else:
		var c := smoothstep(0.3, K_TOTAL, u)
		leg.rotation_degrees.x = lerpf(96.0, 5.0, c)
		leg.position = out.lerp(rest, c)


# ================================================================ HUD

## Koyu kenarlı yay: açık gökte de gece de okunur
func _yay(c: Vector2, r: float, a0: float, a1: float, col: Color, kal: float) -> void:
	draw_arc(c, r, a0, a1, 24, Color(0.05, 0.03, 0.02, 0.6 * col.a), kal + 4.0, true)
	draw_arc(c, r, a0, a1, 24, col, kal, true)


## Can / dayanıklılık çubuğu: koyu oluk, inen pay bir an soluk kalır, üstte ince ışık
func _cubuk(r: Rect2, oran: float, iz: float, renk: Color, kenar := G.PIRINC) -> void:
	var yari := int(r.size.y * 0.5)
	var k := G.kutu(Color(0.07, 0.05, 0.04, 0.8), kenar.darkened(0.15), yari + 3, 2)
	k.shadow_color = Color(0, 0, 0, 0.35)
	k.shadow_size = 5
	draw_style_box(k, r.grow(4))
	if iz > oran + 0.004:
		draw_style_box(G.kutu(Color("f0d8a8"), Color(0, 0, 0, 0), yari, 0), Rect2(r.position, Vector2(maxf(r.size.x * clampf(iz, 0.0, 1.0), r.size.y), r.size.y)))
	if oran > 0.004:
		var d := Rect2(r.position, Vector2(maxf(r.size.x * clampf(oran, 0.0, 1.0), r.size.y), r.size.y))
		draw_style_box(G.kutu(renk, Color(0, 0, 0, 0), yari, 0), d)
		draw_line(d.position + Vector2(yari, r.size.y * 0.28), Vector2(d.end.x - yari, d.position.y + r.size.y * 0.28), Color(1, 1, 1, 0.22), maxf(1.5, r.size.y * 0.16))


func _draw() -> void:
	if not active:
		return
	var vs := size
	var c := vs * 0.5
	var font := get_theme_default_font()
	# Yön okları: oyuncunun nişanı (beyaz), hedefin muhafızı (mavi yay), gelen saldırı (kırmızı, dolarak)
	var inc := -1
	var prog := 0.0
	# Karşıda görünen rakip yokken ne çubuk ne ok; orta yazılar (BİTİRDİN) sürüyorsa göstergeler onlarla birlikte parlamaz
	var yazi := _msg_t > 0.0 or _flash > 0.0
	var goster := arayuz > (0.5 if yazi else 0.0)
	modulate.a = 1.0 if yazi or not goster else arayuz
	if target and target.state == Duelist.St.WINDUP and target.target == player:
		inc = target.dir
		prog = target.windup_progress()
	for d in (3 if goster else 0):
		var ang: float = [PI, 0.0, -PI * 0.5][d]
		var dv := Vector2(cos(ang), sin(ang))
		var p := c + dv * 96.0
		var col := Color(1, 1, 1, 0.28)
		if d == aim:
			col = Color("fff3d6") if not blocking else Color("9fe0ff")
		if d == inc:
			col = Color("ff3a2a").lerp(Color("ffd070"), 1.0 if _pencerede else 0.0)
		_chevron(p, ang, 30.0 + (10.0 if d == aim else 0.0) + (8.0 * _parilti if d == inc else 0.0), col, d == inc or d == aim)
		if d == inc:
			_yay(c, 128.0, ang - 0.45, ang - 0.45 + 0.9 * prog, col, 7.0)
			# Kapanan halka: oka tam oturduğu an darbe iner; altına döndüğünde kalkan kalkarsa karşılama
			_yay(p, lerpf(74.0, 25.0, prog), 0.0, TAU, Color(col, 0.35 + 0.6 * prog), 5.0 if _pencerede else 2.5)
			# Kol havadayken tekme yere serer (talimde öğretilir): menzildeyse ve tekme hazırsa okun dışında tekme tuşu
			if tekme_ipucu and _kick_cd <= 0.0 and stamina >= KICK_COST and pstate == P.IDLE \
					and target.global_position.distance_to(player.global_position) < KICK_REACH:
				G.tus(self, font, c + dv * 176.0, GameState.pad_text("F"), 0.35 + 0.25 * sin(_now * 12.0))
		if target and target.alive() and d == target.guard and target.state in [Duelist.St.IDLE, Duelist.St.RECOVER]:
			_yay(c, 70.0, ang - 0.42, ang + 0.42, Color("6fa8ff"), 6.0)
	# Karşılama anı: rakibin çeliğinde parıltı
	if _parilti > 0.0 and target and is_instance_valid(target.sword) and target.sword.is_inside_tree():
		var kc := target.sword.global_transform * Vector3(0, 0.55, 0)
		if not player.camera.is_position_behind(kc):
			var ke := player.camera.unproject_position(kc)
			var kr := 34.0 * sin(_parilti * PI)
			for w: Array in [[1.0, Color(1.0, 0.85, 0.5, 0.55)], [0.55, Color(1, 1, 0.94, 0.95)]]:
				var u: float = kr * w[0]
				draw_colored_polygon(PackedVector2Array([ke + Vector2(0, -u - 1.0), ke + Vector2(u * 0.13 + 0.5, 0), ke + Vector2(0, u + 1.0), ke + Vector2(-u * 0.13 - 0.5, 0)]), w[1])
				draw_colored_polygon(PackedVector2Array([ke + Vector2(-u - 1.0, 0), ke + Vector2(0, u * 0.13 + 0.5), ke + Vector2(u + 1.0, 0), ke + Vector2(0, -u * 0.13 - 0.5)]), w[1])
	# İsabet imi: dört kısa çizgi dışa açılır
	if _isabet > 0.0:
		for k in 4:
			var iv := Vector2.from_angle(PI * 0.25 + k * PI * 0.5)
			var i0 := 12.0 + 12.0 * (1.0 - _isabet)
			draw_line(c + iv * i0, c + iv * (i0 + 12.0), Color(0, 0, 0, 0.5 * _isabet), 6.0, true)
			draw_line(c + iv * i0, c + iv * (i0 + 12.0), Color(_isabet_col, _isabet), 3.0, true)
	# Alt düzen: altyazı açıkken çubuklar onun üstüne çıkar, tuş ipuçları susar (söz bitince döner); orta yazılar ikisine de
	# binmez. Çubuklar konuşanın portresinin, "KARŞILADIN!" ve bitirici istemi altyazının üstüne biniyordu.
	var taban := vs.y
	var h := _hud()
	var soz: bool = h != null and h._sub_box != null and h._sub_box.visible
	if soz:
		taban = minf(vs.y, h._sub_box.get_global_rect().position.y + 38.0)
	var hy := vs.y - 108.0
	var orta_kay := maxf(0.0, c.y + 237.0 - ((taban - 38.0) if soz else (hy - 38.0)))
	# Can ve dayanıklılık (sol alt)
	var az := hp < 30.0
	if goster:
		_cubuk(Rect2(Vector2(40, taban - 90), Vector2(300, 16)), hp / 100.0, _hp_iz / 100.0, Color("d83a2a").lerp(Color("ff7a5a"), (0.5 + 0.5 * sin(_now * 7.0)) if az else 0.0))
		var bitik := _yorgun > 0.0 and fmod(_yorgun, 0.2) > 0.1
		_cubuk(Rect2(Vector2(40, taban - 62), Vector2(300, 9)), stamina / 100.0, 0.0, Color("e0c040") if _guard_broken <= 0.0 else Color("806020"), Color("ff7a5a") if bitik else G.PIRINC)
	# Hedefin canı (üst orta)
	if goster and target and target.alive():
		var tb := Rect2(Vector2(c.x - 200, 60), Vector2(400, 12))
		_cubuk(tb, target.hp / target.max_hp, _hedef_iz / target.max_hp, Color("d83a2a"))
		G.yazi(self, font, tb.position + Vector2(0, -11), tr(target.name_key), 18, Color("f2e6c9"), 240.0, HORIZONTAL_ALIGNMENT_LEFT)
		if target.state in [Duelist.St.STAGGER, Duelist.St.DOWN]:
			G.yazi(self, font, tb.position + Vector2(200, -11), tr("UI_DUEL_OPEN"), 18, Color("ffd070"), 200.0, HORIZONTAL_ALIGNMENT_RIGHT)
			if _finish_ready():
				_finish_prompt(c + Vector2(0, 205.0 - orta_kay), font)
	# Görüş dışından gelen saldırı: ekran kenarında kırmızı ok (arkadan, yandan)
	var cam := player.camera
	for e in alive_enemies():
		if e == target or e.state != Duelist.St.WINDUP or e.target != player:
			continue
		var to := e.global_position - cam.global_position
		var local := cam.global_transform.basis.inverse() * to
		if -local.z > to.length() * 0.6:
			continue          # önde, görünüyor
		var ang := atan2(local.z, local.x)
		var dv := Vector2(cos(ang), sin(ang))
		var edge_p := c + dv * minf(c.x, c.y) * 0.85
		var pulse := 0.6 + 0.4 * sin(_now * 18.0)
		_chevron(edge_p, ang, 40.0, Color(1.0, 0.23, 0.16, pulse), true)
	# Karşıda kimse yok: yaklaşan rakip kadrajın dışındaysa hangi yandan geldiğini soluk bir ok söyler
	if not goster and not killcam:
		var y := _yaklasan()
		if y and y.state != Duelist.St.WINDUP and not _kadrajda(y.global_position + Vector3(0, 1.2, 0), 0.7):
			var yl := cam.global_basis.inverse() * (y.global_position + Vector3(0, 1.2, 0) - cam.global_position)
			var ya := atan2(yl.z, yl.x)
			_chevron(c + Vector2(cos(ya), sin(ya)) * minf(c.x, c.y) * 0.85, ya, 30.0, Color(1.0, 0.82, 0.5, 0.4 + 0.25 * sin(_now * 5.0)), true)
	if isaret != Vector3.INF and not killcam:
		var ml := cam.global_basis.inverse() * (isaret - cam.global_position)
		var ma := atan2(ml.z, ml.x)
		_chevron(c + Vector2(cos(ma), sin(ma)) * minf(c.x, c.y) * 0.85, ma, 26.0, Color(0.49, 0.78, 1.0, 0.45 + 0.2 * sin(_now * 4.0)), true)
	if _msg_t > 0.0:
		# Yazı küçükten zıplayarak gelir, sönerken hafifçe yükselir
		var zip := clampf((0.9 - _msg_t) / 0.1, 0.0, 1.0)
		G.yazi_zemin(self, font, c + Vector2(-260, 146.0 - orta_kay - 10.0 * clampf(1.0 - _msg_t * 2.0, 0.0, 1.0)), _msg, int(lerpf(34.0, 27.0, zip)), Color(_msg_col, clampf(_msg_t * 2.0, 0.0, 1.0)), 520.0)
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(_flash_col, _flash * (0.18 if _flash_col != Color("ff3a2a") else 0.09)))      # hasarda kenar zaten kızarıyor (Fx.edge); orta yer görünür kalsın
	if goster and not soz and _ipucu_a > 0.01:
		_ipuclari(font, Vector2(40, vs.y - 122.0))


## Tuş ipuçları: tek sıra kapak (eskiden üst üste iki uzun cümleydi). Dövüşün ilk 25 saniyesinde ve oyuncu 5 saniyedir hiçbir şey
## yapmıyorsa görünür; metinler aynı iki anahtardan gelir ("tuş: iş (açıklama) · …"), açıklama ayraçları ekrana yazılmaz.
var _ipucu_a := 0.0
var _son_eylem := 0.0


func _ipuclari(font: Font, at: Vector2) -> void:
	var l: Array = []
	var en := 0.0
	var yazi := tr("UI_DUEL_HINT") + " · " + tr("UI_DUEL_HINT2")
	if atilma_acik and not GameState.stats.has("kacinma_ogrenildi"):      # bir kez boşa çıkarana dek
		yazi += " · " + tr("UI_KACIN_DUEL")
	for s in yazi.split(" · "):
		var i := s.find(": ")
		if i <= 0 or i > 18:      # "Sersemleyen ya da yerdeki rakibe E: bitir" sırası gelince kendi istemiyle çıkar
			continue
		var tk := GameState.pad_text(s.substr(0, i))
		var ne := s.substr(i + 2).get_slice(" (", 0)
		var kw := maxf(28.0, font.get_string_size(tk, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0)
		var w := kw + 8.0 + font.get_string_size(ne, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		l.append([tk, ne, kw, w, _ipucu_a * (0.45 if s.begins_with("F") and _kick_cd > 0.0 else 1.0)])
		en += w + (20.0 if l.size() > 1 else 0.0)
	# Uzun dilde (İngilizce) sıra küçük haritanın altına giriyordu: sığmıyorsa bütün sıra o kadar küçülür
	var hd := _hud()
	if hd != null and hd.minimap != null and hd.minimap.visible:
		var olcek := clampf((hd.minimap.position.x - 10.0 - at.x + 8.0) / (en + 18.0), 0.75, 1.0)
		draw_set_transform(at * (1.0 - olcek), 0.0, Vector2.ONE * olcek)
	# Koyu zemin: kalkan ya da açık renk toprak arkasında da okunsun
	draw_style_box(G.kutu(Color(0.05, 0.04, 0.03, 0.62 * _ipucu_a), Color(0, 0, 0, 0), 9, 0), Rect2(at.x - 8.0, at.y - 20.0, en + 18.0, 40))
	var x := at.x
	for o: Array in l:
		var a: float = o[4]
		draw_style_box(G.kutu(Color(0.09, 0.06, 0.04, 0.88 * a), Color(G.PIRINC, a), 7, 2), Rect2(x, at.y - 14.0, o[2], 28))
		draw_string(font, Vector2(x, at.y + 5.5), o[0], HORIZONTAL_ALIGNMENT_CENTER, o[2], 15, Color(G.KREM, a))
		draw_string(font, Vector2(x + float(o[2]) + 8.0, at.y + 6.0), o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(G.KREM, a))
		x += float(o[3]) + 20.0
	draw_set_transform(Vector2.ZERO)


func _sade(on: bool) -> void:
	var h := _hud()
	if h:
		h.dovus = on


## Bitirici istemi: koyu kutu, içinde tuş kapağı (E) ve gelecek hamlenin adı; nabız gibi parlar (gözden kaçmasın).
## Eskiden düz bir yazıydı ve "TEKME!" yazısının üstüne biniyordu.
func _finish_prompt(at: Vector2, font: Font) -> void:
	var name := tr("UI_DUEL_FINISH_HINT") % tr("UI_FIN_" + finish_kind().to_upper())
	var key := "Y" if GameState.pad else name.substr(0, 1)      # kolda bitirici Y'dedir (sword_finish)
	var rest := name.substr(1).strip_edges().trim_prefix(":").strip_edges()
	var fs := 22
	var w := font.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 70.0
	var r := Rect2(at - Vector2(w * 0.5, 22.0), Vector2(w, 44.0))
	var pulse := 0.75 + 0.25 * sin(_now * 9.0)
	var kg := G.kutu(Color(0.07, 0.05, 0.035, 0.86), Color(1.0, 0.82, 0.44, pulse), 10, 2)
	kg.shadow_color = Color(1.0, 0.7, 0.3, 0.25 * pulse)
	kg.shadow_size = 9
	draw_style_box(kg, r)
	G.tus(self, font, r.position + Vector2(25, 22), key, 0.45 * pulse)
	draw_string(font, r.position + Vector2(50, 30), rest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("ffd070"))


func _chevron(p: Vector2, ang: float, s: float, col: Color, filled: bool) -> void:
	var dv := Vector2(cos(ang), sin(ang))
	var nv := Vector2(-dv.y, dv.x)
	var tip := p + dv * s * 0.6
	var a := p - dv * s * 0.4 + nv * s * 0.6
	var b := p - dv * s * 0.4 - nv * s * 0.6
	draw_polyline(PackedVector2Array([a, tip, b, a]) if filled else PackedVector2Array([a, tip, b]), Color(0.05, 0.03, 0.02, 0.6 * col.a), 8.0, true)
	if filled:
		draw_colored_polygon(PackedVector2Array([tip, a, b]), col)
	else:
		draw_polyline(PackedVector2Array([a, tip, b]), col, 4.0, true)


# ================================================================ bitirici (öldürme kamerası)

func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.001 else -player.global_transform.basis.z


## Oyun zamanıyla bekler; düello biterse hemen döner (kamera hiç takılı kalmaz).
func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec and active and is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree():
			return      # beklerken sahne değişti (fragman kesmesi, bölüm sonu): get_tree() boş
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()


func _hud() -> Hud:
	return get_tree().get_first_node_in_group("hud") as Hud if is_inside_tree() else null


func _run_finisher(kind: String, e: Duelist) -> void:
	pstate = P.FINISH
	_pt = 0.0
	killcam = true
	_fin_e = e
	e.finishing = true
	e._kb = Vector3.ZERO
	_fin_was_frozen = player.frozen
	player.frozen = true
	var dir := _flat(e.global_position - player.global_position)
	player.face(e.global_position + Vector3(0, 1.1, 0))
	var third := _killcam_begin(e, dir)
	if GameState.autotest:
		print("FINISHER kind=%s cam=%s" % [kind, "third" if third else "first"])
	Audio.duck(-10.0, 1.4)
	Fx.slowmo(0.6, 0.3, 0.15)
	match kind:
		"thrust":
			await _fin_thrust(e, dir, third)
		"slash":
			await _fin_slash(e, dir, third, aim)
		"bash":
			await _fin_bash(e, dir, third)
		_:
			await _fin_ground(e, dir, third)
	await _wait(0.5)
	# Düello bu arada bitse de rakip ölü ve yerde olur (talim rakibi yerde yatar, sonra kalkar)
	if is_instance_valid(e):
		if e.practice:
			if e.state != Duelist.St.DOWN:
				e.knock_down(_flat(e.global_position - player.global_position) * 2.0)
			e._t = minf(e._t, 0.5)
			# Kalkana dek yeniden bitirilmez (yerde yatana E'ye art arda basınca bitirici durmadan tekrarlanıyordu)
			e.set_meta("fin_cool", true)
		else:
			if e.alive():
				e.kill()
			if e._final_clip in ["", "?"]:
				e.collapse("Death01", 0.9, 1.4)
		e.finishing = false
	_end_killcam()
	_say_msg(tr("UI_DUEL_FINISH_PRACTICE" if is_instance_valid(e) and e.practice else "UI_DUEL_FINISH"), Color("ffd070"))
	finished_move.emit(kind, e)


## Bitiricinin ölümcül anı: gerçek rakip ölür; talim rakibi (tahta kılıç) ölmez, yalnız darbeyi yer
func _fin_kill(e: Duelist) -> void:
	if not e.practice:
		e.kill()


## Bitiricinin sonunda yığılma: gerçek rakip ölüm klibiyle yere; talim rakibi sırtüstü serilir (yatar, kalkar)
func _fin_collapse(e: Duelist, clip: String, from: float, speed: float) -> void:
	if not e.practice:
		e.collapse(clip, from, speed)
	elif e.state != Duelist.St.DOWN:
		e.knock_down(e._kb.limit_length(2.5) if e._kb.length() > 0.1 else _flat(e.global_position - player.global_position) * 2.0)


## Öldürme kamerası: dövüşün yanından (açık olan yandan), göğüs hizasında, darbeye doğru yavaşça yaklaşan kamera;
## oyuncunun ikizi görünür. Yer darsa ya da fx ayarı kapalıysa false (birinci şahıs bitirici).
func _killcam_begin(e: Duelist, dir: Vector3) -> bool:
	if float(GameState.settings.get("fx", 1.0)) <= 0.0 or _double == null or not is_instance_valid(_double):
		return false
	var a := player.global_position
	var b := e.global_position
	var mid := (a + b) * 0.5 + Vector3(0, 1.05, 0)
	var side := dir.cross(Vector3.UP).normalized()
	var best := Vector3.ZERO
	var best_c := 0.0
	var best_score := -INF
	for c: Vector3 in [(side - dir * 0.35).normalized(), (-side - dir * 0.35).normalized(), side, -side,
			(side - dir).normalized(), (-side - dir).normalized(), (side + dir * 0.35).normalized(), (-side + dir * 0.35).normalized()]:
		var cl := _clearance(mid + Vector3(0, 0.25, 0), c, 3.3)
		if cl < 1.8:
			continue
		var p := mid + c * minf(cl - 0.4, 2.9) + Vector3(0, 0.3, 0)
		var aim_at := b + Vector3(0, 1.1, 0)
		if _clearance(p, (aim_at - p).normalized(), p.distance_to(aim_at)) < p.distance_to(aim_at) - 0.3:
			continue          # rakip kameradan görünmüyor (sütun, sandık)
		if not _kadraj_acik(p, a, b) or not _kadraj_acik(p - c * 0.4 - Vector3(0, 0.1, 0), a, b):
			continue          # mazgal deliğinden, köşe ardından: kadrajın çoğu taş
		# Kamerayla hamle arasında duran ya da kameranın dibindeki kişiler (öbür rakipler, talimde hoca, seyirciler):
		# az olan açı seçilir (41o'da hocanın kırmızı kaftanı kadrajın yarısını kapatıyordu)
		var occ := _occluders(p, [aim_at, a + Vector3(0, 1.1, 0)], e).size()
		# İnce dekor (talim halkasının kazığı, ipi) da sayılır: kamera kazığın dibine düşünce tepesi köşeyi, ipi kadrajı
		# çaprazlama kesiyordu; yine de düşerse gizlenir (aşağıda)
		var fen := _fence_hits(p, [aim_at, a + Vector3(0, 1.1, 0)]).size()
		var score := cl - occ * 1.5 - fen * 0.9
		if score <= best_score:
			continue
		best_score = score
		best_c = cl
		best = c
	if best_c < 1.8:
		return false
	var dist := minf(best_c - 0.4, 2.9)
	# Seçilen açıda yine de araya giren kişi kamera süresince gizlenir (bitince geri gelir)
	_fin_hidden.clear()
	var cp0 := mid + best * dist + Vector3(0, 0.3, 0)
	for cp: Vector3 in [cp0, cp0 - best * 0.4 - Vector3(0, 0.1, 0)]:
		for q in _occluders(cp, [b + Vector3(0, 1.1, 0), a + Vector3(0, 1.1, 0)], e) + _fence_hits(cp, [b + Vector3(0, 1.1, 0), a + Vector3(0, 1.1, 0)]):
			if q.visible:
				q.visible = false
				_fin_hidden.append(q)
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.05
	player.get_parent().add_child(cam)
	var p0 := mid + best * dist + Vector3(0, 0.3, 0)
	cam.global_position = p0
	cam.look_at(mid - Vector3(0, 0.15, 0), Vector3.UP)
	var tw := cam.create_tween()
	tw.tween_property(cam, "global_position", p0 - best * 0.4 - Vector3(0, 0.1, 0), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	cam.make_current()
	_fin_cam = cam
	var hud := _hud()
	if hud:
		_fin_hud_cine = hud.cinematic
		hud.set_cinematic(true)
		hud.bitirici = true
	visible = false
	if sword_pivot:
		sword_pivot.visible = false
	if shield_pivot:
		shield_pivot.visible = false
	_double.process_mode = Node.PROCESS_MODE_INHERIT
	_double.global_position = Vector3(a.x, _ground_at(a, a.y), a.z)
	# Oyuncunun kapsülü bir basamağın kenarına değerken ikizin gövdesi basamağın içinde kalabiliyordu: en yakın açık yere
	if Unclip.in_solid(_double, _double.global_position):
		for r: float in [0.15, 0.3, 0.45]:
			var moved := false
			for k in 8:
				var c := a + Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * r
				c.y = _ground_at(c, a.y)
				if not Unclip.in_solid(_double, c):
					_double.global_position = c
					moved = true
					break
			if moved:
				break
	_double.rotation = Vector3(0, atan2(dir.x, dir.z), 0)
	_double.visible = true
	_double_anim.fade = 0.0
	_double_anim.play("Sword_Idle")
	return true


## Bitirici kamerası p'den iki dövüşçüyü gerçekten görüyor mu. Aday yön tek ince ışınla seçiliyordu: ışın mazgal açıklığından
## dışarı çıkınca en açık yön o sayılıyor, kamera surun dışına düşüp delikten bakıyordu (26o: kadrajın %85'i taş).
##   1) dövüşçülerin diz, göğüs, baş hizası ve yarım metre iki yanı: üçte birinden çoğu kapalıysa olmaz
##   2) kadraja yayılan 5 x 3 ışın: dörtte birinden çoğu dövüşten çok önce katıya çarpıyorsa olmaz (yakındaki duvar, diş)
func _kadraj_acik(p: Vector3, a: Vector3, b: Vector3) -> bool:
	var orta := (a + b) * 0.5 + Vector3(0, 0.9, 0)
	var ileri := (orta - p).normalized()
	var sag := ileri.cross(Vector3.UP).normalized()
	var kapali := 0
	for t: Vector3 in [a, b]:
		for h: float in [0.4, 1.1, 1.6]:
			for s: float in [-0.5, 0.0, 0.5]:
				kapali += int(not _hat_acik(t + Vector3(0, h, 0) + sag * s, p))
	if kapali > 6:
		return false
	var ust := sag.cross(ileri)
	var uz := p.distance_to(orta)
	kapali = 0
	for x: float in [-0.75, -0.38, 0.0, 0.38, 0.75]:
		for y: float in [-0.25, 0.08, 0.4]:
			kapali += int(not _hat_acik(p + (ileri + sag * x + ust * y).normalized() * uz * 0.7, p))
	return kapali <= 3


var _fin_hidden: Array[Node3D] = []
const FIN_DIP := 1.3      # merceğin dibi (m)
var _occ_t := 0.0


## Kamera süresince araya sonradan girenler de gizlenir (talimde hoca yerine yürürken kadrajın yarısını kapatıyordu);
## 0,1 sn'de bir, kameranın o anki yerinden bakılır.
func _killcam_occlusion(delta: float) -> void:
	_occ_t -= delta
	if _occ_t > 0.0 or _fin_cam == null or not is_instance_valid(_fin_cam) or _double == null or not is_instance_valid(_double):
		return
	_occ_t = 0.1
	var looks := [_double.global_position + Vector3(0, 1.1, 0)]
	if _fin_e and is_instance_valid(_fin_e):
		looks.push_front(_fin_e.global_position + Vector3(0, 1.1, 0))
	var cp := _fin_cam.global_position
	for q in _occluders(cp, looks, _fin_e) + _fence_hits(cp, looks):
		# Çekim sürerken yalnız merceğin dibine giren kişi gizlenir; arkadan ya da aradan geçen geçer (14 m'ye dek çizgiye
		# giren her asker gözün önünde siliniyordu: "askerler saliselik yok oluyor")
		if not q.has_meta("seg_a") and (q.global_position + Vector3(0, 1.0, 0)).distance_to(cp) > FIN_DIP:
			continue
		if q.visible:
			q.visible = false
			_fin_hidden.append(q)


## Öldürme kamerasının önünü kesenler (hedefin kendisi ve oyuncunun ikizi hariç görünür kişiler): kameranın 1,1 m
## yakınındaki; kameranın önünde (görüş konisinde) 2,6 m'den yakın duran; ya da kameradan hamleye (hedefe, ikize) uzanan
## çizgiye bel, göğüs ya da baş hizasında 0,75 m'den yakın olan. Eskiden yalnız göğüs noktası ölçülüyordu: kameranın
## dibindeki talim izleyicisi kadrajın yarısını kapatıyordu.
func _occluders(cam_p: Vector3, looks: Array, e: Duelist) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var fwd := ((looks[0] as Vector3) - cam_p).normalized()
	for n in get_tree().get_nodes_in_group("persons"):
		var q := n as Node3D
		if q == null or not q.is_visible_in_tree() or q == _double or (e and q == e.body):
			continue
		var c := q.global_position + Vector3(0, 1.0, 0)
		var dcam := c.distance_to(cam_p)
		if dcam > 14.0:
			continue
		var hit := dcam < 1.1 or (dcam < 2.6 and (c - cam_p).normalized().dot(fwd) > 0.35)
		if not hit:
			for t: Vector3 in looks:
				for hy: float in [0.5, 1.1, 1.6]:
					var cc := q.global_position + Vector3(0, hy, 0)
					if cc.distance_to(t) > 0.6 and Geometry3D.get_closest_point_to_segment(cc, cam_p, t).distance_to(cc) < 0.75:
						hit = true
						break
				if hit:
					break
		if hit:
			out.append(q)
	return out


## İnce, çarpışmasız dekor ("cam_fence": talim halkasının kazıkları ve ipi; uçları seg_a / seg_b, ebeveyn uzayında):
## kameraya 0,9 m'den yakın olan ya da görüş konisinde hamleyle (hedef, ikiz) aynı derinlikte ya da önde kalan
## parçalar (dövüş halkanın kenarındayken ip dövüşenlerin arasından geçiyordu). Parça 15 cm arayla
## örneklenir. Yalnız kamera–hamle çizgisine bakmak yetmiyordu: ip kadrajın altını çaprazlama kesiyor, yerdeki rakibe
## saplamada kazık tam önde duruyordu (çizgi kazığın tepesinin üstünden geçtiği için sayılmıyordu).
func _fence_hits(cam_p: Vector3, looks: Array) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var mid := Vector3.ZERO
	var near := INF
	for t: Vector3 in looks:
		mid += t / looks.size()
		near = minf(near, cam_p.distance_to(t))
	var fwd := (mid - cam_p).normalized()
	for n in get_tree().get_nodes_in_group("cam_fence"):
		var q := n as Node3D
		if q == null or not q.is_visible_in_tree() or not q.has_meta("seg_a"):
			continue
		var par := q.get_parent() as Node3D
		var xf := par.global_transform if par else Transform3D.IDENTITY
		var sa: Vector3 = xf * (q.get_meta("seg_a") as Vector3)
		var sb: Vector3 = xf * (q.get_meta("seg_b") as Vector3)
		var steps := maxi(1, ceili(sa.distance_to(sb) / 0.15))
		for i in steps + 1:
			var sp := sa.lerp(sb, float(i) / steps)
			var d := sp - cam_p
			var dl := d.length()
			# Kadrajın içinde (yatayda ~39°, düşeyde yakın) ve hamleden önde
			if dl < 0.9 or (dl < near + 0.5 and d.normalized().dot(fwd) > 0.78):
				out.append(q)
				break
	return out


func _clearance(from: Vector3, d: Vector3, max_d: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + d * max_d, 1)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return from.distance_to(hit["position"]) if hit else max_d


func _ground_at(p: Vector3, fallback: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p + Vector3(0, -3.0, 0), 1)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return (hit["position"] as Vector3).y if hit and (hit["normal"] as Vector3).y > 0.5 else fallback


func _end_killcam() -> void:
	if not killcam:
		return
	killcam = false
	if _hud():
		_hud().bitirici = false
	var pl_ok := player != null and is_instance_valid(player)
	if _fin_cam and is_instance_valid(_fin_cam):
		# Kamerayı yalnız hâlâ bizimkiyse geri ver (bölüm bu arada kendi kamerasına geçtiyse dokunma)
		if pl_ok and get_viewport().get_camera_3d() == _fin_cam:
			player.camera.make_current()
		_fin_cam.queue_free()
		var hud := _hud()
		if hud:
			hud.set_cinematic(_fin_hud_cine)
	_fin_cam = null
	for q in _fin_hidden:
		if is_instance_valid(q):
			q.visible = true
	_fin_hidden.clear()
	if _double and is_instance_valid(_double):
		if _double.visible and pl_ok:
			# Oyuncu, ikizinin bitirdiği yerde kalır (duvarı dinleyerek)
			var d := _double.global_position - player.global_position
			d.y = 0.0
			if d.length() > 0.05:
				player.move_and_collide(d.limit_length(1.8))
		_double.visible = false
		_double.process_mode = Node.PROCESS_MODE_DISABLED
	if pl_ok:
		player.frozen = _fin_was_frozen
		if is_instance_valid(_fin_e):
			# Cesede doğru, ama dik aşağı değil: ceset görüşün altında, ufuk ortada (bakış hep ~20° aşağıda)
			var to := _flat(_fin_e.global_position - player.global_position)
			player.face(player.global_position + to * 2.6 + Vector3(0, 0.6, 0))
	if sword_pivot:
		sword_pivot.visible = true
	if shield_pivot:
		shield_pivot.visible = true
	_fin_pose = ""
	_fin_lock = _now + 0.35
	if pstate == P.FINISH:
		pstate = P.RECOVER
		_pt = 0.0
	visible = active
	_fin_e = null


func _exit_tree() -> void:
	if active:
		_sade(false)
	_end_killcam()
	_reset_kick()
	if _double and is_instance_valid(_double):
		_double.queue_free()


## Oyuncunun üçüncü şahıs ikizi (fotoğraf/aynadaki model): kılıç sağ ön kolda, kalkan sol ön kolda, LimbAnim ile.
## Düello başında bir kez kurulur ve gizli bekler (bitirici anında takılma olmasın).
func _make_double() -> void:
	if _double and is_instance_valid(_double):
		return
	if not player.has_method("_me_person") or player.get_parent() == null:
		return
	var me: Person = player._me_person()
	for k in ["no_talk", "no_chat", "no_yield", "no_block"]:
		me.set_meta(k, true)
	# Bitiricide oyuncunun yerine görünen ikiz: kılıç rakibin gövdesine girerken ona sokulur (bitiricinin kurgusu);
	# kalabalık denetimi oyuncunun kendisini saymadığı gibi ikizini de saymaz
	me.set_meta("no_audit", true)
	me.visible = false
	player.get_parent().add_child(me)
	if me.rig == null:
		me.queue_free()
		return
	me.rig.lock = 1
	var kb := Blades.bilgi(blade)
	var kus := Blades.kusan(me.rig, blade, true, kb["kalkan_renk"])
	var mount: Node3D = kus["bag"]
	var sw: Node3D = kus["kilic"]
	if wooden:
		TrainingYard.woodify(sw)
	_double_anim = LimbAnim.new()
	me.add_child(_double_anim)
	_double_anim.bind(me.rig)
	_double_anim.ground_mode = 1
	_double_anim.kilic = mount      # namlu kendi gövdesinden geçmez (rakiplerdeki gibi)
	_double_anim.play("Sword_Idle")
	_double = me
	# 0.99.137 (sahibi: "eskiler de var arada"; bitirici karesinde Tolga eski bebekti): GDeri modeli kişinin ilk
	# _process'inde kurulur; ikiz hemen durdurulursa model hiç kurulmuyordu. Gizli ikiz birkaç kare işler (model ve
	# eşya modelleri kurulsun), sonra bekler. Kılıç ve kalkan da gerçek model (birinci şahıstakilerle aynı).
	if GModel.acik():
		# Model rakiplerdekiyle aynı yoldan; el kabzaya uydurulduğu yerden tutar
		if not wooden:
			Kavrama.model_tak(sw, kb["tutus"])
		Kavrama.model_tak(kus["kalkan"], kb["kalkan"])
		get_tree().create_timer(0.25, false).timeout.connect(func():
			if is_instance_valid(me) and not me.visible:
				me.process_mode = Node.PROCESS_MODE_DISABLED)
	else:
		me.process_mode = Node.PROCESS_MODE_DISABLED


func _double_to(p: Vector3, sec: float) -> void:
	if _double == null or not _double.visible:
		return
	p.y = _ground_at(p, _double.global_position.y)
	_double.create_tween().tween_property(_double, "global_position", p, sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Birinci şahısta bitiricide oyuncu öne atılır (duvarı dinleyerek).
func _fp_lunge(v: Vector3) -> void:
	if player.move_and_collide(v, true) == null:
		player.global_position += v


## Kılıç vuruşu (saldırı klibi) darbe anı ikizin klibinde `lead` sn sonra gelsin
func _double_strike(clip: String, lead: float, speed := 1.0) -> void:
	if _double_anim == null or not _double.visible:
		return
	_double_anim.fade = 0.08
	_double_anim.play(clip, speed, false, maxf(0.0, LimbAnim.hit_time(clip) - lead * speed))


## Öldürme kamerasında kısa sarsıntı (kamera ofsetiyle; oyuncu kamerasına dokunmaz).
func _cam_shake(amount: float) -> void:
	if _fin_cam == null or not is_instance_valid(_fin_cam):
		Fx.trauma(amount)
		return
	var tw := _fin_cam.create_tween()
	for i in 4:
		var k := amount * (1.0 - i / 4.0) * 0.12
		tw.tween_property(_fin_cam, "h_offset", randf_range(-k, k), 0.03)
		tw.parallel().tween_property(_fin_cam, "v_offset", randf_range(-k, k), 0.03)
	tw.tween_property(_fin_cam, "h_offset", 0.0, 0.06)
	tw.parallel().tween_property(_fin_cam, "v_offset", 0.0, 0.06)


## Ölümcül darbe anı: donma, ağır çekim, katmanlı ses (davul + gövde + çelik), koyu kırmızı toon kan, ekran kenarı.
func _impact(e: Duelist, dir: Vector3, at: Vector3, third: bool, heavy := 1.0) -> void:
	Audio.stinger("kill", -9.0)
	Audio.sfx("darbe", -8.5, 0.86)
	Audio.sfx("zirh", -14.5, 0.87)
	Fx.hitstop(0.1 * heavy)
	Fx.slowmo(0.28, 0.55, 0.45)
	Fx.edge(Color(0.4, 0.02, 0.03), 0.3, 0.5)
	if third:
		_cam_shake(0.5 * heavy)
	else:
		Fx.trauma(0.4 * heavy)
		Fx.fov_punch(10.0, 0.5)
	if e.practice:
		Vfx.dust(get_tree().current_scene, at, 0.3)        # tahta kılıç: saman tozu, kan yok
	else:
		blood(get_tree().current_scene as Node3D, at, dir, 1.0)


## Toon kan: koyu kırmızı damlalar (yerçekimiyle düşer) ve kısa bir buğu. Abartısız, oyunun çizgi film diline uygun.
static func blood(parent: Node3D, pos: Vector3, dir: Vector3, size := 1.0) -> void:
	if parent == null:
		return
	# Damla gerçek boyunda (≈1-3 cm) ve yuvarlak: 8 cm'lik altı dilimli küreler havada köşeli top gibi duruyordu
	var drop := Vfx._sphere(0.012 * size, Vfx._mat(Color.WHITE), 10)
	var dp := Vfx._burst(parent, pos, 40, drop, Vfx._grad([Color("9a141c"), Color("6a0c12"), Color(0.3, 0.02, 0.04, 0.0)]),
		0.75, Vector2(1.6, 4.2) * size, 30.0, Vector3(0, -9.0, 0), Vector2(0.5, 1.3), (dir + Vector3(0, 0.45, 0)).normalized())
	var kc := Curve.new()                # damla düşerken incelir, havada asılı boncuk kalmaz
	kc.add_point(Vector2(0.0, 1.0))
	kc.add_point(Vector2(0.6, 0.8))
	kc.add_point(Vector2(1.0, 0.0))
	dp.scale_amount_curve = kc
	var mist := Vfx.puf(0.12 * size, Color(1, 1, 1, 0.8))
	Vfx._burst(parent, pos, 6, mist, Vfx._grad([Color(0.5, 0.05, 0.07, 0.7), Color(0.3, 0.02, 0.04, 0.0)]),
		0.45, Vector2(0.4, 1.2) * size, 55.0, Vector3(0, -0.6, 0), Vector2(0.8, 1.7), dir)


func _chest(e: Duelist) -> Vector3:
	var rb: Node3D = e.body.rig.body if e.body and e.body.rig else null
	return rb.global_transform * Vector3(0, 1.0, 0) if rb else e.global_position + Vector3(0, 1.1, 0)


## Saplama (tekmeyle sendeleyene): öne atılış, kılıç gövdeden geçer; rakip kılıca saplı iki büklüm kalır, kılıç
## çekilince geriye yığılır.
func _fin_thrust(e: Duelist, dir: Vector3, third: bool) -> void:
	if third:
		_double_strike("Sword_Attack", 0.3)
		_double_to(e.global_position - dir * 1.15, 0.3)
	else:
		_fin_pose = "thrust_wind"
	await _wait(0.18)
	if not third:
		_fin_pose = "thrust"
		_fp_lunge(dir * 0.35)
	await _wait(0.12)
	_impact(e, dir, _chest(e), third)
	_fin_kill(e)
	if e.anim:
		e.anim.fade = 0.05
		e.anim.play("Hit_Chest", 0.5, false)
		e.anim.create_tween().tween_property(e.anim, "lean", 0.55, 0.15)
	e._kb = dir * 0.5
	await _wait(0.5)
	# Kılıç çekilir
	if third:
		_double_anim.fade = 0.25
		_double_anim.play("Sword_Idle")
		_double_to(_double.global_position - dir * 0.35, 0.35)
	else:
		_fin_pose = "thrust_wind"
	if is_instance_valid(e):
		if not e.practice:
			blood(get_tree().current_scene as Node3D, _chest(e), -dir, 0.6)
		Audio.sfx("iska", -11.5, 0.90)
		_fin_collapse(e, "Death01", 0.9, 1.3)


## Kesiş (nişan yönünden): yandan boydan boya; rakip darbeyle döner, başı geri savrulur, dizleri bükülüp yığılır.
func _fin_slash(e: Duelist, dir: Vector3, third: bool, d: int) -> void:
	var sgn := 1.0 if d == Duelist.DIR_RIGHT else -1.0
	if third:
		_double_strike("Sword_Regular_A" if d == Duelist.DIR_RIGHT else "Sword_Regular_B", 0.28, 0.8)
		_double_to(e.global_position - dir * 1.35, 0.25)
	else:
		_fin_pose = "slash_wind_r" if sgn > 0.0 else "slash_wind_l"
	await _wait(0.2)
	if not third:
		_fin_pose = "slash_r" if sgn > 0.0 else "slash_l"
	await _wait(0.08)
	var across := dir.cross(Vector3.UP).normalized() * -sgn
	_impact(e, (across + dir * 0.4).normalized(), _chest(e) + Vector3(0, 0.15, 0), third)
	_fin_kill(e)
	if e.anim:
		e.anim.fade = 0.05
		e.anim.play("Hit_Head", 0.7, false)
		e.anim.create_tween().tween_property(e.anim, "lean", 0.25, 0.2)
	e.create_tween().tween_property(e, "rotation:y", e.rotation.y + sgn * 1.1, 0.45).set_ease(Tween.EASE_OUT)
	e._kb = (across * 0.6 + dir * 0.4) * 1.2
	await _wait(0.4)
	if is_instance_valid(e):
		_fin_collapse(e, "Death01", 1.0, 1.35)


## Kabza ve kalkanla yüze vuruş, rakip sırtüstü düşer; yerdeyken aşağı saplama.
func _fin_bash(e: Duelist, dir: Vector3, third: bool) -> void:
	if third:
		_double_anim.fade = 0.06
		_double_anim.play("Melee_Hook", 1.0, false, maxf(0.0, LimbAnim.hit_time("Melee_Hook") - 0.2))
		_double_to(e.global_position - dir * 1.0, 0.2)
	else:
		_fin_pose = "bash_wind"
	await _wait(0.2)
	if not third:
		_fin_pose = "bash"
		_fp_lunge(dir * 0.3)
	# Birinci vuruş: yüze
	Audio.sfx_at("kalkan_darbe", e, -3.5, 0.90)
	Audio.sfx("darbe", -7.0)
	Fx.hitstop(0.06)
	if third:
		_cam_shake(0.4)
	else:
		Fx.trauma(0.35)
	Vfx.dust(get_tree().current_scene, e.global_position + Vector3(0, 1.5, 0) - dir * 0.2, 0.2)
	if e.anim:
		e.anim.fade = 0.05
		e.anim.body_amount = 1.0
		e.anim.play("Hit_Knockback", 1.15, false)
	e._kb = dir * 3.2
	if not e.practice:
		e.drop_weapons(dir)
	await _wait(0.6)
	if not is_instance_valid(e):
		return
	# İkinci vuruş: yerdekine aşağı saplama
	if third:
		_double_strike("Sword_Regular_C", 0.3)
		_double_to(e.global_position - dir * 0.8, 0.25)
	else:
		_fin_pose = "down_wind"
		_fp_lunge(dir * 0.6)
	await _wait(0.3)
	if not third:
		_fin_pose = "down"
	_ground_stab(e, dir, third)


## Yerde yatana: üstüne eğilip aşağı saplama.
func _fin_ground(e: Duelist, dir: Vector3, third: bool) -> void:
	if third:
		_double_strike("Sword_Regular_C", 0.3)
		_double_to(e.global_position - dir * 0.85, 0.28)
	else:
		_fin_pose = "down_wind"
		_fp_lunge(dir * 0.4)
	await _wait(0.3)
	if not third:
		_fin_pose = "down"
	_ground_stab(e, dir, third)


func _ground_stab(e: Duelist, dir: Vector3, third: bool) -> void:
	if not is_instance_valid(e):
		return
	_impact(e, Vector3(0, 1, 0), _chest(e), third, 1.2)
	e._kb = Vector3.ZERO
	_fin_kill(e)
	if e.anim:
		var tw := e.anim.create_tween()
		tw.tween_property(e.anim, "lean", 0.18, 0.06)
		tw.tween_property(e.anim, "lean", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	if e.practice:
		e._t = minf(e._t, 0.5)             # yerde biraz daha yatar
	else:
		e.collapse("Hit_Knockback", 0.0, 1.15)

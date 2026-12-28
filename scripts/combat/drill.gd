class_name Drill
extends Node
## Talim yönetmeni: Bölüm 41o (Osmanlı ordugâhı, Azap Bölükbaşı Turgut) ve 42b (surların içi, Giustiniani ve Leon)
## ortak kılıç derslerini oynatır. Arkadaşın notu: "Ne yapmam gerektiğini anlamadım"; kullanıcı: "biri bize savaşmayı
## öğretsin". Her ders tek bir şeyi öğretir, ekranda ne basılacağı yazar, hoca yanlışı görünce söyler; oyuncu ölmez
## (Duel.god), takılırsa hoca bir süre sonra dersi geçirir (kilitlenme yok).
##   1 yön     kazıktaki saman kukla sopasını (muhafız) yukarıda, solda, sağda tutar: açık yerden vur (A / D / yalnız tık)
##   2 siper   talim arkadaşı yavaş vurur: sağ tık basılı, kalkan (3 darbe)
##   3 karşılama  kırmızı ok dolduğu an sağ tık (2 kez; 8 denemede olmazsa hoca geçirir)
##   4 tekme   hoca önce gösterir (arkadaşın kalkanına tekme). a) kalkan her darbeyi tutar: F ile aç, sendelerken
##             vur. b) kolu kalkmışken (kırmızı ok dolarken) tekme: sırtüstü yere serilir
##   5 bitirici   arkadaşta (tahta kılıç, ölmez; yere serilir, kalkar), öldürme kamerasında baştan sona: saplama
##             (tekme → E), kesiş (karşıla → A/D + E; A/D'siz kabza), yerde saplama (kol kalkınca tekme → yerde E)
##   6 serbest talim   arkadaş gerçekten dövüşür: dört temiz darbe ya da bir bitirici (yedi darbe yersen ya da süre
##             biterse hoca durdurur)
## Kullanıcı (v0.99.13): "tekme atma ve bitiriş animasyonunu iyice öğret".
## Anahtarlar: pre + "_H_…" (hoca), "_P_…" (talim arkadaşı), "_T_…" (Tolga); ekran yazıları UI_DRILL_* (ortak).

signal phase_changed(id: String)

const Uzak := preload("res://scripts/npc/uzak_hedef.gd")
const DIR_KEYS := {Duelist.DIR_TOP: "UI_DRILL_DIR_TOP", Duelist.DIR_LEFT: "UI_DRILL_DIR_LEFT", Duelist.DIR_RIGHT: "UI_DRILL_DIR_RIGHT"}

var scene: Node3D
var hud: Hud
var player: Player
var yard: TrainingYard
var teacher: Person
var teacher_spk := ""
var partner: Duelist
var partner_spk := ""
var kukla: Duelist
var duel: Duel
var blade := "kilij"
var pre := ""
var phase := ""
# Ders sonuçları
var dir_hits := 0
var guard_bumps := 0
var misses := 0
var blocks := 0
var parries := 0
var parry_ok := false
var kick_ok := false
var finisher := ""
var spar_hits := 0
var spar_taken := 0
var spar_won := false
var spar_fin := ""                 # serbest talim bitiriciyle kazanıldıysa hamlesi
var _hit_flag := false
var _bark_t := 0.0
var _t := 0.0


func setup(p_scene: Node3D, p_hud: Hud, p_player: Player, p_yard: TrainingYard, p_pre: String, p_blade: String) -> void:
	scene = p_scene
	hud = p_hud
	player = p_player
	yard = p_yard
	pre = p_pre
	blade = p_blade
	name = "Drill"
	duel = Duel.new()
	duel.god = true
	duel.wooden = true
	_snap_dir = str(GameState.flags.get("drillsnap", ""))
	if _snap_dir != "":
		DirAccess.make_dir_recursive_absolute(_snap_dir)
	hud.add_child(duel)
	duel.swung.connect(_on_swung)
	player.focus_changed.connect(_kilic_odak)
	player.interacted.connect(_kilic_e)


func _process(delta: float) -> void:
	_t += delta
	_bark_t = maxf(0.0, _bark_t - delta)
	_halkada_tut(delta)
	_hoca_yol_ver(delta)
	_ark_canli(delta)
	# Derste tahta kılıç yalnız canını yakar: çubuk kendini toplar (karşılamayı öğrenen dakikalarca bitik çubukla geziyordu)
	if duel and duel.active and phase != "spar" and not duel.link_player and not duel.killcam:
		duel.hp = minf(100.0, duel.hp + 9.0 * delta)
	if _snap_dir != "":
		_snap_watch()


## Canlı çekim (--flag=drillsnap:KLASÖR, otomatik testle): dersin ana anlarında kare alınır (hocanın tekmesi,
## oyuncunun tekmesi, yere serilme, her bitiricinin öldürme kamerası). Oyunda hiçbir şey yapmaz.
var _snap_dir := ""
var _snapped := {}
var _fin_t := -1.0
var _fin_n := 0


func _snap(name: String, delay := 0.0) -> void:
	if _snap_dir == "" or _snapped.has(name):
		return
	_snapped[name] = true
	if delay > 0.0:
		await scene.get_tree().create_timer(delay, false).timeout
	await RenderingServer.frame_post_draw
	scene.get_viewport().get_texture().get_image().save_png(_snap_dir.path_join("%s_%s.png" % [pre, name]))


func _snap_watch() -> void:
	if duel == null:
		return
	Engine.time_scale = 1.0
	if duel.pstate == Duel.P.KICK and duel._pt > 0.17:
		_snap("kick_fp_%s" % phase)
	if phase == "kick" and partner and partner.state == Duelist.St.DOWN:
		_snap("kick_down", 0.25)
	if duel.active and not duel.killcam and duel._finish_ready():
		_snap("fin_hint_%s" % duel.finish_kind())
	if duel.killcam:
		if _fin_t < 0.0:
			_fin_t = 0.0
			_fin_n += 1
		_fin_t += scene.get_process_delta_time()
		for at: float in [0.12, 0.35, 0.6, 0.9, 1.25]:
			if _fin_t >= at:
				_snap("fin%d_%s_%03d" % [_fin_n, duel.last_finisher, int(at * 100)])
	else:
		_fin_t = -1.0


## Anahtar: önek + büyük harfli ek ("h_dir_1" → D41O_H_DIR_1). Ekler kodda küçük harfle yazılır: anahtar denetimi
## (tests/check_keys.py) yarım anahtarı eksik metin saymasın
func _key(k: String) -> String:
	return pre + "_" + k.to_upper()


func _say_h(k: String) -> void:
	await teacher_near()
	await hud.say(teacher_spk, _key("h_" + k))


## Hoca dersi halkanın kenarından (5-9 m) değil, oyuncunun yanına gelip anlatır (sahneleme raporu SAYDIST).
## Düello sürerken yürümez. Ders arası perde kapanınca (place_player) yerine döner.
var _teacher_home := Vector3.INF


func teacher_near() -> void:
	if teacher == null or not is_instance_valid(teacher) or not teacher.is_inside_tree() or duel.active:
		return
	await Stage.settle(teacher)      # yerine dönüyorsa bitsin (iki yürüyüş çekişmesin)
	var to := player.global_position - teacher.global_position
	to.y = 0.0
	if to.length() <= 4.0:
		return
	if _teacher_home == Vector3.INF:
		_teacher_home = teacher.global_position
	await Stage.approach(teacher, player.global_position, 2.2, 2.2)


## Hoca anlatırken oyuncu serbest: yürür, kılıcını, kalkanını dener (ders aralarında donup yarım dakika dinleniyordu).
## Dövüşte tık kılıcındır, sözü geçmez. satirlar: [[konuşan, ek], …]
var _anlatiyor := false

func _anlat(satirlar: Array) -> void:
	if Stage.fast():
		player.frozen = true
		for l: Array in satirlar:
			if l[0] == teacher_spk:
				await _say_h(l[1])
			else:
				await hud.say(l[0], _key(l[1]))
		player.frozen = false
		return
	player.frozen = false
	while _anlatiyor:
		await scene.get_tree().process_frame
	_anlatiyor = true
	if satirlar.any(func(l: Array) -> bool: return l[0] == teacher_spk):
		_hoca_git(_hoca_yeri(true))
	var z: Array = []
	for l: Array in satirlar:
		z.append([l[0], _key(("h_" if l[0] == teacher_spk else "") + String(l[1]))])
	await hud.say_chain(z)
	_anlatiyor = false


## Hamle anlatım sürerken yapıldı: anlatılan iş bitti, kalan anlatım kesilir; arkadaşın ve hocanın tepkisi hemen gelir
## ("Karnıma girdi!" arkadaş çoktan ayağa kalkmışken duyuluyordu)
func _anlatim_bitti(yapildi: bool) -> void:
	if yapildi and _anlatiyor and not Stage.fast():
		hud.zincir_birak()


## Hoca anlatırken ders başlar (arkadaş vurur, yapılan sayılır): söz beklenmez, sonraki _anlat bunun bitmesini bekler.
## Sözler bitene dek karşıda dikilen arkadaşa bakılıyordu
func _anlat_yanda(satirlar: Array) -> void:
	if Stage.fast():
		await _anlat(satirlar)
	else:
		_anlat(satirlar)


## Hocanın duracağı yer (meydanın yereli). yakin: anlatırken oyuncunun yan önünde, arkadaşı örtmeden; değilse dövüşün
## yanında, halkanın kenarında (dövüşenlerin arasında dikilip rakibi kapatıyordu)
func _hoca_yeri(yakin: bool) -> Vector3:
	var a := yard.to_local(player.global_position)
	var rakip := kukla if phase == "dir" else partner
	var b := yard.to_local(rakip.global_position) if is_instance_valid(rakip) else a + Vector3.FORWARD
	a.y = 0.0
	b.y = 0.0
	var ax := (b - a).normalized() if a.distance_to(b) > 0.4 else Vector3.FORWARD
	var s := Vector3(-ax.z, 0, ax.x)
	var h := yard.to_local(teacher.global_position)
	if (h - a).dot(s) < 0.0:
		s = -s
	var en := Vector3.INF
	var en_n := -INF
	for yan: float in [1.0, -1.0]:
		var q := a + ax * 1.7 + s * yan * 2.1 if yakin else (a + b) * 0.5 + s * yan * 3.2
		var m := q - TrainingYard.RING
		m.y = 0.0
		q = TrainingYard.RING + m.limit_length(TrainingYard.RING_R - 0.5)
		q.y = 0.0
		var n := q.distance_to(Geometry3D.get_closest_point_to_segment(q, a, b)) + (0.7 if yan > 0.0 else 0.0)
		if n > en_n:
			en_n = n
			en = q
	return en


var _hoca_yolda := false
var _yol_t := 0.0

func _hoca_git(yer: Vector3) -> void:
	if _hoca_yolda or teacher == null or not is_instance_valid(teacher) or not teacher.is_inside_tree():
		return
	_hoca_yolda = true
	await Stage.settle(teacher)
	await Stage.approach(teacher, yard.at(yer), 0.0, 2.2)
	if is_instance_valid(teacher):
		Stage.face(teacher, player.global_position)
	_hoca_yolda = false


## Dövüş hocaya doğru kayınca kenara çekilir
func _hoca_yol_ver(delta: float) -> void:
	_yol_t -= delta
	if _yol_t > 0.0 or Stage.fast() or _anlatiyor or _hoca_yolda or duel == null or not duel.active or duel.killcam \
			or teacher == null or not is_instance_valid(teacher) or not teacher.is_inside_tree():
		return
	_yol_t = 0.4
	var rakip := kukla if phase == "dir" else partner
	if not is_instance_valid(rakip):
		return
	var h := Vector3(teacher.global_position.x, 0, teacher.global_position.z)
	var a := Vector3(player.global_position.x, 0, player.global_position.z)
	var b := Vector3(rakip.global_position.x, 0, rakip.global_position.z)
	if h.distance_to(Geometry3D.get_closest_point_to_segment(h, a, b)) < 2.0:
		_hoca_git(_hoca_yeri(false))


## Söz sürerken arkadaş aynı duruşta donmaz: birkaç yan adım atar, ders arasında konuşana döner. Vururken, sendelerken,
## yürürken ve hocanın gösterisinde karışmaz
var _canli_t := 1.0
var _canli_v := Vector3.ZERO
var _canli_yon := 1.0
var _gosteri := false

func _ark_canli(delta: float) -> void:
	if Stage.fast() or partner == null or not is_instance_valid(partner) or not partner.is_inside_tree():
		return
	var dovus: bool = duel != null and duel.active and partner.target != null
	if _gosteri or partner.state != Duelist.St.IDLE or partner.get_meta("stage_walk", false) or (duel != null and duel.killcam) \
			or (dovus and phase == "spar") or not (hud.is_talking() or hud.chain_busy()):
		_canli_v = Vector3.ZERO
		_canli_t = maxf(_canli_t, 0.4)
		return
	_canli_t -= delta
	if _canli_t <= 0.0:
		if _canli_v == Vector3.ZERO:
			var yan := partner.global_transform.basis.x
			yan.y = 0.0
			_canli_v = yan.normalized() * _canli_yon * 0.85
			_canli_yon = -_canli_yon
			_canli_t = randf_range(0.5, 0.75)
		else:
			_canli_v = Vector3.ZERO
			_canli_t = randf_range(1.1, 2.2)
	if _canli_v != Vector3.ZERO:
		partner.call("_walk", _canli_v * delta)
	if not dovus and partner.target == null:
		var kim: Node3D = teacher if teacher and is_instance_valid(teacher) and hud.simdiki.get("kisi") == teacher else player
		var to := kim.global_position - partner.global_position
		if Vector2(to.x, to.z).length() > 0.3:
			partner.global_rotation.y = lerp_angle(partner.global_rotation.y, atan2(to.x, to.z), clampf(delta * 3.0, 0.0, 1.0))


func _home_teacher() -> void:
	if _teacher_home == Vector3.INF or teacher == null or not is_instance_valid(teacher):
		return
	teacher.global_position = _teacher_home
	_teacher_home = Vector3.INF


func _bark_h(k: String, secs := 2.6) -> void:
	if _bark_t > 0.0 or _anlatiyor:      # anlatırken araya sıkışan tepki sözü olaydan çok sonra duyuluyordu
		return
	_bark_t = 3.5
	hud.bark(teacher_spk, _key("h_" + k), secs)


func _set_phase(id: String) -> void:
	phase = id
	if duel:      # siper ve karşılama dersinde kırmızı okun üstünde tekme tuşu yanıp sönüyor, oyuncu kalkan yerine ona basıyordu
		duel.tekme_ipucu = id in ["kick", "finish", "spar"]
		duel.atilma_acik = id == "spar"      # siperi bekleyen ders atılanla ilerlemezdi
	phase_changed.emit(id)
	if GameState.autotest:
		print("DRILL phase=%s" % id)


## Oyuncuyu meydanda yerel bir noktaya koyar, birine döndürür (sahne başında ve dersler arasında). Talim arkadaşı
## da yerine döner (perde kapalıyken): ders dışında oyuncunun peşine takılıp iskeleye yürüyordu, sonra konuşurken
## merdivenin dibindeki gönüllünün arkasında kalıyordu (42b VISAUDIT personhidden)
## karanlikta: bir kez, ekran karanlıkken çalışır (sahnenin düzeni ders için toplanır); verilmişse perde her hâlde iner
var karanlikta := Callable()

func place_player(local: Vector3, look: Node3D) -> void:
	var to := yard.at(local) + Vector3(0, 0.05, 0)
	var is_ := karanlikta
	karanlikta = Callable()
	if not GameState.autotest and not is_.is_valid() and _yol_acik(to):
		await _yerlerine(to, look)
	elif not GameState.autotest and (player.global_position.distance_to(to) > 0.6 or is_.is_valid()):
		hud.set_fade(0.0)
		await hud.fade_to(1.0, 0.25)
		if is_.is_valid():
			is_.call()
		_home_partner()
		_home_teacher()
		player.global_position = to
		player.velocity = Vector3.ZERO
		if look:
			player.face(look.global_position + Vector3(0, 1.45, 0))
		await hud.fade_to(0.0, 0.3)
	else:
		if is_.is_valid():
			is_.call()
		_home_partner()
		if GameState.autotest:
			_home_teacher()
		player.global_position = to
		if look:
			player.face(look.global_position + Vector3(0, 1.45, 0))


## Dersler arası yer değişimi göz önünde: oyuncu birkaç adım atar, arkadaş ve hoca yerlerine yürür (her dersin arasında
## ekran kararıp açılıyordu: bölüm boyunca on kez). Yol uzun ya da kuklanın üstünden geçiyorsa eskisi gibi kararır.
func _yol_acik(to: Vector3) -> bool:
	var a := yard.to_local(player.global_position)
	var b := yard.to_local(to)
	if absf(a.y - b.y) > 0.5 or Vector2(a.x - b.x, a.z - b.z).length() > 5.5:
		return false
	for p: Vector3 in [a, b]:
		if Vector2(p.x - TrainingYard.RING.x, p.z - TrainingYard.RING.z).length() > TrainingYard.RING_R - 0.2:
			return false
	var k := Vector2(TrainingYard.KUKLA.x, TrainingYard.KUKLA.z)
	if Geometry2D.get_closest_point_to_segment(k, Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(k) < 0.8:
		return false
	return partner == null or not is_instance_valid(partner) or partner.state != Duelist.St.DEAD


func _yerlerine(to: Vector3, look: Node3D) -> void:
	player.frozen = true
	player.velocity = Vector3.ZERO
	# Arkadaş ve hoca kendi yerlerine yürür
	var hedef: Node3D = null
	var arkadas := look == partner and partner != null and is_instance_valid(partner) and partner.global_position.distance_to(yard.at(TrainingYard.PARTNER)) > 0.5
	if arkadas:
		await _wait_up()
		hedef = partner.target
		partner.target = null
		_ark_yuru()
	if _teacher_home != Vector3.INF and teacher and is_instance_valid(teacher):
		var ev := _teacher_home
		_teacher_home = Vector3.INF
		if teacher.global_position.distance_to(ev) > 0.5:
			Stage.approach(teacher, ev, 0.0, 1.8)
	# Oyuncu adımını atar; bakışı yavaşça döner
	var bas := player.global_position
	var yon0 := Vector2(player.rotation.y, player.camera.rotation.x)
	player.global_position = to
	if look:
		player.face((yard.at(TrainingYard.PARTNER) if look == partner else look.global_position) + Vector3(0, 1.45, 0))
	var yon1 := Vector2(player.rotation.y, player.camera.rotation.x)
	player.global_position = bas
	player.rotation.y = yon0.x
	player.camera.rotation.x = yon0.y
	var d := Vector2(to.x - bas.x, to.z - bas.z).length()
	var tw := player.create_tween()
	tw.tween_method(func(u: float) -> void:
		player.global_position = Vector3(lerpf(bas.x, to.x, u), player.global_position.y, lerpf(bas.z, to.z, u))
		player.rotation.y = lerp_angle(yon0.x, yon1.x, u)
		player.camera.rotation.x = lerp_angle(yon0.y, yon1.y, u), 0.0, 1.0, maxf(0.45, d / 2.4)).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if arkadas:
		await Stage.settle(partner)
		if is_instance_valid(partner):
			Stage.face(partner, player.global_position)
			partner.target = hedef


func _ark_yuru() -> void:
	await Stage.approach(partner, yard.at(TrainingYard.PARTNER), 0.0, 2.0)
	if is_instance_valid(partner) and not duel.active:
		partner.state = Duelist.St.IDLE


# ================================================================ ders öncesi: tahta kılıç elden ele

const SEHPA_ONU := Vector3(4.75, 0.0, 3.0)      # silah sehpasının halkaya bakan yüzü
signal kilic_alindi
var kilic_elde := false
var _kilic_kutu: StaticBody3D


## Talim arkadaşı sehpadan tahta kılıcı alıp oyuncuya getirir, uzatır; oyuncu E ile alır ve kılıç elinde yürür. Dersten
## önce oyuncunun yapacağı ilk iş (eskiden sözler biterken kılıç kendiliğinden elinde beliriyordu)
func kilic_getir() -> void:
	if GameState.autotest:
		_kilic_ver()
		return
	partner.sword.visible = false
	await Stage.approach(partner, yard.at(SEHPA_ONU), 0.0, 1.6)
	Stage.face(partner, yard.at(SEHPA_ONU + Vector3(2, 0, 0)))
	await scene.get_tree().create_timer(0.5, false).timeout
	Audio.sfx_at("gicir_ince", partner, -2.5)
	raf_kilici(1, false)
	_sunu_kur()
	hud.set_objective(tr("UI_OBJ_TALIM_KILIC"), partner, 1.9)
	_kilic_kutu = Props.is_kutusu(partner, "talim_kilic", Vector3(1.1, 1.7, 1.1), Vector3(0, 1.0, 0))
	# Oyuncuya yürür, iki adım kala durur (oyuncu da ona doğru gelince burun buruna kalıyorlardı)
	while not kilic_elde:
		await scene.get_tree().process_frame
		if scene.get_tree().paused:
			continue
		var d := player.global_position - partner.global_position
		d.y = 0.0
		if d.length() > 2.1:
			partner.global_position += d.normalized() * minf(1.8 * scene.get_process_delta_time(), d.length() - 1.9)
			var yp := yard.to_local(partner.global_position)
			partner.global_position.y = yard.at(Vector3(yp.x, 0, yp.z)).y
		Stage.face(partner, player.global_position)


## Kılıcı uzatır: sırtından tutar, kabzası oyuncuya açık, göğüs hizasında (kendi kılıcını kuşanmış gibi duruyor, alınacak
## bir şey görünmüyordu)
var _sunu: Node3D

func _sunu_kur() -> void:
	_sunu = Node3D.new()
	partner.add_child(_sunu)
	_sunu.position = Vector3(0.16, 1.12, 0.44)
	var k := Node3D.new()
	_sunu.add_child(k)
	k.position = Vector3(-0.24, 0.03, 0.05)
	k.rotation = Vector3(0, 0.25, -PI * 0.5 + 0.12)
	EsyaModel.k38_el(k, Blades.bilgi(blade)["tahta"])
	# Yumruk namlunun gerçek ortasında: eğri kılıçta tek sabit nokta bir karış boşta kalıyordu
	var top := Vector3.ZERO
	var say := 0
	for mi: Node in k.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		if g.mesh == null:
			continue
		var x := k.global_transform.affine_inverse() * g.global_transform
		for v: Vector3 in g.mesh.get_faces():
			var q := x * v
			if q.y > 0.27 and q.y < 0.35:
				top += q
				say += 1
	var tut := Vector3(0.05, 0.0, 0.02) if say == 0 else k.transform * (top / say)
	# Kalkan da ondan gelir: kolundakini çıkarıp verir, kendine sehpadan yenisini alır (_kalkan_devri; elindeki kılıcın
	# altında kimsenin tutmadığı ikinci bir kalkan havada duruyordu)
	Stage.grip_hold(partner.body, _sunu, [tut])


func _kilic_odak(id: String) -> void:
	if _kilic_kutu and is_instance_valid(_kilic_kutu):
		hud.set_prompt(tr("UI_PROMPT_TALIM_KILIC") if id == "talim_kilic" else "")


func _kilic_e(id: String) -> void:
	if id == "talim_kilic" and not kilic_elde:
		_kilic_ver()


func _kilic_ver() -> void:
	if is_instance_valid(_kilic_kutu):
		_kilic_kutu.queue_free()
	_kilic_kutu = null
	hud.set_prompt("")
	if is_instance_valid(_sunu):
		Stage.grip_release(partner.body)
		_sunu.queue_free()
	partner.sword.visible = false
	if not GameState.autotest:
		_kalkan_devri(false)
	Audio.sfx("cloth", -6.0, 0.9)
	kilic_elde = true
	if not GameState.autotest:
		kilici_cek()
	kilic_alindi.emit()


## Tahta kılıç oyuncunun elinde (dövüş yokken)
func kilici_cek() -> void:
	if player._hand_shown:
		duel._hand_back = true
		player.show_remote(false)
	duel.draw_blade(player, blade)
	if not duel.sword.has_node("GModel"):
		TrainingYard.woodify(duel.sword)


## Arkadaşın kolundaki kalkan: oyuncuya verince kolu boşalır, sehpadan alınca oradaki eksilir
func _kalkan_devri(aldi: bool) -> void:
	if not is_instance_valid(partner.shield) or partner.shield.get_parent() == null:
		return
	(partner.shield.get_parent() as Node3D).visible = aldi
	if aldi:
		var raf := yard.find_child("RafKalkan0", true, false) as Node3D
		if raf:
			raf.visible = false
		Audio.sfx_at("gicir_ince", partner, -1.5, 1.07)


## Sehpadaki kılıç alınınca yeri boşalır, geri konunca dolar. Dönüş: o yer
func raf_kilici(k: int, var_mi: bool) -> Node3D:
	var n := yard.find_child("RafKilic%d" % k, true, false) as Node3D
	if n:
		n.visible = var_mi
	return n


## Ders bitti: oyuncu kolundaki kalkanı, sonra tahta kılıcı sehpadaki yerine kendisi bırakır (kalkan kılıçla birlikte elinden
## siliniyordu). yazi: {"kalkan": [hedef, istem], "kilic": [hedef, istem]}; kilic_yeri, kalkan_yeri: sehpadaki sıra. Sehpası ya da
## kalkanı olmayan talimde o adım geçilir
func silahlari_birak(yazi: Dictionary, kilic_yeri := 1, kalkan_yeri := 0) -> void:
	var yer := raf_kilici(kilic_yeri, false)
	if GameState.autotest or yer == null:
		return
	kilici_cek()
	var raf := yard.find_child("RafKalkan%d" % kalkan_yeri, true, false) as Node3D
	if raf and is_instance_valid(duel.shield_pivot):
		raf.visible = false
		await _birakma_isi(raf, raf.global_position, yazi["kalkan"])
		await _kalkani_daya(raf)
	var bas := yer.global_position + Vector3(0, 0.55, 0)
	await _birakma_isi(yer, bas, yazi["kilic"])
	Stage.oyuncu_don(player, bas, 0.3, 0.4)
	await scene.get_tree().create_timer(0.3, false).timeout
	# Dövüş arasında kılıç elde kalsın diye stop() onu silmez: burada gerçekten elden çıkar (aynı kılıç iki yerde duruyordu)
	var kalsin: bool = player.keep_blade
	player.keep_blade = false
	duel.stop()
	player.keep_blade = kalsin
	player.reach_grab(yer.global_position + Vector3(0, 0.1, 0))
	await scene.get_tree().create_timer(0.3, false).timeout
	raf_kilici(kilic_yeri, true)
	Audio.sfx("gicir_ince", 0.5, 1.07)
	await scene.get_tree().create_timer(0.35, false).timeout
	player.release_grab()


func _birakma_isi(yer: Node3D, isaret: Vector3, yazi: Array) -> void:
	hud.set_objective(yazi[0], isaret)
	await Uzak.e_bekle(hud, player, func() -> Vector3: return yer.global_position, 1.75, yazi[1])
	hud.set_objective("")


## Kalkanı sehpanın önüne dayar: eğilir, kolundaki kalkanı oraya uzatır; kalkan orada kalır
const KALKAN_UZAN := 0.85      # kolun yettiği kadar (m, gözden)

func _kalkani_daya(raf: Node3D) -> void:
	var kp: Node3D = duel.shield_pivot
	Stage.oyuncu_don(player, raf.global_position, 0.35, 0.3)
	player.duck(0.7, 0.6)
	await scene.get_tree().create_timer(0.25, false).timeout
	var p0 := kp.position
	var tw := kp.create_tween()
	tw.tween_method(func(k: float) -> void:
		var h := player.camera.to_local(raf.global_position)
		kp.position = p0.lerp(h.limit_length(KALKAN_UZAN), k)
		duel._kalkan_el_yerles(), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished
	kp.queue_free()
	duel.shield_pivot = null
	raf.visible = true
	Audio.sfx("gicir_ince", -1.5, 0.9)
	await scene.get_tree().create_timer(0.3, false).timeout


## Arkadaş kendi kılıcını sehpadan alıp talim yerine geçer
func kendi_kilici() -> void:
	if GameState.autotest:
		partner.sword.visible = true
		return
	await Stage.approach(partner, yard.at(SEHPA_ONU), 0.0, 1.7)
	Stage.face(partner, yard.at(SEHPA_ONU + Vector3(2, 0, 0)))
	await scene.get_tree().create_timer(0.4, false).timeout
	partner.sword.visible = true
	raf_kilici(3, false)
	_kalkan_devri(true)
	await Stage.approach(partner, yard.at(TrainingYard.PARTNER), 0.0, 1.7)
	Stage.face(partner, yard.at(TrainingYard.DRILL_AT))


## Oyuncu bir kişinin yanına kendisi yürür (arada söz sürebilir), sonra süren sözler biter
func yaklas(kisi: Node3D, r: float, varinca_yap := Callable()) -> void:
	if GameState.autotest:
		var y := player.global_position - kisi.global_position
		y.y = 0.0
		player.global_position = Vector3(kisi.global_position.x, player.global_position.y, kisi.global_position.z) \
			+ (y.normalized() if y.length() > 0.1 else Vector3.BACK) * (r - 0.6)
		await scene.get_tree().physics_frame
	while true:
		var d := player.global_position - kisi.global_position
		if Vector2(d.x, d.z).length() <= r and absf(d.y) < 1.0:
			break
		await scene.get_tree().process_frame
	if varinca_yap.is_valid():
		varinca_yap.call()      # hedef varınca biter (süren söz bitene dek "yanına git" yazıyordu)
	while hud.chain_busy() or hud.line_open or hud.is_talking():
		await scene.get_tree().process_frame


## Oyuncu meydanın yerel bir noktasına kendisi yürür (yatay r metre, ayağı yerde)
func varinca(local: Vector3, r: float) -> void:
	if GameState.autotest:
		return
	var to := yard.at(local)
	while Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length() > r \
			or player.global_position.y > to.y + 0.6:
		await scene.get_tree().process_frame


## "Halkaya gir" hedefi: işaret halkanın ortasında durur, iş de aynı yerde biter (işaret yürüyen hocadayken onun dibinde,
## ipin üstünde duran oyuncuda hedef asılı kalıyordu)
func halka_hedefi(surer: Callable, girince: Callable) -> void:
	hud.set_objective(tr("UI_OBJ_TALIM_HALKA"), yard.at(TrainingYard.RING), 1.4)
	if not GameState.autotest:
		halkada_bitir(surer, girince)


## Oyuncu talim halkasına girince girince() çağrılır ("halkaya gir" hedefi biter, hocasını dinler). surer() false olunca
## beklemez (söz çoktan başka işe geçti)
func halkada_bitir(surer: Callable, girince: Callable) -> void:
	var yer := yard.at(TrainingYard.RING)
	while surer.call():
		if Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length() < TrainingYard.RING_R - 0.4:
			girince.call()
			return
		await scene.get_tree().process_frame


## "Kuklanın karşısına geç" hedefi: oyuncu karşısındayken girince() çağrılır (hocasını dinler), uzaklaşırsa hedef geri gelir.
## Yazı, oyuncu yerindeyken de söz bitene dek duruyordu. surer() false olunca (ders başlayınca) biter
const KUKLA_R := 1.9

func kukla_hedefi(surer: Callable, girince: Callable) -> void:
	var yer := yard.at(TrainingYard.DRILL_AT)
	hud.set_objective(tr("UI_OBJ_TALIM_KUKLA"), yer, 1.4)
	var icerde := false
	while not GameState.autotest and surer.call():
		var d := Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length()
		if not icerde and d < KUKLA_R:
			icerde = true
			girince.call()
		elif icerde and d > KUKLA_R + 0.5:
			icerde = false
			hud.set_objective(tr("UI_OBJ_TALIM_KUKLA"), yer, 1.4)
		await scene.get_tree().process_frame


## Dövüşürken geri itilen arkadaş halkanın içinde kalır: itile itile kenara varıyor, bacağı ip kazığının ve samanın içine
## giriyordu. Yalnız yeri düzeltilir (vuruş, süre, can aynı); halkanın dışına yürüyen (selama gelen) kişiye dokunmaz.
const HALKA_PAY := 1.6

func _halkada_tut(delta: float) -> void:
	if duel == null or not duel.active or partner == null or not is_instance_valid(partner) or not partner.is_inside_tree() or partner.state == Duelist.St.DEAD:
		return
	var l := yard.to_local(partner.global_position) - TrainingYard.RING
	l.y = 0.0
	var d := l.length()
	if d > TrainingYard.RING_R - HALKA_PAY and d < TrainingYard.RING_R + 0.6:
		partner.global_position -= yard.global_transform.basis * (l / d) * minf(d - TrainingYard.RING_R + HALKA_PAY, 2.5 * delta)


func _home_partner() -> void:
	if partner == null or not is_instance_valid(partner) or duel.active:
		return
	partner.target = null
	var home := yard.at(TrainingYard.PARTNER)
	if partner.global_position.distance_to(home) > 0.8:
		partner.global_position = home
	partner.state = Duelist.St.IDLE


func _start_duel(list: Array[Duelist]) -> void:
	if duel.active:
		duel.stop()
	duel.start(player, list, blade)
	if not duel.sword.has_node("GModel"):
		TrainingYard.woodify(duel.sword)
	player.frozen = false


func _on_swung(dir: int, result: String, e: Duelist) -> void:
	if GameState.autotest:
		print("DRILL swing phase=%s dir=%d result=%s on=%s" % [phase, dir, result, "kukla" if e == kukla else ("partner" if e == partner else "-")])
	if e == kukla and is_instance_valid(kukla):
		match result:
			"hit", "kill":
				dir_hits += 1
				yard.kukla_hit(dir, true)
				_hit_flag = true
			"blocked":
				guard_bumps += 1
				yard.kukla_hit(dir, false)
				if phase == "dir":
					_bark_h("dir_blocked")
			"miss":
				misses += 1
				if phase in ["dir", "finish"]:
					_bark_h("near")
	elif e == partner and is_instance_valid(partner):
		match result:
			"hit":
				if phase == "spar":
					spar_hits += 1
					# İnen darbe çubukta görünür (dört darbe boyunca dolu duruyordu); üçte birin üstünde kalır, tekme kuralı değişmez
					partner.hp = partner.max_hp * [1.0, 0.78, 0.57, 0.36, 0.02][mini(spar_hits, 4)]
					_spar_yaz()
				elif phase == "kick" and partner.state in [Duelist.St.STAGGER, Duelist.St.FLINCH]:
					_kick_hit = true
			"blocked":
				if _deniyor:
					_kalkanda += 1
				elif phase == "kick":
					_bark_h("kick_hint")


## Hocanın yüzü oyuncuya, yanında durur, arada başını sallar
func _teacher_watch() -> void:
	if teacher and is_instance_valid(teacher):
		teacher.look_target = player


# ================================================================ 1 yön

func directions() -> void:
	_set_phase("dir")
	_teacher_watch()
	await place_player(TrainingYard.DRILL_AT, kukla)
	_start_duel([kukla] as Array[Duelist])
	# Kuralı anlayıp söz sürerken doğru yandan vuranın darbesi sayılır (aynı darbe yeniden isteniyordu)
	kukla.drill_guard = Duelist.DIR_TOP
	yard.set_guard_visual(Duelist.DIR_TOP)
	hud.set_objective(GameState.tr_pad(DIR_KEYS[Duelist.DIR_TOP]))
	_hit_flag = false
	await _anlat([[teacher_spk, "dir_1"], [teacher_spk, "dir_2"]])
	for g: int in [Duelist.DIR_TOP, Duelist.DIR_LEFT, Duelist.DIR_RIGHT]:
		if g != Duelist.DIR_TOP:
			kukla.drill_guard = g
			yard.set_guard_visual(g)
			hud.set_objective(GameState.tr_pad(DIR_KEYS[g]))
			_hit_flag = false
		var t := 0.0
		var yardim := 14.0      # aynı söz hiç susmadan yineleniyordu: dokuz saniyede bir
		while not _hit_flag and t < 45.0:
			await scene.get_tree().process_frame
			if scene.get_tree().paused:      # duraklatmada sayaç akmaz
				continue
			t += scene.get_process_delta_time()
			if t > yardim and not _hit_flag and _bark_t <= 0.0:
				yardim = t + 9.0
				_bark_h("dir_help", 3.4)
		# Övgü yalnız vurana: 45 sn'de hiç vuramayana da baş sallanıp "Açık yeri buldun" deniyordu
		if _hit_flag:
			if g == Duelist.DIR_RIGHT:
				yard.kukla_fall()      # son darbe kuklayı devirir: iş görünür, kukla sonraki derslerin ortasında dikilmez
			if teacher:
				teacher.emote("nod")
			hud.bark(teacher_spk, _key("h_dir_ok_%d" % g), 2.0)
		else:
			_bark_h("dir_help", 3.4)
		await scene.get_tree().create_timer(0.6, false).timeout
	hud.set_objective("")
	duel.stop()


# ================================================================ 2 siper, 3 karşılama

func _partner_front() -> Vector3:
	return TrainingYard.PARTNER + Vector3(0, 0, 2.3)


func blocking() -> void:
	_set_phase("block")
	partner.sword.visible = true
	partner.drill = true
	partner.drill_guard = Duelist.DIR_TOP
	await place_player(_partner_front(), partner)
	_start_duel([partner] as Array[Duelist])
	var need := 3
	# "Geliyorum!" biter bitmez ilk darbe iner; hoca kuralı darbeler sürerken anlatır
	await _anlat([[partner_spk, "p_block"]])
	var b0 := duel.blocks + duel.parries
	var h0 := duel.hits_taken
	await _anlat_yanda([[teacher_spk, "block_1"]])
	var gap := 1.0 if Stage.fast() else 0.2
	var t := 0.0
	while duel.blocks + duel.parries - b0 < need and t < 70.0:
		await scene.get_tree().process_frame
		if scene.get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := scene.get_process_delta_time()
		if not _anlatiyor:
			t += dt
		hud.set_objective(GameState.tr_pad("UI_DRILL_BLOCK") % [duel.blocks + duel.parries - b0, need])
		if partner.state == Duelist.St.IDLE:
			gap -= dt
			if gap <= 0.0:
				gap = 1.6
				partner.drill_attack(randi() % 3, 1.3)
		if duel.hits_taken > h0:
			h0 = duel.hits_taken
			_bark_h("block_miss")
	blocks = duel.blocks + duel.parries - b0
	hud.set_objective("")
	await _wait_idle()
	# Hiç tutmayana "Tamam. Kalkan tutar." denmez. Kalkanın arkasına gömülen oyuncuyu usta rakip tekmeler
	# (Duel.player_kicked): hoca önceden söyler
	await _anlat([[teacher_spk, "block_ok" if blocks >= need else "block_miss"], [teacher_spk, "block_turtle"]])


func parrying() -> void:
	_set_phase("parry")
	var need := 2
	var p0 := duel.parries
	var p_son := p0
	var ovdu := false
	await _anlat_yanda([[teacher_spk, "parry_1"], [teacher_spk, "parry_2"]])      # o anlatırken inen darbeler denemeden sayılmaz
	var tries := 0
	var gap := 1.2
	var t := 0.0
	while duel.parries - p0 < need and tries < 8 and t < 80.0:
		await scene.get_tree().process_frame
		if scene.get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := scene.get_process_delta_time()
		if not _anlatiyor:
			t += dt
		hud.set_objective(GameState.tr_pad("UI_DRILL_PARRY") % [duel.parries - p0, need])
		if duel.parries > p_son:
			p_son = duel.parries
			if not ovdu and not _anlatiyor and not hud.is_talking():      # onay, arkadaş sendelerken (boş duruşa geçtikten sonra geliyordu)
				ovdu = true
				hud.bark(teacher_spk, _key("h_parry_ok"), 2.2)
		if partner.state == Duelist.St.IDLE:
			gap -= dt
			if gap <= 0.0:
				gap = 1.9
				tries += 0 if _anlatiyor else 1
				partner.drill_attack(randi() % 3, 1.05)
				# Erken kaldırılan kalkan karşılamaz, yalnız tutar: hoca söyler
				_watch_early(duel.parries, duel.blocks, duel.kicks)
	parries = duel.parries - p0
	parry_ok = parries >= need
	hud.set_objective("")
	await _wait_idle()
	if parry_ok:
		if not ovdu:
			hud.bark(teacher_spk, _key("h_parry_ok"), 2.2)
	else:
		await _anlat_yanda([[teacher_spk, "parry_soft"]])      # söz sürerken sıradaki ders başlar


## Bu saldırı karşılanmadan tutulduysa (kalkan erken kalktı) hoca "erken" der
func _watch_early(p_before: int, b_before: int, k_before: int) -> void:
	await scene.get_tree().create_timer(1.25, false).timeout
	if not is_instance_valid(partner) or phase != "parry" or duel.kicks > k_before:      # tekme atana "geç kaldın" denmez
		return
	if duel.parries == p_before and duel.blocks > b_before:
		_bark_h("parry_early")
	elif duel.parries == p_before:
		_bark_h("parry_late")


func _wait_idle() -> void:
	var t := 0.0
	while is_instance_valid(partner) and partner.state != Duelist.St.IDLE and t < 3.0:
		await scene.get_tree().process_frame
		if scene.get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += scene.get_process_delta_time()


# ================================================================ 4 tekme, 5 bitirici

## Talim arkadaşı tahta kılıçla: bitirici onu öldürmez (aynı hamle oynanır, yere serilir, kalkar)
func _prep_partner() -> void:
	partner.practice = true
	partner.drill = true


## Hoca tekmeyi gösterir: talim arkadaşının yanına yürür, kalkanına tekme atar (arkadaş sendeler, kalkanı savrulur),
## yerine döner. Oyuncu durur ve izler. Hoca arkadaşın yanına, oyuncunun bakışına dik geçer: tekme yandan (profilden)
## görünür. Eskiden hocanın gözü oyuncudaydı (look_target): tekmeyi oyuncuya doğru atıyordu, arkadaş da önceki dersten
## kalma bir yerde duruyordu.
func _demo_kick() -> void:
	if teacher == null or not is_instance_valid(teacher) or partner == null:
		return
	var home := teacher.global_position
	var looked: Node3D = teacher.look_target
	teacher.look_target = null
	var to_p := partner.global_position - player.global_position
	to_p.y = 0.0
	var side := to_p.normalized().cross(Vector3.UP)
	var spot := partner.global_position + side * 1.15
	if teacher.global_position.distance_to(partner.global_position - side * 1.15) < teacher.global_position.distance_to(spot):
		spot = partner.global_position - side * 1.15
	partner.target = null
	partner.drill_guard = Duelist.DIR_TOP
	var w := Walker.go(teacher, spot, 1.6)
	if w:
		await w.arrived
	while not Stage.fast() and hud.chain_busy():      # sözü bitince vurur: anlatırken yerini almıştır
		await scene.get_tree().process_frame
	player.frozen = true
	_gosteri = true
	teacher.face_toward(partner.global_position)
	var f := teacher.global_position - partner.global_position
	partner.global_rotation.y = atan2(f.x, f.z)      # eş, döndürülmüş meydanın çocuğu
	var orta := (teacher.global_position + partner.global_position) * 0.5 + Vector3(0, 1.1, 0)
	if Stage.fast():
		player.face(orta)
		await scene.get_tree().create_timer(0.35, false).timeout
	else:
		await Stage.oyuncu_don(player, orta, 0.4)
	_snap("kick_demo_0", 0.08)
	_snap("kick_demo_1", LimbAnim.KICK_HIT + 0.02)
	_snap("kick_demo_2", LimbAnim.KICK_HIT + 0.3)
	partner.target = teacher          # tekmeyi yiyince savrulsun (hedefsiz düellocu kıpırdamıyor)
	await Duelist.person_kick(teacher, partner)
	_gosteri = false
	# Savrulan kadrajdan çıkıyordu: bakış onu izler, sonra oyuncu serbest dinler
	if Stage.fast():
		await scene.get_tree().create_timer(0.5, false).timeout
		partner.target = null
		await hud.say(partner_spk, _key("p_kick_demo"))
	else:
		await _bakisla_izle(partner, 1.2)
		partner.target = null
		player.frozen = false
		hud.say_chain([[partner_spk, _key("p_kick_demo")]])
	var w2 := Walker.go(teacher, home, 1.6)
	if w2:
		await w2.arrived
	teacher.look_target = looked
	await _wait_idle()


## Oyuncunun bakışı bir kişiyi yumuşakça izler (gösteri donukken)
func _bakisla_izle(kim: Node3D, sure: float) -> void:
	if Stage.fast():
		return
	var t0 := 0.0
	while t0 < sure and is_instance_valid(kim) and player.frozen:
		await scene.get_tree().process_frame
		var dt := scene.get_process_delta_time()
		t0 += dt
		var r0 := player.rotation.y
		var c0 := player.camera.rotation.x
		player.face(kim.global_position + Vector3(0, 1.2, 0))
		var u := clampf(dt * 5.0, 0.0, 1.0)
		player.rotation.y = lerp_angle(r0, player.rotation.y, u)
		player.camera.rotation.x = lerp_angle(c0, player.camera.rotation.x, u)


## "Kalkanımın arkasına saklanacağım. Bakalım beni oradan nasıl çıkaracaksın": oyuncu o söz sürerken kılıcıyla dener, her
## darbe kalkanda kalır; hoca tekmeyi ondan sonra gösterir (yirmi saniye hedefsiz dinleniyordu, tekmenin nedeni görülmüyordu)
var _deniyor := false
var _kalkanda := 0

func _kalkani_dene() -> void:
	if not duel.active:
		await place_player(_partner_front(), partner)
		_start_duel([partner] as Array[Duelist])
	_deniyor = true
	_kalkanda = 0
	hud.set_objective(GameState.tr_pad("UI_DRILL_KICK_TRY"))
	_anlat_yanda([[partner_spk, "p_kick"]])
	var t := 0.0
	while t < 12.0 and (t < 1.0 or _anlatiyor or (_kalkanda < 2 and t < 9.0)):
		await scene.get_tree().process_frame
		if scene.get_tree().paused:
			continue
		t += scene.get_process_delta_time()
		partner.drill_guard = duel.aim
	_deniyor = false
	hud.set_objective("")
	await _wait_idle()


func kicking() -> void:
	_set_phase("kick")
	_prep_partner()
	partner.drill_guard = Duelist.DIR_TOP
	# Gösteri için düello durur: arkadaş yerine döner (place_player), hoca onun yanına geçer
	await _wait_idle()
	if not Stage.fast():
		await _kalkani_dene()
	if duel.active:
		duel.stop()
	# Gösteriyi bir adım geriden izler (ikisi birden kadraja girsin)
	await place_player(_partner_front() + Vector3(0, 0, 1.2), partner)
	if Stage.fast():
		await _anlat([[partner_spk, "p_kick"], [teacher_spk, "kick_demo"]])
		player.frozen = true
	else:
		while _anlatiyor:
			await scene.get_tree().process_frame
		player.frozen = false
		hud.say_chain([[teacher_spk, _key("h_kick_demo")]])
	await _demo_kick()
	await place_player(_partner_front(), partner)
	_start_duel([partner] as Array[Duelist])
	# 4a: kalkanı tekmeyle aç, sendelerken vur (açık kalan yere)
	hud.set_objective(GameState.tr_pad("UI_DRILL_KICK"))
	var k0 := duel.kicks      # hedef yazıldığı andan sayılır: söz sürerken atılan tekme ve ardından inen darbe boşa gidiyordu
	_kick_hit = false
	await _anlat([[teacher_spk, "kick_1"]])
	var follow_ok := false
	var t := 0.0
	var opened := false
	var open_t := 0.0
	var yardim := 16.0
	while not follow_ok and t < 70.0:
		await scene.get_tree().process_frame
		if scene.get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := scene.get_process_delta_time()
		t += dt
		# kalkan her yöne yetişir: kılıç işlemez (sendelerken muhafız tutmaz)
		partner.drill_guard = duel.aim
		if duel.kicks > k0 and not opened:
			opened = true
			open_t = 0.0
			hud.set_objective(GameState.tr_pad("UI_DRILL_KICK_FOLLOW"))
			_bark_h("kick_follow", 1.6)
		if opened:
			open_t += dt
			if _kick_hit:
				follow_ok = true
			elif partner.state != Duelist.St.STAGGER and open_t > 0.5:
				# Sersemlik geçti, kalkan kapandı: yeniden
				opened = false
				k0 = duel.kicks
				hud.set_objective(GameState.tr_pad("UI_DRILL_KICK"))
				_bark_h("kick_late")
		if t > yardim and duel.kicks == k0 and _bark_t <= 0.0:
			yardim = t + 9.0
			_bark_h("kick_hint")
		if GameState.autotest:
			_bot_kick_follow(opened)
	kick_ok = duel.kicks > 0
	hud.set_objective("")
	if GameState.autotest:
		print("DRILL kick ok=%s follow=%s kicks=%d t=%.1f" % [kick_ok, follow_ok, duel.kicks, t])
	_anlatim_bitti(follow_ok)
	await _wait_idle()
	# 4b: kolu kalkmışken tekme yere serer
	await _anlat([[partner_spk, "p_kick_ouch"], [teacher_spk, "kick_follow_ok"]] if follow_ok else [[teacher_spk, "kick_soft"]])
	await _anlat_yanda([[teacher_spk, "kick_down_1"]])
	var need_down := false
	var tries := 0
	var gap := 1.2
	t = 0.0
	partner.drill_guard = Duelist.DIR_TOP
	while not need_down and tries < 7 and t < 80.0:
		await scene.get_tree().process_frame
		if scene.get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := scene.get_process_delta_time()
		if not _anlatiyor:
			t += dt
		hud.set_objective(GameState.tr_pad("UI_DRILL_KICK_DOWN") % [0, 1])      # bir kez yere ser (deneme sayısını gösteriyordu: 3/7)
		if partner.state == Duelist.St.DOWN:
			need_down = true
			break
		if partner.state == Duelist.St.IDLE:
			gap -= dt
			if gap <= 0.0:
				gap = 2.2
				tries += 0 if _anlatiyor else 1
				partner.drill_attack(randi() % 3, 1.6)       # yavaş: kol havada uzun kalır
		if GameState.autotest:
			_bot_kick_down()
	kick_down = need_down
	hud.set_objective("")
	if GameState.autotest:
		print("DRILL kick_down ok=%s tries=%d t=%.1f" % [need_down, tries, t])
	_anlatim_bitti(need_down)
	await scene.get_tree().create_timer(0.8, false).timeout
	await _anlat([[teacher_spk, "kick_down_ok"], ["SPK_TOLGA", "t_kick_down"]] if need_down else [[teacher_spk, "kick_down_soft"]])
	await _wait_idle()
	partner.drill_guard = Duelist.DIR_TOP


var kick_down := false
var _kick_hit := false


## Test botu: tekme menziline girer, tekmeler, kalkan açılınca vurur
func _bot_kick_follow(opened: bool) -> void:
	if duel.pstate != Duel.P.IDLE or duel.killcam:
		return
	player.face(partner.global_position + Vector3(0, 1.45, 0))
	var to := partner.global_position - player.global_position
	to.y = 0.0
	if opened:
		if partner.state == Duelist.St.STAGGER and to.length() < Duel.REACH - 0.1:
			duel.attack(Duelist.DIR_TOP)
		elif partner.state == Duelist.St.STAGGER:
			player.global_position = partner.global_position - to.normalized() * (Duel.REACH - 0.6)
		return
	if duel._kick_cd <= 0.0:
		if to.length() > Duel.KICK_REACH - 0.3:
			player.global_position = partner.global_position - to.normalized() * (Duel.KICK_REACH - 0.5)
		duel.kick()


## Test botu: kol kalkınca (hazırlığın ortasında) tekmeler
func _bot_kick_down() -> void:
	if duel.pstate != Duel.P.IDLE or duel._kick_cd > 0.0:
		return
	if partner.state == Duelist.St.WINDUP and partner.windup_progress() > 0.35:
		var to := partner.global_position - player.global_position
		to.y = 0.0
		player.face(partner.global_position + Vector3(0, 1.45, 0))
		if to.length() > Duel.KICK_REACH - 0.3:
			player.global_position = partner.global_position - to.normalized() * (Duel.KICK_REACH - 0.5)
		duel.kick()


## Bitirici dersi: üç hamle talim arkadaşında (tahta kılıç, ölmez): saplama (tekme → E), kesiş (karşıla → A/D + E;
## A/D'siz kabza), yerde saplama (kol kalkınca tekme → yerdeyken E). Her biri öldürme kamerasında baştan sona oynar.
## Takılan oyuncuyu hoca bir süre sonra bir sonrakine geçirir.
const FIN_STEPS := ["thrust", "slash", "ground"]
const FIN_SURE := 40.0          # bir hamle için en çok (sn): bir dakika aynı şey denenmez, hoca "yarın" der geçer
var fin_done: Array[String] = []
var _kacan := 0      # kesiş dersinde art arda karşılanamayan darbe


## Kesiş dersinde darbeyi karşılayamayan oyuncu altmış saniye sessizce dayak yiyordu: ikinci kaçışta hoca işi yineler,
## sonra her ikincide neyi yanlış yaptığını söyler
func _kesis_izle(p_before: int, b_before: int) -> void:
	await scene.get_tree().create_timer(1.35, false).timeout
	if GameState.autotest or phase != "finish" or not is_instance_valid(partner) or duel.killcam or _anlatiyor:
		return
	if duel.parries > p_before or partner.state in [Duelist.St.STAGGER, Duelist.St.DOWN]:
		_kacan = 0
		return
	_kacan += 1
	if _kacan % 2 == 1:
		return
	if _kacan % 6 == 2:
		_bark_h("fin_wrong_slash", 3.0)
	else:
		_bark_h("parry_early" if duel.blocks > b_before else "parry_late")


## son_yanda: hocanın son sözü beklenmez, bölüm sıradaki işe geçer (oyuncu yürürken dinler)
func finishing(son_yanda := false) -> void:
	_set_phase("finish")
	_prep_partner()
	partner.remove_meta("no_finish")
	partner.drill_guard = Duelist.DIR_TOP
	await _wait_idle()
	await place_player(_partner_front(), partner)
	if not duel.active:
		_start_duel([partner] as Array[Duelist])
	fin_done.clear()
	var got := {"kind": ""}
	var cb := func(k: String, _e: Duelist): got["kind"] = k
	duel.finished_move.connect(cb)
	for step: String in FIN_STEPS:
		await _yeniden_diz()
		hud.set_objective(GameState.tr_pad("UI_DRILL_FIN_" + step.to_upper()))
		got["kind"] = ""
		duel.bot_no_kick = step != "thrust"         # kol kalkınca tekmeyi yerde saplama dersinde _bot_finish atar
		duel.bot_no_attack = step != "thrust"
		duel.tekme_ipucu = step != "slash"          # kesiş dersinde yalnız karşılama istenir: okun üstünde F yanmaz
		_kacan = 0
		await _anlat_yanda(([[teacher_spk, "fin_1"]] if step == "thrust" else []) + [[teacher_spk, "fin_" + step]])
		var kind := ""
		var wrong := 0
		var t := 0.0
		var gap := 1.4
		var told := false
		while t < FIN_SURE:
			if wrong > 0:      # hoca anlatırken yapılan hamle de sayılır
				got["kind"] = ""
			while got["kind"] == "" and t < FIN_SURE:
				await scene.get_tree().process_frame
				if scene.get_tree().paused:      # duraklatmada sayaç akmaz
					continue
				var dt := scene.get_process_delta_time()
				if not _anlatiyor:
					t += dt
				hud.set_objective(GameState.tr_pad("UI_DRILL_FIN_" + step.to_upper()))
				if duel.killcam:
					continue
				var open := partner.state == Duelist.St.STAGGER or partner.state == Duelist.St.DOWN
				# Saplama dersinde kalkan her yöne yetişir (tekme şart); ötekilerde arkadaş yavaş saldırır
				partner.drill_guard = duel.aim if step == "thrust" else -1
				if step != "thrust" and partner.state == Duelist.St.IDLE:
					gap -= dt
					if gap <= 0.0:
						gap = 2.0
						partner.drill_attack(randi() % 3, 1.15 if step == "slash" else 1.6)
						if step == "slash":
							_kesis_izle(duel.parries, duel.blocks)
				if open and duel._finish_ready() and not told:
					told = true
					_bark_h("fin_now", 1.6)
				elif not open:
					told = false
				if GameState.autotest:
					_bot_finish(step)
			while duel.killcam:
				await scene.get_tree().process_frame
			kind = got["kind"]
			# Dersin hamlesi mi (kesiş dersinde kabza da sayılır: ikisi de karşılamanın ardından)
			if kind == "" or kind == step or (step == "slash" and kind == "bash") or wrong >= 2:
				break
			wrong += 1
			await _wait_up()
			await _yeniden_diz()
			player.frozen = false
			_bark_h("fin_wrong_" + step, 3.0)
		hud.set_objective("")
		if kind != "":
			fin_done.append(kind)
			finisher = kind
		if GameState.autotest:
			print("DRILL finisher step=%s kind=%s wrong=%d" % [step, kind, wrong])
		_anlatim_bitti(kind != "")
		await scene.get_tree().create_timer(0.6, false).timeout
		if kind == "" or (kind != step and step != "slash"):
			await _anlat([[teacher_spk, "fin_skip"]])      # başka hamleyle geçildi: ayakta saplanan "Yerdeyken de mi?" demesin (kesiş sözü hepsine uyar)
		else:
			await _anlat([[partner_spk, "p_fin_" + step]] + ([[teacher_spk, "fin_bash"]] if step == "slash" and kind == "bash" else []))
		await _wait_up()
	duel.finished_move.disconnect(cb)
	duel.bot_no_kick = false
	duel.bot_no_attack = false
	partner.set_meta("no_finish", true)
	var son := "fin_ok" if fin_done.size() >= 2 else "fin_soft"
	if son_yanda and not Stage.fast():
		_son_soz(son)
	else:
		await _anlat([[teacher_spk, son]])
	if duel.active:
		duel.stop()
	partner.target = null          # ders dışında oyuncunun peşine takılmaz


func _son_soz(k: String) -> void:
	while _anlatiyor:
		await scene.get_tree().process_frame
	_anlatiyor = true
	await hud.say_chain([[teacher_spk, _key("h_" + k)]])
	_anlatiyor = false


## Bitirici adımları arasında arkadaş yerine, oyuncu karşısına (kararmayla; düello sürer). Arkadaş her yere serilişte
## ~1,5 m geri kayıyor, adımlar arasında yerine dönmüyordu: üç adım sonra 42b'de kulenin önündeki merdiven balyalarına
## varıyor, yerde yatarken söylediği replik balyanın ardında kalıyordu (0.99.137 CI: VISAUDIT meshhidden D42B_P_FIN_GROUND).
func _yeniden_diz() -> void:
	if partner == null or not is_instance_valid(partner):
		return
	var home := yard.at(TrainingYard.PARTNER)
	var to := yard.at(_partner_front()) + Vector3(0, 0.05, 0)
	if partner.global_position.distance_to(home) < 1.0 and player.global_position.distance_to(to) < 1.0:
		return
	if not GameState.autotest and _yol_acik(to):
		await _yerlerine(to, partner)
		return
	var kararti := not GameState.autotest
	if kararti:
		hud.set_fade(0.0)
		await hud.fade_to(1.0, 0.25)
	partner.global_position = home
	player.global_position = to
	player.velocity = Vector3.ZERO
	player.face(partner.global_position + Vector3(0, 1.45, 0))
	if kararti:
		await hud.fade_to(0.0, 0.3)


## Yere serilen talim arkadaşı kalkana dek bekler
func _wait_up() -> void:
	var t := 0.0
	while is_instance_valid(partner) and partner.state == Duelist.St.DOWN and t < 4.0:
		await scene.get_tree().process_frame
		if scene.get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += scene.get_process_delta_time()
	await _wait_idle()


## Test botu: dersin hamlesini yapar (tekme / karşılama / kol kalkınca tekme), açılınca E
func _bot_finish(step: String) -> void:
	if duel.pstate != Duel.P.IDLE or duel.killcam:
		return
	player.face(partner.global_position + Vector3(0, 1.45, 0))
	var to := partner.global_position - player.global_position
	to.y = 0.0
	if duel._finish_ready():
		duel.aim = Duelist.DIR_LEFT if step == "slash" else Duelist.DIR_TOP
		duel.finish()
		return
	if to.length() > Duel.KICK_REACH - 0.3:
		player.global_position = partner.global_position - to.normalized() * (Duel.KICK_REACH - 0.5)
	match step:
		"thrust":
			if duel._kick_cd <= 0.0 and partner.state == Duelist.St.IDLE:
				duel.kick()
		"ground":
			if duel._kick_cd <= 0.0 and partner.state == Duelist.St.WINDUP and partner.windup_progress() > 0.35:
				duel.kick()
		"slash":
			# Karşılama: kırmızı ok dolmadan hemen önce kalkan
			# Bir kare süresi payı: düşük kare hızında (10 FPS) eşik iki kare arasında kalıp karşılama hiç yapılmıyordu
			var frame := scene.get_process_delta_time()
			if partner.state == Duelist.St.WINDUP and partner.time_to_impact() < minf(duel.parry_win * 0.6 + frame, duel.parry_win * 0.95):
				duel._block_t0 = duel._now
				duel.blocking = true


# ================================================================ 6 serbest talim

const SPAR_SURE := 75.0
const SPAR_SON := 12.0               # süre dolduğunda önde olana son darbe için verilen ek süre
const SPAR_SAYIM := 25.0             # son bu kadar saniye hedef satırında görünür (sınır görünmüyordu, "dayak yedin" deniyordu)
var _spar_t := 0.0
var _spar_yazi := ""


## Hedef satırı: temiz darbe sayısı, sona doğru kalan süre
func _spar_yaz() -> void:
	var s: String = tr("UI_DRILL_SPAR") % [mini(spar_hits, 4), 4]
	var kalan := ceili(SPAR_SURE - _spar_t)
	if kalan <= SPAR_SAYIM and spar_hits < 4:      # süre dolunca önde olan kazanır: iki sayı da görünür
		s = tr("UI_DRILL_SPAR_SAYIM") % [spar_hits, spar_taken, maxi(kalan, 0)]
	if s != _spar_yazi:
		_spar_yazi = s
		hud.set_objective(s)


func spar(lose := false) -> bool:
	_set_phase("spar")
	if not Stage.fast():
		_anlat_yanda([[teacher_spk, "spar_1"]])
	await place_player(_partner_front() + Vector3(0, 0, 0.6), partner)
	partner.drill = false
	partner.drill_guard = -1
	partner.skill = 0.4
	partner.windup_time = lerpf(0.95, 0.5, partner.skill)
	partner.damage = 7.0
	partner.practice = true
	# Serbest talimde bitirici de olur: sersemleyen arkadaşa E talimi hemen kazandırır (yere serilir, kalkar)
	partner.remove_meta("no_finish")
	if GameState.autotest and GameState.autotest_variant == "sure":      # test: bitiriciyle erken kazanmasın, süre yolu sınansın
		partner.set_meta("no_finish", true)
	if Stage.fast():
		await _anlat([[teacher_spk, "spar_1"], [partner_spk, "p_spar"]])
	else:
		while _anlatiyor:
			await scene.get_tree().process_frame
		_anlat_yanda([[partner_spk, "p_spar"]])      # sözünü kılıcını kaldırırken söyler (on bir saniye karşı karşıya dinleniyordu)
	_start_duel([partner] as Array[Duelist])
	duel.bot_idle = lose
	spar_hits = 0
	spar_fin = ""
	var h0 := duel.hits_taken
	_spar_t = 0.0
	_spar_yazi = ""
	_spar_yaz()
	Audio.sfx("bagir", -3.0, 1.04)
	var cb := func(k: String, _e: Duelist): spar_fin = k
	duel.finished_move.connect(cb)
	var ipucu := false
	spar_taken = 0
	var onde := false          # süre dolduğunda önde: talimi kazandı, son darbeyi indirip bitirir
	var onde_h := 0
	while spar_hits < 4 and spar_fin == "" and (onde or spar_taken < 7) and _spar_t < SPAR_SURE + (SPAR_SON if onde else 0.0):
		await scene.get_tree().process_frame
		if scene.get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		_spar_t += scene.get_process_delta_time()
		spar_taken = duel.hits_taken - h0
		if GameState.autotest and GameState.autotest_variant == "sure" and spar_hits >= 2 and not onde:      # test: önde olan bot durur, süre dolar
			_spar_t = SPAR_SURE
			duel.bot_idle = true
		if _spar_t >= SPAR_SURE and not onde and spar_hits > spar_taken:
			onde = true
			onde_h = spar_hits
			partner.skill = 0.1          # arkadaş nefes nefese: ağır davranır
		if onde and spar_hits > onde_h:
			break
		if onde:
			hud.set_objective(tr("UI_DRILL_SPAR_SON"))
		else:
			_spar_yaz()
		if not ipucu and _spar_t > 45.0:
			ipucu = true
			_bark_h("kick_hint")
	duel.finished_move.disconnect(cb)
	spar_taken = duel.hits_taken - h0
	spar_won = spar_hits >= 4 or spar_fin != "" or onde
	spar_sureyle = onde
	partner.drill = true
	partner.set_meta("no_finish", true)
	duel.bot_idle = false
	while duel.killcam:
		await scene.get_tree().process_frame
	# Dördüncü temiz darbe yere serer (dosya notu ve hoca "yere serdin" diyor; arkadaş ayakta kalıyordu)
	if spar_won and spar_fin == "" and partner.state != Duelist.St.DOWN:
		var it := partner.global_position - player.global_position
		it.y = 0.0
		partner.knock_down((it.normalized() if it.length() > 0.05 else -player.global_transform.basis.z) * 2.0)
	await _wait_up()
	partner.hp = partner.max_hp
	if duel.active:
		duel.stop()
	hud.set_objective("")
	player.frozen = GameState.autotest      # maçtan sonra oyuncu serbesttir, sözler mac_sonu'nda dinlenir (on saniye donuk duruluyordu)
	if GameState.autotest:
		print("DRILL spar won=%s hits=%d fin=%s taken=%d t=%.1f" % [spar_won, spar_hits, spar_fin, spar_taken, _spar_t])
	return spar_won


## Maçın ardındaki sözler: oyuncu serbest dinler, hedef o an konuşanı gösterir; yenilen arkadaş kalkıp gülerek yanına gelir
## (6 m öteden konuşuyordu). satirlar: [[konuşan, anahtar], …]
func mac_sonu(satirlar: Array) -> void:
	player.frozen = false
	if spar_won and is_instance_valid(partner):
		_dinle(partner_spk)
		await Stage.approach(partner, player.global_position, 2.0, 1.6)
		if is_instance_valid(partner):
			partner.body.emote("laugh")
	for s: Array in satirlar:
		_dinle(s[0])
		await hud.say(s[0], s[1])
	hud.set_objective("")


func _dinle(spk: String) -> void:
	var kim: Node3D = partner if spk == partner_spk else (teacher if spk == teacher_spk else null)
	if is_instance_valid(kim):      # Tolga'nın kendi sözünde hedef değişmez
		hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr(spk), kim, 1.9)


var spar_sureyle := false      # talimi süre dolduğunda önde olduğu için kazandı

## Ders sonu özeti (akış şemasının alt satırı)
func summary() -> Dictionary:
	return {"dir": dir_hits, "bumps": guard_bumps, "blocks": blocks, "parries": parries, "kick": kick_ok,
		"kick_down": kick_down, "finisher": finisher, "finishers": fin_done.size(), "fin_kinds": ",".join(fin_done), "spar_hits": spar_hits,
		"spar_taken": spar_taken, "won": spar_won}


func cleanup() -> void:
	if duel and is_instance_valid(duel):
		if duel.active:
			duel.stop()
		duel.queue_free()

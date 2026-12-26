class_name Gunner
extends Node3D
## Düşman tüfekçisi: bekler, nişan alır (fitil parlar, ekranda "TÜFEKÇİ!" ve yön oku), ateş eder.
## Oyuncu nişan başladığı yerden 1,6 m uzaklaştıysa, ateş hattına dik 0,9 m kaydıysa ya da tüfekçiyle arasına görünen bir şey girdiyse (mantlet,
## barikat, duvar, kalkan siperi) kurşun ıskalar. Yoksa can gider (düelloda düellonun canından).
## Tüfekçi Handgun'la vurulabilir (soldier hedef listesine konur): vurulan tüfekçi susar.
## Gövde düellocularla aynı Person: tüfeği iki eliyle omzunda tutar (eller kundakta ve namlunun altında, Rig.reach).
## Yakın dövüş: çarpışma sürerken oyuncu dibine gelirse (kuleye erken çıkmak gibi) hayalet gibi durmaz; tüfeği yere
## atar, yerdeki kılıcı alır ve aynı kişi (aynı yüz, aynı kıyafet) rakip olarak dövüşe katılır. Bölüm de
## draw_sword() ile aynı geçişi sahneler (30o: "Yaklaşma! Bu tüfek dolu!" sonrası). Eskiden tüfekçi silinip yerine
## başka kıyafetli bir düellocu konuyordu ve tüfek göğüste, kollar açık duruyordu.
##   var g := Gunner.spawn(sahne, konum, player, hud)   ·   g.stop()   ·   var d: Duelist = await g.draw_sword()
## Otomatik testte bot uyarı gelince yana adım atar (=lose varyantlarında atmaz).

const Alev := preload("res://scripts/level/namlu_alevi.gd")
const G := preload("res://scripts/ui/gosterge.gd")
const WAIT_MIN := 7.0
const WAIT_MAX := 11.0
const DODGE_DIST := 1.6
const SIDE_DIST := 0.9
const DAMAGE := 22.0

signal joined_melee(d: Duelist)

const ENGAGE_DIST := 2.4

var soldier: Node3D            # gövde (Person; düellocuyla aynı görünüş)
var look: Dictionary = {}
var engaged := false           # kılıca davrandı (yakın dövüş)
var duelist: Duelist           # kılıca davrandıktan sonraki hâli
var player: Player
var hud: Hud
var state := "wait"            # wait | aim | done
var shots := 0
var dodged := 0
var hits := 0
var _t := 0.0
var _aim_from := Vector3.ZERO
var _fuse: OmniLight3D
var _spark: Node3D
var _warn: _Warn
var _rng := RandomNumberGenerator.new()
var _gun: Node3D
var _floor_sword: Node3D
var _gidiyor := false
static var total_dodged := 0      # bölüm boyunca (başarım ve karne)


static func spawn(scene: Node3D, at: Vector3, p: Player, h: Hud, first_wait := 4.0, coat := Color("2f5fa8"), hat := "bork",
		p_look := {}) -> Gunner:
	for eski in scene.get_tree().get_nodes_in_group("gunner_susan"):      # aynı yerde bekleyen susmuş tüfekçi: iki gövde iç içe girmesin
		if (eski as Node3D).global_position.distance_to(at) < 1.5:
			eski.queue_free()
	var g := Gunner.new()
	g.player = p
	g.hud = h
	scene.add_child(g)
	g.global_position = at
	g.look = p_look if not p_look.is_empty() else {"coat": coat, "pants": Color("3a2a22") if hat == "helm" else Color("e8e0d0"),
		"hat": hat, "mustache": true, "skin": Color("d9a07a")}
	var body := Person.new(g.look)
	body.set_meta("no_talk", true)
	body.set_meta("no_chat", true)
	body.set_meta("no_yield", true)
	body.set_meta("climber", true)
	g.soldier = body
	g.add_child(body)
	body.rig.lock += 1            # kollar tüfekte (aşağıda elle)
	g._build_gun()
	g._face(p.global_position)
	g._pose()
	g._rng.seed = int(at.x * 31.0 + at.z * 17.0) + 1453
	g._t = first_wait
	g._build_fuse()
	g._warn = _Warn.new()
	g._warn.gunner = g
	h.add_child(g._warn)
	return g


## Nişan sürerken oyuncu yana atılabilir (Player.dive_ready sayacı; Boşluk + A/D)
var _dive_on := false


func _dive_arm(on: bool) -> void:
	if on == _dive_on or player == null or not is_instance_valid(player):
		return
	_dive_on = on
	player.dive_ready = maxi(0, player.dive_ready + (1 if on else -1))


func _exit_tree() -> void:
	_dive_arm(false)


func stop() -> void:
	_dive_arm(false)
	state = "done"
	if is_instance_valid(_warn):
		_warn.queue_free()
	if GameState.autotest:
		print("GUNNER shots=%d dodged=%d hits=%d" % [shots, dodged, hits])
	if GameState.autotest or engaged or not is_inside_tree() or not is_instance_valid(soldier) or not soldier is Person:
		queue_free()
		return
	_gorunmeyince_git()


## Çarpışma bitti: tüfekçi susar ama yerinde kalır, oyuncunun gözü başka yerdeyken kalkar (gövde göz önünde yok oluyordu)
func _gorunmeyince_git() -> void:
	if _gidiyor:
		return
	_gidiyor = true
	if is_instance_valid(_spark):
		_spark.visible = false
	if is_instance_valid(_fuse):
		_fuse.light_energy = 0.0
	add_to_group("gunner_susan")
	while is_inside_tree() and is_instance_valid(soldier) and (soldier as Person)._goruluyor():
		await get_tree().create_timer(0.3, false).timeout
	queue_free()


## Testte tüfekçi en az bir kez ateş etsin (bot kaçar), sayılar ondan sonra okunur. Oyuncu donukken (replik, bitirici
## kamerası) tüfekçi beklediği için hızlı makinede bot dalgaları ilk atıştan önce bitirebiliyordu (CI'da Bölüm 20 zor
## düzeyde 0/0; yerelde 5-8 atış). Kalan bekleme kısalır, en çok 12 sn beklenir. Oyunda hiçbir şey değişmez.
func settle_test() -> void:
	if not GameState.autotest or shots > 0 or state == "done" or not alive() or not is_inside_tree():
		return
	if state == "wait":
		_t = minf(_t, 0.4)
	var wt := 0.0
	while shots == 0 and state != "done" and alive() and wt < 12.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		wt += get_process_delta_time()


func alive() -> bool:
	return state != "done" and is_instance_valid(soldier) and not soldier.has_meta("gun_down")


## Fitilli el topu: ahşap kundak sağ omuzda, demir namlu ileri; yanında yerde kını boş bir kılıç (kılıca davranınca alır)
func _build_gun() -> void:
	_gun = Node3D.new()
	_gun.name = "Handgun"
	soldier.add_child(_gun)
	_gun.position = Vector3(0.15, 1.36, 0.0)
	Blades.tufek(_gun, -0.115)
	_floor_sword = Node3D.new()
	add_child(_floor_sword)
	_floor_sword.position = Vector3(-0.5, 0.03, 0.25)
	_floor_sword.rotation_degrees = Vector3(90, 35, 0)
	var yer_kilic := Blades.spathion(_floor_sword)
	if GModel.acik():      # yerdeki kılıç da gerçek model (kutu değil), yassı yatar
		EsyaModel.degistir(yer_kilic, "silah/silah_spathion", {"e": [Vector3(1, 0, 0), Vector3(0, 0, 1)]})


func _face(p: Vector3) -> void:
	var to := p - soldier.global_position
	if Vector2(to.x, to.z).length() > 0.01:
		soldier.global_rotation = Vector3(0, atan2(to.x, to.z), 0)


## Nişan duruşu: gövde yan döner (sol omuz önde), baş namlu boyunca bakar; sağ el kundakta, sol el namlunun altında
func _pose() -> void:
	var b := soldier as Person
	if b == null or b._body == null:
		return
	b._body.rotation.y = 0.65
	b._head.rotation.y = -0.6
	b._leg_l.rotation.x = -0.12
	b._leg_r.rotation.x = 0.18
	var xf := b.global_transform
	Rig.reach(b._arm_r, b._elbow_r, xf * Vector3(0.17, 1.3, 0.04), xf.basis * Vector3(0.6, -1.0, -0.3))
	Rig.reach(b._arm_l, b._elbow_l, xf * Vector3(0.15, 1.33, 0.4), xf.basis * Vector3(-0.8, -1.0, 0.0))


## Tüfeği bırakıp kılıca davranır: tüfek yana savrulup yere düşer (orada kalır), eğilip yerdeki kılıcı alır; aynı kişi
## (aynı görünüş, yer, yön) düellocu olur. Döner: sahnedeki Duelist (Duel'e eklenmemiş). opts: "skill", "hp", "name".
## Yakın atış (30o: kulenin tepesine çıkan oyuncu). Tüfek doludur: tüfekçi döner, nişan alır (fitil, "TÜFEKÇİ!"
## uyarısı), aim sn sonra ateşler. Oyuncu nişan aldığı yerden yana çekilirse (SIDE_DIST) ya da uzaklaşırsa
## (DODGE_DIST) ıskalar; vurulursa can gider, sendeler. Sonra boş tüfeği atıp kılıca davranmak mantıklıdır
## (draw_sword). Eskiden "Bu tüfek dolu!" deyip hiç ateş etmeden tüfeği yere atıyordu. Döner: vurdu mu.
func point_blank(aim := 1.2) -> bool:
	if not is_inside_tree() or not is_instance_valid(soldier) or soldier.has_meta("gun_down") or engaged:
		return false
	var s0 := shots
	var h0 := hits
	state = "aim"
	_dive_arm(true)      # "Yana atıl (Boşluk + A/D)" uyarısı burada da doğru olsun (yalnız zıplanıyordu)
	_t = aim
	_aim_from = player.global_position
	_spark.visible = true
	Audio.stinger("warn", -6.0)
	Audio.sfx("fuse_burn", -10.0, 1.6)
	if GameState.autotest and not GameState.autotest_variant.ends_with("lose"):
		_bot_dodge()
	var wt := 0.0
	while shots == s0 and alive() and wt < aim + 4.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		wt += get_process_delta_time()
	_dive_arm(false)
	state = "done"
	_spark.visible = false
	_fuse.light_energy = 0.0
	return hits > h0


func draw_sword(opts := {}) -> Duelist:
	if duelist:
		return duelist
	engaged = true
	state = "done"
	if is_instance_valid(_warn):
		_warn.queue_free()
	_spark.visible = false
	_fuse.light_energy = 0.0
	var b: Person = soldier as Person if is_instance_valid(soldier) else null
	var par := get_parent() as Node3D
	if b == null or not is_instance_valid(b) or par == null:
		return null
	# Yeni ateş ettiyse geri tepmeyi bir an omuzda tutar (tüfek patladığı karede elinden düşüyordu)
	var kalan := 0.45 - (Time.get_ticks_msec() - _ates_ms) / 1000.0
	if _ates_ms > 0 and kalan > 0.0:
		await get_tree().create_timer(kalan, false).timeout
		if not is_instance_valid(b) or not is_instance_valid(par):
			return null
	Audio.sfx("kilic_cek", -5.5, 1.14)
	if is_instance_valid(_gun):
		var gx := _gun.global_transform
		_gun.get_parent().remove_child(_gun)
		par.add_child(_gun)
		_gun.global_transform = gx
		var land := b.global_position + b.global_basis.x * 0.85 + b.global_basis.z * 0.25 + Vector3(0, 0.05, 0)
		var tw := _gun.create_tween().set_parallel()
		tw.tween_property(_gun, "global_position", land, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(_gun, "global_rotation", Vector3(0, b.global_rotation.y + 1.3, PI * 0.5), 0.35)
		tw.finished.connect(func(): Audio.sfx("demir", -6.5, 0.86))
	# Duruşu bırakır, eğilip yerdeki kılıcı alır
	b._body.rotation.y = 0.0
	b._head.rotation.y = 0.0
	b.rig.lock = maxi(0, b.rig.lock - 1)
	b.set_activity("lean_down")
	await get_tree().create_timer(0.55, false).timeout
	if is_instance_valid(_floor_sword):
		_floor_sword.visible = false
	Audio.sfx("kilic_cek", -8.5, 1.24)
	b.set_activity("")
	await get_tree().create_timer(0.15, false).timeout
	if not is_instance_valid(b) or not is_instance_valid(par):
		return null
	var d := StoryDuel.make(par, player, {"pos": b.global_position, "look": look, "govde": b, "blade": "spathion", "shield": false,
		"name": opts.get("name", b.get_meta("spk", "SPK_DEFENDER")), "skill": opts.get("skill", 0.5), "hp": opts.get("hp", 70.0)},
		float(opts.get("skill", 0.5)), false)
	# Tüfekçinin kendi gövdesi dövüşür: göz önünde silinip yerine benzeri kurulmaz (scripts/combat/devir.gd)
	var at := b.global_transform
	preload("res://scripts/combat/devir.gd").al(d, b, par)
	d.devir = {}                  # geri verilmez: tüfeğine dönmez
	b.remove_meta("climber")
	soldier = null
	d.position = at.origin
	par.add_child(d)
	d.global_position = at.origin
	d.global_rotation = Vector3(0, at.basis.get_euler().y, 0)
	duelist = d
	return d


## Çarpışma sürerken oyuncu dibine geldi: kılıca davranıp o çarpışmaya rakip olarak katılır. Nişandaysa önce
## ateşler (dolu tüfeği ateşlemeden yere atıyordu): nişan aldığı yerden uzaklaşarak gelen ıskalanır.
func _engage() -> void:
	var duel := get_tree().get_first_node_in_group("active_duel") as Duel
	if duel == null or not duel.active:
		return
	engaged = true
	if state == "aim":
		_fire()
		state = "wait"
		await get_tree().create_timer(0.35, false).timeout
		if not is_instance_valid(duel) or not duel.active or not alive():
			return
	var d := await draw_sword()
	if d == null or not is_instance_valid(duel) or not duel.active:
		return
	duel.add_enemy(d)
	for m in (get_tree().current_scene if get_tree().current_scene else get_tree().root).find_children("Melee*", "", true, false):
		if m is Melee and (m as Melee).duel == duel:
			(m as Melee).add_foe(d)
	if GameState.autotest:
		print("GUNNER_ENGAGED shots=%d" % shots)
	joined_melee.emit(d)


func _build_fuse() -> void:
	_fuse = OmniLight3D.new()
	_fuse.light_color = Color("ff9a30")
	_fuse.omni_range = 3.0
	_fuse.light_energy = 0.0
	add_child(_fuse)
	_fuse.position = Vector3(0.15, 1.45, 0.6)
	_spark = Alev.kor(self, _fuse.position, 0.007)      # horozdaki fitilin koru (namlunun ucunda mum alevi gibi duruyordu)
	_spark.visible = false


## Namlunun ağzı: tüfeğin kendisinden (gövde dönünce, tüfek kalkınca ağız da oynar)
func _muzzle() -> Vector3:
	if is_instance_valid(_gun) and _gun.is_inside_tree():
		return _gun.global_transform * Vector3(0, 0.03, -0.115 + 1.15)
	return soldier.global_position + soldier.global_transform.basis * Vector3(0.15, 1.39, 1.16)


var _siperde := 0
var _ates_ms := 0


func _process(delta: float) -> void:
	if state == "done" or player == null:
		return
	if not alive():
		_spark.visible = false
		_fuse.light_energy = 0.0
		state = "done"
		_dive_arm(false)
		return
	var kf := _gun.get_node_or_null("Fitil") as Node3D if is_instance_valid(_gun) else null
	_spark.global_position = kf.global_position if kf else _muzzle()
	_fuse.global_position = _spark.global_position + Vector3(0, 0.06, 0)
	if _spark.visible:      # nişanda üfleyip parlatır: oyuncu kızıl noktayı uzaktan da görür
		Alev.kor_guc(_spark, 5.0 + 1.5 * sin(Time.get_ticks_msec() * 0.03))
	# Oyuncu kıpırdayamazken (replik, bitirici kamerası) tüfekçi ateş etmez: nişanı tutar, oyuncu çözülünce kısa bir payla
	# ateşler. Savunmasız oyuncuyu vurmak haksızdı; testte de kaçma botu o arada kımıldayamıyordu (26o'da ara sıra 0/2).
	# Dibine gelen oyuncu: kılıca davranır (testte en az bir atıştan sonra: tüfekçi sayıları ölçülsün)
	if not engaged and not player.frozen and (shots > 0 or not GameState.autotest):
		var d := player.global_position - soldier.global_position
		if Vector2(d.x, d.z).length() < ENGAGE_DIST and absf(d.y) < 1.6:
			var duel := get_tree().get_first_node_in_group("active_duel") as Duel
			if duel and duel.active:
				_engage()
				return
	var held := player.frozen or player.pinned or _killcam() or (hud != null and hud.is_faded())      # karanlıkta kurşun gelmez
	if state == "tut":      # gözdağı: namlu oyuncuda, ateş etmez (konuşurken yana bakıyordu); sahne verir, point_blank bitirir
		_face(player.global_position)
		_pose()
		return
	if held and state == "wait":
		_pose()
		return
	_face(player.global_position)
	_pose()
	_t -= delta
	if held and state == "aim":
		_t = maxf(_t, 0.45)
	match state:
		"wait":
			if _t <= 0.0 and not GameState.autotest and _blocked(_muzzle()):
				# Oyuncu siperde: uyarı ve nişan sesi yok (siperdeyken de "TÜFEKÇİ! siper al" çıkıyordu). Bekler; hep siperdeyse
				# arada bir sipere sıkar (kurşun taşa), atış sayısı bölümde takılmaz
				_t = 2.0
				_siperde += 1
				if _siperde >= 4:
					_siperde = 0
					_aim_from = player.global_position
					_fire()
					_t = _rng.randf_range(WAIT_MIN, WAIT_MAX)
				return
			if _t <= 0.0:
				_siperde = 0
				state = "aim"
				_dive_arm(true)
				_t = GameState.diff("gun_aim")
				_aim_from = player.global_position
				_spark.visible = true
				Audio.stinger("warn", -6.0)
				Audio.sfx("fuse_burn", -10.0, 1.6)
				if GameState.autotest and not GameState.autotest_variant.ends_with("lose"):
					_bot_dodge()
		"aim":
			_fuse.light_energy = 2.0 + 1.5 * sin(Time.get_ticks_msec() * 0.03)
			if _t <= 0.0:
				_dive_arm(false)
				_fire()
				state = "wait"
				_t = _rng.randf_range(WAIT_MIN, WAIT_MAX)


## Bu noktada ayak hizasının 0,8 m altında zemin var mı (oyuncunun kendisi sayılmaz).
func _floor_at(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.4, 0), p + Vector3(0, -0.8, 0), 1)
	q.exclude = [player.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _killcam() -> bool:
	var d := get_tree().get_first_node_in_group("active_duel") as Duel
	return d != null and d.killcam


func _fire() -> void:
	shots += 1
	GameState.combat_add("gunner_shots")
	_spark.visible = false
	_fuse.light_energy = 0.0
	var at := _muzzle()
	_ates_ms = Time.get_ticks_msec()
	# Alev ve duman namlunun baktığı yöne çıkar (oyuncunun ayağına, yere doğru çıkıyordu)
	var ileri := _gun.global_transform.basis.z.normalized() if is_instance_valid(_gun) else (player.global_position + Vector3(0, 1.3, 0) - at).normalized()
	Handgun.blast_fx(get_parent() as Node3D, at, ileri, -8.0, 0.75, 1.0)
	var moved := Vector2(player.global_position.x - _aim_from.x, player.global_position.z - _aim_from.z).length()
	# Ateş hattına dik kayma: kurşun eski yere gider; bir gövde genişliği yana çekilen kurtulur (dar sur yolunda da)
	var line := _aim_from - at
	line.y = 0.0
	var shift := player.global_position - _aim_from
	shift.y = 0.0
	var perp := (shift - line.normalized() * shift.dot(line.normalized())).length() if line.length() > 0.1 else 0.0
	# Merdivende atılınmaz: yana sarkan kurtulur (uyarı da onu söyler)
	var sarkti := player.ladder != null and absf(player.ladder_side) >= 0.3
	if moved >= DODGE_DIST or perp >= SIDE_DIST or sarkti or _blocked(at):
		dodged += 1
		GameState.combat_add("dodged")
		GameState.bump_stat("gunner_dodged")
		total_dodged += 1
		Vfx.dust(get_parent() as Node3D, _aim_from + Vector3(0, 0.1, 0), 0.3)
		Audio.sfx("kursun", -8.0, 1.42)          # kurşun taşa
		return
	hits += 1
	if GameState.autotest:
		print("GUNNER_HIT moved=%.2f perp=%.2f aim=%s now=%s" % [moved, perp, _aim_from.snapped(Vector3.ONE * 0.1),
			player.global_position.snapped(Vector3.ONE * 0.1)])
	GameState.combat_add("gunner_hits")
	var dmg := DAMAGE
	var duel := get_tree().get_first_node_in_group("active_duel") as Duel
	if duel and duel.active:
		duel.external_hit(dmg, at)
	else:
		player.hurt(dmg, at)
		player.stagger(0.6)


## Tüfekçiyle oyuncunun göğsü arasında görünen bir engel var mı (görünmez sınır duvarları ve karakterler sayılmaz)
func _blocked(from: Vector3) -> bool:
	var to := player.global_position + Vector3(0, 1.2, 0)
	var space := get_world_3d().direct_space_state
	var ex: Array[RID] = [player.get_rid()]
	for _i in 6:
		var q := PhysicsRayQueryParameters3D.create(from + (to - from).normalized() * 0.6, to)
		q.exclude = ex
		q.collision_mask = 1
		var r := space.intersect_ray(q)
		if r.is_empty():
			return false
		var col := r["collider"] as CollisionObject3D
		if col == null:
			return false
		var visible_mesh := false
		for c in col.get_children():
			if c is VisualInstance3D and (c as VisualInstance3D).visible:
				visible_mesh = true
		if not visible_mesh or col.is_in_group("persons"):
			ex.append(col.get_rid())
			continue
		return true
	return false


## Bot: uyarı gelince en çok kaçış sağlayan açık yöne koşar (_bot_dir). Eskiden önce rastgele bir yana, takılınca öbür
## yana, sonra ateş hattı boyunca deniyordu: 2 m'lik sur yolunda yanlar dar, yön değiştirirken nişan süresi bitiyordu
## (26o "gunner=0/2", yük altında).
func _bot_dodge() -> void:
	# Fragman: önce namluya bakar, tepki süresi kadar bekler, sonra atılır (pencere nişanla açılıyor; anında atılınca
	# tüfekçi kadraja hiç girmiyordu). Testte bekleme yok.
	if GameState.flags.get("trailer", false) and is_instance_valid(soldier):
		player.face((soldier as Node3D).global_position + Vector3(0, 1.5, 0))
		var bekle := minf(0.6, _t * 0.4)
		var w := 0.0
		while w < bekle and state == "aim":
			await get_tree().process_frame
			if get_tree().paused:      # menüde süre işlemez
				continue
			if not is_instance_valid(player):
				return
			w += get_process_delta_time()
	var line := player.global_position - global_position
	line.y = 0.0
	line = line.normalized()
	var origin := player.global_position
	var dir := _bot_dir(origin, line)
	var steps := 0
	# Önce oyuncunun da yaptığı gibi yana atılır (fragmanda ve testte görünür); yetmezse adım adım devam eder
	if player.dive(dir):
		while is_instance_valid(player) and player.diving() and state == "aim":
			await get_tree().process_frame
	# Ateşe kadar nişan alınan yerden uzak kal: düello botu oyuncuyu rakibine geri çekerse yeniden kaç (eskiden 24
	# karede bırakıyordu, atış anında eski yere dönmüş oluyordu). Uzaklık hep nişan alınan yerden ölçülür.
	while is_instance_valid(player) and state == "aim":
		await get_tree().process_frame
		if not is_instance_valid(player) or state != "aim":
			return
		var moved := Vector2(player.global_position.x - origin.x, player.global_position.z - origin.z).length()
		if moved >= DODGE_DIST + 0.3 or steps >= 240:
			continue
		steps += 1
		# Adım oyun zamanıyla (koşu hızı): kare başına sabit 0,27 m yük altındaki makinede (testte zaman 3 kat, kare hızı
		# düşük) nişan süresine 3-4 kare düşünce 1 m bile kaçamıyordu
		var step := clampf(get_process_delta_time() * 6.0, 0.27, 0.8)
		var before := player.global_position
		player.move_and_collide(dir * step)
		# Takıldıysa (rakip, mazgal, köşe) bulunduğu yerden yeniden ölç
		if player.global_position.distance_to(before) < 0.08:
			dir = _bot_dir(origin, line)


## Kaçış yönü: on altı yönde 2 m'lik deneme adımı (katıya ya da birine çarpınca durur, ayağının altı boşalınca kesilir:
## bot surdan aşağı yürümesin); varılan yerin nişan yerinden uzaklığı (DODGE_DIST) ya da ateş hattından yana kayması
## (SIDE_DIST) ölçülür, en iyisi seçilir.
func _bot_dir(origin: Vector3, line: Vector3) -> Vector3:
	var best := line.cross(Vector3.UP)
	var best_s := -1.0
	var p := player.global_position
	for j in 16:
		var d := line.rotated(Vector3.UP, j * TAU / 16.0)
		var col := player.move_and_collide(d * 2.0, true)
		var reach := 2.0 if col == null else col.get_travel().length()
		var r := 0.0
		while r + 0.25 <= reach and _floor_at(p + d * (r + 0.25)):
			r += 0.25
		var e := p + d * r - origin
		e.y = 0.0
		var side := (e - line * e.dot(line)).length()
		var sc := maxf(e.length() / DODGE_DIST, side / SIDE_DIST)
		if sc > best_s + 0.01:
			best_s = sc
			best = d
	return best


## Ekran uyarısı: "TÜFEKÇİ!" yazısı ve tüfekçi ekran dışındaysa kenarda kırmızı ok, ekrandaysa üstünde halka
class _Warn extends Control:
	var gunner: Gunner

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(gunner) or gunner.state != "aim" or not gunner.alive():
			return
		var cam := gunner.player.camera
		var vs := get_viewport_rect().size
		var c := vs * 0.5
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.02)
		var col := Color(1.0, 0.25, 0.15, pulse)
		var font := ThemeDB.fallback_font
		# Sol üstteki HEDEF kutusunun (üç satıra kadar) altında: 0,24'te kutunun sağ ucuna biniyordu (görsel denetim: 30O)
		# Yazı tuş ipucunu da taşıdığı için (Boşluk + A/D) geniş: dar ekranda punto küçülür, satır taşmaz
		var w := minf(1100.0, vs.x - 40.0)
		var fs := 30 if w >= 1000.0 else 24
		var tp := Vector2(c.x - w * 0.5, vs.y * 0.33)
		# Düelloda yana atılma yok (A/D vuruş yönü): eski uyarı
		var key := "UI_GUNNER_WARN_DUEL" if gunner._killcam() or gunner.get_tree().get_first_node_in_group("active_duel") else "UI_GUNNER_WARN"
		if gunner.player.ladder != null:
			key = "UI_GUNNER_WARN_LADDER"
		var yazi := GameState.pad_text(tr(key))        # kolda "(A + L◀▶)"
		G.yazi_zemin(self, font, tp, yazi, fs, Color(1.0, 0.5, 0.34).lerp(Color(1.0, 0.72, 0.55), pulse - 0.2), w)
		var p := gunner._muzzle()
		var local := cam.global_transform.basis.inverse() * (p - cam.global_position)
		if local.z < 0.0:
			var sp := cam.unproject_position(p)
			if Rect2(Vector2.ZERO, vs).grow(-20).has_point(sp):
				draw_arc(sp, 26.0, 0.0, TAU, 24, col, 3.0)
				return
		var ang := atan2(local.z if local.z > 0.0 else -local.y, local.x)
		if local.z < 0.0:
			ang = atan2(-local.y, local.x)
		var dv := Vector2(cos(ang), sin(ang))
		var e := c + dv * minf(c.x, c.y) * 0.85
		var s := 34.0
		var pts := PackedVector2Array([e + dv * s, e + dv.rotated(2.5) * s * 0.7, e + dv.rotated(-2.5) * s * 0.7])
		draw_colored_polygon(pts, col)

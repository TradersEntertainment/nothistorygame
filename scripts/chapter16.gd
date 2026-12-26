extends Node3D
## Bölüm 16 — Gıdak (gizli · Sinerji). CHAPTERS Bölüm 16.
##
## Koşul: Bölüm 13'te pencere kaçmak üzere (13.2 olacak) ve Sinerji Tolga'yla birlikte (Bizans yolu, 4b).
## Oyuncu 90 saniyeliğine Sinerji olur. Kamera tavuk yüksekliğinde. Telsiz-Kumanda Tolga'nın elinden
## düşmüştür; Hasan ile Hüseyin Tolga'yı (yanlış anlayıp) mutfağa taşımaktadır.
## Amaç: kırmızı düğmeyi üç kez gagalamak. Engeller: devriye gezen Hasan ile Hüseyin (yakalarlarsa
## başa), bir kedi (kovalar), bir çuval leblebi (dikkat dağıtıcı: yersen biter).
##   16.1 Düğme gagalandı → 13.6 (T1, Sinerji 2026'ya gelir) · 16.2 Leblebiye yenik düştü / süre bitti → 13.2
##   --autotest[=leb|late]   (varsayılan: 16.1)

const Esya := preload("res://scripts/level/buro_esya.gd")
const TIME := 90.0
const START := Vector3(-11.0, 0.0, 10.0)
const REMOTE := Vector3(11.0, 0.0, -7.0)
const SACK := Vector3(4.3, 0.0, 3.1)      # KARARLAR: yolun ikinci yarısında, yürüyüş yolunun kenarında (kadraj dışındaydı; sonra odun yaran erin ardında kaldı, kimse görmüyordu)
const TOLGA_CARRY := Vector3(4.0, 0.0, 14.0)
## Omuzda taşıma: iki muhafızın ortaya uzaklığı, Tolga'nın omuz çizgisine yan kayması ve gövde ekseninin yüksekliği
const CARRY_GAP := 0.5
const CARRY_SIDE := 0.42
const CARRY_Y := 1.58

var day: CampDay
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _time := TIME
var _pecks := 0
var _caught := 0
var hasan: Soldier
var huseyin: Soldier
var cat: Node3D
var tolga_npc: Person
var remote: Node3D
var _red: MeshInstance3D
var _t := 0.0
var _step_t := 0.0        # muhafız adımı
var _blink_on := false    # kırmızı ışık yandığı an bip
var _tick_s := -1         # son saniyelerde tik
var _elapsed := 0.0       # gerçek geçen süre (yakalanma cezası sayılmaz)
var _beak: Node3D         # Sinerji'nin gagası: kadrajın altında, gagalarken ileri uzanır
var _cat_target := Vector3.ZERO
var _cat_geri := 0.0            # pençeden sonra kedinin geri çekildiği süre
var _yaw := 0.0           # devriye yönü: dönüşte yumuşak döner (eskiden 180° sıçrıyordu)
var _last_pt := 0.0
var _shove := Vector3.ZERO  # kedinin itişi: birkaç karede, duvara çarparak
var _respawning := false
var _red_dead := false


func _ready() -> void:
	GameState.snapshot(16)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	player.eye_height = 0.32
	player.eye_rest = 0.32
	player.speed_mult = 0.9
	player.step_voice = "chicken"
	add_child(player)
	player.interacted.connect(func(_id: String): pass)
	player.frozen = true
	hud.set_fez(false)
	hud.set_signal(0)
	hud.set_cinematic(true)
	day = CampDay.new()
	add_child(day)
	if day.ring_node:
		day.ring_node.queue_free()
	day.goat.chase = null
	day.meydan_doldur()      # gündüz ordugâhı: yük indirenler, kilimde yiyenler
	# Tavuk hattatla konuşmaz, okçuluk oynamaz: ordugâhın Tolga'ya ait etkileşimleri kapalı
	for b in get_tree().get_nodes_in_group("interact_govde"):
		if day.is_ancestor_of(b) and b is CollisionObject3D:
			(b as CollisionObject3D).collision_layer = 0
	_build()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	# Yerdeki Telsiz-Kumanda: yanıp sönen kırmızı düğme
	remote = Node3D.new()
	remote.position = REMOTE
	add_child(remote)
	var rg := Node3D.new()      # gövde: onaylı telsiz-kumanda modeli, sırtüstü yatar (düz kutuydu)
	remote.add_child(rg)
	Props.box(rg, Vector3(0.16, 0.06, 0.3), Vector3(0, 0.03, 0), Color("2a2d34"))
	Props.cyl(rg, 0.01, 0.2, Vector3(0.05, 0.08, -0.14), Color("1a1a1e"), Vector3(70, 0, 0), 4)
	EsyaModel.degistir(rg, "esya_telsiz_kumanda2", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1),
		"kutu": AABB(Vector3(-0.08, 0.0, -0.24), Vector3(0.16, 0.06, 0.39))})
	_red = Props.cyl(remote, 0.04, 0.03, Vector3(0, 0.075, 0.05), Color("ff3030"), Vector3.ZERO, 8, -1.0, 2.0)
	_red.material_override = Props.mat(Color("ff3030"), 2.5, false, "", false)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 0.3, 0)
	glow.light_color = Color("ff4040")
	glow.light_energy = 1.5
	glow.omni_range = 3.0
	remote.add_child(glow)
	# Leblebi çuvalı (ağzı açık, etrafa dökülmüş)
	# Çul çuval: aşağıda geniş, ağzı açık ve kıvrık, içi tepeleme leblebi
	if Esya.acik():
		Esya.leblebi_cuvali(self, SACK)
	else:
		var sk := Props.cyl(self, 0.42, 0.7, SACK + Vector3(0, 0.35, 0), Color.WHITE, Vector3.ZERO, 10, 0.34)
		Props.set_pattern(sk, Color("b89868"), "wood")
		Props.cyl(self, 0.37, 0.1, SACK + Vector3(0, 0.72, 0), Color("a88858"), Vector3.ZERO, 10, 0.4)
		Props.ball(self, 0.33, SACK + Vector3(0, 0.74, 0), Color("e8d0a0"), Vector3(1, 0.45, 1), 10)
		for i in 10:
			var ta := i * TAU / 10.0
			Props.ball(self, 0.045, SACK + Vector3(cos(ta) * 0.22, 0.86, sin(ta) * 0.22), Color("f0dcae"), Vector3.ONE, 5)
		for i in 14:
			var a := i * 0.9
			Props.ball(self, 0.05, SACK + Vector3(cos(a) * (0.6 + i * 0.04), 0.05, sin(a) * (0.6 + i * 0.04)), Color("e8d8a8"), Vector3.ONE, 5)
		Props.label(self, "LEBLEBİ", SACK + Vector3(0, 0.4, 0.43), 26, Color("5a3a24"), Vector3(-6, 0, 0), 0.6)
		Props.label(self, "LEBLEBİ", SACK + Vector3(0, 0.4, -0.43), 26, Color("5a3a24"), Vector3(6, 180, 0), 0.6)
	_yer_izleri()
	# Hasan ile Hüseyin: Tolga'yı omuzlarında taşıyorlar (yanlış anlamış, "hasta" sanıyorlar)
	hasan = Soldier.new(Color("b3262d"), "stand", "bork")
	hasan.set_meta("spk", "SPK_HASAN")
	huseyin = Soldier.new(Color("2f5fa8"), "stand", Soldier.huseyin_hat())
	huseyin.set_meta("spk", "SPK_HUSEYIN")
	add_child(hasan)
	add_child(huseyin)
	# Arka arkaya yürürler, Tolga ikisinin sağ omzunda: sağ el yükü tutar (Rig "carry" + omuz yükü)
	for g: Soldier in [hasan, huseyin]:
		g.set_meta("shoulder_load", true)
		g.rig.activity = "carry"
	tolga_npc = Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez" if GameState.flags.get("fez", true) else "none", "skin": Color("e6ad88")})
	add_child(tolga_npc)
	# Sırt üstü, kaskatı (hasta sanılıyor): yürümez, kolları yanında
	tolga_npc.set_activity("lie")
	tolga_npc.rig.lock += 1
	# Kedi: turuncu, tombul, kararlı. CANLI (kalite notu 32): canli_kit kedisi (kesit halkalı gövde, yuvarlak baş, dik
	# kulak, kuyruk); kutu yok. Boyu eskisi gibi (gövde ~0,45 m), düğüm ve davranış aynı.
	cat = Node3D.new()
	add_child(cat)
	var kk: Dictionary = preload("res://scripts/world/ist/canli_kit.gd").dugum("kedi", {"renk": Color("e08a3a"), "H": 0.34, "lod": 0, "birlestir": ["kulak", "boyun", "bas", "d"], "golge": false})
	cat.add_child(kk["root"])
	_place_actors(0.0)


## Meydanın toprağı düz boş levhaydı (göz tavuk boyunda, yere çok yakın): çuvalı getiren arabanın izi, çarık, nal, tavuk ve kedi
## izleri, saman, yarı gömülü taş, kırık testi ile ip. Hepsi çarpışmasız.
func _yer_izleri() -> void:
	var Iz := preload("res://scripts/level/zemin_iz.gd")
	var g: Vector3 = Iz.gunes(day)
	var hf := func(x: float, z: float) -> float: return CampDay.height(x, z)
	Iz.teker(self, [Vector3(-19.0, 0, 17.5), Vector3(-11.0, 0, 15.6), Vector3(-4.2, 0, 14.2), Vector3(2.0, 0, 11.6), Vector3(8.0, 0, 6.5), Vector3(13.0, 0, 0.5)], g, hf)
	Iz.teker(self, [Vector3(-15.0, 0, 6.0), Vector3(-6.0, 0, 5.2), Vector3(3.0, 0, 2.4), Vector3(9.0, 0, -4.0), Vector3(12.5, 0, -12.0)], g, hf, 1.18)
	var l: Array = []
	Iz.yuru(l, [Vector3(4.0, 0, 14.0), Vector3(5.2, 0, 8.4), Vector3(6.0, 0, 2.2)], 0, 161)
	Iz.yuru(l, [Vector3(6.4, 0, 1.6), Vector3(7.6, 0, -1.4), Vector3(9.8, 0, -4.8)], 0, 162)
	Iz.yuru(l, [Vector3(-3.6, 0, 11.6), Vector3(-5.4, 0, 7.0), Vector3(-4.2, 0, 1.0), Vector3(0.6, 0, -5.0), Vector3(8.6, 0, -7.6)], 0, 163, 0.7)
	Iz.yuru(l, [Vector3(-13.0, 0, 12.0), Vector3(-7.0, 0, 11.0), Vector3(-1.0, 0, 7.4), Vector3(5.0, 0, 6.6), Vector3(12.0, 0, 8.0)], 0, 164, 0.7)
	Iz.yuru(l, [Vector3(-19.0, 0, 17.6), Vector3(-11.0, 0, 15.7), Vector3(-4.2, 0, 14.3), Vector3(2.0, 0, 11.7), Vector3(8.0, 0, 6.6), Vector3(13.0, 0, 0.6)], 1, 165, 0.9)
	Iz.yuru(l, [START, Vector3(-8.0, 0, 8.6), Vector3(-5.6, 0, 7.8), Vector3(-1.0, 0, 5.4), Vector3(3.0, 0, 2.4), Vector3(4.9, 0, 1.2)], 2, 166, 0.95)
	Iz.yuru(l, [Vector3(5.9, 0, -0.2), Vector3(7.2, 0, -2.6), Vector3(8.6, 0, -4.4), Vector3(10.4, 0, -6.4)], 2, 167, 0.9)
	Iz.yuru(l, [Vector3(13.0, 0, -5.4), Vector3(11.8, 0, -6.2), Vector3(10.4, 0, -7.6), Vector3(9.2, 0, -6.6), Vector3(11.0, 0, -5.6), Vector3(12.8, 0, -7.0)], 3, 168, 0.95)
	Iz.izler(self, l, g, hf)
	var dip := SACK + Vector3(0, 0, 0)
	Iz.saman(self, [[dip, 1.5, 150], [dip + Vector3(-1.6, 0, 1.6), 1.0, 90], [START + Vector3(1.2, 0, -0.9), 1.6, 130], [Vector3(-6.6, 0, 9.4), 1.3, 90], [Vector3(-1.0, 0, 6.6), 2.2, 110],
		[Vector3(3.6, 0, 9.8), 1.8, 90], [Vector3(6.4, 0, 1.6), 1.7, 90], [REMOTE + Vector3(-1.0, 0, 0.9), 1.5, 110], [REMOTE + Vector3(1.6, 0, -1.4), 1.2, 70]], 1601, Color("a58a55"), Color("d6bf88"), Vector2(0.05, 0.16), hf)
	Iz.tas(self, [[dip + Vector3(0.4, 0, 0.6), 2.6, 46, 0.012, 0.055], [START + Vector3(1.0, 0, -0.5), 2.6, 46, 0.012, 0.06], [Vector3(-5.0, 0, 6.6), 3.6, 60, 0.014, 0.085], [Vector3(2.4, 0, 6.4), 3.8, 60, 0.014, 0.08],
		[Vector3(7.4, 0, -1.2), 3.4, 50, 0.014, 0.08], [REMOTE, 2.8, 56, 0.012, 0.06]], 1602, hf)
	Iz.dokuntu(self, Vector3(-7.7, 0, 8.6), 1603)
	Iz.dokuntu(self, Vector3(3.1, 0, 7.3), 1604)
	Iz.dokuntu(self, REMOTE + Vector3(-2.3, 0, 1.5), 1605)



## Devriye: Hasan ile Hüseyin (Tolga omuzlarında) sahanın ortasında gidip gelir; kedi kumandanın çevresinde döner.
func _place_actors(t: float) -> void:
	# Yol doğuya ve güneye alındı: direğin (0, -4), PAZAR tabelasının ve kilimdekilerin içinden geçiyorlardı. Hız aynı.
	var gz := 4.4 + sin(t * 0.8) * 4.8
	var gx := 0.9 + sin(t * 0.3) * 1.6
	# Yürüyüş yönü hızdan; dönüşte ikisi birlikte, ortadaki Tolga'yla yay çizerek döner
	var vel := Vector2(cos(t * 0.3) * 0.48, cos(t * 0.8) * 3.84)
	var target_yaw := atan2(vel.x, vel.y)
	var dt := clampf(t - _last_pt, 0.0, 0.1)
	_last_pt = t
	_yaw = target_yaw if t == 0.0 else lerp_angle(_yaw, target_yaw, clampf(dt * 2.2, 0.0, 1.0))
	var yaw := _yaw
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))      # askerin yerel +X'i: yükün durduğu omuz
	var mid := Vector3(gx, 0, gz)
	hasan.position = mid + fwd * CARRY_GAP
	huseyin.position = mid - fwd * CARRY_GAP
	hasan.rotation.y = yaw
	huseyin.rotation.y = yaw
	# Ayaklar önde, baş arkada; yüzü göğe; sırtı iki omzun üstünde
	var up := -fwd
	var face := Vector3.UP
	tolga_npc.transform = Transform3D(Basis(up.cross(face), up, face), mid + fwd * 0.64 + side * CARRY_SIDE + Vector3(0, CARRY_Y, 0))
	# Kedi açık yanda gidip gelir (45°-240°): tam turda çadırın bezinden girip çıkıyor, masanın altından geçiyordu
	var ca := deg_to_rad(142.5) + 1.7 * sin(t * 0.53)
	_cat_target = REMOTE + Vector3(cos(ca) * 3.2, 0, sin(ca) * 3.2)
	if t == 0.0 or phase != "free":
		cat.position = _cat_target
		cat.rotation.y = -ca


func _process(delta: float) -> void:
	if not _elde:
		_t += delta            # tavuğu tutan muhafız durur
	if _red:
		var on := fmod(_t, 0.6) < 0.4 and not _red_dead
		_red.visible = on
		# Yaklaşınca kumanda da bipler (düğme yalnız ışıktan bulunuyordu)
		if on and not _blink_on and phase == "free" and player.global_position.distance_to(REMOTE) < 7.0:
			Audio.sfx_at("radio_beep", remote, -22.0)
		_blink_on = on
	if phase in ["lost", "intro"]:
		_place_actors(_t)          # açılışta ve kayıpta sahne donmaz: devriye sürer
		_move_cat(delta)
	if phase != "free":
		return
	_place_actors(_t)
	_move_cat(delta)
	_tavuk_isi(delta)
	if _shove.length() > 0.05:
		player.move_and_collide(_shove * delta)
		_shove = _shove.move_toward(Vector3.ZERO, delta * 22.0)
	_time -= delta
	_elapsed += delta
	hud.set_chase(tr("UI_CH16_TIME") % maxi(0, int(ceil(_time))), 1.0 - _time / TIME)
	# Son on saniye: her saniye tik, son üçte uyarı
	var sec := int(ceil(_time))
	if sec <= 10 and sec != _tick_s and sec > 0:
		_tick_s = sec
		if sec <= 3:
			Audio.stinger("warn", -4.0)
		else:
			Audio.sfx("timer_tick", -10.0)
	var p := player.global_position
	# Muhafızlar yükle ağır adımlarla yürür: yaklaşınca duyulur (yakalanma uyarısız geliyordu)
	_step_t -= delta
	if _step_t <= 0.0:
		_step_t = 0.42
		for g in [hasan, huseyin]:
			if p.distance_to(g.position) < 9.0:
				Audio.sfx_at("footstep_grass_%d" % randi_range(1, 4), g, -8.0)
	# Muhafızlar yakalarsa: başa (Hüseyin tavukları sever)
	for g in [hasan, huseyin]:
		if not _respawning and Vector2(p.x - g.position.x, p.z - g.position.z).length() < 1.3:
			_caught += 1
			_time -= 8.0
			# Replikler kişiye yazılı: 1-2 Hasan ("Hüseyin, tavuk kaçıyor!"), 3 Hüseyin ("...Hasan")
			var n := mini(_caught, 3)
			hud.bark("SPK_HUSEYIN" if n == 3 else "SPK_HASAN", "D16_G_CATCH_%d" % n, 2.5)
			Audio.sfx("chicken", -4.0)
			_respawn(g)
			break
	# Kedi: kovalar, geri iter
	_cat_geri = maxf(0.0, _cat_geri - delta)
	if _cat_geri <= 0.0 and _shove.length() < 0.5 and Vector2(p.x - cat.position.x, p.z - cat.position.z).length() < 0.9:
		_cat_geri = 1.6         # tavuk masaya sıkışınca kedi durmadan pençeliyordu: her pençeden sonra yerine çekilir
		var away := (p - cat.position)
		away.y = 0
		_shove = away.normalized() * 9.0          # birkaç karede ~2 m geri savrulur, çite çarpınca durur
		player.shake(0.3)
		hud.bark("SPK_SINERJI", "D16_S_CAT", 1.5)
		Audio.sfx("cartoon_boing", -10.0, 0.8)     # kedinin pençesi
		Audio.sfx("chicken", -2.0, 1.3)
	# Çuvala dalmak bölümü kaybettirir: yalnız çuvala bakarken (yandaki kütüğe bakan tavuğa da "Leblebiye dal" deniyordu)
	var cy := SACK - p
	cy.y = 0.0
	var ileri := -player.global_basis.z
	ileri.y = 0.0
	var near_sack := cy.length() < 1.6 and (cy.length() < 0.6 or ileri.angle_to(cy) < 0.5)
	var near_remote := p.distance_to(REMOTE) < 1.1
	if near_sack:
		hud.set_prompt(GameState.tr_pad("UI_PROMPT16_SACK"))
	elif near_remote:
		hud.set_prompt(GameState.tr_pad("UI_PROMPT16_PECK") % (3 - _pecks))
	else:
		hud.set_prompt("")
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("kick"):
		if near_sack:
			_eat()
		elif near_remote:
			_peck()
		elif not _respawning:
			_gidakla()
	if _time <= 0.0:
		_time = 0.0
		_finish_fail("late")


## Kedi düğmenin çevresinde döner; tavuk yaklaşınca peşine düşer (yalnız dönüyordu, "kovalar" deniyordu)
func _move_cat(delta: float) -> void:
	var p := player.global_position
	var to := _cat_target
	var spd := 3.2
	if _cat_geri <= 0.0 and Vector2(p.x - cat.position.x, p.z - cat.position.z).length() < 3.0 and p.distance_to(REMOTE) < 6.0:
		to = Vector3(p.x, 0, p.z)
		spd = 2.3
	var d := to - cat.position
	d.y = 0.0
	if d.length() > 0.05:
		cat.position += d.normalized() * minf(d.length(), spd * delta)
		cat.rotation.y = atan2(d.x, d.z)


func _make_beak() -> void:
	_beak = Node3D.new()
	player.camera.add_child(_beak)
	# Kadrajın altından ucu görünür (ortada kutu gibi duruyordu)
	_beak.position = Vector3(0, -0.118, -0.19)
	# Üst ve alt gaga: ucu ileri bakan iki üçgen (iki sarı kutu gibi okunuyordu)
	Props.prism(_beak, Vector3(0.022, 0.034, 0.008), Vector3(0, 0, -0.008), Color("f0a020"), Vector3(-90, 0, 0))
	Props.prism(_beak, Vector3(0.017, 0.024, 0.006), Vector3(0, -0.006, -0.004), Color("c87818"), Vector3(-90, 0, 0))
	Props.strip_outlines(_beak)


func _peck() -> void:
	_pecks += 1
	Audio.sfx("chicken", -6.0, 1.2)
	Audio.sfx("pick_tap", -8.0, 1.6)            # gaga plastiğe değer
	var tw := create_tween()
	tw.tween_property(player.camera, "position:y", 0.12, 0.08)
	tw.tween_property(player.camera, "position:y", player.eye_height, 0.12)
	if _beak:
		var bt := create_tween()
		bt.tween_property(_beak, "position:z", -0.28, 0.08)
		bt.tween_property(_beak, "position:z", -0.2, 0.12)
	# Düğme gagalanınca içe göçer
	if _red:
		var rt := create_tween()
		rt.tween_property(_red, "scale:y", 0.35, 0.06)
		rt.tween_property(_red, "scale:y", 1.0, 0.18)
	if _pecks >= 3:
		_win()


## Yakalanınca: muhafız tavuğu yerden alır, yüzüne bakar, geldiği yere fırlatır; tavuk çırpınarak uçup başa konar
## (ekran kararıp ışınlanıyordu)
func _respawn(g: Soldier) -> void:
	_respawning = true
	_elde = true
	player.frozen = true
	player.gravity_on = false
	_shove = Vector3.ZERO
	hud.set_prompt("")
	var on := Vector3(sin(g.rotation.y), 0, cos(g.rotation.y))
	var yuz := g.global_position + Vector3(0, 1.62, 0)
	var el := g.global_position + on * 0.62 - Vector3(on.z, 0, -on.x) * 0.25 + Vector3(0, 1.12, 0)
	var bas := player.global_position
	await _ucus(0.55, func(k: float) -> void:
		player.global_position = bas.lerp(el, smoothstep(0.0, 1.0, k))
		player.face(yuz))
	await _ucus(0.75, func(k: float) -> void:
		player.global_position = el + Vector3(0, sin(k * 22.0) * 0.025, 0)
		player.camera.rotation.z = sin(k * 26.0) * 0.07)
	Audio.sfx("whoosh_fly", -8.0, 1.2)
	Audio.sfx("chicken", -2.0, 1.25)
	_elde = false
	var son := START + Vector3(0, 0.1, 0)
	await _ucus(1.35, func(k: float) -> void:
		player.global_position = el.lerp(son, k) + Vector3(0, sin(k * PI) * 3.4, 0)
		player.camera.rotation.z = sin(k * 34.0) * 0.12 * (1.0 - k)
		if int(k * 9.0) != _kanat:
			_kanat = int(k * 9.0)
			Audio.sfx("cloth", -10.0, 1.7))
	player.camera.rotation.z = 0.0
	player.global_position = son
	player.gravity_on = true
	player.shake(0.4)
	Audio.sfx("land_thud", -8.0, 1.4)
	if phase == "free":
		player.frozen = false
	_respawning = false


var _elde := false        # muhafız tavuğu tutuyor: devriye o an durur
var _kanat := -1
var _bakan_t := 0.0


func _ucus(sn: float, adim: Callable) -> void:
	var u := 0.0
	while u < sn and is_inside_tree():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		u += get_process_delta_time()
		adim.call(clampf(u / sn, 0.0, 1.0))


## Boşta E: gıdaklar (gagası oynar); yakındakiler dönüp bakar
func _gidakla() -> void:
	Audio.sfx("chicken", -5.0, randf_range(0.95, 1.25))
	if _beak:
		var bt := create_tween()
		bt.tween_property(_beak, "position:y", -0.11, 0.06)
		bt.tween_property(_beak, "position:y", -0.118, 0.1)
	_bakan_t = 0.0


## Tavuğun kendi işleri: havada Boşluk basılıyken kanat çırpıp süzülür; yanından geçtiği insanlar ona bakar, kimi güler
func _tavuk_isi(delta: float) -> void:
	if not player.is_on_floor() and Input.is_action_pressed("jump") and player.velocity.y < -0.9 and not _respawning:
		player.velocity.y = -0.9
		var k := int(_t * 7.0)
		if k != _kanat:
			_kanat = k
			Audio.sfx("cloth", -14.0, 1.8)
	_bakan_t -= delta
	if _bakan_t > 0.0:
		return
	_bakan_t = 1.0
	for n in get_tree().get_nodes_in_group("persons"):
		var p := n as Person
		if p == null or p == tolga_npc or not p.is_visible_in_tree():
			continue
		var d := p.global_position.distance_to(player.global_position)
		if d < 5.0 and p.look_target != player:
			p.set_meta("eski_bakis", p.look_target)
			p.look_target = player
			if randf() < 0.5:
				p.emote("laugh" if randf() < 0.6 else "surprise")
		elif d > 7.0 and p.look_target == player:
			var e = p.get_meta("eski_bakis", null)
			p.look_target = e if is_instance_valid(e) else null


func _eat() -> void:
	# Çuvala dalar: üç gaga, her birinde çıtır (yalnız ses vardı, sonra kart)
	player.frozen = true
	player.face(SACK + Vector3(0, 0.5, 0))
	for i in 3:
		get_tree().create_timer(i * 0.3, false).timeout.connect(func():
			Audio.sfx("chop", -9.0, randf_range(1.5, 1.8))
			if _beak:
				var bt := create_tween()
				bt.tween_property(_beak, "position:z", -0.28, 0.08)
				bt.tween_property(_beak, "position:z", -0.2, 0.12)
			var ct := create_tween()
			ct.tween_property(player.camera, "position:y", 0.14, 0.08)
			ct.tween_property(player.camera, "position:y", player.eye_height, 0.14))
	if not (GameState.autotest and not GameState.pace):
		await get_tree().create_timer(1.0, false).timeout
	_finish_fail("leb")


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH16_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH16_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	player.global_position = START + Vector3(0, 0.1, 0)
	player.face(REMOTE + Vector3(0, 0.2, 0))
	_place_actors(0.0)
	if player.hand:
		player.hand.visible = false
	player.show_remote(false)
	_make_beak()
	_capture_mouse()
	_t = 0.0                # devriye perde açılırken baştan yürür (denetim oyuncuya geçince 7 m sıçrıyorlardı)
	_last_pt = 0.0
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_SINERJI", "D16_S_01")
	await hud.say("SPK_SINERJI", "D16_S_02")
	hud.marker_in_cinematic = true
	hud.set_objective(tr("UI_OBJ16_2"), REMOTE + Vector3(0, 0.6, 0))
	phase = "free"
	player.frozen = false
	if GameState.autotest:
		await _auto()
	while _outcome == "":
		await get_tree().process_frame
	await _end_chapter()


func _win() -> void:
	if phase != "free":
		return
	phase = "won"
	player.frozen = true
	hud.set_prompt("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	Audio.sfx("radio_beep", 0.0)
	Audio.stinger("victory")
	await hud.fade_to(0.9, 0.15, Color.WHITE)
	Audio.sfx("machine_jump", 0.0)
	tolga_npc.visible = false
	remote.visible = false                    # kumanda da Tolga'yla gitti
	for g: Soldier in [hasan, huseyin]:
		# Omuzdaki yük gitti: taşıma pozu çözülür (boş omza tutunuyorlardı)
		g.remove_meta("shoulder_load")
		g.rig.activity = ""
	# Sinerji de gitti: kamera artık tavuk gözü değil, olanı uzaktan gören biri
	if _beak:
		_beak.visible = false
	player.eye_height = Player.EYE
	player.eye_rest = Player.EYE
	player.step_voice = ""
	# İki muhafızı yandan, sahanın açık tarafından gör (çadır karenin yarısını kapatıyordu)
	var mid := (hasan.global_position + huseyin.global_position) * 0.5
	var across := Vector3(cos(_yaw), 0, -sin(_yaw))       # yürüyüş yönüne dik: ikisi yan yana görünür (biri öbürünü örtüyordu)
	player.global_position = mid - across * 3.4 + Vector3(0, 0.05, 0)
	player.face(mid + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.6, Color.WHITE)
	await hud.say("SPK_HASAN", "D16_H_GONE")
	if GameState._item_variant("_HUCUBE"):
		GameState.flags["cube_one_face"] = true         # bir yüzünü 7'den beri çözmüştü (müzedeki küp de öyle)
		huseyin.rig.hold_item(Handover.item_model("cube"), false, false)    # "Küp bende ama": elinde
	await hud.say("SPK_HUSEYIN", "D16_HU_GONE")
	await hud.fade_to(0.9, 0.2, Color.WHITE)
	hud.marker_in_cinematic = false
	await hud.card([[tr("UI_CH16_WIN"), 30, Color("2a2a30")], [tr("UI_CH16_WIN_SUB2"), 18, Color(0.16, 0.16, 0.2, 0.85)]], 3.0)
	hud.clear_card()
	await _garage_epilogue()
	GameState.flags["tolga_fate"] = "T1"
	GameState.flags["sinerji_2026"] = true
	GameState.chapter_outcomes[13] = "13.6"
	_outcome = "16.1"


## 13.1'deki garaj dönüşü, bu kez yanında tavukla (16.1'den sonra doğrudan 14'e geçiliyordu)
func _garage_epilogue() -> void:
	hud.set_fade(1.0, Color.WHITE)
	for c in get_children():
		if c is Node3D and c != player:
			c.queue_free()
	await get_tree().process_frame
	GameState.kurulum_perdesi_ac(scene_file_path, "garaj", false)      # beyaz kararma altında: yalnız nabız
	var garage := Garage.new()
	add_child(garage)
	garage.spin = 1.0
	garage.panel_screen.text = "----"
	garage.gidenler_rafta_yok()
	Audio.music("garage", 1.0)
	Audio.ambience("fluorescent")
	Audio.step_surface = "stone"
	player.global_position = Garage.PLATFORM_POS.lerp(Garage.SPAWN_POS, 0.4) + Vector3(0, 0.05, 0)
	var hk := Hikmet.new()
	hk.position = Garage.SPAWN_POS + Vector3(0, 0, -0.3)
	hk.look_target = player
	add_child(hk)
	var hen := Chicken.new()
	hen.position = Vector3(0.35, 0.0, player.global_position.z + 1.5)   # Tolga ile Hikmet'in arasında, yerde
	add_child(hen)
	player.face(hk.global_position.lerp(hen.global_position, 0.25) + Vector3(0, 1.1, 0))
	# Artık Tolga: HUD, fes ve elde kumanda (yeni oyuncu nesnesinde kumanda "çıkarılmamış" sayılıyordu: telefon tutuluyordu)
	hud.set_cinematic(false)
	hud.set_fez(GameState.flags.get("fez", true))
	if player.hand:
		player.hand.visible = true
	player.show_remote(true)
	player.select_item(0)
	GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 1.2, Color.WHITE)
	create_tween().tween_property(garage, "spin", 0.0, 2.0)
	hk.talking = true
	await hud.say("SPK_HIKMET", "D13_H_BACK_1" if GameState.flags.get("has_kaftan", false) else "D13_H_BACK_1_NOKAFTAN")
	if GameState.chapter_outcomes.get(8, "") == "8.3":
		await hud.say("SPK_HIKMET", "D13_H_BACK_DEPOT")      # makineye el konmuştu: garaja nasıl döndüğü (13'teki gibi)
	# Ayakların dibinde bir tavuk: Hikmet ona bakar
	hk.look_target = hen
	Audio.sfx("chicken", -6.0)
	player.face(hen.global_position.lerp(hk.global_position + Vector3(0, 1.2, 0), 0.45))   # tavuk da kadrajda
	await hud.say("SPK_HIKMET", "D16_H_SINERJI")
	hk.talking = false
	await hud.say("SPK_TOLGA", "D16_T_SINERJI")
	if "chickpeas" in GameState.bag:      # çanta kimliği chickpeas ("leblebi" hiç eşleşmiyordu, ödül oynamıyordu)
		# Cebinde leblebi varsa bir tane yere bırakır: Sinerji gagalar (ödül; ordugâhta çuvala dalmamıştı)
		player.hand_gesture("show")
		var pea := Node3D.new()
		Props.ball(pea, 0.025, Vector3.ZERO, Color("e8d0a0"), Vector3.ONE, 5)
		add_child(pea)
		pea.global_position = player.camera.global_transform * Vector3(0.05, -0.2, -0.5)
		var drop := hen.global_position + Vector3(-0.15, 0.03, -0.2)
		Handover.audit_distance(player, pea.global_position, drop)
		var pt := create_tween()
		pt.tween_property(pea, "global_position", drop, 0.05 if (GameState.autotest and not GameState.pace) else 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await pt.finished
		hen.flapping = true
		Audio.sfx("chicken", -8.0, 1.2)
		Audio.sfx("chop", -14.0, 1.8)
		await get_tree().create_timer(0.05 if (GameState.autotest and not GameState.pace) else 0.8, false).timeout
		hen.flapping = false
		pea.queue_free()
	player.face(hk.global_position + Vector3(0, 1.4, 0))
	hk.look_target = player
	hk.talking = true
	await hud.say("SPK_HIKMET", "D13_H_BACK_3")
	hk.talking = false
	await hud.fade_to(1.0, 0.8)


func _finish_fail(why: String) -> void:
	if phase != "free":
		return
	phase = "lost"
	player.frozen = true
	hud.set_prompt("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	Audio.music("", 1.2)                # tavuk müziği susar: kayıp
	if why == "leb":
		await hud.say("SPK_SINERJI", "D16_S_LEB")
	_red_dead = true                    # pencere kapandı: "Kırmızı ışık söner"
	for c in remote.get_children():
		if c is OmniLight3D:
			c.visible = false
	if why == "leb":
		await hud.fade_to(1.0, 0.6)
		await hud.card([[tr("UI_CH16_LEB"), 28, Color("f2e6c9")]], 2.4)
	else:
		await hud.say("SPK_SINERJI", "D16_S_LATE")
	hud.clear_card()
	GameState.flags["tolga_fate"] = "T2"
	GameState.chapter_outcomes[13] = "13.2"
	_outcome = "16.2"


func _auto() -> void:
	match GameState.autotest_variant:
		"leb":
			player.global_position = SACK + Vector3(0.8, 0.1, 0)
			await get_tree().process_frame
			_eat()
		"late":
			_time = 0.05
		_:
			phase = "auto"
			player.global_position = REMOTE + Vector3(0.5, 0.1, 0.3)
			phase = "free"
			for i in 3:
				await get_tree().create_timer(0.05, false).timeout
				_peck()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	if is_instance_valid(_beak):
		_beak.visible = false
	GameState.set_outcome(16, _outcome)
	GameState.set_outcome(13, GameState.chapter_outcomes[13])
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=16 -> 14 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter14.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter14.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW16_TITLE")
	c.nodes = [
		{"id": "drop", "key": "FLOW16_DROP", "pos": Vector2(0.5, 0.16)},
		{"id": "16.1", "key": "FLOW_16_1", "pos": Vector2(0.28, 0.46), "outcome": true},
		{"id": "16.2", "key": "FLOW_16_2B", "pos": Vector2(0.72, 0.46), "outcome": true},
	]
	c.edges = [["drop", "16.1"], ["drop", "16.2"]]
	c.taken["drop"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH16_STATS") % [_pecks, _caught, int(_elapsed)],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW16_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "16.1", "leb": "16.2", "late": "16.2"}[v]
	var want13 := "13.6" if expected == "16.1" else "13.2"
	var ok: bool = _outcome == expected and GameState.chapter_outcomes.get(13, "") == want13
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=16 variant=%s outcome=%s ch13=%s pecks=%d" % ["PASS" if ok else "FAIL", v, _outcome,
		GameState.chapter_outcomes.get(13, ""), _pecks])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(0.6, false).timeout
	if player.hand:
		player.hand.visible = false
	_place_actors(2.2)
	player.global_position = Vector3(-5.0, 0.1, 7.5)
	player.face(hasan.global_position + Vector3(1.0, 1.4, 0))
	hud.set_objective(tr("UI_OBJ16_2"), REMOTE + Vector3(0, 0.6, 0))
	hud.set_chase(tr("UI_CH16_TIME") % 64, 0.3)
	hud.bark("SPK_SINERJI", "D16_S_02", 30.0)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join("c16_01_gidak.png"))
	print("shot: c16_01_gidak.png")
	# Yakından: omuzda taşınan Tolga (yandan)
	hud._sub_box.visible = false
	var mid := (hasan.global_position + huseyin.global_position) * 0.5
	for v in [["c16_02_carry.png", Vector3(3.2, 0.1, 0.4)], ["c16_03_carry.png", Vector3(-1.6, 0.1, 3.0)]]:
		player.global_position = mid + v[1]
		player.face(mid + Vector3(0, 1.3, 0))
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(v[0]))
		print("shot: ", v[0])
	get_tree().quit()

class_name StoryDuel
extends RefCounted
## Hikâyede düello: hazır Duel/Duelist sistemi, hikâyeye göre ayarlı.
##   Oyuncunun canı gerçek (Player.hp): darbeler can götürür, can biterse oyuncu yere düşer ve düello kaybedilir.
##   Ölüm yok, ama yenilgi bölüm sonucunu kötüleştirir (bölüm `won`a bakar). Rakipler ölmez: canı bitince kılıcını
##   bırakıp geri çekilir. Süre dolarsa (rakipler hâlâ ayaktaysa) düello kaybedilmiş sayılır.
## specs: [{"pos": Vector3, "look": Dictionary, "blade": "kilij"|"spathion", "shield": bool, "name": "SPK_…"}]
##        ya da {"duelist": Duelist}: sahnede zaten duran (Gunner.draw_sword) olduğu yerde dövüşe girer

## Döner: {"won", "hits_taken", "parries", "kills", "time", "thrown"}.
## opts: "from" (rakiplerin koşarak geldiği giriş noktası/noktaları; yoksa kendiliğinden, dar yerde dövüş yerinde),
##       "via", "ladders" (WaveRunner'daki gibi), "rally" (alarm yarıçapı, varsayılan 14; 0 kapalı), "rally_foes",
##       "cekil" (Callable(Duelist): yenilgide ayakta kalan rakibi bölüm çıkarır; yoksa kendisi geri çekilir),
##       "hedef" (Callable(String): hedef satırını kendisi yazan çağıran; yoksa Hud.set_objective),
##       "allies" (yardıma koşan dost sayısı, varsayılan 2: alarmla kalkanlar sayılır), "max_active" (oyuncuya aynı anda)
static func fight(scene: Node3D, hud: Hud, player: Player, specs: Array, p_blade := "spathion", skill := 0.35, limit := 75.0,
		opts := {}) -> Dictionary:
	var duel := Duel.new()
	duel.link_player = true
	# Test: yenilgi denenmiyorsa bot şansa kalmasın (yenilgi yolu =lose varyantlarıyla denenir)
	duel.god = GameState.autotest and not GameState.autotest_variant.ends_with("lose")
	hud.add_child(duel)
	var melee := Melee.of(scene, duel, player, p_blade)
	melee.hud = hud
	# Talimin hocası (Hızır / Leon) yanımızdaysa unutulan tekmeyi ve bitiriciyi hatırlatır
	Mentor.attach(duel, hud)
	var sea = scene.get("sea_y")
	melee.water_y = float(sea) if sea != null else -INF
	melee.max_on_player = int(opts.get("max_active", 3))
	var list: Array[Duelist] = []
	var wopt := opts.duplicate()
	for ln: Array in opts.get("ladder_nodes", []):
		melee.add_ladder(ln[0], ln[1])
	for i in specs.size():
		list.append(WaveRunner._enter(scene, player, melee, specs[i], wopt, skill, i))
	var hedef: String = TranslationServer.translate("UI_OBJ_DUEL") % list.size()
	var yaz: Callable = opts.get("hedef", func(y: String) -> void: hud.set_objective(y))
	yaz.call(hedef)
	duel.start(player, list, p_blade)
	duel.gelene_bak()
	if list.size() > 1 or not list[0].path.is_empty():
		Audio.sfx("bagir", 2.5)
	# Müzik göğüs göğüse çarpışma yoğunluğuna çıkar, sonra önceki seviyeye döner
	var prev_level := Audio.intensity_level()
	Audio.intensity(3)
	var rr: float = opts.get("rally", 14.0)
	if rr > 0.0:
		melee.rally(player.global_position, rr, 0 if WaveRunner._lose_test() else 3, int(opts.get("rally_foes", 0)), skill)
		duel.reserve = melee.pending_foes
	# Kaybetme testinde yardıma koşan taze dost da yok (WaveRunner gibi): dostlar rakipleri oyuncu düşmeden bitirince
	# "lose" testi yükte ara sıra kazanıyordu (22o: 5 darbede dostlar iki rakibi de indirdi)
	var want_allies := 0 if WaveRunner._lose_test() else int(opts.get("allies", 2))
	if want_allies > melee.rallied_allies:
		var from: Vector3 = opts.get("ally_from", Vector3.INF)
		if from == Vector3.INF:
			from = WaveRunner._behind(player, melee, list)
		if from != Vector3.INF:
			melee.reinforce(want_allies - melee.rallied_allies, from, player.global_position)
	# Lambda yerel değişkeni kopyalar: sonucu paylaşılan sözlükte tut
	var st := {"won": false, "lost": false}
	duel.finished.connect(func(w: bool):
		st["won"] = w
		st["lost"] = not w)
	var t := 0.0
	var son_kalan := -1
	# Son rakip düştüyse (bitirici kamerası, zafer anı) süre kazanılmış düelloyu kaybettirmez; duel.active kısa sürede kapanır
	while duel.active and (t < limit or duel.killcam or (duel.alive_enemies().is_empty() and duel.reserve <= 0)):
		await scene.get_tree().process_frame
		if WaveRunner.gone(scene):
			return {"won": false, "hits_taken": 0, "parries": 0, "kills": 0, "time": t, "thrown": 0}
		if not scene.get_tree().paused:         # duraklatma menüsü süreyi dondurur (eskiden dolup düello kaybettirirdi)
			t += scene.get_process_delta_time()
		# Süre sınırı hiç söylenmiyordu: ayaktaki oyuncu birden "düştüm" diyordu. Son 20 sn hedefte sayılır
		var kalan := ceili(limit - t)
		if kalan != son_kalan and kalan <= 20 and kalan >= 0:
			son_kalan = kalan
			yaz.call("%s · ⏱ %d" % [hedef, kalan])
	var won: bool = st["won"]
	var leaving: Array = []
	# "yenik" (Callable(Array[Duelist]), beklenir): yenilgiyi ya da dolan süreyi bölüm göz önünde oynatır (30o kulesi)
	var yenik: Callable = opts.get("yenik", Callable())
	if yenik.is_valid() and not won:
		var ayakta: Array = duel.alive_enemies().duplicate()
		if duel.active:
			duel.stop()
		await yenik.call(ayakta)
		if WaveRunner.gone(scene):
			return {"won": false, "hits_taken": duel.hits_taken, "parries": duel.parries, "kills": duel.kills, "time": t, "thrown": duel.thrown_off}
		for d in ayakta:
			if is_instance_valid(d):
				_cekil(d, opts, leaving)
	elif st["lost"]:
		# Yenildi: oyuncu yere düşer; rakipler zafer narasıyla geri çekilir (hikâye durmaz)
		player.down()
		for d in duel.alive_enemies():
			_cekil(d, opts, leaving)
	if duel.active:
		# Süre doldu: kalanlar geri çekilir (hikâye durmaz)
		for d in duel.alive_enemies():
			d.hp = 0.0
			if d.climbing():
				d.merdivenden_in()
				leaving.append(d)
			else:
				_cekil(d, opts, leaving)
		duel.stop()
	yaz.call("")
	if won:
		Audio.nefes(maxi(prev_level, 1))
	else:
		Audio.intensity(maxi(prev_level, 1))
	# Ayaklananlar yerlerine, yardıma koşanlar geldikleri yere döner
	melee.stand_down()
	if GameState.autotest:
		print("STORYDUEL won=%s kills=%d parries=%d hits_taken=%d t=%.1f allies=%d+%d thrown=%d" % [won, duel.kills, duel.parries,
			duel.hits_taken, t, melee.rallied_allies, melee.fresh_allies, duel.thrown_off])
	var res := {"won": won, "hits_taken": duel.hits_taken, "parries": duel.parries, "kills": duel.kills, "time": t,
		"thrown": duel.thrown_off, "timeout": not won and not st["lost"]}      # timeout: süre doldu, oyuncu ayakta
	await scene.get_tree().create_timer(1.2, false).timeout
	if WaveRunner.gone(scene):
		return res
	while player.is_down:
		await scene.get_tree().process_frame
		if WaveRunner.gone(scene):
			return res
	await WaveRunner.await_withdrawn(scene, leaving)
	if WaveRunner.gone(scene):
		return res
	duel.queue_free()
	WaveRunner._cleanup(melee)
	return res


## Ayakta kalan rakip dövüşten çıkar: "cekil" (Callable(Duelist)) verildiyse bölüm onu görünür biçimde çıkarır (rakibin
## yerine kendi askerini koyar), yoksa kendisi geri çekilir
static func _cekil(d: Duelist, opts: Dictionary, leaving: Array) -> void:
	d.hp = 0.0
	var yol: Callable = opts.get("cekil", Callable())
	if yol.is_valid() and d.visible:
		yol.call(d)
		d.withdraw()
		d.visible = false
		return
	d.withdraw()
	leaving.append(d)


## Hikâye rakibi: 80 can, 18 hasar; boş bir yerde, oyuncuya dönük doğar.
## place false: sahneye konmaz (WaveRunner giriş noktasından koşturur ya da merdivenden tırmandırır).
static func make(scene: Node3D, player: Player, sp: Dictionary, skill: float, place := true) -> Duelist:
	var sk: float = clampf(float(sp.get("skill", skill)) + GameState.diff("foe_skill"), 0.1, 0.95)
	var govde: Node3D = sp.get("govde")      # sahnedeki askerin kendi gövdesi (Gunner.draw_sword; Devir.al çağıranda)
	var d := Duelist.new(sp["look"], sp.get("blade", "kilij"), sk, sp.get("shield", false), govde)
	d.name_key = sp.get("name", "SPK_SOLDIER")
	# Adı verilen rakip o konuşmacıdır: dalga başında "İmparator geldi!" diyen savunucu kartta kendisi görünür
	if sp.has("name"):
		d.body.set_meta("spk", sp["name"])
	d.damage = float(sp.get("damage", 18.0)) * GameState.diff("foe_dmg")
	d.max_hp = float(sp.get("hp", 80.0)) * GameState.diff("foe_hp")
	d.hp = d.max_hp
	if not place:
		return d
	var at := _free_spot(player, sp["pos"])      # sahneye girmeden: kendi gövdesi (henüz kökte) yeri dolu göstermesin
	d.position = at          # _ready'deki son yükseklik doğduğu yer olsun (zemin bulunamazsa y 0'a düşmesin)
	scene.add_child(d)
	d.global_position = at
	d.look_at(Vector3(player.global_position.x, d.global_position.y, player.global_position.z), Vector3.UP)
	d.rotate_y(PI)
	return d


## Rakip duvarın, çitin, sandığın içinde ya da bir başkasının (önceki rakip, dost asker, figüran) üstünde doğmasın:
## istenen noktada gövde boyu bir kapsül boş değilse ya da 0,8 m içinde ayakta biri varsa oyuncunun çevresinde (aynı
## uzaklıkta) açıyı kaydırarak ilk boş yeri bul.
static func _free_spot(player: Player, want: Vector3, strict := false) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var c := player.global_position
	var off := want - c
	off.y = 0.0
	var r := maxf(off.length(), 2.5)
	var a0 := atan2(off.x, off.z)
	# Önce geniş kapsül (kılıç sallayacak yer); dar yerde (sur yolu, güverte) gövde kalınlığı yeter. Altında istenen
	# yükseklikte görünen zemin olmalı: sur yolunun, rıhtımın kenarından dışarı (havaya) konmaz.
	for rad: float in [0.4, 0.22]:
		cap.radius = rad
		cap.height = maxf(1.7, rad * 2.0)
		for k in 19:          # bütün çember (dar sur yolunda boş yer oyuncunun arkasında olabilir)
			var a := a0 + (k + 1) / 2 * 0.35 * (1.0 if k % 2 == 0 else -1.0)
			for rr: float in [r, r - 0.8, r + 0.8, r + 1.6]:
				var p := c + Vector3(sin(a), 0, cos(a)) * rr
				p.y = want.y
				# Önce görünen zemin (gedikte moloz basamakları, dil: istenen yükseklikten 1,5 m'ye kadar), kapsül onun üstünde
				var fy := Unclip.floor_y(player, p, 1.6, 1.6)
				if is_nan(fy) or absf(fy - want.y) > 1.5:
					continue
				p.y = fy
				q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
				if not space.intersect_shape(q, 1).is_empty() or Unclip.crowded(player, p, 0.8):
					continue
				return p
	# Boş yer yok: istenen yerin görünen üst yüzeyi (moloz katmanının altında, içinde kalmasın)
	var top := Unclip.floor_y(player, want, 3.0, 3.0)
	if not is_nan(top) and not Unclip.in_solid(player, Vector3(want.x, top, want.z), 0.2):
		return Vector3(want.x, top, want.z)
	# Kalabalık dar yer (29'da altı kişinin çıktığı güverte): istenen yerin çevresinde, kalabalığa bakmadan ama bir
	# katının içine değil (eskiden istenen nokta olduğu gibi dönüyordu: düellocu kasara perdesinin içinde doğuyordu)
	cap.radius = 0.22
	cap.height = 1.7
	for rr: float in [0.6, 1.2, 1.8, 2.4, 3.2, 4.0]:
		for k in 12:
			var p := want + Vector3(sin(k * TAU / 12.0), 0, cos(k * TAU / 12.0)) * rr
			var fy := Unclip.floor_y(player, p, 1.6, 1.6)
			if is_nan(fy) or absf(fy - want.y) > 1.5:
				continue
			p.y = fy
			q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
			if space.intersect_shape(q, 1).is_empty() and not Unclip.crowded(player, p, 0.45):
				return p
	return Vector3.INF if strict else want

class_name WaveRunner
extends RefCounted
## Hikâyede dalgalı çarpışma ("ultra savaş", Melee): dalganın rakipleri giriş noktasından (gedik ağzı, sur yolunun ucu,
## merdiven başı) bölük hâlinde koşarak gelir, yoktan belirmez. Aynı anda oyuncuya en çok `max_active` saldırır;
## ötekiler dost askerlerle çarpışır ya da sırasını bekler. Kalan takviye düştükçe aynı yoldan koşarak gelir.
## Alarm: çevredeki adsız askerler (kendi tarafımız) silahlanıp kalkar ve dövüşe katılır; karşı taraftan çevredekiler
## (nöbetçiler) de üstümüze gelir. Dövüşten sonra dostlar yerlerine döner.
## Can oyuncunun canıdır (StoryDuel gibi): ölüm yok, can biterse oyuncu yere düşer ve çarpışma kaybedilir.
##
## waves: [{"specs": [StoryDuel spec...], "max_active": 3, "allies": 0, "limit": 60.0, "skill": 0.4,
##          "from": Vector3 | [Vector3...] (giriş noktaları; yoksa dövüş yerinin ötesinde kendiliğinden),
##          "delik": {"duvar": gövde, "ic": Vector3, "agiz": Vector3} (from yerine: duvardaki delikten sırayla çıkar, oradan giderler),
##          "via": [Vector3...] (giriş yolunun ara noktaları; ya da her giriş noktası için bir yol: [[Vector3...], ...]),
##          "group": 4 (ilk bölük kaç kişi; yoksa max_active + 2), "stagger": 0.0 (bölükte sırayla çıkış aralığı, sn),
##          "rally": 16.0 (alarm yarıçapı; 0 kapalı), "rally_foes": 0 (karşı taraftan kalkacak en çok),
##          "ally_from": Vector3 (taze dostların koşup geldiği yer; yoksa oyuncunun arkası),
##          "ladders": [{"base", "top", "land"}] (rakipler bu merdivenlerden tırmanıp mazgaldan atlar),
##          "katinda": true (sur yolu, kule: aşağı düşen oyuncunun dibine rakip ışınlanmaz; dönüş yolunu level/kat_yolu.gd gösterir),
##          "intro": Callable (dalga başında beklenir, ör. replik)}]
## Süre dolduğunda oyuncu ayaktaysa dalga tutulmuş sayılır. Dalga arasında +35 can.
## Hiç katılmayan oyuncu (vurmuyor, karşılamıyor, rakibe gitmiyor) dalgayı yine kaybetmez, ama nasıl kazanıldığını görür
## (IsDurumu): dost seslenir → hat geriler → dost düşer; süre dolunca yedekler koşup gelir, rakibi onlar kovar.
## Döner: {"won": bool (bütün dalgalar), "waves_won": int, "hits_taken", "parries", "kills", "thrown",
##         "bos": oyuncunun hiç katılmadığı dalga sayısı}

const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const BOS_SES := 10.0          # sn: dost seslenir
const BOS_GERI := 18.0         # hat geriler
const BOS_DUSER := 28.0        # bir dost düşer; sonra BOS_TEKRAR sn'de bir
const BOS_TEKRAR := 10.0

static func run(scene: Node3D, hud: Hud, player: Player, waves: Array, p_blade := "spathion") -> Dictionary:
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
	var res := {"won": false, "waves_won": 0, "hits_taken": 0, "parries": 0, "kills": 0, "thrown": 0, "bos": 0}
	# Oyuncunun hanesine yazılan darbeler (havaya sallanan sayılmaz)
	var vurus := [0]
	duel.swung.connect(func(_d: int, r: String, _e: Duelist): vurus[0] += int(r in ["hit", "kill", "blocked"]))
	var prev_level := Audio.intensity_level()
	for wi in waves.size():
		var w: Dictionary = waves[wi]
		var skill: float = w.get("skill", 0.4)
		var st := {"queue": (w["specs"] as Array).duplicate(), "won": false, "lost": false, "n": 0}
		var max_active: int = w.get("max_active", 3)
		melee.max_on_player = max_active
		melee.katinda = bool(w.get("katinda", false))
		# Sura dayalı merdivenler: [[Ladder, sur yolunda atlanacak yer], ...]
		for ln: Array in w.get("ladder_nodes", []):
			if melee.ladders.filter(func(l): return l["node"] == ln[0]).is_empty():
				melee.add_ladder(ln[0], ln[1])
		# Rakipler koşup gelirken (ve giriş repliği sürerken) kılıç elde olsun: dövüş başlamadan çekilir
		duel.draw_blade(player, p_blade)
		var group: int = w.get("group", max_active + 2)
		var list: Array[Duelist] = []
		# İlk bölük: hepsi birlikte, giriş noktasından koşarak (yoktan belirmez)
		while list.size() < group and not (st["queue"] as Array).is_empty():
			var sp: Dictionary = (st["queue"] as Array).pop_front()
			list.append(_enter(scene, player, melee, sp, w, skill, int(st["n"])))
			st["n"] = int(st["n"]) + 1
		Audio.sfx("war_cry", -3.0, randf_range(0.95, 1.05))
		# Dalganın ilk rakipleri gelmişken replik: haykıran (30o'da "İmparator geldi!" diyen savunucu) sahnededir
		if w.has("intro") and (w["intro"] as Callable).is_valid():
			await (w["intro"] as Callable).call()
			if gone(scene):
				return res
		duel.reserve = (st["queue"] as Array).size()
		var spawn_next := func(_d: Duelist) -> void:
			var q: Array = st["queue"]
			if q.is_empty() or not duel.active:
				return
			var nd := _enter(scene, player, melee, q.pop_front(), w, skill, int(st["n"]))
			st["n"] = int(st["n"]) + 1
			duel.reserve = q.size() + melee.pending_foes
			nd.died.connect(st["spawn"])
			duel.add_enemy(nd)
		st["spawn"] = spawn_next
		for d in list:
			d.died.connect(spawn_next)
		# "yenik" (Callable(Array[Duelist]), beklenir): yenilgiyi bölüm göz önünde oynatır (30o: rakip oyuncuyu surdan atar);
		# oyuncu yere serilip kalkmaz, rakipler ondan sonra çekilir
		var yenik: Callable = w.get("yenik", Callable())
		var on_fin := func(won: bool) -> void:
			st["won"] = won
			st["lost"] = not won
			# Yenilgi anı: Duel kılıcı kınına koyup durdu (stop); oyuncu da AYNI karede yere serilir. Eskiden down()
			# ancak bir kare sonra (döngü uyanınca) çağrılıyordu: o kare kılıçsız, ayakta, rakipler saldırgan kalıyordu
			# (26 hold_lose ARMAUDIT; denetim her 0,25 sn'de bir baktığından 3 koşuda 1 yakalıyordu)
			if not won and not yenik.is_valid():
				player.down()
		duel.finished.connect(on_fin)
		duel.start(player, list, p_blade)
		duel.gelene_bak()
		for d in list:
			melee.add_foe(d)
		Audio.intensity(3)
		# Alarm: çevredekiler kalkar (dostlar ve, istenirse, karşı taraftan nöbetçiler)
		var rr: float = w.get("rally", 16.0)
		if rr > 0.0:
			# Kaybetme testi: yardıma kalkan dost yok (dövüşü savunmasız oyuncunun yenilgisi belirlesin; 37o'da kalkan azaplar
			# Cenevizlileri yenip "lose" testini düşürüyordu)
			var ally_cap := 0 if _lose_test() else maxi(int(w.get("allies", 0)) + 2, 3)
			var risen := melee.rally(player.global_position, rr, ally_cap, int(w.get("rally_foes", 0)), skill)
			duel.reserve = (st["queue"] as Array).size() + melee.pending_foes
			for d in risen:
				d.died.connect(spawn_next)
		# Taze dostlar: alarmla yeterince kalkmadıysa arkadan koşarak (ya da oyuncunun peşinden merdivenle) gelirler
		var want_allies := int(w.get("allies", 0))
		if want_allies > melee.rallied_allies + melee.fresh_allies and w.has("ally_ladder"):
			var al: Dictionary = w["ally_ladder"]
			melee.reinforce_climb(want_allies - melee.rallied_allies - melee.fresh_allies, al["base"], al["top"], al["land"])
		if want_allies > melee.rallied_allies + melee.fresh_allies:
			var from: Vector3 = w.get("ally_from", Vector3.INF)
			if from == Vector3.INF:
				from = _behind(player, melee, list)
			if from != Vector3.INF:
				melee.reinforce(want_allies - melee.rallied_allies - melee.fresh_allies, from, player.global_position)
		var isi := _is_tak(scene, hud, player, melee, vurus, wi, waves.size())
		var dost0 := melee._live(melee.allies).size() + int(want_allies > 0)
		var limit: float = w.get("limit", 60.0)
		var t := 0.0
		while duel.active and t < limit:
			await scene.get_tree().process_frame
			if gone(scene):
				return res
			if not scene.get_tree().paused:     # duraklatmada dalga süresi dolmaz (eskiden "tutuldu" sayılırdı)
				t += scene.get_process_delta_time()
				dost0 = maxi(dost0, melee._live(melee.allies).size())
		duel.finished.disconnect(on_fin)
		# Hiç katılmadı: süre dolunca rakipler kendiliğinden çekilmez, yedekler yetişip kovar (sonuç aynı, geliş görünür)
		var bos: bool = isi.emek == 0 and not st["lost"] and not _lose_test()
		isi.dur()
		if bos:
			res["bos"] += 1
			if duel.active:
				await _yedek_yetisir(scene, player, melee, w, list, dost0)
				if gone(scene):
					return res
			hud._toast(TranslationServer.translate("UI_WAVE_BOS"), Color("ffb040"), 5.0)
		res["hits_taken"] += duel.hits_taken
		res["parries"] += duel.parries
		res["kills"] += duel.kills
		res["thrown"] += duel.thrown_off
		duel.hits_taken = 0
		duel.kills = 0
		duel.thrown_off = 0
		# Süre dolup oyuncu hâlâ ayaktaysa hat tutulmuştur (takılan rakip yüzünden kaybedilmez)
		var won: bool = st["won"] or not st["lost"]
		if st["lost"]:
			if yenik.is_valid():
				await yenik.call(duel.alive_enemies())
				if gone(scene):
					return res
			else:
				player.down()
		# Kalanlar geri çekilir (yenilgide de, süre dolunca da: hikâye durmaz); merdivende olan geri iner (gizlenir)
		duel.reserve = 0
		var leaving: Array = []
		for d in duel.alive_enemies():
			d.hp = 0.0
			if d.climbing():
				d.merdivenden_in()
			else:
				d.withdraw()
			leaving.append(d)
		# Sonraki dalga gelecekse kılıç elde kalır (keep_drawn); son dalgada ya da yenilgide kılıç kınına
		if duel.active:
			duel.stop(won and wi < waves.size() - 1)
		melee.idle_allies()
		hud.set_objective("")
		if GameState.autotest:
			print("WAVERUNNER wave=%d/%d won=%s t=%.1f pw=%.2f foe_dmg=%.1f allies=%d+%d rally_foes=%d thrown=%d bos=%s" % [wi + 1, waves.size(), won,
				t, duel.parry_win, list[0].damage if not list.is_empty() and is_instance_valid(list[0]) else -1.0,
				melee.rallied_allies, melee.fresh_allies, melee.rallied_foes, int(res["thrown"]), bos])
		while player.is_down:
			await scene.get_tree().process_frame
			if gone(scene):
				return res
		await await_withdrawn(scene, leaving)
		if gone(scene):
			return res
		if not won:
			break
		res["waves_won"] += 1
		if wi < waves.size() - 1:
			# Dalga arası: nefeslen (arenadaki gibi +35 can)
			player.hp = minf(Player.MAX_HP, player.hp + 35.0)
			Audio.intensity(1)
			await scene.get_tree().create_timer(1.5, false).timeout
			if gone(scene):
				return res
	# Dövüş bitti: ayaklananlar yerlerine, yardıma gelenler geldikleri yere döner
	melee.stand_down()
	res["won"] = res["waves_won"] == waves.size()
	if res["won"]:
		Audio.nefes(maxi(prev_level, 1))
	else:
		Audio.intensity(maxi(prev_level, 1))
	await scene.get_tree().create_timer(1.0, false).timeout
	if gone(scene):
		return res
	if not duel.active:
		duel.stop()          # dalga arasında elde bırakılan kılıç (yarıda kesilen dövüş) kalmasın
	duel.queue_free()
	_cleanup(melee)
	return res


## Dalgayı dünyaya bağlar: hedefteki sayı ayaktaki rakiptir; oyuncu katılmazsa sonucu gözüyle görür
static func _is_tak(scene: Node3D, hud: Hud, player: Player, melee: Melee, vurus: Array, wi: int, kac: int) -> Node:
	var duel := melee.duel
	var yazi := [""]
	var kalan := func() -> int: return duel.alive_enemies().size() + maxi(0, duel.reserve)
	return IsDurumu.tak(scene, {"ad": "dalga%d" % (wi + 1), "oyuncu": player, "hud": hud, "say": kalan,
		"yaz": func(n: int, _g: int) -> void:
			if n > 0 and (yazi[0] == "" or hud.bolum_hedefi() == yazi[0]):      # bölüm araya kendi hedefini koyduysa ezilmez
				yazi[0] = TranslationServer.translate("UI_OBJ_WAVE") % [wi + 1, kac, n]
				hud.set_objective(yazi[0]),
		"iz": func() -> Array: return [vurus[0], duel.kicks, duel.parries, duel.blocks, duel.finishers, melee.pushed_ladders],
		"yer": func() -> Vector3:
			var y := IsDurumu.yakindan(duel.alive_enemies(), player)
			return (y[0] as Node3D).global_position if not y.is_empty() else Vector3.INF,
		"canli": func() -> bool:      # rakipler daha koşarken, tırmanırken bekleyen oyuncu boş durmuyordur
			return duel.active and not duel.killcam and not player.frozen and not player.is_down and not hud.is_faded() \
				and duel.alive_enemies().any(func(d: Duelist) -> bool: return melee._ready_to_fight(d)),
		"kademeler": [
			[BOS_SES, func() -> void: _dost_seslen(melee, player)],
			[BOS_GERI, func() -> void: _hat_geri(melee, player)],
			[BOS_DUSER, func() -> void: _dost_duser(melee, player)]],
		"tekrar": BOS_TEKRAR,
		"toparlan": func() -> void: _dost_seslen(melee, player, "bagir")})


static func _dost_seslen(melee: Melee, player: Player, ses := "zorlan") -> void:
	var y := IsDurumu.yakindan(melee._live(melee.allies), player)
	if not y.is_empty():
		Audio.sfx_at(ses, y[0], 6.0 if ses != "crowd_gasp" else 0.0, randf_range(0.95, 1.08))


## Hat geriler: dostlar rakiplerin ağırlığından geriye koşar (zemini ve yolu olan yere), rakipler boşalan yere yürür
static func _hat_geri(melee: Melee, player: Player) -> void:
	var c := Vector3.ZERO
	var fo := melee._live(melee.foes)
	if fo.is_empty():
		return
	for d in fo:
		c += d.global_position / fo.size()
	var n := 0
	for a in melee._live(melee.allies):
		if not melee._ready_to_fight(a):
			continue
		var yon := a.global_position - c
		yon.y = 0.0
		yon = yon.normalized() if yon.length() > 0.2 else (player.global_position - c).normalized()
		# Sur yolu gibi dar yerde doğru geri korkuluğa çıkar: açı açı aranır
		for aci: Array in [[0.0, 4.0], [0.5, 4.0], [-0.5, 4.0], [0.0, 2.6], [0.9, 3.4], [-0.9, 3.4], [0.5, 2.2], [-0.5, 2.2], [0.0, 1.5]]:
			var p: Vector3 = a.global_position + yon.rotated(Vector3.UP, aci[0]) * float(aci[1])
			var fy := Unclip.floor_y(player, p, 1.2, 1.6)
			if is_nan(fy) or Unclip.in_solid(player, Vector3(p.x, fy, p.z), 0.25) or not melee.walkable(a.global_position, Vector3(p.x, fy, p.z)):
				continue
			melee._clear_target(a)
			a.path.assign([Vector3(p.x, fy, p.z)])
			a.run_speed = 3.0
			n += 1
			break
	_dost_seslen(melee, player, "crowd_gasp")
	print("WAVEBOS hat geriledi dost=%d" % n)


## Bir dost düşer: karşısındaki rakibin sıradaki darbesi onu yere serer. Son dost, adı olan kişi (Leon, Hızır) düşmez
static func _dost_duser(melee: Melee, player: Player) -> void:
	var al := melee._live(melee.allies)
	if al.size() < 2:
		return _dost_seslen(melee, player)
	_dost_seslen(melee, player)
	for a: Duelist in IsDurumu.yakindan(al, player):
		if a.max_hp > 1000.0 or (a.body and a.body.has_meta("spk")) or not melee._ready_to_fight(a):
			continue
		var fo := IsDurumu.yakindan(melee._live(melee.foes).filter(func(d: Duelist) -> bool: return melee._ready_to_fight(d)), player)
		fo.sort_custom(func(b: Duelist, d: Duelist) -> bool: return a.global_position.distance_squared_to(b.global_position) \
			< a.global_position.distance_squared_to(d.global_position))
		if fo.is_empty():
			return
		var r: Duelist = fo[0]
		var uz := r.global_position.distance_to(a.global_position)
		if r.target != a:      # en yakın rakip ona yüklenir
			melee._set_target(r, a)
		if uz < 6.0:
			a.hp = minf(a.hp, r.damage)
			a.skill = 0.0
		print("WAVEBOS dost dusecek uzak=%.1f dost=%d" % [uz, al.size()])
		return


## Süre doldu, oyuncu hiç katılmadı: düşenlerin yerine yedekler arkadan koşup gelir, rakibi onlar kovar. Bu sırada oyuncuya
## saldırılmaz (sonuç değişmesin)
static func _yedek_yetisir(scene: Node3D, player: Player, melee: Melee, w: Dictionary, list: Array[Duelist], dost0: int) -> void:
	var god := melee.duel.god
	melee.duel.god = true
	melee.max_on_player = 0
	var from: Vector3 = w.get("ally_from", Vector3.INF)
	var once := melee._live(melee.allies)
	var n := clampi(dost0 - once.size(), 1, 3)
	Audio.sfx("horn", -5.0, 1.05)
	if w.has("ally_ladder"):      # surda: oyuncunun merdiveninden çıkarlar (son birkaç basamak görünür)
		var al: Dictionary = w["ally_ladder"]
		melee.reinforce_climb(n, al["base"], al["top"], al["land"])
		var i := 0
		for d: Duelist in melee._live(melee.allies):
			if d not in once and not d._climb.is_empty():      # tepenin 2,4 m altından başlar (saniyede 1,35 m çıkar)
				d._climb["t"] = maxf(0.0, float(d._climb["len"]) - 2.4) / 1.35 - 0.2 - i * 1.3
				i += 1
	elif from == Vector3.INF:
		var fo: Array[Duelist] = melee._live(melee.foes)
		from = _behind(player, melee, fo if not fo.is_empty() else list)
	if from != Vector3.INF and not w.has("ally_ladder"):
		var ileri := player.global_position - from
		ileri.y = 0.0
		melee.reinforce(n, from, player.global_position + ileri.normalized() * 1.6)
	print("WAVEBOS yedek=%d yer=%s merdiven=%s" % [n, from, w.has("ally_ladder")])
	await scene.get_tree().create_timer(0.7, false).timeout
	if gone(scene):
		return
	# Merdivenden gelen ilk yedek sur yoluna atlayınca (en çok 6 sn)
	var bek := 0.0
	while w.has("ally_ladder") and bek < 6.0 and not melee._live(melee.allies).any(func(d: Duelist) -> bool:
			return d not in once and melee._ready_to_fight(d)):
		await scene.get_tree().process_frame
		if gone(scene):
			return
		if not scene.get_tree().paused:
			bek += scene.get_process_delta_time()
	Audio.sfx("war_cry", -1.0, 0.95)
	await scene.get_tree().create_timer(1.9, false).timeout
	if gone(scene):
		return
	melee.duel.god = god


## Bir rakibi dalgaya sokar: merdivenden tırmanarak (ladders), giriş noktasından koşarak (from ya da kendiliğinden
## bulunan giriş) ya da giriş yolu yoksa eskisi gibi dövüş yerinde. i: dalgadaki sırası (giriş noktaları ve
## merdivenler sırayla paylaşılır).
## Bölüm beklerken kapandı mı (menüye dönüş, kayıt yükleme, montajın kesit geçişi): statik yardımcının
## coroutine'i sahneyle birlikte durmaz, silinmiş sahneye dokunmadan çıkmalı. Parametre tipsiz: tipli (Node)
## parametre silinmiş nesneyi çağrıda reddeder ("previously freed"), denetime hiç girilmez.
static func gone(scene: Variant) -> bool:
	return not is_instance_valid(scene) or not (scene as Node).is_inside_tree()


static func _lose_test() -> bool:
	return GameState.autotest and GameState.autotest_variant.ends_with("lose")


static func _enter(scene: Node3D, player: Player, melee: Melee, sp: Dictionary, w: Dictionary, skill: float, i: int) -> Duelist:
	# Sahnede zaten duran düellocu (kılıca davranan tüfekçi): olduğu yerde dövüşe girer
	if sp.get("duelist") is Duelist and is_instance_valid(sp["duelist"]):
		var dd: Duelist = sp["duelist"]
		melee.add_foe(dd)
		return dd
	var d := StoryDuel.make(scene, player, sp, skill, false)
	var lads: Array = w.get("ladders", [])
	if lads.is_empty() and w.has("ladder_nodes"):
		lads = melee.ladders
	if not lads.is_empty():
		var l: Dictionary = lads[i % lads.size()]
		scene.add_child(d)
		var delay := float(i / lads.size()) * 2.4 + float(i % lads.size()) * 0.7
		if l.has("down") and float(l["down"]) > 0.0:
			delay += float(l["down"]) + 1.2       # merdiven devrik: yeniden dayanınca çıkar
		# Aynı merdivenden arka arkaya çıkanlar sur yolunda aynı noktaya inip iç içe duruyordu (26 hold, VISAUDIT
		# overlap): her biri sur boyunca bir yana kayarak iner
		var land: Vector3 = l["land"]
		var along := (Vector3(l["top"]) - land).cross(Vector3.UP)
		along.y = 0.0
		var k := i / lads.size()
		if along.length() > 0.01 and k > 0:
			land += along.normalized() * (0.7 if k % 2 == 1 else -0.7)
		d.climb_in(l["base"], l["top"], land, delay)
		melee.add_foe(d)
		return d
	# Olduğu yerde (sahnede zaten görünen biri dövüşe geçiyor: sur yoluna çıkmış tırmanan)
	if sp.get("here", false):
		d.position = sp["pos"]
		scene.add_child(d)
		d.global_position = sp["pos"]
		d.look_at(Vector3(player.global_position.x, d.global_position.y, player.global_position.z), Vector3.UP)
		d.rotate_y(PI)
		melee.add_foe(d)
		return d
	var dest := StoryDuel._free_spot(player, sp["pos"])
	var delik: Dictionary = w.get("delik", {})
	if not delik.is_empty():
		scene.add_child(d)
		var ic: Vector3 = delik["ic"]
		var geri := ((ic - Vector3(delik["agiz"])) * Vector3(1, 0, 1)).normalized() * 0.9 * float(i % 3)      # karanlıkta arka arkaya dizilirler
		d.delikten_gir(delik["duvar"], ic + geri, delik["agiz"], dest, float(i) * float(w.get("stagger", 0.0)))
		melee.add_foe(d)
		return d
	var from = w.get("from", null)
	var src := Vector3.INF
	if from is Vector3:
		src = from
	elif from is Array and not (from as Array).is_empty():
		src = (from as Array)[i % (from as Array).size()]
	if src == Vector3.INF:
		src = melee.auto_entry(dest)
	# Giriş noktası oyuncunun gözü önündeyse rakip orada belirmez: yakındaki bir engelin ardından ya da kadrajın dışından koşar gelir
	var ara := src
	src = melee.gizli_giris(src, dest)
	if src == Vector3.INF:
		# Giriş yolu bulunamadı (dar yer): dövüş yerinde doğar
		d.position = dest
		scene.add_child(d)
		d.global_position = dest
		d.look_at(Vector3(player.global_position.x, d.global_position.y, player.global_position.z), Vector3.UP)
		d.rotate_y(PI)
		melee.add_foe(d)
		return d
	# "stagger": ilk bölüğün i. rakibi giriş noktasından i × stagger sn sonra çıkar (sırayla gelme; varsayılan 0: eskisi
	# gibi hepsi birlikte). "via" dizi dizisi olabilir: [[...], [...]] — rakip i, i % n. yolu izler (giriş noktalarıyla eşli).
	var via = w.get("via", [])
	if via is Array and not (via as Array).is_empty() and (via as Array)[0] is Array:
		via = (via as Array)[i % (via as Array).size()]
	var grp: int = w.get("group", int(w.get("max_active", 3)) + 2)
	var sira := float(i) * float(w.get("stagger", 0.0)) if i < grp else 0.0      # takviye (düşenin yerine) beklemez
	if ara != Vector3.INF and src != ara:
		via = [ara] + (via as Array)
	melee.arrive(d, src, dest, via, float(i % 4) * 0.35 + sira)
	melee.add_foe(d)
	return d


## Taze dostların geleceği yer: oyuncunun arkasında (rakiplerin öbür yanında), 5-9 m, yürünür ve arada duvar yok.
static func _behind(player: Player, melee: Melee, foes: Array[Duelist]) -> Vector3:
	var c := Vector3.ZERO
	for d in foes:
		c += d.global_position
	var to := (c / maxf(1.0, foes.size())) - player.global_position
	to.y = 0.0
	var dir := -to.normalized() if to.length() > 0.1 else player.global_transform.basis.z
	var space := player.get_world_3d().direct_space_state
	for dist: float in [9.0, 7.0, 5.0]:
		for a: float in [0.0, 0.4, -0.4, 0.8, -0.8]:
			var p := player.global_position + dir.rotated(Vector3.UP, a) * dist
			var fy := Unclip.floor_y(player, p, 2.0, 2.5)
			if is_nan(fy) or absf(fy - player.global_position.y) > 2.0:
				continue
			p.y = fy
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.1, 0), player.global_position + Vector3(0, 1.1, 0), 1, [player.get_rid()])
			var h := space.intersect_ray(q)
			if not h.is_empty() and Unclip.visible_body(h["collider"]):
				continue
			if Unclip.in_solid(player, p, 0.25):
				continue
			return melee.free_near(p)
	return Vector3.INF


## Geri çekilenler gözden çıkana dek bekler (en çok 2,8 sn): akış sürünce sonraki replikte konuşanın önünden
## geçmesinler (26o: yenilgiden sonra Hasan'ın sancak repliğinde kartın önünde yürüyen yeniçeri, VISAUDIT personhidden)
static func await_withdrawn(scene: Node, list: Array) -> void:
	var wt := 0.0
	while wt < 2.8:
		var any := false
		for d in list:
			if is_instance_valid(d) and (d as Node3D).visible:
				any = true
				break
		if not any:
			return
		await scene.get_tree().process_frame
		if gone(scene):
			return
		if not scene.get_tree().paused:
			wt += scene.get_process_delta_time()


## Dönüşler bitince yönetici sahneden çıkar (dönemeyen kalmışsa beklemeden yerine konur).
static func _cleanup(melee: Melee) -> void:
	if not is_instance_valid(melee):
		return
	if GameState.autotest:
		print("USTUN kalkan_tuttu=%d tekme=%d" % [Duelist.ustun["kalkan"], Duelist.ustun["tekme"]])
	var tw := melee.create_tween()
	tw.tween_interval(6.5)
	tw.tween_callback(func():
		melee.restore_now()
		melee.queue_free())

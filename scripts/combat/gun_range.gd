class_name GunRange
extends RefCounted
## Tüfek sahnesi (hikâye ve arena): oyuncu Handgun'la hedeflere ateş eder; sahne sonucu döndürür.
## Bölüm oyuncuyu yerine koyar ve sonra geri alır (saat durdurma, ışınlama bölümde kalır).
##
## spec:
##   "runners": [{"coat", "hat", "path": [Vector3...], "delay": sn, "ladder": bool}]   koşarak yaklaşan (yolun sonuna varan kaçar; ladder: omzunda merdiven)
##   "peek":    [{"coat", "hat", "pos", "face", "phase": sn}]            mazgalda görünüp saklanan (yerinde durur)
##   "targets": [Node3D...]   sahnenin kendi hareket ettirdiği hedefler (ör. gemideki tayfa); GunRange onları silmez
##   "ground":  Callable (x, z) -> y   koşanların zemini (yoksa yol noktasının y'si)
##   "crowd_box": AABB   bu kutudaki sur figürleri (Crowd.place) vurulabilen askere döner; okçular ve tüfekçiler karşılık
##              verir (WallCrowd). "crowd_side": "B" (düşman tarafı), "crowd_cap": 22
##   "shots": 4, "limit": 25.0, "speed": 2.1, "objective": metin, "look": Vector3 (hedef işareti)
##              metindeki atış sayısı ("· 4 atış") her atışta azalır
##   "mesale": true   gece: mazgaldaki her hedefin yanında meşale yanar (40 m'den karanlıkta seçilmiyor, işaret boş mazgalda sanılıyordu)
##   "yakin": 0.66   nişanda görüş açısının çarpanı (40 m'den uzak hedefte 0.5: adam büyür, isabet açısı aynı kalır)
##   "karsi_hasar": 1.0   surdan gelen karşı ateşin can bedelinin çarpanı (WallCrowd)
##   "son_soz": Callable (isabet)   atış bitince, tüfek daha eldeyken beklenen kapanış sözü (o sırada ateş kapalı)
##   "kosar_biter": true   atış bitince vurulmayan koşanlar yolunun sonuna dek koşar (yoksa ovanın ortasında yok olurlar)
## Döner: {"shots", "hits", "missed", "reached"}

const PEEK_UP := 2.2          # mazgalda görünme süresi
const PEEK_DOWN := 1.6        # siperin ardında saklanma
const PEEK_DROP := 1.0        # saklanırken ne kadar çöker (m)


## HIZ: hedefleri ve canlanan sur kalabalığını kararmış ekranda önceden kurar (22 kişi perde açıldıktan sonra tek karede
## kuruluyordu). Döneni run'a spec["hazir"] olarak verilir. Süre, görünme sırası ve karşılık ateşi run başlayınca işler.
static func hazirla(scene: Node3D, player: Player, spec: Dictionary) -> Dictionary:
	var hz := _kur(scene, player, spec)
	for s: Soldier in hz["men"]:
		if s.has_meta("peek"):
			_peek(s, float(s.get_meta("t")))
	if hz["crowd"]:
		(hz["crowd"] as WallCrowd).set_process(false)
	for i in 2:      # kişiler modellerini ilk işlemelerinde giyer: o da karanlıkta olsun
		await scene.get_tree().process_frame
		if WaveRunner.gone(scene):
			break
	return hz


static func _kur(scene: Node3D, player: Player, spec: Dictionary) -> Dictionary:
	var men: Array = []
	for r: Dictionary in spec.get("runners", []):
		var s := _man(scene, r)
		s.set_meta("path", r["path"])
		s.set_meta("t", -float(r.get("delay", 0.0)))
		s.visible = false
		men.append(s)
	for r: Dictionary in spec.get("peek", []):
		var s := _man(scene, r)
		s.global_position = r["pos"]
		s.face_toward(r.get("face", player.global_position))
		s.set_meta("base", r["pos"])
		s.set_meta("t", float(r.get("phase", 0.0)))
		s.set_meta("peek", true)
		men.append(s)
		if spec.get("mesale", false):
			var on: Vector3 = r.get("face", player.global_position) - (r["pos"] as Vector3)
			on.y = 0.0
			on = on.normalized()
			Night.torch(scene, (r["pos"] as Vector3) + on.cross(Vector3.UP) * 0.85 - on * 0.2, 2.35)
	var crowd: WallCrowd = null
	if spec.has("crowd_box"):
		var avoid: Array = men.map(func(s: Soldier): return s.get_meta("base", s.global_position))
		crowd = WallCrowd.make(scene, player, spec["crowd_box"], spec.get("crowd_side", "B"), int(spec.get("crowd_cap", 22)),
			int(player.global_position.x * 10.0), avoid)
		crowd.hasar_carpan = float(spec.get("karsi_hasar", 1.0))
	return {"men": men, "crowd": crowd}


## Tüfeği uzatana bakan oyuncu hedeflere döner (süre, ustanın yüzüne bakarken akmaya başlıyordu). Zaten o yana bakıyorsa dokunmaz.
static func don(player: Player, nokta: Vector3) -> void:
	var to := nokta - player.global_position
	var fark := wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI)
	if absf(fark) < 0.7:
		return
	player.frozen = true
	var tw := player.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(player, "rotation:y", player.rotation.y + fark, 0.6)
	tw.tween_property(player.camera, "rotation:x", atan2(to.y - player.eye_height, Vector2(to.x, to.z).length()), 0.6)
	await tw.finished


## Hedef satırına yazar. spec "hedef_kim": satırı o an tutan iş (yan iş; Hud.hedef_tut), yoksa bölümün hedefi yazılır
static func _hedefe(hud: Node, spec: Dictionary, yazi: String, yer: Variant) -> void:
	if spec.has("hedef_kim"):
		hud.hedef_tutan_yaz(spec["hedef_kim"], yazi, yer)
	else:
		hud.set_objective(yazi, yer)


static func run(scene: Node3D, hud: Hud, player: Player, spec: Dictionary) -> Dictionary:
	var hz: Dictionary = spec["hazir"] if spec.has("hazir") else _kur(scene, player, spec)
	var men: Array = hz["men"]
	var crowd: WallCrowd = hz["crowd"]
	for s: Soldier in men:      # yakmaya koşanın meşalesi yanar (Soldier.equip alevi eklemez: 20'de sönük meşaleyle koşuyorlardı)
		var uc := s.find_child("TorchTip", true, false) as Node3D
		if uc and uc.get_child_count() == 0:
			Flame.add(uc, Vector3.ZERO, 0.2, 0.38, 0.9)
	var ext: Array = (spec.get("targets", []) as Array).filter(func(n): return is_instance_valid(n) and n.visible)
	if crowd:
		ext.append_array(crowd.men)
		crowd.set_process(true)
	var was_frozen := player.frozen
	var bak: Variant = spec.get("look")
	if bak is Node3D and is_instance_valid(bak):      # kişi ya da eşya da verilebilir (dönüş atlanıyordu)
		bak = (bak as Node3D).global_position
	if bak is Vector3 and not GameState.autotest:
		await don(player, bak)
		if WaveRunner.gone(scene):
			return {"shots": 0, "hits": 0, "missed": 0, "reached": 0}
	player.frozen = false
	var gun := Handgun.new()
	scene.add_child(gun)
	gun.nisan_fov = float(spec.get("yakin", gun.nisan_fov))      # uzak hedef (40 m öteden sur): nişanda daha yakın görünür, isabet açısı aynı
	gun.targets = func() -> Array: return men + ext
	gun.begin(player, hud)
	if crowd:
		crowd.katilim(func() -> int: return gun.shots, hud)
	var shots: int = spec.get("shots", 4)
	var limit: float = spec.get("limit", 25.0)
	var speed: float = spec.get("speed", 2.1)
	var ground: Callable = spec.get("ground", Callable())
	if spec.has("objective"):
		_hedefe(hud, spec, spec["objective"], spec.get("look", null))
	var yazili := shots
	var t := 0.0
	var reached := 0
	var isaret: Soldier = null      # hedef işareti görünen bir adamın üstünde durur (surun boş ortasını gösteriyordu)
	while gun.shots < shots and t < limit:
		await scene.get_tree().process_frame
		if WaveRunner.gone(scene):
			return {"shots": 0, "hits": 0, "missed": 0, "reached": 0}
		if scene.get_tree().paused:      # duraklatmada sayaç akmaz, koşanlar ilerlemez
			continue
		# Takılan karede (yükleme, ağır sahne) koşanlar metrelerce ilerlemesin: hedefler nişan alınamadan kaçıyordu
		# (26 hold_lose: üç atış beklenirken iki)
		var dt := minf(scene.get_process_delta_time(), 0.05)
		t += dt
		reached = 0
		for s: Soldier in men:
			if s.has_meta("gun_down"):
				continue
			var st: float = float(s.get_meta("t")) + dt
			s.set_meta("t", st)
			if s.has_meta("peek"):
				_peek(s, st)
				continue
			if st < 0.0:
				continue
			var path: Array = s.get_meta("path")
			var p := along(path, st * speed)
			if p == Vector3.INF:
				reached += 1
				if spec.get("kalsin", false):      # bölümün kendi adamı: yolun sonunda kalır, artık hedef değildir
					s.set_meta("ducked", true)
				else:
					s.visible = false
				continue
			s.visible = true
			if ground.is_valid():
				p.y = ground.call(p.x, p.z)
			s.global_position = p
			_one_bak(s, path, st * speed)
			if s.rig and not s.has_meta("shoulder_load"):      # omzunda merdiven olan taşıma duruşunda yürür
				s.rig.activity = "run_a" if fmod(st * 2.6, 1.0) < 0.5 else "run_b"
		if spec.has("objective") and not men.is_empty():
			var yeni := _isaretli(men, player, isaret)
			if yeni != null:
				isaret = yeni
				yazili = shots - gun.shots
				_hedefe(hud, spec, _yazi(spec["objective"], shots, yazili), isaret.global_position + Vector3(0, 2.1, 0))
		if spec.has("objective") and yazili != shots - gun.shots:
			yazili = shots - gun.shots
			_hedefe(hud, spec, _yazi(spec["objective"], shots, yazili), spec.get("look", null))
		if reached + gun.hits >= men.size() + ext.size():
			break
	# Son atışın dumanı dağılsın
	await scene.get_tree().create_timer(0.6, false).timeout
	if WaveRunner.gone(scene):
		return {"shots": 0, "hits": 0, "missed": 0, "reached": 0}
	if gun.shots >= 4 and gun.hits == gun.shots:
		GameState.bump_stat("gun_perfect", 1, true)
	var res := {"shots": gun.shots, "hits": gun.hits, "missed": men.size() + ext.size() - gun.hits, "reached": reached}
	if crowd:
		res["missed"] = maxi(0, men.size() - gun.hits)
		crowd.finish()
	print("GUN shots=%d hits=%d missed=%d" % [gun.shots, gun.hits, res["missed"]])
	if spec.get("kalsin", false):      # "kalsin": hedefler bölümündür (30'un merdiven bölükleri), atış bitince silinmez
		men = []
	if spec.has("son_soz"):
		gun.kilit = true
		hud.set_qte("")
		_hedefe(hud, spec, "", null)
		for s: Soldier in men:
			_cekil(s, speed if spec.get("kosar_biter", false) else 0.0, ground)
		men = []
		await (spec["son_soz"] as Callable).call(gun.hits)
		if WaveRunner.gone(scene):
			return res
	gun.end()
	gun.queue_free()
	player.frozen = was_frozen
	_hedefe(hud, spec, "", null)
	for s: Soldier in men:
		_cekil(s, speed if spec.get("kosar_biter", false) else 0.0, ground)
	return res


## Hedef metnindeki toplam atış sayısının yerine kalan yazılır
static func _yazi(metin: String, toplam: int, kalan: int) -> String:
	var ad := str(toplam)
	var i := metin.rfind(ad)
	return metin if i < 0 or kalan == toplam else metin.substr(0, i) + str(maxi(kalan, 0)) + metin.substr(i + ad.length())


## İşaretlenecek hedef: işaretli olan görünür kaldıkça o; siperlenince ya da vurulunca bakışa en yakın görünen
static func _isaretli(men: Array, player: Player, simdi: Soldier) -> Soldier:
	var iyi: Soldier = null
	var en := INF
	var on := -player.camera.global_basis.z
	for s: Soldier in men:
		if not is_instance_valid(s) or not s.visible or s.has_meta("gun_down") or s.has_meta("ducked"):
			continue
		if s == simdi:
			return s
		var a := on.angle_to(s.global_position + Vector3(0, 1.5, 0) - player.camera.global_position)
		if a < en:
			en = a
			iyi = s
	return iyi


## Atış bitti: mazgalda ayakta olan siperin ardına çöküp gider, vurulan düştüğü yerde bir süre yatar (gözün önünde bir
## karede yok oluyorlardı)
static func _cekil(s: Soldier, hiz := 0.0, zemin := Callable()) -> void:
	if hiz > 0.0 and s.visible and s.is_inside_tree() and s.has_meta("path") and not s.has_meta("gun_down"):
		_kos_bitir(s, hiz, zemin)
		return
	if not s.visible or not s.is_inside_tree() or (not s.has_meta("gun_down") and (not s.has_meta("peek") or s.has_meta("ducked"))):
		s.queue_free()
		return
	var tw := s.create_tween()
	if s.has_meta("gun_down"):
		tw.tween_interval(8.0)
	else:
		tw.tween_property(s, "position:y", s.position.y - PEEK_DROP, 0.3)
	tw.tween_callback(s.queue_free)


## Vurulmayan koşan kalan yolunu koşar, sonunda (surun dibinde) kaybolur
static func _kos_bitir(s: Soldier, hiz: float, zemin: Callable) -> void:
	var yol: Array = s.get_meta("path")
	var boy := 0.0
	for i in yol.size() - 1:
		boy += (yol[i] as Vector3).distance_to(yol[i + 1])
	var d0 := maxf(0.0, float(s.get_meta("t"))) * hiz
	if boy - d0 < 0.5:
		s.queue_free()
		return
	var tw := s.create_tween()
	tw.tween_method(func(m: float) -> void:
		var p := along(yol, m)
		if p == Vector3.INF:
			return
		if zemin.is_valid():
			p.y = zemin.call(p.x, p.z)
		s.global_position = p
		_one_bak(s, yol, m)
		if s.rig:
			s.rig.activity = "run_a" if fmod(m, 1.0) < 0.5 else "run_b", d0, boy - 0.05, (boy - d0) / (hiz * 1.4))
	tw.tween_callback(s.queue_free)


## Koşan, yolunun gittiği yere bakar (yolun sonuna bakınca köşeli yolda yan yan koşuyordu)
static func _one_bak(s: Soldier, yol: Array, m: float) -> void:
	var on := along(yol, m + 0.8)
	s.face_toward(yol[-1] if on == Vector3.INF else on)


static func _man(scene: Node3D, r: Dictionary) -> Soldier:
	var s := Soldier.new(r.get("coat", Color("8a6a4a")), "stand", r.get("hat", "turban"))
	s.set_meta("no_talk", true)
	s.set_meta("climber", true)          # hendekte, dilde, mazgalda: zemin çarpışması aranmasın
	scene.add_child(s)
	if r.get("ladder", false):
		# Omuzda merdiven (yatay, adamın yanında boylu boyunca): koşan "merdiven taşıyan" olduğu görünsün
		var lad := Node3D.new()
		lad.position = Vector3(0.32, 1.55, -0.6)
		s.add_child(lad)
		Ladder.yatik(lad, 5.2, Color("6a4a2c"), 0.56, 0.42)
		if s.rig:
			s.rig.activity = ""
	return s


## Mazgaldaki savunucu: bir süre görünür (vurulabilir), sonra siperin ardına çöker (ışın taşa çarpar)
static func _peek(s: Soldier, st: float) -> void:
	var cyc := fmod(maxf(st, 0.0), PEEK_UP + PEEK_DOWN)
	var up := cyc < PEEK_UP
	var base: Vector3 = s.get_meta("base")
	var k := 1.0
	if up:
		k = clampf(cyc / 0.25, 0.0, 1.0) * clampf((PEEK_UP - cyc) / 0.25, 0.0, 1.0)
	else:
		k = 0.0
	s.global_position = base - Vector3(0, PEEK_DROP * (1.0 - k), 0)
	# Çökmüşken gövdesi siperin (surun taşının) ardında: denetçi onu taşın içinde saymasın (görünür kalır; görünmez yapmak
	# tüfek botunun hedeflerini azaltıyordu)
	if k > 0.45:
		s.remove_meta("no_audit")
	else:
		s.set_meta("no_audit", true)
	s.set_meta("up_t", cyc if up else 99.0)       # ne zamandır görünüyor (bot taze beliren hedefi seçer)
	if k > 0.6:
		if s.has_meta("ducked"):
			s.remove_meta("ducked")
	else:
		s.set_meta("ducked", true)


## Kırık çizgi boyunca d metre ilerideki nokta (sonu geçtiyse INF)
static func along(path: Array, d: float) -> Vector3:
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var l := a.distance_to(b)
		if d <= l:
			return a.lerp(b, d / l)
		d -= l
	return Vector3.INF

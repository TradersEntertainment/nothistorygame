class_name WallCrowd
extends Node3D
## Tüfek sahnesinde surdaki kalabalık gerçek olur (GunRange "crowd_box"): hedef kutusundaki çoklu ağ figürleri (Crowd.place:
## Garrison'ın surdaki savunanları) gizlenir, yerlerine vurulabilen askerler konur. Okçular ok atar, birkaçı tüfekle
## karşılık verir (fitil parlar, duman, çatırtı); oklar oyuncunun çevresine saplanır, ara sıra biri değer. Eskiden yalnız
## dört "mazgaldan bakan" vurulabiliyordu; surdaki öteki herkes süstü ve kimse karşılık vermiyordu.
## Sahne bitince vurulmayanlar yine figür olur; vurulanların figürü gizli kalır.
## Ateş etmeyen oyuncunun sonucu görünür (IsDurumu, `katilim`): yanındaki dost bağırır, sonra karşı ateş dostları düşürür.
## Oyuncuyu MIN_HP altına indirecek atış da boşa gitmez: yanındaki dosta gider. Oyuncunun canı ve olasılıklar aynı.

const HIDDEN := Transform3D(Basis(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001)), Vector3(0, -200, 0))
const ARROW_HIT := 0.18        # okun oyuncuya değme olasılığı
const GUN_HIT := 0.22
const MIN_HP := 30.0           # karşılık ateşi oyuncuyu bu canın altına indirmez (sahne yenilgiyle bitmez)

const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const AyniKisi := preload("res://scripts/npc/ayni_kisi.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const BOS_SES := 8.0           # sn: hiç ateş etmeyen oyuncuya dost bağırır
const BOS_DUSER := 14.0        # karşı ateş yanındaki dostu bulur; sonra BOS_TEKRAR sn'de bir
const BOS_TEKRAR := 8.0
const DOST_R := 18.0           # "yanındaki" dost: oyuncudan en çok bu kadar uzakta (m)

var men: Array[Soldier] = []
var player: Player
var dusen_dost := 0            # karşı ateşin düşürdüğü dostlar (bölüm okuyabilir)
var _dost_t := 0.0
var _yan := "B"                # kalabalığın tarafı (make'in side'ı)
## Hedef oyuncu değilse (43O: Büro'nun dronu alçaktan geçince): askerler ona nişan alır, isabet on_hit(nereden) çağırır.
## Iskalayan ok havada kalmaz, yay çizip yere iner. hit_mult: isabet olasılığının çarpanı (hızlı geçen dron zor vurulur)
var target: Node3D
var on_hit: Callable
var hit_mult := 1.0
var hasar_carpan := 1.0         # karşı ateşin can bedeli (20o: vuruş "yalnız 5 can" alıyor, tehlike hissedilmiyordu)
var _slots: Array = []          # [soldier, [[mmi, i, özgün dönüşüm], ...]]
var _flying: Array = []         # [ok, hız, kalan süre, saplanacağı y]
var _t := 2.5
var _rng := RandomNumberGenerator.new()


## box: dünya koordinatında kutu; side: düşman tarafı ("B" Bizans); cap: en çok kaç figür canlanır (oyuncuya yakın olanlar)
## avoid: sahnenin kendi hedeflerinin yerleri (mazgaldan bakanlar): oraya ikinci asker konmaz (figür yalnız gizlenir)
static func make(scene: Node3D, p: Player, box: AABB, side := "B", cap := 22, seed := 0, avoid: Array = [],
		tgt: Node3D = null) -> WallCrowd:
	var w := WallCrowd.new()
	w.player = p
	w.target = tgt
	w._yan = side
	w._rng.seed = seed + 1453
	scene.add_child(w)
	w._convert(scene, box, side, cap, avoid)
	return w


func _convert(scene: Node3D, box: AABB, side: String, cap: int, avoid: Array) -> void:
	var cand: Array = []
	for n in scene.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := n as MultiMeshInstance3D
		if not mmi.has_meta("crowd_spec") or not mmi.is_visible_in_tree():
			continue
		var spec: Dictionary = mmi.get_meta("crowd_spec")
		if str(spec.get("side", "O")) != side or str(spec.get("pose", "")) in ["dead", "sit", "crouch"]:
			continue
		var mm := mmi.multimesh
		Crowd.KalabalikCanli.birak(mmi)
		for i in mm.instance_count:
			var lx := mm.get_instance_transform(i)
			if lx.basis.get_scale().x < 0.1:
				continue
			var gx := mmi.global_transform * lx
			if box.has_point(gx.origin):
				cand.append([gx.origin.distance_to(_aim()), mmi, i, lx, gx, spec])
	cand.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var used := 0
	for c in cand:
		if used >= cap:
			break
		# Aynı yerde iki figür (yakın ve uzak kopya ya da üst üste) iki asker olmasın
		var gx: Transform3D = c[4]
		var taken := false
		for a: Vector3 in avoid:
			if Vector2(a.x - gx.origin.x, a.z - gx.origin.z).length() < 1.0 and absf(a.y - gx.origin.y) < 2.5:
				taken = true
		if taken:
			_hide(c[1], c[2])       # mazgaldan bakan hedefin içinde duran figür
			continue
		var dup := false
		for s: Array in _slots:
			if (s[0] as Soldier).global_position.distance_to(gx.origin) < 0.5:
				(s[1] as Array).append([c[1], c[2], c[3]])
				_hide(c[1], c[2])
				dup = true
				break
		if dup:
			continue
		var spec: Dictionary = c[5]
		var s := Soldier.new(spec.get("coat", Color("5a6a7a")), "stand", "helm")
		s.set_meta("no_talk", true)
		s.set_meta("climber", true)
		AyniKisi.kopya_giysisi(s, AyniKisi.modeli(c[1]), s.coat)
		add_child(s)
		s.global_position = gx.origin
		var f := gx.basis.z
		s.global_rotation = Vector3(0, atan2(f.x, f.z), 0)
		var arm := str(spec.get("arm", ""))
		var role := "spear"
		if arm == "bow":
			s.equip("bow")
			role = "bow"
		elif used % 5 == 2:
			s.equip("handgun")
			role = "gun"
		else:
			s.equip("spear")
		s.set_meta("role", role)
		men.append(s)
		_slots.append([s, [[c[1], c[2], c[3]]]])
		_hide(c[1], c[2])
		used += 1
	# Uzak kopyaları (siluet) da gizle: aynı figürün uzaktan görünen eşi
	for sl: Array in _slots:
		for it: Array in (sl[1] as Array).duplicate():
			var twin = (it[0] as Node).get_meta("crowd_twin") if (it[0] as Node).has_meta("crowd_twin") else null
			if twin is MultiMeshInstance3D and is_instance_valid(twin):
				# siluet birkaç yakın kümenin ortak eşi (Crowd.uzak_kur): bu kümenin kişileri orada kayık sırada
				var ti: int = int(it[1]) + int((it[0] as Node).get_meta("crowd_twin_i", 0))
				(sl[1] as Array).append([twin, ti, (twin as MultiMeshInstance3D).multimesh.get_instance_transform(ti)])
				_hide(twin, ti)


## Oyuncunun ateşini sayar (atis: Callable() -> int): boş durursa dost bağırır, sonra düşer (GunRange bağlar)
func katilim(atis: Callable, hud: Hud) -> void:
	if _dostlar().is_empty():
		_tepki_tak()
	IsDurumu.tak(self, {"ad": "sur_atesi", "oyuncu": player, "hud": hud, "say": func() -> int: return men.size() - _alive().size(),
		"iz": func() -> int: return int(atis.call()),
		"canli": func() -> bool: return is_processing() and not player.frozen and not player.is_down and not hud.is_faded(),
		"kademeler": [
			[BOS_SES, func() -> void: IsDurumu.seslen(_dostlar().map(func(n: Node) -> Node3D: return n.get("kisi")), player)],
			[BOS_DUSER, func() -> void: _dosta()]], "tekrar": BOS_TEKRAR})


## Bölüm yanında tepkili dost bırakmadıysa (26o şafağı) en yakın adsız dört askere takılır: boş durana kimse seslenmiyordu
func _tepki_tak() -> void:
	var dost := "osm" if _yan == "B" else "byz"
	var l: Array = []
	for n: Node in get_parent().find_children("*", "Node3D", true, false):
		if not (n is Soldier or n is Person) or n.get_parent() == self or Melee.side_of(n) != dost or not (n as Node3D).is_visible_in_tree() \
				or str(n.get("face_id")) not in ["", "<null>"] or n.get("rig") == null or (n.get("rig") as Rig).lock > 0 \
				or ["spk", "speaker", "climber", "corpse", "airborne", "carried", "named", "yarali"].any(func(m: String) -> bool: return n.has_meta(m)):
			continue
		var a := n.get_parent()
		while a != null and not (a is Assault or a is CannonCrew or a is Duelist):      # bunları kendi düzenekleri yürütür
			a = a.get_parent()
		if a == null and (n as Node3D).global_position.distance_to(player.global_position) < DOST_R:
			l.append(n)
	var y := IsDurumu.yakindan(l, player)
	var geri := player.global_position - _aim() if men.is_empty() else player.global_position - men[0].global_position
	geri.y = 0.0
	for k: Node3D in y.slice(0, 4):
		DostTepki.tak(k, player, {"geri": geri if geri.length() > 0.1 else Vector3(0, 0, 1)})
	print("WALLCROWD tepki takildi n=%d" % mini(4, y.size()))


## Oyuncunun yanındaki tepkili dostlar (DostTepki takılı, ayakta, adsız, işi olmayan), yakından uzağa
func _dostlar() -> Array:
	var y: Array = get_tree().get_nodes_in_group("dost_tepki").filter(func(n: Node) -> bool:
		var k := n.get("kisi") as Node3D
		return bool(n.call("saglam")) and not bool(n.call("mesgul")) and not bool(n.get("isli")) and not k.has_meta("spk") \
			and k.global_position.distance_to(player.global_position) < DOST_R)
	y.sort_custom(func(a: Node, b: Node) -> bool: return (a.get("kisi") as Node3D).global_position.distance_squared_to(player.global_position) \
		< (b.get("kisi") as Node3D).global_position.distance_squared_to(player.global_position))
	return y


## Atış oyuncunun yanındaki dostu bulur: dibine saplanır, yanındakiler siper alır. Bölümün "vurulabilir" dediği asker
## vurulup düşer, arkadaşı onu geri çeker (öbürlerini bölüm sonra koşturabilir: düşen adam ayağa fırlardı)
func _dosta(from := Vector3.INF) -> void:
	if _dost_t > 0.0:
		return
	var y := _dostlar()
	if y.is_empty():
		return
	_dost_t = 6.0
	# Ok, düşecek olana gelir (en yakına saplanıp başkası düşüyordu); vurulabilir kimse yoksa en yakının dibine
	var kurban := y.filter(func(n: Node) -> bool: return bool(n.get("vurulabilir")))
	var k := ((y[0] if kurban.is_empty() else kurban[0]) as Node).get("kisi") as Node3D
	# Surdan bir okçu ona nişan alır: ok dibine saplanır, yanındakiler ok havadayken çöker
	var okcu := _alive().filter(func(s: Soldier) -> bool: return s.get_meta("role", "") == "bow")
	var yer := k.global_position + (Vector3(0.6, 0, 0.3) if kurban.is_empty() else Vector3(0.15, 0, 0.1))
	yer.y = _ground_y(yer)
	var sn := 0.0
	if from == Vector3.INF and not okcu.is_empty():
		from = (okcu[0] as Soldier).global_position
		(okcu[0] as Soldier).face_toward(k.global_position)
		sn = _arrow(okcu[0], yer)
	DostTepki.tehdit(get_tree(), yer, "ok", sn)
	if kurban.is_empty():
		print("WALLCROWD dost siper aldi")
		return
	dusen_dost += 1
	var d: Node = kurban[0]
	get_tree().create_timer(maxf(sn, 0.05), false).timeout.connect(func() -> void:      # ok ona varınca
		if is_instance_valid(d) and bool(d.call("saglam")):
			d.call("vurul", from)
			print("WALLCROWD dost dustu n=%d" % dusen_dost))


## Figürü olmayan bir okçu ekler (43O: dronu görüp burca/sokağa koşan savunucu); finish() onu da kaldırır
func add_archer(at: Vector3, coat: Color, face: Vector3, spk := "") -> Soldier:
	var s := Soldier.new(coat, "stand", "helm")
	s.set_meta("no_talk", true)
	if spk != "":
		s.set_meta("spk", spk)      # bağıran asker: konuşma kartı onun yüzünü gösterir
	s.set_meta("climber", true)
	s.set_meta("takviye", true)
	add_child(s)
	s.global_position = at
	s.face_toward(face)
	s.equip("bow")
	s.set_meta("role", "bow")
	men.append(s)
	return s


func _hide(mmi: MultiMeshInstance3D, i: int) -> void:
	var hid: Dictionary = mmi.get_meta("hidden", {})
	hid[i] = true
	mmi.set_meta("hidden", hid)
	mmi.multimesh.set_instance_transform(i, HIDDEN)


## Sahne bitti: vurulmayanlar yine figür (kıpırdamaya devam eder), canlı askerler kalkar
func finish() -> void:
	for sl: Array in _slots:
		var s: Soldier = sl[0] as Soldier if is_instance_valid(sl[0]) else null
		var shot := not is_instance_valid(s) or s.has_meta("gun_down")
		if shot:
			continue
		for it: Array in sl[1]:
			var mmi: MultiMeshInstance3D = it[0] as MultiMeshInstance3D if is_instance_valid(it[0]) else null
			if not is_instance_valid(mmi):
				continue
			var hid: Dictionary = mmi.get_meta("hidden", {})
			hid.erase(it[1])
			mmi.multimesh.set_instance_transform(it[1], it[2])
	for a: Array in _flying:
		if is_instance_valid(a[0]):
			(a[0] as Node).queue_free()
	_flying.clear()
	# Eklenen okçular (add_archer) gözün önünde bir anda yok olmaz: kadrajdaysa yerinde kalır, bakış ayrılınca kalkar
	for s in men:
		if is_instance_valid(s) and s.has_meta("takviye") and not s.has_meta("gun_down") and _gorunur(s.global_position):
			_sonra_kaldir(s)
	queue_free()


## p'deki asker şimdi kadrajda mı (90 m'den uzaktaki seçilmez)
func _gorunur(p: Vector3) -> bool:
	var kam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return kam != null and kam.global_position.distance_to(p) < 90.0 \
			and (kam.is_position_in_frustum(p + Vector3(0, 0.9, 0)) or kam.is_position_in_frustum(p + Vector3(0, 1.8, 0)))


func _sonra_kaldir(s: Soldier) -> void:
	s.reparent(get_parent())
	var z := Timer.new()
	z.wait_time = 0.5
	z.autostart = true
	z.timeout.connect(func() -> void:
		var kam := s.get_viewport().get_camera_3d()
		if kam == null or kam.global_position.distance_to(s.global_position) > 90.0 or not kam.is_position_in_frustum(s.global_position + Vector3(0, 0.9, 0)):
			s.queue_free())
	s.add_child(z)


func _alive() -> Array[Soldier]:
	var out: Array[Soldier] = []
	for s in men:
		if is_instance_valid(s) and s.visible and not s.has_meta("gun_down"):
			out.append(s)
	return out


func _process(delta: float) -> void:
	_fly(delta)
	_dost_t = maxf(0.0, _dost_t - delta)
	if player == null or not is_instance_valid(player):
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = _rng.randf_range(1.3, 2.6)
	var live := _alive()
	if live.is_empty():
		return
	# Atıcılar: okçular ve tüfekçiler (ötekiler ara sıra taş atamaz; uzak)
	var shooters := live.filter(func(s: Soldier): return s.get_meta("role", "") != "spear")
	if shooters.is_empty():
		return
	var s: Soldier = shooters[_rng.randi() % shooters.size()]
	s.face_toward(_aim())
	if s.get_meta("role") == "gun":
		_gun_shot(s)
	else:
		_arrow(s)


## Ok: oyuncunun çevresine (çoğu kez ıska) yay çizerek iner, değdiği yere saplanır
## yer: verilirse ok oraya saplanır (yanındaki dostun dibi). Döner: uçuş süresi (0: ok atılamadı)
func _arrow(s: Soldier, yer := Vector3.INF) -> float:
	if _flying.size() >= 24:
		return 0.0
	var from := s.global_position + Vector3(0, 1.45, 0)
	var hit := yer == Vector3.INF and _rng.randf() < ARROW_HIT * hit_mult and (not GameState.autotest or target != null)
	var aim := _aim() + (Vector3.ZERO if target else Vector3(0, 1.0, 0))
	var to := aim if hit else (yer if yer != Vector3.INF else _miss_point())
	var t := clampf(from.distance_to(to) / 26.0, 0.7, 1.9)
	var stick_y := to.y
	var stop_t := t
	if target and not hit:
		# Havadaki hedefin yanından geçen ok yayını sürdürür, yere iner
		stick_y = _ground_y(to)
		stop_t = 99.0
	var v := (to - from) / t
	v.y = (to.y - from.y + 0.5 * 9.8 * t * t) / t
	var mi := MeshInstance3D.new()
	mi.mesh = Assault.arrow_mesh()
	mi.material_override = Crowd.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = from
	_flying.append([mi, v, t + 8.0, stick_y, hit, stop_t])
	Audio.sfx("yay", -9.5, _rng.randf_range(1.07, 1.18))
	if target == null and yer == Vector3.INF:
		DostTepki.tehdit(get_tree(), to, "ok", t, true)
	return t


## Tüfek: fitil parlar, namludan alev ve duman, gecikmeli çatırtı; kurşun yanından geçer ya da değer
func _gun_shot(s: Soldier) -> void:
	var at := s.global_position + s.global_transform.basis * Vector3(0.14, 1.4, 0.85)
	var dir := (_aim() + (Vector3.ZERO if target else Vector3(0, 1.2, 0)) - at).normalized()
	Handgun.blast_fx(get_parent() as Node3D, at, dir, -12.0, 0.75, 0.8)
	if target == null:
		DostTepki.tehdit(get_tree(), _aim(), "kursun", 0.0, true)      # oyuncunun yanındaki dostlar da irkilir (tüfek patlarken kıpırdamıyorlardı)
	var hit := _rng.randf() < GUN_HIT * hit_mult and (not GameState.autotest or target != null)
	var d := at.distance_to(_aim())
	get_tree().create_timer(clampf(d / 340.0, 0.03, 0.2), false).timeout.connect(func():
		if not is_instance_valid(player):
			return
		if hit:
			_wound(6.0, at)
		else:
			Audio.sfx("kursun", -10.0, 1.42)
			Vfx.dust(get_parent() as Node3D, _miss_point(), 0.25))


func _wound(amount: float, from: Vector3) -> void:
	if target:
		if on_hit.is_valid():
			on_hit.call(from)
		return
	if player.hp - amount < MIN_HP:
		Fx.trauma(0.25)
		Audio.sfx("darbe", -6.0, 1.35)
		_dosta(from)
		return
	player.hurt(minf(amount * hasar_carpan, player.hp - MIN_HP), from, true)


## Oyuncunun yanına (1–3 m) bir nokta: kulenin tahtası, korkuluk ya da aşağıdaki zemin
func _miss_point() -> Vector3:
	if target:
		# Havadaki hedefin 1,5–4 m yanı (ok yanından vızıldayarak geçer)
		var dir := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.4, 0.6), _rng.randf_range(-1, 1)).normalized()
		return target.global_position + dir * _rng.randf_range(1.5, 4.0)
	var p := player.global_position
	var a := _rng.randf() * TAU
	var r := _rng.randf_range(1.0, 3.0)
	var q := p + Vector3(cos(a) * r, 2.0, sin(a) * r)
	var ray := PhysicsRayQueryParameters3D.create(q, q + Vector3(0, -40.0, 0), 1)
	ray.exclude = [player.get_rid()]
	var hitr := get_world_3d().direct_space_state.intersect_ray(ray)
	return (hitr["position"] as Vector3) if not hitr.is_empty() else Vector3(q.x, p.y, q.z)


func _aim() -> Vector3:
	return target.global_position if target and is_instance_valid(target) else player.global_position


func _ground_y(q: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(q + Vector3(0, 2.0, 0), q + Vector3(0, -120.0, 0), 1)
	var hitr := get_world_3d().direct_space_state.intersect_ray(ray)
	return (hitr["position"] as Vector3).y if not hitr.is_empty() else q.y - 60.0


func _fly(delta: float) -> void:
	for k in range(_flying.size() - 1, -1, -1):
		if k >= _flying.size():
			break               # isabet sahneyi bitirdi (finish okları temizledi; 43O'da dronun acil yükselişi)
		var a: Array = _flying[k]
		var n: Node3D = a[0] as Node3D if is_instance_valid(a[0]) else null
		a[2] = float(a[2]) - delta
		if not is_instance_valid(n) or float(a[2]) <= 0.0:
			if is_instance_valid(n):
				n.queue_free()
			_flying.remove_at(k)
			continue
		var v: Vector3 = a[1]
		if v == Vector3.ZERO:
			continue
		a[5] = float(a[5]) - delta
		v.y -= 9.8 * delta
		a[1] = v
		n.global_position += v * delta
		n.look_at(n.global_position + v, Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT)
		n.rotate_object_local(Vector3.UP, PI)
		if float(a[5]) <= 0.0 or n.global_position.y <= float(a[3]):
			a[1] = Vector3.ZERO
			if bool(a[4]):
				n.visible = false
				_wound(5.0, n.global_position - v.normalized() * 6.0)
			else:
				Audio.sfx("ok_yer", -16.5, 1.21)

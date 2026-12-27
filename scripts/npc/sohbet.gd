extends Node
## SOHBET HALKASI (kör tur 3: "kimse kimseye bakmıyor"; 12, 0, 43o, 21o). 3–5 kişilik öbekte sırayla biri konuşur; ötekilerin başı ona,
## gövdesi öbeğe döner, dinleyen arada başını sallar, arada başka yere bakar. Yakında gerçekten konuşan biri (talking) varsa öbek onu dinler.
##   const Sohbet := preload("res://scripts/npc/sohbet.gd")
##   Sohbet.halka([a, b, c])                          # Person ya da Soldier; seyrek duruyorlarsa birbirine yaklaşırlar (komşu arası 1,1 m)
##   Sohbet.halka([a, b, c], {"topla": false})        # yerleri değişmez (odak verilince de değişmez)
##   Sohbet.halka([a, b, c], {"odak": masa})          # arada bakılan şey (harita, ateş, sini): Node3D ya da Vector3
##   Sohbet.halka([a, b, c], {"govde": false})        # yalnız baş döner (masaya, ateşe dönük duran); oturanda kendiliğinden böyle
##   Sohbet.halka([a, b, c], {"sessiz": true})        # ağız ve el oynamaz, yalnız bakışırlar (tören, nöbet)
## Bitirmek: dönen düğümü queue_free. Sahne kişiye look_target, talking, iş, yürüyüş ya da kilit verince o kişi halkadan çıkar, bitince döner.

const Donus := preload("res://scripts/npc/donus.gd")
const SIRA := Vector2(3.2, 6.5)      # bir kişinin konuşması (sn)
const ARA := Vector2(0.4, 1.3)
const DON_EN := 0.5                  # gövde öbeğin ortasından konuşana en çok bu kadar döner (rad)
const DON_HIZ := 2.4
const TOPLA := 1.1                   # sohbet eden iki komşunun arası (m)
const EL := [6, 3, 1, 0, 4, 2]       # dinleyenlerin el duruşu, sırayla: kollar kavuşuk, el kuşakta, el belde, eller önde… (GDeri.EL_TUR)
const GOZ := 4.0                     # m, bu kadar yaklaşan oyuncuya yalnız bir kişi kısaca bakar
const Dinle := preload("res://scripts/npc/dinle.gd")
const AGIR := Vector2(3.0, 6.5)      # sn: dinleyen bu arayla ağırlığını öbür bacağa geçirir; bir kararda yalnız bir kişi
const DUYMA := 6.5                   # m, gerçekten konuşan bu yakınlıktaysa öbek ona döner

var kisiler: Array = []
var odak: Variant = null
var govde := true
var sessiz := false
var topla := true
var _goz_t := 1.5
var _rng := RandomNumberGenerator.new()
var _konusan: Node3D
var _t := 0.0
var _yok := 0.0
var _ara := 0.6
var _bak := {}                       # kişi → [bakılan (Node3D ya da Vector3), kalan sn]
var _agir := {}                      # kişi → sonraki ağırlık geçişine kalan sn
var _yon := {}                       # kişi → gövdenin hedef yönü (rad, dünya)
var _ilk := true
var _son: Node3D                     # en son konuşan (sıra ona hemen dönmez)


static func halka(grup: Array, ops := {}) -> Node:
	var g: Array = grup.filter(func(n: Variant) -> bool: return n is Node3D and is_instance_valid(n) and n.get("rig") != null)
	if g.size() < 2:
		return null
	var s: Node = load("res://scripts/npc/sohbet.gd").new()
	s.name = "SohbetHalkasi"
	s.kisiler = g
	s.odak = ops.get("odak")
	s.govde = ops.get("govde", true)
	s.sessiz = ops.get("sessiz", false)
	s.topla = ops.get("topla", s.odak == null)
	s._rng.seed = hash(str(g[0].name) + str(g.size()))
	(g[0] as Node).get_parent().add_child.call_deferred(s)
	return s


static func _bos_mu(k: Variant) -> bool:
	if not is_instance_valid(k) or not (k as Node3D).is_inside_tree() or not (k as Node3D).is_visible_in_tree():
		return false
	var r: Rig = k.get("rig")
	if r == null or r.head == null or r.lock > 0 or r.speed > 0.2 or k.get("talking") == true or k.get("_busy") == true:
		return false
	var lt = k.get("look_target")
	if lt != null and is_instance_valid(lt):
		return false
	return r.activity == "" or r.activity.begins_with("sit") or r.activity in OTUR


const AYAK := ["", "arms_folded", "hands_behind"]
const OTUR := ["bagdas", "sirt_dayali", "otur_kutuk", "otur_sandik", "otur_eyer", "otur_tabure", "arms_folded", "hands_behind"]


static func _bas(n: Variant) -> Vector3:
	if n is Vector3:
		return n
	if n is Camera3D:
		return (n as Camera3D).global_position
	var r = (n as Node).get("rig")
	return (r as Rig).head.global_position if r is Rig and r.head != null else (n as Node3D).global_position + Vector3(0, 0.1, 0)


## Seyrek duran öbek ortasına doğru toplanır (sahne kurulurken bir kez). Önü kapalı olan yerinde kalır; oyuncunun gözü önünde kimse kaymaz
func _yaklas() -> void:
	var a: Array = kisiler.filter(func(k: Variant) -> bool: return _bos_mu(k) and (k.rig as Rig).activity in AYAK)
	if a.size() < 2 or a.size() < kisiler.size():
		return
	var c := Vector3.ZERO
	for k: Node3D in a:
		c += k.global_position / a.size()
	var cam := get_viewport().get_camera_3d()
	if LoadingScreen.current == null and cam != null and cam.global_position.distance_to(c) < 40.0 and cam.is_position_in_frustum(c + Vector3.UP):
		return
	var ort := 0.0
	var enaz := INF
	for k: Node3D in a:
		var en := INF
		for o: Node3D in a:
			if o != k:
				en = minf(en, k.global_position.distance_to(o.global_position))
		ort += en / a.size()
		enaz = minf(enaz, en)
	var f := maxf(TOPLA / maxf(ort, 0.1), 0.85 / maxf(enaz, 0.1))
	if f > 0.92:
		return
	var sek := SphereShape3D.new()
	sek.radius = 0.26
	for k: Node3D in a:
		var p := c + (k.global_position - c) * f
		var y := Unclip.floor_y(k, Vector3(p.x, k.global_position.y, p.z), 0.5, 0.5)
		if is_nan(y):
			continue
		p.y = y
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = sek
		q.transform = Transform3D(Basis(), p + Vector3(0, 0.9, 0))
		var dolu := false
		for h: Dictionary in k.get_world_3d().direct_space_state.intersect_shape(q, 8):
			var n: Node = h["collider"]
			while n != null and not n in kisiler:
				n = n.get_parent()
			dolu = dolu or n == null
		if not dolu:
			k.global_position = p


func _process(dt: float) -> void:
	_t -= dt
	_yok -= dt
	if _yok <= 0.0:
		_yok = 0.12
		_karar(0.12)
	if not govde:
		return
	for k: Variant in _yon:
		if is_instance_valid(k) and _bos_mu(k) and (k.rig as Rig).activity in AYAK:
			var n := k as Node3D
			var y := float(_yon[k])
			var p := n.get_parent() as Node3D
			if p != null:
				y -= p.global_rotation.y
			if _ilk:
				n.rotation.y = y
			else:
				Donus.adim(n, y, dt, 0.12, DON_HIZ)
	if not _yon.is_empty():
		_ilk = false


func _karar(dt: float) -> void:
	kisiler = kisiler.filter(func(k: Variant) -> bool: return is_instance_valid(k))
	if kisiler.size() < 2:
		queue_free()
		return
	if _ilk:
		if topla:
			topla = false
			_yaklas()
		var kay := _rng.randi() % 3
		for i in kisiler.size():      # her dinleyen ayrı el duruşunda (sahne kendi duruşunu verdiyse o kalır)
			(kisiler[i] as Node).set_meta(&"halka", true)      # bakışını bu parça yönetir (Dinle dokunmaz)
			if not (kisiler[i] as Node).has_meta("el_tur"):
				(kisiler[i] as Node).set_meta("halka_el", EL[(i + kay) % EL.size()])
	var bos: Array = kisiler.filter(_bos_mu)
	var c := Vector3.ZERO
	for k: Node3D in kisiler:
		c += k.global_position / kisiler.size()
	# Gerçek konuşan (replik): öbek susar, onu dinler
	var ses: Node3D = null
	for p: Node in get_tree().get_nodes_in_group("persons"):
		if p.get("talking") == true and p is Node3D and (p as Node3D).is_visible_in_tree() and (p as Node3D).global_position.distance_to(c) < DUYMA:
			ses = p
			break
	if ses != null:
		_sus()
		_konusan = ses
		_t = ARA.y
	elif _konusan == null or not is_instance_valid(_konusan) or not _konusan in bos or _t <= 0.0:
		if _konusan != null:
			_son = _konusan
			_sus()
			if not sessiz:      # söz bitince biri güler, biri başını sallar
				var din := bos.filter(func(k: Variant) -> bool: return k != _son and k.has_method("emote") and (k.rig as Rig).activity in AYAK)
				din.shuffle()
				if din.size() > 0 and _rng.randf() < 0.45:
					din[0].emote("laugh")
				if din.size() > 1 and _rng.randf() < 0.6:
					din[1].emote("nod")
			_t = -0.01
			_ara = _rng.randf_range(ARA.x, ARA.y)
		var aday := bos.filter(func(k: Variant) -> bool: return k != _son)
		if not aday.is_empty() and (_t < -_ara or _ilk):      # iki konuşma arasında kısa sessizlik: bakışlar yerinde kalır
			_konusan = aday[_rng.randi() % aday.size()]
			_t = _rng.randf_range(SIRA.x, SIRA.y)
			if not sessiz and _konusan.get("chatting") != null:
				_konusan.set("halkada", true)
				_konusan.set("chatting", true)
	# Yaklaşan oyuncuya yalnız bir dinleyen kısaca bakar, yine söze döner
	_goz_t -= dt
	var goz: Node3D = null
	var cam := get_viewport().get_camera_3d()
	if _goz_t <= 0.0 and cam != null and cam.global_position.distance_to(c + Vector3(0, 1.5, 0)) < GOZ:
		var din := bos.filter(func(k: Variant) -> bool: return k != _konusan)
		if not din.is_empty():
			goz = din[_rng.randi() % din.size()]
			_goz_t = _rng.randf_range(8.0, 15.0)
	var gecti := false
	for k: Node3D in bos:
		if k != _konusan:
			_agir[k] = float(_agir.get(k, _rng.randf_range(0.5, AGIR.y))) - dt
			if not gecti and float(_agir[k]) <= 0.0:
				gecti = Dinle.agirlik(k, _rng)
				_agir[k] = _rng.randf_range(AGIR.x, AGIR.y)
		if "halkada" in k:
			k.set("halkada", true)
			if k != _konusan and k.get("chatting") == true:      # halka kurulmadan başlamış ortam sohbeti: sırası gelmeyen konuşup dururdu
				k.set("chatting", false)
		var r: Rig = k.rig
		if r.stare_t > 0.6:      # başka bir şeye (tuhaflığa) bakıyor
			r.bak_yer = Vector3.INF
			continue
		var b: Array = _bak.get(k, [null, 0.0])
		b[1] = float(b[1]) - dt
		if k == goz:
			b = [cam, _rng.randf_range(0.9, 1.5)]
		elif b[0] is Camera3D and float(b[1]) > 0.0:
			pass
		elif _konusan == null:
			pass
		elif k == _konusan:
			# Konuşan dinleyenlere sırayla bakar, arada anlattığı şeye
			if b[0] == null or float(b[1]) <= 0.0 or (b[0] is Node3D and not is_instance_valid(b[0])):
				var l := kisiler.filter(func(x: Variant) -> bool: return x != k)
				b = [odak if odak != null and _rng.randf() < 0.35 else l[_rng.randi() % l.size()], _rng.randf_range(1.4, 3.0)]
		elif float(b[1]) <= 0.0:
			# Dinleyen: çoğu zaman konuşana, arada odağa ya da yanındakine; bazen başını sallar
			var x := _rng.randf()
			b = [_konusan, _rng.randf_range(2.5, 5.0)]
			if x < 0.16:
				b = [odak if odak != null else kisiler[_rng.randi() % kisiler.size()], _rng.randf_range(0.8, 1.6)]
				if not b[0] is Vector3 and b[0] == k:
					b[0] = _konusan
			elif x < 0.4 and not sessiz and ses == null and r.activity == "" and k.has_method("emote"):
				k.emote("nod")
		elif b[0] is Node3D and b[0] != _konusan and float(b[1]) > 1.7:
			b[0] = _konusan
		_bak[k] = b
		if b[0] == null or (not b[0] is Vector3 and not is_instance_valid(b[0])):
			continue
		r.bak_yer = _bas(b[0])
		r.stare_t = 0.3
		# Gövde: öbeğin ortasına, oradan konuşana doğru en çok DON_EN
		var o := c - k.global_position
		var s := _bas(b[0]) - k.global_position
		if Vector2(o.x, o.z).length() < 0.25:
			o = s
		var a := atan2(o.x, o.z)
		if not _yon.has(k) or (k != _konusan and _konusan != null):
			var h := _bas(_konusan) - k.global_position if k != _konusan and _konusan != null else s
			_yon[k] = a + clampf(wrapf(atan2(h.x, h.z) - a, -PI, PI) * 0.4, -DON_EN, DON_EN)


func _sus() -> void:
	if _konusan != null and is_instance_valid(_konusan) and _konusan in kisiler and _konusan.get("chatting") == true:
		_konusan.set("chatting", false)
	_konusan = null


func _exit_tree() -> void:
	_sus()
	for k: Variant in kisiler:
		if is_instance_valid(k):
			if "halkada" in k:
				k.set("halkada", false)
			(k as Node).remove_meta("halka_el")
			(k as Node).remove_meta(&"halka")
			var r = k.get("rig")
			if r is Rig:
				r.bak_yer = Vector3.INF

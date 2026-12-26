class_name Chicken
extends Node3D
## Sinerji: Niko'nun surdan fırlattığı, her seferinde geri gelen ve sonunda Tolga'nın
## peşine takılan tavuk (GDD §5.15). Kanat çırpar, kafasını sallar; follow ayarlanınca
## hedefin arkasından sekerek gelir.

const CK = preload("res://scripts/world/ist/canli_kit.gd")

var follow: Node3D
var flapping := false
## Serbest tavuk (ordugâh kümesi): yard boş değilse içinde dolaşır, yaklaşınca kaçar, köşede yakalanır.
var yard := Rect2()
var _wild_target := Vector3.INF      # INF: hedef henüz seçilmedi (sıfırdı: tavuklar dünyanın ortasına yürüyüp alandan çıkıyordu)
var _bekle := -1.0                    # hedefe varınca durup bakınma süresi
var _uzak_dt := 0.0                   # kameradan uzakken biriken süre
var _catch_cd := 0.0
var _t := 0.0
var _body: Node3D
var _head: Node3D
var _wings: Array[Node3D] = []
const AyakHayvan := preload("res://scripts/npc/ayak_hayvan.gd")
const Gercek := preload("res://scripts/npc/tavuk_model.gd")
const Pesinden := preload("res://scripts/npc/pesinden.gd")
var _pes    # Pesinden: follow varken yürüyüş (zemin, katı, hız)
var don := ""            # tüy rengi (tavuk_model.gd DON); boşsa tek tavuk ak, sürüdekiler yerine göre ayrı
var _sk: Skeleton3D      # gerçek modelin iskeleti (yoksa yordamsal gövde)
var _son := Vector3.INF
var _adim := 0.0
var _ah    # AyakHayvan: gövdenin zemine uyumu (eğim, yükseklik)


func _ready() -> void:
	add_to_group("tavuk")
	_t = randf() * 5.0
	_body = Node3D.new()
	add_child(_body)
	# CANLI (kalite notu 32): tavuk canli_kit'ten (kesit halkalı gövde ve boyun, ibik, sakal, gaga, kuyruk yelpazesi,
	# kanatlar ayrı pivotta); kutu yok. Arayüz aynı: _body, _head, _wings (z ekseninde çırpar).
	if Gercek.hazir():
		if don == "":
			don = "ak" if not yard.has_area() and not String(name).begins_with("Tavuk") else ["kestane", "koyu", "ak", "sari"][absi(roundi(position.x * 7.0) + roundi(position.z * 3.0) + get_index()) % 4]
		_sk = Gercek.kur(_body, don)
		_head = Node3D.new()      # bas ve kanatlar: dönüşleri iskelete yazılan vekiller (arayüz aynı)
		_body.add_child(_head)
		for i in 2:
			_wings.append(Node3D.new())
			_body.add_child(_wings[i])
	else:
		var kit: Dictionary = CK.dugum("tavuk", {"lod": 0, "golge": false})
		_body.add_child(kit["root"])
		var p: Dictionary = kit["p"]
		_head = p["bas"]
		_wings.append(p["kanat_l"])
		_wings.append(p["kanat_r"])
	_ah = AyakHayvan.kur(self, [_body], 0.0, 0.0)


func _process(delta: float) -> void:
	# Alanında gezinen tavuk 40 m'den uzaktayken saniyede birkaç kez, birikmiş süreyle yürür
	if yard.has_area() and follow == null and not flapping:
		_uzak_dt += delta
		var cam := get_viewport().get_camera_3d()
		if cam and _uzak_dt < 0.22 and cam.global_position.distance_squared_to(global_position) > 1600.0:
			return
		delta = _uzak_dt
	_uzak_dt = 0.0
	_t += delta
	if _ah and not flapping:
		_ah.guncelle(delta)
	if yard.has_area() and follow == null:
		_wild(delta)
	var kos: bool = follow != null and _pes != null and _pes.hiz > 4.6      # peşten koşarken kanat aralanıp çırpar
	for i in _wings.size():
		var s := -1.0 if i == 0 else 1.0
		var ac := s * sin(_t * 3.0) * 0.08
		if flapping:
			ac = s * (0.9 + sin(_t * 30.0) * 0.6)
		elif kos:
			ac = s * (0.45 + sin(_t * 26.0) * 0.3)
		_wings[i].rotation.z = ac if flapping else lerpf(_wings[i].rotation.z, ac, clampf(delta * 20.0, 0.0, 1.0))
	_head.rotation.x = (sin(_t * 7.0) * 0.25 if not _tunedi else 0.35) if not flapping else -0.4
	if follow:
		if _pes == null:
			_pes = Pesinden.new(self)
		var fb := follow.global_transform.basis
		var once := global_position
		_moving = _pes.adim(delta, follow, follow.global_position + fb.z * 1.2 + fb.x * 0.6)
		if _moving:
			var to := global_position - once
			if Vector2(to.x, to.z).length() > 0.0005:
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
			_body.position.y = absf(sin(_t * 14.0)) * 0.08
		else:
			_body.position.y = 0.0
	elif _tunedi and not flapping:
		pass
	elif not flapping:
		_body.position.y = absf(sin(_t * 2.0)) * 0.01
	if _sk:
		_iskelet(delta)


## Vekillerin dönüşü kemiklere; yürüyünce bacaklar yolun uzunluğuna göre sırayla adım atar, durunca toplanır
func _iskelet(delta: float) -> void:
	_sk.set_bone_pose_rotation(Gercek.BAS, Quaternion.from_euler(_head.rotation))
	for i in 2:
		_sk.set_bone_pose_rotation(Gercek.KANAT_L + i, Quaternion.from_euler(_wings[i].rotation))
	var yol := 0.0
	if _son != Vector3.INF:
		yol = Vector2(global_position.x - _son.x, global_position.z - _son.z).length()
	_son = global_position
	var yurur := yol > 0.1 * delta and yol < 8.0 * delta
	_adim = fposmod(_adim + yol * 22.0, TAU) if yurur else 0.0
	for i in 2:
		var h := sin(_adim + PI * i) * 0.6 if yurur else 0.0
		var q := _sk.get_bone_pose_rotation(Gercek.BACAK_L + i)
		_sk.set_bone_pose_rotation(Gercek.BACAK_L + i, q.slerp(Quaternion(Vector3.RIGHT, h), clampf(delta * 18.0, 0.0, 1.0)))


var _moving := false
var _peck_tw: Tween


## Gagalar: gövde öne eğilir, baş iki kez iner (Sinerji mektubu gagalamaya çalışır).
func peck() -> void:
	if _peck_tw and _peck_tw.is_valid():
		_peck_tw.kill()
	_peck_tw = create_tween()
	for i in 3:
		_peck_tw.tween_property(_body, "rotation:x", 0.55, 0.12).set_trans(Tween.TRANS_SINE)
		_peck_tw.tween_property(_body, "rotation:x", 0.0, 0.16)


## 0.99.138 CI (10b, 43o VISAUDIT icice): tavuğun gezdiği alan kümesin çitinden ÇIT_PAY içeride. Hedef çitin tam
## üstüne düşebiliyordu; nokta sorgusu (gövde ortası) çitin 12 cm'lik katısını kaçırıyor, baş ya da kuyruk çite giriyordu.
const CIT_PAY := 0.35
const GOVDE_R := 0.2


func _alan() -> Rect2:
	return yard.grow(-CIT_PAY)


func _wild_pick() -> void:
	var a := _alan()
	_wild_target = Vector3(randf_range(a.position.x, a.end.x), global_position.y, randf_range(a.position.y, a.end.y))


## Ordugâhta gece mi (CampDay.gece): tavuk karanlıkta gezmez, kümesin dibine çekilir
var _tunedi := false


func _gece_tune(delta: float) -> bool:
	var par := get_parent()
	if par == null or par.get("gece") != true:
		_tunedi = false
		return false
	var sira := 0
	for o in par.get_children():
		if o == self:
			break
		if o is Chicken and (o as Chicken).yard == yard:
			sira += 1
	# Kümes alanın köşesinde (CampDay._build_chicken_yard: köşeden 0,9 × 0,8 m içeride, 1,2 m'lik kulübe); önüne sokulurlar
	var yer := Vector3(yard.position.x + 1.86 + (sira % 2) * 0.12, global_position.y, yard.position.y + 0.5 + sira * 0.4)
	var to := yer - global_position
	to.y = 0.0
	if to.length() > 0.12:
		var cam := get_viewport().get_camera_3d()
		if not _tunedi and (cam == null or cam.global_position.distance_to(global_position) > 12.0 or not cam.is_position_in_frustum(global_position)):
			global_position = yer      # kimse bakmıyor: gece çökmüş, çoktan yerindedir
		else:
			var yeni := global_position + to.normalized() * minf(to.length(), delta * 0.6)
			if not _dolu(yeni):
				global_position = yeni
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
				_tunedi = false
				return true
	_tunedi = true
	_body.position.y = lerpf(_body.position.y, -0.13, clampf(delta * 3.0, 0.0, 1.0))      # çöker: bacaklar gövdenin altında
	return true


## Kümes davranışı: gezinir, oyuncu 3 m'ye girince kanat çırparak kaçar; 0.9 m'de yakalanır (Tolga ise sayılır).
func _wild(delta: float) -> void:
	_catch_cd = maxf(0.0, _catch_cd - delta)
	var sc := get_tree().current_scene
	var pl: Player = sc.get("player") as Player if sc else null
	var speed := 0.6
	flapping = false
	if pl and not pl.frozen:
		var away := global_position - pl.global_position
		away.y = 0.0
		var d := away.length()
		if d < 0.9 and _catch_cd <= 0.0:
			_caught(pl)
			return
		if d < 3.0:
			speed = 3.1
			flapping = true
			_wild_target = global_position + away.normalized() * 1.5
			var a := _alan()
			_wild_target.x = clampf(_wild_target.x, a.position.x, a.end.x)
			_wild_target.z = clampf(_wild_target.z, a.position.y, a.end.y)
	if not flapping and _gece_tune(delta):
		return
	if not _wild_target.is_finite():
		_wild_pick()
	var to := _wild_target - global_position
	to.y = 0.0
	if to.length() < 0.2:
		if _bekle < 0.0:
			_bekle = randf_range(0.4, 1.4)
		_bekle -= delta
		if _bekle <= 0.0:
			_bekle = -1.0
			_wild_pick()
		_body.position.y = 0.0
		return
	_bekle = -1.0
	var yeni := global_position + to.normalized() * minf(to.length(), delta * speed)
	# G30 (iç içe denetimi): kümesteki öbür tavuğa 0,35 m'den çok sokulmaz; iç içe kalırsa ondan uzaklaşır
	for o in get_tree().get_nodes_in_group("tavuk"):
		if o == self or (o as Node3D).get_parent() != get_parent():
			continue
		var fark := yeni - (o as Node3D).global_position
		fark.y = 0.0
		if fark.length() < 0.35:
			if fark.length() < 0.001:
				fark = Vector3(randf() - 0.5, 0, randf() - 0.5)
			yeni = (o as Node3D).global_position + fark.normalized() * 0.35
			yeni.y = global_position.y
			_wild_pick()
	# G30 (iç içe denetimi): kümesin içindeki katıya (tünek kulübesi) girmez; önü doluysa başka yere yönelir
	if _dolu(yeni):
		_wild_pick()
		return
	global_position = yeni
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
	_body.position.y = absf(sin(_t * (18.0 if speed > 1.0 else 9.0))) * (0.12 if speed > 1.0 else 0.03)


## Tavuğun gövdesi (0,30 m yükseklikte GOVDE_R yarıçaplı küre: baştan kuyruğa ~40 cm) bir katıya değiyor mu
## (çarpışma katmanı 1; kişiler ve kendisi sayılmaz). Küre zeminden 10 cm yukarıda kalır.
static var _q: PhysicsShapeQueryParameters3D      # küre ve sorgu bir kez kurulur (her karede yenisi kuruluyordu)

func _dolu(p: Vector3) -> bool:
	if not is_inside_tree():
		return false
	if _q == null:
		_q = PhysicsShapeQueryParameters3D.new()
		var kure := SphereShape3D.new()
		kure.radius = GOVDE_R
		_q.shape = kure
		_q.collision_mask = 1
	var q := _q
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.30, 0))
	for h in get_world_3d().direct_space_state.intersect_shape(q, 4):
		var col: Object = h["collider"]
		if col is StaticBody3D and not is_ancestor_of(col):
			return true
	return false


func _caught(pl: Player) -> void:
	_catch_cd = 4.0
	Audio.sfx_at("cartoon_boing", self, -7.0)
	# Kanat çırpıp kümesin öbür ucuna kaçar (çitten ve kulübeden uzakta boş bir yere; bulamazsa yerinde kalır)
	var a := _alan()
	var far := global_position
	for k in 12:
		var aday := Vector3(a.position.x + a.size.x * randf(), global_position.y, a.position.y + a.size.y * randf())
		if not _dolu(aday):
			far = aday
			break
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + Vector3(0, 0.8, 0), 0.2)
	tw.tween_property(self, "global_position", far, 0.5)
	if pl.hand_style != "tolga" or GameState.autotest:
		return
	var n := int(GameState.flags.get("chicken_catches", 0)) + 1
	GameState.flags["chicken_catches"] = n
	if n >= 3:
		GameState.flags["chickens_3"] = true
	GameState.bump_stat("chicken_catches")
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud:
		hud.bark("SPK_TOLGA", "D_CHICKEN_CATCH_%d" % mini(n, 4), 2.5)

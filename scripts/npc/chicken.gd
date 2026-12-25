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
var _wild_target := Vector3.ZERO
var _catch_cd := 0.0
var _t := 0.0
var _body: Node3D
var _head: Node3D
var _wings: Array[Node3D] = []
const AyakHayvan := preload("res://scripts/npc/ayak_hayvan.gd")
const Gercek := preload("res://scripts/npc/tavuk_model.gd")
var don := ""            # tüy rengi (tavuk_model.gd DON); boşsa tek tavuk ak, sürüdekiler yerine göre ayrı
var _sk: Skeleton3D      # gerçek modelin iskeleti (yoksa yordamsal gövde)
var _son := Vector3.INF
var _adim := 0.0
var _ah    # AyakHayvan: gövdenin zemine uyumu (eğim, yükseklik)


func _ready() -> void:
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
	_t += delta
	if _ah and not flapping:
		_ah.guncelle(delta)
	if yard.has_area() and follow == null:
		_wild(delta)
	var flap := flapping or (follow != null and _moving)
	for i in _wings.size():
		var s := -1.0 if i == 0 else 1.0
		_wings[i].rotation.z = s * (0.9 + sin(_t * 30.0) * 0.6) if flapping else s * sin(_t * 3.0) * 0.08
	_head.rotation.x = sin(_t * 7.0) * 0.25 if not flapping else -0.4
	if follow:
		var target := follow.global_position - follow.global_transform.basis.z * -1.2 + follow.global_transform.basis.x * 0.6
		target.y = follow.global_position.y
		var to := target - global_position
		to.y = 0.0
		_moving = to.length() > 0.4
		if _moving:
			global_position += to.normalized() * minf(to.length(), delta * 4.0)
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
			_body.position.y = absf(sin(_t * 14.0)) * 0.08
		else:
			_body.position.y = 0.0
		global_position.y = lerpf(global_position.y, follow.global_position.y, clampf(delta * 6.0, 0.0, 1.0))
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
	var yurur := yol > 0.1 * delta and yol < 6.0 * delta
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
	var to := _wild_target - global_position
	to.y = 0.0
	if to.length() < 0.2:
		if _wild_target == Vector3.ZERO or randf() < 0.02:
			_wild_pick()
		_body.position.y = 0.0
		return
	var yeni := global_position + to.normalized() * minf(to.length(), delta * speed)
	# G30 (iç içe denetimi): kümesteki öbür tavuğa 0,35 m'den çok sokulmaz; iç içe kalırsa ondan uzaklaşır
	for o in get_parent().get_children():
		if o == self or not (o is Chicken):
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
func _dolu(p: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var kure := SphereShape3D.new()
	kure.radius = GOVDE_R
	q.shape = kure
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.30, 0))
	q.collision_mask = 1
	for h in get_world_3d().direct_space_state.intersect_shape(q, 4):
		var col: Object = h["collider"]
		if col is StaticBody3D and not is_ancestor_of(col):
			return true
	return false


func _caught(pl: Player) -> void:
	_catch_cd = 4.0
	Audio.sfx("cartoon_boing", -8.0)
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

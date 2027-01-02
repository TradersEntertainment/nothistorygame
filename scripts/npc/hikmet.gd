class_name Hikmet
extends Node3D
## Hikmet Amca: pijamalı, koca kafalı, bıyıklı, gözlüklü emekli mucit.
## Low-poly parçalardan kurulur. Konuşurken bıyığı oynar, oyuncuya döner.

const C_PAJAMA := Color("5b7fb3")
const C_STRIPE := Color("a9c1e3")
const C_SKIN := Color("e0a57e")
const C_HAIR := Color("c9c9c9")

var talking := false
var _mouth: MeshInstance3D
var look_target: Node3D:
	set(v):
		if v != null and v == look_target and has_meta(&"_hud_turned"):
			remove_meta(&"_hud_turned")      # bölüm aynı bakışı kendisi de verdi: söz bitince geri alınmaz (Dinle.al)
		look_target = v
		bakis_kare = Engine.get_process_frames()
var bakis_kare := -1       # bakışın en son verildiği kare (Dinle)
const Donus := preload("res://scripts/npc/donus.gd")
var _head: Node3D
var _mustache: MeshInstance3D
var _body: Node3D
var _t := 0.0
var _busy := false
var _kick_anim := false
var _kick_leg: Node3D
var _slipper: MeshInstance3D
var _leg_l: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _eyes: Node3D
var rig: Rig
## W20 FX-E onarım (#5): GDeri'nin el uzanma IK'sı (Person.reach_to'nun alanları; GDeri kisi.get ile okur). Chapter3.tepsi_koy2
## tepsiyi bırakan eli bıraktığı yerden bununla çeker: Hikmet Person değil, alanlar yoktu, model eli bebeğin (kısa) kolunun
## açısıyla tepsinin üstüne fırlıyordu (stüdyo tepsi_kare t2 1,70: avuç tepsinin 19 cm üstünde, ortasında)
var _uzan_w := 0.0
var _uzan_hedef := Vector3.ZERO
var _uzan_sol := false

signal kick_hit


func _ready() -> void:
	CharKit.kukla_basla()
	_body = Node3D.new()
	add_child(_body)
	# Bacaklar ve gövde (çizgili pijama). İki bacak da kalçadan döner (yürüme; sağ bacak tekme). CharKit parçaları.
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.1, 0.66, 0)
	_body.add_child(_leg_l)
	var knee_l := CharKit.leg(_leg_l, C_PAJAMA, Color("6b4a3a"), 0.66, 0.088)
	_kick_leg = Node3D.new()
	_kick_leg.position = Vector3(0.1, 0.66, 0)
	_body.add_child(_kick_leg)
	var knee_r := CharKit.leg(_kick_leg, C_PAJAMA, Color("6b4a3a"), 0.66, 0.088)
	# Terlik (tekmede uçan parça): ayağın üstünde ayrı, yassı yuvarlak
	var ank := CharKit.ankle_of(knee_r)
	var ank_off := ank.position if ank != knee_r else Vector3.ZERO
	_slipper = CharKit.ball(ank, 0.08, Vector3(0, -0.27, 0.06) - ank_off, Color("8a5a40"), Vector3(1.05, 0.45, 1.8))
	CharKit.torso(_body, C_PAJAMA, C_SKIN, 0.27, 1.0, 1.26)
	for i in 4:
		Props.cyl(_body, 0.285 - i * 0.012, 0.035, Vector3(0, 0.74 + i * 0.14, 0), C_STRIPE, Vector3.ZERO, 16)
	# Kollar
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.3, 1.2, 0.02)
	_body.add_child(_arm_l)
	var elbow_l := CharKit.arm(_arm_l, C_PAJAMA, C_SKIN, 0.5)
	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.3, 1.2, 0.02)
	_body.add_child(_arm_r)
	var elbow_r := CharKit.arm(_arm_r, C_PAJAMA, C_SKIN, 0.5)
	# Kafa (bilerek büyük): kel tepe, yanlarda kabarık kır saç, kocaman beyaz bıyık, yuvarlak gözlük
	_head = Node3D.new()
	_head.position = Vector3(0, 1.5, 0)
	_body.add_child(_head)
	_eyes = Node3D.new()
	_head.add_child(_eyes)
	var brows := Node3D.new()
	_head.add_child(brows)
	_mouth = CharKit.face(_head, _eyes, brows, C_SKIN, C_HAIR, 0.25, 1.2, {"wrinkles": true, "bags": true, "brow_tilt": -6.0, "nose": "potato", "nose_s": 1.15})
	for sx: int in [-1, 1]:
		CharKit.ball(_head, 0.1, Vector3(sx * 0.22, 0.04, -0.08), C_HAIR, Vector3(0.7, 1.0, 1.3))
	CharKit.ball(_head, 0.12, Vector3(0, 0.02, -0.2), C_HAIR, Vector3(1.6, 0.9, 0.6))
	_mustache = MeshInstance3D.new()
	_head.add_child(_mustache)
	_mustache.position = Vector3(0, -0.1, 0)
	_mustache.mesh = null
	var mh := Node3D.new()
	_mustache.add_child(mh)
	mh.position = Vector3(0, 0.1, 0)
	CharKit.mustache(mh, Color("e8e8e4"), 0.25, 1.6)
	var gy := 0.25 * CharKit.EYE_Y
	Props.ring(_head, 0.044, 0.055, Vector3(-0.0863, gy, 0.245), Color("222222"), Vector3(90, 0, 0))
	Props.ring(_head, 0.044, 0.055, Vector3(0.0863, gy, 0.245), Color("222222"), Vector3(90, 0, 0))
	Props.box(_head, Vector3(0.06, 0.01, 0.01), Vector3(0, gy + 0.01, 0.25), Color("222222"))
	# Kemerde koli bandı (her zaman yanında)
	Props.ring(_body, 0.05, 0.1, Vector3(0.24, 0.7, 0.12), Color("c98a3a"), Vector3(0, 0, 80))

	CharKit.bake(self, [_body, _leg_l, _kick_leg, knee_l, knee_r, _arm_l, _arm_r, elbow_l, elbow_r, _head, _eyes, brows, _mustache], [_slipper, _mouth], [_eyes, brows])
	# Etkileşim alanı
	Props.interactable(self, "hikmet", Vector3(0.7, 1.8, 0.7), Vector3(0, 0.9, 0))
	add_to_group("persons_hikmet")
	rig = Rig.new(self, {"body": _body, "head": _head, "arm_l": _arm_l, "arm_r": _arm_r, "leg_l": _leg_l,
		"leg_r": _kick_leg, "eyes": _eyes, "brows": brows, "arm_rest_z": 0.21,
		"knee_l": knee_l, "knee_r": knee_r, "elbow_l": elbow_l, "elbow_r": elbow_r})
	preload("res://scripts/npc/g_deri.gd").giydir(self, rig)      # G25: kadro modeli (modeli yoksa eski bebek)


func _process(delta: float) -> void:
	_t += delta
	if GameState.autotest:
		Unclip.walk_audit(self)
	# Hafif sallanma; nefes, yürüme, bakınma, jestler Rig'de
	if not _busy:
		_body.rotation.z = sin(_t * 0.9) * 0.02
	# Tekmeye yürürken iskelet adım atar; yalnız tekmenin kendisi (_kick_anim) jestleri durdurur (eskiden bütün tekme
	# boyunca "meşgul" sayılıp adım atmadan panele kayıyor, dönüşte geri geri kayıyordu)
	rig.update(delta, talking, _kick_anim)
	# Konuşurken bıyık oynar
	var open := LipSync.mouth(_t, delta) if talking else 0.0
	_mustache.position.y = -0.1 + open * 0.03
	if _mouth:
		var dudak := Vector3(rig.mouth_x if rig else 1.0, 0.22 * (1.0 + open * 2.8), _mouth.scale.z)
		if dudak != _mouth.scale:
			_mouth.scale = dudak
	# Hedefe dön
	if look_target and not _busy:
		var to := look_target.global_position - global_position
		to.y = 0.0
		if to.length() > 0.1:
			if rig != null and rig.speed > 0.35:
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 4.0, 0.0, 1.0))
			else:
				Donus.bakisla(self, look_target, to, true, delta)      # önce baş, sonra gövde


## Makineye tekme: yürür, sağ bacağını geri çeker, savurur (terlik uçar gibi olur), geri döner.
## Darbe anında kick_hit sinyali gelir.
## stand verilirse tekmeyi o noktadan atar (izleyen kamera onu yandan görsün diye).
func kick(target: Vector3, stand := Vector3.INF) -> void:
	_busy = true
	var start := global_position
	var mid := stand
	if stand == Vector3.INF:
		var to := target - start
		to.y = 0.0
		mid = start + to.normalized() * maxf(0.0, to.length() - 0.75)
	mid.y = start.y
	var walk := mid - start
	if walk.length() > 0.05:
		rotation.y = atan2(walk.x, walk.z)
	var face := target - mid
	# Yürüyüş hızında (~1.5 m/sn): uzaktan 0.7 sn'de gelince ışınlanmış gibi görünüyordu
	var secs := clampf(walk.length() / 1.5, 0.35, 2.5)
	var tw := create_tween()
	tw.tween_property(self, "global_position", mid, secs).set_trans(Tween.TRANS_SINE)
	# Açılar kısa yoldan döner (atan2 farkı 180'i aşınca karakter kendi etrafında tam tur atıyordu)
	var yaw_walk := rotation.y
	var yaw_face := yaw_walk + wrapf(atan2(face.x, face.z) - yaw_walk, -PI, PI)
	tw.tween_property(self, "rotation:y", yaw_face, 0.2)
	tw.tween_callback(func(): _kick_anim = true)
	# Geri çekiş: gövde geriye yatar, bacak arkaya
	tw.tween_property(_kick_leg, "rotation:x", deg_to_rad(40), 0.35).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_body, "rotation:x", -0.12, 0.35)
	tw.tween_interval(0.15)
	# Savuruş
	tw.tween_property(_kick_leg, "rotation:x", deg_to_rad(-85), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_body, "rotation:x", 0.18, 0.13)
	tw.tween_callback(func(): kick_hit.emit())
	tw.tween_interval(0.25)
	tw.tween_property(_kick_leg, "rotation:x", 0.0, 0.3)
	tw.parallel().tween_property(_body, "rotation:x", 0.0, 0.3)
	tw.tween_interval(0.2)
	tw.tween_callback(func(): _kick_anim = false)
	# Dönüş: geri geri kaymaz, döner ve yürüyerek yerine gider
	var back := start - mid
	if back.length() > 0.05:
		tw.tween_property(self, "rotation:y", yaw_face + wrapf(atan2(back.x, back.z) - yaw_face, -PI, PI), 0.3)
	tw.tween_property(self, "global_position", start, secs).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_kick_anim = false
	_busy = false


## Person.set_activity'nin aynısı: ortak kod Hikmet'e de aynı adla iş verir (olmayan çağrı 3.4'ün sonunda sahneyi yarıda kesiyordu)
func set_activity(ne: String) -> void:
	if rig:
		rig.activity = ne


func emote(kind: String) -> void:
	if has_meta("jestsiz"):      # bölüm duruşunu kendi kurmuş (3: telsiz ağzında): altyazıdaki sahne notu kolunu kaldırmaz
		return
	if not _busy:
		await rig.emote(kind)


func is_kicking() -> bool:
	return _busy


## Bir noktaya dön (yalnız yatay: karakter eğilmez; look_at karakteri öne/arkaya yatırıyordu).
func face_toward(p: Vector3) -> void:
	var to := p - global_position
	if Vector2(to.x, to.z).length() > 0.01:
		global_rotation = Vector3(0, atan2(to.x, to.z), 0)


## 1453'teki Hikmet: babasının çiftesi sırtında, çapraz, kayışıyla (Bölüm 8'de duvardan indirdi).
func carry_gun() -> void:
	if _body == null or _body.has_node("Shotgun"):
		return
	var g := Blades.shotgun(_body)
	g.name = "Shotgun"
	g.position = Vector3(-0.2, 0.62, -0.272)      # kilit ve kabza sırtın içine giriyordu
	g.rotation_degrees = Vector3(0, 0, -38)
	_kayis().name = "GunStrap"


## Kayış: namlu dibinden sol omzun üstüne, göğsü çapraz geçip sağ kalçanın üstünden dipçiğe (gövdenin yüzeyine göre ölçüldü).
## Düz bir çubuktu: gövdenin ortasında kalıyor, hiç görünmüyordu
const KAYIS: Array[Vector3] = [Vector3(0.19, 1.10, -0.232), Vector3(0.175, 1.26, -0.212), Vector3(0.155, 1.385, -0.155), Vector3(0.14, 1.445, -0.045),
	Vector3(0.125, 1.405, 0.07), Vector3(0.09, 1.30, 0.142), Vector3(0.035, 1.19, 0.172), Vector3(-0.035, 1.08, 0.187), Vector3(-0.11, 0.975, 0.168),
	Vector3(-0.185, 0.89, 0.115), Vector3(-0.245, 0.835, 0.02), Vector3(-0.222, 0.79, -0.105), Vector3(-0.16, 0.735, -0.215), Vector3(-0.128, 0.71, -0.262)]

func _kayis() -> MeshInstance3D:
	var c := Curve3D.new()
	c.bake_interval = 0.02
	for i in KAYIS.size():
		var t := (KAYIS[mini(i + 1, KAYIS.size() - 1)] - KAYIS[maxi(i - 1, 0)]) / 6.0
		c.add_point(KAYIS[i], -t, t)
	var p := c.get_baked_points()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var once: Array[Vector3] = []
	for i in p.size():
		var yol := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var dis := Vector3(p[i].x * 0.6, maxf(0.0, p[i].y - 1.36) * 3.0, p[i].z)      # gövdeden dışa (omuzda yukarı)
		dis = (dis - yol * dis.dot(yol)).normalized()
		var en := yol.cross(dis) * 0.0175
		var kose: Array[Vector3] = [p[i] - en, p[i] - en + dis * 0.005, p[i] + en + dis * 0.005, p[i] + en]
		if i > 0:
			for k in 4:
				var m := (k + 1) % 4
				for v: Vector3 in [once[k], kose[k], kose[m], once[k], kose[m], once[m]]:
					st.add_vertex(v)
		once = kose
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mt := Props.mat(Color("5a3a22"), 0.0, false, "", false).duplicate() as StandardMaterial3D
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mt
	_body.add_child(mi)
	return mi


extends Node
## Surdaki canlı okçu (Garrison): birkaç saniyede bir yayı gerer (Rig "aim"), bir an nişan alır, oku ovaya bırakır
## (yay çizip hendeğin ötesine düşer, saplanır), sonra yayı indirip bekler. Ebeveyn bir Person'dır (yayı "Bow").

var _t := 0.0
var _next := 0.0
var _state := "rest"
var _arrows: Array = []     # [MeshInstance3D, hız, kalan süre, yer yüksekliği]
## Okun düştüğü uzaklık (m, önüne). İç surdakiler (Garrison) dış surun üstünden ovaya atar: daha uzak.
var reach := Vector2(16.0, 32.0)
var su := false               # önü su (Haliç suru, 18b): düşen ok dikine saplanıp durmaz, küçük bir sıçramayla batar
var hedef := Vector3.INF      # verilirse (talim nişangâhı, dünya noktası) ok düz gider ve hedefe saplanır
var inis := Vector2.ZERO      # verilirse (dünya y aralığı): ok yere değil bu yükseklikte bir yüze saplanır (22o: karşı sur)
var yan := 5.0                # iki yana saçılım (m)
## Aşağıda düşman yok (Garrison.sakin_yap): atmaz, yayı yanında bakınır
var sakin := false
## Bu kişiyi şu an Nisanci yönetiyor (scripts/combat/nisanci.gd): yeni iş yok, yalnız uçmakta olan oklar iner
var ara := false
var _bak := 0.0
var _yaw := INF
var _gizli := false
var _esya: Node3D             # son bulunan "Bow" (HIZ A12: her karede bütün iskelet aranmasın)


## Elindeki eşya: hâlâ bu kişideyse saklanan, değilse yeniden aranır.
func _esyam(p: Node) -> Node3D:
	if not is_instance_valid(_esya) or _esya.name != &"Bow" or not p.is_ancestor_of(_esya):
		_esya = p.find_child("Bow", true, false) as Node3D
	return _esya


func _ready() -> void:
	add_to_group("sur_dongu")
	_next = randf_range(1.0, 4.0)


## Oklar sahnenin çocuğu, onları yürüten tek yer burası: okçu silinince havada donup kalıyorlardı
func _exit_tree() -> void:
	for a: Array in _arrows:
		if is_instance_valid(a[0]):
			(a[0] as Node).queue_free()
	_arrows.clear()


## Okçu gizlenince (okçuluk oyunu nişangâhını kaldırır) saplanmış okları da gizlenir
func _oklar_gizle(on: bool) -> void:
	_gizli = on
	for a: Array in _arrows:
		if is_instance_valid(a[0]):
			(a[0] as Node3D).visible = not on


func _process(delta: float) -> void:
	var p := get_parent() as Person
	if p == null or not p.visible or p.rig == null:
		if not _gizli:
			_oklar_gizle(true)
		return
	if _gizli:
		_oklar_gizle(false)
	if ara:
		_state = "rest"
		_fly(delta)
		return
	# Vurulup düşen ya da siperine çöken okçu yay germez (yerde yatan ok atıyordu)
	if p.has_meta("yigilma") or p.has_meta("yarali") or p.rig.activity == "crouch":
		_state = "rest"
		_t = 0.0
		_fly(delta)
		return
	_t += delta
	var bow := _esyam(p)
	match _state:
		"rest":
			if bow:
				bow.rotation.x = lerpf(bow.rotation.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))
			if sakin:
				_bakin(p, delta)
			elif _yaw != INF:      # yeniden savaş: ovaya döner
				p.rotation.y = lerp_angle(p.rotation.y, _yaw, clampf(delta * 5.0, 0.0, 1.0))
				if absf(angle_difference(p.rotation.y, _yaw)) < 0.03:
					_yaw = INF
			if _t >= _next and not sakin and not p.talking and p.look_target == null:
				_t = 0.0
				_dur = randf_range(1.1, 1.6)
				_state = "draw"
				p.rig.activity = "aim"
		"draw":
			if bow:
				bow.rotation.x = lerpf(bow.rotation.x, 1.45, clampf(delta * 6.0, 0.0, 1.0))
			if _t >= _dur:
				_t = 0.0
				_state = "rest"
				_next = randf_range(2.5, 5.5)
				_loose(p)
				p.rig.activity = ""
	_fly(delta)


var _dur := 1.3


## Sakin nöbet: ara ara yana, ovaya, yine önüne bakar (konuşurken karışmaz)
func _bakin(p: Person, delta: float) -> void:
	if _yaw == INF:
		_yaw = p.rotation.y
	if p.talking or p.look_target != null:
		return
	p.rotation.y = lerp_angle(p.rotation.y, _yaw + _bak, clampf(delta * 2.5, 0.0, 1.0))
	if _t >= _next:
		_t = 0.0
		_next = randf_range(2.5, 6.0)
		_bak = 0.0 if randf() < 0.4 else randf_range(-0.7, 0.7)


## Ok: nişan yönüne (okçunun önü, ovaya), 1.3–1.9 sn uçuş, hendek ve ötesindeki yere düşer.
func _loose(p: Person) -> void:
	if hedef != Vector3.INF:
		_nisana(p)
		return
	var fwd := p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3.BACK
	var from := p.global_position + Vector3(0, 1.45, 0) + fwd * 0.5
	var to := p.global_position + fwd * randf_range(reach.x, reach.y) + p.global_basis.x * randf_range(-yan, yan)
	to.y = 0.0 if su else Assault.ground_y(to.x, to.z)
	if inis != Vector2.ZERO:
		to.y = randf_range(inis.x, inis.y)
	var t := randf_range(1.5, 2.1) if reach.x > 24.0 else randf_range(1.3, 1.9)
	var v := (to - from) / t
	v.y = (to.y - from.y + 0.5 * 9.8 * t * t) / t
	var mi := MeshInstance3D.new()
	mi.mesh = Assault.arrow_mesh()
	mi.material_override = Crowd.material()
	(get_tree().current_scene if get_tree().current_scene else get_tree().root).add_child(mi)      # sahne değişirken geçerli sahne boştur
	mi.global_position = from
	_arrows.append([mi, v, 18.0 + t, to.y])
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(from) < 14.0:
		Audio.sfx_at("yay", from, -6.5, randf_range(1.07, 1.18))


func _nisana(p: Person) -> void:
	var a := p.global_position + Vector3(0, 1.45, 0) + (hedef - p.global_position).normalized() * 0.5
	var sac := randf() * TAU
	# Saçılım hedefin yüzünde (atış yönüne dik): dünya X'ine göreydi, yana dönük nişangâhta ok yüzün önüne/arkasına saplanıyordu
	var yan := (hedef - a).cross(Vector3.UP).normalized()
	var b := hedef + (yan * cos(sac) + Vector3.UP * sin(sac)) * 0.55 * sqrt(randf())
	var sure := a.distance_to(b) / 32.0
	var v := (b - a) / sure
	v.y += 4.9 * sure
	var mi := MeshInstance3D.new()
	mi.mesh = Assault.arrow_mesh()
	mi.material_override = Crowd.material()
	(get_tree().current_scene if get_tree().current_scene else get_tree().root).add_child(mi)      # sahne değişirken geçerli sahne boştur
	mi.global_position = a
	_arrows.append([mi, v, 45.0, -INF, sure, b])
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(a) < 14.0:
		Audio.sfx_at("yay", a, -6.5, randf_range(1.07, 1.18))


func _fly(delta: float) -> void:
	for k in range(_arrows.size() - 1, -1, -1):
		var a: Array = _arrows[k]
		var n: Node3D = a[0] as Node3D if is_instance_valid(a[0]) else null
		a[2] = float(a[2]) - delta
		if not is_instance_valid(n) or float(a[2]) <= 0.0:
			if is_instance_valid(n):
				n.queue_free()
			_arrows.remove_at(k)
			continue
		var v: Vector3 = a[1]
		if v == Vector3.ZERO:
			continue       # saplanmış: süresi dolunca kalkar
		v.y -= 9.8 * delta
		a[1] = v
		n.global_position += v * delta
		n.look_at(n.global_position + v, Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT)
		n.rotate_object_local(Vector3.UP, PI)
		if a.size() > 4:
			a[4] = float(a[4]) - delta
			if float(a[4]) <= 0.0:      # nişangâha saplandı
				n.global_position = (a[5] as Vector3) - v.normalized() * 0.25
				a[1] = Vector3.ZERO
		elif su and n.global_position.y <= float(a[3]):
			var sahne := get_tree().current_scene
			Vfx.water_drops(sahne, n.global_position, float(a[3]), 9, 3.0, 0.035)
			Vfx.water_ring(sahne, n.global_position, float(a[3]), 0.1, 0.8, 1.1, 0.55)
			n.queue_free()
			_arrows.remove_at(k)
		elif v.y < 0.0 and n.global_position.y <= float(a[3]):      # yükselirken daha varmamıştır
			n.global_position.y = float(a[3])
			n.global_position -= v.normalized() * 0.18
			a[1] = Vector3.ZERO
			a[2] = minf(float(a[2]), 12.0)

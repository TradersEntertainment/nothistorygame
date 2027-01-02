class_name Goat
extends Node3D
## Pazarın kaçak keçisi: ortalıkta dolaşır, yaklaşınca kaçar, köşeye sıkışınca yakalanır.
## G30: HayvanModel açıkken gövde gerçek keçi modeli (kara kıl keçisi; yürüme animasyonu hızla ayak kaymasız). Arayüz aynı.

const CK = preload("res://scripts/world/ist/canli_kit.gd")

var bounds := Rect2(-6, 4, 12, 10)     # x, z alanı
var chase: Node3D                       # yaklaşınca kaçacağı kişi
var follow: Node3D                      # peşine takıldığı kişi (Bölüm 9, 8.4: pijamalı Hikmet'i kovalar)
var takip_ara := 1.4                    # peşindekine bundan çok sokulmaz (oyuncuya sokulan keçi yazı kutusunun altında kalıyordu)
var caught := false
## Yakalandı ve bölüm onu yürütüyor (6a: tüccara götürülür): sekmenin ortasında havada kalmaz, yere iner; yer değiştirdiği
## hızda adım atar, durunca bacakları düzelir. Kapalıyken yakalanan keçi eskisi gibi donuk (10B onu havaya uçuruyor).
var goturulen := false
var _son := Vector3.INF
var _target := Vector3.ZERO
var _t := 0.0
var _legs: Array[Node3D] = []
var _dust_t := 0.0
const AyakHayvan := preload("res://scripts/npc/ayak_hayvan.gd")
var _ah    # AyakHayvan: gövdenin zemine uyumu (eğim, yükseklik)
## Zemin yüksekliği (ebeveyn yereli x, z → y). Boşsa zemin y 0 (eski davranış). 0.99.126: 8y'nin ovası yeni surda 3,5 m
## aşağıda, keçiler y 0'da havada yürüyordu.
var zemin := Callable()
var kacis_hiz := 2.6      # yürüyen oyuncu 3,2 m/sn: yakalanması istenmeyen keçide yükselt
var _hm      # HayvanModel ya da DortAyak (ikisinde de hiz, ayak_z)
const DortAyak := preload("res://scripts/npc/dort_ayak.gd")
const H := 0.72


func _taban() -> float:
	return float(zemin.call(position.x, position.z)) if zemin.is_valid() else 0.0


func _ready() -> void:
	if zemin.is_valid():
		position.y = _taban()
	var gercek := DortAyak.hazir("keci")      # kara kıl keçisi; yürüyüşü kendi kuruyor
	if gercek or HayvanModel.var_mi("keci"):
		_hm = DortAyak.yeni("keci", H) if gercek else HayvanModel.yeni("keci", H, {})
		_hm.name = "Body"
		add_child(_hm)
		var az: Vector2 = _hm.ayak_z()
		_ah = AyakHayvan.kur(self, [_hm], az.x, az.y)
		_pick_target()
		return
	# CANLI (kalite notu 32): keçi canli_kit'ten (kesit halkalı gövde, geriye kıvrık boynuz, sakal, eklemli bacak); kutu yok.
	var kit: Dictionary = CK.dugum("keci", {"lod": 0, "birlestir": ["kulak"]})
	var body: Node3D = kit["root"]
	body.name = "Body"
	add_child(body)
	var p: Dictionary = kit["p"]
	for i in 4:
		_legs.append(p["b%d" % i])
	_ah = AyakHayvan.kur(self, [body], (to_local(_legs[0].global_position).z + to_local(_legs[1].global_position).z) * 0.5,
		(to_local(_legs[2].global_position).z + to_local(_legs[3].global_position).z) * 0.5)
	_pick_target()


func _pick_target() -> void:
	for i in 6:      # insanın, taburenin üstüne hedef seçmez
		_target = Vector3(randf_range(bounds.position.x, bounds.end.x), 0, randf_range(bounds.position.y, bounds.end.y))
		if not _dolu(_target):
			return


# Engeller: aynı sahnedeki kişiler (çarpışmaları yok) ve katı eşya. Keçi dümdüz hedefe gidip oturan askerin, taburenin
# içinden geçiyordu.
const KISI_PAY := 0.85
var _kisiler: Array[Node3D] = []
var _kisi_t := 0.0
var _yan := 1.0      # en son dolandığı yan (önünde sağa sola titremesin)

func _dolu(p: Vector3) -> bool:
	for k in _kisiler:
		if is_instance_valid(k) and k.is_visible_in_tree() and Vector2(k.global_position.x - p.x, k.global_position.z - p.z).length() < KISI_PAY:
			return true
	if not is_inside_tree():
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.26
	q.shape = s
	q.transform.origin = Vector3(p.x, global_position.y - position.y + _taban() + 0.42, p.z)
	q.collision_mask = 1
	for n: Node3D in [chase, follow]:
		if n is CollisionObject3D:
			q.exclude = q.exclude + [(n as CollisionObject3D).get_rid()]
	for h: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 4):
		var c := h["collider"] as Node
		if c and not is_ancestor_of(c):
			return true
	return false


## Önündeki yarım metre boş mu (köşeden de kesmesin diye iki noktada)
func _acik(gp: Vector3, e: Vector3) -> bool:
	return not _dolu(gp + e * 0.5) and not _dolu(gp + e * 0.2)


## Gidilecek yön: önü doluysa engelin çevresinden (önce son dolandığı yandan). Bir engele değiyorsa en yakın boş yana çıkar.
func _yon(d: Vector3, delta: float) -> Vector3:
	_kisi_t -= delta
	if _kisi_t <= 0.0:
		_kisi_t = 1.0
		_kisiler.clear()
		for n in get_parent().get_children():
			if (n is Person or n is Soldier) and n != chase and n != follow:
				_kisiler.append(n)
	var gp := global_position
	if _dolu(gp):
		for u: float in [0.3, 0.6, 1.0]:
			for a: float in [0.0, 0.6, 1.2, 1.8, 2.4, PI]:
				for y: float in [_yan, -_yan]:
					if not _dolu(gp + d.rotated(Vector3.UP, a * y) * u):
						return d.rotated(Vector3.UP, a * y)
		return d
	if _acik(gp, d):
		return d
	for a: float in [0.45, 0.9, 1.35, 1.8]:
		for y: float in [_yan, -_yan]:
			var e := d.rotated(Vector3.UP, a * y)
			if _acik(gp, e):
				_yan = y
				return e
	return Vector3.ZERO


## Götürülürken: zemine iner, bacaklar gerçek yatay hıza göre salınır
func _goturulur(delta: float) -> void:
	_t += delta
	var eg := 0.0
	if _ah:
		_ah.guncelle(delta)
		eg = _ah.egim
	var gp := global_position
	var hiz := 0.0
	if _son != Vector3.INF and delta > 0.0:
		hiz = Vector2(gp.x - _son.x, gp.z - _son.z).length() / delta
	_son = gp
	position.y = lerpf(position.y, _taban(), clampf(delta * 8.0, 0.0, 1.0))
	if _hm:
		_hm.hiz = hiz
	for i in _legs.size():
		var a := sin(_t * 14.0 + i * PI) * 0.5 * clampf(hiz / 1.6, 0.0, 1.0) + eg
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, a, clampf(delta * 14.0, 0.0, 1.0))


## Durur: zemine iner, bacaklar dinlenmeye döner
## Peşindekinin yüzüne bakar ("Keçi beni süzüyor" denirken başını eğip yeri kokluyordu)
var _suzdu := false

func _suz(kim: Node3D) -> void:
	if _hm and _hm.has_method("bakis"):
		_suzdu = true
		var goz = kim.get("camera")
		_hm.bakis((goz as Node3D).global_position if goz is Node3D else kim.global_position + Vector3(0, 1.5, 0), 0.9)


func _yerinde(delta: float, eg: float) -> void:
	position.y = lerpf(position.y, _taban(), clampf(delta * 8.0, 0.0, 1.0))
	for leg in _legs:
		leg.rotation.x = lerpf(leg.rotation.x, eg, clampf(delta * 8.0, 0.0, 1.0))
	if _hm:
		_hm.hiz = 0.0


var _bleat_t := randf_range(6.0, 14.0)


func _process(delta: float) -> void:
	if caught:
		if goturulen:
			_goturulur(delta)
		elif _hm:
			_hm.hiz = 0.0
		return
	_t += delta
	var eg := 0.0
	if _ah:
		_ah.guncelle(delta)
		eg = _ah.egim
	# Ara sıra meler (bölüm boyunca sessizdi); kaçarken daha sık
	_bleat_t -= delta
	if _bleat_t <= 0.0:
		_bleat_t = randf_range(7.0, 16.0)
		Audio.sfx_at("goat", self, -10.0)
	var speed := 1.2
	var kacar := false
	if _suzdu and not is_instance_valid(follow):      # peşini bıraktı: baş yerine döner
		_suzdu = false
		_hm.bak = 0.0
		_hm.egil = 0.0
	if follow and is_instance_valid(follow):
		# Peşinden gelir: yanına kadar sokulur, orada durup ona bakar, ara sıra dürtmek için bir adım daha atar
		var to_f := follow.global_position - global_position
		to_f.y = 0.0
		_suz(follow)
		if to_f.length() > takip_ara:
			_target = follow.global_position - to_f.normalized() * (takip_ara - 0.4)
			speed = 2.2 if to_f.length() > 3.0 else 1.4
		else:
			_target = global_position
			rotation.y = lerp_angle(rotation.y, atan2(to_f.x, to_f.z), clampf(delta * 4.0, 0.0, 1.0))
			_yerinde(delta, eg)
			return
	elif chase:
		var away := global_position - chase.global_position
		away.y = 0.0
		if away.length() < 3.5:
			# Kaçar: ama alanın dışına çıkamaz, köşede sıkışır
			_target = global_position + away.normalized() * 2.0
			_target.x = clampf(_target.x, bounds.position.x, bounds.end.x)
			_target.z = clampf(_target.z, bounds.position.y, bounds.end.y)
			speed = kacis_hiz
			kacar = true
			_bleat_t = minf(_bleat_t, randf_range(0.5, 2.5))
	var to := _target - global_position
	to.y = 0.0
	if to.length() < 0.3:
		# Köşeye sıkıştı: yere iner, durur, kovalayana döner (sekmenin ortasında havada kalıp olduğu yerde koşuyordu)
		_yerinde(delta, eg)
		if kacar:
			var bak := chase.global_position - global_position
			rotation.y = lerp_angle(rotation.y, atan2(bak.x, bak.z), clampf(delta * 5.0, 0.0, 1.0))
		else:
			_pick_target()
		return
	var yon := _yon(to.normalized(), delta)
	if yon == Vector3.ZERO:      # dört yanı dolu: durur, başka yere bakar
		_yerinde(delta, eg)
		if not kacar:
			_pick_target()
		return
	global_position += yon * minf(to.length(), delta * speed)
	rotation.y = lerp_angle(rotation.y, atan2(yon.x, yon.z), clampf(delta * 6.0, 0.0, 1.0))
	var fleeing := speed > 2.0
	if _hm:
		_hm.hiz = speed
	for i in _legs.size():
		_legs[i].rotation.x = sin(_t * (20.0 if fleeing else 12.0) + i * PI) * (0.7 if fleeing else 0.4) + eg
	# Kaçarken sekerek koşar, arkasında toz bırakır
	position.y = _taban() + absf(sin(_t * 10.0)) * 0.22 if fleeing else lerpf(position.y, _taban(), clampf(delta * 8.0, 0.0, 1.0))
	if fleeing:
		_dust_t -= delta
		if _dust_t <= 0.0 and get_parent() is Node3D:
			_dust_t = 0.5
			Vfx.dust(get_parent(), global_position, 0.35)

class_name Goat
extends Node3D
## Pazarın kaçak keçisi: ortalıkta dolaşır, yaklaşınca kaçar, köşeye sıkışınca yakalanır.
## G30: HayvanModel açıkken gövde gerçek keçi modeli (kara kıl keçisi; yürüme animasyonu hızla ayak kaymasız). Arayüz aynı.

const CK = preload("res://scripts/world/ist/canli_kit.gd")

var bounds := Rect2(-6, 4, 12, 10)     # x, z alanı
var chase: Node3D                       # yaklaşınca kaçacağı kişi
var follow: Node3D                      # peşine takıldığı kişi (Bölüm 9, 8.4: pijamalı Hikmet'i kovalar)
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
	_target = Vector3(randf_range(bounds.position.x, bounds.end.x), 0, randf_range(bounds.position.y, bounds.end.y))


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
	if follow and is_instance_valid(follow):
		# Peşinden gelir: yanına kadar sokulur, orada durup ona bakar, ara sıra dürtmek için bir adım daha atar
		var to_f := follow.global_position - global_position
		to_f.y = 0.0
		if to_f.length() > 1.4:
			_target = follow.global_position - to_f.normalized() * 1.0
			speed = 2.2 if to_f.length() > 3.0 else 1.4
		else:
			_target = global_position
			rotation.y = lerp_angle(rotation.y, atan2(to_f.x, to_f.z), clampf(delta * 4.0, 0.0, 1.0))
			position.y = lerpf(position.y, _taban(), clampf(delta * 8.0, 0.0, 1.0))
			for leg in _legs:
				leg.rotation.x = lerpf(leg.rotation.x, eg, clampf(delta * 8.0, 0.0, 1.0))
			if _hm:
				_hm.hiz = 0.0
			return
	elif chase:
		var away := global_position - chase.global_position
		away.y = 0.0
		if away.length() < 3.5:
			# Kaçar: ama alanın dışına çıkamaz, köşede sıkışır
			_target = global_position + away.normalized() * 2.0
			_target.x = clampf(_target.x, bounds.position.x, bounds.end.x)
			_target.z = clampf(_target.z, bounds.position.y, bounds.end.y)
			speed = 2.6
			_bleat_t = minf(_bleat_t, randf_range(0.5, 2.5))
	var to := _target - global_position
	to.y = 0.0
	if to.length() < 0.3:
		_pick_target()
		return
	global_position += to.normalized() * minf(to.length(), delta * speed)
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 6.0, 0.0, 1.0))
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

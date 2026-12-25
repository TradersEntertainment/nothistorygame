class_name ThiefGull
extends Node3D
## Bölüm 6b'nin hırsız martısı: gagasında kırmızı mühürlü Misafir İzni. Tünekte başını oynatır, gagalar,
## oyuncu yaklaşınca çığlık atıp bir sonraki tüneğe kavisle uçar. Kanatlar uçarken çırpar, tünekte katlanır.

const CK = preload("res://scripts/world/ist/canli_kit.gd")

signal landed

var flying := false
var paper: Node3D
var _wings: Array = []
var _head: Node3D
var _t := 0.0
# Havada dönme (don): halka tünekten geçer, merkezi verilen yanda; fly_to çağrılınca biter
const DON_R := 3.0
const DON_YUK := 3.4
var _don := false
var _don_t := 0.0
var _don_a := 0.0
var _don_yer := Vector3.ZERO
var _don_kol := Vector3.ZERO


func _ready() -> void:
	# CANLI (kalite notu 32): martı canli_kit'ten (kesit halkalı gövde, yuvarlak baş, sivri gaga, kanatlar omuz pivotunda,
	# sivrilen kanat ucu koyu); kutu yok. Arayüz aynı: _head (izin onun çocuğu), _wings [[pivot, s]].
	var kit: Dictionary = CK.dugum("marti", {"lod": 0, "golge": false})
	add_child(kit["root"])
	var kp: Dictionary = kit["p"]
	_head = kp["bas"]
	# Gagadaki izin: katlanmış kâğıt, kırmızı balmumu mühür
	paper = Node3D.new()
	paper.position = Vector3(0.05, -0.05, 0.2)
	paper.rotation_degrees = Vector3(0, 70, -20)
	_head.add_child(paper)
	Props.box(paper, Vector3(0.24, 0.16, 0.01), Vector3.ZERO, Color("efe6cf"))
	Props.cyl(paper, 0.03, 0.012, Vector3(0.04, -0.02, 0.008), Color("b3262d"), Vector3(90, 0, 0), 8)
	for s in [-1, 1]:
		_wings.append([kp["kanat_l" if s < 0 else "kanat_r"], s])
	scale = Vector3.ONE * 1.6


func _process(delta: float) -> void:
	_t += delta
	if _don:
		_don_adim(delta)
	else:
		rotation.z = lerpf(rotation.z, 0.0, 1.0 - exp(-6.0 * delta))
	for w in _wings:
		var pv: Node3D = w[0]
		if flying:
			pv.rotation.y = lerpf(pv.rotation.y, 0.0, 1.0 - exp(-21.0 * delta))
			pv.rotation.z = sin(_t * 16.0) * 0.8 * w[1]
		else:
			# Katlı kanat: geriye, gövdenin yanına yatar
			pv.rotation.y = lerpf(pv.rotation.y, 1.35 * w[1], 1.0 - exp(-13.0 * delta))
			pv.rotation.z = lerpf(pv.rotation.z, -0.12 * w[1], 1.0 - exp(-13.0 * delta))
	if not flying:
		# Tünekte: baş sağa sola, ara sıra gagalama
		_head.rotation.y = sin(_t * 1.7) * 0.6
		_head.rotation.x = 0.5 if fmod(_t, 3.1) < 0.25 else 0.0


## Tünekten kalkar, bakan'ın bulunduğu yanda başının üstünde döner; fly_to çağrılana dek sürer.
func don(bakan: Vector3) -> void:
	var yan := Vector3(bakan.x - global_position.x, 0, bakan.z - global_position.z)
	if yan.length() < 0.1:
		yan = global_transform.basis.x * Vector3(1, 0, 1)
	_don_kol = -yan.normalized() * DON_R
	_don_yer = global_position
	_don_t = 0.0
	_don_a = 0.0
	_don = true
	flying = true
	Audio.sfx("whoosh_fly", -14.0, 1.6)


func _don_adim(delta: float) -> void:
	_don_t += delta
	_don_a += delta * 1.9 * minf(_don_t / 0.6, 1.0)
	var kol := _don_kol.rotated(Vector3.UP, _don_a)
	global_position = _don_yer - _don_kol + kol + Vector3.UP * DON_YUK * smoothstep(0.0, 1.5, _don_t)
	var ileri := Vector3.UP.cross(kol)
	var k := 1.0 - exp(-7.0 * delta)
	rotation.y = lerp_angle(rotation.y, atan2(ileri.x, ileri.z), k)
	rotation.z = lerpf(rotation.z, -0.35, k)      # dönüşün içine yatar


## Bir tüneğe kavisli uçuş (tepe noktası en az 3 m yukarıda). Süre uzaklıkla artar.
func fly_to(target: Vector3, speed := 7.0) -> void:
	_don = false
	flying = true
	Audio.sfx("whoosh_fly", -14.0, 1.6)
	var from := global_position
	var d := from.distance_to(target)
	var secs := clampf(d / speed, 0.8, 5.0)
	var apex := maxf(from.y, target.y) + clampf(d * 0.25, 3.0, 9.0)
	var flat := Vector3(target.x - from.x, 0, target.z - from.z)
	if flat.length() > 0.01:
		rotation.y = atan2(flat.x, flat.z)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var p := from.lerp(target, k)
		p.y = lerpf(lerpf(from.y, apex, k), lerpf(apex, target.y, k), k)
		global_position = p, 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	flying = false
	landed.emit()


## İzni bırakır: kâğıt süzülür (dünyaya taşınır), düğümü döndürür. zemin_y: oyuncunun bastığı yerin yüksekliği; kâğıt
## onun 0,9 m üstünde (masa, el hizası) durur. Dünya y 0,9'a iniyordu: surdaki parçanın zemini ~7,6 m yukarıda, kâğıt
## masanın ve toprağın içinden batıyordu. masada = false: martı oyuncunun ayağının dibinde, kâğıt yere düşer ve yatar.
func drop_paper(zemin_y := 0.0, masada := true) -> Node3D:
	var p := paper
	var gp := p.global_transform
	_head.remove_child(p)
	get_parent().add_child(p)
	p.global_transform = gp
	paper = null
	var tw := p.create_tween().set_parallel(true)
	if masada:
		tw.tween_property(p, "global_position", Vector3(gp.origin.x + 0.4, zemin_y + 0.9, gp.origin.z + 0.5), 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p, "rotation_degrees", Vector3(80, 200, 10), 0.9)
	else:
		tw.tween_property(p, "global_position", Vector3(gp.origin.x + 0.12, zemin_y + 0.02, gp.origin.z + 0.15), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "rotation_degrees", Vector3(-90, 200, 0), 0.5)
	return p

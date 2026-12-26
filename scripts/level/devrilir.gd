extends Node3D
## DEVRİLİR EŞYA: raf, dolap, tezgâh, sandık yığını sallanır, önüne devrilir, üstündekiler kayıp saçılır; oyuncu (yanında bir
## yardımcıyla) üç asılışta kaldırır: ucundan tutar, tepe başını aşınca altına girip iter.
##   var r := Devrilir.kur(self, Vector3(0, 0, -10.16), {"boy": 3.46, "en": 3.0, "derin": 0.87})      # yer: ön kenarının dibi, önü +z
##   r.govde_koy(ag, malzeme, Transform3D(...))  ya da  r.add_child(model)
##   r.bagla(dosya, dusecegi_yer, donus)      # üstünde duran, devrilince saçılan eşya (host'un uzayında yer)
##   await r.salla()  ·  await r.devir()  ·  await r.kaldir(player, yardimci)
## İşaretler: carpti (yere çarptı), kondu(esya) (saçılan yerine düştü). Ayarlar: AYAR tablosu.

signal carpti
signal kondu(esya: Node3D)

const AYAR := {
	"boy": 3.46, "en": 3.0, "derin": 0.87,
	"salla": [[0.05, 0.24], [0.0, 0.22], [0.09, 0.26], [0.02, 0.24]],      # [açı (rad), süre (sn)]
	"dus_sn": 0.95, "sacil": 0.75, "sacil_sn": 0.62,                       # düşüş süresi, eşyanın kaydığı açı, uçuş süresi
	"kaldir": [[65.0, 0.95], [36.0, 1.25], [0.0, 1.1]],                    # [derece, sn]: her asılış
	"oyuncu_x": 0.45, "el_ara": 0.24, "uzak": 0.66, "omuz": 1.32,          # oyuncunun yeri, iki elinin arası, kola uzaklık, itiş boyu (m)
	"yardimci_x": -1.98, "yardimci_tut": Vector2(-1.5, 1.15),              # yardımcının yanı, tuttuğu yer (x, y)
	"toz": Color(0.6, 0.57, 0.53, 0.42), "gicirti": "wood_creak",
	"carpma": [["land_thud", 0.0, 0.55], ["cave_in", -9.0, 1.35], ["wood_creak", -3.0, 0.6]],
}

var ayar: Dictionary
var devrik := false
var _taban: Transform3D
var _bagli: Array = []      # {n, yer (eksene göre), hedef, don, ucuyor}
var _oyuncu: Player


static func kur(host: Node3D, yer: Variant, degis := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/level/devrilir.gd") as GDScript).new()
	n.name = "Devrilir"
	n.ayar = AYAR.merged(degis, true)
	n.transform = yer if yer is Transform3D else Transform3D(Basis.IDENTITY, yer)
	n._taban = n.transform
	host.add_child(n)
	return n


## Hazır ağ gövde olur. xf: ağın bu düğüme göre yeri
func govde_koy(ag: Mesh, ornek: MeshInstance3D, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ag
	m.material_override = ornek.material_override
	m.layers = ornek.layers
	m.cast_shadow = ornek.cast_shadow
	m.transform = xf
	m.set_meta("no_bake", true)
	m.set_meta("birlik_yok", true)
	add_child(m)
	return m


## n host'un çocuğu kalır; devrilirken gövdeyle gider, "sacil" açısında kayıp hedefe (host'un uzayında) düşer
func bagla(n: Node3D, hedef: Vector3, don := 0.0) -> void:
	_bagli.append({"n": n, "yer": _taban.affine_inverse() * n.transform, "hedef": hedef, "don": don, "ucuyor": false})


func salla() -> void:
	var once := 0.0
	var sal := create_tween().set_trans(Tween.TRANS_SINE)
	for q: Array in ayar["salla"]:
		sal.tween_callback(func() -> void:
			Audio.sfx_at(ayar["gicirti"], self, -2.0, randf_range(0.8, 1.0))
			_toz(Vector3(randf_range(-0.3, 0.3) * float(ayar["en"]), ayar["boy"], -0.1), 0.6))
		sal.tween_method(_yatir, once, float(q[0]), float(q[1]))
		once = q[0]
	await sal.finished


func devir() -> void:
	var dus := create_tween()
	dus.tween_method(_yatir, rotation.x, PI * 0.5, float(ayar["dus_sn"])).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	dus.tween_callback(_carp)
	dus.tween_method(_yatir, PI * 0.5, PI * 0.5 - 0.035, 0.09)
	dus.tween_method(_yatir, PI * 0.5 - 0.035, PI * 0.5, 0.10)
	await dus.finished
	devrik = true


func _yatir(a: float) -> void:
	_don(a)
	for b: Dictionary in _bagli:
		var n: Node3D = b["n"]
		if b["ucuyor"] or not is_instance_valid(n):
			continue
		n.transform = transform * (b["yer"] as Transform3D)
		if a >= float(ayar["sacil"]):
			b["ucuyor"] = true
			_sacil(b)


func _don(a: float) -> void:
	transform = _taban * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)


func _sacil(b: Dictionary) -> void:
	var n: Node3D = b["n"]
	var yer: Vector3 = b["hedef"]
	var bas := n.position
	var q0 := n.basis.get_rotation_quaternion()
	var q1 := Quaternion.from_euler(Vector3(0, b["don"], 0))
	var olc := n.scale
	var tw := n.create_tween()
	tw.tween_method(func(t: float) -> void:
		n.position = bas.lerp(yer, t) + Vector3(0, 0.9 * t * (1.0 - t), 0)
		n.basis = Basis(q0.slerp(q1, t)).scaled(olc), 0.0, 1.0, float(ayar["sacil_sn"])).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		Audio.sfx("land_thud", -10.0, 1.4)
		Vfx.dust_puff(get_parent(), yer, 0.45, ayar["toz"])
		_bagli.erase(b)
		kondu.emit(n))


func _carp() -> void:
	for s: Array in ayar["carpma"]:
		Audio.sfx(s[0], s[1], s[2])
	var e: float = float(ayar["en"]) * 0.5
	var b: float = ayar["boy"]
	for q: Vector3 in [Vector3(-e + 0.1, 0.2, b + 0.1), Vector3(0, 0.2, b + 0.3), Vector3(e - 0.1, 0.2, b + 0.1), Vector3(-e - 0.2, 0.2, b * 0.5), Vector3(e + 0.2, 0.2, b * 0.5), Vector3(0, float(ayar["derin"]) + 0.03, b * 0.57)]:
		_toz(q, 1.9)
	carpti.emit()


## yer: dikken gövdenin uzayında
func _toz(yer: Vector3, boy: float) -> void:
	Vfx.dust_puff(get_parent(), get_parent().global_transform * (_taban * yer), boy, ayar["toz"])


func _dunya(yerel: Vector3) -> Vector3:
	return get_parent().global_transform * (_taban * yerel)


## Oyuncu donuk olmalı (frozen); bitince eller bırakılır, gövde yerinde dik durur
func kaldir(p: Player, yardimci: Node3D = null) -> void:
	_oyuncu = p
	var x: float = ayar["oyuncu_x"]
	var b: float = ayar["boy"]
	if is_instance_valid(yardimci):
		Stage.approach(yardimci, yardimci_yeri(), 0.0, 2.1)      # o yan dikmesinden tutar
	await Stage.walk_player(p, _dunya(Vector3(x, 0, b + 0.65)), 0.0, _dunya(Vector3(0.1, 0.45, b - 0.7)), 1.5)
	var bek := 0.0
	while bek < 2.0 and is_instance_valid(yardimci) and yardimci.get_meta("stage_walk", false):
		await get_tree().process_frame
		bek += get_process_delta_time()
	if not is_inside_tree():
		return
	var ty: Vector2 = ayar["yardimci_tut"]
	if is_instance_valid(yardimci):
		Stage.face(yardimci, _dunya(Vector3(ty.x, 0.6, b - 0.4)))
	p.duck(0.55, 0.8)
	await get_tree().create_timer(0.45, false).timeout
	var a := PI * 0.5
	for h: Array in ayar["kaldir"]:
		var son := deg_to_rad(float(h[0]))
		var sn: float = h[1]
		Audio.sfx(ayar["gicirti"], -4.0, randf_range(0.7, 0.85))
		Audio.sfx("cloth", -10.0, 0.8)
		if a < 1.5 and son > 0.0:
			p.duck(0.4, 0.75)      # tepe başının üstünden geçerken eğilir
		if is_instance_valid(yardimci):
			var z := _tut_yeri(son).z - 0.15
			Stage.approach(yardimci, _dunya(Vector3(ayar["yardimci_x"], 0, z)), 0.0, 1.5)
			Stage.reach(yardimci, _dunya(Vector3(ty.x, ty.y, z - 0.05)), sn)
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_method(_dikle, a, son, sn)
		await tw.finished
		if not is_inside_tree():
			return
		a = son
		if a > 0.0:
			await get_tree().create_timer(0.22, false).timeout
	p.release_both()
	Audio.sfx("land_thud", -5.0, 0.7)
	p.shake(0.2)
	for k: float in [-0.4, 0.0, 0.4]:
		_toz(Vector3(k * float(ayar["en"]), 0.1, 0.26), 0.8)
	devrik = false


## Yardımcının bekleyeceği yer: devrik gövdenin ucunda, yan dikmenin yanı
func yardimci_yeri() -> Vector3:
	return _dunya(Vector3(ayar["yardimci_x"], 0, float(ayar["boy"]) - 0.25))


## 0: gövde hâlâ önünde alçak, 1: tepesi başının üstünden geçti
func _alti(a: float) -> float:
	return smoothstep(1.55, 2.1, float(ayar["boy"]) * cos(a))


func _tut_yerel(a: float) -> Vector3:
	return Vector3(0, lerpf(ayar["boy"], minf(ayar["boy"], float(ayar["omuz"]) / maxf(0.38, cos(a))), _alti(a)), lerpf(0.03, -0.30, smoothstep(1.2, 1.55, a)))


func _tut_yeri(a: float) -> Vector3:
	return Basis(Vector3.RIGHT, a) * _tut_yerel(a)


func _dikle(a: float) -> void:
	_don(a)
	if not is_instance_valid(_oyuncu):
		return
	var x: float = ayar["oyuncu_x"]
	var e: float = ayar["el_ara"]
	var y := _tut_yerel(a)
	var g := _tut_yeri(a)
	var p := _dunya(Vector3(x, 0, g.z + float(ayar["uzak"])))
	_oyuncu.global_position = Vector3(p.x, _oyuncu.global_position.y, p.z)
	_oyuncu.face(_dunya(Vector3(lerpf(0.1, x - 0.05, _alti(a)), maxf(0.75, g.y), g.z - 0.25)))
	_oyuncu.hold_both(Vector3(x - e, y.y, y.z), Vector3(x + e, y.y, y.z), self)

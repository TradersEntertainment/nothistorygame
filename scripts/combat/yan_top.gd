extends Node
## YAN TOP: oyuncunun topunun yanındaki top gerçekten savaşır. Adamları tokmakla doldurur, geri çekilip çömelir, fitil yanar,
## gülle bu topun ağzından çıkar, hedefin yakınına düşer; sonra bakıp sevinirler ya da yeniden doldururlar.
##   const YanTop := preload("res://scripts/combat/yan_top.gd")
##   var y := YanTop.tak(kok, namlu, [usta, yamak], {"hedef": func() -> Vector3: …, "su_y": -0.35, "bekle": Vector2(5, 9)})
##   y.acik = false      # susar     ·     await y.at_simdi(yer)      # doldurulmuş sayılır: çekilir, bu noktaya atar
## kok: tepen kundak; namlu: +Z'si ağız yönü olan pivot (ağız `agiz` m ileride). Adamlar kundağın iki yanında durur.

const PATH := "res://scripts/combat/yan_top.gd"
const Olay := preload("res://scripts/level/deniz_olay.gd")
const FLAME := preload("res://scripts/level/flame.gd")

signal atti(yer: Vector3)
signal dustu(yer: Vector3)

var kok: Node3D
var namlu: Node3D
var adam: Array = []
var agiz := 1.8
var hedef := Callable()          # () -> Vector3: gülle nereye düşsün (INF: atma)
var su_y := -INF
var bekle := Vector2(5.0, 9.0)
var zemin := func(_x: float, _z: float) -> float: return 0.0
var acik := true
var kenar := 0.0                 # ±1: iki adam da dünyanın bu x yanında durur (öbür yan oyuncunun yoludur); 0: iki yanda
var atis_is := "crouch"          # atış anında adamların işi ("": ayakta, kenarda bekler)
var cekil_sn := 0.85             # fitil yanarken çekilme payı (sn)
var atis := 0

var _ev: Array = []              # adamların iş başındaki yerleri (dünya)
var _kok0 := Vector3.ZERO
var _mesgul := false             # atış sürüyor
var _doluyor := false            # adamlar tokmak başında
var _dolu := false
var _sira := 0                   # dışarıdan istenip sırasını bekleyen atış


static func tak(p_kok: Node3D, p_namlu: Node3D, p_adam: Array, opts := {}) -> Node:
	var n: Node = load(PATH).new()
	n.name = "YanTop"
	n.set("kok", p_kok)
	n.set("namlu", p_namlu)
	n.set("adam", p_adam)
	for k: String in ["agiz", "hedef", "su_y", "bekle", "zemin", "acik", "kenar", "atis_is", "cekil_sn"]:
		if opts.has(k):
			n.set(k, opts[k])
	p_kok.add_child(n)
	return n


func _ready() -> void:
	_kok0 = kok.position
	for i in adam.size():
		_ev.append(_is_yeri(i))
	_dongu()


func agiz_yeri() -> Vector3:
	return namlu.global_transform * Vector3(0, 0, agiz)


## Adamın topun hangi yanında duracağı (s: topun sağı)
func _yan(i: int, s: Vector3) -> float:
	if kenar == 0.0:
		return 1.0 if i == 0 else -1.0
	return signf(s.x * kenar) if absf(s.x) > 0.01 else 1.0


## Birinci adam ağzın yanında (tokmak), ikincisi kundağın arkasında, yanda
func _is_yeri(i: int) -> Vector3:
	var f := namlu.global_basis.z
	f.y = 0.0
	f = f.normalized()
	var s := f.cross(Vector3.UP)
	var m := agiz_yeri()
	var p := m - f * 1.05 + s * 1.15 * _yan(0, s) if i == 0 else kok.global_position - f * 1.55 + s * 0.55 * _yan(1, s)
	return Vector3(p.x, float(zemin.call(p.x, p.z)), p.z)


func _cekil_yeri(i: int) -> Vector3:
	var f := namlu.global_basis.z
	f.y = 0.0
	f = f.normalized()
	var s := f.cross(Vector3.UP)
	var p := kok.global_position - f * (1.0 + 0.7 * i) + s * (2.0 if i == 0 else 1.7) * _yan(i, s)
	return Vector3(p.x, float(zemin.call(p.x, p.z)), p.z)


func _bekle_sn(s: float) -> void:
	await get_tree().create_timer(0.02 if Stage.fast() else s, false).timeout


func _var() -> bool:
	return is_inside_tree() and is_instance_valid(kok) and is_instance_valid(namlu)


func _dongu() -> void:
	await _bekle_sn(randf_range(0.5, 2.5))
	while _var():
		if not acik or _mesgul:
			await get_tree().create_timer(0.3, false).timeout
			continue
		if not _dolu:      # hedef yokken dolu topu durmadan yeniden dolduruyorlardı
			await _doldur()
		if not _var():
			return
		var t := 0.0
		var sure := randf_range(bekle.x, bekle.y) * 0.4
		while _var() and acik and t < sure:
			t += await Olay._kare(self)
		if not _var():
			return
		if acik and _dolu and not _mesgul and hedef.is_valid():      # beklerken dışarıdan atıldıysa önce yeniden doldurur
			var y: Vector3 = hedef.call()
			if y != Vector3.INF:
				await at_simdi(y)


func _doldur() -> void:
	_doluyor = true
	await _tokmakla()
	_doluyor = false


## Tokmak ağızda üç kez ileri geri (sırada atış bekliyorsa bir kez); ikinci adam kuyruğa abanır
func _tokmakla() -> void:
	for i in adam.size():
		var w: Node3D = adam[i]
		if is_instance_valid(w):
			_git(w, _ev[i], agiz_yeri() if i == 0 else kok.global_position)
	await _bekle_sn(1.4)
	if not _var():
		return
	var u: Node3D = adam[0] if adam.size() > 0 else null
	var yam: Node3D = adam[1] if adam.size() > 1 else null
	Olay.is_ver(yam, "lean_down")
	var tk := _alet(u, "rammer")
	for v in 3:
		if not _var() or not acik or (v > 0 and _sira > 0):
			break
		var f := namlu.global_basis.z.normalized()
		if tk != null:
			tk.set_meta("tool_aim", agiz_yeri() - f * 0.35)
		if is_instance_valid(u):
			Audio.sfx_at("tokmak", u, -18.0, lerpf(1.0, 0.95 + 0.08 * v, 0.35))
		await _bekle_sn(0.35)
		if tk != null and is_instance_valid(tk):
			tk.set_meta("tool_aim", agiz_yeri() + f * 0.3)
		await _bekle_sn(0.5)
		_dolu = true
	Olay.is_ver(yam, "")
	if is_instance_valid(u) and u.has_method("drop_tools"):
		u.call("drop_tools")
	elif tk != null and is_instance_valid(tk):
		tk.queue_free()


func _alet(w: Node3D, tur: String) -> Node3D:
	if not is_instance_valid(w) or not w.has_method("give_tool"):
		return null
	return w.call("give_tool", tur, {"activity": "", "aim": agiz_yeri(), "aim_world": true}) as Node3D


func _git(w: Node3D, yer: Vector3, bak: Vector3) -> void:
	if Vector2(w.global_position.x - yer.x, w.global_position.z - yer.z).length() > 0.3:
		Stage.walk_on_ground(w, yer, zemin, 2.6, bak)
	else:
		Stage.face(w, bak)


## Adamlar çekilip çömelir, fitil yanar, top atar. Gülle düşünce döner.
## nere: Vector3 ya da hedefin yerini veren Callable (süren atış beklenirken hedef yol alır; yer sonra okunur)
func at_simdi(nere: Variant) -> void:
	# Süren atış da süren doldurma da biter (eski açı yanlış okunuyordu; boş top atıyor, tokmakçı atış anında ağza uzanıyordu).
	# Kendi kendine savaşan top (acik) boşken önce doldurulur
	_sira += 1
	var t := 0.0
	while _var() and (_mesgul or _doluyor or (acik and not _dolu and atis > 0 and t < 5.0)):
		await get_tree().process_frame
		if _var() and not _mesgul:
			t += get_process_delta_time()
	_sira -= 1
	if not _var():
		return
	var yer: Vector3 = (nere as Callable).call() if nere is Callable else nere
	if yer == Vector3.INF:
		return
	_mesgul = true
	var don0 := kok.rotation.y
	if not Stage.fast():
		# Önce top hedefe döner (namlu dümdüz bakarken gülle 30-40 derece yana çıkıyordu); adamlar kuyruğu iter
		var v := yer - kok.global_position
		var f := namlu.global_basis.z
		var fark := clampf(wrapf(atan2(v.x, v.z) - atan2(f.x, f.z), -PI, PI), -0.75, 0.75)
		if absf(fark) > 0.04:
			Audio.sfx_at("wood_creak", kok, -8.0, 0.8)
			for w: Variant in adam:
				Olay.is_ver(w, "lean_down")
			var dt := create_tween()
			dt.tween_property(kok, "rotation:y", don0 + fark, clampf(absf(fark) * 1.6, 0.35, 0.9)).set_trans(Tween.TRANS_SINE)
			await dt.finished
			if not _var():
				return
	for i in adam.size():
		var w: Node3D = adam[i]
		if is_instance_valid(w):
			Olay.is_ver(w, "")
			_git(w, _cekil_yeri(i), yer)
	var fz := FLAME.tongue(kok.get_parent(), Vector3.ZERO, 0.13, 0.24, 2.2)
	fz.global_position = namlu.global_transform * Vector3(0, 0.36, -0.75)
	Audio.sfx_at("fuse_burn", kok, -9.0)
	await _bekle_sn(cekil_sn)
	if is_instance_valid(fz):
		fz.queue_free()
	if not _var():
		return
	for w in adam:
		if is_instance_valid(w):
			Olay.is_ver(w, atis_is)
	await _bekle_sn(0.25)
	if not _var():
		return
	atis += 1
	_dolu = false
	var one := Vector3(namlu.global_basis.z.x, 0, namlu.global_basis.z.z).normalized() * -0.55      # dünya: geriye
	var ata := kok.get_parent() as Node3D
	var it: Vector3 = ata.global_basis.inverse() * one if ata != null else one
	var tw := create_tween()
	tw.tween_property(kok, "position", _kok0 + it, 0.08)
	tw.tween_property(kok, "position", _kok0, 1.4).set_trans(Tween.TRANS_SINE)
	atti.emit(yer)
	await Olay.gulle_at(kok.get_parent(), agiz_yeri(), yer, su_y, 0.5, -3.0)
	if not _var():
		return
	dustu.emit(yer)
	for w in adam:
		if is_instance_valid(w):
			Olay.is_ver(w, "")
			if randf() < 0.5 and w.has_method("emote"):
				w.call("emote", ["point", "cheer"][randi() % 2])
	if not Stage.fast() and absf(kok.rotation.y - don0) > 0.02:
		create_tween().tween_property(kok, "rotation:y", don0, 1.2).set_trans(Tween.TRANS_SINE)
	await _bekle_sn(0.8)
	_mesgul = false

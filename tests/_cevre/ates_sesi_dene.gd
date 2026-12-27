extends Node3D
## Ateş sesi denemesi (EFEKT): mum susar, kamp ateşi, meşale ve yangın çıtırdar, en çok 4 kaynak çalar, elle kurulan döngü ikinci kez çalmaz,
## sönen alev susar. bash C:/oyun/arac/bassiz.sh res://tests/_cevre/ates_sesi_dene.tscn   → ATES_SESI gecti=… kaldi=0

const Kir := preload("res://scripts/level/kir_esya.gd")
const Ates := preload("res://scripts/ses/ates_sesi.gd")

var _g := 0
var _k := 0
var _a: Node


func _de(ok: bool, ad: String) -> void:
	if ok:
		_g += 1
	else:
		_k += 1
	print("  ", "geçti " if ok else "KALDI ", ad)


func _calan() -> int:
	return (_a._calan as Dictionary).size()


func _kur(kur: Callable) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	kur.call(n)
	await get_tree().create_timer(1.6).timeout
	return n


func _sil(n: Node) -> void:
	n.queue_free()
	await get_tree().create_timer(2.2).timeout


func _ready() -> void:
	for c in Audio.get_children():
		if c.get_script() == Ates:
			_a = c
	_de(_a != null, "Audio parçayı ekledi")
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 1.6, 6)
	kam.current = true
	var n: Node3D = await _kur(func(p: Node3D) -> void: Flame.add(p, Vector3.ZERO, 0.05, 0.1))
	_de(_calan() == 0, "mum susar: %d" % _calan())
	await _sil(n)
	for a: Array in [["kamp ateşi", func(p: Node3D) -> void: Night.campfire(p, Vector3.ZERO)], ["meşale", func(p: Node3D) -> void: Night.torch(p, Vector3.ZERO)],
			["Vfx.fire", func(p: Node3D) -> void: Vfx.fire(p, Vector3.ZERO, 1.2)], ["Flame.blaze", func(p: Node3D) -> void: Flame.blaze(p, 0.3, 1.4, Vector3(0, 0.7, 0))],
			["Kir.yangin", func(p: Node3D) -> void: Kir.yangin(p, 0.0, 0.8, 2.2)]]:
		n = await _kur(a[1])
		var db := []
		for c: Array in _a._calan.values():
			db.append("%.1f dB" % (c[1] as AudioStreamPlayer3D).volume_db)
		_de(_calan() == 1, "%s: %d kaynak %s" % [a[0], _calan(), db])
		await _sil(n)
		_de(_calan() == 0, "%s silinince susar: %d" % [a[0], _calan()])
	n = await _kur(func(p: Node3D) -> void:
		for i in 12:
			Vfx.fire(p, Vector3(i * 4.0 - 22.0, 0, 0), 1.0))
	_de(_calan() == 4, "12 yangında 4 kaynak: %d" % _calan())
	n.visible = false
	await get_tree().create_timer(2.2).timeout
	_de(_calan() == 0, "gizlenince susar: %d" % _calan())
	await _sil(n)
	n = await _kur(func(p: Node3D) -> void:
		Vfx.fire(p, Vector3.ZERO, 1.5)
		Audio.loop_at("yangin", p, -3.0))
	_de(_calan() == 0, "elle döngü varsa ikinci kez çalmaz: %d" % _calan())
	print("ATES_SESI gecti=%d kaldi=%d" % [_g, _k])
	get_tree().quit()

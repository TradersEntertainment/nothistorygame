extends Node3D
## kanca-1b-8 sınaması (yazan S1): eski dünya bölgesi, önce v2 şehri açılıp kapandıysa da tek başına kurulduğu gibi çıkar.
##   godot --headless --path . res://tests/_ist/semt_enabled.tscn   → SEMTENABLED PASS|FAIL


func _satirlar(kok: Node) -> PackedStringArray:
	var o := PackedStringArray()
	for cs: CollisionShape3D in kok.find_children("*", "CollisionShape3D", true, false):
		var p := cs.global_position
		var b := (cs.shape as BoxShape3D).size if cs.shape is BoxShape3D else Vector3.ZERO
		o.append("%s %.2f %.2f %.2f %.2f %.2f %.2f" % [cs.shape.get_class() if cs.shape else "-", p.x, p.y, p.z, b.x, b.y, b.z])
	o.sort()
	return o


func _kur() -> PackedStringArray:
	var k := Node3D.new()
	add_child(k)
	World1453.build(k, "slipway", [Rect2(-112.0, -240.0, 224.0, 402.0)], false)
	await get_tree().process_frame
	await get_tree().physics_frame
	var o := _satirlar(k)
	var ev := k.find_children("IstEvler", "", true, false).size()
	print("SEMTENABLED kurulum enabled=%s v2=%s sekil=%d IstEvler=%d karma=%s" % [IstSehir.enabled, IstSehir.v2, o.size(), ev, "\n".join(o).md5_text().left(12)])
	k.free()
	await get_tree().process_frame
	return o


func _fark(ad: String, a: PackedStringArray, b: PackedStringArray) -> void:
	var say := {}
	for x: String in a:
		say[x] = int(say.get(x, 0)) + 1
	for x: String in b:
		say[x] = int(say.get(x, 0)) - 1
	var f: Array = say.keys().filter(func(x: String) -> bool: return say[x] != 0)
	print("SEMTENABLED fark %s: %d %s" % [ad, f.size(), " | ".join(PackedStringArray(f.slice(0, 5).map(func(x: String) -> String: return "%+d %s" % [-say[x], x])))])


func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	var a := await _kur()
	var a2 := await _kur()                 # denetim: araya v2 girmeden ikinci kurulum
	_fark("araya v2 girmeden", a, a2)
	IstSehir.on_pisirme = false
	var d := Node3D.new()
	add_child(d)
	IstDunya.build(d, false, Vector3.ZERO)
	await get_tree().process_frame
	print("SEMTENABLED v2 acikken enabled=%s v2=%s" % [IstSehir.enabled, IstSehir.v2])
	var acikken := IstSehir.enabled and IstSehir.v2
	d.free()
	await get_tree().process_frame
	var b := await _kur()
	_fark("v2'den sonra", a2, b)
	print("SEMTENABLED %s" % ("PASS" if acikken and a2 == b and not a.is_empty() else "FAIL"))
	get_tree().quit(0)

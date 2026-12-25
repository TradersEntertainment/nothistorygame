extends Node3D
## Başsız deneme: Ayasofya'nın yeni katıları (kürsü, taht, mumluk, Terleyen Sütun) ve açık kalması gereken geçitler
const Aya := preload("res://scripts/level/ayasofya.gd")
var hata := 0
var o := ByzCity.AYA


func _bak(ad: String, ok: bool, ek := "") -> void:
	if not ok:
		hata += 1
	print("SERIT ", "tamam " if ok else "HATA ", ad, " ", ek)


func _isin(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o + a, o + b, 1))


## Ayakta duran oyuncu (yarıçap 0,32; boy 1,7) bu noktada bir şeye değiyor mu; zemin yüksekliği döner
func _durus(x: float, z: float, ust: float) -> Array:
	var r := _isin(Vector3(x, ust, z), Vector3(x, -1, z))
	var y: float = (r["position"].y - o.y) if not r.is_empty() else -9.0
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.3
	c.height = 1.2
	q.shape = c
	q.collision_mask = 1
	q.transform.origin = o + Vector3(x, y + 0.45 + 0.6, z)
	return [y, get_world_3d().direct_space_state.intersect_shape(q, 4).size()]


func _ready() -> void:
	var h := Node3D.new()
	add_child(h)
	Aya.build(h)
	# Zemini şehir kurar (ByzCity yer düzlemi): denemede aynı kotta düz döşeme
	Props.solid(h, Vector3(120, 0.4, 120), o + Vector3(0, -0.2, 0), Color.GRAY)
	for i in 4:
		await get_tree().physics_frame
	# Kürsü: ön merdivenden çık, arkadan in
	var ys := PackedStringArray()
	var dolu := 0
	var z := 3.6
	var once := 0.0
	var basamak := 0.0
	while z > -5.6:
		var d := _durus(0.0, z, 2.6)
		if int(d[1]) > 0:
			dolu += 1
		basamak = maxf(basamak, absf(float(d[0]) - once))
		once = d[0]
		ys.append("%.2f" % d[0])
		z -= 0.2
	_bak("kursu yolu", dolu == 0 and basamak < 0.5, "dolu %d basamak %.2f y %s" % [dolu, basamak, " ".join(ys)])
	var tut := 0
	for a: float in [60.0, 90.0, 120.0, 240.0, 270.0, 300.0]:
		var v := Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
		if not _isin(Vector3(0, 2.3, -1), Vector3(0, 2.3, -1) + v * 1.7).is_empty():
			tut += 1
	_bak("korkuluk", tut == 6, "%d/6" % tut)
	_bak("taht", not _isin(Vector3(0, 1.0, -17.5), Vector3(0, 1.0, -21.0)).is_empty(), str(_isin(Vector3(0, 1.0, -17.5), Vector3(0, 1.0, -21.0)).get("position", Vector3.ZERO) - o))
	_bak("mumluk", not _isin(Vector3(-2.0, 0.5, 13.75), Vector3(-3.6, 0.5, 13.75)).is_empty())
	_bak("eski mumluk yeri bos", int(_durus(-2.5, 12.5, 1.2)[1]) == 0)
	_bak("terleyen sutun", not _isin(Vector3(-13.6, 1.3, 5.0), Vector3(-13.6, 1.3, 2.9)).is_empty())
	var mi: MeshInstance3D = null
	for n in h.find_children("*", "MeshInstance3D", true, false):
		if n.is_visible_in_tree() and (n as MeshInstance3D).mesh and String(n.name).begins_with("Aya"):
			mi = n
	_bak("model kuruldu", mi != null, str(mi))
	print("SERIT BITTI hata=", hata)
	get_tree().quit()

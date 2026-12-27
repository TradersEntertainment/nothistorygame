extends CanvasLayer
## SANA NİŞAN ALAN: oyuncuya nişan almış atıcının (Nisanci) başında daralan ince yay; ok bırakılırken kırmızıya döner.
## Atıcı kadrajın dışındaysa yay ekranın kenarında, onun yönünde durur. Nisanci ilk takılınca kendisi kurar; bir tanedir.

var _c: Control
var oyuncu: Player


static func kur(p: Player) -> void:
	if p == null or not p.is_inside_tree() or p.get_node_or_null("NisanIsaret") != null:
		return
	var n: CanvasLayer = load("res://scripts/combat/nisan_isaret.gd").new()
	n.name = "NisanIsaret"
	n.set("oyuncu", p)
	p.add_child(n)


func _ready() -> void:
	layer = 4
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_ciz)
	add_child(_c)


var _dolu := false
func _process(_d: float) -> void:
	var var_mi := false
	for n in get_tree().get_nodes_in_group("nisanci"):
		if bool(n.get("isaret")) and float(n.call("bana_nisan")) > 0.0:
			var_mi = true
			break
	if var_mi or _dolu:
		_c.queue_redraw()
	_dolu = var_mi


func _ciz() -> void:
	var cam := _c.get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(oyuncu) or oyuncu.frozen:
		return
	var ek := _c.size
	var orta := ek * 0.5
	for n in get_tree().get_nodes_in_group("nisanci"):
		var k := float(n.call("bana_nisan")) if bool(n.get("isaret")) else 0.0
		if k <= 0.0:
			continue
		var kisi := n.get("kisi") as Node3D
		var bas := kisi.global_position + Vector3(0, 1.62, 0)
		var renk := Color("f2d38a").lerp(Color("ff4a36"), k)
		renk.a = clampf(k * 4.0, 0.0, 0.9)
		var arka := cam.is_position_behind(bas)
		var p := cam.unproject_position(bas)
		if not arka and Rect2(Vector2(40, 40), ek - Vector2(80, 80)).has_point(p):
			var r := lerpf(30.0, 13.0, k)
			for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
				_c.draw_arc(p, r, a + 0.35, a + PI * 0.5 - 0.35, 8, renk, 2.5, true)
		else:
			var y := cam.global_transform.basis.inverse() * (bas - cam.global_position)
			var d := Vector2(y.x, -y.y)
			if arka:
				d.y = absf(d.y) + 0.6 * absf(y.z)      # arkadaki alttan gösterilir
			d = d.normalized() if d.length() > 0.01 else Vector2.DOWN
			var s := minf((orta.x - 70.0) / maxf(absf(d.x), 0.001), (orta.y - 70.0) / maxf(absf(d.y), 0.001))
			var q := orta + d * s
			var yan := d.orthogonal()
			_c.draw_polyline(PackedVector2Array([q - d * 12.0 + yan * 16.0, q, q - d * 12.0 - yan * 16.0]), renk, 3.0, true)

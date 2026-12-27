extends Node
## Şehir kurulumunun hızlandırması çıktıyı değiştiriyor mu: arazi köşeleri saklanınca yükseklik aynı mı, şehir planı ile döşeme
## kaydedilmiş özetle aynı mı (koşu: bash arac/bassiz.sh res://tests/_cevre/hiz_sehir.tscn). tests/_cevre/eski_plan.gd (hızlandırmadan
## önceki city_plan.gd'nin kopyası) varsa ikisi yan yana kurulup birebir karşılaştırılır. Plan bilerek değiştirilirse PLAN yenilenir.

const PLAN := 2800171507
const DOSEME := 2780602094
const ESKI := "res://tests/_cevre/eski_plan.gd"
var _hata := 0


func _ready() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 7
	var us := [0, 0]
	var en := 0.0
	for tur in 3:
		SiegeField.flat_rects = [[], [Rect2(-715, -62, 150, 130)], [Rect2(-46, -900, 200, 300), Rect2(-900, -1500, 300, 200)]][tur]
		SiegeField.flat_y = [-0.03, -0.8, 3.0][tur]
		SiegeField.flat_blend = [0.0, 0.0, 70.0][tur]
		SiegeField.world_on = tur > 0
		var p := PackedVector2Array()
		for i in 20000:
			p.append(Vector2(rn.randf_range(-800, 800), rn.randf_range(-1800, 40)))
		var y0 := PackedFloat64Array()
		var t := Time.get_ticks_usec()
		for q in p:
			y0.append(LowPoly.surface_y(q.x, q.y, -760.0, 760.0, -1780.0, -700.0, 52, 36, HornWorld._dogu_h))
			y0.append(SiegeField.city_ground(q.x, q.y) if q.y < -700.0 or q.y > -3.0 else LowPoly.surface_y(q.x, q.y, -700.0, 700.0, -700.0, -3.0, 56, 28, SiegeField.city_ground))
			y0.append(LowPoly.surface_y(q.x - 1500.0, q.y, -2600.0, -700.0, -2100.0, 900.0, 48, 75, HornWorld.north_h))
		us[0] += Time.get_ticks_usec() - t
		var y1 := PackedFloat64Array()
		t = Time.get_ticks_usec()
		for q in p:
			y1.append(HornWorld.dogu_kaba(q.x, q.y))
			y1.append(SiegeField.city_surf(q.x, q.y))
			y1.append(HornWorld.north_surf(q.x - 1500.0, q.y))
		us[1] += Time.get_ticks_usec() - t
		for i in y0.size():
			en = maxf(en, absf(y0[i] - y1[i]))
	_bak("arazi ayni", en < 1e-9, "en buyuk fark %s m, 180 bin soru once %d ms sonra %d ms" % [str(en), us[0] / 1000, us[1] / 1000])
	SiegeField.genel_sifirla()
	SiegeField.flat_rects = [Rect2(-715, -62, 150, 130)]
	SiegeField.flat_y = -0.8
	SiegeField.world_on = true
	var y := _plan(load("res://scripts/world/city_plan.gd"), "yeni")
	if ResourceLoader.exists(ESKI):
		var e := _plan(load(ESKI), "eski")
		_bak("plan eskiyle ayni", y[0] == e[0], "")
		_bak("doseme eskiyle ayni", y[1] == e[1], "")
	_bak("plan kayitla ayni", PLAN == 0 or y[0] == PLAN, "ozet=%d" % y[0])
	_bak("doseme kayitla ayni", DOSEME == 0 or y[1] == DOSEME, "ozet=%d" % y[1])
	print("HIZSEHIR hata=%d" % _hata)
	get_tree().quit(_hata)


## [plan özeti, döşeme özeti]
func _plan(cp: GDScript, ad: String) -> Array:
	var is_ad := {}
	for m: Dictionary in cp.get_script_method_list():
		is_ad[m["name"]] = true
	var t := Time.get_ticks_usec()
	if is_ad.has("onden"):
		cp.call("onden")
		print("OLC %s onden_ms=%.1f" % [ad, (Time.get_ticks_usec() - t) / 1000.0])
		OS.delay_msec(6000)
		t = Time.get_ticks_usec()
	var g: Dictionary = cp.call("graph")
	print("OLC %s plan_ms=%.1f" % [ad, (Time.get_ticks_usec() - t) / 1000.0])
	var plan := hash([g["nodes"], g["edges"], g["width"], g["kind"], var_to_str(cp.call("houses_in", -INF, INF)), var_to_str(cp.call("plazas"))])
	var rn := RandomNumberGenerator.new()
	rn.seed = 3
	var sor := PackedByteArray()
	t = Time.get_ticks_usec()
	for i in 6000:
		var q := Vector2(rn.randf_range(-700, 600), rn.randf_range(-1700, 0))
		sor.append(int(cp.call("blocked", q.x, q.y, 1.5)) + 2 * int(cp.call("on_road", q.x, q.y, 1.0)) + 4 * int(cp.call("on_plaza", q.x, q.y)))
	print("OLC %s 6 bin soru_ms=%.1f" % [ad, (Time.get_ticks_usec() - t) / 1000.0])
	var k := Node3D.new()
	add_child(k)
	t = Time.get_ticks_usec()
	cp.call("build_paving", k, func(x: float, z: float, pay: float) -> bool: return not Rect2(-100, -1000, 200, 200).grow(pay).has_point(Vector2(x, z)))
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	if is_ad.has("doseme_bitir"):
		OS.delay_msec(4000)
		t = Time.get_ticks_usec()
		cp.call("doseme_bitir")
		ms += (Time.get_ticks_usec() - t) / 1000.0
	print("OLC %s doseme_ms=%.1f (ana is parcacigi)" % [ad, ms])
	var oz: Array = []
	for m: MeshInstance3D in k.get_children():
		var a := m.mesh.surface_get_arrays(0)
		oz.append([String(m.name).left(7), hash(a[Mesh.ARRAY_VERTEX]), hash(a[Mesh.ARRAY_NORMAL]), hash(a[Mesh.ARRAY_COLOR]), (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), hash(a[Mesh.ARRAY_INDEX])])
	print("OLC %s doseme %s" % [ad, oz])
	k.free()
	return [hash([plan, hash(sor)]), hash(oz)]


func _bak(ad: String, ok: bool, ek: String) -> void:
	print(("TAMAM " if ok else "HATA ") + ad + " " + ek)
	if not ok:
		_hata += 1

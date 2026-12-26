class_name KumKamera
extends Camera3D
## KUM HAVUZU D1: kum editörünün RTS kamerası (ölçüm sahnesinin kamera koduna dokunulmaz).
##   RTS: WASD/oklar kaydırır, tekerlek yakınlaştırır, Q/E döndürür, orta tuşla sürüklenir.
##   odakla(aabb): seçili varlığa odaklanır ("F").
##   goz_ac(nokta): göz hizası önizlemesi (1,7 m, fareyle bakış, WASD yürür); goz_kapat() (Esc) RTS'ye döner.
## Editör girdiyi önce kameraya verir: girdi(e) -> true ise olay tüketildi. guncelle(delta) her kare.

const GOZ_Y := 1.7
const EGIM := 0.95          # RTS bakış eğimi (yataydan, radyan ≈ 54°)

var odak := Vector3.ZERO
var uzak := 45.0
var aci := 0.0
var goz := false
var _goz_yaw := 0.0
var _goz_pitch := 0.0
var _rts_kayit := {}
var _surukle := false
var _surukle_son := Vector2.ZERO
var zemin := Callable()      # (x, z) → y: tepeli arazide göz yüksekliği, odak ve tıklama yeri (boşsa düz ova)


func _zy(x: float, z: float) -> float:
	return float(zemin.call(x, z)) if zemin.is_valid() else 0.0


func _ready() -> void:
	fov = 55.0
	far = 1500.0
	near = 0.05
	guncelle_konum()


func guncelle_konum() -> void:
	if goz:
		global_position = Vector3(global_position.x, _zy(global_position.x, global_position.z) + GOZ_Y, global_position.z)
		basis = Basis.from_euler(Vector3(_goz_pitch, _goz_yaw, 0.0))
		return
	var yon := Vector3(sin(aci) * cos(EGIM), sin(EGIM), cos(aci) * cos(EGIM))
	odak.y = _zy(odak.x, odak.z)
	global_position = odak + yon * uzak
	global_position.y = maxf(global_position.y, _zy(global_position.x, global_position.z) + 1.0)
	look_at(odak, Vector3.UP)


func guncelle(delta: float) -> void:
	var v := Vector2.ZERO
	if not Input.is_key_pressed(KEY_CTRL) and not Input.is_key_pressed(KEY_META):
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			v.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			v.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			v.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			v.y += 1.0
	if v == Vector2.ZERO:
		return
	v = v.normalized()
	if goz:
		var b := Basis(Vector3.UP, _goz_yaw)
		global_position += b * Vector3(v.x, 0, v.y) * delta * 4.0
		guncelle_konum()
	else:
		var b := Basis(Vector3.UP, aci)
		odak += b * Vector3(v.x, 0, v.y) * delta * maxf(uzak, 8.0) * 0.9
		guncelle_konum()


func girdi(e: InputEvent) -> bool:
	if goz:
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm := e as InputEventMouseMotion
			_goz_yaw -= mm.relative.x * 0.004
			_goz_pitch = clampf(_goz_pitch - mm.relative.y * 0.004, -1.3, 1.3)
			guncelle_konum()
			return true
		if e is InputEventKey and e.pressed and (e as InputEventKey).keycode == KEY_ESCAPE:
			goz_kapat()
			return true
		return false
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			uzak = maxf(uzak * 0.88, 3.0)
			guncelle_konum()
			return true
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			uzak = minf(uzak * 1.12, 400.0)
			guncelle_konum()
			return true
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_surukle = mb.pressed
			_surukle_son = mb.position
			return true
	if e is InputEventMouseMotion and _surukle:
		var mm := e as InputEventMouseMotion
		var d := mm.position - _surukle_son
		_surukle_son = mm.position
		var olcek := uzak * 0.0016
		odak += Basis(Vector3.UP, aci) * Vector3(-d.x, 0, -d.y) * olcek
		guncelle_konum()
		return true
	if e is InputEventKey and e.pressed and not (e as InputEventKey).ctrl_pressed:
		match (e as InputEventKey).keycode:
			KEY_Q:
				aci += deg_to_rad(15.0)
				guncelle_konum()
				return true
			KEY_E:
				aci -= deg_to_rad(15.0)
				guncelle_konum()
				return true
	return false


func odakla(ab: AABB) -> void:
	if goz:
		goz_kapat()
	odak = Vector3(ab.get_center().x, 0.0, ab.get_center().z)
	uzak = clampf(ab.size.length() * 1.6 + 2.0, 3.0, 200.0)
	guncelle_konum()


func goz_ac(nokta: Vector3, yakala := true) -> void:
	_rts_kayit = {"odak": odak, "uzak": uzak, "aci": aci}
	goz = true
	global_position = Vector3(nokta.x, _zy(nokta.x, nokta.z) + GOZ_Y, nokta.z)
	_goz_yaw = aci           # RTS kameranın baktığı yöne (ikisi de -Z'ye bakar)
	_goz_pitch = -0.05
	if yakala and not GameState.autotest:
		preload("res://scripts/autoload/fare.gd").kilitle()
	guncelle_konum()


## Göz hizası, belirli bir hedefe bakarak (otomatik kareler)
func goz_bak(nokta: Vector3, hedef: Vector3) -> void:
	goz_ac(nokta, false)
	look_at(Vector3(hedef.x, hedef.y, hedef.z), Vector3.UP)
	var e := basis.get_euler()
	_goz_pitch = e.x
	_goz_yaw = e.y


func goz_kapat() -> void:
	if not goz:
		return
	goz = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not _rts_kayit.is_empty():
		odak = _rts_kayit["odak"]
		uzak = _rts_kayit["uzak"]
		aci = _rts_kayit["aci"]
	guncelle_konum()


## Ekran noktasından zemine ışın (düz ovada y = 0 düzlemi; arazide adım adım, sonra ikiye bölerek)
func zemin_noktasi(ekran: Vector2) -> Variant:
	var o := project_ray_origin(ekran)
	var d := project_ray_normal(ekran)
	if not zemin.is_valid():
		return Plane(Vector3.UP, 0.0).intersects_ray(o, d)
	var onceki := 0.0
	var t := 0.5
	while t < 900.0:
		var p := o + d * t
		if p.y <= _zy(p.x, p.z):
			for i in 14:
				var m := (onceki + t) * 0.5
				var q := o + d * m
				if q.y <= _zy(q.x, q.z):
					t = m
				else:
					onceki = m
			var son := o + d * t
			return Vector3(son.x, 0.0, son.z)
		onceki = t
		t += clampf((p.y - _zy(p.x, p.z)) * 0.5, 0.4, 12.0)
	return null

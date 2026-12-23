extends "res://scripts/npc/archer_loop.gd"
## Haliç surunun okçusu (18B, yeni set): iki atış arasında dimdik beklemez, yarım döner, boştaki elini mazgal dişinin taşına koyup karşı
## kıyıyı gözler; atarken suya döner. Yalnız hareket; atışın zamanı ve oku ortak döngüden gelir.

var tas := Vector3.INF      # elin değeceği yer (dünya)
var don := 0.45             # gözlerken gövdenin dönüşü (rad)
var _w := 0.0
var _yon := 0.0
var _pay := Vector3.ZERO    # modelin kolu bebeğinkinden uzun: çizilen el taşa varana dek hedef kayar
var _gd: Node


func kur(el: Vector3, donus: float) -> void:
	tas = el
	don = donus
	_yon = (get_parent() as Node3D).rotation.y
	_w = 1.0            # açılışta yerleşik: eli yolda başlamaz
	_next += 5.0


func _process(delta: float) -> void:
	super(delta)
	var p := get_parent() as Person
	if p == null or p.rig == null or tas == Vector3.INF:
		return
	if _state == "rest" and _t == 0.0:      # oku yeni bıraktı: ortak döngüden uzun bekler, atıştan çok gözler
		_next += 5.0
	var rg: Rig = p.rig
	if _state == "rest" and rg.activity == "":
		rg.activity = "push"
	_w = move_toward(_w, 1.0 if _state == "rest" else 0.0, delta * 1.8)
	var k := smoothstep(0.0, 1.0, _w)
	p.rotation.y = _yon + don * k
	if k <= 0.0 or rg.arm_l == null or rg.arm_r == null or rg.elbow_r == null:
		return
	# Person bu karede duruşu yazdı; çocuk ondan sonra çalışır. Yayı tutan kol yanda sarkar, öbürü taşa uzanır.
	rg.body.rotation.x = lerpf(rg.body.rotation.x, 0.06, k)
	rg.arm_l.rotation = rg.arm_l.rotation.lerp(Vector3(0.06, 0.0, -rg.arm_rest_z - 0.04), k)
	if rg.elbow_l:
		rg.elbow_l.rotation.x = lerpf(rg.elbow_l.rotation.x, -0.30, k)
	if _gd == null or not is_instance_valid(_gd):
		for c: Node in p.find_children("*", "", true, false):
			if c.has_method("el_konumu"):
				_gd = c
				break
	if _gd != null and _w > 0.95:
		var el: Vector3 = _gd.call("el_konumu", "r")
		if el != Vector3.INF:
			_pay = (_pay + (tas - el) * minf(delta * 4.0, 0.4)).limit_length(0.30)
	var ust: Node3D = rg.arm_r.get_parent()
	var h := ust.global_transform.affine_inverse() * (tas + _pay) - rg.arm_r.position
	var l1 := rg.elbow_r.position.length()
	var l2 := l1 * 0.95
	var d := clampf(h.length(), absf(l1 - l2) + 0.05, l1 + l2 - 0.01)
	var f := PI - acos(clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0))
	var duz := Vector3(0.0, -l1 - l2 * cos(f), l2 * sin(f)).normalized()
	var q := Quaternion(duz, h.normalized())
	# dirsek omuz hizasına kalkıyordu: kol omuz-el doğrusu çevresinde döner, dirsek aşağı ve hafif dışa iner
	var e := h.normalized()
	var dirsek := q * Vector3.DOWN
	dirsek -= e * dirsek.dot(e)
	var alt := Vector3(0.35, -1.0, -0.15)
	alt -= e * alt.dot(e)
	if dirsek.length() > 0.02 and alt.length() > 0.02:
		q = Quaternion(e, dirsek.signed_angle_to(alt, e)) * q
	rg.arm_r.quaternion = rg.arm_r.quaternion.slerp(q, k)
	rg.elbow_r.rotation.x = lerpf(rg.elbow_r.rotation.x, -f, k)

extends Node3D
## EsirDiregi: direğe bağlı oturan esir. Direk, üç ayaklı tabure, gövdeyi direğe saran gergin ip; esir başıyla bakanı izler.
## Kurulum: var d := EsirDiregi.kur(host, yer, {"kisi": esir}); çözmek için d.coz() (ip direğin dibine düşer, esir ayağa kalkar)
##   (const EsirDiregi := preload("res://scripts/level/esir_diregi.gd"); yer: taburenin dibi, host'un yerelinde; esir +Z'ye bakar)
## Ayarlar: kisi (Person; verilmezse "kilik" sözlüğünden kurulur), yaw (derece), boy ve direk (direğin boyu, yarıçapı), ipler
##   ([[yükseklik, kolların yarı eni], …] m), dolam, ip_r, ip, agac, tahta (renkler), bakar (başıyla kamerayı izler)

const AYAR := {"kisi": null, "kilik": {}, "yaw": 0.0, "boy": 2.62, "direk": 0.11, "ipler": [[0.62, 0.235], [0.82, 0.275]],
	"dolam": 3, "ip_r": 0.0115, "ip": Color("b09a6c"), "agac": Color("735234"), "tahta": Color("7a5030"), "bakar": true}
const DIREK_Z := -0.30          # direk taburenin bu kadar ardında
const GOGUS := 0.155            # oturan gövdenin yarı kalınlığı
const OTUR_SN := 0.4            # oturuş yerleşince bağlanır
const BAS_YAN := 1.05           # başın döndüğü en çok açı (radyan)

var kisi: Person
var a := {}
var bagli := false
var _ip: Array[Node3D] = []
var _t := 0.0
var _coz := false


static func kur(host: Node, yer: Vector3, ayar := {}) -> Node3D:
	var d := new()
	d.name = "EsirDiregi"
	d.a = AYAR.merged(ayar, true)
	d.position = yer
	d.rotation_degrees.y = float(d.a["yaw"])
	host.add_child(d)
	d._kur(host)
	return d


func _kur(host: Node) -> void:
	var boy := float(a["boy"])
	var dr := float(a["direk"])
	Props.cyl(self, dr * 1.06, boy + 0.05, Vector3(0, boy * 0.5 - 0.025, DIREK_Z), a["agac"], Vector3.ZERO, 14, dr * 0.94)
	for k: Array in [[dr, boy, Vector3(0, boy * 0.5, DIREK_Z)], [0.21, 0.45, Vector3(0, 0.225, 0)]]:
		var g := StaticBody3D.new()
		g.position = k[2]
		var s := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = k[0]
		c.height = k[1]
		s.shape = c
		g.add_child(s)
		add_child(g)
	_tabure()
	kisi = a["kisi"] as Person
	if kisi == null:
		kisi = Person.new(a["kilik"])
	if kisi.get_parent() == null:
		host.add_child(kisi)
	kisi.global_position = global_position
	kisi.global_rotation = global_rotation
	kisi.set_activity("sit")
	for p: Array in a["ipler"]:
		_ip.append(_ip_dola(float(p[0]), float(p[1])))


func _tabure() -> void:
	var o := preload("res://scripts/level/ofis.gd").new()
	o.agac = true
	var renk: Color = a["tahta"]
	o.torna(Transform3D(Basis(), Vector3(0, 0.395, 0)), [[0.0, 0.0], [0.195, 0.0], [0.212, 0.012], [0.214, 0.040], [0.202, 0.053], [0.0, 0.050]], renk, 24)
	for k in 3:
		var u := Vector3(cos(TAU * k / 3.0 + 0.5), 0, sin(TAU * k / 3.0 + 0.5))
		o.boru(u * 0.205 + Vector3(0, -0.01, 0), u * 0.120 + Vector3(0, 0.40, 0), 0.023, renk.darkened(0.15), "mat", 9)
	o.kur(self)


## Gövde ile direği birlikte saran gergin ip (dışbükey çevre), önde düğüm ve sarkan uç
func _ip_dola(y: float, en: float) -> Node3D:
	var n := Node3D.new()
	n.position.y = y
	add_child(n)
	var r := float(a["ip_r"])
	var dr := float(a["direk"]) + r
	var nk := PackedVector2Array()
	for i in 32:
		var u := TAU * i / 32.0
		nk.append(Vector2(sin(u) * en, cos(u) * GOGUS))
		nk.append(Vector2(sin(u) * dr, cos(u) * dr + DIREK_Z))
	var cev := Geometry2D.convex_hull(nk)      # ilk nokta sonda yinelenir
	var boy := PackedFloat32Array([0.0])
	for i in range(1, cev.size()):
		boy.append(boy[i - 1] + cev[i].distance_to(cev[i - 1]))
	var tam := boy[boy.size() - 1]
	var dolam := int(a["dolam"])
	var yol: Array = []
	var ad := int(tam * dolam / 0.03)
	for i in ad + 1:
		var s := tam * dolam * i / ad
		var q := fmod(s, tam)
		var k := 1
		while k < boy.size() - 1 and boy[k] < q:
			k += 1
		var p := cev[k - 1].lerp(cev[k], (q - boy[k - 1]) / maxf(boy[k] - boy[k - 1], 1e-5))
		yol.append(Vector3(p.x, s / tam * r * 2.1 + 0.008 * sin(q / tam * TAU * 2.0 + floorf(s / tam)), p.y))
	_ip_ag(n, yol, r)
	var orta := r * 2.1 * (dolam - 1) * 0.5
	var dug: Array = []                         # düğüm: dolamları kavrayan iki sarım
	for i in 33:
		var u := TAU * 2.0 * i / 32.0
		dug.append(Vector3(0.035 - 0.012 * i / 32.0 + 0.02 * sin(u), orta + (orta + r * 2.2) * cos(u), GOGUS + r * 0.4 + r * 1.7 * sin(u)))
	_ip_ag(n, dug, r)
	var uc: Array = []
	for i in 9:
		var t := i / 8.0
		uc.append(Vector3(0.025 - 0.03 * t + 0.008 * sin(t * 5.0), -0.15 * t, GOGUS + r * 1.6 + 0.006 * sin(t * 4.0)))
	_ip_ag(n, uc, r * 0.9)
	return n


func _ip_ag(n: Node3D, yol: Array, r: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Stage.rope_mesh(yol, r, a["ip"])
	mi.material_override = Stage.rope_material()
	mi.set_meta("no_walk", true)
	mi.set_meta("is_golgesiz", true)
	n.add_child(mi)


## Oturuş kilitlenir, kollar arkada, bilekler direğin ardında. Kendiliğinden OTUR_SN sonra; hemen istenirse çağrılır
func bagla() -> void:
	if bagli or _coz or kisi == null or kisi.rig == null:
		return
	bagli = true
	var rg := kisi.rig
	rg.body.position.y = -0.22
	rg.body.rotation.x = 0.0
	for k: Array in [[rg.leg_l, rg.knee_l, -0.1], [rg.leg_r, rg.knee_r, 0.1]]:
		if k[0]:
			(k[0] as Node3D).rotation = Vector3(-1.45, 0, k[2])
		if k[1]:
			(k[1] as Node3D).rotation.x = 1.45
	rg.lock += 1
	kisi._arm_l.rotation = Vector3(0.62, -0.62, 0.10)
	kisi._arm_r.rotation = Vector3(0.62, 0.62, -0.10)
	kisi._elbow_l.rotation = Vector3(-0.72, 0, 0)
	kisi._elbow_r.rotation = Vector3(-0.72, 0, 0)
	kisi.work_focus += 1            # gövdesi dönmez, yalnız başı döner: gövde bakanı izledikçe ipler boşta kalıyordu
	kisi.global_rotation = global_rotation


## İpler çözülüp direğin dibine düşer, esir taburenin önüne ayağa kalkar
func coz() -> void:
	if _coz:
		return
	_coz = true
	for i in _ip.size():
		var tw := _ip[i].create_tween()
		tw.tween_property(_ip[i], "position:y", 0.02 + 0.03 * i, 0.01 if Stage.fast() else 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if bagli:
		kisi.work_focus = maxi(0, kisi.work_focus - 1)
		kisi.rig.lock = maxi(0, kisi.rig.lock - 1)
	bagli = false
	kisi.set_activity("")
	kisi.global_position = global_position + global_basis.z * 0.45


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(kisi) or _coz:
		return
	if not bagli:
		if _t > OTUR_SN:
			bagla()
		return
	var kam := get_viewport().get_camera_3d()
	if not a["bakar"] or kam == null or kisi.rig.head == null:
		return
	var h: Node3D = kisi.rig.head
	var y := kisi.global_basis.inverse() * (kam.global_position - h.global_position)
	var b := Vector3(clampf(-atan2(y.y, Vector2(y.x, y.z).length()), -0.35, 0.3), clampf(atan2(y.x, y.z), -BAS_YAN, BAS_YAN), 0.0)
	if kisi.talking:
		b += Vector3(sin(_t * 5.2) * 0.05, sin(_t * 1.3) * 0.05, 0.0)
	h.rotation = h.rotation.lerp(b, 1.0 - exp(-4.0 * delta))

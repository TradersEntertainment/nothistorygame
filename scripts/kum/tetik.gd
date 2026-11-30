class_name KumTetik
extends Node3D
## KUM HAVUZU D1: tetik hacmi. Kutu: düğümün konumu tabanın ortası (zemin), boyut (en, boy, derinlik), yaw düğümde.
## Person ve Soldier Node3D'dir (Area3D.body_entered onları görmez): fizik karesinde "player", "persons" ve "soldiers"
## gruplarının üyeleri konumla yoklanır. girdi(govde) / cikti(govde) sinyalleri; içeridekiler: icerdekiler.
## editor = true iken yarı saydam kutu + çerçeve + ad etiketi (editör yardımcısı, oyunda görünmez).

signal girdi(govde: Node3D)
signal cikti(govde: Node3D)

const GRUPLAR := ["player", "persons", "soldiers"]

var ad := ""
var boyut := Vector3(4, 3, 4)
var editor := false
var icerdekiler: Array = []


func _ready() -> void:
	if editor:
		gorsel_kur()


func icinde(p: Vector3) -> bool:
	var l := global_transform.affine_inverse() * p
	return absf(l.x) <= boyut.x * 0.5 and absf(l.z) <= boyut.z * 0.5 and l.y >= -0.2 and l.y <= boyut.y


func _physics_process(_d: float) -> void:
	if not is_inside_tree():
		return
	var simdi: Array = []
	for g: String in GRUPLAR:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and not simdi.has(n) and icinde((n as Node3D).global_position):
				simdi.append(n)
	for n: Node3D in simdi:
		if not icerdekiler.has(n):
			icerdekiler.append(n)
			girdi.emit(n)
	for n: Node3D in icerdekiler.duplicate():
		if not simdi.has(n):
			icerdekiler.erase(n)
			if is_instance_valid(n):
				cikti.emit(n)


func gorsel_kur() -> void:
	for c in get_children():
		c.queue_free()
	var y := Node3D.new()
	y.name = "Cerceve"
	y.add_to_group(KumKatalog.YARDIMCI)
	add_child(y)
	var renk := Color(0.95, 0.55, 0.15)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(renk, 0.16)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var kutu := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = boyut
	kutu.mesh = bm
	kutu.material_override = m
	kutu.position.y = boyut.y * 0.5
	kutu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	y.add_child(kutu)
	# Kenar çizgileri
	var im := ImmediateMesh.new()
	var lm := StandardMaterial3D.new()
	lm.albedo_color = renk
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	im.surface_begin(Mesh.PRIMITIVE_LINES, lm)
	var h := boyut * 0.5
	var k: Array = []
	for yy: float in [0.0, boyut.y]:
		for p: Vector2 in [Vector2(-h.x, -h.z), Vector2(h.x, -h.z), Vector2(h.x, h.z), Vector2(-h.x, h.z)]:
			k.append(Vector3(p.x, yy, p.y))
	for i in 4:
		for e: Array in [[i, (i + 1) % 4], [i + 4, (i + 1) % 4 + 4], [i, i + 4]]:
			im.surface_add_vertex(k[e[0]])
			im.surface_add_vertex(k[e[1]])
	im.surface_end()
	var cizgi := MeshInstance3D.new()
	cizgi.mesh = im
	cizgi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	y.add_child(cizgi)
	var et := Label3D.new()
	et.text = ad
	et.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	et.no_depth_test = true
	et.pixel_size = 0.004
	et.font_size = 48
	et.outline_size = 10
	et.modulate = renk.lightened(0.3)
	et.position.y = boyut.y + 0.4
	y.add_child(et)

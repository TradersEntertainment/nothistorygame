class_name KumNokta
extends Node3D
## KUM HAVUZU D1: adlı nokta (başlangıç, konuşmacı yeri, bakış hedefi, doğma). Dönüşümü KumSahne.nokta(ad) verir.
## editor = true iken işaret direği + bayrak + ad etiketi (editör yardımcısı: oyunda görünmez, ölçüme/karmaya girmez).

const RENK := {"baslangic": Color("3fbf5f"), "konusmaci": Color("e0b040"), "bakis": Color("4aa0e0"), "dogma": Color("d0503a")}

var ad := ""
var tur := "baslangic"
var editor := false
var _etiket: Label3D


func _ready() -> void:
	if editor:
		gorsel_kur()


func gorsel_kur() -> void:
	for c in get_children():
		c.queue_free()
	var y := Node3D.new()
	y.name = "Isaret"
	y.add_to_group(KumKatalog.YARDIMCI)
	add_child(y)
	var r: Color = RENK.get(tur, Color.WHITE)
	var m := StandardMaterial3D.new()
	m.albedo_color = r
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var direk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.04
	cm.height = 2.2
	direk.mesh = cm
	direk.material_override = m
	direk.position.y = 1.1
	direk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	y.add_child(direk)
	# Yön oku (yaw): direğin dibinde, +Z'ye
	var ok := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.5, 0.7, 0.04)
	ok.mesh = pm
	ok.material_override = m
	ok.rotation_degrees = Vector3(90, 0, 0)
	ok.position = Vector3(0, 0.03, 0.45)
	ok.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	y.add_child(ok)
	_etiket = Label3D.new()
	_etiket.text = "%s\n(%s)" % [ad, tur]
	_etiket.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiket.no_depth_test = true
	_etiket.pixel_size = 0.004
	_etiket.font_size = 48
	_etiket.outline_size = 10
	_etiket.modulate = r.lightened(0.3)
	_etiket.position.y = 2.6
	y.add_child(_etiket)

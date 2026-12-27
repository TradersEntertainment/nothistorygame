extends Node
## ÇAMUR SIVAMASI: kişinin ya da eşyanın üstüne sıçramış çamur (camur_sivama.gdshader). Altındaki kumaş, deri ve doku durur.
## Kurulum: var m := CamurSivama.kur(kisi, 0.8, {"kaynak": sicramanin_dunya_noktasi})      → ShaderMaterial: "oran" ve "kuru" sonradan oynatılır
## Ayarlar: kaynak (Vector3 dünya; verilmezse her yandan) · boy (m; 0: ağdan ölçülür). İkinci çağrı aynı çamurun ayarını değiştirir.

const GOLGE := preload("res://scripts/level/camur_sivama.gdshader")

var kok: Node3D
var m: ShaderMaterial
var _son := Transform3D(Basis(), Vector3.INF)


static func kur(p_kok: Node3D, oran := 1.0, ayar := {}) -> ShaderMaterial:
	var s: Node = p_kok.get_node_or_null("CamurSivama")
	if s == null:
		s = (load("res://scripts/level/camur_sivama.gd") as GDScript).new()
		s.name = "CamurSivama"
		s.kok = p_kok
		s.m = ShaderMaterial.new()
		s.m.shader = GOLGE
		s.m.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
		p_kok.add_child(s)
		s._yerlestir()
	for g in p_kok.find_children("*", "MeshInstance3D", true, false):
		(g as MeshInstance3D).material_overlay = s.m
	var b := float(ayar.get("boy", 0.0))
	s.m.set_shader_parameter("boy", b if b > 0.0 else 1.75 if p_kok is Person else maxf(_boy(p_kok), 0.2) * 2.2)      # eşya: tamamı "bel altı" sayılır
	if ayar.has("kaynak"):
		var d: Vector3 = p_kok.global_transform.affine_inverse().basis * ((ayar["kaynak"] as Vector3) - p_kok.global_position)
		d.y = 0.0
		s.m.set_shader_parameter("kaynak", (d.normalized() + Vector3(0, 0.12, 0)).normalized() if d.length() > 0.05 else Vector3.ZERO)
	s.m.set_shader_parameter("oran", oran)
	return s.m


## Yıkanır: çamur kalkar
static func sil(p_kok: Node3D) -> void:
	var s: Node = p_kok.get_node_or_null("CamurSivama")
	if s == null:
		return
	for g in p_kok.find_children("*", "MeshInstance3D", true, false):
		if (g as MeshInstance3D).material_overlay == s.m:
			(g as MeshInstance3D).material_overlay = null
	p_kok.remove_child(s)
	s.free()


static func _boy(k: Node3D) -> float:
	var u := 0.0
	for g: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
		var b := (k.global_transform.affine_inverse() * g.global_transform) * g.get_aabb()
		u = maxf(u, b.end.y)
	return u


func _process(_d: float) -> void:
	_yerlestir()


func _yerlestir() -> void:
	if not is_instance_valid(kok) or not kok.is_inside_tree() or kok.global_transform == _son:
		return
	_son = kok.global_transform
	m.set_shader_parameter("yerel", _son.affine_inverse())

extends Node
## Alçak güneşte arazi: yatay toprak düz Lambert'le kömür gibi kalıyor, toon boyalı taş ve kişilerden kopuyordu. Bu düğüm
## sahnedeyken arazinin ortak malzemeleri aynı toon dağılımını ve gökten küçük bir pay alır; sahneden çıkınca eski hâle döner.
## class_name YOK: preload ile kullanılır.

var _geri: Array = []        # [malzeme, eski gölgelendirici]
var k := Color(0.08, 0.075, 0.07)


## ova: açık ovada ot adalarının gücü (0: çıplak toprak)
var ova := 0.0


func _init(pay := Color(0.08, 0.075, 0.07), ova_ot := 0.0) -> void:
	name = "ZeminIsik"
	k = pay
	ova = ova_ot


func _enter_tree() -> void:
	uygula([load("res://scripts/level/zemin.gd").v2_malzeme(), load("res://scripts/world/ist/sur_oturtma_ag.gd").etek_malzeme()])


## Dünya sonradan kurulup görsel dil arazinin malzemesini çoğaltabiliyor: sahnedeki arazi parçalarına da bakılır (etek
## aydınlık, yanındaki arazi kara kalıp testere dişli bir sınır çiziyordu).
func _ready() -> void:
	for t: float in [0.2, 1.5, 5.0]:
		get_tree().create_timer(t, false).timeout.connect(_arazi)


func _arazi() -> void:
	if not is_inside_tree():
		return
	var ms := {}
	for n in get_parent().find_children("Arazi_*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as ShaderMaterial
		if m != null and m.shader != null and (m.shader.code.contains("diffuse_lambert") or m.get_shader_parameter("gok") != Vector3(k.r, k.g, k.b)):
			ms[m] = true
	uygula(ms.keys())


func uygula(ms: Array) -> void:
	var golg := {}
	for m: Variant in ms:
		var sm := m as ShaderMaterial
		if sm == null or sm.shader == null or not sm.shader.code.contains("vec3 gok "):
			continue
		_geri.append([sm, sm.shader])
		if sm.shader.code.contains("diffuse_lambert"):
			if not golg.has(sm.shader):
				var ys := Shader.new()
				ys.code = sm.shader.code.replace("diffuse_lambert", "diffuse_toon")
				golg[sm.shader] = ys
			sm.shader = golg[sm.shader]
		sm.set_shader_parameter("gok", Vector3(k.r, k.g, k.b))
		sm.set_shader_parameter("ova_ot", ova)


func _exit_tree() -> void:
	_geri.reverse()      # aynı malzeme iki kez değiştiyse ilk hâli en son geri verilsin
	for g: Array in _geri:
		(g[0] as ShaderMaterial).shader = g[1]
		(g[0] as ShaderMaterial).set_shader_parameter("gok", Vector3.ZERO)
		(g[0] as ShaderMaterial).set_shader_parameter("ova_ot", 0.0)
	_geri.clear()

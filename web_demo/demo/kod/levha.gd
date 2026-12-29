class_name Levha
extends MultiMeshInstance3D
## IŞIKLI LEVHA HAVUZU: meşale alevi, hale, patlama topu, kıvılcım izi. Sahnedeki hepsi TEK çizimdir, malzemesi tektir (golge/levha.gdshader).
## Kendisi hiçbir şey tutmaz: isteyen bir çizici ekler, çizici her karede levhalarını yeniden söyler (geri sarmak için ayrı kod gerekmez).
##   Levha.al(kok).ciz["mesale"] = func(l: Levha) -> void: l.ekle(Levha.ALEV, yer, 0.4, 0.7)

const HALE := 0.0
const ALEV := 1.0
const ATES := 2.0
const IZ := 3.0
const EN_COK := 420

static var o: Levha
var ciz := {}                  # ad → Callable(Levha)
var _t := PackedFloat32Array()
var _n := 0
var _kam := Vector3.ZERO
var _on := Vector3.FORWARD


static func al(kok: Node = null) -> Levha:
	if not is_instance_valid(o):
		o = Levha.new()
		o.name = "Levha"
		(kok if kok else Demo.o).add_child(o)
	return o


func _init() -> void:
	process_priority = 60      # herkes yerine geçtikten sonra yazılır
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = load("res://golge/levha.gdshader")
	m.set_shader_parameter("doku", load("res://doku/donuk_ates.png"))
	m.render_priority = 1      # dumanın üstünde: ateş ince dumanın içinden de parlar
	q.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = q
	multimesh.instance_count = EN_COK
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	_t.resize(EN_COK * 20)


## renk: doğrusal; alfası arkasını örtme payı (0: yalnız ışık ekler). evre: alevin titreme evresi, öbürlerinde dönme (rad). eksen: yalnız IZ.
## yuk: hale ve ateşte ortasının yerden yüksekliği (m): bilinirse yere değen yeri çizgi yapmaz
func ekle(tur: float, yer: Vector3, en: float, boy: float, renk := Color(1, 1, 1, 1), parlak := 1.0, evre := 0.0, eksen := Vector3.UP, yuk := 0.0) -> void:
	if _n >= EN_COK or parlak < 0.004 or (yer - _kam).dot(_on) < -maxf(en, boy):      # kameranın ardındaki sayılmaz
		return
	var i := _n * 20
	_n += 1
	_t[i] = en
	_t[i + 1] = eksen.x * boy
	_t[i + 3] = yer.x
	_t[i + 5] = eksen.y * boy
	_t[i + 7] = yer.y
	_t[i + 9] = eksen.z * boy
	_t[i + 10] = 1.0
	_t[i + 11] = yer.z
	_t[i + 12] = renk.r
	_t[i + 13] = renk.g
	_t[i + 14] = renk.b
	_t[i + 15] = renk.a
	_t[i + 16] = tur
	_t[i + 17] = evre
	_t[i + 18] = parlak
	_t[i + 19] = yuk


## Bir ateş: iki alev (biri iri, biri sıcak çekirdek) ve halesi. yuk: alevin dibinin yerden yüksekliği
func ates(yer: Vector3, en: float, boy: float, evre: float, hale := 2.6, yuk := 0.0) -> void:
	ekle(HALE, yer + Vector3(0, boy * 0.4, 0), maxf(en, boy) * hale, maxf(en, boy) * hale, Color(1.0, 0.30, 0.055, 0.0), 0.42, 0.0, Vector3.UP, yuk + boy * 0.4)
	ekle(ALEV, yer, en, boy, Color.WHITE, 1.0, evre)
	ekle(ALEV, yer + Vector3(0, 0.01, 0), en * 0.55, boy * 0.6, Color(1.0, 1.15, 1.4, 1.0), 0.8, evre + 0.37)


func _process(_dt: float) -> void:
	_n = 0
	var k := get_viewport().get_camera_3d()
	if k:
		_kam = k.global_position
		_on = -k.global_basis.z
	for ad: String in ciz:
		if (ciz[ad] as Callable).is_valid():
			ciz[ad].call(self)
	if _n > 0:
		multimesh.buffer = _t
	multimesh.visible_instance_count = _n
	visible = _n > 0

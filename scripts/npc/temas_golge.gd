extends MultiMeshInstance3D
## G36 AYAK ALTI TEMAS GÖLGESİ: kişinin iki tabanının altında ve gövdesinin altında yumuşak koyuluk. Bütün kişiler TEK çoklu ağdır
## (tek çizim çağrısı, leke başına 2 üçgen).
##
## Leke yalnız ayak gerçekten yerdeyken çizilir: bilekten aşağı ışın (Unclip.floor_hit: basılabilir zemin), leke o ayağın kendi
## zemininin yüksekliğine ve eğimine yapışır (basamakta her ayak kendi basamağında); ayak kalkınca söner. Oturan, ata ya da
## kayığa binen, tırmanan, düşen kişide ayak zeminde değildir: leke yok. Gövde lekesi yalnız iki ayak aynı düzlemdeyse.

const Unclip_ := preload("res://scripts/npc/unclip.gd")
const EN_COK := 96              # leke sayısı (yakından uzağa; 32 kişi)
const UZAK := 24.0              # bu uzaklıkta söner
const AYAK := Vector2(0.24, 0.40)     # taban lekesinin eni, boyu (m, kişi ölçeğiyle)
const GOVDE := Vector2(0.95, 0.80)
const AYAK_GUC := 0.62
const GOVDE_GUC := 0.34
const KOD := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 0.997;                  // zeminle çakışmasın: göze doğru binde üç
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = 1.0 - smoothstep(0.0, 1.0, r);
	ALBEDO = vec3(0.012, 0.009, 0.008);
	ALPHA = a * a * (1.6 - 0.6 * a) * COLOR.a;
}
"""

var _kisi: Array = []           # GDeri düğümleri
var _z := {}                    # GDeri kimliği → [sol [p, y, n, t], sağ […]]
var _dizi := PackedFloat32Array()


func _init() -> void:
	name = "Temas"
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	var sh := Shader.new()
	sh.code = KOD
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = -1
	q.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = q
	multimesh.instance_count = EN_COK
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	set_meta("no_audit", true)
	set_meta("birlik_yok", true)
	_dizi.resize(EN_COK * 16)


func ekle(g: Node) -> void:
	if not g in _kisi:
		_kisi.append(g)


## Çizimden hemen önce (iskeletler bu karenin pozunu aldıktan sonra)
func guncelle(dt: float) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		multimesh.visible_instance_count = 0
		return
	var kp := kam.global_position
	var l: Array = []
	for i in range(_kisi.size() - 1, -1, -1):
		var g = _kisi[i]
		if not is_instance_valid(g):
			_kisi.remove_at(i)
			continue
		if g.model == null or g.skel == null or not is_instance_valid(g.kisi) or not g.skel.is_visible_in_tree():
			continue
		var d := kp.distance_to(g.skel.global_position)
		if d < UZAK:
			l.append([d, g])
	if l.size() * 3 > EN_COK:
		l.sort_custom(func(a, b): return a[0] < b[0])
	var n := 0
	for e: Array in l:
		if n + 3 > EN_COK:
			break
		n = _bir(e[1], e[0], n, dt)
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = _dizi


func _bir(g: Node, d: float, n: int, dt: float) -> int:
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var id := g.get_instance_id()
	if not _z.has(id):
		_z[id] = [[Vector3.INF, 0.0, Vector3.UP, 9.0], [Vector3.INF, 0.0, Vector3.UP, 9.0]]
	var z: Array = _z[id]
	var ileri: Vector3 = (g.kisi as Node3D).global_basis.z
	ileri.y = 0.0
	ileri = ileri.normalized() if ileri.length_squared() > 1e-6 else Vector3.BACK
	var sc: float = float(g.olcek) * (g.kisi as Node3D).global_basis.get_scale().y / 1.75
	sc = clampf(sc, 0.45, 1.4)
	var sol := 1.0 - smoothstep(UZAK * 0.65, UZAK, d)
	var yer: Array = []
	for s in 2:
		var p: Vector3 = gx * sk.get_bone_global_pose(g._b["L_Foot" if s == 0 else "R_Foot"]).origin
		var h: Array = z[s]
		h[3] += dt
		if h[3] > 0.4 or absf(p.x - (h[0] as Vector3).x) + absf(p.z - (h[0] as Vector3).z) > 0.03 or absf(p.y - (h[0] as Vector3).y) > 0.1:
			var f: Array = Unclip_.floor_hit(g.kisi, p, 0.25, 0.7)
			h[0] = p
			h[1] = float(f[0]) if not f.is_empty() else NAN
			h[2] = f[1] if not f.is_empty() else Vector3.UP
			h[3] = 0.0
		if is_nan(h[1]) or (h[2] as Vector3).y < 0.6:
			continue
		var acik: float = p.y - h[1] - 0.085 * sc          # tabanın yerden kalkışı (bilek payı düşülmüş)
		var a := 1.0 - smoothstep(0.03, 0.2, acik)
		if a <= 0.01 or acik < -0.25:
			continue
		yer.append([p, h[1], h[2], a])
		# Taban bileğin önünde uzanır: lekenin ortası 7 cm ileride; ayak kalkarken büyüyüp solar
		var by := 1.0 + (1.0 - a) * 0.5
		n = _yaz(n, Vector3(p.x, h[1], p.z) + ileri * 0.065 * sc, h[2], ileri, AYAK * sc * by, AYAK_GUC * a * sol)
	if yer.size() == 2 and absf(yer[0][1] - yer[1][1]) < 0.05 and (yer[0][0] as Vector3).distance_to(yer[1][0]) < 0.9 * sc:
		var o: Vector3 = ((yer[0][0] as Vector3) + (yer[1][0] as Vector3)) * 0.5
		o.y = (yer[0][1] + yer[1][1]) * 0.5
		n = _yaz(n, o + ileri * 0.03, ((yer[0][2] as Vector3) + (yer[1][2] as Vector3)).normalized(), ileri, GOVDE * sc, GOVDE_GUC * minf(yer[0][3], yer[1][3]) * sol)
	return n


func _yaz(i: int, p: Vector3, nr: Vector3, ileri: Vector3, b: Vector2, a: float) -> int:
	var x := nr.cross(ileri).normalized() * b.x
	var z := x.cross(nr).normalized() * b.y
	var o := p + nr * 0.004
	var k := i * 16
	_dizi[k] = x.x
	_dizi[k + 1] = nr.x
	_dizi[k + 2] = z.x
	_dizi[k + 3] = o.x
	_dizi[k + 4] = x.y
	_dizi[k + 5] = nr.y
	_dizi[k + 6] = z.y
	_dizi[k + 7] = o.y
	_dizi[k + 8] = x.z
	_dizi[k + 9] = nr.z
	_dizi[k + 10] = z.z
	_dizi[k + 11] = o.z
	_dizi[k + 12] = 1.0
	_dizi[k + 13] = 1.0
	_dizi[k + 14] = 1.0
	_dizi[k + 15] = a
	return i + 1

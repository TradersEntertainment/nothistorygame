extends MultiMeshInstance3D
## G36 AYAK ALTI TEMAS GÖLGESİ: kişinin iki tabanının altında ve gövdesinin altında yumuşak koyuluk. Bütün kişiler TEK çoklu ağdır
## (tek çizim çağrısı, leke başına 2 üçgen).
##
## Leke yalnız ayak gerçekten yerdeyken çizilir: bilekten aşağı ışın (Unclip.floor_hit: basılabilir zemin), leke o ayağın kendi
## zemininin yüksekliğine ve eğimine yapışır (basamakta her ayak kendi basamağında); ayak kalkınca söner. Oturan, ata ya da
## kayığa binen, tırmanan, düşen kişide ayak zeminde değildir: leke yok. Gövde lekesi yalnız iki ayak aynı düzlemdeyse.

## Aynı ışın kişinin bastığı zemini de verir: o zeminin ortalama rengi kişiye (is_zem) yazılır, alt yarım küreden seken ışık o
## renkte gelir (çimende hafif yeşil, taşta sıcak gri, halıda kızıl).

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
var _yer := {}                  # GDeri kimliği → [son bakılan yer, hedef Vector4, şimdiki Vector4]
var _yer_t := 0.0
static var _renk := {}          # katı/malzeme/doku kimliği → doğrusal ortalama renk (Vector3)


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
	_yer_t -= dt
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
	_zemin_rengi(g, id, dt)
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


# ------------------------------------------------------------------ bastığı yerin rengi

func _zemin_rengi(g: Node, id: int, dt: float) -> void:
	var p: Vector3 = (g.kisi as Node3D).global_position
	if not _yer.has(id):
		_yer[id] = [Vector3.INF, Vector4.ZERO, Vector4.ZERO]
	var y: Array = _yer[id]
	if _yer_t <= 0.0 and (y[0] as Vector3).distance_squared_to(p) > 1.0:
		_yer_t = 0.05                    # karede en çok bir zemin aranır
		var ilk: bool = y[0] == Vector3.INF
		y[0] = p
		var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p + Vector3(0, -0.8, 0), 1)
		var h := (g.kisi as Node3D).get_world_3d().direct_space_state.intersect_ray(r)
		if not h.is_empty():
			var c := _kati_rengi(h["collider"], h["position"])
			var par := c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722
			if par > 0.002:
				# Açık zemin çok, koyu zemin az sektirir (0,2 doğrusal: kuru toprak = 1)
				var k := clampf(sqrt(par / 0.2), 0.6, 1.45)
				y[1] = Vector4(c.x / par, c.y / par, c.z / par, k)
				if ilk:
					y[2] = y[1]
					_yaz_zemin(g, y[2])
	if (y[2] as Vector4).distance_squared_to(y[1]) > 0.0004:
		y[2] = y[1] if (y[2] as Vector4).w == 0.0 else (y[2] as Vector4).lerp(y[1], minf(dt * 3.0, 1.0))
		_yaz_zemin(g, y[2])


static func _yaz_zemin(g: Node, v: Vector4) -> void:
	for mi in (g.model as Node).find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).set_instance_shader_parameter("is_zem", v)


## Katının görünen ağının ortalama rengi (doğrusal; bulunamazsa sıfır). Bir kez hesaplanır.
static func _kati_rengi(col: Object, p: Vector3) -> Vector3:
	if not col is Node3D:
		return Vector3.ZERO
	var id := col.get_instance_id()
	if _renk.has(id):
		return _renk[id]
	var aday: MeshInstance3D = null
	var par := (col as Node).get_parent()
	if par is MeshInstance3D:
		aday = par
	elif par != null:
		var en := INF
		for c in par.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).visible:
				var b := (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
				if p.x > b.position.x and p.x < b.end.x and p.z > b.position.z and p.z < b.end.z and p.y > b.position.y - 0.1 and p.y < b.end.y + 0.1:
					var a := b.size.x * b.size.z
					if a < en:
						en = a
						aday = c
	var r := Vector3.ZERO
	if aday != null:
		r = _malz_rengi(aday)
	_renk[id] = r
	return r


static func _malz_rengi(mi: MeshInstance3D) -> Vector3:
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return Vector3.ZERO
	var m := mi.get_active_material(0)
	var r := Vector3.ZERO
	var kose := false
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		r = _dog(bm.albedo_color)
		if bm.albedo_texture != null:
			r *= _doku_rengi(bm.albedo_texture)
		kose = bm.vertex_color_use_as_albedo
	elif m is ShaderMaterial:
		var ip = (m as ShaderMaterial).get_shader_parameter("ipucu")      # ortak zemin (zemin.gd): ipucu ya da köşe rengi
		if ip is Color:
			return _dog(ip)
		r = Vector3.ONE
		kose = true
	if kose and mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR:
		var c = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if c is PackedColorArray and not (c as PackedColorArray).is_empty():
			var t := Vector3.ZERO
			var ad := maxi(1, (c as PackedColorArray).size() / 97)
			var n := 0
			for i in range(0, (c as PackedColorArray).size(), ad):
				t += _dog(c[i])
				n += 1
			r *= t / n
	elif m is ShaderMaterial:
		return Vector3.ZERO
	return r


static func _dog(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


static func _doku_rengi(t: Texture2D) -> Vector3:
	var id := t.get_instance_id()
	if _renk.has(id):
		return _renk[id]
	var r := Vector3.ONE
	var im := t.get_image()
	if im != null and not im.is_empty():
		if im.has_mipmaps() and im.get_mipmap_count() > 3:
			# Yalnız 4×4'lük kademe açılır: 2K dokuyu çözmek takılma yapardı
			var k := im.get_mipmap_count() - 2
			var w := maxi(im.get_width() >> k, 1)
			var hh := maxi(im.get_height() >> k, 1)
			var bas := im.get_mipmap_offset(k)
			var son := im.get_mipmap_offset(k + 1)
			im = Image.create_from_data(w, hh, false, im.get_format(), im.get_data().slice(bas, son))
		if im.is_compressed():
			im.decompress()
		if not im.is_compressed():
			var s := Vector3.ZERO
			for y in im.get_height():
				for x in im.get_width():
					s += _dog(im.get_pixel(x, y))
			r = s / (im.get_width() * im.get_height())
	_renk[id] = r
	return r

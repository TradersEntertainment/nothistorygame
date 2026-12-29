extends RefCounted
## ORTAK DÖKÜM: açık bir oyun sahnesinin görünen ağlarını, malzemelerini, dokularını düz veriye yazar (oyun betiği istemeden okunur).
## Kurulum: `var o = load("C:/oyun/web/pisir/oyun/ortak.gd").new(); o.kur(ch, tanim)`; sonra `o.dokum_ac("set")`, `d.dugum(n)`, `d.bitir()`.
## Ayar: tanim/*.json. Yalnız C:/oyun/web/ ve C:/oyun/kare/web/ altına yazar.

const IZIN := ["C:/oyun/web/", "C:/oyun/kare/web/"]
const HAM0 := "C:/oyun/web/pisir/ham/"
const KARE0 := "C:/oyun/kare/web/pisir/"

var HAM := ""                  # ham/<bölüm>/ (PISIR_HAM ile değişir)
var KARE := ""
var ch: Node
var agac: SceneTree
var tanim := {}
var nabiz := 0                 # son yaşam belirtisi (ms); adım bekçisi buna bakar
var _bitti := {}
var kam: Camera3D
var _zincir := {}
var isik
var bilgi := {}
var set_                       # al_set.gd örneği (al_yikim da kullanır)


func kur(p_ch: Node, p_tanim: Dictionary) -> void:
	ch = p_ch
	tanim = p_tanim
	agac = p_ch.get_tree()
	var alt := OS.get_environment("PISIR_HAM")
	if alt == "" or alt != alt.validate_filename():
		alt = str(tanim.get("bolum", "sahne"))
	HAM = HAM0 + alt + "/"
	KARE = KARE0 + alt + "/"
	DirAccess.make_dir_recursive_absolute(HAM)
	DirAccess.make_dir_recursive_absolute(KARE)
	if ResourceLoader.exists("res://scripts/level/isik.gd"):
		isik = load("res://scripts/level/isik.gd")
	kam = Camera3D.new()
	kam.far = 3000.0
	kam.near = 0.05
	agac.root.add_child(kam)


static func izinli(yol: String) -> bool:
	var y := yol.replace("\\", "/")
	if ".." in y:
		return false
	for k: String in IZIN:
		if y.begins_with(k):
			return true
	return false


static func ac(yol: String) -> FileAccess:
	if not izinli(yol):
		push_error("PISIR yazma yasak: " + yol)
		return null
	DirAccess.make_dir_recursive_absolute(yol.get_base_dir())
	return FileAccess.open(yol, FileAccess.WRITE)


static func json_oku(yol: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(yol))
	return v if v is Dictionary else {}


static func json_yaz(yol: String, v: Variant) -> void:
	var f := ac(yol)
	if f:
		f.store_string(JSON.stringify(duz(v), "  "))
		f.close()
	var b := ac(yol.get_basename() + ".var")      # türleri korunmuş eşi (Vector3, Color, Transform3D)
	if b:
		b.store_var(v)
		b.close()


## Vector3, Color, Transform3D… düz diziye (JSON)
static func duz(v: Variant) -> Variant:
	match typeof(v):
		TYPE_VECTOR2: return [v.x, v.y]
		TYPE_VECTOR3: return [v.x, v.y, v.z]
		TYPE_VECTOR4: return [v.x, v.y, v.z, v.w]
		TYPE_COLOR: return [v.r, v.g, v.b, v.a]
		TYPE_TRANSFORM3D: return [duz(v.basis.x), duz(v.basis.y), duz(v.basis.z), duz(v.origin)]
		TYPE_AABB: return [duz(v.position), duz(v.size)]
		TYPE_DICTIONARY:
			var d := {}
			for k: Variant in v:
				d[str(k)] = duz(v[k])
			return d
		TYPE_ARRAY:
			var l := []
			for q: Variant in v:
				l.append(duz(q))
			return l
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_RID, TYPE_SIGNAL: return str(v)
	return v


func at() -> void:
	nabiz = Time.get_ticks_msec()


func kare(n := 1) -> void:
	for i in n:
		await agac.process_frame
	at()


func bekle(sn: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(sn * 1000.0):
		await agac.process_frame
		at()


## Adımı bekçiyle koşar: betik hatası adımı yarıda keserse (bekleyen sonsuza dek asılırdı) `sessiz` sn sonra sıradakine geçilir.
## is_: adım işlevi; bitince biten(ad) çağırmalı
func adim(ad: String, is_: Callable, sessiz := 25.0) -> bool:
	var t0 := Time.get_ticks_msec()
	at()
	print("PISIR adim %s basladi" % ad)
	is_.call()
	while not _bitti.has(ad) and Time.get_ticks_msec() - nabiz < int(sessiz * 1000.0):
		await agac.process_frame
	var tamam: bool = _bitti.has(ad)
	print("PISIR adim %s %s %d ms" % [ad, "TAMAM" if tamam else "YARIDA KALDI", Time.get_ticks_msec() - t0])
	return tamam


func biten(ad: String) -> void:
	_bitti[ad] = true


# ------------------------------------------------------------------ yer: tanımdaki çapaya göre

## capa: "top", "gedik", "dunya"… (bilgi.capa'da); yer: [x, y, z]
func nokta(capa: String, yer: Array) -> Vector3:
	var x: Transform3D = bilgi["capa"].get(capa, Transform3D.IDENTITY)
	return x * Vector3(yer[0], yer[1], yer[2])


## Yukarıdan ışınla yerin yüksekliği (yoksa NAN)
func yer_y(p: Vector3, ust := 30.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + ust, p.z), Vector3(p.x, p.y - 60.0, p.z), 1)
	var r := kam.get_world_3d().direct_space_state.intersect_ray(q)
	return r["position"].y if not r.is_empty() else NAN


func kamera_koy(k: Dictionary) -> void:
	var c := nokta(str(k.get("kok", "dunya")), k["yer"])
	if k.has("goz"):      # yerden göz boyu
		var y: Variant = ch.get("sur").dis_zemin_y(c.x, c.z) if ch.get("sur") != null else NAN
		var i := yer_y(Vector3(c.x, c.y, c.z), float(k.get("ust", 12.0)))
		c.y = maxf(float(y), i if not is_nan(i) else float(y)) + float(k["goz"])
	kam.global_position = c
	kam.look_at(nokta(str(k.get("bak_kok", k.get("kok", "dunya"))), k["bak"]))
	kam.fov = float(k.get("fov", 65.0))
	kam.current = true


func perdeyi_kaldir() -> void:
	for e in agac.root.find_children("*", "CanvasLayer", true, false):
		(e as CanvasLayer).visible = false


## Kare: kamera yerinden ekranı kaydeder; kameranın çözülmüş yeri bilgi.json'a geçer
func cek(k: Dictionary, on := "oyun_") -> void:
	kamera_koy(k)
	perdeyi_kaldir()
	await bekle(0.5)
	kam.current = true
	perdeyi_kaldir()
	await RenderingServer.frame_post_draw
	var im := agac.root.get_viewport().get_texture().get_image()
	var y: String = KARE + on + str(k["ad"]) + ".jpg"
	if izinli(y):
		im.save_jpg(y, 0.93)
	(bilgi.get_or_add("kamera", {}) as Dictionary)[on + str(k["ad"])] = {"xf": kam.global_transform, "fov": kam.fov}
	print("PISIR kare %s %s" % [y, kam.global_position])
	at()


# ------------------------------------------------------------------ düğüm zinciri

## Düğümün ve üstlerinin betik adları ("mesh<person.gd<chapter20o.gd"): kim olduğunu dışarıda bilmek için
func zincir(n: Node) -> String:
	if n == null or n == agac.root:
		return ""
	var id := n.get_instance_id()
	if _zincir.has(id):
		return _zincir[id]
	var s: Script = n.get_script()
	var ad := s.resource_path.get_file() if s != null else ""
	if ad == "" and s != null:
		ad = "ic_sinif"
	var u := zincir(n.get_parent())
	var o := (ad + "<" + u) if ad != "" else u
	_zincir[id] = o
	return o


func atlanir(n: Node) -> bool:
	var z := zincir(n)
	for a: String in (tanim["set"] as Dictionary).get("atla_betik", []):
		if (a + "<") in z:
			return true
	return false


# ------------------------------------------------------------------ döküm dosyası

func dokum_ac(ad: String) -> Dokum:
	var d := Dokum.new()
	d.o = self
	d.f = ac(HAM + ad + ".bin")
	return d


class Dokum extends RefCounted:
	var o: Object
	var f: FileAccess
	var ag := {}
	var malz := {}
	var doku := {}
	var kodlar := {}
	var yamali := {}
	var tut: Array = []            # kaynaklar döküm bitene dek yaşasın (kimlik numarası yeniden kullanılmasın)
	var goren := {}                # yazılan düğümler
	var say := {"dugum": 0, "ag": 0, "malz": 0, "doku": 0, "atla": 0, "ucgen": 0}

	func yaz(tur: String, no: int, v: Variant) -> void:
		f.store_var([tur, no, v])

	func kod_no(k: String) -> int:
		var h := k.hash()
		if not kodlar.has(h):
			kodlar[h] = kodlar.size()
			yaz("kod", kodlar[h], k)
		return kodlar[h]

	static func resim(im: Image) -> Dictionary:
		return {"en": im.get_width(), "boy": im.get_height(), "bicim": im.get_format(), "mip": im.has_mipmaps(), "veri": im.get_data()}

	func doku_no(t: Texture) -> int:
		if t == null:
			return -1
		var id := t.get_instance_id()
		if doku.has(id):
			return doku[id]
		var no := doku.size()
		doku[id] = no
		tut.append(t)
		var k := {"yol": t.resource_path, "sinif": t.get_class(), "katman": []}
		if t is Texture2D and not t is ViewportTexture:
			var im := (t as Texture2D).get_image()
			if im != null and not im.is_empty():
				k["katman"].append(resim(im))
		elif t is TextureLayered:
			for i in (t as TextureLayered).get_layers():
				var im := (t as TextureLayered).get_layer_data(i)
				if im != null and not im.is_empty():
					k["katman"].append(resim(im))
		yaz("doku", no, k)
		o.at()
		return no

	func deger(v: Variant) -> Variant:
		if v is Texture:
			return {"_doku": doku_no(v)}
		if v is Material:
			return {"_malz": malz_no(v)}
		if v is Object:
			return null
		if v is Array:
			return (v as Array).map(func(q: Variant) -> Variant: return deger(q))
		return v

	func malz_no(m: Material) -> int:
		if m == null:
			return -1
		var id := m.get_instance_id()
		if malz.has(id):
			return malz[id]
		var no := malz.size()
		malz[id] = no
		tut.append(m)
		var k := {"yol": m.resource_path, "sinif": m.get_class(), "ad": m.resource_name, "d": {}, "meta": {}}
		for mt in m.get_meta_list():
			var mv: Variant = m.get_meta(mt)
			if not mv is Object:
				k["meta"][str(mt)] = mv
		if m is ShaderMaterial:
			var sm := m as ShaderMaterial
			if sm.shader != null:
				k["kod"] = kod_no(sm.shader.code)
				var kh := sm.shader.code.hash()      # ortak ışığın (level/isik.gd) sunucuda taktığı eş: ekranda görünen odur
				if not yamali.has(kh):
					var y: Variant = o.isik.yama(sm.shader.code) if o.isik != null else ""
					yamali[kh] = kod_no(y) if y is String and y != "" else -1
				k["kod_isik"] = yamali[kh]
				k["kod_yol"] = sm.shader.resource_path
				for u: Dictionary in sm.shader.get_shader_uniform_list():
					var v: Variant = sm.get_shader_parameter(u["name"])
					if v == null:
						v = RenderingServer.shader_get_parameter_default(sm.shader.get_rid(), u["name"])
					k["d"][u["name"]] = deger(v)
		elif m is BaseMaterial3D:
			for p: Dictionary in m.get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_STORAGE and not str(p["name"]).begins_with("resource_") and p["name"] != "script" and not str(p["name"]).begins_with("metadata/"):
					k["d"][p["name"]] = deger(m.get(p["name"]))
			if o.isik != null:
				var c: Variant = o.isik.kod(m)
				if c is String:
					k["kod"] = kod_no(c)
		if m.next_pass != null:
			k["sonraki"] = malz_no(m.next_pass)
		yaz("malz", no, k)
		return no

	func ag_no(m: Mesh) -> int:
		if m == null:
			return -1
		var id := m.get_instance_id()
		if ag.has(id):
			return ag[id]
		var no := ag.size()
		ag[id] = no
		tut.append(m)
		var yz := []
		for si in m.get_surface_count():
			var a := m.surface_get_arrays(si)
			var tur := (m as ArrayMesh).surface_get_primitive_type(si) if m is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
			if a.size() > Mesh.ARRAY_INDEX:
				a[Mesh.ARRAY_BONES] = null
				a[Mesh.ARRAY_WEIGHTS] = null
				a[Mesh.ARRAY_TANGENT] = null
			var uc := 0
			if a.size() > Mesh.ARRAY_INDEX and a[Mesh.ARRAY_INDEX] is PackedInt32Array and (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
				uc = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			elif a.size() > 0 and a[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				uc = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			yz.append({"dizi": a, "tur": tur, "ucgen": uc})
			say["ucgen"] += uc
		yaz("ag", no, {"yol": m.resource_path, "sinif": m.get_class(), "ad": m.resource_name, "yuz": yz})
		o.at()
		return no

	## Bir görünen düğüm. atla: kişi, sürü, parçacık: yalnız adı yazılır
	func dugum(n: Node3D, etiket := "") -> void:
		goren[n.get_instance_id()] = true
		var k := {"yol": str(n.get_path()), "sinif": n.get_class(), "xf": n.global_transform, "betik": o.zincir(n), "etiket": etiket}
		var atla: bool = o.atlanir(n) or not (n is MeshInstance3D or n is MultiMeshInstance3D) or n is SoftBody3D
		if n is GeometryInstance3D:
			var g := n as GeometryInstance3D
			k["golge"] = g.cast_shadow
			k["menzil"] = [g.visibility_range_begin, g.visibility_range_end, g.visibility_range_begin_margin, g.visibility_range_end_margin]
			k["kutu"] = g.global_transform * g.get_aabb()
			k["saydam"] = g.transparency
			k["katman"] = g.layers
		for m in ["gmodel", "gmodel_kat", "catlak", "no_walk", "kutu"]:
			if n.has_meta(m) and not n.get_meta(m) is Object:
				k[m] = n.get_meta(m)
		if not atla:
			var mz := []
			var ust: Material = (n as GeometryInstance3D).material_override
			var ag_: Mesh = null
			if n is MeshInstance3D:
				var mi := n as MeshInstance3D
				ag_ = mi.mesh
				atla = ag_ == null or mi.skin != null
				if not atla:
					for si in ag_.get_surface_count():
						mz.append(mi.get_active_material(si))
			else:
				var mm := (n as MultiMeshInstance3D).multimesh
				ag_ = mm.mesh if mm != null else null
				atla = ag_ == null or mm.instance_count == 0
				if not atla:
					for si in ag_.get_surface_count():
						mz.append(ust if ust != null else ag_.surface_get_material(si))
					k["mm"] = {"bicim": mm.transform_format, "renk": mm.use_colors, "ozel": mm.use_custom_data, "say": mm.instance_count, "gorunen": mm.visible_instance_count, "tampon": mm.buffer}
			for q: Material in mz:      # pişmiş sürü (kemik dokusuyla oynayan) set değildir
				if q is ShaderMaterial and (q as ShaderMaterial).shader != null and "b_kemik" in (q as ShaderMaterial).shader.code:
					atla = true
			if not atla:
				k["malz"] = mz.map(func(q: Material) -> int: return malz_no(q))
				k["ag"] = ag_no(ag_)
				if (n as GeometryInstance3D).material_overlay != null:
					k["ust_malz"] = malz_no((n as GeometryInstance3D).material_overlay)
		k["atla"] = atla
		say["atla" if atla else "dugum"] += 1
		yaz("dugum", say["dugum"] + say["atla"], k)

	func bitir(ad: String) -> void:
		say["ag"] = ag.size()
		say["malz"] = malz.size()
		say["doku"] = doku.size()
		yaz("son", 0, say)
		var b := f.get_position()
		f.close()
		print("PISIR dokum %s %s %.1f MB" % [ad, say, b / 1048576.0])


## Görünen bütün çizim düğümleri
func gorunenler(kok: Node) -> Array:
	return kok.find_children("*", "GeometryInstance3D", true, false).filter(func(n: Node) -> bool: return (n as Node3D).is_visible_in_tree())


## Ortam, güneş, ışıklar, küresel ışık değerleri
func isik_al() -> Dictionary:
	var d := {"isiklar": []}
	var w := kam.get_world_3d()
	var e := w.environment
	if e != null:
		var k := {}
		for p: Dictionary in e.get_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_STORAGE and typeof(e.get(p["name"])) != TYPE_OBJECT:
				k[p["name"]] = e.get(p["name"])
		d["ortam"] = k
		if e.sky and e.sky.sky_material:
			var g := {"sinif": e.sky.sky_material.get_class()}
			for p: Dictionary in e.sky.sky_material.get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_STORAGE and typeof(e.sky.sky_material.get(p["name"])) != TYPE_OBJECT:
					g[p["name"]] = e.sky.sky_material.get(p["name"])
			if e.sky.sky_material is ShaderMaterial:
				g["kod"] = (e.sky.sky_material as ShaderMaterial).shader.code
			d["gok"] = g
	for l: Light3D in agac.root.find_children("*", "Light3D", true, false):
		if not l.is_visible_in_tree() or l.light_energy < 0.01:
			continue
		var k := {"yol": str(l.get_path()), "sinif": l.get_class(), "xf": l.global_transform, "renk": l.light_color, "guc": l.light_energy, "golge": l.shadow_enabled}
		if l is OmniLight3D:
			k["menzil"] = (l as OmniLight3D).omni_range
			k["sonum"] = (l as OmniLight3D).omni_attenuation
		if l is DirectionalLight3D:
			for a in ["shadow_bias", "shadow_normal_bias", "directional_shadow_max_distance", "directional_shadow_mode", "directional_shadow_split_1", "directional_shadow_split_2", "directional_shadow_split_3", "directional_shadow_fade_start", "shadow_opacity", "shadow_blur", "light_angular_distance"]:
				k[a] = l.get(a)
		d["isiklar"].append(k)
	if isik != null and isik.ornek != null and e != null:
		var g2: Array = isik.ornek._gunes(w)
		d["kuresel"] = {}
		for a: Array in isik.kuresel(e, isik.ornek_tur(e), g2, isik.ornek._gk):
			d["kuresel"][a[0]] = a[1]
		d["tur"] = isik.ornek_tur(e)
	return d

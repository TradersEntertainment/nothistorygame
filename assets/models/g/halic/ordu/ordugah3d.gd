extends RefCounted
## IST3D ordugâh yükleyicisi (P11). class_name YOK: const Ordu3D := preload("res://.../ordugah3d.gd")
##   mesh(kind)        çadır. Eski adlar: "koni", "orta_koni", "uzak_koni" …; çeşit "#1", "#2". Birim ölçek ve y = 0,1 zemin kuralı eskisiyle aynı.
##   esya(ad, lod)     ocak, fıçı, sehpa … (metre, taban y = 0)     gemi(ad, lod)   kadırga, kayık … (metre, su çizgisi y = 0, pruva +x)
##   malzeme(ad)       "kumas" (çadır, sancak direği) · "sancak" (dalgalanan) · "esya"
##   isik(gun, gunes)  P5 gun.json satırı + güneş: ortam, pozlama, kandil. Saat değişince bir kez çağrılır.
## MultiMesh: use_colors = true + set_instance_color (bez rengi; ağaç ve ipe işlemez) VE use_custom_data = true: Color(rüzgâr evresi 0–1, içeride kandil 0–1, 0, 0).
## Kademe uzaklığı: yakın < 35 m · orta 35–220 m · uzak ötesi. Dosyalar bu betiğin klasöründedir.
const KUMAS := preload("ist_kumas.gdshader")
const ESYA := preload("ist_esya.gdshader")
static var _ag := {}
static var _mat := {}
static var _gun := {}
static var _yok := {}

static func dizin() -> String: return KUMAS.resource_path.get_base_dir().path_join("")

static func malzeme(ad: String) -> Material:
	if not _mat.has(ad):
		var d := dizin(); var m := ShaderMaterial.new(); m.shader = ESYA if ad == "esya" else KUMAS
		var on := "esya" if ad == "esya" else "kumas"
		m.set_shader_parameter("renk", load(d + on + "_renk.jpg")); m.set_shader_parameter("nrk", load(d + on + "_nrk.webp"))
		if ad == "sancak": m.set_shader_parameter("bayrak", 1.0)
		_mat[ad] = m; _yaz(m)
	return _mat[ad]

static func _yaz(m: ShaderMaterial) -> void:
	for k: String in _gun: m.set_shader_parameter(k, _gun[k])

## gun: P5 gun.json satırı (gok_ust, gok_ufuk, yer_sekme, poz, son, islak). gunes null olabilir.
static func isik(gun: Dictionary, gunes: DirectionalLight3D = null) -> void:
	_gun = {}
	for k: String in ["gok_ust", "gok_ufuk", "yer_sekme"]: var v: Array = gun[k]; _gun[k] = Vector3(v[0], v[1], v[2])
	_gun["poz"] = float(gun.get("poz", 0.92)); _gun["son"] = float(gun.get("son", 1.0)); _gun["islak"] = float(gun.get("islak", 0.0))
	var c := Color(gun.get("gunes_renk", "fff4e0")).srgb_to_linear(); var e := float(gun.get("gunes_enerji", 2.5)); _gun["golgeli"] = 1.0 if gunes == null or gunes.shadow_enabled else 0.0
	var yn := gunes.global_basis.z if gunes != null and gunes.is_inside_tree() else (gunes.basis.z if gunes != null else Basis.from_euler(Vector3(deg_to_rad(float((gun.get("gunes_donus", [-48, 150]) as Array)[0])), deg_to_rad(float((gun.get("gunes_donus", [-48, 150]) as Array)[1])), 0)).z)
	var ys := maxf(yn.y, 0.42); _gun["gunes_yon"] = Vector2(-yn.x, -yn.z) / ys; _gun["golge_m"] = gunes.directional_shadow_max_distance if gunes != null else float(gun.get("golge_m", 45.0))
	var or_ := (_gun["gok_ust"] as Vector3).lerp(_gun["gok_ufuk"], 0.4).dot(Vector3(0.3, 0.6, 0.1)); var gn := (c.r * 0.3 + c.g * 0.6 + c.b * 0.1) * e * maxf(yn.y, 0.0) / PI; _gun["golge_k"] = clampf(1.85 * (1.0 - pow(or_ / maxf(or_ + gn, 1e-4), 0.45)) + 0.10, 0.0, 0.80)
	var u: Vector3 = _gun["gok_ust"]; var f: Vector3 = _gun["gok_ufuk"]; var par := (u + f) * 0.5
	# bezin içeriye verdiği: güneş gören yarı + göğü gören bütün yüz, süzülen renk, birkaç sekme
	var g := Vector3(c.r, c.g, c.b) * (e * 0.45 / PI); _gun["ic_gun"] = (g * 0.5 + par * 0.75) * Vector3(1.0, 0.84, 0.62) * 0.62
	_gun["kandil_k"] = clampf(1.15 - (par.x + par.y + par.z) / 3.0 * 1.6, 0.0, 1.0)
	_gun["gece"] = _gun["kandil_k"]
	for k: String in _mat: _yaz(_mat[k])

static func _ac(dosya: String, mat: String) -> void:
	if _yok.has(dosya): return
	_yok[dosya] = true
	if not ResourceLoader.exists(dizin() + dosya + ".glb"): return
	var ps: PackedScene = load(dizin() + dosya + ".glb"); var s: Node = ps.instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): _ag[String(m.name)] = _coz(m.mesh, malzeme("sancak" if String(m.name).to_lower().contains("sancak") else "su_izi" if String(m.name).contains("_Iz_") else mat))
	s.free()

static func _coz(me: Mesh, mat: Material) -> ArrayMesh:
	var a := me.surface_get_arrays(0); a[Mesh.ARRAY_TANGENT] = null; var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.surface_set_material(0, mat); return m

static func mesh(kind: String) -> Mesh:
	var p := kind.split("#"); var ces := posmod(int(p[1]), 3) if p.size() > 1 else 0; var tur := p[0].trim_prefix("orta_").trim_prefix("uzak_"); var k := "%s_%d" % [p[0], ces]
	if not _ag.has(k): _ac("cadir_" + tur, "kumas")
	return _ag.get(k)

static func _lodlu(ad: String, lod: int, dosya: String, mat: String) -> Mesh:
	var p := ad.split("#"); var k := "%s_%d_k%d" % [p[0], int(p[1]) if p.size() > 1 else 0, clampi(lod, 0, 2)]
	if not _ag.has(k): _ac(dosya, mat)
	if not _ag.has(k) and lod > 0: return _lodlu(ad, lod - 1, dosya, mat)
	return _ag.get(k, _ag.get(k.trim_suffix("_k0") + "_k1"))      # yakın kademesi alınmayan parça
const ESYA_DOSYA := ["ocak", "esya", "sancak", "kopru"]
static func esya(ad: String, lod := 0) -> Mesh:
	for d: String in ESYA_DOSYA:
		var m := _lodlu(ad, lod, d, "kumas" if d == "sancak" else "esya")
		if m != null: return m
	return null
static func gemi(ad: String, lod := 0) -> Mesh: return su_izi(ad.trim_suffix("_Iz")) if ad.ends_with("_Iz") else _lodlu(ad, lod, "gemi", "esya")
## Su izi: gemi("kadirga#1_Iz"), gemi("KopruFici_Iz") … Suyun üstüne serilen köpük ve halka şeridi; malzemesi ("su_izi") takılı gelir. Yalnız yer ve yaw verilir, y = 0; gölge düşürmez.
static func su_izi(ad: String) -> Mesh:
	var p := ad.split("#"); var k := p[0] + "_Iz" + ("#" + p[1] if p.size() > 1 else ""); var m := _lodlu(k, 0, "gemi", "esya"); return m if m != null else _lodlu(k, 0, "kopru", "esya")
## Suya bildirilecek ölçüler (gemi_su.json; gemi.py ve kopru.py ağın su kesitinden yazar): IstGok.cisimler(su, su_ayaklari(...), [su_cismi("kadirga#1", x), …])
static var _su := {}
static func su_olcu(ad: String) -> Dictionary:
	return _su.get(ad if ad.contains("#") else ad + "#0", {})
## x: teknenin dönüşümü. [Vector3 yer, rotation.y, yarı en, yarı boy, üst kenar, çektiği su]; boy ekseni her zaman uzun kenar. Suyla ilgisi yoksa []
static func su_cismi(ad: String, x: Transform3D) -> Array:
	var d := su_olcu(ad); if not d.has("en"): return []
	var s := x.basis.get_scale(); var o := x * Vector3(d["merkez"][0], 0, d["merkez"][1]); var a: float = d["en"] * s.x; var b: float = d["boy"] * s.z; var on := x.basis.z if b >= a else x.basis.x
	return [Vector3(o.x, d.get("alt", 0.0), o.z), atan2(on.x, on.z), minf(a, b), maxf(a, b), d["ust"] * s.y, d["cek"] * s.y]
## Sudaki kazıklar: Vector4(x, z, yarıçap, su üstü boy)
static func su_ayaklari(ad: String, x: Transform3D) -> PackedVector4Array:
	var r := PackedVector4Array(); for a: Array in su_olcu(ad).get("ayak", []): var o := x * Vector3(a[0], 0, a[1]); r.append(Vector4(o.x, o.z, a[2], a[3]))
	return r

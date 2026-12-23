extends RefCounted
## IST3D bitki yükleyicisi (P9). class_name YOK: const Bitki3D := preload("res://.../bitki3d.gd")
##   agac(tur, lod, cesit) → tek yüzeyli ağ (malzemesi takılı, MultiMesh'e hazır; taban y = 0, kök 0,25 m altta)
##   agac_boy(tur, lod, boy, cesit) → toplam boyu `boy` metre olan ağ · mat() → bütün bitkilerin TEK malzemesi
##   isik(gun_satiri) → gun.json satırındaki gok_ust / gok_ufuk / yer_sekme / yangin / islak değerlerini malzemeye yazar
##   dunya(harita, xf) → SARTNAME §4 kapanma haritası (verilmezse 1 sayılır)
## MultiMesh: use_custom_data = true (INSTANCE_CUSTOM.x = ton 0,01–1; 0 = verilmedi = nötr) VE use_colors = true + set_instance_color(i, Color.WHITE): yalnız özel veri açılırsa Compatibility COLOR'ı 0 ile çarpar, ağaç kapkara olur (ölçüldü).
## Kademe: 0 ≤ 25 m · 1 ≤ 90 m · 2 ötesi. Otlarda yalnız 0 ve 1 var.
##   Kademe 2'nin tacı pişmiş görünümdür (yakın ağaçtan 8 yatay + yukarıdan 4 yön): 32 üçgenlik kubbe köşe gölgelendiricisinde kameraya döner, ışığı gerçek zamanlı alır. Örnek dönüşümü yalnız Y ekseninde dönme + eşit ölçek içermeli (devrik ağaçta 0 ya da 1 kullanın).
## İçe aktarma: iki doku mip'li ve GPU sıkıştırmalı girmeli (yanlarındaki .import dosyaları bunu taşır; projede başka ayar varsa mipmaps/generate = true yapın, yoksa uzakta titrer).
## Dosyalar bu betiğin klasöründe durur (tur.glb, bitki_renk.jpg, bitki_nrm.webp, ist_bitki.gdshader).
const CESIT := {"servi": 2, "cinar": 2, "erguvan": 2, "kutuk": 3, "fistik_cami": 2, "zeytin": 2, "incir": 2, "dut": 2, "ihlamur": 2, "nar": 2, "ayva": 2, "badem": 2, "erik": 2, "kiraz": 2, "defne": 2, "cali": 2,
	"defne_cali": 2, "katirtirnagi": 2, "asma": 2, "sarmasik": 2, "kapari": 2,
	"ot_a": 1, "ot_b": 1, "ot_c": 1, "ot_d": 1, "gelincik": 1, "papatya": 1, "balliba": 1, "ot_kuru": 1, "sur_dibi": 2}
## Eski adlar → kit türü (bitki_kit.gd ile aynı) + çalı türleri
const ESLEME := {"cypress": "servi", "selvi": "servi", "plane": "cinar", "olive": "zeytin", "fig": "incir", "pine": "fistik_cami", "cam": "fistik_cami", "meyve": "badem", "bush": "cali", "laurel": "defne", "bogurtlen": "cali", "asma_cardak": "asma"}
const OTLAR := ["ot_a", "ot_b", "ot_c", "ot_d", "gelincik", "papatya", "balliba", "ot_kuru", "sur_dibi"]
const GOLGE := preload("ist_bitki.gdshader")
static var _ag := {}
static var _mat: ShaderMaterial

static func dizin() -> String: return GOLGE.resource_path.get_base_dir().path_join("")

static func tur_ad(tur: String) -> String: return tur if CESIT.has(tur) else String(ESLEME.get(tur, "dut"))

static func mat() -> ShaderMaterial:
	if _mat == null:
		var d := dizin(); _mat = ShaderMaterial.new(); _mat.shader = GOLGE; _mat.set_shader_parameter("bitki_renk", load(d + "bitki_renk.jpg")); _mat.set_shader_parameter("bitki_nrm", load(d + "bitki_nrm.webp"))
	return _mat

static func isik(g: Dictionary) -> void:
	for a: String in ["gok_ust", "gok_ufuk", "yer_sekme", "yangin"]: var v: Array = g.get(a, [0, 0, 0]); mat().set_shader_parameter(a, Vector3(v[0], v[1], v[2]))
	mat().set_shader_parameter("islak", float(g.get("islak", 0.0))); mat().set_shader_parameter("poz", float(g.get("poz", 0.92))); mat().set_shader_parameter("son", float(g.get("son", 1.0)))   # KARAR 1–2: poz = Environment.tonemap_exposure · son = 1 glow ya da adjustment açık (oyun), 0 düz Environment
	var u: Array = g.get("gok_ust", [1, 1, 1]); mat().set_shader_parameter("doy", clampf(0.52 + 1.6 * (u[0] * .3 + u[1] * .59 + u[2] * .11), 0.0, 1.0))

static func dunya(harita: Texture2D, xf: Projection) -> void: mat().set_shader_parameter("ist_dunya", harita); mat().set_shader_parameter("ist_dunya_xf", xf)

static func agac(tur: String, lod: int, cesit := 0) -> Mesh:
	tur = tur_ad(tur); cesit = posmod(cesit, int(CESIT[tur])); lod = clampi(lod, 0 if tur in ["servi", "fistik_cami"] else 1, 1 if tur in OTLAR else 2); var k := "%s_%s_k%d" % [tur, "abc"[cesit], lod]
	if not _ag.has(k):
		var ps: PackedScene = load(dizin() + tur + ".glb"); if ps == null: push_error("bitki3d: dosya yok " + tur); return null
		var s: Node = ps.instantiate()
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): _ag[String(m.name)] = _coz(m.mesh, m.transform)
		s.free()
	return _ag.get(k)

static func agac_boy(tur: String, lod: int, boy: float, cesit := 0) -> Mesh:
	tur = tur_ad(tur); var k := "%s|%d|%.1f|%d" % [tur, lod, snappedf(boy, 0.5), cesit]
	if not _ag.has(k): var a := agac(tur, lod, cesit); _ag[k] = _coz(a, Transform3D(Basis.from_scale(Vector3.ONE * maxf(snappedf(boy, 0.5), 0.5) / maxf(0.1, agac(tur, 1, cesit).get_aabb().end.y)), Vector3.ZERO))
	return _ag[k]

## 16 bitlik konumu düğüm ölçeğiyle metreye çevirir; dosyadaki 2 × 16 bitlik sıkışık veriyi SARTNAME §9.2 düzenindeki CUSTOM0'a açar.
## Dosya: u = salınım(7) + 128·titreme(5) + 4096·evre(4) · v = kart normali, sekizyüzlü 8 + 8 bit
static func _coz(me: Mesh, x: Transform3D) -> ArrayMesh:
	var a := me.surface_get_arrays(0); a[Mesh.ARRAY_VERTEX] = x * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	if a[Mesh.ARRAY_TEX_UV2] != null: a[Mesh.ARRAY_TEX_UV2] = Transform2D(0.0, Vector2.ONE * x.basis.get_scale().x, 0.0, Vector2.ZERO) * (a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)   # UV2 de konumla aynı ölçekte
	if not me.has_meta("bitki"):
		var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		for i in range(0, c.size(), 2):
			var u := int(c[i] * 65535.0 + 0.5); var v := int(c[i + 1] * 65535.0 + 0.5)
			c[i] = 30 + 32 * (u & 127) + 4096 * ((((u >> 7) & 31) * 63 + 15) / 31) + 262144 * ((((u >> 12) & 15) * 63 + 7) / 15)
			c[i + 1] = ((v & 255) * 4095 + 127) / 255 + 4096 * ((((v >> 8) & 255) * 4095 + 127) / 255)
		a[Mesh.ARRAY_CUSTOM0] = c
	a[Mesh.ARRAY_TANGENT] = null; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.surface_set_material(0, mat()); m.set_meta("bitki", true)
	if a[Mesh.ARRAY_TEX_UV2] != null: m.custom_aabb = m.get_aabb().grow(_en(a[Mesh.ARRAY_TEX_UV2]))
	return m
static func _en(b: PackedVector2Array) -> float:
	var e := 0.0
	for v in b: e = maxf(e, maxf(absf(v.x), absf(v.y)))
	return e

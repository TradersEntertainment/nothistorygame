extends RefCounted
## PİLELİ BEZ: iki nokta arasında sarkan pileli kumaş levha (perde, çadır duvarı, sancak bezi, raf örtüsü). İki yüzlü, ışığı biraz geçirir.
##   Pileli.kur(host, Vector3(-1, 0, 0), Vector3(1, 0, 0), 0.03, 2.4, "otag_tavan", renk, {"pile": 4.5})      # sol alt, sağ alt, alt ve üst yükseklik, MekanDoku deseni
## Ayarlar: AYAR tablosu. topla > 0: beli bağlı, iki yana toplanmış perde

const AYAR := {
	"pile": 3.0, "derin": 0.05,                  # metre başına pile, pile derinliği (m)
	"karo": 0.0, "dik": 0.0, "u0": 0.0,          # desenin eni (m; 0: dokunun kendi ölçüsü), boydaki tekrarı (0: bir), başlangıcı
	"sark": 0.03, "aski": 3,                     # askılar arasında üst kenarın sarkması (m), askı aralığı sayısı
	"topla": 0.0,
}

static var _mal := {}

static func kur(parent: Node3D, a: Vector3, b: Vector3, y0: float, y1: float, ad: String, ton := Color.WHITE, opts := {}) -> MeshInstance3D:
	var key := "%s|%s" % [ad, ton.to_html()]
	if not _mal.has(key):
		var pm := MekanDoku.mat(ad, ton, true).duplicate() as StandardMaterial3D
		pm.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		pm.backlight_enabled = true
		pm.backlight = Color(0.16, 0.08, 0.05)
		_mal[key] = pm
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var yon := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var dik := Vector3(-yon.z, 0, yon.x)
	var o := AYAR.merged(opts, true)
	var pile: float = o["pile"]
	var derin: float = o["derin"]
	var karo: float = o["karo"] if float(o["karo"]) > 0.0 else float(MekanDoku.KARO.get(ad, 2.0))
	var dk: float = o["dik"]
	var sark: float = o["sark"]
	var aski: int = o["aski"]
	var topla: float = o["topla"]
	var u0: float = o["u0"]
	var nx := clampi(int(L * pile * 7.0), 10, 160)
	var ny := 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny + 1:
		var v := float(j) / ny
		for i in nx + 1:
			var t := float(i) / nx
			var x := t * L
			var ust := y1 - sark * absf(sin(t * aski * PI))
			var w := derin * (0.35 + 0.65 * v) * (sin(x * pile * TAU + 0.9 * sin(x * 2.3)) * 0.7 + 0.3 * sin(x * pile * 3.1 + 1.7))
			var k := 1.0 - topla * sin(clampf(v * 1.35, 0.0, 1.0) * PI) * 0.8      # beli bağlı perde
			st.set_uv(Vector2(u0 + x / karo, v * (dk if dk > 0.0 else 1.0)))
			st.add_vertex(Vector3(a.x, 0, a.z) + yon * (x * k) + dik * w + Vector3(0, lerpf(ust, y0 + 0.012 * sin(x * 9.0), v), 0))
	for j in ny:
		for i in nx:
			var p := j * (nx + 1) + i
			for q: int in [p, p + 1, p + nx + 1, p + 1, p + nx + 2, p + nx + 1]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Pile_" + ad
	mi.mesh = st.commit()
	mi.material_override = _mal[key]
	mi.set_meta("mekan_doku", ad)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
	return mi

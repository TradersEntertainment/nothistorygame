extends RefCounted
## Elle boyanmış tabela yazısı (kör oylama 3: "kovboy filmi harfi, bilgisayar yazısı"). Her harf, geniş uçlu kamış kalemle
## çekilmiş fırça vuruşudur: ucun açısı sabit, inen vuruş kalın, çıkan vuruş ince; harfler hafifçe oynar, boya yer yer
## solar. Yazı ağ olarak kurulur (Label3D değil), kelimeler Props.LABEL_EN ile çevrilir.

const Props := preload("res://scripts/level/props.gd")
const UC := 0.62                 # kalem ucunun açısı (rad)
const EN := 0.17                 # ucun genişliği (harf boyu 1)
const INCE := 0.024              # en ince çizginin yarısı

## harf → [genişlik, vuruşlar]; vuruş: [tür, x, y, x, y …]. l: düz, c: yumuşak eğri, z: düz tutulan uç (Z'nin çaprazı)
const HARF := {
	"A": [0.8, [["l", 0.06, 0.0, 0.42, 1.0], ["l", 0.36, 1.0, 0.76, 0.0], ["l", 0.2, 0.33, 0.6, 0.37]]],
	"B": [0.64, [["l", 0.12, 0.0, 0.12, 1.0], ["c", 0.08, 1.0, 0.4, 0.97, 0.5, 0.77, 0.36, 0.57, 0.14, 0.53], ["c", 0.14, 0.53, 0.46, 0.5, 0.58, 0.27, 0.42, 0.04, 0.08, 0.02]]],
	"C": [0.68, [["c", 0.62, 0.84, 0.42, 1.0, 0.16, 0.84, 0.06, 0.5, 0.16, 0.14, 0.42, 0.0, 0.64, 0.14]]],
	"D": [0.76, [["l", 0.12, 0.0, 0.12, 1.0], ["c", 0.06, 1.0, 0.4, 0.96, 0.64, 0.76, 0.68, 0.46, 0.56, 0.16, 0.3, 0.02, 0.06, 0.02]]],
	"E": [0.6, [["l", 0.12, 0.0, 0.12, 1.0], ["l", 0.1, 0.97, 0.54, 0.99], ["l", 0.1, 0.5, 0.46, 0.53], ["l", 0.1, 0.03, 0.56, 0.05]]],
	"F": [0.56, [["l", 0.12, 0.0, 0.12, 1.0], ["l", 0.1, 0.97, 0.54, 0.99], ["l", 0.1, 0.5, 0.46, 0.53]]],
	"G": [0.78, [["c", 0.64, 0.86, 0.42, 1.0, 0.16, 0.84, 0.06, 0.5, 0.16, 0.14, 0.42, 0.0, 0.66, 0.12], ["l", 0.66, 0.46, 0.66, 0.04], ["l", 0.46, 0.45, 0.76, 0.47]]],
	"H": [0.76, [["l", 0.12, 0.0, 0.12, 1.0], ["l", 0.64, 0.0, 0.64, 1.0], ["l", 0.12, 0.49, 0.64, 0.53]]],
	"I": [0.26, [["l", 0.13, 0.0, 0.13, 1.0]]],
	"J": [0.46, [["c", 0.34, 1.0, 0.34, 0.6, 0.32, 0.22, 0.2, 0.01, 0.02, 0.06]]],
	"K": [0.7, [["l", 0.12, 0.0, 0.12, 1.0], ["l", 0.16, 0.46, 0.6, 1.0], ["l", 0.24, 0.56, 0.66, 0.0]]],
	"L": [0.56, [["l", 0.12, 0.0, 0.12, 1.0], ["l", 0.1, 0.03, 0.54, 0.06]]],
	"M": [0.98, [["l", 0.1, 0.0, 0.18, 1.0], ["l", 0.16, 1.0, 0.48, 0.26], ["l", 0.46, 0.26, 0.8, 1.0], ["l", 0.78, 1.0, 0.86, 0.0]]],
	"N": [0.78, [["l", 0.12, 0.0, 0.12, 1.0], ["l", 0.1, 1.0, 0.66, 0.02], ["l", 0.66, 0.0, 0.66, 1.0]]],
	"O": [0.82, [["c", 0.42, 1.0, 0.15, 0.84, 0.06, 0.5, 0.15, 0.15, 0.42, 0.0, 0.67, 0.15, 0.76, 0.5, 0.67, 0.85, 0.42, 1.0]]],
	"P": [0.6, [["l", 0.12, 0.0, 0.12, 1.0], ["c", 0.06, 1.0, 0.4, 0.97, 0.54, 0.73, 0.4, 0.48, 0.12, 0.43]]],
	"Q": [0.86, [["c", 0.42, 1.0, 0.15, 0.84, 0.06, 0.5, 0.15, 0.15, 0.42, 0.0, 0.67, 0.15, 0.76, 0.5, 0.67, 0.85, 0.42, 1.0], ["l", 0.5, 0.2, 0.84, -0.12]]],
	"R": [0.68, [["l", 0.12, 0.0, 0.12, 1.0], ["c", 0.06, 1.0, 0.4, 0.97, 0.54, 0.74, 0.4, 0.51, 0.12, 0.46], ["l", 0.28, 0.47, 0.66, 0.0]]],
	"S": [0.58, [["c", 0.5, 0.88, 0.3, 1.0, 0.1, 0.86, 0.13, 0.65, 0.32, 0.5, 0.49, 0.34, 0.49, 0.13, 0.28, 0.0, 0.05, 0.1]]],
	"T": [0.7, [["l", 0.02, 0.96, 0.67, 0.99], ["l", 0.35, 0.98, 0.35, 0.0]]],
	"U": [0.76, [["c", 0.12, 1.0, 0.12, 0.66, 0.13, 0.32, 0.22, 0.07, 0.38, 0.0, 0.55, 0.08, 0.63, 0.32, 0.64, 0.66, 0.64, 1.0]]],
	"V": [0.76, [["l", 0.06, 1.0, 0.4, 0.0], ["l", 0.36, 0.0, 0.7, 1.0]]],
	"W": [1.06, [["l", 0.06, 1.0, 0.3, 0.0], ["l", 0.28, 0.0, 0.52, 0.9], ["l", 0.5, 0.9, 0.76, 0.0], ["l", 0.74, 0.0, 0.98, 1.0]]],
	"X": [0.72, [["l", 0.06, 1.0, 0.66, 0.0], ["l", 0.06, 0.0, 0.64, 1.0]]],
	"Y": [0.72, [["l", 0.06, 1.0, 0.36, 0.48], ["l", 0.36, 0.48, 0.66, 1.0], ["l", 0.36, 0.52, 0.36, 0.0]]],
	"Z": [0.7, [["l", 0.06, 0.96, 0.62, 0.98], ["z", 0.58, 0.97, 0.1, 0.04], ["l", 0.06, 0.03, 0.64, 0.05]]],
	"0": [0.68, [["c", 0.34, 1.0, 0.12, 0.84, 0.06, 0.5, 0.12, 0.15, 0.34, 0.0, 0.54, 0.15, 0.61, 0.5, 0.54, 0.85, 0.34, 1.0]]],
	"1": [0.4, [["l", 0.04, 0.8, 0.22, 1.0], ["l", 0.22, 1.0, 0.22, 0.0]]],
	"2": [0.62, [["c", 0.06, 0.8, 0.26, 1.0, 0.48, 0.84, 0.4, 0.5, 0.06, 0.04], ["l", 0.06, 0.03, 0.56, 0.05]]],
	"3": [0.6, [["c", 0.06, 0.9, 0.3, 1.0, 0.47, 0.8, 0.36, 0.6, 0.18, 0.54], ["c", 0.18, 0.54, 0.44, 0.47, 0.52, 0.24, 0.32, 0.01, 0.04, 0.1]]],
	"4": [0.66, [["l", 0.04, 0.34, 0.42, 1.0], ["l", 0.04, 0.33, 0.62, 0.35], ["l", 0.44, 0.66, 0.44, 0.0]]],
	"5": [0.62, [["l", 0.12, 0.97, 0.52, 0.99], ["l", 0.14, 0.98, 0.1, 0.56], ["c", 0.1, 0.56, 0.36, 0.6, 0.54, 0.36, 0.4, 0.06, 0.06, 0.04]]],
	"6": [0.6, [["c", 0.48, 0.98, 0.18, 0.74, 0.06, 0.34, 0.2, 0.03, 0.42, 0.06, 0.5, 0.32, 0.34, 0.54, 0.1, 0.4]]],
	"7": [0.6, [["l", 0.04, 0.96, 0.54, 0.99], ["z", 0.52, 0.98, 0.2, 0.0]]],
	"8": [0.6, [["c", 0.28, 0.53, 0.09, 0.75, 0.28, 1.0, 0.47, 0.76, 0.28, 0.53, 0.05, 0.26, 0.28, 0.0, 0.53, 0.26, 0.28, 0.53]]],
	"9": [0.6, [["c", 0.5, 0.62, 0.3, 0.45, 0.08, 0.62, 0.13, 0.9, 0.34, 1.0, 0.5, 0.78, 0.46, 0.38, 0.2, 0.0]]],
	# Yön: ok işareti 1453'te yok; el yazmalarındaki gibi parmağıyla gösteren el (üçüncü değer: ince kalem)
	"↑": [1.0, [["l", 0.84, -0.051, 0.16, -0.051], ["l", 0.82, 0.067, 0.2, 0.067], ["c", 0.22, 0.067, 0.14, 0.253, 0.24, 0.449, 0.3, 0.586, 0.3, 0.831, 0.32, 1.037, 0.39, 1.115, 0.46, 1.037, 0.45, 0.831, 0.46, 0.606], ["c", 0.26, 0.39, 0.38, 0.468, 0.4, 0.625, 0.33, 0.684], ["c", 0.46, 0.606, 0.5, 0.704, 0.59, 0.684, 0.59, 0.547], ["c", 0.59, 0.566, 0.63, 0.645, 0.71, 0.625, 0.71, 0.488], ["c", 0.71, 0.508, 0.75, 0.566, 0.82, 0.537, 0.83, 0.39, 0.86, 0.214, 0.78, 0.067]], 0.075],
	"→": [1.29, [["l", 0.05, 0.16, 0.05, 0.84], ["l", 0.17, 0.18, 0.17, 0.8], ["c", 0.17, 0.78, 0.36, 0.86, 0.56, 0.76, 0.7, 0.7, 0.95, 0.7, 1.16, 0.68, 1.24, 0.61, 1.16, 0.54, 0.95, 0.55, 0.72, 0.54], ["c", 0.5, 0.74, 0.58, 0.62, 0.74, 0.6, 0.8, 0.67], ["c", 0.72, 0.54, 0.82, 0.5, 0.8, 0.41, 0.66, 0.41], ["c", 0.68, 0.41, 0.76, 0.37, 0.74, 0.29, 0.6, 0.29], ["c", 0.62, 0.29, 0.68, 0.25, 0.65, 0.18, 0.5, 0.17, 0.32, 0.14, 0.17, 0.22]], 0.075],
	"←": [1.29, [["l", 1.24, 0.16, 1.24, 0.84], ["l", 1.12, 0.18, 1.12, 0.8], ["c", 1.12, 0.78, 0.93, 0.86, 0.73, 0.76, 0.59, 0.7, 0.34, 0.7, 0.13, 0.68, 0.05, 0.61, 0.13, 0.54, 0.34, 0.55, 0.57, 0.54], ["c", 0.79, 0.74, 0.71, 0.62, 0.55, 0.6, 0.49, 0.67], ["c", 0.57, 0.54, 0.47, 0.5, 0.49, 0.41, 0.63, 0.41], ["c", 0.61, 0.41, 0.53, 0.37, 0.55, 0.29, 0.69, 0.29], ["c", 0.67, 0.29, 0.61, 0.25, 0.64, 0.18, 0.79, 0.17, 0.97, 0.14, 1.12, 0.22]], 0.075],
	# Yunan büyük harfleri (Latin'le aynı olanlar YUNAN'da)
	"Γ": [0.56, [["l", 0.12, 0.0, 0.12, 1.0], ["l", 0.1, 0.97, 0.54, 0.99]]],
	"Δ": [0.84, [["l", 0.06, 0.03, 0.42, 1.0], ["l", 0.38, 1.0, 0.78, 0.03], ["l", 0.06, 0.03, 0.78, 0.05]]],
	"Θ": [0.82, [["c", 0.42, 1.0, 0.15, 0.84, 0.06, 0.5, 0.15, 0.15, 0.42, 0.0, 0.67, 0.15, 0.76, 0.5, 0.67, 0.85, 0.42, 1.0], ["l", 0.22, 0.49, 0.6, 0.52]]],
	"Λ": [0.8, [["l", 0.06, 0.0, 0.42, 1.0], ["l", 0.36, 1.0, 0.76, 0.0]]],
	"Ξ": [0.64, [["l", 0.06, 0.96, 0.58, 0.98], ["l", 0.12, 0.5, 0.5, 0.52], ["l", 0.06, 0.03, 0.6, 0.05]]],
	"Π": [0.78, [["l", 0.12, 0.0, 0.12, 1.0], ["l", 0.66, 0.0, 0.66, 1.0], ["l", 0.04, 0.96, 0.74, 0.99]]],
	"Σ": [0.66, [["l", 0.06, 0.96, 0.58, 0.98], ["l", 0.08, 0.96, 0.38, 0.5], ["l", 0.38, 0.5, 0.08, 0.05], ["l", 0.06, 0.03, 0.62, 0.05]]],
	"Φ": [0.84, [["l", 0.42, 0.0, 0.42, 1.0], ["c", 0.42, 0.8, 0.14, 0.7, 0.07, 0.5, 0.14, 0.3, 0.42, 0.2, 0.7, 0.3, 0.77, 0.5, 0.7, 0.7, 0.42, 0.8]]],
	"Ψ": [0.84, [["l", 0.42, 0.0, 0.42, 1.0], ["c", 0.08, 0.96, 0.1, 0.6, 0.22, 0.38, 0.42, 0.32, 0.62, 0.38, 0.74, 0.6, 0.76, 0.96]]],
	"Ω": [0.86, [["l", 0.04, 0.03, 0.3, 0.04], ["c", 0.3, 0.04, 0.12, 0.3, 0.08, 0.62, 0.2, 0.9, 0.43, 1.0, 0.66, 0.9, 0.78, 0.62, 0.74, 0.3, 0.56, 0.04], ["l", 0.56, 0.04, 0.82, 0.05]]],
	"-": [0.46, [["l", 0.06, 0.47, 0.4, 0.5]]],
}
## Ek işaretler: harf → [taban harf, vuruşlar]
const EK := {
	"Ç": ["C", [["c", 0.42, 0.0, 0.47, -0.12, 0.38, -0.23, 0.25, -0.2]]], "Ş": ["S", [["c", 0.28, 0.0, 0.33, -0.12, 0.24, -0.23, 0.11, -0.2]]],
	"Ğ": ["G", [["c", 0.22, 1.37, 0.32, 1.23, 0.46, 1.23, 0.58, 1.38]]], "İ": ["I", [["n", 0.13, 1.21]]],
	"Î": ["I", [["l", 0.02, 1.14, 0.13, 1.3], ["l", 0.13, 1.3, 0.25, 1.13]]], "Â": ["A", [["l", 0.28, 1.14, 0.4, 1.3], ["l", 0.4, 1.3, 0.53, 1.13]]], "Û": ["U", [["l", 0.26, 1.14, 0.38, 1.3], ["l", 0.38, 1.3, 0.51, 1.13]]],
	"Ϊ": ["I", [["n", 0.03, 1.2], ["n", 0.24, 1.21]]],
	"Ö": ["O", [["n", 0.28, 1.2], ["n", 0.55, 1.21]]], "Ü": ["U", [["n", 0.25, 1.2], ["n", 0.52, 1.21]]],
	"·": ["", [["n", 0.15, 0.48]], 0.3], ":": ["", [["n", 0.13, 0.3], ["n", 0.13, 0.7]], 0.28], ".": ["", [["n", 0.12, 0.05]], 0.24],
}

const YUNAN := {"Α": "A", "Β": "B", "Ε": "E", "Ζ": "Z", "Η": "H", "Ι": "I", "Κ": "K", "Μ": "M", "Ν": "N", "Ο": "O", "Ρ": "P", "Τ": "T", "Υ": "Y", "Χ": "X"}

static var _mat: StandardMaterial3D


static func _al(c: String) -> Array:
	c = YUNAN.get(c, c)
	if HARF.has(c):
		return HARF[c]
	if EK.has(c):
		var e: Array = EK[c]
		var t: Array = HARF.get(e[0], [e[2] if e.size() > 2 else 0.3, []])
		return [t[0], (t[1] as Array) + (e[1] as Array)]
	return []


## Yazının bütün harfleri çizilebiliyor mu (yoksa çağıran eski Label3D'ye döner)
static func yazilir(text: String) -> bool:
	for c in text:
		if c != " " and _al(c).is_empty():
			return false
	return true


## pos: yazının ortası (levhanın yüzünde), en/boy: sığacağı kutu (m). Dönen: ağ (yazılamıyorsa null)
static func yaz(parent: Node3D, text: String, pos: Vector3, en: float, boy: float, renk: Color, rot_deg := Vector3.ZERO, cizgi := Color(0, 0, 0, 0)) -> MeshInstance3D:
	if TranslationServer.get_locale().begins_with("en") and Props.LABEL_EN.has(text):
		text = Props.LABEL_EN[text]
	if text.contains("\n") or not yazilir(text):
		return null
	var rn := RandomNumberGenerator.new()
	rn.seed = hash(text)
	var gen := 0.0
	for c in text:
		gen += 0.36 if c == " " else float(_al(c)[0]) + 0.09
	gen -= 0.09
	# Şapka ve çengel de levhaya sığar (OTAĞ'ın işareti tahtanın üstünde, boşlukta duruyordu): yazının bütün yüksekliği ortalanır
	var alt := 0.0
	var ust := 1.0
	for c in text:
		for v: Array in (_al(c)[1] if c != " " else []):
			for i in range(2, v.size(), 2):
				alt = minf(alt, float(v[i]))
				ust = maxf(ust, float(v[i]))
	var k := minf(minf(boy, en / gen), boy * 1.3 / (ust - alt))
	var orta := (alt + ust) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := -gen * k * 0.5
	for c in text:
		if c == " ":
			x += 0.36 * k
			continue
		var h := _al(c)
		var xf := Transform2D(rn.randf_range(-0.03, 0.03), Vector2(x, (-orta + rn.randf_range(-0.025, 0.025)) * k)).scaled_local(Vector2(k, k * rn.randf_range(0.95, 1.04)))
		for v: Array in h[1]:
			_vurus(st, xf, v, renk, rn, float(h[2]) if h.size() > 2 else EN)
		x += (float(h[0]) + 0.09) * k
	if cizgi.a > 0.0:      # altta ve üstte elle çekilmiş ince kuşak
		var g := en * 0.5 + 0.04
		for s: float in [-1.0, 1.0]:
			var v: Array = ["c"]
			for i in 9:
				v.append_array([lerpf(-g, g, i / 8.0), s * boy * 0.8 + rn.randf_range(-0.004, 0.004)])
			_vurus(st, Transform2D.IDENTITY, v, cizgi, rn, 0.02)
	var mi := MeshInstance3D.new()
	mi.name = "ElYazisi"
	mi.mesh = st.commit()
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_mat.roughness = 1.0
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = _mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


## Props.label gibi çağrılır (yazı boyu ve levha genişliğiyle), ama harfler elle çizilir: 1453 yapılarının yazıtları ve
## tabelaları. Harflerden biri çizilemiyorsa eski yazıya döner.
static func tabela(parent: Node3D, text: String, pos: Vector3, size: int, renk: Color, rot_deg := Vector3.ZERO, max_width := 0.0) -> Node3D:
	var m := yaz(parent, text, pos, (max_width if max_width > 0.0 else 50.0) * 0.94, size * 0.0042, renk, rot_deg)
	return m if m else Props.label(parent, text, pos, size, renk, rot_deg, max_width)


static func _vurus(st: SurfaceTool, xf: Transform2D, v: Array, renk: Color, rn: RandomNumberGenerator, en: float) -> void:
	var p: PackedVector2Array = []
	var uc := UC
	if v[0] == "n":      # nokta: ucun kendisi
		p = [Vector2(v[1] - 0.045, v[2] + 0.06), Vector2(v[1] + 0.045, v[2] - 0.06)]
	else:
		for i in range(1, v.size(), 2):
			p.append(Vector2(v[i], v[i + 1]))
		if v[0] == "z":
			uc = 0.05
	if v[0] == "c":
		var q: PackedVector2Array = []
		var m := p.size()
		var kapali := p[0].distance_to(p[m - 1]) < 0.001
		for i in m - 1:
			var a := p[i - 1] if i > 0 else (p[m - 2] if kapali else p[0] * 2.0 - p[1])
			var d := p[i + 2] if i + 2 < m else (p[1] if kapali else p[m - 1] * 2.0 - p[m - 2])
			for j in 7:
				q.append(p[i].cubic_interpolate(p[i + 1], a, d, j / 7.0))
		q.append(p[m - 1])
		p = q
	else:
		var q2: PackedVector2Array = []
		for j in 6:
			q2.append(p[0].lerp(p[1], j / 5.0))
		p = q2
	var nib := Vector2(cos(uc), sin(uc)) * en * 0.5
	var ton := rn.randf_range(0.0, 0.1)
	var once: Array = []
	var bosluk := rn.randf() * 6.0
	for i in p.size():
		var yon := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var dik := Vector2(-yon.y, yon.x)
		var o := nib * signf(nib.dot(dik))
		if absf(nib.dot(dik)) < INCE * en / EN:
			o = dik * INCE * en / EN
		o *= rn.randf_range(0.94, 1.06)
		var c := renk.darkened(ton + 0.10 * (0.5 + 0.5 * sin(i * 0.9 + bosluk)))      # boya sürüldükçe incelir
		var a := xf * (p[i] + o)
		var b := xf * (p[i] - o)
		var s: Array = [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), c]
		if not once.is_empty():
			for w: Array in [[once[0], once[2]], [s[0], c], [once[1], once[2]], [once[1], once[2]], [s[0], c], [s[1], c]]:
				st.set_color(w[1])
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(w[0])
		once = s

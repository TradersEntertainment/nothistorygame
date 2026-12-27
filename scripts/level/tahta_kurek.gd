extends RefCounted
## Dönemin küreği: düz uzun dişbudak sap, tek parça meşe ağız, ucunda ve yanlarında dövme demir çarık. (Hazır "esya_kurek"
## modeli D saplı çelik bahçe küreğiydi: 19. yüzyıl işi.) Ağız altta, y 0'da; yüzü ±z. class_name YOK: preload ile kullanılır.
## Kur: `kur(host, yer, yaw)` ayakta tek kürek · `dayali(host, yer, yaw)` duvara dayalı kürek + kazma · eldekiler: `give_tool("shovel"/"handspike")`.
## Ayarlar: yaw ve egim (derece), boy (sap uzunluğu, m).

const Mutfak := preload("res://scripts/level/mutfak.gd")

static var _ag: ArrayMesh


static func kur(parent: Node3D, pos: Vector3, yaw := 0.0, egim := Vector3.ZERO, boy := 1.35) -> Node3D:
	var n := Node3D.new()
	n.name = "TahtaKurek"
	n.position = pos
	n.rotation_degrees = egim + Vector3(0, yaw, 0)
	parent.add_child(n)
	Mutfak.direkler(n, [[Vector3(0, 0.27, 0.004), Vector3(0, boy, 0.004), 0.0175]], Color("9a7a52"), 5)
	var mi := MeshInstance3D.new()
	mi.name = "Agiz"
	mi.mesh = _agiz()
	mi.material_override = Mutfak.Boya.erzak_mat()
	mi.set_meta("no_walk", true)
	n.add_child(mi)
	return n


## Duvara ya da yığına dayalı kürek ile kazma: yerel -Z'ye yaslanır (hazır "lagim_kazma_kurek" modelinin küreği D saplı,
## çelik ağızlıydı)
static func dayali(parent: Node3D, pos: Vector3, yaw: float, egim := -8.5) -> Node3D:
	var n := Node3D.new()
	n.name = "KazmaKurek"
	n.position = pos
	n.rotation_degrees.y = yaw
	parent.add_child(n)
	kur(n, Vector3(-0.17, 0, 0), 0.0, Vector3(egim, 0, 2.0), 1.35)
	Mutfak.esya(n, "esya_kazma", Vector3(0.2, 0, 0.02), Vector3.ONE * 1.12, 0.0, {"k": Vector3(0, 1, 0), "ana": "y", "egim": Vector3(egim, 0, -3.0)})
	return n


## Eldeki kürek (Items.tool_model "shovel"): üst el kökte, sap +Z'de, ağız `len` ucunda, oyuğu yukarı bakar
static func elde(t: Node3D, boy: float) -> Node3D:
	var n := kur(t, Vector3(0, 0, boy), 0.0, Vector3(-90, 0, 0), boy + 0.1)
	n.name = "GDeriSilah"
	return n


## Manivela (Items.tool_model "handspike"): kökü elde, düz kalın dişbudak sırık, ucunda yassılan dövme demir çarık
## (hazır model demir D tutamaklıydı: bugünün bahçe küreği sapı gibi)
static func manivela(t: Node3D, boy: float) -> Node3D:
	var n := Node3D.new()
	n.name = "GDeriSilah"
	t.add_child(n)
	Mutfak.direkler(n, [[Vector3(0, 0, -0.12), Vector3(0, 0, boy - 0.1), 0.026]], Color("8f6f49"), 9)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sr := [[boy - 0.2, 0.031, 0.031], [boy - 0.19, 0.0325, 0.0325], [boy - 0.12, 0.031, 0.029], [boy - 0.05, 0.033, 0.018], [boy - 0.01, 0.034, 0.007], [boy, 0.031, 0.0035]]
	for i in sr.size() - 1:
		for j in 12:
			var q: Array = []
			for ij: Array in [[i, j], [i, j + 1], [i + 1, j], [i + 1, j + 1]]:
				var s: Array = sr[ij[0]]
				var a := TAU * float(ij[1]) / 12.0
				q.append(Vector3(cos(a) * float(s[1]), sin(a) * float(s[2]), s[0]))
			var nr: Vector3 = ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0]).normalized()
			var dis: Vector3 = (q[0] as Vector3) + q[3]
			if nr.dot(Vector3(dis.x, dis.y, 0)) < 0.0:
				nr = -nr
			var c := Color("4b4744").lerp(Color("6b5a4c"), 0.4 * fposmod(sin(j * 12.7 + i * 5.1) * 43.7, 1.0))
			for u: Array in [[q[0], q[1], q[2]], [q[1], q[3], q[2]]]:
				var ters: bool = ((u[1] as Vector3) - u[0]).cross((u[2] as Vector3) - u[0]).dot(nr) > 0.0
				for v: Vector3 in ([u[0], u[2], u[1]] if ters else u):
					st.set_color(c)
					st.set_normal(nr)
					st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "Carik"
	mi.mesh = st.commit()
	mi.material_override = Mutfak.Boya.erzak_mat()
	mi.set_meta("no_walk", true)
	n.add_child(mi)
	return n


static func _agiz() -> ArrayMesh:
	if _ag != null:
		return _ag
	# satır: [y, yarı en, yarı kalınlık]
	var sr := [[0.0, 0.088, 0.003], [0.012, 0.098, 0.005], [0.045, 0.102, 0.008], [0.09, 0.103, 0.010], [0.14, 0.102, 0.011], [0.2, 0.1, 0.012], [0.25, 0.097, 0.013],
		[0.275, 0.088, 0.014], [0.292, 0.062, 0.016], [0.31, 0.034, 0.018], [0.35, 0.025, 0.021], [0.41, 0.021, 0.0205]]
	var C := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := func(i: int, j: int, s: float) -> Vector3:
		var u := 2.0 * j / C - 1.0
		var w: float = sr[i][1]
		var t: float = sr[i][2]
		var y: float = sr[i][0]
		if i == 0:
			y += 0.012 * u * u
		var cukur := 0.012 * (1.0 - u * u) * (1.0 - smoothstep(0.24, 0.36, y))      # hafif oyuk
		return Vector3(u * w, y, s * t * sqrt(maxf(0.0, 1.0 - u * u * 0.86)) - cukur + 0.006)
	var uc := func(a: Vector3, b: Vector3, d: Vector3, nr: Vector3, c: Color) -> void:
		for v: Vector3 in ([a, b, d] if (b - a).cross(d - a).dot(nr) < 0.0 else [a, d, b]):
			st.set_color(c)
			st.set_normal(nr)
			st.add_vertex(v)
	for i in sr.size() - 1:
		var yo: float = (float(sr[i][0]) + float(sr[i + 1][0])) * 0.5
		for j in C:
			var u := 2.0 * (j + 0.5) / C - 1.0
			var demir := yo < 0.05 or (yo < 0.18 and absf(u) > 0.75)
			var g := fposmod(sin(j * 12.7 + i * 0.4) * 43.7, 1.0)
			var c := Color("4b4744").lerp(Color("6b5a4c"), 0.35 * g) if demir else Color("8a6a45").lerp(Color("6f5337"), g * 0.7)
			for s: float in [1.0, -1.0]:
				var k := s * (1.18 if demir else 1.0)
				var a: Vector3 = p.call(i, j, k)
				var b: Vector3 = p.call(i, j + 1, k)
				var d: Vector3 = p.call(i + 1, j, k)
				var e: Vector3 = p.call(i + 1, j + 1, k)
				var nr := (b - a).cross(d - a).normalized()
				nr = nr if nr.z * s > 0.0 else -nr
				uc.call(a, b, d, nr, c)
				uc.call(b, e, d, nr, c)
		for sx: int in [0, C]:      # yan kenarlar
			var a: Vector3 = p.call(i, sx, 1.18)
			var b: Vector3 = p.call(i, sx, -1.18)
			var d: Vector3 = p.call(i + 1, sx, 1.18)
			var e: Vector3 = p.call(i + 1, sx, -1.18)
			var nr := Vector3(1 if sx == C else -1, 0, 0)
			var c := Color("4b4744") if yo < 0.18 else Color("7a5c3c")
			uc.call(a, b, d, nr, c)
			uc.call(b, e, d, nr, c)
	_ag = st.commit()
	return _ag

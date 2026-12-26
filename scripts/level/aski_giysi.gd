extends Node3D
## Askılıkta duran giysi (kaftan, palto, üniforma): iki ayaklı dikme, kol sırığı ve üstünde dökümlü kumaş; çarpışması hazır.
## Kurulum: AskiGiysi.kur(host, yer, ayar): yer zemindeki nokta, ön yüzü +z. Renkler ve kesim ayardan. Ayarlar: VARSAYILAN.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Koridor := preload("res://scripts/level/buro_koridor.gd")
const VARSAYILAN := {
	"yaw": 0.0,                                # radyan
	"renk": Color(0.56, 0.05, 0.055),          # kumaş (doğrusal renk: ekranda daha açık görünür)
	"sus": Color(0.68, 0.42, 0.13),            # yaka, ön ve etek şeridi
	"boy": 1.52, "etek": 0.36, "kol": 0.86, "agiz": 0.1,      # kesim: boy, etek eni, kol boyu, kol ağzı (m)
	"aski": 1.86,                              # yakanın yüksekliği (m)
	"agac": Color("5a3a22"),
	"kati": true,
}

static var _mal: ShaderMaterial


static func kur(host: Node, yer: Vector3, a := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/level/aski_giysi.gd") as GDScript).new()
	var ayar := VARSAYILAN.merged(a, true)
	n.name = "AskiGiysi"
	n.position = yer
	n.rotation.y = ayar["yaw"]
	host.add_child(n)
	var h: float = ayar["aski"]
	Mutfak.direkler(n, [[Vector3(-0.42, -0.05, -0.16), Vector3(0, 1.0, 0), 0.026], [Vector3(0.42, -0.05, -0.16), Vector3(0, 1.0, 0), 0.026], [Vector3(0, -0.05, 0.34), Vector3(0, 1.0, 0.0), 0.026],
		[Vector3(0, 0.96, 0), Vector3(0, h + 0.07, 0), 0.028], [Vector3(-0.36, h - 0.08, 0), Vector3(0.36, h - 0.07, 0), 0.02]], ayar["agac"], 17)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Koridor._giysi(st, {"yer": Vector3(0, h, 0), "yaw": 0.0, "renk": ayar["renk"], "sus": ayar["sus"], "boy": ayar["boy"],
		"etek": ayar["etek"], "kol": ayar["kol"], "agiz": ayar["agiz"], "faz": 1.3})
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Giysi"
	mi.mesh = st.commit()
	mi.material_override = _malzeme()
	n.add_child(mi)
	if ayar["kati"]:
		Mutfak.kati(n, Vector3(0.8, h - 0.06, 0.5), Vector3(0, h * 0.5, 0))
	return n


## Kumaş malzemesi arka yüzü 0,35'e karartır; giysi ağının dışı ters sarılı olduğu için renk siyaha dönüyordu
static func _malzeme() -> ShaderMaterial:
	if _mal == null:
		_mal = Koridor._kumas_mal().duplicate() as ShaderMaterial
		var sh := Shader.new()
		sh.code = _mal.shader.code.replace("if (!FRONT_FACING) c *= 0.35;", "")
		_mal.shader = sh
	return _mal

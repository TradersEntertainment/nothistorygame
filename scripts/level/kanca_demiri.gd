extends RefCounted
## Ne yapar: üç kollu dövme demir kanca (sap, halka, kıvrık kollar); elde, yakından bakılacak kadar yuvarlak ve çekiç izli.
## Nasıl kurulur: preload("res://scripts/level/kanca_demiri.gd").kur(dugum, {"olcek": 0.8}) — sap +y yönünde, halka altta (y -0,2).
## Ayarları: AYAR tablosu; verilmeyen değer tablodan gelir. Ağ bir kez kurulur, bütün kancalar paylaşır.

const Cubuk := preload("res://scripts/level/sea_battle.gd")
const Demir := preload("res://scripts/level/siper.gd")

const AYAR := {
	"olcek": 1.0,
	"renk": Color(0.5, 0.49, 0.52),      # dokunun üstüne çarpılır: isli demir
	"doku": 9.0,                         # çekiç izinin sıklığı
	"metal": 0.4,                        # göğe değil duvara bakan yüzü kapkara kalmasın
	"kenar": 0.3,                        # koyu zeminin önünde kenarı seçilsin
}
const SAP := [Vector3(0, -0.17, 0), Vector3(0, 0.0, 0), Vector3(0, 0.2, 0)]
const KOL := [Vector2(0, 0.17), Vector2(0.03, 0.235), Vector2(0.09, 0.265), Vector2(0.15, 0.235), Vector2(0.178, 0.165), Vector2(0.172, 0.09), Vector2(0.155, 0.045)]      # (dışa, yukarı)
const KOL_SAYI := 3
const ARA := 4        # kolun iki noktası arası kaç parça
const KOSE := 10

static var _ag: ArrayMesh
static var _mat := {}


static func kur(ust: Node3D, ayar := {}) -> MeshInstance3D:
	var a := AYAR.duplicate()
	a.merge(ayar, true)
	var m := MeshInstance3D.new()
	m.name = "Kanca"
	m.mesh = _ag_ver()
	m.material_override = _mat_ver(a)
	m.scale = Vector3.ONE * float(a["olcek"])
	ust.add_child(m)
	return m


static func _ag_ver() -> ArrayMesh:
	if _ag != null:
		return _ag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Cubuk._cubuk(st, SAP, 0.021, 0.026, KOSE)
	var hal: Array = []
	for i in 19:
		var q := TAU * i / 18.0
		hal.append(Vector3(cos(q) * 0.036, -0.2 + sin(q) * 0.036, 0))
	Cubuk._cubuk(st, hal, 0.01, 0.01, KOSE)
	for k in KOL_SAYI:
		var d := Vector3(cos(TAU * k / KOL_SAYI), 0, sin(TAU * k / KOL_SAYI))
		var yol: Array = []
		for i in KOL.size() - 1:
			for j in ARA:
				var p: Vector2 = (KOL[i] as Vector2).cubic_interpolate(KOL[i + 1], KOL[maxi(i - 1, 0)], KOL[mini(i + 2, KOL.size() - 1)], j / float(ARA))
				yol.append(d * p.x + Vector3(0, p.y, 0))
		var son: Vector2 = KOL[-1]
		yol.append(d * son.x + Vector3(0, son.y, 0))
		Cubuk._cubuk(st, yol, 0.021, 0.004, KOSE)
	st.generate_normals()
	_ag = st.commit()
	return _ag


static func _mat_ver(a: Dictionary) -> StandardMaterial3D:
	var ad := "%s|%s|%s|%s" % [a["renk"], a["doku"], a["metal"], a["kenar"]]
	if not _mat.has(ad):
		var d: StandardMaterial3D = Demir._dovme_demir().duplicate()
		d.albedo_color = a["renk"]
		d.uv1_scale = Vector3.ONE * float(a["doku"])
		d.metallic = float(a["metal"])
		d.rim_enabled = float(a["kenar"]) > 0.0
		d.rim = float(a["kenar"])
		_mat[ad] = d
	return _mat[ad]

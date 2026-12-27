extends RefCounted
## Fener, bayrak ya da kandil dizisinin ipi ve direkleri: asılı şeyler havada durmasın. Noktalar arasında kendir ip hafifçe sarkar,
## birkaç noktada bir yontma direk dikilir (ayağı zemine oturur, çarpışması hazır).
## Kur: preload("res://scripts/level/fener_dizisi.gd").kur(self, noktalar (dünya, ipin geçtiği yer), {…}); kapalı halka için "halka": true.
## Ayarlar: AYAR tablosu.

const AYAR := {
	"halka": false,              # son nokta ilkine bağlanır
	"sarkma": 0.07,              # iki nokta arasında (m)
	"ip_kalin": 0.013,
	"ip_renk": Color("a08a5e"),
	"direk_her": 4,              # kaç noktada bir direk (0: direksiz)
	"direk_ilk": 2,
	"direk_yatik": 0.75,         # direğin ayağı bu kadar dışarıda (merkez verilirse merkezden, yoksa dik)
	"merkez": Vector3.INF,
	"direk_renk": Color("b08a5e"),
	"direk_kalin": 0.06,
	"zemin": Callable(),         # (x, z) -> y; verilmezse ışınla bulunur (level/yer_sor.gd)
	"tohum": 25,
}


static func kur(host: Node3D, noktalar: Array, ayar_ := {}) -> void:
	var a := AYAR.duplicate()
	a.merge(ayar_, true)
	var n := noktalar.size()
	var parca: Array = []
	var direk: Array = []
	for k in n:
		var p: Vector3 = noktalar[k]
		if k < n - 1 or bool(a["halka"]):
			var q: Vector3 = noktalar[(k + 1) % n]
			var orta := (p + q) * 0.5 - Vector3(0, float(a["sarkma"]), 0)
			for uc: Array in [[p, orta], [orta, q]]:
				var yon: Vector3 = (uc[1] as Vector3) - (uc[0] as Vector3)
				if yon.length() < 0.01:
					continue
				var by := yon.normalized()
				var bx := by.cross(Vector3.UP if absf(by.y) < 0.95 else Vector3.RIGHT).normalized()
				parca.append(Transform3D(Basis(bx, yon, bx.cross(by)), ((uc[0] as Vector3) + (uc[1] as Vector3)) * 0.5))
		var her := int(a["direk_her"])
		if her > 0 and k % her == int(a["direk_ilk"]) % her:
			var dis := Vector3.ZERO
			if a["merkez"] != Vector3.INF:
				dis = p - (a["merkez"] as Vector3)
				dis.y = 0.0
				dis = dis.normalized()
			var ayak := _yere(host, p + dis * float(a["direk_yatik"]), a["zemin"])
			var bas := p + dis * 0.05 + Vector3(0, 0.12, 0)
			direk.append([ayak + Vector3(0, -0.2, 0), bas, float(a["direk_kalin"])])
			var kati := Props.cyl(host, 0.07, 2.2, ayak.lerp(bas, 0.23), Color("6a4a30"), Vector3.ZERO, 5)
			Props.make_solid(kati)
			kati.visible = false
	var ip := CylinderMesh.new()
	ip.top_radius = float(a["ip_kalin"])
	ip.bottom_radius = float(a["ip_kalin"])
	ip.height = 1.0
	ip.radial_segments = 5
	Scenery.scatter(host, ip, parca, [], Props.mat(a["ip_renk"])).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not direk.is_empty():
		load("res://scripts/level/mutfak.gd").direkler(host, direk, a["direk_renk"], int(a["tohum"]))


const YerSor := preload("res://scripts/level/yer_sor.gd")
static func _yere(host: Node3D, p: Vector3, zemin: Callable) -> Vector3:
	var f := YerSor.bic(zemin)
	if f.is_valid():
		return Vector3(p.x, f.call(p.x, p.z), p.z)
	var hit := host.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 30, 0)))
	return hit["position"] if not hit.is_empty() else p - Vector3(0, 4, 0)

extends RefCounted
# ozel_* parçalarını tek tek kurar (yalnız çalışma kopyasında)
const M := preload("res://scripts/world/ist/semt/ozel_mese.gd")
static func kur(n: Node3D, dosya: String, ad: String) -> void:
	var lod := 0
	if ad.ends_with("@1"):
		lod = 1
		ad = ad.trim_suffix("@1")
	var o := M.Orgu.new(7)
	var s = load("res://scripts/world/ist/semt/ozel_%s.gd" % dosya)
	match dosya + ":" + ad:
		"mese:kaideb": M.kaide_buyuk(o, lod)
		"mese:yigin": M.yigin(o, lod, 1.6, 1.2, 0.9)
		"mese:devrik0": M.devrik(o, lod, 0)
		"mese:devrik1": M.devrik(o, lod, 1)
		"hipodrom:koltuk0": s.koltuk(o, lod, 0)
		"hipodrom:koltuk2": s.koltuk(o, lod, 2)
		"hipodrom:koltuk3": s.koltuk(o, lod, 3)
		"hipodrom:kapi": s.kapi_goz(o, lod)
		"mese:araba":
			M._araba(o, lod, 1)
		"tauri:dyatik":
			o.xf = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(5.2, 0.7, 0))
			s.damla(o, lod, 0.75, 5.2, true)
		"tauri:danit": s.anit(o, lod, 7.8, true)
		_: s.call(ad, o, lod)
	var mi := MeshInstance3D.new()
	mi.mesh = o.ag(M.mat())
	n.add_child(mi)

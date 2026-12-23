extends Node
## İçine girilen eski yapı ile kapalı kütle olan kit parçası arasında uzaklık değiştiricisi (S3).
## Yakında (sinir) ya da kapı ağzında ve içeride (ic) eski çizim (kapısı, içi, çarpışması oyundaki gibi), dışarıdan kit parçası görünür. Yalnız layers yazılır:
## visible, çarpışma, akışla gelen kademeler ve eserin kendisi değişmez.
const DUNYA := "yok"                  # düğüm betiği: kanca çağırmaz
var eser := {}                        # IstSehir öğesi (have: kademe düğümleri)
var yeni: Node3D
var merkez := Vector3.ZERO
var yaricap := 0.0
var sinir := 55.0                     # m, en yakın yüzden
var yerel := Transform3D.IDENTITY     # eserin yeri; `ic` bu çerçevededir
var ic: Array = []                    # [AABB]: doluysa uzaklık yerine "kamera bu kutulardan birinde mi" sorulur (kapı ağzı ve yapının içi)
var _t := 0.0
var _uzak := false
var _ilk := true


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.1
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var uzak := true
	if ic.is_empty():
		uzak = cam.global_position.distance_to(merkez) - yaricap > (sinir - 6.0 if _uzak else sinir)
	else:
		var p := yerel.affine_inverse() * cam.global_position
		for b: AABB in ic:
			if (b if _uzak or _ilk else b.grow(0.8)).has_point(p):
				uzak = false
	if uzak != _uzak or _ilk:
		_uzak = uzak
		_ilk = false
		_katman(yeni, uzak)
	for n in eser.get("have", []):           # yeni gelen kademe de son duruma uyar
		if n != null and is_instance_valid(n) and n.get_meta("s3_uzak", false) != uzak:
			n.set_meta("s3_uzak", uzak)
			_katman(n, not uzak)


static func _katman(n: Node, acik: bool) -> void:
	for c: Node in [n] + n.find_children("*", "VisualInstance3D", true, false):
		if c is VisualInstance3D:
			if not c.has_meta("s3_katman"):
				c.set_meta("s3_katman", (c as VisualInstance3D).layers)
			(c as VisualInstance3D).layers = int(c.get_meta("s3_katman")) if acik else 0

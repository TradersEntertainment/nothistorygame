extends RefCounted
## KİŞİ YASSI EŞYAYI SAPINDAN TUTAR (terlik, kitap, tahta, kürek ağzı): eşya, sap noktası yumruğun içine gelecek biçimde bir düğüme
## sarılır; kenarı avuca dayanır, düzü dört parmakla başparmağın arasından dışarı uzanır (ortasından tutulunca parmak tabanı deliyordu).
## Kurulum: var s := SapTutus.sar(esya, [nokta, eksen, yuz]) · SapTutus.tut(kisi, s) · SapTutus.cikar(esya, yeni_ana)
##   nokta, eksen (uç yönü) ve yuz (karşıdakine dönen yüzey) eşyanın kendi uzayında. Sarılı düğüm dirseğe takılır ya da hold_item'a verilir.
## Ayarlar (AYAR): tur (Kavrama.TABLO türü), taraf (1: elbow_r, -1: elbow_l), kayma (tutuşa geçiş, sn). class_name YOK.

const Kavrama := preload("res://scripts/npc/kavrama.gd")
const AYAR := {"tur": "kitap", "taraf": 1, "kayma": 0.35}
const YER := Vector3(0, -0.3, 0.1)       # dirsek uzayında tutuş yeri (Rig.tut_ham ile aynı)
const EGIM := 120.0                      # uzanan, sarkan kolda uç yönünün ön kolla açısı (derece; yumrukta sap 30° öne yatar)
const DILIM := 0.03                      # sapın ölçülen yarı boyu (m)


static func sar(esya: Node3D, sap: Array, ayar := {}) -> Node3D:
	var a := AYAR.merged(ayar, true)
	var uc: Vector3 = (sap[1] as Vector3).normalized()
	var yuz: Vector3 = sap[2]
	yuz = (yuz - uc * yuz.dot(uc)).normalized()
	# Eşyanın [yanı, ucu, yüzü] düğümün [-x, +y, +z] eksenlerine oturur: uç yukarı, yüz öne
	var don := Basis(Vector3.LEFT, Vector3.UP, Vector3.BACK) * Basis(yuz.cross(uc), uc, yuz).transposed()
	var kok: Vector3 = -(don * (sap[0] as Vector3))
	# Kenar avuca, kalınlığın ortası yumruğun ortasına: sap diliminin ölçüsünden
	var kutu := _dilim(esya, Transform3D(don, kok))
	var r: float = Kavrama.TABLO[a.tur]["r"]
	var s := signf(float(a.taraf))
	if kutu.size != Vector3.ZERO:
		kok.x += s * r - (kutu.end.x if s > 0.0 else kutu.position.x)
		kok.z -= kutu.get_center().z
	var d := Node3D.new()
	d.name = "Sap"
	d.set_meta("esya_tur", str(a.tur))
	if esya.get_parent():
		esya.get_parent().remove_child(esya)
	d.add_child(esya)
	esya.transform = Transform3D(don, kok)
	return d


## Sarılı eşyanın dirsek uzayındaki duruşu (el uzanırken, kol sarkarken)
static func dirsekte() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(EGIM)), YER)


## Göğüs hizasında gösterir; eşya durduğu yerden tutuşa kayar
static func tut(kisi: Node3D, sarili: Node3D, ayar := {}) -> void:
	var rg := Handover.rig_of(kisi)
	if rg == null:
		return
	var a := AYAR.merged(ayar, true)
	var once := sarili.global_transform.orthonormalized() if sarili.is_inside_tree() else Transform3D()
	var agacta := sarili.is_inside_tree()
	rg.hold_item(sarili, false, false)
	var kap := sarili.get_parent() as Node3D
	if not agacta or kap == null or not kap.is_inside_tree():
		return
	var bas := kap.global_transform.affine_inverse() * once
	var git := func(k: float) -> void:
		sarili.transform = bas.interpolate_with(Transform3D.IDENTITY, k)
	git.call(0.0)
	sarili.create_tween().tween_method(git, 0.0, 1.0, 0.05 if Stage.fast() else float(a.kayma)).set_trans(Tween.TRANS_SINE)


## Eşyayı elden çıkarır (atılır, bırakılır); boş sarma düğümü elde kalmaz
static func cikar(esya: Node3D, yeni_ana: Node) -> void:
	var d := esya.get_parent()
	esya.reparent(yeni_ana)
	if d != null and d.name.begins_with("Sap") and d.has_meta("esya_tur"):
		d.get_parent().remove_child(d)
		d.queue_free()


## Sap noktasının çevresindeki dilimin, sarma düğümünün uzayındaki kutusu (köşelerden)
static func _dilim(esya: Node3D, x: Transform3D) -> AABB:
	var kutu := AABB()
	var ilk := true
	for m in esya.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := mi.transform
		var u: Node = mi.get_parent()
		while u != esya and u is Node3D:
			xf = (u as Node3D).transform * xf
			u = u.get_parent()
		xf = x * xf
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var p := xf * v
				if absf(p.y) > DILIM:
					continue
				kutu = AABB(p, Vector3.ZERO) if ilk else kutu.expand(p)
				ilk = false
	return kutu

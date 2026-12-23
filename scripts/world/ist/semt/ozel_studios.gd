extends RefCounted
## Studios bazilikası (S3): dışarıdan P12'nin modeli; kapı ağzında ve içeride oyunun içine girilen yapısı (guneybati.gd _b_studios).
## P12'nin modeli kapalı kütledir ve eski dünyanın ölçüsündedir: burada v2'nin apsis duvarı ile avlu duvarına oturtulur.
const SEMT := "Studios"
const PARCA := ["studios"]
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const DEGIS := preload("res://scripts/world/ist/semt/ozel_s3_degis.gd")
## P12 modelinde (z): nefin doğu duvarı ve avlunun batı duvarı
const Z_DOGU := -22.0
const Z_BATI := 33.5


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	if IstSehir.active == null or not is_instance_valid(IstSehir.active):
		return
	for it: Dictionary in IstSehir.active.items:
		if String(it["id"]) != "studios":
			continue
		var k := float(it["k"])
		var dogu := 23.0 * k                                            # guneybati.gd: x1 = x0 + Lb
		var bati := -3.0 * k - maxf(6.0 * k, 3.2) - maxf(19.0 * k, 9.0)     # xa0
		var s := (dogu - bati) / (Z_BATI - Z_DOGU)
		# yerel +x (apsis) = modelin −z'si
		var ic := Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled(Vector3.ONE * s), Vector3(dogu + Z_DOGU * s, 0.0, 0.0))
		var dis := Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
		var n: Node3D = S3.anit(ebeveyn, "studios", dis * ic, 60.0 * s, 250.0)
		var g := DEGIS.new()
		g.eser = it
		g.yeni = n
		g.yerel = dis
		var en := 11.0 * k
		g.ic = [
			AABB(Vector3(bati - 3.5, -4.0, -en - 0.3), Vector3(dogu - bati + 3.8, 40.0, en * 2.0 + 0.6)),           # içi, avlusu ve batı kapısının önü
			AABB(Vector3(-3.0 * k + 26.0 * k * 0.78 - 2.5, -4.0, en), Vector3(5.0, 12.0, 3.0))]                    # yan kapının önü
		ebeveyn.add_child(g)
		print("S3STUDIOS k=%.3f olcek=%.3f yer=%s" % [k, s, n.global_position])
		return
	push_error("S3STUDIOS öğe yok")

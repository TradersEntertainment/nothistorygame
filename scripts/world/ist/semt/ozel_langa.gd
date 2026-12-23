extends RefCounted
## Langa bostanı (S3): dolmuş Eleutherios limanının sebze tarlası. Tarh, kuyu, kulübe, dolap, çit ve ağaçların yeri ve çarpışması
## aynı (marmara_liman.gd build_langa); pembe düz levha yerine P10 toprağı (ozel_ic_veri.gd "langa"), bitki ve yapılar P9/P15/P16.
const SEMT := "Langa bostanı (dolmuş Eleutherios limanı)"
const PARCA := ["bostan_sira20_lahana", "bostan_sira20_marul", "bostan_sirik40", "bostan_ark60_duz", "bostan_kulube", "su_kuyu_a",
	"bag_dalcit30", "servi_a", "incir_a", "nar_a", "ot_d_a", "esya_tas_a", "esya_tas_c"]
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")
const Mokios := preload("res://scripts/world/ist/semt/ozel_mokios.gd")
const LIMAN := preload("res://scripts/world/ist/marmara_liman.gd")
const YAKIN := 24.0


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	if IstSehir.active == null or not is_instance_valid(IstSehir.active):
		return
	for it: Dictionary in IstSehir.active.items:
		if String(it["id"]) == "langa":
			_kur(ebeveyn, it)
			return
	push_error("S3LANGA öğe yok")


static func _kur(ebeveyn: Node3D, it: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var k := float(it["k"])
	var kok := Node3D.new()
	kok.name = "S3_langa"
	kok.transform = Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
	ebeveyn.add_child(kok)
	var d: Dictionary = LIMAN.ld(k)
	var W: float = d["W"]
	var L: float = d["L"]
	var xf := {}
	var koy := func(ad: String, yer: Vector3, aci := 0.0, olcek := Vector3.ONE) -> void:
		if not xf.has(ad):
			xf[ad] = []
		(xf[ad] as Array).append(Transform3D(Basis(Vector3.UP, aci) * Basis.from_scale(olcek), yer))
	# tarhlar (build_langa ile aynı döngü): 6 × 2,4 × 0,25 m
	var bx0 := -W * 0.5 + 15.0
	var nx := int(floor((W * 0.5 - 4.0 - bx0) / 7.6))
	var aralik := (L - 22.0) / 3.0
	var tarh: Array = []
	for r in 4:
		var z := -L * 0.5 + 5.0 + r * aralik
		for i in nx:
			var x := bx0 + 3.0 + i * 7.6
			tarh.append(Vector2(x, z))
			var tur := (r + i) % 3
			for s: float in [-0.58, 0.58]:
				if tur == 2:
					koy.call("bostan_sirik40", Vector3(x, 0.24, z + s), 0.0 if s < 0.0 else PI, Vector3(1.4, 0.82, 0.95))
					continue
				for j in 3:
					koy.call("bostan_sira20_lahana" if tur == 0 else "bostan_sira20_marul", Vector3(x - 1.95 + j * 1.95, 0.215, z + s), PI * ((i + j) % 2), Vector3(0.93, 1.0 + 0.1 * ((r + j) % 2), 1.08))
	for r in 3:                                   # sulama arkı
		for j in 6:
			koy.call("bostan_ark60_duz", Vector3((j - 2.5) * (W - 14.0) / 6.0, -0.06, -L * 0.5 + 5.0 + (r + 0.5) * aralik), PI * (j % 2), Vector3((W - 14.0) / 36.0, 0.8, 0.9))
	for i in 3:
		koy.call("su_kuyu_a", Vector3(-W * 0.5 + 12.0 + i * W * 0.3, 0.0, L * 0.5 - 6.0 - (i % 2) * 3.0), i * 0.7, Vector3.ONE * 0.95)
	for i in 2:
		koy.call("bostan_kulube", Vector3(-W * 0.5 + 6.0 + i * 9.0, 0.0, -L * 0.5 + 3.0), PI, Vector3(1.04, 1.237, 1.0))
	var cn := int((W - 1.0) / 3.0)
	for i in cn:
		koy.call("bag_dalcit30", Vector3(-W * 0.5 + 0.5 + (i + 0.5) * (W - 1.0) / cn, 0.0, L * 0.5 - 0.2), PI * (i % 2), Vector3((W - 1.0) / cn / 3.0, 0.82, 1.0))
	var rng := RandomNumberGenerator.new()        # build_langa'nın ağaç zarı
	rng.seed = 1000 + int(k * 100)
	var dx := W * 0.5 - 8.0
	var dz := -L * 0.25
	for i in 8:
		var tx := rng.randf_range(-W * 0.5 + 3.0, W * 0.5 - 3.0)
		var tz := rng.randf_range(-L * 0.5 + 3.0, L * 0.5 - 4.0)
		if absf(tx - dx) < 6.0 and absf(tz - dz) < 6.0:
			continue
		if i % 3 == 0:
			koy.call("servi_a", Vector3(tx, 0.0, tz), i * 1.1, Vector3(0.8, 0.6, 0.8))
		else:
			koy.call("incir_a" if i % 3 == 1 else "nar_a", Vector3(tx, 0.0, tz), i * 0.9, Vector3.ONE * (0.72 if i % 3 == 1 else 1.05))
	# gölcük: su levhası, taş çevre, kıyı otu
	var gol := Vector3(W * 0.5 - 14.0, 0.0, L * 0.5 - 12.0)
	for i in 26:
		var a := TAU * i / 26.0
		koy.call("esya_tas_a" if i % 2 else "esya_tas_c", gol + Vector3(cos(a) * 7.3, 0.0, sin(a) * 4.3), a * 3.0, Vector3.ONE * (1.1 + 0.5 * absf(sin(i * 2.3))))
		if i % 4 != 0:
			koy.call("ot_d_a", gol + Vector3(cos(a + 0.1) * (7.9 + sin(i * 5.1) * 0.5), 0.0, sin(a + 0.1) * (4.9 + sin(i * 3.7) * 0.4)), i * 1.9, Vector3(1.3, 2.0 + 0.6 * sin(i * 4.0), 1.3))
	for ad: String in xf:
		S3.coklu(kok, ad + "_k0", Kit.ag(ad, 0), xf[ad], [], [], 0.0, YAKIN, true)
		S3.coklu(kok, ad + "_k1", Kit.ag(ad, 1), xf[ad], [], [], YAKIN, 0.0)
	var eski := Node3D.new()                      # dolap çerçevesi, havuzu, kulübe basamağı, gömülü rıhtım: ölçüsü oyunun, yalnız çizim
	eski.name = "Dolap"
	kok.add_child(eski)
	for s: float in [-1.4, 1.4]:
		IstMk.V(eski, Vector3(0.4, 3.6, 0.4), Vector3(dx + s, 0.0, dz), IstMk.WOOD_DK, "wood")
	IstMk.V(eski, Vector3(3.4, 0.35, 0.5), Vector3(dx, 3.6, dz), IstMk.WOOD, "wood")
	IstMk.CYR(eski, 1.5, 0.3, Vector3(dx, 2.0, dz), IstMk.WOOD_LT, Vector3(90, 0, 0), "wood", 14)
	IstMk.CY(eski, 0.9, 0.9, Vector3(dx, 0.0, dz + 3.0), IstMk.STONE, "ashlar", 12)
	IstMk.CY(eski, 0.18, 1.6, Vector3(dx + 4.0, 0.0, dz + 3.0), IstMk.WOOD_DK, "wood", 7)
	IstMk.V(eski, Vector3(0.18, 0.18, 4.0), Vector3(dx + 4.0, 1.4, dz + 3.0), IstMk.WOOD, "wood")
	var n := int(ceil(2.4 / 0.34))                # IstMk.FLIGHT: 8 kasa basamak
	for i in n:
		IstMk.V(eski, Vector3(1.4, 2.4 / n * (i + 1), 0.46), Vector3(-W * 0.5 + 6.0, 0.0, -L * 0.5 + 4.5 + (n - i - 0.5) * 0.46 + 0.02), IstMk.WOOD_LT, "wood")
	for i in 8:
		var a := PI * (0.2 + 0.6 * i / 7.0)
		IstMk.V(eski, Vector3(1.6, 0.35, 0.9), Vector3(-W * 0.5 + 2.0 + cos(a) * 3.0, 0.0, sin(a) * L * 0.45), IstMk.STONE_DK, "ashlar", Vector3(0, rad_to_deg(a), 0))
	IstMk.WATER_PLANE(eski, Vector2(14.0, 8.0), gol + Vector3(0, 0.05, 0))
	S3.isaretle(eski)
	var m: ShaderMaterial = Koy._zemin_mal().duplicate()
	m.shader = Koy._golgeli().shader
	m.set_shader_parameter("cek", 0.0008)
	_tarhlar(kok, m, tarh)
	it["holder"].child_entered_tree.connect(_izle)
	for c in it["holder"].get_children():
		_izle(c)
	print("S3LANGA tarh=%d tur=%d ms=%.1f" % [tarh.size(), xf.size(), (Time.get_ticks_usec() - t0) / 1000.0])


## Eski çizimin tamamı kapanır (katılar durur)
static func _izle(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = 0
	if not n.child_entered_tree.is_connected(_izle):
		n.child_entered_tree.connect(_izle)
	for c in n.get_children():
		_izle(c)


## Tarh kabartısı: üstü katı kutunun üstünde (0,25 m), yanı toprağa iner
static func _tarhlar(kok: Node3D, m: Material, tarh: Array) -> void:
	var V: Array = []
	for c: Vector2 in tarh:
		for j in 4:
			for i in 4:
				var ic := i > 0 and i < 3 and j > 0 and j < 3
				var x: float = [-3.14, -2.96, 2.96, 3.14][i]
				var z: float = [-1.36, -1.16, 1.16, 1.36][j]
				V.append([Vector3(c.x + x, 0.255 if ic else -0.03, c.y + z), Color("5a4632") if ic else Color("6b553c"), Vector2(z / 0.55, 0.02)])
	Mokios._ag(kok, "TarhToprak", m, V, 4, 4, tarh.size())

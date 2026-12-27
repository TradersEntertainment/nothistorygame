extends RefCounted
## Ayasofya'nın güneybatı rampa kulesinin tepesi: rampa çatıdan yarım tur daha döner, alçak korkuluklu seyir düzlüğüne çıkar.
## Kurmak: load("res://scripts/level/kule_tepesi.gd").kur(sehir) — ByzCity'nin "aya" parçası kendisi çağırır; kuleye çıkılan her bölümde var.
## Yer ve yükseklik: aşağıdaki sabitler (şehir parçasının yerelinde); gözcü, ışık, hedef işareti koyan bölüm KULE ve TERAS_Y'yi okur.

const KULE := Vector3(-26.5, 0.0, -69.5)       # kulenin ortası
const TERAS_Y := 20.4                          # düzlüğün yüksekliği
const EKSEDRA := Vector3(-20.5, 16.0, -69.1)   # kulenin içine taşan küçük yarım kubbe


## Rampa kulesinin tepesi. Ayasofya'nın dev payanda kuleleri kubbenin eteğine dek yükselir; oyunda bu kule 19 m'de kesikti,
## çatıya çıkanın önünü alnın duvarı kapatıyordu. Rampa yarım tur daha döner, tepede alçak korkuluklu bir düzlüğe çıkar:
## kubbe kuzeydoğuda bütünüyle görünür, güneyde meydan. Eski çatı kapısı yerinde.
static func kur(sehir: Node3D) -> Node3D:
	var kok := Node3D.new()
	kok.name = "KuleTepesi"
	sehir.add_child(kok)
	var tugla := Color("fff0e6")
	var ic := Color("e8d8c4")
	var tas := Color("bfb29c")
	var duvar := func(boy: Vector3, orta: Vector3, renk: Color, desen: String) -> void:
		var b := Props.solid(kok, boy, KULE + orta, Color.WHITE)
		b.set_meta("no_climb", true)
		Props.set_pattern(b, renk, desen)
	var ust := TERAS_Y + 0.30      # alçak korkuluk: kenarda duran, kubbenin eteğini ve aşağıdaki meydanı görür
	# Güney ve batı yüzleri 19 m'den yukarı; kuzey (çatıya açılan kapılı) ve doğu yüzleri çatıdan yukarı
	duvar.call(Vector3(9.0, ust - 19.0, 0.6), Vector3(0, (ust + 19.0) * 0.5, 4.2), tugla, "brick")
	duvar.call(Vector3(0.6, ust - 19.0, 9.0), Vector3(-4.2, (ust + 19.0) * 0.5, 0), tugla, "brick")
	duvar.call(Vector3(0.6, ust - 16.4, 9.0), Vector3(4.2, (ust + 16.4) * 0.5, 0), tugla, "brick")
	for sx: float in [-1.0, 1.0]:
		duvar.call(Vector3(3.3, ust - 16.4, 0.6), Vector3(sx * 2.85, (ust + 16.4) * 0.5, -4.2), tugla, "brick")
	duvar.call(Vector3(2.4, ust - 19.0, 0.6), Vector3(0, (ust + 19.0) * 0.5, -4.2), tugla, "brick")
	Props.set_pattern(Props.box(kok, Vector3(2.9, 0.28, 0.72), KULE + Vector3(0, 19.05, -4.2), tas), tas, "marble")
	for sx: float in [-1.0, 1.0]:
		Props.set_pattern(Props.box(kok, Vector3(0.24, 2.5, 0.72), KULE + Vector3(sx * 1.24, 17.7, -4.2), tas), tas, "marble")
	# Saçak ve korkuluğun taş başlığı
	for i in 4:
		var bz := Basis(Vector3.UP, i * PI * 0.5)
		Props.set_pattern(Props.box(kok, Vector3(9.36, 0.22, 0.3), KULE + bz * Vector3(0, 0, 4.5) + Vector3(0, TERAS_Y - 0.25, 0), tas, Vector3(0, i * 90.0, 0)), tas, "marble")
		Props.set_pattern(Props.box(kok, Vector3(9.16, 0.12, 0.76), KULE + bz * Vector3(0, 0, 4.2) + Vector3(0, ust + 0.06, 0), tas, Vector3(0, i * 90.0, 0)), tas, "marble")
		# Korkuluktan aşağı atlanmaz
		var g := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(9.0, 2.6, 0.5)
		cs.shape = bs
		g.add_child(cs)
		g.set_meta("no_climb", true)
		g.position = KULE + bz * Vector3(0, 0, 4.25) + Vector3(0, ust + 1.3, 0)
		g.rotation.y = i * PI * 0.5
		kok.add_child(g)
	# Orta ayak yükselir, rampa kuzeyden batıya, güneye yarım tur daha
	duvar.call(Vector3(2.4, TERAS_Y - 0.2 - 16.0, 2.4), Vector3(0, (TERAS_Y - 0.2 + 16.0) * 0.5, 0), ic, "ashlar")
	var adim := 14
	for k in adim:
		var a := PI * (5.0 + float(k) / adim)
		var b := PI * (5.0 + float(k + 1) / adim)
		var y0 := lerpf(ByzCity.ROOF_Y, TERAS_Y, float(k) / adim)
		var y1 := lerpf(ByzCity.ROOF_Y, TERAS_Y, float(k + 1) / adim)
		Props.set_pattern(Props.ramp(kok, KULE + Vector3(sin(a) * 2.6, y0, cos(a) * 2.6), KULE + Vector3(sin(b) * 2.6, y1, cos(b) * 2.6), 1.7, Color.WHITE), ic, "ashlar")
	# Düzlük: rampanın çıktığı güneybatı köşe açık, çevresinde alçak duvar
	for l: Rect2 in [Rect2(-3.9, -3.9, 7.8, 2.9), Rect2(-1.2, -1.0, 5.1, 2.2), Rect2(0.0, 1.2, 3.9, 2.7)]:
		duvar.call(Vector3(l.size.x, 0.2, l.size.y), Vector3(l.get_center().x, TERAS_Y - 0.1, l.get_center().y), ic, "cobble")
	duvar.call(Vector3(2.7, 0.5, 0.22), Vector3(-2.55, TERAS_Y + 0.15, -0.89), ic, "ashlar")
	duvar.call(Vector3(0.22, 0.5, 2.2), Vector3(-1.09, TERAS_Y + 0.15, 0.1), ic, "ashlar")
	duvar.call(Vector3(1.2, 0.5, 0.22), Vector3(-0.6, TERAS_Y + 0.15, 1.09), ic, "ashlar")
	var l := OmniLight3D.new()
	l.position = KULE + Vector3(-2.6, 19.2, 0)
	l.light_color = Color("ffc080")
	l.light_energy = 0.9
	l.omni_range = 5.0
	kok.add_child(l)
	_eksedra_kes(sehir)
	return kok


## Güneybatıdaki küçük yarım kubbe kulenin içine taşıyor: rampadan çıkarken kurşun kabuğun içinden geçiliyordu
static func _eksedra_kes(sehir: Node3D) -> void:
	var ters := sehir.global_transform.affine_inverse()
	for n in sehir.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var yer := ters * mi.global_transform
		if yer.origin.distance_to(EKSEDRA) > 0.05 or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var ar := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, ix.size(), 3):
			var icte := true
			for j in 3:
				icte = icte and (yer * v[ix[i + j]]).x < KULE.x + 4.45
			if not icte:
				for j in 3:
					st.set_normal(nr[ix[i + j]])
					st.add_vertex(v[ix[i + j]])
		mi.mesh = st.commit()

extends RefCounted
## Bölüm 8'in elde taşınan ve makineye takılan eşyası: tel sepet (parçalar içinde görünür), Hikmet'in sahte kartı, yedek
## terlik çifti, parçaların makinedeki yerleri. class_name YOK: preload ile kullanılır.

const Hirdavat := preload("res://scripts/level/hirdavat_model.gd")
const Ofis := preload("res://scripts/level/ofis.gd")

const EN := 0.34          # sepet: en (x), derinlik (z), boy (y)
const DER := 0.24
const BOY := 0.16
const KULP := 0.17        # kulpun boyu
const KULP_UST := 0.278   # iki kulp birleşince tutulan yer (y)

## Parçanın sepetteki yeri: [orta nokta, dönüş (derece), ölçek, modelin kök kayması]
const YER := {
	"capacitor": [Vector3(0.105, 0.095, 0.045), Vector3(0, -90, 6), 1.0, Vector3(-0.13, 0, 0)],
	"antenna": [Vector3(-0.05, 0.225, -0.055), Vector3(10, 12, 62), 0.42, Vector3.ZERO],
	"glass": [Vector3(0.0, 0.125, -0.085), Vector3(0, 90, 0), 0.55, Vector3(0.15, 0.225, 0)],
	"tape": [Vector3(-0.055, 0.095, 0.055), Vector3(72, 0, 14), 0.8, Vector3(0.12, 0.273, 0)],
	"cutter": [Vector3(0.02, 0.165, 0.02), Vector3(0, 14, 24), 0.55, Vector3.ZERO],
	"laminator": [Vector3(0.0, 0.055, 0.0), Vector3(0, -90, 0), 0.62, Vector3.ZERO],
	"raincoat": [Vector3(0.0, 0.115, -0.02), Vector3(0, 0, 0), 1.0, Vector3.ZERO],
}


static func kur() -> Node3D:
	var s := Node3D.new()
	s.name = "TelSepet"
	var o := Ofis.new()
	var tel := Color("c9ced4")
	var hx := EN * 0.5
	var hz := DER * 0.5
	for y: float in [0.004, 0.055, 0.108, BOY]:      # yatay çemberler: üst kenar kalın
		var r := 0.0042 if y > 0.15 else 0.0022
		var d := 0.018 * (1.0 - y / BOY)              # dibe doğru daralır
		var k := [Vector3(-hx + d, y, -hz + d), Vector3(hx - d, y, -hz + d), Vector3(hx - d, y, hz - d), Vector3(-hx + d, y, hz - d)]
		for i in 4:
			o.boru(k[i], k[(i + 1) % 4], r, tel, "parlak", 6)
	for i in 9:      # dikey teller, dipte karşıya geçer
		var t := (i / 8.0 - 0.5) * 2.0
		var x := t * hx
		var xa := t * (hx - 0.018)
		for z: float in [-1.0, 1.0]:
			o.boru(Vector3(x, BOY, z * hz), Vector3(xa, 0.004, z * (hz - 0.018)), 0.0018, tel, "parlak", 5)
		o.boru(Vector3(xa, 0.004, -hz + 0.018), Vector3(xa, 0.004, hz - 0.018), 0.0018, tel, "parlak", 5)
	for i in 6:
		var t := (i / 5.0 - 0.5) * 2.0
		for x: float in [-1.0, 1.0]:
			o.boru(Vector3(x * hx, BOY, t * hz), Vector3(x * (hx - 0.018), 0.004, t * (hz - 0.018)), 0.0018, tel, "parlak", 5)
	o.kur(s)
	for z: float in [-1.0, 1.0]:      # iki katlanır kulp: tel, ortasında kırmızı plastik tutamak
		var p := Node3D.new()
		p.name = "Kulp%d" % (0 if z < 0.0 else 1)
		p.position = Vector3(0, BOY, z * hz)
		s.add_child(p)
		var q := Ofis.new()
		q.boru(Vector3(-0.105, 0, 0), Vector3(-0.060, KULP, 0), 0.0032, tel, "parlak", 7)
		q.boru(Vector3(0.105, 0, 0), Vector3(0.060, KULP, 0), 0.0032, tel, "parlak", 7)
		q.boru(Vector3(-0.060, KULP, 0), Vector3(0.060, KULP, 0), 0.0032, tel, "parlak", 7)
		q.boru(Vector3(-0.050, KULP, 0), Vector3(0.050, KULP, 0), 0.0095, Color("b8342c"), "mat", 10)
		q.kur(p)
	kulp(s, false)
	s.set_meta("tutus_sap", [Vector3(0, KULP_UST, 0), Vector3(1, 0, 0)])      # sol yumruk iki kulbu birden kavrar
	return s


## acik: elde (iki kulp ortada birleşir); değilse tezgâhta yanlara yatar
static func kulp(s: Node3D, acik: bool) -> void:
	for i in 2:
		var p := s.get_node_or_null("Kulp%d" % i) as Node3D
		if p:
			var yon := -1.0 if i == 0 else 1.0
			p.rotation.x = yon * (-asin(clampf(DER * 0.5 / KULP, 0.0, 1.0)) if acik else deg_to_rad(158.0))


## Parçanın sepet içindeki yeri (sepetin yerelinde)
static func yer(id: String) -> Transform3D:
	var y: Array = YER[id]
	var b: Basis = Basis.from_euler((y[1] as Vector3) * (PI / 180.0)) * Basis.IDENTITY.scaled(Vector3.ONE * float(y[2]))
	return Transform3D(b, (y[0] as Vector3) - b * (y[3] as Vector3))


## Parça sepete indi: yağmurluk katlanır (askıdaki boyuyla sepete girmez), öbürleri olduğu gibi durur
static func otur(s: Node3D, id: String, n: Node3D) -> void:
	if id == "raincoat":
		n.queue_free()
		n = _katli_yagmurluk()
		s.add_child(n)
	n.name = "P_" + id
	n.transform = yer(id)


## Parçayı oynatmadan koyar (testte)
static func koy(s: Node3D, id: String) -> void:
	var n := Node3D.new()
	s.add_child(n)
	if id != "raincoat":
		Hirdavat.parca(n, id)
		Hirdavat.fisten_cek(n, 0.0)
		if n.has_meta("sabit"):      # bandın çantası dükkânda kalır
			(n.get_meta("sabit") as Node3D).queue_free()
	otur(s, id, n)


static func parca(s: Node3D, id: String) -> Node3D:
	return s.get_node_or_null("P_" + id) as Node3D


static func _katli_yagmurluk() -> Node3D:
	var n := Node3D.new()
	var o := Ofis.new()
	var g := Hirdavat.YAGMURLUK_RENK
	for k in 5:      # ince muşamba beş kat, her kat biraz kaymış; çıtçıtlı ön şerit ve kapüşon üstte
		o.kutu(Transform3D(Basis(Vector3.UP, 0.03 * (k % 2) - 0.015), Vector3(0.004 * (k % 3), -0.032 + k * 0.015, 0.003 * (k % 2))),
			Vector3(0.285 - k * 0.005, 0.0165, 0.190 - k * 0.004), 0.0080, g.darkened(0.06 * (k % 2)), "parlak")
	o.kutu(Transform3D(Basis(), Vector3(0.0, 0.0375, 0.052)), Vector3(0.040, 0.0040, 0.078), 0.0018, g.lightened(0.10), "parlak")
	for k in 2:
		o.torna(Transform3D(Basis(), Vector3(0.0, 0.0390, 0.034 + k * 0.040)), [[0.0088, 0.0], [0.0088, 0.0022], [0.0060, 0.0040], [0.0, 0.0034]], Color("e8ebee"), 12, "parlak")
	o.torna(Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.62)), Vector3(0, 0.034, -0.040)), [[0.098, 0.0], [0.100, 0.007], [0.092, 0.017], [0.066, 0.025], [0.030, 0.029], [0.0, 0.030]], g.lightened(0.04), 26, "parlak")
	o.torna(Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.30)), Vector3(0, 0.0440, 0.012)), [[0.078, 0.0], [0.076, 0.006], [0.0, 0.008]], g.darkened(0.55), 22, "parlak")
	for t: float in [-1.0, 1.0]:
		o.boru(Vector3(t * 0.066, 0.046, 0.016), Vector3(t * 0.050, 0.040, 0.082), 0.0026, Color("e8ebee"), "parlak", 6)
	o.kur(n)
	return n


# ---------------------------------------------------------------- makineye takılan parçalar (garaj koordinatında)

const SUTUN_SOL := Vector3(-1.38, 0, -1.9)
const SUTUN_SAG := Vector3(1.38, 0, -1.9)
const KONDANSATOR := Vector3(-1.42, 1.15, -1.625)


## Oyuncunun baktığı takma noktası
static func takma_yeri(id: String, g: Garage) -> Vector3:
	match id:
		"capacitor":
			return KONDANSATOR
		"antenna":
			return g.panel_node.transform * Vector3(0, 1.64, -0.17)
		"glass":
			return g.panel_node.transform * g.panel_screen.position
	return Vector3(SUTUN_SAG.x, 1.0, -1.62)


static func takili(id: String, g: Garage) -> Transform3D:
	match id:
		"capacitor":
			var b := Basis(Vector3.UP, -PI * 0.5)      # yazısı odaya bakar
			return Transform3D(b, KONDANSATOR - b * Vector3(-0.13, 0, 0))
		"antenna":
			return g.panel_node.transform * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.6), Vector3(0, 1.70, -0.17))
		"glass":
			var b := Basis(Vector3.UP, PI * 0.5) * Basis.IDENTITY.scaled(Vector3(1.0, 0.48, 0.8))
			var t := g.panel_node.transform * g.panel_screen.transform
			return Transform3D(t.basis * b, t * Vector3(0, 0, 0.012) - t.basis * b * Vector3(0.15, 0.225, 0))
	return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(SUTUN_SAG.x, 1.0, -1.60) - Basis(Vector3.RIGHT, PI * 0.5) * Vector3(0.12, 0.273, 0))


## Parça yerine oturunca: kelepçesi, direği, kablosu, bant sargısı
static func bitir(id: String, g: Garage) -> void:
	var n := Node3D.new()
	n.name = "Takili_" + id
	g.add_child(n)
	var o := Ofis.new()
	var cel := Color("b8bcc2")
	match id:
		"capacitor":
			for y: float in [-0.055, 0.040]:
				o.torna(Transform3D(Basis(), KONDANSATOR + Vector3(0, y, 0)), [[0.0625, 0.0], [0.0665, 0.0], [0.0665, 0.014], [0.0625, 0.014]], cel, 22, "parlak")
				o.kutu(Transform3D(Basis(), KONDANSATOR + Vector3(0, y + 0.007, -0.085)), Vector3(0.030, 0.012, 0.060), 0.003, cel, "parlak")
			for t: float in [-1.0, 1.0]:      # iki kablo bobine gider
				var rk := Color("b8342c") if t < 0.0 else Color("26282c")
				var u := KONDANSATOR + Vector3(t * 0.022, 0.100, 0)
				var a := u + Vector3(t * 0.030, 0.075, -0.010)
				var b := Vector3(SUTUN_SOL.x + t * 0.090, u.y + 0.150, -1.715)
				o.boru(u, a, 0.0045, rk, "mat", 7)
				o.boru(a, b, 0.0045, rk, "mat", 7)
		"antenna":
			var t := g.panel_node.transform
			o.boru(t * Vector3(0, 1.32, -0.17), t * Vector3(0, 1.72, -0.17), 0.011, cel, "parlak", 10)
			o.kutu(t * Transform3D(Basis(), Vector3(0, 1.690, -0.17)), Vector3(0.045, 0.040, 0.045), 0.006, Color("26282c"))
			o.boru(t * Vector3(-0.05, 1.68, -0.17), t * Vector3(-0.10, 1.40, -0.18), 0.004, Color("26282c"), "mat", 6)
		"glass":
			var eski := g.panel_node.get_node_or_null("Catlak")
			if eski:
				eski.queue_free()
			var t := g.panel_node.transform * g.panel_screen.transform
			o.kutu(t * Transform3D(Basis(), Vector3(0, 0, 0.006)), Vector3(0.392, 0.142, 0.004), 0.0015, Color(0.72, 0.92, 0.94, 0.13), "cam")
			for a: float in [-1.0, 1.0]:
				o.kutu(t * Transform3D(Basis(), Vector3(0, a * 0.072, 0.007)), Vector3(0.400, 0.006, 0.007), 0.002, Color("7ac0b0"), "parlak")
				o.kutu(t * Transform3D(Basis(), Vector3(a * 0.198, 0, 0.007)), Vector3(0.006, 0.146, 0.007), 0.002, Color("7ac0b0"), "parlak")
		"tape":      # "Bant... her yere": sütuna çapraz üç tur
			for k: Array in [[0.885, 0.10, 0.4], [0.960, -0.13, 1.7], [1.045, 0.08, 2.9]]:
				var eg := Basis(Vector3(cos(k[2]), 0, sin(k[2])), k[1])
				o.torna(Transform3D(eg, Vector3(SUTUN_SAG.x, k[0], SUTUN_SAG.z)), [[0.216, 0.0], [0.224, 0.002], [0.224, 0.046], [0.216, 0.048]], Color("c98a3a"), 30, "parlak")
			o.kutu(Transform3D(Basis(Vector3.BACK, 0.35), Vector3(SUTUN_SAG.x + 0.06, 1.02, SUTUN_SAG.z + 0.224)), Vector3(0.070, 0.046, 0.002), 0.001, Color("d89a48"), "parlak")
	o.kur(n)


# ---------------------------------------------------------------- sahte kart

## "Ajan H.": laminasyonlu Büro kartı. Fotoğraf Hikmet'in kendi yüzü (gözlüklü, pijamalı), mühür yerine çay bardağı izi
static func kart(foto: Texture2D) -> Node3D:
	var c := Node3D.new()
	var o := Ofis.new()
	o.kutu(Transform3D(), Vector3(0.216, 0.146, 0.0016), 0.0007, Color(0.92, 0.97, 1.0, 0.30), "cam")      # laminasyonun saydam payı
	o.kutu(Transform3D(), Vector3(0.196, 0.126, 0.0024), 0.0010, Color("f3ecda"), "parlak")
	o.kutu(Transform3D(Basis(), Vector3(0, 0.049, 0.0010)), Vector3(0.196, 0.028, 0.0014), 0.0006, Color("2a4a8a"), "parlak")
	# çay bardağı altlığının izi: tam kapanmayan kahverengi halka
	for i in 26:
		var a0 := 0.5 + i * 0.215
		var a1 := a0 + 0.215
		var m := Vector3(0.002, -0.038, 0.0014)
		var r := 0.0205 + 0.0004 * sin(i * 1.7)
		o.boru(m + Vector3(cos(a0), sin(a0), 0) * r, m + Vector3(cos(a1), sin(a1), 0) * r, 0.0007 + 0.0005 * absf(sin(i * 0.9)), Color("9a6a3c"), "mat", 5)
	o.kur(c)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.056, 0.066)
	q.mesh = qm
	q.position = Vector3(0.060, -0.013, 0.0030)      # sağda: kartı sol alt köşesinden tutan el fotoğrafı örtüyordu
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color("9aa4b4") if foto == null else Color(0.86, 0.86, 0.86)
	mt.albedo_texture = foto
	mt.uv1_scale = Vector3(0.84, 1.0, 1.0)
	mt.uv1_offset = Vector3(0.08, 0.0, 0.0)
	q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(q)
	for s: Array in [["ZAMAN BÜROSU", Vector3(0, 0.049, 0.0032), Color("f2ead8"), 0.13], ["AJAN H.", Vector3(-0.034, 0.016, 0.0030), Color("2a2a30"), 0.075],
			["GİRİŞ KARTI", Vector3(-0.034, -0.006, 0.0030), Color("5a5a64"), 0.060]]:
		Props.label(c, s[0], s[1], 32, s[2], Vector3.ZERO, s[3])
	Props.strip_outlines(c)
	return c


# ---------------------------------------------------------------- yedek terlik

## Yan yana duran yedek terlik çifti (burunları -z'ye), tabanı y 0
static func terlik_cifti() -> Node3D:
	var r := Node3D.new()
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		r.add_child(n)
		n.position = Vector3(s * 0.062, 0, 0.012 * s)
		n.rotation.y = -0.07 * s
		Props.box(n, Vector3(0.1, 0.075, 0.27), Vector3(0, 0.0375, 0), Color("8a6440"))
		EsyaModel.k38(n, "esya_terlik", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1)})
	Props.strip_outlines(r)
	return r

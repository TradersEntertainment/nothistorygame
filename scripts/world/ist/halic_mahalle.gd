class_name IstHalicMahalle
extends RefCounted
## Latin mahalleleri (şehir yüzü, sur z=0'da varsayılır; mahalle +z tarafında): Venedik, Pisa+Amalfi, Ceneviz (harap),
## Yahudi/Vigla debbağlar. Her yapı kapalı katı kütle; çatıda durulur; sokaktan çatıya merdiven/sandık yolu vardır.
## Yerel: merkez mahallenin sur önündeki ortası, zemin y=0, +z şehir içi.

const K = preload("res://scripts/world/ist/halic_kit.gd")


## Yardımcı: ev. cx,cz merkez; w (x), d (z), h toplam yükseklik; face: +1 cephe +z'ye, -1 cephe -z'ye.
static func house(p: Node3D, cx: float, cz: float, w: float, d: float, h: float, ci: int, face: float = -1.0, shop := false, stone_all := false) -> Dictionary:
	var pl: Color = K.PLASTER[ci % K.PLASTER.size()]
	var sh: Color = K.SHUTTER[(ci * 3) % K.SHUTTER.size()]
	var gf := minf(3.0, h * 0.45)
	p = K.oturt(p, cx, cz)
	var g := K.blk(p, Vector3(w, gf + K.TEMEL, d), Vector3(cx, (gf - K.TEMEL) * 0.5, cz), Color("e9dcc2"), "ashlar")
	g.name = "EvAlt"
	var up_h := h - gf
	var over := 0.0 if stone_all else 0.5
	var ud := d + over
	var uz := cz + face * over * 0.5
	var u := K.blk(p, Vector3(w, up_h, ud), Vector3(cx, gf + up_h * 0.5, uz), pl, "plaster")
	u.name = "EvUst"
	var fz := cz + face * d * 0.5                 # alt cephe
	var uz_face := uz + face * ud * 0.5           # üst cephe
	# Cumba altı payandalar ve kuşak
	if over > 0.0:
		var nb := maxi(2, int(w / 2.2))
		for i in nb:
			var x := cx - w * 0.5 + (i + 0.5) * w / nb
			Props.box(p, Vector3(0.12, 0.12, 0.8), Vector3(x, gf - 0.2, fz + face * 0.3), Color("5e4e3e"), Vector3(-face * 40, 0, 0))
		Props.box(p, Vector3(w + 0.1, 0.2, 0.18), Vector3(cx, gf + 0.05, uz_face - face * 0.03), Color("5e4e3e"))
	Props.box(p, Vector3(w + 0.1, 0.16, 0.18), Vector3(cx, h - 0.1, uz_face - face * 0.03), Color("a86a4e"))
	# Kapı ve pencereler (cephe z yönüne bakar: dir_z = face)
	var dx := cx + (w * 0.25 if ci % 2 == 0 else -w * 0.25)
	K.door(p, Vector3(dx, 0, fz), face, 1.2, 2.2)
	var cols := maxi(1, int(w / 2.6))
	for i in cols:
		var x2 := cx - w * 0.5 + (i + 0.5) * w / cols
		if absf(x2 - dx) > 1.2:
			K.window(p, Vector3(x2, 1.5, fz + face * 0.0), 0.6, 0.8, sh, face)
		K.window(p, Vector3(x2, gf + up_h * 0.5, uz_face), 0.6, 0.9, sh, face)
	# Yan duvarlarda (x yüzleri) iki kat pencere; arka yüzde kapı ve pencere
	var nz := maxi(1, int(d / 3.0))
	for sx in [-1.0, 1.0]:
		for i in nz:
			var zz := cz - d * 0.5 + (i + 0.5) * d / nz
			Props.box(p, Vector3(0.05, 0.9, 0.6), Vector3(cx + sx * (w * 0.5 + 0.02), 1.6, zz), Color("1d1a18"))
			Props.box(p, Vector3(0.05, 0.08, 0.8), Vector3(cx + sx * (w * 0.5 + 0.03), 2.1, zz), Color("5e4e3e"))
			Props.box(p, Vector3(0.05, 1.0, 0.6), Vector3(cx + sx * (w * 0.5 + 0.02 + (over * 0.0)), gf + up_h * 0.5, zz), Color("1d1a18"))
			Props.box(p, Vector3(0.06, 0.08, 0.8), Vector3(cx + sx * (w * 0.5 + 0.03), gf + up_h * 0.5 + 0.55, zz), Color("5e4e3e"))
	var bz := cz - face * d * 0.5
	K.door(p, Vector3(cx - w * 0.2, 0, bz), -face, 1.1, 2.1)
	for i in maxi(1, int(w / 3.0)):
		K.window(p, Vector3(cx - w * 0.5 + (i + 0.5) * w / maxi(1, int(w / 3.0)), gf + up_h * 0.5, bz - face * 0.25 * 0.0), 0.6, 0.9, sh, -face)
	# Köşe taşları (quoin): zemin kat köşelerinde dönüşümlü iri blok
	var qx: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for i in int(gf / 0.5):
				var wq := 0.5 if i % 2 == 0 else 0.34
				qx.append(Transform3D(Basis.IDENTITY, Vector3(cx + sx * (w * 0.5 - wq * 0.5 + 0.03), 0.25 + i * 0.5, cz + sz * (d * 0.5 + 0.03))))
	K.multi(p, K.box_mesh(Vector3(0.5, 0.46, 0.08)), qx, Color("d8cab0"), "ashlar")
	# Kapı üstü bez sundurma (tente) ve kapı yanında küp/saksı
	var awn_c: Color = K.SHUTTER[(ci + 1) % 4].lightened(0.3)
	Props.box(p, Vector3(1.9, 0.05, 1.0), Vector3(dx, 2.7, fz + face * 0.55), awn_c, Vector3(face * 14, 0, 0))
	for s2 in [-1.0, 1.0]:
		Props.cyl(p, 0.03, 2.7, Vector3(dx + s2 * 0.9, 1.35, fz + face * 1.0), K.TIMBER_D, Vector3.ZERO, 5)
	Props.cyl(p, 0.22, 0.4, Vector3(dx + 1.5, 0.2, fz + face * 0.4), Color("a8703a"), Vector3.ZERO, 8, 0.17)
	Props.ball(p, 0.26, Vector3(dx + 1.5, 0.52, fz + face * 0.4), Color("4f7f33"), Vector3.ONE, 6)
	# Üst katta ahşap balkon (cephede, dar; katı: yürünmez 0,35 m çıkıntı yerine çıkma kirişi)
	if ci % 2 == 1 and w > 8.0:
		Props.box(p, Vector3(w * 0.4, 0.1, 0.4), Vector3(cx, gf + 1.0, uz_face + face * 0.2), K.TIMBER)
		Props.box(p, Vector3(w * 0.4, 0.8, 0.06), Vector3(cx, gf + 1.5, uz_face + face * 0.38), K.TIMBER_D)
	# Çatı
	var rise := minf(2.2, ud * 0.22)
	K.gable_roof(p, cx, h, uz, w + 0.8, ud + 0.8, rise, K.TILE, false, pl)
	# Baca
	Props.box(p, Vector3(0.6, 1.4, 0.6), Vector3(cx + w * 0.3, h + rise + 0.2, uz), Color("8a5a40"))
	Props.box(p, Vector3(0.75, 0.12, 0.75), Vector3(cx + w * 0.3, h + rise + 0.95, uz), Color("a98a70"))
	# Çatı merdiveni: sokak tarafında (cephenin çevresinde) cumbaya kadar çıkan dış merdiven yan duvardan yapılır
	return {"p": p, "roof_y": h, "x": cx, "z_edge": uz + face * (ud * 0.5 + 0.4), "face": face, "w": w, "z": cz, "z_wall": cz + face * d * 0.5}


## Çatıya dış merdiven: cephenin önünden başlayıp çatı saçağına biter. Döner: climbs girdisi.
static func roof_stair(p: Node3D, info: Dictionary, xoff: float) -> Array:
	var face: float = info["face"]
	var h: float = info["roof_y"]
	p = info.get("p", p)                       # merdiven evin zemininde durur
	var n := int(ceil(h / K.STEP_RISE))
	var x: float = info["x"] + xoff
	var ze: float = info["z_edge"] + face * 0.0
	var dir := Vector3(0, 0, -face)
	# Yamaçta merdivenin ayağı evin zemininden alçakta: basamaklar ayağın bastığı toprağa kadar iner
	var y0 := 0.0
	for i in 4:
		n = int(ceil((h - y0) / K.STEP_RISE))
		y0 = minf(0.0, K.zem(p, x, ze + face * 0.34 * n) - K.zem(p, info["x"], info["z"]))
	var base := Vector3(x, y0, ze + face * 0.34 * n)
	K.stair(p, base, dir, h - y0, 1.8, Color("b8a688"))
	# Merdiven başı ile alt cephe arasında kalan dar yarık: çatı seviyesinde dolu sahanlık
	var zw: float = info["z_wall"]
	var gap := absf(ze - zw)
	if gap > 0.05:
		K.blk(p, Vector3(1.8, h, gap), Vector3(x, h * 0.5, (ze + zw) * 0.5), Color("b8a688"), "ashlar")
	# merdiven yanı korkuluğu yok; tepe basamağı saçak köşesinde
	return [base + Vector3(0, 0, face * 0.4), Vector3(x, h, ze - face * 0.3), "merdiven"]


static func _banner(p: Node3D, pos: Vector3, red := true) -> void:
	Props.cyl(p, 0.07, 5.0, pos + Vector3(0, 2.5, 0), Color("3a2a1a"), Vector3.ZERO, 6)
	# TUR-12: ince çift yüzlü, dalgalanan sancak (eski: 4 cm'lik kutu + 6 cm'lik kutu yama)
	preload("res://scripts/world/ist/kumas.gd").bayrak(p, pos + Vector3(0, 4.85, 0), Vector3.RIGHT, 1.85, 1.1, Color("a82a2a") if red else Color("e0b84a"),
		[[0.32, 0.23, 0.7, 0.77, Color("d9b43a") if red else Color("2a2a2a")]], 8)


static func _well(p: Node3D, pos: Vector3) -> void:
	p = K.oturt(p, pos.x, pos.z)
	K.kuyu_bilezigi(p, pos, 0.8, 0.9, Color("b4a384"))
	for s in [-1.0, 1.0]:
		Props.box(p, Vector3(0.12, 1.8, 0.12), pos + Vector3(s * 0.7, 1.8, 0), K.TIMBER_D)
	Props.box(p, Vector3(1.6, 0.12, 0.12), pos + Vector3(0, 2.7, 0), K.TIMBER_D)
	Props.cyl(p, 0.08, 1.5, pos + Vector3(0, 2.5, 0), K.TIMBER, Vector3(0, 0, 90), 6)


## Ambar: taş tabanlı, geniş yük kapılı, çatı kirişli vinç. info döner.
static func warehouse(p: Node3D, cx: float, cz: float, w: float, d: float, h: float, face: float) -> Dictionary:
	p = K.oturt(p, cx, cz)
	var g := K.blk(p, Vector3(w, h + K.TEMEL, d), Vector3(cx, (h - K.TEMEL) * 0.5, cz), Color("c9b89a"), "ashlar")
	g.name = "Ambar"
	var fz := cz + face * d * 0.5
	for i in 2:
		var dx := cx + (-0.25 + 0.5 * i) * w
		Props.box(p, Vector3(3.0, 3.4, 0.08), Vector3(dx, 1.7, fz + face * 0.03), Color("5a3a22"))
		for j in 5:
			Props.box(p, Vector3(3.0, 0.07, 0.1), Vector3(dx, 0.5 + j * 0.65, fz + face * 0.05), K.IRON)
		K.arch_front(p, dx, 0.0, fz + face * 0.02, 3.0, 3.4, Color("b6a583"))
	for yy in [h * 0.62]:
		for i in 4:
			K.window(p, Vector3(cx - w * 0.375 + i * w * 0.25, yy, fz), 0.5, 0.7, K.SHUTTER[i % 4], face)
	K.band(p, cx - w * 0.5, cx + w * 0.5, 2.4, fz + face * 0.02, 0.3)
	var rise := minf(2.4, d * 0.24)
	K.gable_roof(p, cx, h, cz, w + 0.6, d + 0.8, rise, K.TILE, false, Color("c9b89a"), "ashlar", 0.3)
	# Kiriş + makara (yük çekme): çatıdan taşan ahşap kol, katı değil
	var arm_z := fz + face * 1.4
	Props.box(p, Vector3(0.18, 0.18, 2.4), Vector3(cx, h + 0.25, fz + face * 0.7), K.TIMBER_D)
	Props.cyl(p, 0.16, 0.12, Vector3(cx, h + 0.0, arm_z), K.IRON, Vector3(0, 0, 90), 8)
	Props.box(p, Vector3(0.03, 3.0, 0.03), Vector3(cx, h - 1.5, arm_z), Color("c9b68a"))
	return {"roof_y": h, "x": cx, "z_edge": cz + face * (d * 0.5 + 0.4), "face": face, "w": w, "z": cz}


# =========================== VENEDİK ===========================
static func build_venedik(host: Node3D, k: float, lod: int) -> void:
	var root := Node3D.new()
	root.name = "HalicVenedik"
	host.add_child(root)
	var ks := clampf(k, 0.3, 1.0)
	var span := 44.0 + 36.0 * ks            # yarım genişlik
	if lod >= 2:
		K.uzak(root, yapilar_venedik(k))
		return
	var zrow := 30.0
	# Bailo evi: 3 kat, çıkmalı, pazar meydanına bakar (cephe -z)
	var bailo := house(root, -span * 0.55, zrow, 14.0, 12.0, 11.0, 0, -1.0, false, false)
	var br: Node3D = bailo["p"]
	# bailo balkonu (taş korkuluklu), sancak ve aslan levhası
	var bx: float = -span * 0.55
	K.blk(br, Vector3(6.0, 0.3, 1.4), Vector3(bx, 5.6, zrow - 6.0 - 1.1), Color("d8c8a8"), "ashlar")
	Props.box(br, Vector3(6.0, 1.05, 0.15), Vector3(bx, 6.4, zrow - 6.0 - 1.7), Color("d8c8a8"))
	for s in [-1.0, 1.0]:
		Props.cyl(br, 0.15, 1.0, Vector3(bx + s * 2.6, 5.2, zrow - 6.0 - 1.2), Color("b6a583"), Vector3.ZERO, 8)
	Props.box(br, Vector3(1.2, 1.2, 0.1), Vector3(bx, 8.4, zrow - 6.0 - 0.55), Color("a82a2a"))
	Props.box(br, Vector3(0.8, 0.7, 0.12), Vector3(bx, 8.4, zrow - 6.0 - 0.6), Color("d9b43a"))
	_banner(br, Vector3(bx + 5.0, 11.0, zrow), true)
	# Bailo avlusu: bahçe duvarı yok (açık); meydan: kuyu + taş döşeme
	_meydan_dose(root, -span * 0.3, span * 0.15, 6.0, 24.0)
	_well(root, Vector3(-span * 0.07, 0.06, 15.0))
	# San Marco kilisesi: haç planlı, kubbe + çan kulesi
	_san_marco(K.oturt(root, span * 0.5, zrow - 3.0), span * 0.5, zrow - 3.0)
	# Loca: sütunlu açık sundurma, bailo evinin yanında
	var loc := _loca(K.oturt(root, -span * 0.2, 11.0), -span * 0.2, 11.0)
	# Ambarlar (surun arkası, iki sıra)
	var wh1 := warehouse(root, -span * 0.85, 12.0, 22.0, 9.0, 6.4, -1.0)
	var wh2 := warehouse(root, span * 0.1, zrow + 14.0, 24.0, 9.0, 6.4, -1.0)
	# Sandık-fıçı yığınları meydanda, balya
	K.barrel_stack(K.oturt(root, -span * 0.35, 8.0), Vector3(-span * 0.35, 0.06, 8.0), 2, 2, 2)
	K.bale_stack(K.oturt(root, span * 0.05, 8.0), Vector3(span * 0.05, 0.06, 8.0), 2, 2, 2)
	K.crate_steps(K.oturt(root, -span * 0.62, 6.5), Vector3(-span * 0.62, 0.0, 6.5), Vector3(0, 0, 1), 3)
	# Sıra evler (iki yan sokak): Venedikli tüccar evleri
	var cx2 := -span * 0.85
	for i in 3:
		house(root, span * 0.7 + i * 0.0, 14.0 + i * 0.0, 12.0, 8.0, 7.5 + i, i + 1, -1.0)
		break
	house(root, span * 0.85, 22.0, 9.0, 8.0, 8.0, 3, -1.0)
	# Sokak lambaları
	for lx in [-span * 0.3, span * 0.15]:
		K.sokak_mesalesi(K.oturt(root, lx, 6.5), Vector3(lx, 0, 6.5))


## Mahallelerin yapıları [x, z, en, boy, saçak, mahya payı, renk, mahya z boyunca]: uzak katman ve arazi basamakları (teras_<id>)
## bundan kurulur; sayılar build_* içindekilerle aynı olmalı
static func yapilar_venedik(k: float) -> Array:
	var span := 44.0 + 36.0 * clampf(k, 0.3, 1.0)
	var am := Color("c9b89a")
	return [
		[-span * 0.55, 30.0, 14.0, 12.5, 11.0, 2.2, K.PLASTER[0]],
		[span * 0.5, 27.0, 11.0, 20.0, 9.0, 2.4, Color("dccfb0"), true], [span * 0.5, 27.0, 5.2, 5.2, 15.0, 1.6, Color("d3c4a2")],
		[span * 0.5 - 7.5, 19.5, 4.0, 4.0, 21.4, 2.6, Color("d3c4a2")],
		[-span * 0.2, 11.0, 18.0, 6.0, 4.8, 0.0, Color("d8c8a8")],
		[-span * 0.85, 12.0, 22.0, 9.0, 6.4, 2.16, am], [span * 0.1, 44.0, 24.0, 9.0, 6.4, 2.16, am],
		[span * 0.7, 14.0, 12.0, 8.5, 7.5, 1.87, K.PLASTER[1]], [span * 0.85, 22.0, 9.0, 8.5, 8.0, 1.87, K.PLASTER[3]]]


static func yapilar_pisa_amalfi(k: float) -> Array:
	var span := 38.0 + 30.0 * clampf(k, 0.3, 1.0)
	var out: Array = [
		[-span * 0.5, 20.0, 8.0, 14.0, 7.0, 2.0, Color("ece6d6"), true], [-span * 0.5 + 5.6, 15.0, 3.2, 3.2, 12.0, 2.2, Color("d8d2c4")],
		[span * 0.5, 20.0, 8.0, 10.0, 6.4, 0.0, Color("f0e8d8")], [span * 0.5, 20.0, 3.6, 3.6, 9.4, 1.2, Color("c8b050")],
		[-span * 0.2, 28.0, 18.0, 8.0, 6.0, 1.92, Color("c9b89a")]]
	for i in 4:
		var e := _pisa_ev(span, i)
		out.append([e[0], e[1], e[2], 8.5, e[3], 1.87, K.PLASTER[(i + 2) % K.PLASTER.size()]])
	return out


static func yapilar_ceneviz(k: float) -> Array:
	var span := 24.0 + 20.0 * clampf(k, 0.3, 1.0)
	var out: Array = []
	for i in 2:
		var cx := -span * 0.5 + i * span
		var cz := 16.0 + i * 3.0
		out.append([cx, cz + 4.15, 18.0, 0.7, 5.0, 0.0, Color("b0a080")])       # çatısız harabe: dört duvar
		out.append([cx - 8.65, cz, 0.7, 9.0, 3.6, 0.0, Color("a89878")])
		out.append([cx + 8.65, cz, 0.7, 9.0, 4.4, 0.0, Color("a89878")])
		out.append([cx - 5.5, cz - 4.15, 7.0, 0.7, 4.6, 0.0, Color("b0a080")])
	return out


static func yapilar_yahudi(k: float) -> Array:
	var span := 26.0 + 16.0 * clampf(k, 0.3, 1.0)
	return [[-span * 0.7, 20.0, 9.0, 7.5, 6.2, 1.65, K.PLASTER[4]], [span * 0.7, 21.0, 9.0, 7.5, 6.6, 1.65, K.PLASTER[1]],
		[0.0, 22.0, 10.0, 7.5, 6.4, 1.65, K.PLASTER[5]], [span * 0.35, 28.0, 10.0, 8.0, 6.0, 1.6, Color("ece2c8")]]


## Arazi basamakları (yalnız şehir v2; IstSehir._place_v2 okur): [x, z, yarıçap]. Her yapının altı kendi doğal yüksekliğinde düzlenir,
## mahalle yamaca basamak basamak çıkar (eskiden hepsi kıyı düzeyindeydi: kapılar ve zemin katlar toprağın altındaydı)
static func _teras(yapilar: Array) -> Array:
	var out: Array = []
	for y: Array in yapilar:
		if maxf(y[2], y[3]) > 5.5:
			out.append([y[0], y[1], maxf(y[2], y[3]) * 0.5 + 1.2])
	return out


static func teras_halic_venedik(k: float) -> Array:
	return _teras(yapilar_venedik(k))


static func teras_halic_pisa_amalfi(k: float) -> Array:
	return _teras(yapilar_pisa_amalfi(k))


static func teras_halic_ceneviz(k: float) -> Array:
	var span := 24.0 + 20.0 * clampf(k, 0.3, 1.0)
	return [[-span * 0.5, 16.0, 11.0], [span * 0.5, 19.0, 11.0]]


static func teras_halic_yahudi(k: float) -> Array:
	var span := 26.0 + 16.0 * clampf(k, 0.3, 1.0)
	return _teras(yapilar_yahudi(k)) + [[-span * 0.6 + 6.0, 10.1, 9.0], [span * 0.15 + 6.75, 16.0, 9.0]]       # debbağ küvetleri, kurutma yeri


## Taş döşeli meydan: yamaçta 6 m'lik parçalar kendi yerinin zemininde, araları basamak (tek levha yamaca gömülüyordu)
static func _meydan_dose(p: Node3D, x0: float, x1: float, z0: float, z1: float) -> void:
	var nx := maxi(1, roundi((x1 - x0) / 6.0))
	var nz := maxi(1, roundi((z1 - z0) / 6.0))
	if K.oturt(p, (x0 + x1) * 0.5, (z0 + z1) * 0.5) == p:
		nx = 1
		nz = 1
	for i in nx:
		for j in nz:
			var a := lerpf(x0, x1, float(i) / nx)
			var b := lerpf(x0, x1, float(i + 1) / nx)
			var c := lerpf(z0, z1, float(j) / nz)
			var d := lerpf(z0, z1, float(j + 1) / nz)
			var o := p
			if nx * nz > 1:
				# parçanın köşe ve ortasındaki en yüksek zemin: ot taşın üstüne çıkmaz, kenar taşı boşluğu örter
				var y := -INF
				for q: Vector2 in [Vector2(a, c), Vector2(b, c), Vector2(a, d), Vector2(b, d), Vector2((a + b) * 0.5, (c + d) * 0.5)]:
					y = maxf(y, K.zem(p, q.x, q.y))
				o = Node3D.new()
				o.position.y = y
				p.add_child(o)
			K.slab(o, a, b, c, d, -K.TEMEL if nx * nz > 1 else -0.02, 0.06, Color("a89878"), "flagstone").name = "Meydan"


static func _san_marco(root: Node3D, cx: float, cz: float) -> void:
	var col := Color("dccfb0")
	var W := 11.0
	var D := 20.0
	var H := 9.0
	# Nef (z yönünde uzun), apsis doğu ucunda; haç kolları
	var nave := K.blk(root, Vector3(W, H + K.TEMEL, D), Vector3(cx, (H - K.TEMEL) * 0.5, cz), col, "ashlar")
	nave.name = "Nef"
	K.blk(root, Vector3(D - 2.0, H - 1.0, 6.0), Vector3(cx, (H - 1.0) * 0.5, cz), Color("d3c4a2"), "ashlar")   # transept
	for s in [-1.0, 1.0]:
		K.band(root, cx - W * 0.5, cx + W * 0.5, 2.2, cz + s * D * 0.5 - s * 0.0 + s * 0.03, 0.3)
	K.band(root, cx - W * 0.5, cx + W * 0.5, 2.2, cz - D * 0.5 - 0.03, 0.3)
	K.band(root, cx - W * 0.5, cx + W * 0.5, 5.4, cz - D * 0.5 - 0.03, 0.3)
	# Ön cephe (-z): kemerli portal, gül pencere, alınlık
	K.arch_front(root, cx, 0.0, cz - D * 0.5 - 0.04, 2.4, 3.2, Color("b6a583"))
	Props.box(root, Vector3(2.0, 3.0, 0.08), Vector3(cx, 1.5, cz - D * 0.5 - 0.04), Color("5a3a22"))
	Props.cyl(root, 1.0, 0.1, Vector3(cx, 6.2, cz - D * 0.5 - 0.06), Color("b6a583"), Vector3(90, 0, 0), 12)
	Props.cyl(root, 0.7, 0.12, Vector3(cx, 6.2, cz - D * 0.5 - 0.1), Color("5a7aa0"), Vector3(90, 0, 0), 12)
	for s in [-1.0, 1.0]:
		K.window(root, Vector3(cx + s * 3.4, 3.8, cz - D * 0.5 - 0.02), 0.6, 1.4, K.SHUTTER[1], -1.0)
	# Yan cepheler: pencere sıraları
	for s in [-1.0, 1.0]:
		for i in 5:
			Props.box(root, Vector3(0.06, 1.6, 0.6), Vector3(cx + s * (W * 0.5 + 0.03), 4.8, cz - D * 0.5 + 2.5 + i * 3.8), Color("2a3a5a"))
	# Çatı: beşik (nef) + haç kolu
	K.gable_roof(root, cx, H, cz, W + 0.7, D + 0.8, 2.4, Color("a8503a"), true, col, "ashlar", 0.35)
	# Kubbe: kasnak (sekizgen) + kurşun kaplama kubbe + haç. Kasnak çatı sırtının üstünde değil, haç kesişiminde: nef çatısının
	# üstüne oturan tabla (düz katı) taşır.
	var drum_y := H + 2.4 * 0.5
	K.blk(root, Vector3(5.2, 2.4, 5.2), Vector3(cx, H + 2.4 + 0.0, cz), Color("d3c4a2"), "ashlar")  # kasnak taşıyıcı kütle (çatı sırtı üstünde)
	var drum := Props.cyl(root, 2.5, 2.6, Vector3(cx, H + 3.7 + 1.3, cz), Color("d8c8a8"), Vector3.ZERO, 12)
	Props.make_solid(drum, 0.97)
	for a in 8:
		var ang := a * TAU / 8.0
		Props.box(root, Vector3(0.5, 1.2, 0.08), Vector3(cx + sin(ang) * 2.52, H + 5.0, cz + cos(ang) * 2.52), Color("20283a"), Vector3(0, rad_to_deg(ang), 0))
	var dome := Props.ball(root, 2.6, Vector3(cx, H + 7.0, cz), Color("8a919a"), Vector3(1, 0.85, 1), 16)
	Props.make_solid(dome, 0.97)
	for a in 8:
		var ang2 := a * TAU / 8.0
		Props.box(root, Vector3(0.1, 0.06, 2.6), Vector3(cx + sin(ang2) * 1.1, H + 8.4, cz + cos(ang2) * 1.1), Color("6f767e"), Vector3(-25, rad_to_deg(ang2) + 90, 0))
	Props.cyl(root, 0.35, 0.4, Vector3(cx, H + 9.3, cz), Color("b8932f"), Vector3.ZERO, 8)
	Props.box(root, Vector3(0.12, 1.2, 0.12), Vector3(cx, H + 10.1, cz), Color("b8932f"))
	Props.box(root, Vector3(0.7, 0.12, 0.12), Vector3(cx, H + 10.3, cz), Color("b8932f"))
	# Çan kulesi: kilisenin ön solunda (kule tabanı dolu; tepe odası dolu çan taşıyıcı)
	var tx := cx - W * 0.5 - 2.0
	var tz := cz - D * 0.5 + 2.5
	var th := 19.0
	K.blk(root, Vector3(4.0, th, 4.0), Vector3(tx, th * 0.5, tz), Color("d3c4a2"), "ashlar").name = "CanKulesi"
	K.band(root, tx - 2.0, tx + 2.0, 4.0, tz - 2.04, 0.3)
	K.band(root, tx - 2.0, tx + 2.0, 9.0, tz - 2.04, 0.3)
	for s in [-1.0, 1.0]:
		for yy in [6.5, 12.5]:
			Props.box(root, Vector3(0.4, 1.2, 0.06), Vector3(tx + s * 0.8, yy, tz - 2.04), Color("1c1814"))
	# çan odası (açık kemerler görsel) + piramit çatı
	for s in [-1.0, 1.0]:
		Props.box(root, Vector3(0.9, 2.2, 0.08), Vector3(tx + s * 1.0, th + 1.2, tz - 2.04), Color("1c1814"))
		Props.box(root, Vector3(0.08, 2.2, 0.9), Vector3(tx + s * 2.04, th + 1.2, tz + s * 1.0), Color("1c1814"))
	K.blk(root, Vector3(4.0, 2.4, 4.0), Vector3(tx, th + 1.2, tz), Color("d3c4a2"), "ashlar")
	K.kulah(root, 4.6, 3.6, Vector3(tx, th + 2.4, tz), Color("a8503a"))
	Props.cyl(root, 0.06, 1.4, Vector3(tx, th + 5.8, tz), Color("b8932f"), Vector3.ZERO, 6)
	# Kule merdiveni (dış, kilise duvarına yaslı, kule tabanından kilise çatısına) -> climbs
	# Ön avlu: sütun + aslan sütunu (San Marco simgesi)
	# (kendi yerinin zemininde: yamaçta kilisenin düzeyinde kalıp boşlukta asılı duruyordu)
	var su := K.oturt(root, cx + 6.5, cz - D * 0.5 - 4.0)
	K.blk(su, Vector3(1.5, 1.0, 1.5), Vector3(cx + 6.5, -0.2, cz - D * 0.5 - 4.0), Color("cdc3ae"), "ashlar")
	var col_p := Props.cyl(su, 0.4, 5.5, Vector3(cx + 6.5, 2.75, cz - D * 0.5 - 4.0), Color("e6dfd0"), Vector3.ZERO, 10)
	Props.make_solid(col_p)
	Props.box(su, Vector3(1.0, 0.8, 1.6), Vector3(cx + 6.5, 5.9, cz - D * 0.5 - 4.0), Color("b8932f"))
	Props.ball(su, 0.45, Vector3(cx + 6.5, 6.5, cz - D * 0.5 - 4.2), Color("b8932f"), Vector3(1, 1, 1.4), 8)
	# Kilise çatısına: dış merdiven (cephe önünden, yan duvar)
	var n := int(ceil(H / K.STEP_RISE))
	K.stair(root, Vector3(cx + W * 0.5 + 0.34 * n, 0, cz + D * 0.5 - 1.2), Vector3(-1, 0, 0), H, 1.8, Color("b8a688"))


static func _loca(root: Node3D, cx: float, cz: float) -> Dictionary:
	# Loca (tüccar sundurması): sütunlu açık zemin kat, arkada duvar, üstte teras (parapetli, düz katı)
	var w := 18.0
	var d := 6.0
	var h := 4.2
	K.blk(root, Vector3(w, h, 1.0), Vector3(cx, h * 0.5, cz + d * 0.5 - 0.5), Color("d8c8a8"), "ashlar").name = "LocaArka"
	var n := 7
	for i in n:
		var x := cx - w * 0.5 + 0.5 + i * (w - 1.0) / (n - 1)
		var c := Props.cyl(root, 0.3, h - 0.3, Vector3(x, (h - 0.3) * 0.5, cz - d * 0.5 + 0.5), Color("e6dfd0"), Vector3.ZERO, 10)
		Props.make_solid(c)
		Props.cyl(root, 0.4, 0.3, Vector3(x, h - 0.15, cz - d * 0.5 + 0.5), Color("d0c4a8"), Vector3.ZERO, 10)
	K.blk(root, Vector3(w, 0.6, d), Vector3(cx, h + 0.3, cz), Color("d8c8a8"), "ashlar").name = "LocaTeras"
	K.blk(root, Vector3(w, 1.05, 0.3), Vector3(cx, h + 0.6 + 0.52, cz - d * 0.5 + 0.15), Color("cdbd9f"), "ashlar")
	K.blk(root, Vector3(0.3, 1.05, d - 0.3), Vector3(cx - w * 0.5 + 0.15, h + 0.6 + 0.52, cz + 0.15), Color("cdbd9f"), "ashlar")
	# doğu parapeti: merdiven başında (z = cz) 2 m boşluk
	for s: float in [-1.0, 1.0]:
		var pb := d * 0.5 - 1.0
		K.blk(root, Vector3(0.3, 1.05, pb), Vector3(cx + w * 0.5 - 0.15, h + 0.6 + 0.52, cz + s * (1.0 + pb * 0.5)), Color("cdbd9f"), "ashlar")
	K.blk(root, Vector3(w, 1.05, 0.3), Vector3(cx, h + 0.6 + 0.52, cz + d * 0.5 - 0.15), Color("cdbd9f"), "ashlar")
	# Taban zemini içinde yürünür (sütunlar arası 2,6 m); içte bank
	K.blk(root, Vector3(w - 2.0, 0.5, 0.7), Vector3(cx, 0.25, cz + 0.6), Color("8a6a40"), "wood")
	var n2 := int(ceil((h + 0.6) / K.STEP_RISE))
	K.stair(root, Vector3(cx + w * 0.5 + 0.34 * n2, 0, cz), Vector3(-1, 0, 0), h + 0.6, 1.8, Color("b8a688"))
	return {"cx": cx, "cz": cz, "w": w, "top": h + 0.6, "stair_x": cx + w * 0.5 + 0.34 * n2}


static func perches_venedik(k: float) -> Array:
	var span := 44.0 + 36.0 * clampf(k, 0.3, 1.0)
	return [Vector3(span * 0.5, 9.0 + 7.0 + 3.6, 27.0), Vector3(span * 0.5 - 14.0, 9.0 + 19.0 + 2.4, 27.0 - 10.0 + 2.5)]


static func climbs_venedik(k: float) -> Array:
	var span := 44.0 + 36.0 * clampf(k, 0.3, 1.0)
	var cx := span * 0.5
	var n := int(ceil(9.0 / K.STEP_RISE))
	var out: Array = []
	out.append([Vector3(cx + 5.5 + 0.34 * n + 0.4, 0, 27.0 + 10.0 - 1.2), Vector3(cx + 5.5, 9.0, 27.0 + 10.0 - 1.2), "merdiven"])
	var n2 := int(ceil(4.8 / K.STEP_RISE))
	out.append([Vector3(-span * 0.2 + 9.0 + 0.34 * n2 + 0.4, 0, 11.0), Vector3(-span * 0.2 + 9.0, 4.8, 11.0), "merdiven"])
	return out


# =========================== PİSA + AMALFİ ===========================
static func build_pisa_amalfi(host: Node3D, k: float, lod: int) -> void:
	var root := Node3D.new()
	root.name = "HalicPisaAmalfi"
	host.add_child(root)
	var ks := clampf(k, 0.3, 1.0)
	var span := 38.0 + 30.0 * ks
	if lod >= 2:
		K.uzak(root, yapilar_pisa_amalfi(k))
		return
	# Pisa tarafı (batı): siyah-beyaz bantlı küçük San Pietro kilisesi + kule ev; Amalfi (doğu): beyaz kubbeli kapelle
	var pr := K.oturt(root, -span * 0.5, 20.0)
	var info := _pisa_church(pr, -span * 0.5, 20.0)
	_amalfi_chapel(K.oturt(root, span * 0.5, 20.0), span * 0.5, 20.0)
	# Sıra evler iki yanda + ortada iskeleye inen sokak (x=0, genişlik 4)
	var hs: Array = []
	for i in 4:
		var ev := _pisa_ev(span, i)
		var hh := house(root, ev[0], ev[1], ev[2], 8.0, ev[3], i + 2, -1.0)
		hs.append(hh)
	warehouse(root, -span * 0.2, 28.0, 18.0, 8.0, 6.0, -1.0)
	K.barrel_stack(K.oturt(root, 0.0, 8.0), Vector3(0.0, 0.0, 8.0), 2, 1, 2)
	K.bale_stack(K.oturt(root, -span * 0.45, 8.0), Vector3(-span * 0.45, 0, 8.0), 2, 1, 2, Color("cfc09a"))
	_well(root, Vector3(span * 0.35, 0, 9.0))
	_banner(pr, Vector3(-span * 0.5 + 5.6, 14.0, 15.0), false)      # çan kulesinin külahında (boşlukta duruyordu)


## Pisa–Amalfi sıra evleri: [x, z, en, yükseklik]. İkincisi 3 m önde: arkasındaki ambarın içine giriyordu
static func _pisa_ev(span: float, i: int) -> Array:
	return [[-span * 0.95, -span * 0.2, span * 0.15, span * 0.85][i], [14.0, 19.0, 14.0, 22.0][i], 9.0 + (i % 3) * 1.5, 7.0 + (i % 3)]


static func _pisa_church(root: Node3D, cx: float, cz: float) -> Dictionary:
	var W := 8.0
	var D := 14.0
	var H := 7.0
	var b := K.blk(root, Vector3(W, H + K.TEMEL, D), Vector3(cx, (H - K.TEMEL) * 0.5, cz), Color("ece6d6"), "ashlar")
	b.name = "PisaKilise"
	# Siyah-beyaz yatay bantlar (Pisa mermer işi), dört yüzde
	for i in 5:
		var y := 0.8 + i * 1.3
		for s in [-1.0, 1.0]:
			Props.box(root, Vector3(W + 0.06, 0.4, 0.05), Vector3(cx, y, cz + s * (D * 0.5 + 0.03)), Color("2a2a2e"))
			Props.box(root, Vector3(0.05, 0.4, D + 0.06), Vector3(cx + s * (W * 0.5 + 0.03), y, cz), Color("2a2a2e"))
	K.arch_front(root, cx, 0.0, cz - D * 0.5 - 0.06, 2.0, 3.0, Color("2a2a2e"))
	Props.box(root, Vector3(1.6, 2.8, 0.08), Vector3(cx, 1.4, cz - D * 0.5 - 0.06), Color("5a3a22"))
	# Cephede kör kemer galerisi
	for i in 5:
		Props.box(root, Vector3(0.5, 0.9, 0.06), Vector3(cx - 2.8 + i * 1.4, 5.4, cz - D * 0.5 - 0.05), Color("3a3a42"))
	K.gable_roof(root, cx, H, cz, W + 0.6, D + 0.8, 2.0, Color("a8503a"), true, Color("ece6d6"), "ashlar", 0.3)
	# Çan kulesi (eğik değil)
	var tx := cx + W * 0.5 + 1.6
	K.blk(root, Vector3(3.2, 12.0 + K.TEMEL, 3.2), Vector3(tx, 6.0 - K.TEMEL * 0.5, cz - D * 0.5 + 2.0), Color("e6dfd0"), "ashlar")
	for i in 5:
		Props.box(root, Vector3(3.26, 0.35, 3.26), Vector3(tx, 1.6 + i * 2.2, cz - D * 0.5 + 2.0), Color("2a2a2e"))
	K.kulah(root, 3.8, 2.6, Vector3(tx, 12.0, cz - D * 0.5 + 2.0), Color("a8503a"))
	var n := int(ceil(H / K.STEP_RISE))
	K.stair(root, Vector3(cx - W * 0.5 - 0.34 * n, 0, cz + 2.0), Vector3(1, 0, 0), H, 1.8, Color("b8a688"))
	return {"cx": cx}


static func _amalfi_chapel(root: Node3D, cx: float, cz: float) -> void:
	var W := 8.0
	var D := 10.0
	var H := 6.0
	var b := K.blk(root, Vector3(W, H + K.TEMEL, D), Vector3(cx, (H - K.TEMEL) * 0.5, cz), Color("f0e8d8"), "plaster")
	b.name = "AmalfiSapel"
	K.arch_front(root, cx, 0.0, cz - D * 0.5 - 0.04, 1.8, 2.8, Color("c4b494"))
	Props.box(root, Vector3(1.5, 2.6, 0.08), Vector3(cx, 1.3, cz - D * 0.5 - 0.04), Color("5a3a22"))
	K.window(root, Vector3(cx, 4.4, cz - D * 0.5 - 0.02), 0.6, 1.0, K.SHUTTER[2], -1.0)
	# Düz teras çatı + kasnaklı küçük çini kaplı kubbe (Amalfi'ye özgü sarı-yeşil kiremit)
	K.blk(root, Vector3(W + 0.4, 0.4, D + 0.4), Vector3(cx, H + 0.2, cz), Color("e0d8c8"), "ashlar").name = "SapelTeras"
	var drum := Props.cyl(root, 2.0, 1.8, Vector3(cx, H + 0.4 + 0.9, cz), Color("efe8d8"), Vector3.ZERO, 10)
	Props.make_solid(drum, 0.97)
	var dome := Props.ball(root, 2.1, Vector3(cx, H + 2.2, cz), Color("c8b050"), Vector3(1, 0.9, 1), 12)
	Props.make_solid(dome, 0.97)
	for a in 10:
		var ang := a * TAU / 10.0
		Props.box(root, Vector3(0.08, 0.05, 2.0), Vector3(cx + sin(ang) * 1.0, H + 3.3, cz + cos(ang) * 1.0), Color("4a8a6a"), Vector3(-30, rad_to_deg(ang) + 90, 0))
	Props.box(root, Vector3(0.1, 1.0, 0.1), Vector3(cx, H + 4.6, cz), Color("b8932f"))
	Props.box(root, Vector3(0.5, 0.1, 0.1), Vector3(cx, H + 4.8, cz), Color("b8932f"))
	# Teras parapeti (1,05) ve dış merdiven
	for s in [-1.0, 1.0]:
		K.blk(root, Vector3(W + 0.4, 1.05, 0.3), Vector3(cx, H + 0.4 + 0.52, cz + s * (D * 0.5 + 0.05)), Color("e0d8c8"), "ashlar")
		if s > 0.0:
			K.blk(root, Vector3(0.3, 1.05, D - 0.4), Vector3(cx + W * 0.5 + 0.05, H + 0.4 + 0.52, cz), Color("e0d8c8"), "ashlar")
	# batı parapeti: merdiven başında 2 m boşluk (z = cz+2)
	K.blk(root, Vector3(0.3, 1.05, (D - 0.4) * 0.5 - 1.0 + 0.0), Vector3(cx - W * 0.5 - 0.05, H + 0.4 + 0.52, cz - (D - 0.4) * 0.25 - 0.2), Color("e0d8c8"), "ashlar")
	K.blk(root, Vector3(0.3, 1.05, (D - 0.4) * 0.5 - 3.0), Vector3(cx - W * 0.5 - 0.05, H + 0.4 + 0.52, cz + 3.0 + ((D - 0.4) * 0.5 - 3.0) * 0.5), Color("e0d8c8"), "ashlar")
	var n := int(ceil((H + 0.4) / K.STEP_RISE))
	K.stair(root, Vector3(cx - W * 0.5 - 0.2 - 0.34 * n, 0, cz + 2.0), Vector3(1, 0, 0), H + 0.4, 1.8, Color("b8a688"))


static func perches_pisa_amalfi(k: float) -> Array:
	var span := 38.0 + 30.0 * clampf(k, 0.3, 1.0)
	return [Vector3(-span * 0.5 + 4.0 + 1.6, 15.2, 20.0 - 7.0 + 2.0), Vector3(span * 0.5, 6.4 + 5.0, 20.0)]


static func climbs_pisa_amalfi(k: float) -> Array:
	var span := 38.0 + 30.0 * clampf(k, 0.3, 1.0)
	var n := int(ceil(7.0 / K.STEP_RISE))
	var n2 := int(ceil(6.4 / K.STEP_RISE))
	return [[Vector3(-span * 0.5 - 4.0 - 0.34 * n - 0.4, 0, 22.0), Vector3(-span * 0.5 - 4.0, 7.0, 22.0), "merdiven"],
		[Vector3(span * 0.5 - 4.2 - 0.34 * n2 - 0.4, 0, 22.0), Vector3(span * 0.5 - 4.2, 6.4, 22.0), "merdiven"]]


# =========================== CENEVİZ (HARAP) ===========================
static func build_ceneviz(host: Node3D, k: float, lod: int) -> void:
	var root := Node3D.new()
	root.name = "HalicCeneviz"
	host.add_child(root)
	var span := 24.0 + 20.0 * clampf(k, 0.3, 1.0)
	if lod >= 2:
		K.uzak(root, yapilar_ceneviz(k))
		return
	# Terk edilmiş, çatısı çökmüş iki ambar; duvarlar 3-5 m'de kırık, içi moloz yığınlı (basamaklı), ot tutmuş
	var cdn := Color("b0a080")
	var kok := root
	for i in 2:
		var cx := -span * 0.5 + i * span
		var w := 18.0
		var d := 9.0
		var cz := 16.0 + i * 3.0
		root = K.oturt(kok, cx, cz)
		# Zemin: tabanı doldurulmuş iç döşeme + dört duvar (kapı açıklığı 3 m ön yüzde)
		K.slab(root, cx - w * 0.5, cx + w * 0.5, cz - d * 0.5, cz + d * 0.5, -0.02, 0.2, Color("8f8468"), "flagstone").name = "ZeminIc"
		var wh := [5.0, 3.6, 4.4, 2.8]
		K.slab(root, cx - w * 0.5, cx + w * 0.5, cz + d * 0.5 - 0.7, cz + d * 0.5, 0, wh[0], cdn, "ashlar").name = "DuvarArka"
		K.slab(root, cx - w * 0.5, cx - w * 0.5 + 0.7, cz - d * 0.5, cz + d * 0.5, 0, wh[1], cdn, "ashlar").name = "DuvarSol"
		K.slab(root, cx + w * 0.5 - 0.7, cx + w * 0.5, cz - d * 0.5, cz + d * 0.5, 0, wh[2], cdn, "ashlar").name = "DuvarSag"
		K.slab(root, cx - w * 0.5, cx - 2.0, cz - d * 0.5, cz - d * 0.5 + 0.7, 0, 4.6, cdn, "ashlar").name = "OnSol"
		K.slab(root, cx + 2.0, cx + w * 0.5, cz - d * 0.5, cz - d * 0.5 + 0.7, 0, wh[3], cdn, "ashlar").name = "OnSag"
		# Moloz yığını iç ortada (kademeli, basamak): 0.4 / 0.8 / 1.2
		K.blk(root, Vector3(4.0, 0.4, 3.0), Vector3(cx + 1.0, 0.4, cz), Color("9a8c70"), "rubble")
		K.blk(root, Vector3(2.8, 0.8, 2.2), Vector3(cx + 1.0, 0.6, cz), Color("8f8468"), "rubble")
		K.blk(root, Vector3(1.6, 1.2, 1.4), Vector3(cx + 1.0, 0.8, cz), Color("857a60"), "rubble")
		# Çökmüş çatı kirişleri (duvardan duvara eğik, yarı çökmüş) - görsel; kısa
		for j in 4:
			# Üst ucu arka duvara dayalı, alt ucu döşemede (eğim tersti: üst uçlar odanın ortasında havadaydı)
			var eg := deg_to_rad(32.0 + j * 4.0)
			Props.box(root, Vector3(0.22, 0.22, 5.5), Vector3(cx - w * 0.5 + 1.8 + j * 3.5, 0.3 + sin(eg) * 2.75, cz + d * 0.5 - 0.72 - cos(eg) * 2.75), K.TIMBER_D, Vector3(-rad_to_deg(eg), 0, 0))
		# Kırık kiremit parçaları ve ot
		for j in 12:
			var rx := cx - w * 0.5 + 1.4 + fmod(j * 3.7, w - 3.0)
			var rz := cz - d * 0.5 + 1.4 + fmod(j * 2.3, d - 2.8)
			Props.box(root, Vector3(0.5, 0.12, 0.35), Vector3(rx, 0.28, rz), K.TILE, Vector3(0, j * 37, (j % 3) * 8))
		for j in 9:
			var gx := cx - w * 0.5 + 0.5 + fmod(j * 4.9, w - 1.0)
			Props.cyl(root, 0.0, 0.5, Vector3(gx, 0.5, cz - d * 0.5 + 1.0 + fmod(j * 1.9, d - 2.0)), Color("5a8a3a"), Vector3(0, j * 20, 0), 5, 0.16)
		# Dış ve iç ağaç dalları
		# Girişe taş basamak (eşik 0,2 yüksek)
		# Dış duvarın kırık üstüne tırmanış: sandık basamakları dış arka duvar yanına
		K.stair(root, Vector3(cx - w * 0.5 - 0.34 * 14, 0, cz - 1.0), Vector3(1, 0, 0), 3.4, 1.8, Color("9a8c70"), "rubble")
	root = kok
	# İskele ve kıyıdaki yıkık rıhtım: eski Ceneviz iskelesi kazık dizisi (ahşap kazıklar)
	# Terk edilmiş bayrak direği (bayrak yok)
	Props.cyl(K.oturt(root, 0.0, 8.0), 0.07, 6.0, Vector3(0, 2.9, 8.0), Color("3a2a1a"), Vector3(0, 0, 6), 6)
	# Sarmaşık/ot saçakları
	for j in 8:
		var ox := -span + j * span * 0.28
		var oz := 7.0 + (j % 4) * 3.0
		Props.ball(K.oturt(root, ox, oz), 0.8 + (j % 3) * 0.2, Vector3(ox, 0.3, oz), Color("4f7f33"), Vector3(1.4, 0.5, 1.2), 7)


static func perches_ceneviz(k: float) -> Array:
	return [Vector3(-(24.0 + 20.0 * clampf(k, 0.3, 1.0)) * 0.5 + 9.0 - 0.35, 5.0 + 0.4, 16.0 + 4.0)]


static func climbs_ceneviz(k: float) -> Array:
	var span := 24.0 + 20.0 * clampf(k, 0.3, 1.0)
	var n := int(ceil(3.4 / K.STEP_RISE))
	return [[Vector3(-span * 0.5 - 9.0 - 0.34 * n - 0.4, 0, 15.0), Vector3(-span * 0.5 - 9.0 + 0.3, 3.6, 15.0), "merdiven"]]


# =========================== YAHUDİ İSKELESİ / VİGLA DEBBAĞLAR ===========================
static func build_yahudi(host: Node3D, k: float, lod: int) -> void:
	var root := Node3D.new()
	root.name = "HalicYahudi"
	host.add_child(root)
	var span := 26.0 + 16.0 * clampf(k, 0.3, 1.0)
	if lod >= 2:
		K.uzak(root, yapilar_yahudi(k))
		return
	# Debbağ avlusu: taş küvetler (yükseltilmiş, üstü renkli sıvı), kurutma çerçeveleri, kireç çukuru kenarlıkları
	var vats := [Color("8a5a2a"), Color("a8402a"), Color("d0a830"), Color("5a7a3a")]
	for i in 8:
		var vx := -span * 0.6 + (i % 4) * 4.0
		var vz := 8.0 + (i / 4) * 4.2
		var vr := K.oturt(root, vx, vz)
		var v := Props.cyl(vr, 1.4, 0.9, Vector3(vx, 0.45, vz), Color("a89a80"), Vector3.ZERO, 12)
		Props.make_solid(v, 0.97)
		Props.cyl(vr, 1.15, 0.04, Vector3(vx, 0.93, vz), vats[i % 4], Vector3.ZERO, 12)
	# Kurutma çerçeveleri: iki direk + üst kiriş + sarkan deri (çarpışmasız deriler; direkler katı değil ama ince)
	for i in 4:
		var fx := span * 0.15 + i * 4.5
		var kr := K.oturt(root, fx, 16.0)
		for s in [-1.0, 1.0]:
			Props.cyl(kr, 0.1, 3.8, Vector3(fx + s * 1.8, 1.3, 16.0), K.TIMBER_D, Vector3.ZERO, 6)
		Props.box(kr, Vector3(3.8, 0.12, 0.12), Vector3(fx, 3.15, 16.0), K.TIMBER_D)
		for j in 3:
			Props.box(kr, Vector3(0.9, 1.6, 0.04), Vector3(fx - 1.2 + j * 1.2, 2.3, 16.0), Color("a8704a") if j % 2 == 0 else Color("8a5a38"))
	# Küçük evler (alçak, tek-iki kat) ve Yahudi iskelesine inen sokak
	house(root, -span * 0.7, 20.0, 9.0, 7.0, 6.2, 4, -1.0)
	house(root, span * 0.7, 21.0, 9.0, 7.0, 6.6, 1, -1.0)
	var hi := house(root, 0.0, 22.0, 10.0, 7.0, 6.4, 5, -1.0)
	roof_stair(root, hi, 2.0)
	# Havra (sinagog) küçük, sade, doğuya bakan
	var hr := K.oturt(root, span * 0.35, 28.0)
	K.blk(hr, Vector3(10.0, 6.0 + K.TEMEL, 8.0), Vector3(span * 0.35, 3.0 - K.TEMEL * 0.5, 28.0), Color("ece2c8"), "plaster").name = "Havra"
	K.gable_roof(hr, span * 0.35, 6.0, 28.0, 10.8, 8.8, 1.6, K.TILE, false, Color("ece2c8"))
	for i in 3:
		Props.box(hr, Vector3(0.6, 1.8, 0.06), Vector3(span * 0.35 - 2.4 + i * 2.4, 3.6, 28.0 - 4.04), Color("20283a"))
	K.door(hr, Vector3(span * 0.35, 0, 28.0 - 4.0), -1.0, 1.4, 2.4)
	# Sandık-fıçı yığını (deri balyaları, tuz) ve çatıya çıkış
	K.bale_stack(K.oturt(root, -span * 0.2, 6.5), Vector3(-span * 0.2, 0, 6.5), 2, 1, 2, Color("b08a5a"))
	K.crate_steps(K.oturt(root, span * 0.7 - 6.0, 15.0), Vector3(span * 0.7 - 6.0, 0, 15.0), Vector3(0, 0, 1), 3)
	var n := int(ceil(6.0 / K.STEP_RISE))
	K.stair(hr, Vector3(span * 0.35 - 5.2 - 0.34 * n, 0, 29.0), Vector3(1, 0, 0), 6.0, 1.8, Color("b8a688"))
	# Kısa iskele: sur dışı (-z) için uç; kayıkla geçiş yeri
	K.jetty(root, 0.0, -9.0, -span * 0.3, 0.4, 2.2)


static func perches_yahudi(k: float) -> Array:
	return [Vector3(0, 6.4 + 1.2, 22.0)]


static func climbs_yahudi(k: float) -> Array:
	var span := 26.0 + 16.0 * clampf(k, 0.3, 1.0)
	var n := int(ceil(6.0 / K.STEP_RISE))
	return [[Vector3(span * 0.35 - 5.2 - 0.34 * n - 0.4, 0, 29.0), Vector3(span * 0.35 - 5.2, 6.0, 29.0), "merdiven"],
		[Vector3(2.0, 0, 17.6 - 0.34 * int(ceil(6.4 / K.STEP_RISE)) - 0.4), Vector3(2.0, 6.4, 17.6 + 0.3), "merdiven"]]

extends Node3D
## BRİGANTİN: iki direkli, Latin yelkenli küçük gemi; on iki kişilik tayfası işinin başında (yeke, iskota, kandilisa, halat, gözcü).
## Kurulum:  var g := Brigantin.kur(host, yer, {"sancak": […], "tayfa": {…}})      # suda salınır, çarpışması ve tayfası hazır
##           ya da parça parça: govde · carpisma · yelken · kisiler · gece_isleri (bölüm gemiyi kendi yürütüyorsa)
## Ayarlar:  AYAR tablosu; "tekne": TEKNE satırının adı ya da aynı alanlarla kendi satırın (başka boyda gemi = yeni satır). İşler: yekede, iskotada, kandilisada, kangalda, rodada; birak(p) kişiyi işinden alır; yelken_sar(yelkenler)

const DON := preload("res://scripts/level/donanma.gd")
const Gemi := preload("res://scripts/level/gemi.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const AYAR := {
	"tekne": "brigantin",
	"sancak": [Color("b3262d"), [], true],      # [bez, yamalar, hilalli mi]
	"tayfa": {"tip": "osm_isci", "modeller": [], "latin": false, "kisi": {"pants": Color("3a3028"), "hat": "turban", "mustache": true},
		"renk": [Color("6a5040"), Color("5a6a7a"), Color("7a4a3a"), Color("8a7a5a"), Color("4a4a5a"), Color("5a4a5a"), Color("6a5a3a"), Color("3a4a4a"),
			Color("7a5a4a"), Color("4a3a2a"), Color("5a5a6a")]},
	"kaptan": {"model": "osm_sarikli_sivil", "ses": "", "kisi": {"coat": Color("6a4a2c"), "pants": Color("2a2226"), "hat": "turban", "beard": true, "mustache": true,
		"skin": Color("dcae88"), "face": {"nose": "long", "brow": 1.2, "beard": "short", "head": Vector3(1.0, 1.05, 1.0)}}},
	"ters_sarik": false,       # sarığı acemi sarılmış: ucu alnın yanından öne sarkar (kılık değiştirmiş tayfa)
	"isler": true, "salinim": 0.06,
}
## Teknenin ölçüleri, geminin yerelinde (pruva −z, su yüzü y 0). Tayfa ve iş yerlerinin y'si güverteden, tutulan noktaların y'si sudan
const TEKNE := {"brigantin": {
	"kesit": [{"z": -7.0, "w": 0.08, "top": 2.3, "bottom": 1.0}, {"z": -4.0, "w": 1.6, "top": 1.66, "bottom": -0.3}, {"z": 0.0, "w": 1.8, "top": 1.56, "bottom": -0.4},
		{"z": 4.0, "w": 1.6, "top": 1.7, "bottom": -0.2}, {"z": 5.6, "w": 0.95, "top": 2.2, "bottom": 0.6}],
	"renk": [Color("4a3322"), Color("7a2a24"), Color("a8845a")],      # gövde, su altı, güverte
	"guverte": {"y": 1.0, "en": 3.0, "bas": -5.6, "kic": 4.6, "tahta": [-6.4, 5.5], "kupeste": 0.6},
	"direk": [[Vector3(0, 0, -2.0), 8.0], [Vector3(0, 0, 2.2), 6.5]],      # [dibi (güverteden), boyu]; ilki ön direk
	"dumen": [[Vector3(0.1, 2.75, 0.44), Vector3(0, 1.02, 5.93), Color("4a3322")], [Vector3(0.09, 1.5, 0.34), Vector3(0, 0.35, 6.28), Color("54391f")],
		[Vector3(0.14, 0.06, 0.8), Vector3(0, 0.1, 6.08), Color("3a3733")], [Vector3(0.14, 0.06, 0.8), Vector3(0, 0.85, 6.08), Color("3a3733")],
		[Vector3(0.14, 0.06, 0.5), Vector3(0, 1.9, 5.9), Color("3a3733")]],
	"yeke": [Vector3(0, 2.33, 5.98), Vector3(0.03, 1.96, 3.6), 0.04],
	"tayfa": [[Vector3(-0.8, 0, -4.2), PI], [Vector3(0.85, 0, -3.0), -PI * 0.5], [Vector3(-1.1, 0, -1.9), -PI * 0.5], [Vector3(0.6, 0, -1.55), -2.21],
		[Vector3(-0.8, 0, 1.8), 0.0], [Vector3(0.75, 0, -4.9), PI], [Vector3(-0.6, 0, -5.2), PI], [Vector3(1.15, 0, -0.5), PI * 0.5],
		[Vector3(-1.15, 0, 3.05), -PI * 0.5], [Vector3(-0.41, 0, 4.2), PI - 0.45], [Vector3(1.2, 0, 2.1), -0.3]],      # [yer, yön]; ilk beşi "crew", kalanı "ek"
	"kaptan": [Vector3(1.1, 0, 3.8), PI],      # kıçta, sancak yanında: koltuktan (x −0,7, z 0,5) bakınca kıç direği tam önüne gelmesin
	"is": {"yeke": {"yer": Vector3(-0.41, 0, 4.2), "yon": PI - 0.45, "tut": [Vector3(0.028, 1.988, 3.77), Vector3(0.024, 2.036, 4.07)], "eksen": Vector3(-0.013, 0.16, 1.0)},
		# ip: yelkenin köşesi, üst el, alt el, küpeştedeki baba · kandilisada makara, üst el, alt el, direkteki çelik (sancak yanı; iskelede x ters döner)
		"iskota": {"yer": Vector3(1.2, 0, 2.1), "yon": -0.3, "ip": [Vector3(0.1, 3.65, 5.46), Vector3(1.07, 2.4, 2.53), Vector3(1.13, 2.04, 2.42), Vector3(1.5, 1.66, 2.25)]},
		"kandilisa": {"yer": Vector3(0.6, 0, -1.55), "yon": -2.21, "ip": [Vector3(0.1, 6.5, -1.86), Vector3(0.25, 2.46, -1.8), Vector3(0.25, 2.1, -1.8), Vector3(0.12, 1.7, -1.92)]}},
}}


var yelkenler: Array[Node3D] = []
var tayfa := {}                  # {"kaptan", "crew", "ek"}
var _sal := 0.0
var _y0 := 0.0
var _t := 0.0


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var g: Node3D = load("res://scripts/level/brigantin.gd").new()
	g.name = "Brigantin"
	host.add_child(g)
	g.position = yer
	g._y0 = yer.y
	g.set_meta("tekne", ayar.get("tekne", AYAR["tekne"]))
	g._sal = float(ayar.get("salinim", AYAR["salinim"]))
	govde(g)
	carpisma(g)
	g.yelkenler = yelken(g, ayar)
	g.tayfa = kisiler(g, null, ayar)
	if ayar.get("isler", AYAR["isler"]):
		gece_isleri(g, g.tayfa["crew"], g.tayfa["ek"], null)
	return g


func _process(delta: float) -> void:
	if _sal <= 0.0:
		return
	_t += delta
	position.y = _y0 + sin(_t * 1.1) * _sal
	rotation.z = sin(_t * 0.8) * _sal * 0.5


## g'nin ölçü satırı ("tekne" işareti yoksa AYAR'daki)
static func olcu(g: Node3D) -> Dictionary:
	var t: Variant = g.get_meta("tekne", AYAR["tekne"])
	return t if t is Dictionary else TEKNE[t]


static func _guv(g: Node3D) -> Vector3:
	return Vector3(0, float(olcu(g)["guverte"]["y"]), 0)


## Gövde, güverte, dümen ve yekesi (gemiyi kimse yönetmiyordu: dümen hiç yoktu)
static func govde(g: Node3D) -> void:
	var t := olcu(g)
	var gv: Dictionary = t["guverte"]
	var renk: Array = t["renk"]
	var yk: Array = t["yeke"]
	g.add_child(LowPoly.hull(t["kesit"], renk[0], renk[1], 1.35))
	Gemi.su_kati(g, t["kesit"])
	Gemi.guverte(g, t["kesit"], float(gv["y"]) + 0.01, gv["tahta"][0], gv["tahta"][1], renk[2], 0.1, 19)
	Mutfak.kalaslar(g, t["dumen"])
	Mutfak.direkler(g, [[yk[0], yk[1], yk[2]]], Color("6a4c30"), 12)


## Armadora: küpeştenin iç yüzüne çakılı kalas, içinden geçme iki ağaç çelik. yer: halatın volta edildiği ilk çeliğin ortası
## (geminin yereli). Halat ayrıca kurulur: Stage.rope_wrap(g, yer, 0.036, -0.06, 0.03, 2.5, 0.015)
static func celik(g: Node3D, yer: Vector3) -> void:
	Mutfak.kalaslar(g, [[Vector3(0.12, 0.07, 0.62), yer + Vector3(0.02 * signf(yer.x), -0.12, 0), Color("5f442c")]])
	Mutfak.direkler(g, [[yer - Vector3(0, 0.32, 0), yer + Vector3(0, 0.12, 0), 0.02], [yer - Vector3(0, 0.32, -0.2), yer + Vector3(0, 0.12, 0.2), 0.02]], Color("7a5a38"), 31)


## Çelikten kıyıya giden bağlama halatının gemideki noktaları: küpeştenin üstünden aşar, bordanın dışına çıkar (tahtanın
## içinden geçiyordu). Ardına kıyıdaki noktalar eklenir: Stage.rope_to(ip, halat_yolu(g, yer) + [...]). r: halatın yarıçapı.
## Dünya koordinatı
static func halat_yolu(g: Node3D, yer: Vector3, r := 0.024) -> Array:
	var ks: Array = olcu(g)["kesit"]
	var en := 0.0
	for q: Dictionary in ks:
		en = maxf(en, float(q["w"]))
	var kal := clampf(en * 0.05, 0.03, 0.1)      # küpeştenin kapağı: gemi.gd _govde_ag ile aynı ölçü
	var gk := clampf(en * 0.05, 0.03, 0.085)
	var k := Gemi.kesit_al(ks, yer.z)
	var ust := k.y + gk * 0.975 + r
	var s := signf(yer.x)
	return [g.to_global(yer), g.to_global(Vector3(s * (k.x - kal - gk * 0.8 - r * 0.7), ust, yer.z)), g.to_global(Vector3(s * (k.x + gk * 0.7 + r * 0.7), ust, yer.z))]


## Basılan güverte, küpeşte ve denize atlanmasın diye üstünde görünmez sınır. acik: sınır kurulmaz, küpeşteden atlanır; o bölüm düşeni
## level/denize_dus.gd ile sudan alır (19)
static func carpisma(g: Node3D, acik := false) -> void:
	var gv: Dictionary = olcu(g)["guverte"]
	var y := float(gv["y"])
	var en := float(gv["en"])
	var ku := float(gv["kupeste"])
	var bas := float(gv["bas"])
	var kic := float(gv["kic"])
	var orta := (bas + kic) * 0.5
	var boy := kic - bas
	var deck := Props.solid(g, Vector3(en, 0.2, boy + 0.3), Vector3(0, y - 0.1, orta), Color("a8845a"))
	deck.get_child(0).visible = false
	deck.set_meta("adim", "wood")
	# Üstü görünen tahta güverteyle aynı yükseklikte: görünen zeminin çarpışmasıdır. İşaretsizken Unclip.floor_y
	# bunu zemin saymıyor, yana çekilen tayfayı küpeşte üstüne koyuyordu (CI 0.99.140, 19: VISAUDIT float).
	deck.set_meta("ground", true)
	var yan := [[Vector3(0.12, 0, boy - 0.2), Vector3(-en * 0.5, 0, orta)], [Vector3(0.12, 0, boy - 0.2), Vector3(en * 0.5, 0, orta)],
		[Vector3(en, 0, 0.12), Vector3(0, 0, bas)], [Vector3(en, 0, 0.12), Vector3(0, 0, kic)]]
	for i in 4:
		# Küpeşte; üstünde görünmez sınır: zıplayıp denize atlanmasın (denizin çarpışması yok, düşen suyun içinden boşluğa iniyordu)
		for ust in (1 if acik else 2):
			var h := ku if ust == 0 else 1.2
			var sn := Props.solid(g, (yan[i][0] as Vector3) + Vector3(0, h, 0), (yan[i][1] as Vector3) + Vector3(0, y + (ku * 0.5 if ust == 0 else ku + 0.6), 0), Color("5a3e26"))
			sn.get_child(0).visible = false
			sn.set_meta("no_climb", true)
			if ust == 1 or i >= 2:
				sn.set_meta("ball_through", true)      # ok görünmez sınıra saplanmasın (kıçta ayrı siper kurulur)


## Direk, çarmıh ve sancak sabit; seren ile yelken ayrı düğümde: çırpınır, öbür yana geçer, boşalınca iner. Döner: [ön, kıç]
static func yelken(g: Node3D, ayar := {}) -> Array[Node3D]:
	var l: Array[Node3D] = []
	var bay: Array = ayar.get("sancak", AYAR["sancak"])
	var ks: Array = olcu(g)["kesit"]
	for q: Array in olcu(g)["direk"]:
		var dip: Vector3 = (q[0] as Vector3) + _guv(g)
		var h: float = q[1]
		Mutfak.direkler(g, [[dip - Vector3(0, 0.2, 0), dip + Vector3(0, h, 0), 0.03 + h * 0.011, 0.0, null, true]], Color("5f442c"), int(h * 7.0))
		var car: Array = []
		for sx: float in [-1.0, 1.0]:
			var alt: Array = []
			for k in 3:
				var z := dip.z + 0.15 + k * h * 0.055
				alt.append(Vector3(sx * (Gemi.kesit_al(ks, z).x + 0.05), Gemi.kesit_al(ks, z).y + 0.03, z))
			car.append([dip + Vector3(0, h * 0.9, 0), alt])
		Gemi.carmih(g, car, 0.016)
		preload("res://scripts/world/ist/kumas.gd").bayrak(g, dip + Vector3(0, h + 0.02, 0), Vector3.BACK, 1.35, 0.85, bay[0], bay[1], 8, "Sancak", 0.0, bay[2])
		var sr := Node3D.new()
		sr.name = "Seren%d" % l.size()
		sr.position = dip + Vector3(0, h * 0.7, 0.2)
		g.add_child(sr)
		# Yelken baş hizasının üstünde (alt kenarı güverteden ~2.6 m yukarıda): güvertede konuşanları örtmesin
		var sd := Vector3(0, 0.574, 0.819) * h * 0.55
		var a := Vector3(0.1, 0, 0) - sd
		var b := Vector3(0.1, 0, 0) + sd
		Mutfak.direkler(sr, [[a, b, 0.035 + h * 0.0045]], Color("5f442c"), int(h * 7.0) + 1)
		var bez := Node3D.new()      # yalnız bez: söner, öbür yana geçer (seren kalınlığını yitirmesin)
		bez.name = "Bez"
		sr.add_child(bez)
		Gemi.latin(bez, a.lerp(b, 0.03) - Vector3(0, 0.05, 0), a.lerp(b, 0.97) - Vector3(0, 0.05, 0), Vector3(0.1, 2.65 - h * 0.7, b.z + 0.02 * h), Vector3(h * 0.09, 0, 0))
		sr.set_meta("seren", [a, b])
		l.append(sr)
	return l


const BAS_PAYI := 2.7      # inen serenin ucu güverteden en az bu kadar yukarıda kalır (sarılı bez gözün önüne düşüyordu)

## Yelkenler serene sarılır, seren biraz iner: yanaşırken ve bağlıyken. Döner: ön yelkenin toplanan köşesi (g yereli, halatın yeni ucu)
static func yelken_sar(serenler: Array[Node3D], iner := 0.9) -> Vector3:
	for sr in serenler:
		if sr.has_node("Sarili"):
			continue
		var u: Array = sr.get_meta("seren")
		var alt := Vector3(0, 0.12, 0)
		(sr.get_node("Bez") as Node3D).visible = false
		var uc := sr.position.y + minf((u[0] as Vector3).y, (u[1] as Vector3).y)
		sr.position.y -= clampf(uc - (_guv(sr.get_parent()).y + BAS_PAYI), 0.0, iner)
		Gemi.sarili(sr, (u[0] as Vector3).lerp(u[1], 0.04) - alt, (u[0] as Vector3).lerp(u[1], 0.96) - alt, 0.15, Color("d3c6a6")).name = "Sarili"
	var on: Array = serenler[0].get_meta("seren")
	return serenler[0].position + (on[0] as Vector3).lerp(on[1], 0.6)


## On iki kişi: kaptan ve on bir tayfa (AYAR "tayfa", "kaptan"). Model ve doku sabit: aynı ayar her yerde aynı adamları kurar.
## Döner: {"kaptan", "crew" (5), "ek" (6)}. sinif: Person'dan türetilmiş tayfa (vurulunca sinen gibi)
static func kisiler(g: Node3D, sinif: GDScript = null, ayar := {}) -> Dictionary:
	var crew: Array[Person] = []
	var ek: Array[Person] = []
	var ty: Dictionary = (AYAR["tayfa"] as Dictionary).merged(ayar.get("tayfa", {}), true)
	var yerler: Array = olcu(g)["tayfa"]
	for i in yerler.size():
		var oz: Dictionary = (ty["kisi"] as Dictionary).merged({"coat": ty["renk"][i % ty["renk"].size()], "beard": i % 2 == 0})
		var c: Person = sinif.new(oz) if sinif else Person.new(oz)
		c.set_meta("gderi_tip", ty["tip"])
		if ty["modeller"].is_empty():
			DON.tayfa(c, i, ty["latin"])
		else:
			c.set_meta("gderi_model", ty["modeller"][i % ty["modeller"].size()])
		c.set_meta("gderi_sabit", true)
		c.set_meta("gderi_tohum", i * 5)
		c.set_meta("no_talk", true)
		c.set_meta("no_chat", true)
		c.position = (yerler[i][0] as Vector3) + _guv(g)
		c.rotation.y = yerler[i][1]
		g.add_child(c)
		(crew if i < 5 else ek).append(c)
	var ka: Dictionary = (AYAR["kaptan"] as Dictionary).merged(ayar.get("kaptan", {}), true)
	var k := Person.new(ka["kisi"])
	if ka["ses"] != "":
		k.set_meta("spk", ka["ses"])
	k.set_meta("gderi_model", ka["model"])
	k.set_meta("gderi_sabit", true)
	k.set_meta("gderi_tohum", 0)
	k.position = (olcu(g)["kaptan"][0] as Vector3) + _guv(g)
	k.rotation.y = olcu(g)["kaptan"][1]
	g.add_child(k)
	if ayar.get("ters_sarik", AYAR["ters_sarik"]):
		for p: Person in [k, crew[0], crew[2], ek[3]]:
			ters_sarik(p)
	return {"kaptan": k, "crew": crew, "ek": ek}


## "Sarıklar ters sarılmış" (19o): sarığın ucu arkaya değil, alnın yanından öne sarkar. Uç, modelin kendi yüzeyinin 1 cm önünden iner
static func ters_sarik(p: Person) -> void:
	var gd: Node = null
	for i in 600:
		if not is_instance_valid(p) or not p.is_inside_tree():
			await (Engine.get_main_loop() as SceneTree).process_frame
			if not is_instance_valid(p):
				return
			continue
		gd = p.get_node_or_null("GDeri")
		if gd != null and gd.giyili():
			break
		await p.get_tree().process_frame
		if not is_instance_valid(p):
			return
	if gd == null or not gd.giyili():
		return
	var sk: Skeleton3D = gd.skel
	var bas := sk.find_bone("Head")
	if bas < 0:
		return
	# Yüzey: bacak ve kol dışında kalan köşelerin, ucun ineceği dar şeritteki en öndeki noktası (model +x'e bakar, boyu 1).
	# Uç şakaktan iner, gözü kapatmaz
	var z0 := 0.047
	var kat := {}
	var bez: Material = null      # sarığın kendi kumaşı: aynı boya, aynı ışık (düz, soğuk beyaz şerit karton gibi duruyordu)
	var uv0 := Vector2.ZERO
	var en_on := Vector2(-1.0, 0.0)
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null:
			continue
		for yz in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(yz)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV] if ar[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			for n in v.size():
				var q := v[n]
				if q.y > 0.66 and absf(q.z - z0) < 0.016 and q.x > 0.0:
					var k := int(q.y * 50.0)
					kat[k] = maxf(float(kat.get(k, 0.0)), q.x)
				if q.y > 0.945 and q.x > 0.0 and absf(q.z - z0) < 0.02 and q.x > en_on.x and uv.size() > n:
					en_on = Vector2(q.x, q.y)
					uv0 = uv[n]
					bez = mi.get_active_material(yz)
	if kat.is_empty():
		return
	var ust: int = kat.keys().max()
	var y0 := (ust - 1.5) / 50.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var once: Array = []
	var x := 0.0
	const SUT := 9
	for i in 13:
		var y := y0 - i * 0.0135
		var h := float(kat.get(int(y * 50.0), 0.0))
		x = maxf(h + 0.005, x - 0.0045)      # kaşın ve yanağın üstünden düz iner, içeri kıvrılmaz
		var en := lerpf(0.0125, 0.0175, smoothstep(0.0, 8.0, i)) + 0.0015 * sin(i * 0.9)
		var sira: Array = []
		for j in SUT:
			var u := float(j) / (SUT - 1) * 2.0 - 1.0
			var kiv := 0.0032 * sin(u * 7.5 + i * 0.22) + 0.0012 * sin(u * 13.0 - i * 0.5)      # boyuna kumaş kıvrımları
			var uc_y := 0.004 * sin(u * 5.0) if i == 12 else 0.0
			sira.append([Vector3(x + kiv - 0.006 * u * u, y + uc_y, z0 + en * u + 0.002 * sin(i * 0.55)), uv0 + Vector2(u * 0.0006, i * 0.0002)])
		if not once.is_empty():
			for j in SUT - 1:
				for t: Array in [once[j], sira[j], once[j + 1], once[j + 1], sira[j], sira[j + 1]]:
					st.set_uv(t[1])
					st.add_vertex(t[0])
		once = sira
	st.index()
	st.generate_normals()
	st.generate_tangents()
	if bez == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("b9ad96")
		m.roughness = 0.95
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		bez = m
	var uc := MeshInstance3D.new()
	uc.name = "TersSarikUcu"
	uc.mesh = st.commit()
	uc.material_override = bez
	var ba := BoneAttachment3D.new()
	ba.name = "TersSarik"
	ba.bone_name = "Head"
	sk.add_child(ba)
	uc.transform = sk.get_bone_global_rest(bas).affine_inverse()
	ba.add_child(uc)


## İşler: kişinin elleri gerçekten bir şeyde. İp kişiyle birlikte kalkar (birak)
static func birak(p: Person) -> void:
	if not is_instance_valid(p):
		return
	Stage.grip_release(p)
	var ip = p.get_meta("is_ip") if p.has_meta("is_ip") else null
	if is_instance_valid(ip):
		(ip as Node).queue_free()
	p.remove_meta("is_ip")
	p.set_activity("")
	p.look_target = null


static func _ip_kur(p: Person, g: Node3D, noktalar: Array, r := 0.02) -> void:
	var ip := Stage.rope(g, noktalar[0], noktalar[-1], 0.0, r)
	Stage.rope_to(ip, noktalar)
	p.set_meta("is_ip", ip)


## Yekede: iki eli dümen kolunda
static func yekede(g: Node3D, p: Person) -> void:
	var o: Dictionary = _ise(g, p, "yeke")
	Stage.grip_hold(p, g, o["tut"], -1.0, 0.0, {"eksen": o["eksen"], "r": 0.036})


## Kıç yelkenin iskotası: yelkenin köşesinden iki eline, oradan küpeştedeki babaya
static func iskotada(g: Node3D, p: Person) -> void:
	var ip: Array = _ise(g, p, "iskota")["ip"]
	_ip_kur(p, g, ip, 0.016)
	Stage.grip_hold(p, g, [ip[1], ip[2]], -1.0, -0.06, {"r": 0.018})


## Ön direğin kandilisası: seren halatına asılan adam (yan: +1 sancak, −1 iskele)
static func kandilisada(g: Node3D, p: Person, yan := 1.0) -> void:
	var ip: Array = (_ise(g, p, "kandilisa", yan)["ip"] as Array).map(func(v: Vector3) -> Vector3: return v * Vector3(yan, 1, 1))
	_ip_kur(p, g, ip, 0.016)
	Stage.grip_hold(p, g, [ip[1], ip[2]], -1.0, -0.08, {"eksen": Vector3.UP, "r": 0.018})


## Kişiyi eski işinden alıp o işin yerine koyar. Döner: işin satırı
static func _ise(g: Node3D, p: Person, ad: String, yan := 1.0) -> Dictionary:
	var o: Dictionary = olcu(g)["is"][ad]
	birak(p)
	p.position = (o["yer"] as Vector3) * Vector3(yan, 1, 1) + _guv(g)
	p.rotation.y = float(o["yon"]) * yan
	return o


## İki elinde kendir kangalı (10g ve 17'deki gibi)
static func kangalda(p: Person) -> void:
	birak(p)
	var h := Node3D.new()
	h.name = "Kangal"
	h.position = Vector3(0, 1.02, 0.34)
	h.rotation = Vector3(-0.35, 0, 0)
	p.add_child(h)
	if EsyaModel.k38_el(h, "halat_kangali") == null:
		h.queue_free()
		return
	p.set_meta("is_ip", h)
	Stage.grip_hold(p, h, [Vector3(-0.186, 0.02, 0), Vector3(0.186, 0.02, 0)], -1.0, 0.0, {"eksen": Vector3.UP, "r": 0.028})


## Çömelmiş, önündeki halatı roda ediyor: ip kangaldan iki elinden geçer (elleri boştu, halat yerdeydi)
static func rodada(g: Node3D, p: Person) -> void:
	birak(p)
	p.set_activity("crouch")
	var kok := Node3D.new()
	g.add_child(kok)
	kok.position = p.position
	kok.rotation.y = p.rotation.y
	Stage.rope_coil(kok, Vector3(0.05, 0.01, 0.62), 0.24, 4.0, 0.024)
	var ip := Stage.rope(kok, Vector3.ZERO, Vector3.UP, 0.0, 0.02)
	Stage.rope_to(ip, [Vector3(0.24, 0.07, 0.66), Vector3(0.13, 0.62, 0.4), Vector3(-0.13, 0.58, 0.4), Vector3(-0.3, 0.05, 0.42), Vector3(-0.42, 0.03, 0.1)])
	p.set_meta("is_ip", kok)
	Stage.grip_hold(p, p, [Vector3(0.13, 0.62, 0.4), Vector3(-0.13, 0.58, 0.4)], -1.0, 0.0, {"eksen": Vector3.RIGHT, "r": 0.02})


## Gece seyri: yekede biri, iskotada biri, kandilisada biri, halat işinde ikisi, başta çömelmiş iki göz; dördü küpeştede `bak`ı gözler
static func gece_isleri(g: Node3D, crew: Array[Person], ek: Array[Person], bak: Node3D) -> void:
	yekede(g, ek[4])
	iskotada(g, ek[5])
	kandilisada(g, crew[3])
	kangalda(crew[1])
	rodada(g, crew[4])
	ek[0].set_activity("crouch")
	ek[1].set_activity("crouch")
	for p: Person in [crew[0], crew[2], ek[3]]:
		p.look_target = bak

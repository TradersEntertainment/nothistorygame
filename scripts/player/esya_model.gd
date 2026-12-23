class_name EsyaModel
extends RefCounted
## G28: oyuncunun eşyaları (çanta, cep, kumanda, Büro makinesi, top doldurma parçaları, gösterilen eşyalar) Tripo
## modeliyle. Anahtar `GModel.acik()` (0.99.136'dan beri varsayılan açık; GMODEL=0, --gmodel=0 kapatır); kapalıyken
## bütün çağıranlar bugünkü prosedürel yolu bit bit aynı kurar (bu dosyaya hiç girmez).
##
## Oturtma (G28 DÜZELTME 19): model, eski prosedürel eşyanın kutusuna oturtulur. Kök düğümün kökeni, eksenleri ve boyu
## değişmez: tutuş tablosu (HandRig.GRIPS), elden ele ölçekler, eşyaya eklenen alev/şerit/ışık noktaları, telefon ekranı
## eskisi gibi tutar. Gerçek boy kullanılmaz (eşyalar bilerek iri, items.gd başı).
##   e: eşyanın X, Y, Z eksenlerinin model uzayındaki karşılığı (modelin ana eksenleri; tools/model/profil2.py ve
##      _kanit_tolga28/olcu/ temel bileşen ölçümü). Eğik gelen modellerde (selfie, bant) bu vektörler eğiktir.
##   k: hangi eksenler kutuya eşitlenir (1) ya da tekdüze ölçeği izler (0). Hepsi 0 ise en uzun eksen eşitlenir.
##   y: "taban" (en alt kutu tabanında; köken tabanda olan eşyalar) ya da "merkez" (köken ortada: top parçaları).
## Malzeme dokulu, toon, kontursuz (DÜZELTME 20: Props.strip_outlines dokuyu düz renge çeviriyordu; burada kontur yok).

const Kavrama := preload("res://scripts/npc/kavrama.gd")
const DIZIN := "res://assets/models/g/esya/%s.glb"

const TABLO := {
	# Çanta eşyaları. Telefon: ekran +Y'de, üst ucu (çentik) -Z'de (PhoneScreen'in yazı yönü); arkadaki halka tutacak
	# avuca doğru kalır, üst yüz eski ekranın yüksekliğinde (kutu)
	"phone": {"m": "esya_telefon", "e": [Vector3(0, 0, -1), Vector3(1, 0, 0)], "k": Vector3(1, 1, 1),
		"kutu": AABB(Vector3(-0.08, -0.008, -0.15), Vector3(0.16, 0.032, 0.3))},
	"lighter": {"m": "esya_cakmak_kirmizi", "e": [Vector3(-0.49, 0, 0.87), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0)},
	"book": {"m": "esya_tarih_kitabi", "e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1)},
	"chickpeas": {"m": "esya_leblebi_kesesi", "e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 0, 1)},
	"powerbank": {"m": "esya_powerbank", "e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1)},
	"tape": {"m": "esya_koli_bandi", "e": [Vector3(0, 0, 1), Vector3(1, 0, 0)], "k": Vector3(1, 0, 1)},
	"thermos": {"m": "esya_termos_kirmizi", "e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0)},
	# Selfie çubuğu modelde çapraz (ana eksen): kamera ucu +X'e (eskisinde kamera +X 0,42'de)
	"selfie": {"m": "esya_selfie_kamerali", "e": [Vector3(-0.58, 0.44, 0.69), Vector3(0, 1, 0)], "k": Vector3(1, 0, 0)},
	"cologne": {"m": "esya_kolonya", "e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0)},
	# Cep eşyaları (kâğıtlar dik, yüzü +Z; mühür sağ altta)
	"spare_fez": {"m": "esya_yedek_fes", "e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0)},
	"guest_pass": {"m": "esya_misafir_izni", "e": [Vector3(0, 0, -1), Vector3(-1, 0, 0)], "k": Vector3(1, 1, 0)},
	"tezkire": {"m": "esya_tezkire_acik", "e": [Vector3(0, 0, -1), Vector3(-1, 0, 0)], "k": Vector3(1, 1, 0)},
}

## Tarih kitabı modelinin kapak rengi (dokudan ölçüldü: en sık mavi 0x5080b0 kümesi): açık kitap (Items.open_book) bununla aynı mavi.
const KITAP_KAPAK := Color("5584b8")

static var _ps := {}          # model adı -> PackedScene
static var _ag := {}          # model adı -> [PackedVector3Array köşeler (model kökü uzayında)]
static var _malz := {}        # model adı|yüzey -> Material
static var yukleme_us := 0    # ilk yüklemelerin toplam süresi (rapor)
static var _istek := {}       # iş parçacığında yüklenen modeller


static func acik() -> bool:
	# 0.99.136: eşya modelleri kişi modellerinden (GDeri, deneme anahtarı) bağımsız, öbür gerçek modellerle birlikte
	# varsayılan açık (GModel: GMODEL=0 / --gmodel=0 kapatır; kapalıyken prosedürel yol bit bit aynı).
	return GModel.acik()


static func dosya(ad: String) -> String:
	return ("res://assets/models/g/%s.glb" % ad) if "/" in ad else DIZIN % ad


static func var_mi(ad: String) -> bool:
	return ResourceLoader.exists(dosya(ad))


## Çanta/cep eşyasının modeli var mı (anahtar açık, tabloda ve dosya yerinde)
static func esya_var(id: String) -> bool:
	return acik() and TABLO.has(id) and var_mi(str(TABLO[id]["m"]))


## Kaynakları önceden yükler (bölüm kurulurken: eşya değişiminde ilk yükleme takılması olmasın, DÜZELTME 34)
static func on_yukle(adlar: Array) -> void:
	# 0.99.138: başsız kipte (testler, CI) iş parçacığında yükleme yok: sahte çizicinin ağ kaydı (RID_Owner) iş parçacığına
	# dayanıklı değil; ana iş parçacığı bölümü kurarken yükleyici ağ ayırınca çöküyordu (15 =sealed altı koşuda bir,
	# "Attempting to initialize the wrong RID"). Gerçek çizicide kayıt korumalı; oyunda önden yükleme sürer.
	if DisplayServer.get_name() == "headless":
		return
	for a in adlar:
		var ad := str(TABLO[a]["m"]) if TABLO.has(a) else str(a)
		# İş parçacığında (ana iş parçacığı kurucuyu sürdürür; load() süren yüklemeyi bekler)
		if var_mi(ad) and not _ps.has(ad) and not _istek.has(ad):
			_istek[ad] = true
			ResourceLoader.load_threaded_request(dosya(ad), "", true)


static func _sahne(ad: String) -> PackedScene:
	var ps: PackedScene = _ps.get(ad)
	if ps == null:
		var t0 := Time.get_ticks_usec()
		ps = ResourceLoader.load_threaded_get(dosya(ad)) if _istek.has(ad) else load(dosya(ad))
		_ps[ad] = ps
		yukleme_us += Time.get_ticks_usec() - t0
	return ps


## Modelin bütün köşeleri, model kökü uzayında (düğüm dönüşümleriyle). Önbellekli.
static func _koseler(ad: String) -> PackedVector3Array:
	if _ag.has(ad):
		return _ag[ad]
	var n := _sahne(ad).instantiate() as Node3D
	var out := PackedVector3Array()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != n:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var m := (mi as MeshInstance3D).mesh
		for s in m.get_surface_count():
			var v: PackedVector3Array = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for q in v:
				out.append(t * q)
	n.free()
	_ag[ad] = out
	return out


## Eksen eşlemesinden model → eşya dönüşü (satırlar e[0..2]).
static func _donus(e: Array, ad: String, opts_eksen := "") -> Basis:
	if e.size() >= 2:
		var x: Vector3 = (e[0] as Vector3).normalized()
		var y: Vector3 = (e[1] as Vector3).normalized()
		var z: Vector3 = x.cross(y).normalized()
		y = z.cross(x).normalized()
		return Basis(x, y, z).transposed()
	var R := _ana_eksen(_koseler(ad))
	if str(opts_eksen) in ["y", "-y"]:
		# Ana eksen eşyanın Y'si (dik sap: harbi), kalın uç +Y'de
		var u := Vector3(R.x.x, R.y.x, R.z.x)
		var lo := INF
		var hi := -INF
		for q in _koseler(ad):
			lo = minf(lo, q.dot(u))
			hi = maxf(hi, q.dot(u))
		var w_lo := 0.0
		var w_hi := 0.0
		for q in _koseler(ad):
			var t := q.dot(u)
			var dik := (q - u * t).length()
			if t < lo + (hi - lo) * 0.12:
				w_lo = maxf(w_lo, dik)
			elif t > hi - (hi - lo) * 0.12:
				w_hi = maxf(w_hi, dik)
		# Eksen iki uç diliminin ağırlık merkezlerinden (temel bileşen kalın başa doğru eğilir: 2,7 m'lik sapta birkaç
		# derece, kutu 20 cm kalınlaşıyordu)
		var c_lo := Vector3.ZERO
		var c_hi := Vector3.ZERO
		var n_lo := 0
		var n_hi := 0
		for q in _koseler(ad):
			var t := q.dot(u)
			var f := (t - lo) / maxf(hi - lo, 1e-6)
			# Uçlardaki baş ve topuz dışında, sapın iki yerindeki kesit merkezleri
			if f > 0.15 and f < 0.3:
				c_lo += q
				n_lo += 1
			elif f > 0.7 and f < 0.85:
				c_hi += q
				n_hi += 1
		if n_lo > 0 and n_hi > 0:
			u = (c_hi / n_hi - c_lo / n_lo).normalized()
		if (w_lo > w_hi) != (str(opts_eksen) == "-y"):      # "-y": ince uç (bıçağın ucu) +Y'de
			u = -u
		var side := Vector3.UP.cross(u)
		if side.length() < 0.1:
			side = Vector3.RIGHT
		side = side.normalized()
		var zz := side.cross(u).normalized()
		return Basis(side, u, zz).transposed()
	return R


## Eksen verilmediyse: ana eksen (en uzun) eşyanın X'i, ikincisi Y'si (temel bileşen; eğik model düzelir).
static func _ana_eksen(v: PackedVector3Array) -> Basis:
	var c := Vector3.ZERO
	for q in v:
		c += q
	c /= maxf(v.size(), 1)
	var m := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
	for q in v:
		var d := q - c
		for i in 3:
			for j in 3:
				m[i][j] += d[i] * d[j]
	var ax: Array = []
	var mm := Basis(Vector3(m[0][0], m[1][0], m[2][0]), Vector3(m[0][1], m[1][1], m[2][1]), Vector3(m[0][2], m[1][2], m[2][2]))
	for k in 2:
		var u := Vector3(0.577, 0.577, 0.577) if k == 0 else Vector3(0.577, -0.577, 0.3)
		for it in 60:
			u = mm * u
			if k == 1:
				u -= ax[0] * u.dot(ax[0])
			u = u.normalized()
		ax.append(u)
	var x: Vector3 = ax[0]
	var y: Vector3 = ax[1]
	if y.y < 0.0:
		y = -y
	var z := x.cross(y).normalized()
	return Basis(x, y, z).transposed()


static var _kutu := {}        # eşya id -> eski prosedürel eşyanın kutusu


## Çanta/cep eşyası (Items.build'in model yolu): eski eşyanın kutusuna oturtulmuş model ve eşyanın kendi ekleri
## (yazı levhaları). Modeli yoksa null (çağıran prosedürele döner).
static func esya(id: String) -> Node3D:
	if id == "cube":
		return kup()
	if not esya_var(id):
		return null
	var d: Dictionary = TABLO[id]
	if not _kutu.has(id):
		var eski := Items.prosedurel(id)
		_kutu[id] = kutu(eski)
		eski.free()
	var n := kur(str(d["m"]), d.get("kutu", _kutu[id]), d)
	n.name = "Item_" + id
	_ekler(id, n)
	return n


## Eşyanın üstündeki yazılar ve işaretler (Tripo modelinde yazı yok, DÜZELTME 23): bugünkü Props.label yazıları ve
## çizgileri, modelin yüzüne oturan ince levhanın üstünde.
static func _ekler(id: String, n: Node3D) -> void:
	match id:
		"chickpeas":
			# Leblebicinin mürekkep baskısı (kesenin ön yüzüne yapıştırılmış kâğıt etiket)
			var ink := Color("6e2a1c")
			var lv := levha(n, Vector2(0, 0.105), Vector2(0.105, 0.072), Color("d9b98c"))
			Props.label(lv, "LEBLEBİ", Vector3(0, 0.02, 0.0019), 15, ink, Vector3.ZERO, 0.095)
			var cz := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(0.08, 0.003, 0.0006)
			cz.mesh = cb
			cz.material_override = _duz(ink)
			cz.position = Vector3(0, -0.005, 0.0019)
			lv.add_child(cz)
			Props.label(lv, "ÇORUM", Vector3(0, -0.022, 0.0019), 8, ink, Vector3.ZERO, 0.06)
		"guest_pass":
			# Theodoros'un üç satır Rumcası (mühür modelde, sağ altta)
			var lv := levha(n, Vector2(-0.02, 0.07), Vector2(0.105, 0.05), Color("e6d2a4"))
			for k in 3:
				_cizgi(lv, Vector3(0.09 - k * 0.018, 0.005, 0.0006), Vector3(0.005 - k * 0.009, 0.012 - k * 0.012, 0.0019), Color("5a4a3a"))
		"tezkire":
			# Tuğra (altın; iki ilmek, üç dikey, bir yatay) ve dört satır (mühür modelde)
			var lv := levha(n, Vector2(0.0, 0.125), Vector2(0.09, 0.085), Color("ede2c6"))
			var gold := Color("c8a040")
			for rr in [[0.011, 0.019], [0.007, 0.013]]:
				var ring := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = rr[0]
				tm.outer_radius = rr[1]
				tm.rings = 16
				ring.mesh = tm
				ring.scale = Vector3(1, 0.08, 1)
				ring.rotation_degrees = Vector3(90, 0, 0)
				ring.material_override = _duz(gold)
				ring.position = Vector3(-0.022, 0.03, 0.0019)
				lv.add_child(ring)
			for k in 3:
				_cizgi(lv, Vector3(0.003, 0.04, 0.0006), Vector3(k * 0.009, 0.04, 0.0019), gold)
			_cizgi(lv, Vector3(0.05, 0.003, 0.0006), Vector3(0.012, 0.017, 0.0019), gold)
			for k in 4:
				_cizgi(lv, Vector3(0.075, 0.004, 0.0006), Vector3(0, -0.015 - k * 0.0145, 0.0019), Color("3a3028"))


static func _cizgi(p: Node3D, boy: Vector3, at: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = boy
	m.mesh = b
	m.material_override = _duz(c, 0.95)
	m.position = at
	p.add_child(m)


## Rubik küpü (KARAR 2: prosedürel kalır, katmanları döner): siyah plastik gövde, kenarları yuvarlatılmış renkli
## çıkartmalar. Kutu yasağının istisnası (eşyanın kendisi küp). Boyu ve kökü eskisiyle aynı (0,186 m, köken tabanda).
static func kup() -> Node3D:
	if not acik():
		return null
	var n := Node3D.new()
	n.name = "Item_cube"
	var gov := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.184
	gov.mesh = bm
	gov.material_override = _duz(Color("141416"), 0.55)
	gov.position = Vector3(0, 0.124, 0)
	n.add_child(gov)
	var faces := [Color("f2c230"), Color("2e7d32"), Color("c62828"), Color("1565c0"), Color("f4f2ec"), Color("ef6c00")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var plate := _yuvarlak_levha(0.05, 0.0085, 0.0024)
	var c0 := Vector3(0, 0.124, 0)
	for f in 6:
		var nrm: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD][f]
		var b := Basis.looking_at(-nrm, Vector3.UP if absf(nrm.y) < 0.5 else Vector3.BACK)
		for i in 9:
			var m := MeshInstance3D.new()
			m.mesh = plate
			m.material_override = _duz(faces[rng.randi_range(0, 5)], 0.75)
			var lp := Vector3(((i % 3) - 1) * 0.0615, ((i / 3) - 1) * 0.0615, 0.0)
			m.transform = Transform3D(b, c0 + nrm * 0.0925 + b * lp)
			n.add_child(m)
	return n


static func _duz(c: Color, r := 0.8) -> StandardMaterial3D:
	var key := "duz|%s|%s" % [c.to_html(), r]
	var m: StandardMaterial3D = _malz.get(key)
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_color = c
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_TOON
		m.roughness = r
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_malz[key] = m
	return m


## W20 FX-E (#5, 3 Hikmet çay tepsisi): yuvarlak alüminyum çay tepsisi (düz taban, taban kenarında dövme halka, yuvarlak
## köşeden hafif açılan kenar, kıvrık dudak). Döner kesit (48 dilim, yumuşak normaller): Props.box levhanın (KUTU) yerine.
## Katalogda tek başına tepsi yok (edirne_bakir_sini ayaklı ve üstünde ibrik/fincanla, otag_ici_sofra ayaklı sofra); bu
## yüzden kesit burada. Kökü tabanın altının ortası (y = 0, üst yüzü +y); r dudağın iç yarıçapı.
static func cay_tepsisi(r := 0.17) -> MeshInstance3D:
	var key := "tepsi|%s" % r
	var am: ArrayMesh = _ag.get(key)
	if am == null:
		# Kesit (yarıçap, yükseklik), üst yüzden dışa, dudaktan aşağı, alttan içe
		var pr: Array[Vector2] = [Vector2(0.0, 0.0025), Vector2(r * 0.56, 0.0025), Vector2(r * 0.6, 0.004), Vector2(r * 0.64, 0.0025),
			Vector2(r * 0.84, 0.0025), Vector2(r * 0.9, 0.0035), Vector2(r * 0.935, 0.008), Vector2(r * 0.965, 0.016),
			Vector2(r * 0.99, 0.021), Vector2(r * 1.02, 0.0225), Vector2(r * 1.045, 0.0205), Vector2(r * 1.05, 0.0175),
			Vector2(r * 1.03, 0.0165), Vector2(r * 0.985, 0.0135), Vector2(r * 0.95, 0.006), Vector2(r * 0.91, 0.0008),
			Vector2(r * 0.86, 0.0), Vector2(0.0, 0.0)]
		var n := pr.size()
		var nr: Array[Vector2] = []
		for i in n:
			var a := pr[maxi(i - 1, 0)]
			var b := pr[mini(i + 1, n - 1)]
			var d := (b - a).normalized()
			nr.append(Vector2(-d.y, d.x))
		var dilim := 48
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in dilim:
			var t0 := TAU * j / dilim
			var t1 := TAU * (j + 1) / dilim
			for i in n - 1:
				var q := [[i, t0], [i + 1, t0], [i + 1, t1], [i, t0], [i + 1, t1], [i, t1]]
				for e: Array in q:
					var k: int = e[0]
					var t: float = e[1]
					st.set_normal(Vector3(nr[k].x * cos(t), nr[k].y, nr[k].x * sin(t)).normalized())
					st.add_vertex(Vector3(pr[k].x * cos(t), pr[k].y, pr[k].x * sin(t)))
		am = st.commit()
		_ag[key] = am
	var mi := MeshInstance3D.new()
	mi.name = "Tepsi"
	mi.mesh = am
	mi.material_override = _duz(Color("c3c6cc"), 0.35)
	return mi


## W20 FX-E onarım (#5; çürütücü: "tepsi onaylı model değil, prosedürel beyaz disk, TEK GÖRSEL DİL"): çay tepsisi onaylı
## edirne_bakir_sini modelinin (dövme bakır sini) KENDİ tepsisidir. Modelde sini ayaklığın üstünde, üstünde ibrik ve iki fincan
## (tek ağ, tek doku); bu yüzden ağdan yalnız sininin düz kenar bandı, yükselen kenarı ve dudağı alınır (üç köşesi de eksenden
## SINI_IC'ten uzak, yüksekliği SINI_Y bandında üçgenler; ölçüm: kenar bandı r 0,36-0,44 y -0,013..-0,003, kenar r 0,44-0,48,
## dudak 0,042; ayaklık y < -0,2, ibrik/fincan r < 0,3). İbriğin oturduğu ortada modelde tepsi yüzü yok: kenar bandının iç
## sınırından ortaya bir yelpazeyle kapanır; her dilim sınırdaki kenarın kendi doku koordinatlarını alır (bakırın dövme dokusu
## ışınsal sürer, aynı doku). Malzeme öbür eşya modelleri gibi (_malzeme, toon). Dış yarıçap r × 1,05; kök tabanın altının
## ortası (üst yüzü +y). Döner: tepsi düğümü (ya da model yoksa null: çağıran prosedürel yola düşer)
const SINI := "edirne/edirne_bakir_sini"
const SINI_IC := 0.33
const SINI_Y := Vector2(-0.06, 0.07)

static func sini_tepsi(r := 0.165) -> Node3D:
	if not acik() or not var_mi(SINI):
		return null
	var key := "sini_tepsi|%s" % r
	var am: ArrayMesh = _ag.get(key)
	if am == null:
		var kok := _sahne(SINI).instantiate() as Node3D
		var mis := kok.find_children("*", "MeshInstance3D", true, false)
		if mis.is_empty():
			kok.free()
			return null
		var src := (mis[0] as MeshInstance3D).mesh
		var a := src.surface_get_arrays(0)
		var malz := src.surface_get_material(0)
		kok.free()
		var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var UVs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var NR: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var IX: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if IX.is_empty():
			for i in V.size():
				IX.append(i)
		# Ağın kendi ölçüsü (en büyük yatay yarıçap): eşikler 1 birim genişliğe göre
		var R := 0.0
		for v in V:
			R = maxf(R, Vector2(v.x, v.z).length())
		if R < 0.001 or UVs.size() != V.size():
			return null
		var bir := R / 0.497
		var ic := SINI_IC * bir
		var ust := Vector3.ZERO
		var cikis_v := PackedVector3Array()
		var cikis_n := PackedVector3Array()
		var cikis_uv := PackedVector2Array()
		# Kaynak köşeyi konumuyla birleştir (kenar sayımı); kenar -> [kaynak a, kaynak b, kaç kez]
		var kimlik := {}
		var kid := func(i: int) -> int:
			var q := V[i]
			var kk := Vector3i(roundi(q.x * 10000.0), roundi(q.y * 10000.0), roundi(q.z * 10000.0))
			if not kimlik.has(kk):
				kimlik[kk] = kimlik.size()
			return kimlik[kk]
		var kenar := {}
		var taban_y := 0.0
		var taban_n := 0
		for t in range(0, IX.size() - 2, 3):
			var tut := true
			for j in 3:
				var q := V[IX[t + j]]
				if Vector2(q.x, q.z).length() < ic or q.y < SINI_Y.x * bir or q.y > SINI_Y.y * bir:
					tut = false
					break
			if not tut:
				continue
			for j in 3:
				var i := IX[t + j]
				cikis_v.append(V[i])
				cikis_n.append(NR[i] if NR.size() == V.size() else Vector3.UP)
				cikis_uv.append(UVs[i])
			for j in 3:
				var i0 := IX[t + j]
				var i1 := IX[t + (j + 1) % 3]
				var k0: int = kid.call(i0)
				var k1: int = kid.call(i1)
				var ek := Vector2i(mini(k0, k1), maxi(k0, k1))
				if kenar.has(ek):
					(kenar[ek] as Array)[2] = int((kenar[ek] as Array)[2]) + 1
				else:
					kenar[ek] = [i0, i1, 1]
		# İç sınır (tek üçgende geçen, ortaya yakın kenarlar): ortaya yelpaze. Dilim, komşu üçgenin kenarı ters yönde gezer
		var sinir: Array = []
		for ek in kenar:
			var e: Array = kenar[ek]
			if int(e[2]) != 1:
				continue
			var qa := V[int(e[0])]
			var qb := V[int(e[1])]
			if maxf(Vector2(qa.x, qa.z).length(), Vector2(qb.x, qb.z).length()) < 0.43 * bir:
				sinir.append(e)
				taban_y += qa.y + qb.y
				taban_n += 2
		if sinir.size() < 12 or cikis_v.is_empty():
			return null
		taban_y /= float(taban_n)
		var orta := Vector3(0.0, taban_y, 0.0)
		for e: Array in sinir:
			var ia: int = e[0]
			var ib: int = e[1]
			for q: Array in [[V[ib], UVs[ib]], [V[ia], UVs[ia]], [orta, (UVs[ia] + UVs[ib]) * 0.5]]:
				cikis_v.append(q[0])
				cikis_n.append(Vector3.UP)
				cikis_uv.append(q[1])
		# Ölçek ve yer: dış yarıçap r × 1,05, tabanın en altı y = 0
		var en_alt := INF
		for v in cikis_v:
			en_alt = minf(en_alt, v.y)
		var olc := r * 1.05 / R
		for i in cikis_v.size():
			cikis_v[i] = Vector3(cikis_v[i].x, cikis_v[i].y - en_alt, cikis_v[i].z) * olc
		var dz: Array = []
		dz.resize(Mesh.ARRAY_MAX)
		dz[Mesh.ARRAY_VERTEX] = cikis_v
		dz[Mesh.ARRAY_NORMAL] = cikis_n
		dz[Mesh.ARRAY_TEX_UV] = cikis_uv
		am = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
		am.surface_set_material(0, malz)
		_ag[key] = am
	var n := Node3D.new()
	n.name = "Tepsi"
	var mi := MeshInstance3D.new()
	mi.name = "Sini"
	mi.mesh = am
	n.add_child(mi)
	_malzeme(n, SINI, {})
	n.set_meta("esya_tur", SINI)
	n.set_meta("esya_model", true)
	return n


## Köşeleri yuvarlatılmış kare levha (yerel XY düzleminde, kalınlık +Z'ye): küpün çıkartması.
static func _yuvarlak_levha(boy: float, r: float, t: float) -> ArrayMesh:
	var key := "levha|%s|%s|%s" % [boy, r, t]
	if _ag.has(key):
		return _ag[key]
	var pts := PackedVector2Array()
	var h := boy * 0.5 - r
	for q in 4:
		var cx := h if q in [0, 3] else -h
		var cy := h if q < 2 else -h
		for k in 5:
			var a := (q * 90.0 + k * 22.5) * PI / 180.0
			pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		# Ön yüz (+Z)
		st.set_normal(Vector3.BACK)
		st.add_vertex(Vector3(0, 0, t))
		st.add_vertex(Vector3(a.x, a.y, t))
		st.add_vertex(Vector3(b.x, b.y, t))
		# Yan
		var sn := Vector3(a.x + b.x, a.y + b.y, 0).normalized()
		st.set_normal(sn)
		st.add_vertex(Vector3(a.x, a.y, t))
		st.add_vertex(Vector3(a.x, a.y, 0))
		st.add_vertex(Vector3(b.x, b.y, 0))
		st.add_vertex(Vector3(a.x, a.y, t))
		st.add_vertex(Vector3(b.x, b.y, 0))
		st.add_vertex(Vector3(b.x, b.y, t))
	var m := st.commit()
	_ag[key] = m
	return m


## Prosedürel düğümün ağlarını modelle değiştirir: ağların kutusu ölçülür, ağ çocukları (ve yalnız ağ taşıyan alt
## düğümler) silinir, model aynı kutuya oturtulur. Yazılar (Label3D), ışıklar ve adlı düğümler (Flash gibi; keep listesi)
## kalır. Dönen: model düğümü ("GModel", n'nin çocuğu) ya da model yoksa null (n'ye dokunulmaz).
## opts: kur() ile aynı (e, k, y, kutu, golge) + "keep" (silinmeyecek çocuk adları).
static func degistir(n: Node3D, ad: String, opts := {}) -> Node3D:
	if not acik() or not var_mi(ad):
		return null
	var giden := _ilkeller(n, opts.get("keep", []))
	if giden.is_empty():
		return null
	var hedef: AABB = opts.get("kutu", _kutu_liste(n, giden))
	_ilkelleri_kaldir(n, giden)
	var inst := _sahne(ad).instantiate() as Node3D
	inst.name = "GModel"
	n.add_child(inst)
	_yerlestir(inst, ad, hedef, opts)
	_malzeme(inst, ad, opts)
	_im(n, ad)
	if K38:
		_ince_golge(n, inst)
	if not bool(opts.get("golge", true)):
		for g in inst.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return inst


## Eşyanın model adı. Tutuş türü (Kavrama.TABLO: "lamp", "pick"...) taşıyan düğümde "esya_tur" ona ait, dokunulmaz
static func _im(n: Node3D, ad: String) -> void:
	if not Kavrama.TABLO.has(str(n.get_meta("esya_tur", ""))):
		n.set_meta("esya_tur", ad)
	n.set_meta("esya_ad", ad)
	n.set_meta("esya_model", true)


static func _ilkeller(n: Node3D, keep: Array) -> Array:
	var giden: Array = []
	for c in n.get_children():
		if str(c.name) in keep or c.name == "GModel":
			continue
		if c is MeshInstance3D or (c is Node3D and not c is Light3D and not c is Label3D and _yalniz_ag(c)):
			giden.append(c)
	return giden


static func _ilkelleri_kaldir(n: Node3D, giden: Array) -> void:
	# İnce yaprak (kâğıt, kart, mektup): tutuş hesapları (GDeri._yaprak, _esya_kutu; Person.yaprak_kutu) düz levhanın kutusunu
	# ister. Modelin kıvrık köşesi kutuyu 4 mm'den 2,6 cm'ye şişiriyor, eşya yaprak sayılmıyor, el formun ortasından geçiyordu
	if not giden.is_empty():
		var k := _kutu_liste(n, giden)
		var a := k.size.min_axis_index()
		var c2 := k.size.max_axis_index()
		if a != c2 and k.size[a] <= 0.016 and k.size[c2] <= 0.4 and k.size[3 - a - c2] >= 0.05:
			n.set_meta("yaprak_k38", k)
	for c in giden:
		# Çarpışması olan ağ (Props.make_solid) silinmez, gizlenir: katılık aynı kalır
		if not (c as Node).find_children("*", "CollisionObject3D", true, false).is_empty():
			(c as Node3D).visible = false
		else:
			n.remove_child(c)
			c.queue_free()


## G38 (KUTU YASAĞI, "elde görünen ~44 eşya hâlâ ilkel kutu"): elde tutulan son ilkel eşyalar. İki yol:
## k38: katalog modeli, eski eşyanın kutusuna (degistir ile aynı seçenekler).
## k38_el: kodla yapılan model (tools/model/esya38.py → assets/models/g/esya/el/): kendi gerçek ölçüsünde ve ekseninde (+Y dik,
## +Z ön yüz); xf eşya uzayındaki yeri. Model yoksa ya da GDERI_ESYA380=1 ise n'ye dokunulmaz (null döner).
static var K38 := not OS.has_environment("GDERI_ESYA380")


## Katlı gazete, yazılı yüz +Z: dik (en X, boy Y) ve yan (açık okunur gibi yatay). Telefon: ekran +Z, üst ucu +Y; "Ekran" kalır
const GAZETE := {"e": [Vector3(0, 0, 1), Vector3(1, 0, 0)], "k": Vector3(1, 1, 0), "y": "merkez"}
const GAZETE_YAN := {"e": [Vector3(1, 0, 0), Vector3(0, 0, -1)], "k": Vector3(1, 1, 0), "y": "merkez"}
const TELEFON := {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0), "y": "merkez", "keep": ["Ekran"]}


## Çay servisi: bakır tepsi (Hikmet'inki gibi) ve üstünde n ince belli bardak (halka diziliş). Kök tepsinin altının ortası
static func cay_servisi(n: Node3D, r: float, adet: int) -> void:
	if not K38 or not acik() or not var_mi("esya_cay_bardagi"):
		return
	_ilkelleri_kaldir(n, _ilkeller(n, []))
	var t: Node3D = sini_tepsi(r)
	if t == null:
		t = cay_tepsisi(r)
	n.add_child(t)
	for k in adet:
		var a := TAU * k / adet + 0.5
		var b := kur("esya_cay_bardagi", AABB(Vector3(-0.04, 0, -0.04), Vector3(0.08, 0.085, 0.08)), {"e": _DUZ_E, "k": Vector3(0, 1, 0)})
		b.position = Vector3(cos(a), 0.0, sin(a)) * (0.0 if adet == 1 else r * 0.5) + Vector3(0, 0.004, 0)
		b.rotation.y = -a
		n.add_child(b)


## Kâse tepsisi: bakır sini tepsisi üstünde yan yana kâseler (kodla yapılan modeller). Döner: kâse düğümleri (k38 kapalıysa boş)
static func kase_tepsisi(n: Node3D, r: float, kaseler: Array) -> Array:
	if not K38 or not acik() or not var_mi("esya/el/esya_" + str(kaseler[0])):
		return []
	_ilkelleri_kaldir(n, _ilkeller(n, []))
	var t: Node3D = sini_tepsi(r)
	if t == null:
		t = cay_tepsisi(r)
	n.add_child(t)
	var o: Array = []
	for k in kaseler.size():
		var b := Node3D.new()
		b.name = "Kase%d" % k
		n.add_child(b)
		b.position = Vector3((k - (kaseler.size() - 1) * 0.5) * 0.172, 0.0375, 0)
		k38_el(b, str(kaseler[k]))
		o.append(b)
	return o


## Askerin su testisi: kök gövdenin ortası; boynundan kavranır (el boyuna, gövde altta asılı)
static func testi(jug: Node3D) -> void:
	if k38_el(jug, "testi", Transform3D(Basis.IDENTITY, Vector3(0, -0.12, 0))) == null:
		return
	jug.position += Vector3(0, 0.05, -0.03)         # boyun avuçta
	jug.set_meta("esya_tur", "testi")


## Balıkçının oltası: katalogdaki kamış, sap elde (kök), uç yerel +Y'de; misina ilkeldeki gibi kamışın ucundan sarkar
static func olta(rod: Node3D) -> void:
	if not K38 or not acik() or not var_mi("esya/el/esya_olta_kamisi"):
		return
	k38_el(rod, "olta_kamisi")
	rod.set_meta("esya_tur", "sap")


static func k38(n: Node3D, ad: String, opts := {}) -> Node3D:
	return degistir(n, ad, opts) if K38 else null


## Atılan, elde tutulan taş (r: yarıçap; ilkel küre yerine kırık taş modeli)
static func tas(p: Node, r: float, at := Vector3.ZERO, bicim := Vector3(1.0, 0.8, 1.1), renk := Color("8a8478")) -> Node3D:
	var n := Node3D.new()
	p.add_child(n)
	n.position = at
	Props.ball(n, r, Vector3.ZERO, renk, bicim, 8)
	k38(n, "esya_tas", {"e": _DUZ_E, "k": Vector3(1, 1, 1), "y": "merkez"})
	return n


static func k38_el(n: Node3D, ad: String, xf := Transform3D.IDENTITY, opts := {}) -> Node3D:
	ad = "esya/el/esya_" + ad
	if not K38 or not acik() or not var_mi(ad):
		return null
	_ilkelleri_kaldir(n, _ilkeller(n, opts.get("keep", [])))
	var inst := _sahne(ad).instantiate() as Node3D
	inst.name = "GModel"
	n.add_child(inst)
	inst.transform = xf
	inst.set_meta("tam", xf)
	_malzeme(inst, ad, opts)
	_im(n, ad)
	_ince_golge(n, inst)
	return inst


## Teknenin içi: oturaklar ve ayağın bastığı döşeme, kalas modelinden (kutuydular; GOZ_K43_KOL6 md. 2). Hepsi tek çizim
## (MultiMesh, tek malzeme). Oturağın eni gövde kesitinden okunur: iki ucu tekne duvarına dayanır; oturak küpeşteden yüksekse
## ya da ortada değilse eni verilen ölçüdür ve iki ucuna döşemeye inen ayak konur.
## oturak: [[boy, orta], ...] (boy: en, kalınlık, derinlik); taban: ayağın bastığı yükseklik (NAN: ayak yok); doseme: [y, z0, z1]
## (üst yüzü y'de, boyuna tahtalar) ya da [y, z0, z1, en]. renk: tahtanın ortalama rengi.
const KALAS_BOY := Vector3(1.0, 0.0605, 0.201)            # esya_kalas'ın kendi ölçüsü
const KALAS_ORT := Color(0.18756, 0.10994, 0.06711)       # dokusunun ortalaması (doğrusal)
const TAHTA_EN := 0.21

static func tekne_ici(p: Node3D, oturak: Array, taban := NAN, renk := Color("6a4a2c"), doseme := []) -> void:
	if OS.has_environment("GDERI_OTURAK0") or not acik() or not var_mi("esya_kalas"):
		for o: Array in oturak:
			Props.box(p, o[0], o[1], renk)
		if doseme.size() > 3:
			var d: float = doseme[2] - doseme[1]
			Props.box(p, Vector3(doseme[3], 0.06, d), Vector3(0, float(doseme[0]) - 0.03, (doseme[1] + doseme[2]) * 0.5), renk)
		return
	var kesit: Array = []
	for c in p.get_children():
		if c.has_meta("kesit"):
			kesit = c.get_meta("kesit")
	var xs: Array[Transform3D] = []
	for o: Array in oturak:
		var boy: Vector3 = o[0]
		var at: Vector3 = o[1]
		var ayak := not is_nan(taban)
		if not kesit.is_empty() and absf(at.x) < 0.01:
			var hw := minf(LowPoly.ic_en(kesit, at.z - boy.z * 0.5, at.y - boy.y * 0.5), LowPoly.ic_en(kesit, at.z + boy.z * 0.5, at.y - boy.y * 0.5))
			if hw > 0.2:
				boy.x = hw * 2.0 + 0.03
				ayak = false
		xs.append(_tahta(boy, at, Basis.IDENTITY))
		var h := at.y - boy.y * 0.5 - taban if ayak else 0.0
		if h > 0.05:
			for sx: float in [-1.0, 1.0]:
				xs.append(_tahta(Vector3(h, 0.06, boy.z * 0.8), Vector3(at.x + sx * (boy.x * 0.5 - 0.1), taban + h * 0.5, at.z), Basis(Vector3.BACK, PI * 0.5)))
	if doseme.size() > 2:
		_doseme(xs, kesit, doseme)
		_dip(p, kesit, float(doseme[0]) - 0.05, renk.darkened(0.55))
	if xs.is_empty():
		return
	var inst := _sahne("esya_kalas").instantiate() as Node3D
	var dg := Color(renk).srgb_to_linear()
	var ton := Color(minf(dg.r / KALAS_ORT.r, 2.2), minf(dg.g / KALAS_ORT.g, 2.2), minf(dg.b / KALAS_ORT.b, 2.2)).linear_to_srgb()
	_malzeme(inst, "esya_kalas", {"ton": ton})
	var ag := inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var agx := Transform3D.IDENTITY
	var n: Node = ag
	while n != null:
		agx = (n as Node3D).transform * agx
		n = n.get_parent()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ag.mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i] * agx)
	var y := MultiMeshInstance3D.new()
	y.name = "TekneIci"
	y.multimesh = mm
	y.material_override = ag.get_active_material(0)
	p.add_child(y)
	inst.free()


## Döşemenin altındaki koyu dip: gövdenin o yükseklikteki iç hattını baştan kıça izler (tahta aralarından ve sivrilen başta,
## tahtaların erişmediği üçgenlerden deniz görünüyordu: gövde açık kabuk).
static func _dip(p: Node3D, kesit: Array, y: float, renk: Color) -> void:
	if kesit.is_empty():
		return
	var z0: float = kesit[0]["z"]
	var z1: float = kesit[-1]["z"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ez := 0.0
	var eh := 0.0
	for i in 49:
		var z := lerpf(z0, z1, i / 48.0)
		var h := maxf(LowPoly.ic_en(kesit, z, y), 0.0)
		if i > 0 and h + eh > 0.01:
			for v: Vector3 in [Vector3(-eh, y, ez), Vector3(eh, y, ez), Vector3(h, y, z), Vector3(-eh, y, ez), Vector3(h, y, z), Vector3(-h, y, z)]:
				st.set_color(renk)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		ez = z
		eh = h
	var mi := MeshInstance3D.new()
	mi.name = "TekneDibi"
	mi.mesh = st.commit()
	mi.material_override = LowPoly.vertex_color_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


## Kazan: ağzı açık model, içinde sıvı (kapalı bir silindirdi; kepçe kapağa saplanıyordu). orta: gövdenin ortası, r: en geniş
## yarıçapı, h: boyu, sivi: sıvının rengi, parlak: sıvının kendi ışığı. Model yoksa false (çağıran eskisini kurar).
static func kazan(p: Node3D, orta: Vector3, r: float, h: float, sivi: Color, parlak := 0.0) -> bool:
	if OS.has_environment("GDERI_KAZAN0") or not acik() or not var_mi("esya_kazan"):
		return false
	var k := kur("esya_kazan", AABB(orta - Vector3(r, h * 0.5, r * 1.08), Vector3(r * 2.0, h, r * 2.16)), {"e": _DUZ_E, "k": Vector3.ONE})
	k.name = "Kazan"
	p.add_child(k)
	var s := Props.cyl(p, r * 0.84, 0.01, orta + Vector3(0, h * 0.2, 0), sivi, Vector3.ZERO, 20)
	if parlak > 0.0:
		s.material_override = Props.mat(sivi, parlak, false, "", false)
	return true


static func _tahta(boy: Vector3, at: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b * Basis.from_scale(boy / KALAS_BOY), at)


## Boyuna döşeme tahtaları: en gövdeden (verildiyse verilen en); uzun döşemede tahtalar ~2 m'lik parçalar, ekleri şaşırtmalı.
static func _doseme(xs: Array[Transform3D], kesit: Array, d: Array) -> void:
	var y: float = d[0]
	var kal := 0.045
	var yari := float(d[3]) * 0.5 if d.size() > 3 else 0.0
	if yari <= 0.0:
		for i in 9:
			yari = maxf(yari, LowPoly.ic_en(kesit, lerpf(d[1], d[2], i / 8.0), y - kal))
	var n := maxi(1, roundi(yari * 2.0 / TAHTA_EN))
	var en := yari * 2.0 / n
	for i in n:
		var x := -yari + (i + 0.5) * en
		# tahtanın iki ucu gövdenin içinde kaldığı yere dek (dışarı taşmaz)
		var z0: float = d[1]
		var z1: float = d[2]
		if not kesit.is_empty():
			while z0 < z1 and LowPoly.ic_en(kesit, z0, y - kal) < absf(x) + en * 0.42:
				z0 += 0.04
			while z1 > z0 and LowPoly.ic_en(kesit, z1, y - kal) < absf(x) + en * 0.42:
				z1 -= 0.04
		var L := z1 - z0
		if L < 0.3:
			continue
		var par := maxi(1, roundi(L / 2.1))
		var ilk := L / par * (0.6 if i % 2 == 1 and par > 1 else 1.0)
		var a := z0
		while a < z1 - 0.05:
			var u := minf(ilk if a == z0 else L / par, z1 - a)
			if z1 - a - u < 0.35:
				u = z1 - a
			xs.append(_tahta(Vector3(u - 0.004, kal, en + 0.006), Vector3(x, y - kal * 0.5 - 0.004 * (i % 2), a + u * 0.5), Basis(Vector3.UP, PI * 0.5 * (1.0 if (i + xs.size()) % 2 == 0 else -1.0))))
			a += u


## Sol elde kulpundan asılı kova (kova, bos_kova, kum_kovasi; model kökü kulpunda). at: kulpun n uzayındaki yeri; sol yumruk
## kulpu kavrar. Carry.attach'ten ÖNCE çağrılır (Carry elin yerini bağlanırken okur)
static func kova_as(player: Node, n: Node3D, ad: String, at := Vector3(0, 0.32, 0)) -> Node3D:
	var m := k38_el(n, ad, Transform3D(Basis.IDENTITY, at))
	if m != null:
		player.call("sol_tut", n.transform * at, Vector3.RIGHT)
	return m


## Saplı eşya (sap n'nin Y'sinde): modelin sapı n'nin kökünden geçsin diye yana kaydırılır. Kutuya oturtulan modelde baş bir yana
## uzunsa sap kutunun ortasında değildir: el boşluğu kavrıyor, vuruşta eşya sapının dışında bir yerden dönüyordu.
## Sapın yeri, modelin alt yarısındaki kesitlerin orta noktası (n uzayında). xf: ortalanan sap (dik, kökten geçen) sonra
## böyle çevrilir (başın yönü, eğik sap)
static func sapi_ortala(n: Node3D, xf := Transform3D.IDENTITY) -> void:
	const a := 0.12
	const b := 0.5
	var inst := n.get_node_or_null("GModel") as Node3D
	if inst == null or not inst.has_meta("tam"):
		return
	var t: Transform3D = inst.get_meta("tam")
	var v := _koseler(str(n.get_meta("esya_ad", "")))
	var lo := INF
	var hi := -INF
	for q in v:
		var y := (t * q).y
		lo = minf(lo, y)
		hi = maxf(hi, y)
	var k0 := Vector2(INF, INF)
	var k1 := -k0
	for q in v:
		var p := t * q
		var f := (p.y - lo) / maxf(hi - lo, 1e-6)
		if f > a and f < b:
			k0 = k0.min(Vector2(p.x, p.z))
			k1 = k1.max(Vector2(p.x, p.z))
	if k0.x == INF:
		return
	var o := (k0 + k1) * 0.5
	xf = xf * Transform3D(Basis.IDENTITY, Vector3(-o.x, 0.0, -o.y))
	inst.transform = xf * inst.transform
	inst.set_meta("tam", xf * t)


## Saplı alet elde: sap n'nin Y'sinde, başın yüzü vuruş yönünde (-Z; vuruş n'nin x dönüşüyle). yaw: modelin yüzünü oraya
## çeviren açı (biraz eksik verilir ki baş yandan da seçilsin). kutu: sapın boyu ve yeri (yoksa ilkelin kutusu)
static func alet(n: Node3D, ad: String, yaw: float, egim := 0.0, kutu := AABB(), keep := []) -> Node3D:
	var o := {"ana": "y", "k": Vector3(0, 1, 0), "y": "merkez", "keep": keep}
	if kutu.has_volume():
		o["kutu"] = kutu
	var m := k38(n, ad, o)
	if m != null:
		sapi_ortala(n, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(egim)) * Basis(Vector3.UP, deg_to_rad(yaw)), Vector3.ZERO))
	return m


## Tekme atan bacağın ayakkabısı (n: bilek; burun -Z, taban aşağıda): çift ayakkabı modelinin bir teki
static func ayakkabi_teki(n: Node3D) -> void:
	# Çiftin eni (modelde Z) eşyanın Y'sine yatırılır ki _bol iki teki ayırsın; sonra tek, ayağa doğrultulur
	var m := k38(n, "esya_tolga_islak_ayakkabi", {"e": [Vector3(1, 0, 0), Vector3(0, 0, 1)], "k": Vector3(1, 0, 0), "y": "merkez", "bol": 0.5,
		"kutu": AABB(Vector3(-0.165, -0.165, -0.165), Vector3(0.33, 0.33, 0.33))})
	if m == null:
		return
	for g in m.find_children("*_bas", "MeshInstance3D", true, false):
		g.get_parent().remove_child(g)
		g.queue_free()
	m.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Vector3.ZERO) * m.transform
	var k := kutu(n)
	m.position += Vector3(-k.get_center().x, -0.115 - k.position.y, 0.03 - k.end.z)


## 1 mm'lik yaprağın iki yüzü birbirine gölge düşürüyordu (çizgili, kahverengi arka yüz): ince yaprak gölge atmaz, eldeki el atar
static func _ince_golge(n: Node3D, inst: Node3D) -> void:
	if not n.has_meta("yaprak_k38"):
		return
	for g in inst.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Modele çevrilmiş yaprağın düz levha kutusu (n uzayında; n'nin kendisi ya da doğrudan çocuğu); yaprak değilse boş kutu
static func yaprak(n: Node3D) -> AABB:
	if n.has_meta("yaprak_k38"):
		return n.get_meta("yaprak_k38")
	for c in n.get_children():
		if c is Node3D and c.has_meta("yaprak_k38"):
			return (c as Node3D).transform * (c.get_meta("yaprak_k38") as AABB)
	return AABB()


static func _kutu_liste(n: Node3D, liste: Array) -> AABB:
	var ab := AABB()
	var ilk := true
	for c in liste:
		var ms: Array = [c] if c is MeshInstance3D else []
		ms.append_array((c as Node).find_children("*", "MeshInstance3D", true, false))
		for mi in ms:
			var t := Transform3D.IDENTITY
			var p: Node = mi
			while p != null and p != n:
				t = (p as Node3D).transform * t
				p = p.get_parent()
			var b: AABB = t * (mi as MeshInstance3D).get_aabb()
			ab = b if ilk else ab.merge(b)
			ilk = false
	return ab


static func _yalniz_ag(c: Node) -> bool:
	if c.get_child_count() == 0:
		return false
	for k in c.get_children():
		if k is MeshInstance3D:
			continue
		if k is Node3D and not k is Light3D and not k is Label3D and _yalniz_ag(k):
			continue
		return false
	return true


## Modeli kurar ve hedef kutuya oturtur. Dönen düğüm: kök (konumu, dönüşü sıfır); model onun "GModel" çocuğu.
## hedef: eski eşyanın kutusu (kök uzayında). opts: e, k, y ("taban" | "merkez"), golge (bool).
static func kur(ad: String, hedef: AABB, opts := {}) -> Node3D:
	var root := Node3D.new()
	var inst := _sahne(ad).instantiate() as Node3D
	inst.name = "GModel"
	root.add_child(inst)
	_yerlestir(inst, ad, hedef, opts)
	_malzeme(inst, ad, opts)
	_im(root, ad)
	if not bool(opts.get("golge", true)):
		for g in inst.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## Modelin kök uzayındaki dönüşümü: eksen eşleme, kutuya ölçek ve öteleme.
static func oturt(ad: String, hedef: AABB, opts := {}) -> Transform3D:
	var R := _donus(opts.get("e", []), ad, str(opts.get("ana", "")))
	var v := _koseler(ad)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for q in v:
		var p := R * q
		lo = lo.min(p)
		hi = hi.max(p)
	var sz := hi - lo
	var k: Vector3 = opts.get("k", Vector3.ZERO)
	if k == Vector3.ZERO:
		var hs := hedef.size
		k = Vector3(1, 0, 0) if hs.x >= hs.y and hs.x >= hs.z else (Vector3(0, 1, 0) if hs.y >= hs.z else Vector3(0, 0, 1))
	var s := Vector3.ZERO
	var top := 0.0
	var say := 0
	for i in 3:
		if k[i] > 0.5 and sz[i] > 1e-5:
			s[i] = hedef.size[i] / sz[i]
			top += s[i]
			say += 1
	var u := top / maxf(say, 1)
	for i in 3:
		if s[i] == 0.0:
			s[i] = u
	var b := Basis.from_scale(s) * R
	var lo_s := lo * s
	var hi_s := hi * s
	var mid := (lo_s + hi_s) * 0.5
	var hm := hedef.get_center()
	var o := Vector3(hm.x - mid.x, hm.y - mid.y, hm.z - mid.z)
	if str(opts.get("y", "taban")) == "taban":
		o.y = hedef.position.y - lo_s.y
	return Transform3D(b, o)


## Modeli oturtur. Eksen dönüşü birim değilse dönüş ağın köşelerine pişirilir (önbellekli): ağın kendi kutusu eşyaya
## sıkı oturur (eğik modelin dönük kutusu görünürlük denetiminde koca bir kutu sayılıyordu: 20O tokmak sehpası), düğüm
## dönüşü yalnız ölçek ve öteleme olur.
static var _pisik := {}


static func _yerlestir(inst: Node3D, ad: String, hedef: AABB, opts: Dictionary) -> void:
	var T := oturt(ad, hedef, opts)
	inst.set_meta("tam", T)            # model uzayı → kök (on_yuz, ust_yuz köşeleri bununla taşır)
	var R := _donus(opts.get("e", []), ad, str(opts.get("ana", "")))
	if R.is_equal_approx(Basis.IDENTITY):
		inst.transform = T
		return
	var S := T.basis * R.inverse()
	var rk := "%s|%s" % [ad, R]
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var C := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != inst:
			C = (p as Node3D).transform * C
			p = p.get_parent()
		var key := "%s|%s" % [rk, mi.name]
		var m: ArrayMesh = _pisik.get(key)
		if m == null:
			m = ArrayMesh.new()
			var nb := (R * C.basis).inverse().transposed()
			for si in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(si)
				# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
				if a.size() <= Mesh.ARRAY_VERTEX or not (a[Mesh.ARRAY_VERTEX] is PackedVector3Array):
					continue
				var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				for i in vv.size():
					vv[i] = R * (C * vv[i])
				a[Mesh.ARRAY_VERTEX] = vv
				if a[Mesh.ARRAY_NORMAL] != null:
					var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
					for i in nn.size():
						nn[i] = (nb * nn[i]).normalized()
					a[Mesh.ARRAY_NORMAL] = nn
				a[Mesh.ARRAY_TANGENT] = null
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				m.surface_set_material(si, mi.mesh.surface_get_material(si))
			_pisik[key] = m
		mi.mesh = m
		mi.transform = (C * mi.transform.affine_inverse()).affine_inverse()      # zincirin geri kalanını sıfırla
		if opts.has("bol"):
			_bol(mi, float(opts["bol"]), key)
	inst.transform = Transform3D(S, T.origin)


## Uzun saplı modeli iki ağa böler (eski prosedürel harbi gibi: sap ve baş ayrı): eşya Y'sinde üstteki `oran` kadarı
## baş. Her parçanın kutusu kendi boyunda kalır (tek ağın kutusu bütün sapı kalın bir kutu sayıyordu).
static func _bol(mi: MeshInstance3D, oran: float, key: String) -> void:
	var k2 := key + "|bol%s" % oran
	var parca: Array = _pisik.get(k2, [])
	if parca.is_empty():
		var src := mi.mesh
		var lo := INF
		var hi := -INF
		for si in src.get_surface_count():
			for v in (src.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				lo = minf(lo, v.y)
				hi = maxf(hi, v.y)
		var esik := hi - (hi - lo) * oran
		for bas in [false, true]:
			var m := ArrayMesh.new()
			for si in src.get_surface_count():
				var a := src.surface_get_arrays(si)
				# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
				if a.size() <= Mesh.ARRAY_VERTEX or not (a[Mesh.ARRAY_VERTEX] is PackedVector3Array):
					continue
				var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				var yeni := PackedInt32Array()
				for t in range(0, ix.size(), 3):
					var y := maxf(vv[ix[t]].y, maxf(vv[ix[t + 1]].y, vv[ix[t + 2]].y))
					if (y > esik) == bas:
						yeni.append(ix[t])
						yeni.append(ix[t + 1])
						yeni.append(ix[t + 2])
				if yeni.is_empty():
					continue
				# Kullanılan köşeler sıkıştırılır (ağın kutusu yalnız bu parçanın köşelerinden)
				var eski_yeni := {}
				var sira := PackedInt32Array()
				for i in yeni.size():
					var o := yeni[i]
					if not eski_yeni.has(o):
						eski_yeni[o] = sira.size()
						sira.append(o)
					yeni[i] = eski_yeni[o]
				for ai in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
					var arr = a[ai]
					if arr == null:
						continue
					var out = arr.duplicate()
					out.resize(sira.size())
					for i in sira.size():
						out[i] = arr[sira[i]]
					a[ai] = out
				for ai in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1,
						Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
					a[ai] = null
				a[Mesh.ARRAY_INDEX] = yeni
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				m.surface_set_material(m.get_surface_count() - 1, src.surface_get_material(si))
			parca.append(m)
		_pisik[k2] = parca
	mi.mesh = parca[0]
	var b := MeshInstance3D.new()
	b.name = str(mi.name) + "_bas"
	b.mesh = parca[1]
	b.transform = mi.transform
	mi.get_parent().add_child(b)


## Dokulu toon malzeme, kontursuz (eldeki eşyada kontur soyuluyordu; dünyada da konturuz: tek malzeme).
## opts "doygunluk" (dokunun HSV doygunluğu) ve "ton" (albedo çarpanı): dünyadaki aynı modelin yerleşimiyle aynı renk
## (Scenery "sandik": doygunluk 0,3; çok turuncu/mor boyalı seri modeller elde taşınınca da soluk kalır).
static func _malzeme(inst: Node3D, ad: String, opts := {}) -> void:
	var dy := float(opts.get("doygunluk", 1.0))
	var ton: Color = opts.get("ton", Color.WHITE)
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.set_meta("birlik_yok", true)
		for i in mi.mesh.get_surface_count():
			var key := "%s|%s|%d" % [ad, mi.name, i]
			if dy < 0.999 or ton != Color.WHITE:
				key += "|%.2f|%s" % [dy, ton.to_html()]
			var m: Material = _malz.get(key)
			if m == null:
				var src := mi.get_active_material(i) as BaseMaterial3D
				var mm: BaseMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
				mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
				mm.roughness = 0.9
				mm.metallic = 0.0
				mm.next_pass = null
				if ton != Color.WHITE:
					mm.albedo_color = Color(mm.albedo_color.r * ton.r, mm.albedo_color.g * ton.g, mm.albedo_color.b * ton.b, mm.albedo_color.a)
				if dy < 0.999 and mm.albedo_texture != null:
					mm.albedo_texture = GModel._soluk_doku(mm.albedo_texture, dy)
				m = mm
				_malz[key] = m
			mi.set_surface_override_material(i, m)


## Düğümün altındaki ağların kutusu (kök uzayında; Label3D sayılmaz). Ağaçta olmayan düğümde de çalışır.
static func kutu(n: Node3D) -> AABB:
	var ab := AABB()
	var ilk := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != n:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab


## Modelin dış yüzeyi: eşya uzayında (x, y) çevresinde (r yarıçap) +Z'ye bakan en dış köşenin z'si (yazı levhası
## yüzeye oturur: gömülmez, havada durmaz). Bulunamazsa INF.
static func on_yuz(root: Node3D, x: float, y: float, r := 0.012, yon := 1.0) -> float:
	var inst := root.get_node_or_null("GModel") as Node3D
	if inst == null:
		return INF
	var ad := str(root.get_meta("esya_ad", root.get_meta("esya_tur", "")))
	var t: Transform3D = inst.get_meta("tam", inst.transform)
	var best := -INF
	for q in _koseler(ad):
		var p := t * q
		if absf(p.x - x) < r and absf(p.y - y) < r:
			best = maxf(best, p.z * yon)
	return best * yon if best > -INF else INF


## Yazı levhası: modelin ön yüzüne (z = on_yuz) oturan ince levha; yazılar ve çizgiler onun üstüne. Levhanın dört
## köşesi ölçülür, levha en dıştaki noktaya dayanır (köşeleri havada kalmasın diye boyu yüzeyin düz kaldığı yere göre).
static func levha(root: Node3D, merkez: Vector2, boy: Vector2, renk: Color) -> Node3D:
	var zs: Array = []
	for d in [Vector2.ZERO, Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
		var z := on_yuz(root, merkez.x + d.x * boy.x, merkez.y + d.y * boy.y, minf(boy.x, boy.y) * 0.35)
		if z != INF:
			zs.append(z)
	var z0: float = zs.max() if not zs.is_empty() else 0.0
	var lv := Node3D.new()
	lv.name = "Levha"
	lv.position = Vector3(merkez.x, merkez.y, z0)
	root.add_child(lv)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(boy.x, boy.y, 0.0016)
	m.mesh = bm
	m.material_override = _duz(renk, 0.95)
	m.position = Vector3(0, 0, 0.0008)
	lv.add_child(m)
	return lv


## Modelin üst yüzü: (x, z) çevresinde en üstteki köşenin y'si (düğme, ışık üst yüze oturur). Bulunamazsa INF.
static func ust_yuz(root: Node3D, x: float, z: float, r := 0.008) -> float:
	var inst := root.get_node_or_null("GModel") as Node3D
	if inst == null:
		return INF
	var ad := str(root.get_meta("esya_ad", root.get_meta("esya_tur", "")))
	var t: Transform3D = inst.get_meta("tam", inst.transform)
	var best := -INF
	for q in _koseler(ad):
		var p := t * q
		if absf(p.x - x) < r and absf(p.z - z) < r:
			best = maxf(best, p.y)
	return best if best > -INF else INF


## Telsiz-Kumanda (KARAR 4: esya_telsiz_kumanda2): Player._build_hand'in kurduğu prosedürel kumandanın kutusuna oturur.
## Kırmızı düğmenin ışığı (press_red parlatır) modelin kırmızı düğmesinin üstüne konur. Dönen: yeni ışık (ya da null).
const KUMANDA_DUGME := Vector2(0.0, -0.136)       # kırmızı düğme (x, z), eşya uzayında (kanıt karesinden)


static func kumanda(n: Node3D) -> MeshInstance3D:
	if degistir(n, "esya_telsiz_kumanda2", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1), "golge": false}) == null:
		return null
	var y := ust_yuz(n, KUMANDA_DUGME.x, KUMANDA_DUGME.y, 0.006)
	var l := MeshInstance3D.new()
	l.name = "RedLight"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0075
	cm.bottom_radius = 0.0075
	cm.height = 0.002
	cm.radial_segments = 12
	l.mesh = cm
	l.material_override = Props.mat(Color("ff3b30"), 1.5, false, "", false)
	l.position = Vector3(KUMANDA_DUGME.x, (y if y != INF else 0.0) + 0.0005, KUMANDA_DUGME.y)
	n.add_child(l)
	return l


## Tek ağı modelle değiştirir: aynı yerde (ebeveyninde, aynı dönüşümle) bir düğüm, model ağın kutusuna oturur; ağ
## silinir (çarpışması varsa gizlenir: katılık kalır). Dönen: yeni düğüm ya da null (model yok, ağa dokunulmaz).
static func agi_degistir(mi: MeshInstance3D, ad: String, opts := {}) -> Node3D:
	if not acik() or not var_mi(ad) or mi == null or mi.get_parent() == null:
		return null
	var hedef: AABB = opts.get("kutu", mi.get_aabb())
	var o := opts.duplicate()
	if not o.has("y"):
		o["y"] = "merkez"
	var n := kur(ad, hedef, o)
	n.transform = mi.transform
	mi.get_parent().add_child(n)
	if mi.find_children("*", "CollisionObject3D", true, false).is_empty():
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	else:
		mi.visible = false
	return n


const _DUZ_E := [Vector3(1, 0, 0), Vector3(0, 1, 0)]


## Küçük top (18B Bizans surundaki, arena): kundak esya_top_kundak_kucuk, namlu esya_top_namlu_kucuk (KARAR 6). gun:
## topun kökü (kundak ağları onun çocukları), pv: "Pivot" (namlu ağları ve "Muzzle"). Nişan, geri tepme, ateş noktası
## aynı düğümler. Namlu ağzı -Z'de (modelde de -Z).
static func top_kucuk(gun: Node3D, pv: Node3D) -> void:
	if not acik():
		return
	degistir(gun, "esya_top_kundak_kucuk", {"e": _DUZ_E, "k": Vector3(1, 0, 1), "keep": [pv.name]})
	degistir(pv, "esya_top_namlu_kucuk", {"e": _DUZ_E, "k": Vector3(0, 0, 1), "y": "merkez", "keep": ["Muzzle"]})


## Büyük bombard (17O vadideki üç top): kızak esya_bombard_kizak (çarpışma kutuları gizlenip kalır), namlu
## esya_bombard_namlu. Namlu ağzı +Z'de (17O'nun Muzzle'ı +Z'ye bakar); kızağın arka dayanağı -Z'de.
static func top_bombard(g: Node3D, pv: Node3D) -> void:
	if not acik():
		return
	degistir(g, "esya_bombard_kizak", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 0, 1), "keep": [pv.name]})
	degistir(pv, "esya_bombard_namlu", {"e": _DUZ_E, "k": Vector3(0, 0, 1), "y": "merkez", "keep": ["Muzzle", "GunMuzzle"]})


## Taş gülle (yerdeki yığın, top yanındaki gülleler): Props.ball ağının yerine.
static func gulle(mi: MeshInstance3D) -> Node3D:
	return agi_degistir(mi, "esya_gulle", {"e": _DUZ_E, "k": Vector3(1, 0, 0)})


## Player.show_prop'un elle kurulmuş türlerinden modeli olanlar (DÜZELTME 24, KARAR 4). Kalanlar ("card",
## "tolga_card": kartvizit modeli bükük ve yazı oturmaz; "newspaper", "policy", "form", "towel", "apron", "kaftan",
## "pole", "towel_pole", "book", "sehzade_notebook": model iste; "ladle": esya_kepce çorba kepçesi, döküm kepçesi değil)
## prosedürel kalır. Işıyan parçalar (meşale alevi,
## kepçedeki erimiş tunç) ve ışıklar kalır.
const GOSTER := {
	"letter": ["esya_mektup", {"e": [Vector3(1, 0, 0), Vector3(0, 0, -1)], "k": Vector3(1, 1, 0), "y": "merkez"}],
	"knife": ["esya_bicak", {"ana": "-y", "k": Vector3(0, 1, 0), "y": "merkez"}],
	"torch": ["esya_mesale", {"ana": "y", "k": Vector3(0, 1, 0), "y": "merkez"}],
	# 28O'nun kazık tokmağı ahşap: demir çekiç değil ahşap tokmak modeli (başı X'te, sap aşağıda)
	"hammer": ["esya_tokmak", {"e": [Vector3(0, 0, 1), Vector3(-0.707, 0.707, 0)], "k": Vector3(1, 0, 0), "y": "merkez"}],
	"plank": ["esya_kalas", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"}],
	"tea": ["esya_cay_bardagi", {"e": _DUZ_E, "k": Vector3(0, 1, 0), "y": "merkez"}],
	"fez": ["esya_yedek_fes", {"e": [Vector3(1, 0, 0), Vector3(0, 0.94, 0.342)], "k": Vector3(0, 1, 0), "y": "merkez",
		"kutu": AABB(Vector3(-0.075, -0.07, -0.075), Vector3(0.15, 0.14, 0.15))}],
	"ring": ["esya_yuzuk", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0), "y": "merkez"}],
	"handset": ["esya_ahize", {"e": [Vector3(0, 1, 0), Vector3(0, 0, 1)], "k": Vector3(0, 1, 0), "y": "merkez"}],
	"screwdriver": ["esya_tornavida", {"e": [Vector3(1, 0, 0), Vector3(0, 0, 1)], "k": Vector3(0, 1, 0), "y": "merkez"}],
	# 0.99.139: katlı peştemal (çizgili, saçaklı) ekrana dönük: altı kutu şeritli düz dikdörtgen yerine (17e havlu)
	"towel": ["esya_pestemal", {"e": [Vector3(1, 0, 0), Vector3(0, 0, 1)], "k": Vector3(1, 1, 0), "y": "merkez"}],
	"slipper": ["esya_terlik", {"e": [Vector3(0, 0, -1), Vector3(-0.94, 0.342, 0)], "k": Vector3(0, 1, 0), "y": "merkez"}],
	"powder": ["esya_barut_torbasi", {"e": _DUZ_E, "k": Vector3(0, 1, 0), "y": "merkez"}],
}


## Kucakta / omuzda taşınan yük (Person.carry): prosedürel silindir, küre ve kutu yerine onaylı model, aynı kutuya oturur
## (GDeri _kucak elleri yükün ağ kutusundan yerleştirir: kutu aynı kalır). Bölüm 26'da onarım taşıyıcılarının sekizgen
## sepeti, on kenarlı fıçısı ve düz kalası kameraya yakın geçince turuncu prizma kümesi gibi görünüyordu (KUTU YASAĞI).
## Toprak sepetinin üstündeki toprak tümseği doğal biçim olarak kalır (yumuşatılmış); sini (tray) prosedürel kalır.
const YUK := {
	"crate": ["seri/sandik", {"e": _DUZ_E, "k": Vector3(1, 1, 1), "doygunluk": 0.3, "ton": Color(0.85, 0.75, 0.62)}],
	"barrel": ["esya_fici", {"e": [Vector3(1, 0, 0), Vector3(0, 0, -1)], "k": Vector3(1, 1, 0), "y": "merkez"}],
	"plank": ["esya_kalas", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"}],
	"basket": ["esya_sepet", {"e": _DUZ_E, "k": Vector3(1, 0, 1)}],
	"earth": ["esya_sepet", {"e": _DUZ_E, "k": Vector3(1, 0, 1), "keep": ["Toprak"]}],
	# Çuval dik, ağzı açık (içi kara tane), yükün kutusunu doldurur. Denenenler: yalnız boya ölçekli dar torba sürahi gibi;
	# ağzı yana ya da göğse dönük yatık torba yandan kara delik ya da önden koyu dip gösteriyordu
	"sack": ["esya_barut_torbasi", {"e": _DUZ_E, "k": Vector3(1, 1, 1), "y": "merkez"}],
}


static func yuk(c: Node3D, kind: String) -> void:
	if not acik() or not YUK.has(kind):
		return
	var spec: Array = YUK[kind]
	var o: Dictionary = (spec[1] as Dictionary).duplicate()
	if kind == "plank":
		# Kalas kutusu kendi düğümünde eğik (−4°): kabın kutusu eğikliği kalınlığa katıyordu (0,06 m → 0,23 m dik levha);
		# ağın kendi kutusu düz kalas
		for ch in c.get_children():
			if ch is MeshInstance3D:
				agi_degistir(ch as MeshInstance3D, str(spec[0]), o)
				c.set_meta("esya_tur", str(spec[0]))
				c.set_meta("esya_model", true)
				return
		return
	if kind == "barrel" and c.has_meta("fici_dik"):
		# W20 FX-E: dik fıçı (Person.carry FXE_FICI): modelin dik ekseni dik kalır, en ve derinlik kutuya oturur
		o = {"e": _DUZ_E, "k": Vector3(1, 0, 1), "y": "merkez"}
	degistir(c, str(spec[0]), o)


## Gösterilen eşyanın ağlarını modelle değiştirir (ağlar bir alt düğümdeyse orada: tornavida, kalas, çay).
static func goster(item: Node3D, kind: String) -> void:
	if not acik() or not GOSTER.has(kind):
		return
	var spec: Array = GOSTER[kind]
	var hedef := item
	var alt: Array = item.get_children().filter(func(c): return c is Node3D and not c is MeshInstance3D and not c is Light3D \
		and not c is Label3D and not (c as Node).find_children("*", "MeshInstance3D", true, false).is_empty())
	if alt.size() == 1 and item.get_children().filter(func(c): return c is MeshInstance3D).is_empty():
		hedef = alt[0]
	var o: Dictionary = (spec[1] as Dictionary).duplicate()
	var keep: Array = []
	for c in hedef.get_children():
		if c is MeshInstance3D:
			var m := (c as MeshInstance3D).material_override as BaseMaterial3D
			if m and m.emission_enabled and m.emission_energy_multiplier > 0.5:
				c.name = "Isik%d" % keep.size()
				keep.append(str(c.name))
	o["keep"] = keep
	if not keep.is_empty():
		# Işıyan parça kutuya sayılmasın
		var liste: Array = hedef.get_children().filter(func(c): return c is MeshInstance3D and not str(c.name) in keep)
		o["kutu"] = _kutu_liste(hedef, liste)
	degistir(hedef, str(spec[0]), o)


## Büro'nun tespit makinesi (KARAR 4: esya_fotograf_makinesi): Items.bureau_camera'nın kutusuna oturur, objektifi -Z'de.
## "Flash" penceresi, yazılar (Z-0, ZAMAN BÜROSU, arka etiket) kalır ve modelin yüzüne kaydırılır (gömülmez, havada
## durmaz). Kök adı "BureauCamera" ve yerel eksenler aynı (DÜZELTME 22).
static func buro_makinesi(n: Node3D) -> void:
	if degistir(n, "esya_fotograf_makinesi", {"e": [Vector3(0, 0, 1), Vector3(0, 1, 0)], "k": Vector3(1, 0, 0), "y": "merkez",
			"keep": ["Flash"]}) == null:
		return
	for c in n.get_children():
		if c is Label3D or c.name == "Flash":
			var p := (c as Node3D).position
			var yon := -1.0 if p.z < 0.0 else 1.0
			var z := on_yuz(n, p.x, p.y, 0.01, yon)
			if z != INF:
				(c as Node3D).position.z = z + yon * (0.0035 if c.name == "Flash" else 0.0012)

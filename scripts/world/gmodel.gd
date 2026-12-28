class_name GModel
extends RefCounted
## G24: G-model paketinin (assets/models/g, Tripo ile üretilmiş el boyaması modeller) oyun dünyasına bağlanması.
##
## GModel.kur(host, ad, hedef, lod) modeli host'un yereline oturtur:
##   - GLB bir kez yüklenir (Props.model: malzeme toon + dış hat); şablon (ağ + malzemeler) önbellekte kalır, her örnek
##     aynı ağları paylaşır (çizim ve bellek ucuz). Props.model her çağrıda malzeme kopyaladığından yalnız ilk yüklemede
##     çağrılır.
##   - Ölçek: model kendi yatay kutusunu hedef ayak izine (en-boy oranı korunarak) ya da hedef boya sığdırır; tabanı
##     yerel y = −gomme'ye oturur (döşemeyle eş düzlem değil). Dış hat kalınlığı ölçekle bölünür (tests/_model/
##     karsilastir.gd _kontur_olcek kalıbı); malzeme önbelleği (ad, ölçek, katman, gece) başına.
##   - lod 0: dış hatlı, gölgeli, çarpışmalı (2–4 dışbükey parça; ölçek köşelere gömülü, model + ölçek başına paylaşılan
##     şekil, `no_climb`). lod > 0: aynı ağ, dış hatsız, gölgesiz, çarpışmasız (yakın-uzak silüet sıçraması olmaz).
##   - Model düğümü `gmodel` metası taşır: IstSehir pişirmesi (World1453.bake: doku ortalama renge iner) ona girmez;
##     GorselDil modeli de kurala çeker (tek görsel dil; gece ay ışığı tabanı onun); GMODEL_BIRLIK=0 ile ağlar `birlik_yok`
##     metası taşır (karşılaştırma). Karar ve kareler: docs/_kanit_gmodel24/rapor.md.
##   - G26: hedef["kabuk"] = true → lod 0 görünüşü (dış hat + gölge) ama çarpışmasız ve `no_walk` (görsel kabuk; çarpışma
##     kaynağın kutularında). hedef["kat"] → kökte `gmodel_kat` metası (GorselDil kategorisi; ad sezgisi yalnız yedek).
##     koy(): bayrak + var_mi denetimli yerleştirme; coklu(): MultiMesh (birim ölçekte pişmiş ağ, örnek başına dönüşüm).
##   - Gece (yalnız GMODEL_BIRLIK=0): GorselDil'in ay ışığı tabanının karşılığı (albedo × soğuk ay rengi × GECE_TABAN).
## Bayrak: GMODEL=0 ortam değişkeni ya da `--gmodel=0` → kapalı (bugünkü görünüş).

const KATALOG := "res://assets/models/g/katalog.json"
## Gece ay ışığı tabanı (GorselDil.GECE["tas"] ile aynı pay; soğuk ay rengi gorsel_dil.gd b9_gece_isik ile aynı)
const GECE_TABAN := 0.16
const AY_RENGI := Color(0.62, 0.7, 0.95)
## Taban gömmesi (m): model tabanı döşemenin/zeminin altında (eş düzlem titreşmesi yok)
const GOMME := 0.06

static var _bayrak_okundu := false
static var _acik := true
static var _birlik := true              # GorselDil modeli de kurala çeker (karar: rapor); GMODEL_BIRLIK=0 muaf (karşılaştırma)
static var gece := false
static var _kat := {}
static var _kat_ok := false
static var _sablon := {}                 # ad → [{mesh, xf, mats: Array}] (null: yüklenemedi)
static var _bilgi := {}                  # ad → {ab: AABB (model yereli), noktalar: PackedVector3Array}
static var _mat := {}                    # "ad|ölçek|lod|gece|yuva" → Material
static var _sekil := {}                  # "ad|ölçek|açı" → Array[Shape3D]
static var _ust := {}                    # "ad|ölçek|açı" → [üst kümenin ortası, en yüksek nokta, konma]
static var istenen := {}                 # ad → true (kur çağrıldı)
static var yuklenen := {}                # ad → true (şablon kuruldu)
static var ornek_n := 0


## Bayrak (bir kez): GMODEL=0 / --gmodel=0 kapatır; GMODEL_BIRLIK=1 GorselDil'i modele de uygular
static func acik() -> bool:
	if not _bayrak_okundu:
		_bayrak_okundu = true
		var e := OS.get_environment("GMODEL")
		if e == "0":
			_acik = false
		for a: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
			if a == "--gmodel=0":
				_acik = false
			elif a == "--gmodel=1":
				_acik = true
		_birlik = OS.get_environment("GMODEL_BIRLIK") != "0"
		print("GMODEL bayrak acik=%s birlik=%s" % [_acik, _birlik])
	return _acik


static func ayarla(a: bool) -> void:
	_bayrak_okundu = true
	_acik = a


static func katalog() -> Dictionary:
	if not _kat_ok:
		_kat_ok = true
		var f := FileAccess.open(KATALOG, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_kat = d
	return _kat


static func yol(ad: String) -> String:
	var k: Dictionary = katalog().get(ad, {})
	return String(k.get("dosya", ""))


## Model pakette var, onaylı ve dosyası yüklenebilir mi. G26b: kullanım koşullu onaylar ("… yakın plan kullanma",
## "… uzakta kullan"; sahibinin SON DURUM notu) da onaydır, koşulu çağıran uygular; "zayif" ve "şüpheli" değildir.
static func var_mi(ad: String) -> bool:
	var k: Dictionary = katalog().get(ad, {})
	var d := String(k.get("durum", ""))
	if k.is_empty() or not (d == "onayli" or (d.contains("kullan") and not d.begins_with("şüpheli") and d != "zayif")):
		return false
	return dosya_var(String(k.get("dosya", "")))


## Paketteki dosya oyun boyunca değişmez: varlığı yol başına bir kez sorulur (sorgu Windows'ta ~0,3 ms; ordugâhın zemin
## lekeleri nokta başına soruyordu, bölüm açılışında 6,7 sn donma). İş parçacığından gelen çağrı sözlüğe dokunmaz.
static var _dosya_var := {}

static func dosya_var(yol_: String) -> bool:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return ResourceLoader.exists(yol_)
	var v: Variant = _dosya_var.get(yol_)
	if v == null:
		v = ResourceLoader.exists(yol_)
		_dosya_var[yol_] = v
	return v


## G26 (KARAR 14, yükleme bütçesi): sahnenin kullanacağı modellerin GLB'leri iş parçacıklarında önden yüklenir (dört çekirdek
## paralel; ana iş parçacığı kurucuyu sürdürür). Props.model aynı yolu `load` ile istediğinde süren yüklemeyi bekler (model
## başına ~45 ms'lik ilk yükleme sıralı yerine paralel). Bayrak kapalıysa ya da şablon zaten varsa bir şey yapmaz.
static var _istek := {}

static func on_yukle(adlar: Array) -> void:
	if not acik():
		return
	# 0.99.138: başsız kipte (testler, CI) iş parçacığında yükleme yok: sahte çizicinin ağ kaydı (RID_Owner) iş parçacığına
	# dayanıklı değil; ana iş parçacığı bölümü kurarken yükleyici ağ ayırınca çöküyordu (15 =sealed altı koşuda bir,
	# "Attempting to initialize the wrong RID"). Gerçek çizicide kayıt korumalı; oyunda önden yükleme sürer.
	if DisplayServer.get_name() == "headless":
		return
	for ad: String in adlar:
		if _sablon.has(ad) or _istek.has(ad) or not var_mi(ad):
			continue
		var p := yol(ad)
		if ResourceLoader.load_threaded_request(p, "", true) == OK:
			_istek[ad] = p


## Önden istenen modellerin hepsi yüklendi mi (akışlı kurucular: Zemin.Ortu)
static func hazir_mi(adlar: Array) -> bool:
	for ad: String in adlar:
		if _istek.has(ad) and ResourceLoader.load_threaded_get_status(String(_istek[ad])) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


## Şablon: Props.model'in dönüştürdüğü ağlar ve malzemeler (bir kez)
static func _sablon_of(ad: String) -> Array:
	if _sablon.has(ad):
		return _sablon[ad] if _sablon[ad] != null else []
	_sablon[ad] = null
	var p := yol(ad)
	if p == "" or not p.begins_with("res://assets/models/") or not p.ends_with(".glb"):
		return []
	LoadingScreen.nabiz("gmodel_" + ad)
	var _tut: Resource = null
	if _istek.has(ad):
		_tut = ResourceLoader.load_threaded_get(String(_istek[ad]))      # önden istenen yükleme (Props.model'in load'u önbellekten alır)
		_istek.erase(ad)
	var tmp := Node3D.new()
	var inst := Props.model(tmp, p.trim_prefix("res://assets/models/").trim_suffix(".glb"), Vector3.ZERO)
	LoadingScreen.nabiz("gmodel_" + ad)
	if inst == null:
		tmp.free()
		return []
	var out: Array = []
	var ab := AABB()
	var ilk := true
	var pts := PackedVector3Array()
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var q: Node = mi
		while q != null and q != inst:
			xf = (q as Node3D).transform * xf
			q = q.get_parent()
		var mats: Array = []
		for si in mi.mesh.get_surface_count():
			mats.append(mi.get_active_material(si))
		var temiz := _kopuk_temizle(ad, mi.mesh)
		if temiz == null:
			continue
		if ad == "ordugah_tezgah":      # gri ve oluklu, sac gibi okunuyordu: tahta dokusu, düz üst yüz
			temiz = load("res://scripts/level/tezgah_tahta.gd").sablon(temiz, mats)
		out.append({"mesh": temiz, "xf": xf, "mats": mats})
		var b := xf * temiz.get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
		for si in temiz.get_surface_count():
			var arr := temiz.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			for v: Vector3 in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				pts.append(xf * v)
	tmp.free()
	if out.is_empty():
		return []
	_sablon[ad] = out
	_bilgi[ad] = {"ab": ab, "noktalar": pts}
	yuklenen[ad] = true
	return out


## Kopuk parça temizliği: üretici kimi modelde ana gövdeden ayrık, havada duran küçük parçalar bırakıyor (Pantepoptes'in
## kubbesinin üstünde bir kırıntı; HAVADA DURAN HİÇBİR ŞEY OLMAZ). Üçgenler konumu ortak köşelerle bileşenlere ayrılır;
## en büyük bileşenin kutusuna (2 % büyütülmüş) değmeyen, toplamın %3'ünden küçük bileşenler atılır. Temizlenen ağ
## yeniden kurulur (LOD'suz: model ~2–6 bin üçgen); temiz modelin ağı olduğu gibi kalır.
static var kopuk_rapor := {}

static func _kok(par: Array, x: int) -> int:
	while int(par[x]) != x:
		par[x] = par[int(par[x])]
		x = int(par[x])
	return x


static func _kopuk_temizle(ad: String, mesh: Mesh) -> Mesh:
	if mesh == null:
		return mesh
	var am := ArrayMesh.new()
	var atilan := 0
	var toplam := 0
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		# G26b: yüzey dizisi boş olabilir (yük altında bölüm kapanırken yarım yüklenmiş kaynak; tam koşuda Bölüm 15 sonu):
		# temizlik yapılmaz, ağ olduğu gibi döner
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			return mesh
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ia = arr[Mesh.ARRAY_INDEX]
		var idx: PackedInt32Array = ia if ia is PackedInt32Array else PackedInt32Array()
		if idx.is_empty():
			idx.resize(vs.size())
			for i in vs.size():
				idx[i] = i
		# birleşim-bulma: aynı konumdaki köşeler bir
		var anahtar := {}
		var par: Array = []
		par.resize(vs.size())
		for i in vs.size():
			var q := Vector3i(roundi(vs[i].x * 2000.0), roundi(vs[i].y * 2000.0), roundi(vs[i].z * 2000.0))
			if anahtar.has(q):
				par[i] = int(anahtar[q])
			else:
				anahtar[q] = i
				par[i] = i
		for t in range(0, idx.size() - 2, 3):
			var a: int = _kok(par, idx[t])
			for j in [1, 2]:
				var b: int = _kok(par, idx[t + j])
				if a != b:
					par[b] = a
		# bileşen kutuları ve üçgen sayıları
		var kutu_c := {}
		var say := {}
		for t in range(0, idx.size() - 2, 3):
			var r: int = _kok(par, idx[t])
			say[r] = int(say.get(r, 0)) + 1
			var bb := AABB(vs[idx[t]], Vector3.ZERO).expand(vs[idx[t + 1]]).expand(vs[idx[t + 2]])
			kutu_c[r] = (kutu_c[r] as AABB).merge(bb) if kutu_c.has(r) else bb
		var ana := -1
		for r: int in say:
			if ana < 0 or int(say[r]) > int(say[ana]):
				ana = r
		var tri_n := idx.size() / 3
		toplam += tri_n
		var ana_k: AABB = kutu_c[ana]
		ana_k = ana_k.grow(ana_k.size.length() * 0.02)
		var at := {}
		for r: int in say:
			if r != ana and int(say[r]) < tri_n * 0.03 and not ana_k.intersects(kutu_c[r]):
				at[r] = true
		if at.is_empty():
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(am.get_surface_count() - 1, mesh.surface_get_material(si))
			continue
		var yeni := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			if at.has(_kok(par, idx[t])):
				atilan += 1
				continue
			yeni.append(idx[t])
			yeni.append(idx[t + 1])
			yeni.append(idx[t + 2])
		arr[Mesh.ARRAY_INDEX] = yeni
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, mesh.surface_get_material(si))
	if atilan == 0:
		return mesh
	kopuk_rapor[ad] = "%d/%d" % [atilan, toplam]
	print("GMODEL kopuk ad=%s atilan_ucgen=%d toplam=%d" % [ad, atilan, toplam])
	return am


## Modelin yerel kutusu (yüklenmemişse yükler)
static func kutu(ad: String) -> AABB:
	_sablon_of(ad)
	return (_bilgi.get(ad, {}) as Dictionary).get("ab", AABB())


## Ön yüz → dönüş açısı (yerel −z'ye çevirir). `on`: modelin ön yüzünün kendi eksenindeki yönü.
static func on_aci(on: String) -> float:
	match on:
		"+z": return PI
		"+x": return PI * 0.5
		"-x": return -PI * 0.5
	return 0.0


## Hedefe göre modelin dönüşümü (host yereli): döndür + ölçekle + tabanı y = −GOMME'ye, yatay merkezi (0, 0)'a
## hedef: {ayak: Vector2 (x, z m, host ekseni), boy: float, uyum: "ayak"|"boy"|"olcek", olcek: float, on: String,
##         yaw: float (derece, ek), ofs: Vector3 (host yereli kaydırma), gomme: float}
static func donusum(ad: String, hedef: Dictionary) -> Transform3D:
	var ab := kutu(ad)
	var aci := on_aci(String(hedef.get("on", "-z"))) + deg_to_rad(float(hedef.get("yaw", 0.0)))
	var b := Basis(Vector3.UP, aci)
	# döndürülmüş kutunun yatay boyu
	var rab := Transform3D(b, Vector3.ZERO) * ab
	var s := 1.0
	var uyum := String(hedef.get("uyum", "ayak"))
	if uyum == "olcek":
		s = float(hedef.get("olcek", 1.0))
	elif uyum == "boy":
		s = float(hedef.get("boy", 10.0)) / maxf(rab.size.y, 1e-4)
	else:
		var ay: Vector2 = hedef.get("ayak", Vector2(20, 20))
		s = minf(ay.x / maxf(rab.size.x, 1e-4), ay.y / maxf(rab.size.z, 1e-4))
		if hedef.has("boy"):
			s = minf(s, float(hedef["boy"]) / maxf(rab.size.y, 1e-4))
	var bs := b.scaled(Vector3.ONE * s)
	var sab := Transform3D(bs, Vector3.ZERO) * ab
	var c := sab.get_center()
	var o := Vector3(-c.x, -sab.position.y - float(hedef.get("gomme", GOMME)), -c.z) + (hedef.get("ofs", Vector3.ZERO) as Vector3)
	return Transform3D(bs, o)


## G26b (DÜZELTME 4): katalogdaki gerçek ölçüye göre hedef. Ölçek = gerçek[ref] (m) / model kutusunun o ekseni
## (ref "boy": y; "uzun": yatayın uzunu; "kisa": yatayın kısası). Gerçek ölçüsü olmayan modelde olcek 1 (çağıran
## oyun ölçüsünü `ek` ile verir). `ek` hedefin öteki alanları (on, yaw, ofs, kat, ton…); ek["carpan"] ölçeği çarpar
## (yalnız ölçek istisna tablosundaki ±%15 çeşit için).
static func gercek_hedef(ad: String, ek := {}) -> Dictionary:
	var h := {"uyum": "olcek", "olcek": 1.0}
	var k: Dictionary = katalog().get(ad, {})
	var g = k.get("gercek")
	if g is Dictionary and not (g as Dictionary).is_empty():
		var ref := String(k.get("ref", "boy"))
		if ref == "" or not (g as Dictionary).has(ref):
			ref = "boy" if (g as Dictionary).has("boy") else String((g as Dictionary).keys()[0])
		var ab := kutu(ad)
		var sz := ab.size.y
		if ref == "uzun":
			sz = maxf(ab.size.x, ab.size.z)
		elif ref == "kisa":
			sz = minf(ab.size.x, ab.size.z)
		h["olcek"] = float(g[ref]) / maxf(sz, 1e-4)
	for key in ek:
		h[key] = ek[key]
	h["uyum"] = "olcek"
	h["olcek"] = float(h["olcek"]) * float(ek.get("carpan", 1.0))
	return h


## Gerçek ölçü kaydı var mı (katalog `gercek`)
static func gercek_var(ad: String) -> bool:
	var g = (katalog().get(ad, {}) as Dictionary).get("gercek")
	return g is Dictionary and not (g as Dictionary).is_empty()


static func olcek_of(xf: Transform3D) -> float:
	return xf.basis.get_scale().x


## Modeli kurar (host'un çocuğu). Dönen: model düğümü (yüklenemezse null).
static func kur(host: Node3D, ad: String, hedef: Dictionary, lod := 0) -> Node3D:
	istenen[ad] = true
	var sb := _sablon_of(ad)
	if sb.is_empty():
		return null
	var xf := donusum(ad, hedef)
	var s := olcek_of(xf)
	var root := Node3D.new()
	root.name = "GModel_" + ad
	root.set_meta("gmodel", ad)
	root.set_meta("no_bake", true)
	var kabuk := bool(hedef.get("kabuk", false))
	if hedef.has("kat"):
		root.set_meta("gmodel_kat", String(hedef["kat"]))
	if hedef.has("esne"):
		# G26: yalnız host x ekseninde esneme (sur dilimi; KARAR 2: ±%15). Dış hat kalınlığı ihmal edilir kadar değişir.
		xf = Transform3D(Basis.from_scale(Vector3(float(hedef["esne"]), 1.0, 1.0)) * xf.basis, xf.origin * Vector3(float(hedef["esne"]), 1.0, 1.0))
	root.transform = xf
	host.add_child(root)
	var sk := "%.3f" % s
	for e: Dictionary in sb:
		var mi := MeshInstance3D.new()
		mi.mesh = e["mesh"]
		mi.transform = e["xf"]
		if not _birlik:
			mi.set_meta("birlik_yok", true)
		if lod > 0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_walk", true)
		elif kabuk:
			# G26 kabuk: dış hatlı + gölgeli, çarpışmasız; WorldWalk katılaştırmaz (çarpışma kaynaktaki kutularda)
			mi.set_meta("no_walk", true)
			if not bool(hedef.get("golge", true)):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mats: Array = e["mats"]
		for si in mats.size():
			var m: Material = mats[si]
			mi.set_surface_override_material(si, _mat_of(ad, m, sk, s, lod, si, hedef))
		root.add_child(mi)
	if lod == 0 and not kabuk:
		var body := StaticBody3D.new()
		body.name = "GModelCarp"
		body.collision_layer = 1
		body.set_meta("no_climb", true)
		for sh: Shape3D in _sekiller(ad, xf):
			var cs := CollisionShape3D.new()
			cs.shape = sh
			body.add_child(cs)
		host.add_child(body)
	ornek_n += 1
	return root


## Malzeme: dış hat ölçekle düzeltilir (lod 0), uzak katmanlarda dış hat yok; gece ay ışığı tabanı
static func _mat_of(ad: String, m: Material, sk: String, s: float, lod: int, si: int, hedef := {}) -> Material:
	if not (m is BaseMaterial3D):
		return m
	var ton: Color = hedef.get("ton", Color.WHITE)
	var kirmizi: Color = hedef.get("kirmizi", Color.WHITE)
	# doygunluk: hedefteki (yerleşime özel; ör. Küçük Ayasofya'nın soldurulması) yoksa katalogdaki
	var dy := float(hedef.get("doygunluk", (katalog().get(ad, {}) as Dictionary).get("doygunluk", 1.0)))
	var doku := String(hedef.get("doku", ""))      # yerleşime özel albedo dokusu (ör. unlu mutfak tezgâhı)
	var key := "%s|%s|%d|%s|%d|%d|%s|%s|%.2f%s" % [ad, sk, mini(lod, 1), gece, si, m.get_instance_id(), ton.to_html(), kirmizi.to_html(), dy, doku]
	if _mat.has(key):
		return _mat[key]
	var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
	# G26b (DÜZELTME 9/23): ton (albedo çarpanı; çadır/sancak çeşidi) ve katalog `doygunluk` (dokunun HSV doygunluğu
	# bir kez düşürülür, dosya değişmez; aşırı turuncu/pembe modeller)
	if doku != "" and ResourceLoader.exists(doku):
		d.albedo_texture = load(doku)
	if ton != Color.WHITE:
		d.albedo_color = Color(d.albedo_color.r * ton.r, d.albedo_color.g * ton.g, d.albedo_color.b * ton.b, d.albedo_color.a)
	if dy < 0.999 and d.albedo_texture != null:
		d.albedo_texture = _soluk_doku(d.albedo_texture, dy)
	if kirmizi != Color.WHITE and d.albedo_texture != null:
		d.albedo_texture = _boya_doku(d.albedo_texture, kirmizi)
	if lod > 0:
		d.next_pass = null
	elif d.next_pass != null and d.next_pass is BaseMaterial3D:
		var k := (d.next_pass as BaseMaterial3D).duplicate() as BaseMaterial3D
		k.grow_amount = k.grow_amount / maxf(s, 1e-3)
		d.next_pass = k
	if gece and not _birlik and not d.emission_enabled:
		d.emission_enabled = true
		d.emission = AY_RENGI * GECE_TABAN
		d.emission_energy_multiplier = 1.0
		if d.albedo_texture != null:
			d.emission_texture = d.albedo_texture
			d.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		else:
			d.emission = Color(AY_RENGI.r * d.albedo_color.r, AY_RENGI.g * d.albedo_color.g, AY_RENGI.b * d.albedo_color.b) * GECE_TABAN
	_mat[key] = d
	return d


## Doygunluğu düşürülmüş doku (önbellekli; mip'li ImageTexture). Doku dosyası değişmez.
static var _soluk := {}

const HazirResim := preload("res://scripts/veri/hazir_resim.gd")

## Dokudan türetilen resim (soldurma, boyama): diskte saklanır (ekran kartından geri okumak + piksel döngüsü doku başına 30-120 ms idi)
static func _turet(t: Texture2D, ad: String, cizen: Callable) -> Image:
	var iz := HazirResim.kaynak_izi(t.resource_path) if t.resource_path != "" else ""
	if iz == "":
		return cizen.call()
	return HazirResim.al(HazirResim.yol("%s_%s" % [ad.get_slice("|", 0), (t.resource_path + ad).md5_text().left(10)], ["res://scripts/world/gmodel.gd"], iz + "|" + ad, ad.get_slice("|", 0)), cizen)


static func _soluk_doku(t: Texture2D, dy: float) -> Texture2D:
	var key := "%d|%.2f" % [t.get_instance_id(), dy]
	if _soluk.has(key):
		return _soluk[key]
	var img := _turet(t, "soluk|%.4f" % dy, _soluk_resmi.bind(t, dy))
	if img == null:
		_soluk[key] = t
		return t
	var it := ImageTexture.create_from_image(img)
	if t.resource_path != "" and not t.resource_path.contains("::"):      # diske yazılan kurulu ağaç dokuyu buradan yeniden bulur (level/kurulu_kayit.gd)
		it.set_meta("kur_tarif", ["res://scripts/world/gmodel.gd", "_soluk_yol", [t.resource_path, dy]])
	_soluk[key] = it
	return it


static func _soluk_resmi(t: Texture2D, dy: float) -> Image:
	var img := t.get_image()
	if img == null:
		return null
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	img.adjust_bcs(1.0, 1.0, dy)          # motorun kendi doygunluk ayarı (C++; piksel döngüsü yok)
	img.generate_mipmaps()
	return img


static func _soluk_yol(yol: String, dy: float) -> Texture2D:
	return _soluk_doku(load(yol) as Texture2D, dy)


## G26b (DÜZELTME 9): kırmızı bezin rengi değişir (yeşil sancak). Dokunun kırmızı baskın pikselleri (r > 1,35·g ve
## r > 1,35·b) hedef renge, parlaklığı korunarak boyanır; öteki pikseller (direk, alem) aynı. 512 px'e indirilir (bir kez,
## önbellekli; ~0,26 M piksel). Doku dosyası değişmez.
static func _boya_doku(t: Texture2D, hedef_renk: Color) -> Texture2D:
	var key := "boya|%d|%s" % [t.get_instance_id(), hedef_renk.to_html()]
	if _soluk.has(key):
		return _soluk[key]
	var img := _turet(t, "boya|" + str(hedef_renk), _boya_resmi.bind(t, hedef_renk))
	_soluk[key] = ImageTexture.create_from_image(img) if img != null else t
	return _soluk[key]


static func _boya_resmi(t: Texture2D, hedef_renk: Color) -> Image:
	var img := t.get_image()
	if img == null:
		return null
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() > 512:
		img.resize(512, 512 * img.get_height() / img.get_width(), Image.INTERPOLATE_BILINEAR)
	var d := img.get_data()
	var hl := maxf(hedef_renk.r, maxf(hedef_renk.g, hedef_renk.b))
	for i in range(0, d.size(), 3):
		var r := d[i]
		if r > d[i + 1] * 1.35 and r > d[i + 2] * 1.35 and r > 40:
			var k := r / 255.0 / maxf(hl, 0.05)
			d[i] = clampi(int(hedef_renk.r * k * 255.0), 0, 255)
			d[i + 1] = clampi(int(hedef_renk.g * k * 255.0), 0, 255)
			d[i + 2] = clampi(int(hedef_renk.b * k * 255.0), 0, 255)
	img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGB8, d)
	img.generate_mipmaps()
	return img


## Ağzı açık çuvalın içi: "esya_barut_torbasi" modelinin içi kara barut; aynı model yiyecek ve kum çuvalı olarak da duruyor
## (ordugâh, mutfak, rıhtım, boğaz). Dokunun kara pikselleri tahıl rengine boyanır, taneleri kalır (bir kez, önbellekli; 512 px).
## Yalnız barutun atlastaki yerleri: bezin kıvrım gölgesi de koyu
const TAHIL_YER: Array[Rect2i] = [Rect2i(138, 368, 210, 140), Rect2i(308, 88, 126, 124), Rect2i(384, 348, 58, 94), Rect2i(0, 143, 90, 42)]


static func _tahil_doku(t: Texture2D, renk: Color) -> Texture2D:
	var key := "tahil|%d|%s" % [t.get_instance_id(), renk.to_html()]
	if _soluk.has(key):
		return _soluk[key]
	var img := _turet(t, "tahil|" + str(renk), _tahil_resmi.bind(t, renk))
	_soluk[key] = ImageTexture.create_from_image(img) if img != null else t
	return _soluk[key]


static func _tahil_resmi(t: Texture2D, renk: Color) -> Image:
	var img := t.get_image()
	if img == null:
		return null
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() > 512:
		img.resize(512, 512 * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
	var d := img.get_data()
	var r := renk.r * 255.0
	var g := renk.g * 255.0
	var b := renk.b * 255.0
	var en := img.get_width()
	var ol := en / 512.0
	for q: Rect2i in TAHIL_YER:
		for y in range(int(q.position.y * ol), mini(int(q.end.y * ol), img.get_height())):
			for x in range(int(q.position.x * ol), mini(int(q.end.x * ol), en)):
				var i := (y * en + x) * 3
				var p := d[i]
				if p < 64:
					var k := 0.66 + p * 0.0085 + ((i * 7919) % 97) * 0.0016      # koyu aralık, açık tane
					var w := clampf((64 - p) * 0.06, 0.0, 1.0)                 # bez kıvrımına yumuşak geçiş
					d[i] = int(lerpf(p, minf(r * k, 255.0), w))
					d[i + 1] = int(lerpf(d[i + 1], minf(g * k, 255.0), w))
					d[i + 2] = int(lerpf(d[i + 2], minf(b * k, 255.0), w))
	img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGB8, d)
	img.generate_mipmaps()
	return img


## Ak üstüne mavi çizgili tabağın kabı toprak rengine boyanır (emaye kantin tabağı gibi duruyordu); yemeğin kendisi değişmez
static func _kap_doku(t: Texture2D, renk: Color) -> Texture2D:
	var key := "kap|%d|%s" % [t.get_instance_id(), renk.to_html()]
	if _soluk.has(key):
		return _soluk[key]
	var img := _turet(t, "kap|" + str(renk), _kap_resmi.bind(t, renk))
	_soluk[key] = ImageTexture.create_from_image(img) if img != null else t
	return _soluk[key]


static func _kap_resmi(t: Texture2D, renk: Color) -> Image:
	var img := t.get_image()
	if img == null:
		return null
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() > 256:
		img.resize(256, 256 * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
	var d := img.get_data()
	for i in range(0, d.size(), 3):
		var r := d[i]
		var b := d[i + 2]
		if r + b < 90:
			continue
		var k := 0.0
		if b > r + 24:
			k = 0.62 + r * 0.0012                      # mavi kuşak: koyu sırlı kenar
		elif r - b < 52 and r > 96:
			k = 0.5 + r * 0.0022                       # ak yüz: açık toprak
		if k > 0.0:
			d[i] = mini(int(renk.r * 255.0 * k), 255)
			d[i + 1] = mini(int(renk.g * 255.0 * k), 255)
			d[i + 2] = mini(int(renk.b * 255.0 * k), 255)
	img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGB8, d)
	img.generate_mipmaps()
	return img


## Çarpışma: model noktaları (dönüşüm gömülü) yatayda 2×2 bölünür, her çeyreğin dışbükey kabuğu (iç avlu/geçit
## dolmasın diye tek kabuk değil). Model + ölçek + açı başına paylaşılan şekiller.
static func _sekiller(ad: String, xf: Transform3D) -> Array:
	var key := "%s|%.3f|%.3f|%.2f|%.2f" % [ad, olcek_of(xf), xf.basis.get_euler().y, xf.origin.x, xf.origin.z]
	if _sekil.has(key):
		return _sekil[key]
	var pts: PackedVector3Array = (_bilgi.get(ad, {}) as Dictionary).get("noktalar", PackedVector3Array())
	var ab := xf * kutu(ad)
	var c := ab.get_center()
	# PackedVector3Array değer türü: dizideki öğeye ekleme kopyaya gider; dört ayrı dizi
	var g0 := PackedVector3Array()
	var g1 := PackedVector3Array()
	var g2 := PackedVector3Array()
	var g3 := PackedVector3Array()
	var adim := maxi(1, pts.size() / 2400)
	for i in range(0, pts.size(), adim):
		var w := xf * pts[i]
		var gi := (1 if w.x > c.x else 0) + (2 if w.z > c.z else 0)
		match gi:
			0: g0.append(w)
			1: g1.append(w)
			2: g2.append(w)
			_: g3.append(w)
	var out: Array = []
	for g: PackedVector3Array in [g0, g1, g2, g3]:
		if g.size() < 8:
			continue
		var cp := ConvexPolygonShape3D.new()
		cp.points = g
		out.append(cp)
	_sekil[key] = out
	return out


## Modelin tepesi (host yereli): [en yüksek 3 m'lik kümenin yatay ortası + tepe y, en yüksek nokta]
static func ust(ad: String, hedef: Dictionary) -> Array:
	var xf := donusum(ad, hedef)
	var key := "%s|%.3f|%.3f" % [ad, olcek_of(xf), xf.basis.get_euler().y]
	if _ust.has(key):
		return _ust[key]
	var pts: PackedVector3Array = (_bilgi.get(ad, {}) as Dictionary).get("noktalar", PackedVector3Array())
	var top := -INF
	var tepe := Vector3.ZERO
	for v in pts:
		var w := xf * v
		if w.y > top:
			top = w.y
			tepe = w
	var acc := Vector3.ZERO
	var n := 0
	for v in pts:
		var w := xf * v
		if w.y > top - 3.0:
			acc += Vector3(w.x, 0, w.z)
			n += 1
	var u := Vector3(acc.x / maxi(n, 1), top, acc.z / maxi(n, 1))
	var r := [u, tepe]
	_ust[key] = r
	return r


## Konma noktası (host yereli): modelin görsel yüzeyinde. Tepe kümesinin çevresinde (yarıçap 1,5–4 m) yukarıdan aşağı
## ışınlar; yüzeyi yatay sayılan (normal.y ≥ 0,55) en yüksek isabet. Bulunamazsa en yüksek noktanın altı.
static func konma(ad: String, hedef: Dictionary) -> Vector3:
	var xf := donusum(ad, hedef)
	var u: Array = ust(ad, hedef)
	var tepe: Vector3 = u[1]
	var sb := _sablon_of(ad)
	var tris: Array = []        # [a, b, c] dünya (host) yereli
	for e: Dictionary in sb:
		var mxf: Transform3D = xf * (e["xf"] as Transform3D)
		var mesh: Mesh = e["mesh"]
		for si in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue          # 0.99.136: yarım yüklenmiş kaynak (yük altında bölüm kapanırken; tam136 Bölüm 6/16)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ia = arr[Mesh.ARRAY_INDEX]
			var idx: PackedInt32Array = ia if ia is PackedInt32Array else PackedInt32Array()
			var cnt := idx.size() if idx.size() > 0 else vs.size()
			for t in range(0, cnt - 2, 3):
				var a := mxf * vs[idx[t] if idx.size() > 0 else t]
				var b := mxf * vs[idx[t + 1] if idx.size() > 0 else t + 1]
				var c := mxf * vs[idx[t + 2] if idx.size() > 0 else t + 2]
				if maxf(a.y, maxf(b.y, c.y)) < tepe.y - 12.0:
					continue
				tris.append([a, b, c])
	# Çarpışma kabuğunun üçgenleri (oyuncu/Nihat kabuğun üstünde durur): kapak, görsel yüzey ile kabuğun ±0,25 m
	# uyuştuğu yerde olmalı (görselde ±0,3 m ölçütü + FLIGHTCHECK'in fizik yüzeyi; dışbükey kabuk konik çatının
	# eteğinde balkonu örter: Galata Kulesi)
	var kab: Array = []
	for sh: Shape3D in _sekiller(ad, xf):
		var f := sh.get_debug_mesh().get_faces()
		for i in range(0, f.size() - 2, 3):
			kab.append([f[i], f[i + 1], f[i + 2]])
	var adaylar: Array = [Vector3(tepe.x, 0, tepe.z)]
	for r: float in [0.6, 1.2, 1.8, 2.5, 3.2, 4.0, 5.0, 6.0]:
		for i in 16:
			var ang := TAU * i / 16.0
			adaylar.append(Vector3(tepe.x + cos(ang) * r, 0, tepe.z + sin(ang) * r))
	var best := Vector3.INF
	var yedek := Vector3.INF
	for q: Vector3 in adaylar:
		var o := Vector3(q.x, tepe.y + 5.0, q.z)
		var hit_y := -INF
		var hit_n := Vector3.ZERO
		for t: Array in tris:
			var h = Geometry3D.ray_intersects_triangle(o, Vector3.DOWN, t[0], t[1], t[2])
			if h != null and (h as Vector3).y > hit_y:
				hit_y = (h as Vector3).y
				hit_n = ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).normalized()
		if hit_y == -INF:
			continue
		var kab_y := -INF
		for t: Array in kab:
			var h2 = Geometry3D.ray_intersects_triangle(o, Vector3.DOWN, t[0], t[1], t[2])
			if h2 != null:
				kab_y = maxf(kab_y, (h2 as Vector3).y)
		if kab.is_empty():
			kab_y = hit_y
		if absf(kab_y - hit_y) > 0.25:
			continue
		if absf(hit_n.y) >= 0.55:
			if best == Vector3.INF or hit_y > best.y:
				best = Vector3(o.x, hit_y, o.z)
		elif absf(hit_n.y) >= 0.25 and (yedek == Vector3.INF or hit_y > yedek.y):
			yedek = Vector3(o.x, hit_y, o.z)
	if best == Vector3.INF:
		best = yedek
	if best == Vector3.INF:
		best = tepe
	return best


## Yüzeyin yüksekliği (host yereli, x/z): aşağı ışının modelle isabeti (FLIGHTCHECK konma ölçütü için)
static func yuzey_y(ad: String, hedef: Dictionary, x: float, z: float, y0: float) -> float:
	var xf := donusum(ad, hedef)
	var hit_y := -INF
	for e: Dictionary in _sablon_of(ad):
		var mxf: Transform3D = xf * (e["xf"] as Transform3D)
		var mesh: Mesh = e["mesh"]
		for si in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue          # 0.99.136: yarım yüklenmiş kaynak (yük altında bölüm kapanırken; tam136 Bölüm 6/16)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ia = arr[Mesh.ARRAY_INDEX]
			var idx: PackedInt32Array = ia if ia is PackedInt32Array else PackedInt32Array()
			var cnt := idx.size() if idx.size() > 0 else vs.size()
			for t in range(0, cnt - 2, 3):
				var a := mxf * vs[idx[t] if idx.size() > 0 else t]
				var b := mxf * vs[idx[t + 1] if idx.size() > 0 else t + 1]
				var c := mxf * vs[idx[t + 2] if idx.size() > 0 else t + 2]
				var h = Geometry3D.ray_intersects_triangle(Vector3(x, y0, z), Vector3.DOWN, a, b, c)
				if h != null and (h as Vector3).y > hit_y:
					hit_y = (h as Vector3).y
	return hit_y


## G26: denetimli yerleştirme. Bayrak kapalıysa ya da model yoksa/zayıfsa null (çağıran bugünkü kurucuya döner).
## pos/yaw ebeveyn yerelinde; hedef GModel.kur hedefi (varsayılan kabuk: çarpışma çağıranın kutularında).
static func koy(parent: Node3D, ad: String, pos: Vector3, yaw_deg: float, hedef: Dictionary, lod := 0) -> Node3D:
	if not acik() or not var_mi(ad):
		return null
	if ad == "ordugah_kilim_yatak" and hedef.has("ayak"):      # modeli oda takımı: yere serilince kırmızı topaklar oluyordu
		return load("res://scripts/level/yatak.gd").kur(parent, pos, yaw_deg, hedef["ayak"])
	if ad == "otag_ici_rahle" and hedef.has("boy"):      # modelin altı yırtık ağdı; okuyan yanı ham modelde +x, burada −z
		return load("res://scripts/level/rahle.gd").kur(parent, pos, yaw_deg + (0.0 if String(hedef.get("on", "-z")) == "+x" else -90.0), hedef["boy"])
	var h := Node3D.new()
	h.name = "GM_" + ad
	h.set_meta("gm_ad", ad)      # aynı adlı ikinci düğümü Godot yeniden adlandırıyor: aramalar ada değil buna bakar
	h.position = pos
	h.rotation.y = deg_to_rad(yaw_deg)
	parent.add_child(h)
	var hd := hedef.duplicate()
	if not hd.has("kabuk"):
		hd["kabuk"] = true
	var m := kur(h, ad, hd, lod)
	if m == null:
		h.free()
		return null
	if bool(hd.get("gd", false)):
		birlik(h, bool(hd.get("gece", false)))
	return h


## G26 (KARAR 8): GorselDil kuralı v2 dışı sahnelerde elle (hedef["gd"] = true; otağ, Büro, Edirne, arşiv, lağım, 2026).
## v2 dünyasının içindeyse GorselDil kendisi uygular (çift geçiş yok). Varsayılan kapalı: v2 dışı DIŞ mekânda (eski ordugâh)
## kural modeli çevresindeki kurala girmemiş parçalardan koyu bırakıyor (güneş/ortam ayarı v2'nin; kare kanıtı
## docs/_kanit_mekan26/kare/birlik_*). gece: ay ışığı tabanı (GorselDil.GECE payları).
static func birlik(n: Node, gece_ := false) -> void:
	if not _birlik or n == null:
		return
	var GD = load("res://scripts/world/ist/gorsel_dil.gd")
	var a: Node = GD.aktif
	if a != null and is_instance_valid(a):
		var k = a.get("kok")
		if k is Node and (k as Node).is_ancestor_of(n):
			return
	var eski: bool = GD.gece_mod
	GD.gece_mod = gece_
	GD.uyumla(n)
	GD.gece_mod = eski


## G26 MultiMesh: hedefe göre ölçeklenmiş ağ bir kez pişirilir (dış hat kalınlığı o ölçeğe göre; örnek ölçeği ~1 kalır,
## kontur bozulmaz), her şablon parçası için bir MultiMeshInstance3D. xforms: ebeveyn yerelinde örnek dönüşümleri
## (model tabanı örneğin y'sine oturur). Dönen: kurulan düğümler (boş: bayrak kapalı/model yok).
static var _mm_ag := {}
const AG_TARIF := "kur_tarif"      # level/kurulu_kayit.gd TARIF: ağ kayda değil, nasıl kurulduğu yazılır
const UzakObek := preload("res://scripts/world/uzak_obek.gd")

static func coklu(parent: Node3D, ad: String, hedef: Dictionary, xforms: Array, golge := false, dis_hat := true, kat := "", hucre := 64.0) -> Array:
	var out: Array = []
	if xforms.is_empty() or not acik() or not var_mi(ad):
		return out
	# hücrelere böl: her hücre kendi kutusuyla görüş dışında atlanır ve kendi uzaklığına göre LOD seçer (tek dev MultiMesh
	# kameranın yanında sayıldığı için binlerce örneğin hepsi tam ayrıntıda çiziliyordu)
	var gruplar := {}
	for xf: Transform3D in xforms:
		var ck := Vector2i(floori(xf.origin.x / hucre), floori(xf.origin.z / hucre)) if hucre > 0.0 else Vector2i.ZERO
		if not gruplar.has(ck):
			gruplar[ck] = []
		(gruplar[ck] as Array).append(xf)
	var ags := pismis_ag(ad, hedef, dis_hat)
	for ck: Vector2i in gruplar:
		out.append_array(_coklu_tek(parent, ad, hedef, gruplar[ck], ags, golge, kat))
	if hucre > 0.0:
		for mi: MultiMeshInstance3D in out:      # ayrı çağrıların aynı yerdeki kopyaları birlikte çizilir (uzak_obek.gd)
			UzakObek.yaz(mi)
	ornek_n += xforms.size()
	return out


static func _coklu_tek(parent: Node3D, ad: String, hedef: Dictionary, xforms: Array, ags: Array, golge: bool, kat: String) -> Array:
	var out: Array = []
	for mesh: Mesh in ags:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "GModelMM_" + ad
		mi.multimesh = mm
		mi.set_meta("gmodel", ad)
		mi.set_meta("no_bake", true)
		mi.set_meta("no_walk", true)
		mi.set_meta("xforms", xforms)
		if kat != "":
			mi.set_meta("gmodel_kat", kat)
		elif hedef.has("kat"):
			mi.set_meta("gmodel_kat", String(hedef["kat"]))
		if not _birlik:
			mi.set_meta("birlik_yok", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		if bool(hedef.get("gd", false)):
			birlik(mi, bool(hedef.get("gece", false)))
		out.append(mi)
	return out


## Hedefe göre dönüşümü köşelere gömülü ağlar (şablon parçası başına bir ArrayMesh; malzemeler ölçeğe göre dış hatlı ya da
## dış hatsız). Önbellekli. MultiMesh ve akışlı örtü (Zemin.Ortu) kullanır.
static func pismis_ag(ad: String, hedef: Dictionary, dis_hat := true) -> Array:
	istenen[ad] = true
	var sb := _sablon_of(ad)
	var out: Array = []
	if sb.is_empty():
		return out
	var xf := donusum(ad, hedef)
	var s := olcek_of(xf)
	var sk := "%.3f" % s
	for ei in sb.size():
		var e: Dictionary = sb[ei]
		var key := "%s|%s|%d|%.3f|%s|%s|%s" % [ad, sk, ei, xf.basis.get_euler().y, dis_hat, xf.origin, (hedef.get("ton", Color.WHITE) as Color).to_html() + (hedef.get("kirmizi", Color.WHITE) as Color).to_html() + str(hedef.get("doygunluk", ""))]
		var mesh: Mesh = _mm_ag.get(key)
		if mesh == null:
			var im := ImporterMesh.new()
			var mxf: Transform3D = xf * (e["xf"] as Transform3D)
			var src: Mesh = e["mesh"]
			var mats: Array = e["mats"]
			var nb := mxf.basis.inverse().transposed()
			for si in src.get_surface_count():
				var arr := src.surface_get_arrays(si)
				if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
					continue          # 0.99.136: yarım yüklenmiş kaynak (yük altında bölüm kapanırken; tam136 Bölüm 6/16)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var nv := PackedVector3Array()
				nv.resize(vs.size())
				for i in vs.size():
					nv[i] = mxf * vs[i]
				arr[Mesh.ARRAY_VERTEX] = nv
				var ns = arr[Mesh.ARRAY_NORMAL]
				if ns is PackedVector3Array and (ns as PackedVector3Array).size() == vs.size():
					var nn := PackedVector3Array()
					nn.resize(vs.size())
					for i in vs.size():
						nn[i] = (nb * (ns as PackedVector3Array)[i]).normalized()
					arr[Mesh.ARRAY_NORMAL] = nn
				arr[Mesh.ARRAY_TANGENT] = null
				var m: Material = mats[si] if si < mats.size() else null
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, _mat_of(ad, m, sk, s, 0 if dis_hat else 1, si, hedef) if m != null else null)
			# ayrıntı düzeyleri (pişirme köşeleri yeniden kurduğu için içe aktarmanın LOD'ları kalmaz: yeniden üret)
			im.generate_lods(25.0, 60.0, [])
			mesh = im.get_mesh()
			mesh.set_meta(AG_TARIF, ["res://scripts/world/gmodel.gd", "pismis_ag_no", [ad, hedef.duplicate(true), dis_hat, out.size()]])
			_mm_ag[key] = mesh
		out.append(mesh)
	return out


## Kayıttan (level/kurulu_kayit.gd) kurulan çoklu ağ: pismis_ag'ın i'inci parçası
static func pismis_ag_no(ad: String, hedef: Dictionary, dis_hat: bool, i: int) -> Mesh:
	var l := pismis_ag(ad, hedef, dis_hat)
	return l[i] if i < l.size() else null


## Özet satırı (test: eslenen = yuklenen)
static func ozet(eslenen: int) -> String:
	return "GMODEL ozet eslenen=%d yuklenen=%d istenen=%d ornek=%d acik=%s" % [eslenen, yuklenen.size(), istenen.size(), ornek_n, acik()]

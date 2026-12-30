class_name IstEvler
extends RefCounted
## İstanbul 1453 ev kiti (docs/ISTANBUL_PLAN.md §4; görünüş: docs/ISTANBUL_GORUNUS.md §2–3). Yapı dili Tolga'nın mektup
## bölümünün evleri (ByzCity._house): taş zemin kat, sokağa taşan üst kat (çıkma) ve altında payandalar, tuğla dişli
## korniş, kiremit beşik çatı, kemerli kepenkli pencereler, kemerli ahşap kapı + basamak, duvar kandili, devşirme mermer.
##
## İkinci tur (DOKU-2): 1453 paleti (soluk, sıcak gri-bej-kahve; pembe sıva ve parlak turuncu çatı YOK), duvar
## biçimleri (taş-tuğla şeritli / kireç badana / açık sıva tonları / ahşap çıkmalı / sıvasız moloz taş), çatı tonları
## (kiremit kızıl-kahve, soluk, yosunlu), düz dam ve teras, sundurma, baca; tipler: sıra ev, dükkânlı ev, kule ev,
## yoksul kulübe, avlulu konak, han, fırın, demirci, ambar, Latin evi (3 kat), harap/terk edilmiş ev.
## Renk kuralı: uzak (lod 2, düz renk) ile orta/yakın (dokulu) katmanların GÖRÜNEN rengi aynı: dokulu yüzeyin malzeme
## rengi = palet rengi / dokunun ortalama rengi (_dk).
##
## Arayüz (docs/_ajan/gorev/_istanbul_ortak.md): build_<tip>(host, k, lod, tohum). Yerel koordinat: taban ortası, zemin
## y 0, sokak cephesi +z (çıkma +z'ye taşar), cephe boyu x ekseninde, derinlik z ekseninde. İnsan ölçüsü (kapı, basamak,
## sandık, sundurma) k'den bağımsız; k yalnız kütleyi (cephe boyu, derinlik) ölçekler.
##
## Tırmanma (player.gd: JUMP 3,6 m/sn, STEP_H 0,42 m, g 9,8 → zıplama 0,66 m; Traversal: REACH 2,3, VAULT_MAX 1,1):
##   basamak 0,40 (yürüyerek) · sandık/sıra 1,0 (tırmanma kipinde atlanır) · sundurma/tente 2,2 (tutunup çıkılır) ·
##   saçak 2,2 (kulübe: sundurma gibi tutunulur) / 3,4 / 5,8 / 8,4 (sundurmadan duvara tutunulur; kule ev, teras ve konak dış taş merdivenle).
##   Ara yükseklik yok (0,66–0,95 ve 1,1–2,1 m'de üst yüzey kullanılmaz: yarım tutunma olmasın); teras korkuluğu 1,0 m.
## Şehirde toplu kullanım: mesh(v, tip, lod) ile pişmiş ağ, shapes(v, tip) ile çarpışma (IstSehir).

const Bekle := preload("res://scripts/veri/bekle.gd")

# ---------------------------------------------------------------- palet (ISTANBUL_GORUNUS §2; görünen renkler)
const SIVA := preload("res://scripts/level/kaldirim.gd")
const P_TAS := [Color("868070"), Color("7b7566"), Color("8d8673"), Color("756f60")]          # kireçtaşı / kesme taş
const P_HARC := Color("7a7368")      # taş aralarının harcı (duvar deseninin derz tonu)
const P_SIVA := [Color("978b73"), Color("938870"), Color("9b907a"), Color("8b7f68"), Color("90826b"), Color("867860")]
const P_BADANA := [Color("a19987"), Color("9b9380"), Color("a49d8b")]                       # kirli kireç beyazı
const P_KERPIC := [Color("7a6850"), Color("71604a"), Color("645947")]                       # sıvasız / kerpiç
const P_TUGLA := Color("8a4630")
const P_AHSAP := [Color("584a39"), Color("64523e"), Color("715b41")]
## DOKU-3 (kalite notu 18): ışık altında doygun turuncuya kaçıyordu: soluk kırmızı-kahve Bizans kiremidi, daha az doygun
const P_KIREMIT := [Color("5c3428"), Color("53302a"), Color("5a3b2f"), Color("4b2d25"), Color("624538"), Color("573b31")]
const P_DAM := [Color("7a6a52"), Color("85735a"), Color("6e604c")]
const SHUTTERS := [Color("5a5244"), Color("4e5a4a"), Color("6b4a36"), Color("5a6250")]     # soluk, boyasız ahşap
## Eski adlar (başka dosyalar kullanabilir)
const PLASTERS := P_SIVA
const STONE := Color("b9b29e")
const WOOD := Color("6b5a46")
const BRICK := Color("a8553a")
const DARK := Color("1e1a18")
const GF := 3.0             # zemin kat
const UF := 2.7             # üst kat
const OVER := 0.7           # çıkma (cumba) çıkıntısı
const RISE := 1.7           # çatı sırtı (eğim ≤ 25°: yürünür)
const STEP := 0.40
const CRATE := 1.0
const SHED := 2.2
const KULUBE_H := 2.2

## CityPlan'ın eski ev ölçüleri (CityHouses.VARIANTS) v < ESKI için aynen (eski dünya); v2 yeni tabloyu kullanır.
## YENI: [cephe m, derinlik m, kat] (kat 0: kulübe). Her ölçü üç kez (üç farklı duvar/çatı biçimi) sıralanır.
const YENI := [
	[4.0, 8.0, 1], [5.0, 8.0, 1], [5.0, 9.0, 1], [6.0, 9.0, 1], [7.0, 10.0, 1], [8.0, 10.0, 1],
	[4.0, 8.0, 2], [5.0, 9.0, 2], [6.0, 9.0, 2], [6.0, 10.0, 2], [7.0, 10.0, 2], [8.0, 11.0, 2], [5.0, 10.0, 2],
	[5.0, 6.0, 1], [6.0, 7.0, 1], [7.0, 7.0, 1], [5.0, 7.0, 2], [6.0, 7.0, 2],
	[5.0, 10.0, 3], [6.0, 11.0, 3], [7.0, 12.0, 3],
	[4.0, 5.0, 0], [5.0, 6.0, 0], [6.0, 6.0, 0],
	[10.0, 12.0, 2], [12.0, 12.0, 2],                     # han, konak
]
const BICIM := 3

static func eski_sayi() -> int:
	return CityHouses.VARIANTS.size()


## v2 örnekleri: kat (0 kulübe, 1, 2, 3) ve en az/en çok cepheye göre süzülmüş liste (sokak dizicisi kullanır)
static func ornekler(kat: int, min_w := 0.0, max_w := 99.0, max_d := 99.0) -> Array:
	var out: Array = []
	for i in YENI.size():
		var r: Array = YENI[i]
		if int(r[2]) == kat and float(r[0]) >= min_w and float(r[0]) <= max_w and float(r[1]) <= max_d:
			for b in BICIM:
				out.append(eski_sayi() + i * BICIM + b)
	return out


## Döner: Vector3(cephe, saçak yüksekliği, derinlik)
static func dims(v: int) -> Vector3:
	var n0 := eski_sayi()
	if v < n0:
		var d: Array = CityHouses.VARIANTS[v % n0]
		var floors := int(d[2])
		var eave := 3.4 if floors <= 1 else GF + (floors - 1) * UF + 0.1
		return Vector3(int(d[0]) * 2.0, eave, int(d[1]) * 2.0)
	var r: Array = YENI[((v - n0) / BICIM) % YENI.size()]
	var kat := int(r[2])
	var h := KULUBE_H if kat == 0 else (3.4 if kat == 1 else GF + (kat - 1) * UF + 0.1)
	return Vector3(float(r[0]), h, float(r[1]))


static func variant_count() -> int:
	return eski_sayi()


static func yeni_mi(v: int) -> bool:
	return v >= eski_sayi()


# ---------------------------------------------------------------- kayıt (arayüz)

## Evler anıt değildir: şehir kurucusu sokak kenarlarına dizer. Kayıt yalnız örnek amaçlı (önizleme).
static func catalog() -> Array:
	return []


# ---------------------------------------------------------------- tipler

static func build_sira_ev(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	var v := eski_sayi() + tohum % (YENI.size() * BICIM)
	var d := dims(v)
	ev(host, d.x * maxf(k, 0.6), d.z * maxf(k, 0.6), d.y, tohum, lod, "sira")


static func build_dukkanli_ev(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	var d := dims(eski_sayi() + (6 + tohum % 7) * BICIM)
	ev(host, d.x * maxf(k, 0.6), d.z * maxf(k, 0.6), d.y, tohum, lod, "dukkan")


## Kule ev: dar, üç katlı, düz damlı ve mazgallı (sur dibi); dış taş merdivenle dama çıkılır
static func build_kule_ev(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 6.0, 6.0, 9.8, tohum, lod, "kule")


static func build_kulube(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 5.0, 5.0, KULUBE_H, tohum, lod, "kulube")


static func build_konak(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 12.0, 10.0, GF + UF + 0.1, tohum, lod, "konak")


static func build_han(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 12.0, 10.0, GF + UF + 0.1, tohum, lod, "han")


static func build_firin(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 7.0, 8.0, 3.4, tohum, lod, "firin")


static func build_demirci(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 7.0, 8.0, 3.4, tohum, lod, "demirci")


static func build_ambar(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 9.0, 9.0, GF + UF + 0.1, tohum, lod, "ambar")


static func build_latin(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 7.0, 10.0, GF + 2.0 * UF + 0.1, tohum, lod, "latin")


static func build_harap(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 7.0, 8.0, GF + UF + 0.1, tohum, lod, "harap")


static func build_teras(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	ev(host, 7.0, 8.0, 3.4, tohum, lod, "teras")


## Harabe: yıkık zemin kat duvarları (≤ 0,4 m'lik kırık basamaklarla üstüne çıkılır), ot, moloz
static func build_harabe(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum * 131 + 7
	var L := rng.randf_range(6.0, 10.0) * maxf(k, 0.6)
	var D := rng.randf_range(5.0, 8.0) * maxf(k, 0.6)
	var hs := [1.0, 2.4, 2.8, 0.6]
	var tas: Color = P_KERPIC[tohum % P_KERPIC.size()].lerp(P_TAS[tohum % 4], 0.5)
	for i in 4:
		var h: float = hs[(i + tohum) % 4]
		var horiz := i % 2 == 0
		var sz := Vector3(L, h, 0.6) if horiz else Vector3(0.6, h, D - 1.2)
		var p := Vector3(0, h * 0.5, (D * 0.5 - 0.3) * (1 if i == 0 else -1)) if horiz else Vector3((L * 0.5 - 0.3) * (1 if i == 1 else -1), h * 0.5, 0)
		if i == 0:
			var w := (L - 1.6) * 0.5
			for sd in [-1, 1]:
				_block(host, Vector3(w, h, 0.6), Vector3(sd * (0.8 + w * 0.5), h * 0.5, D * 0.5 - 0.3), tas, "rubble", lod)
			continue
		_block(host, sz, p, tas, "rubble", lod)
	if lod >= 2:
		return
	var top: float = hs[(2 + tohum) % 4]
	var n := int(ceil(top / STEP))
	for s in n:
		var hh := minf((s + 1) * STEP, top)
		_block(host, Vector3(0.9, hh, 0.7), Vector3(-L * 0.5 + 0.9 + s * 0.7, hh * 0.5, -D * 0.5 + 0.95), tas.darkened(0.08), "rubble", lod)
	if lod == 0:
		for i in 6:
			var q := Vector3(rng.randf_range(-L * 0.35, L * 0.35), 0.15, rng.randf_range(-D * 0.3, D * 0.3))
			Props.box(host, Vector3(rng.randf_range(0.4, 0.9), 0.3, rng.randf_range(0.3, 0.7)), q, tas.darkened(0.15), Vector3(0, rng.randf() * 90.0, 0))
			Props.ball(host, rng.randf_range(0.3, 0.6), q + Vector3(0.8, 0.0, 0.5), Color("6e7f4e"), Vector3(1, 0.5, 1), 6)
		Props.box(host, Vector3(L - 1.2, 0.04, D - 1.2), Vector3(0, 0.02, 0), Color("7a8a4a"))


## Sundurma: 2,2 m düz damlı ahşap sundurma (sokaktan çatıya yolun ikinci basamağı). Yerel: duvara +z'den yaslanır.
static func build_sundurma(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	_sundurma(host, 0.0, 2.6, 1.6, 0.0, lod)


## Sandık yığını: 1,0 m (tırmanma kipinde atlanır), yanında 0,40 m'lik basamak taşı (yürüyerek)
static func build_sandik(host: Node3D, k: float = 1.0, lod: int = 0, tohum: int = 0) -> void:
	if lod >= 2:
		return
	Props.solid(host, Vector3(1.0, CRATE, 1.0), Vector3(0, CRATE * 0.5, 0), Color("8a6f4f"))
	Props.solid(host, Vector3(0.9, STEP, 0.9), Vector3(0, STEP * 0.5, 1.0), Color("aaa38f"))
	if lod == 0:
		for y in [0.25, 0.75]:
			Props.box(host, Vector3(1.02, 0.06, 1.02), Vector3(0, y, 0), Color("5a4a36"))


## Dış taş merdiven: 0,30 m'lik basamaklarla yükseklik h'ye (yerel: +x yönünde çıkar, duvar −z'de)
static func build_merdiven(host: Node3D, h: float, lod: int = 0) -> void:
	var n := int(ceil(h / 0.30))
	var rise := h / n
	for i in n:
		var hh := (i + 1) * rise
		_block(host, Vector3(0.34, hh, 1.1), Vector3(i * 0.32, hh * 0.5, 0), P_TAS[1], "ashlar", lod)
	if lod == 0:
		Props.box(host, Vector3(n * 0.32, 0.06, 0.06), Vector3(n * 0.16 - 0.16, h * 0.5 + 1.0, 0.52), WOOD, Vector3(0, 0, rad_to_deg(atan2(h, n * 0.32))))


# ---------------------------------------------------------------- plan (görünüş ve çarpışma aynı plandan)

## Evin bütün kararları (biçim, renk, çatı, ekler) tohum ve tipten: ev() ve shapes() aynı planı kullanır.
static func plan(L: float, D: float, H: float, tohum: int, tip: String) -> Dictionary:
	var ek_ := ek(tip)
	tip = taban_tip(tip)
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum * 7919 + hash(tip)
	var p := {"L": L, "D": D, "H": H, "tip": tip, "tohum": tohum}
	# tek katlı evde (saçak 3,4) gövde bir bütün: 3,0'dan sonraki 0,4 m "üst kat" sayılıyor, evde hiç pencere olmuyordu
	var gf := GF if H >= GF + 1.0 else H
	p["gf"] = gf
	# Duvar biçimi: 0 taş-tuğla şeritli, 1 kireç badana, 2 açık sıva, 3 ahşap çıkmalı, 4 sıvasız moloz/kerpiç
	var bicim := tohum % 5
	match tip:
		"kulube": bicim = 4
		"konak", "han", "latin", "ambar": bicim = 0 if tohum % 3 != 2 else 1
		"harap": bicim = [4, 2, 0][tohum % 3]
		"demirci", "firin": bicim = [0, 4, 2][tohum % 3]
		"kule": bicim = 0
	p["bicim"] = bicim
	var tas: Color = P_TAS[tohum % P_TAS.size()]
	var ust: Color = P_SIVA[(tohum / 5) % P_SIVA.size()]
	match bicim:
		0:
			ust = tas if tohum % 2 == 0 else P_SIVA[(tohum / 3) % P_SIVA.size()]
		1:
			ust = P_BADANA[(tohum / 5) % P_BADANA.size()]
		3:
			ust = P_SIVA[(tohum / 7) % P_SIVA.size()].darkened(0.04)
		4:
			tas = P_KERPIC[(tohum / 5) % P_KERPIC.size()]
			ust = tas.lightened(0.04)
	if tip == "harap":
		tas = tas.darkened(0.1)
		ust = ust.darkened(0.14)
	p["tas"] = tas
	p["ust"] = ust
	p["alt_desen"] = "rubble" if bicim == 4 else "ashlar"
	p["ust_desen"] = "rubble" if bicim == 4 else ("ashlar" if bicim == 0 and ust == tas else "plaster")
	# Çıkma: ahşap çıkmalı biçimde tam, sıra/dükkânda çoğunlukla; taş yapılarda yok
	var over := OVER
	if tip in ["kule", "kulube", "ambar", "latin", "han", "firin", "demirci", "teras"] or H <= gf + 0.1:
		over = 0.0
	elif bicim == 0 and tohum % 3 == 0:
		over = 0.0
	p["over"] = over
	# Çatı: kiremit (tonlar), düz dam, teras; kulübede alçak tek eğimli
	var cati := "kiremit"
	if tip == "kule":
		cati = "mazgal"
	elif tip == "teras":
		cati = "teras"
	elif tip == "kulube":
		cati = "duz" if tohum % 3 == 0 else "kiremit"
	elif tip in ["firin", "demirci"]:
		cati = "duz" if tohum % 2 == 0 else "kiremit"
	elif tip in ["sira", "dukkan"] and H < 4.0 and tohum % 6 == 0:
		cati = "duz"
	p["cati"] = cati
	var kr: Color = P_KIREMIT[(tohum / 2) % P_KIREMIT.size()]
	if tip == "harap":
		kr = kr.darkened(0.15).lerp(Color("6e7f4e"), 0.2)
	p["kiremit"] = kr
	p["dam"] = P_DAM[tohum % P_DAM.size()]
	p["kepenk"] = SHUTTERS[(tohum * 3) % SHUTTERS.size()]
	p["ahsap"] = P_AHSAP[tohum % P_AHSAP.size()]
	# Sundurma (2,2 m, cephede): sokaktan çatıya ikinci yol; dükkânda tente var
	p["sundurma"] = (tip in ["sira", "harap", "latin"] and tohum % 4 == 1 and L >= 5.0) or tip in ["konak", "han"]
	p["baca"] = tip in ["firin", "demirci"] or (cati == "kiremit" and rng.randf() < 0.45)
	# Dış merdiven (teras ve kule dama; konakta üst kat sofaya)
	p["merdiven"] = tip in ["teras", "kule"]
	p["ek"] = ek_
	if ek_ == "dam":
		# ÇATI ROTASI (IstCati, docs/ISTANBUL_CATI.md): yürünür düz dam; dam üstünde baca, saman/küp ve dış merdiven yok
		# (rotanın merdivenleri ve köprüleri IstCati'nin parçaları). Renk, biçim, pencere, kapı aynı plandan (rng sırası aynı).
		p["cati"] = "duz"
		p["baca"] = false
		p["merdiven"] = false
	return p


## ÇATI ROTASI: tip eki ("sira~dam": aynı ev, düz damlı). Taban tip bütün eski kararlarda kullanılır.
static func taban_tip(tip: String) -> String:
	return tip.get_slice("~", 0)


static func ek(tip: String) -> String:
	return tip.get_slice("~", 1) if tip.contains("~") else ""


# ---------------------------------------------------------------- ev gövdesi

## Ev: L cephe (x), D derinlik (z), H saçak; tip "sira" | "dukkan" | "kule" | "kulube" | "konak" | "han" | "firin" |
## "demirci" | "ambar" | "latin" | "harap" | "teras". lod 0 tam ayrıntı + çarpışma; lod 1 gövde, çıkma, çatı, koyu
## pencere/kapı boşlukları (çarpışma aynı); lod 2 gövde + çatı (çarpışmasız, uzak siluet; renkler aynı).
static func ev(host: Node3D, L: float, D: float, H: float, tohum: int, lod: int, tip := "sira") -> void:
	var p := plan(L, D, H, tohum, tip)
	tip = String(p["tip"])
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum * 97 + 13
	var gf: float = p["gf"]
	var over: float = p["over"]
	var tas: Color = p["tas"]
	var ust: Color = p["ust"]
	var fz := D * 0.5
	var cati := String(p["cati"])
	# Gövde: zemin kat (taş) ve üst kat(lar)
	_block(host, Vector3(L, gf, D), Vector3(0, gf * 0.5, 0), tas, String(p["alt_desen"]), lod)
	if H > gf + 0.1:
		var up := _block(host, Vector3(L, H - gf, D + over), Vector3(0, gf + (H - gf) * 0.5, over * 0.5), ust, String(p["ust_desen"]), lod)
		up.set_meta("facade", true)
	if lod == 0:
		_th = Tahta.new()
	_cati(host, p, lod)
	if lod >= 2:
		return
	if lod == 0:
		_duvar_isi(host, p)
	# Tuğla şeritler (taş-tuğla şeritli biçim): cephede ve yanlarda ince kuşaklar
	if int(p["bicim"]) == 0 and lod == 0:
		var ys := [1.1, 2.2] if H <= gf + 0.1 else [1.1, 2.2, gf + 1.0]
		for y: float in ys:
			if y > H - 0.3:
				continue
			var zz := fz + (over if y > gf else 0.0)
			var kus := Props.box(host, Vector3(L + 0.04, 0.24, 0.05), Vector3(0, y, zz + 0.002), P_TUGLA)
			# Dokunun kendisi kızıl: tuğla rengiyle çarpılınca duvarın öbür tuğla sıralarının yanında kıpkırmızı şerit oluyordu
			Props.set_pattern(kus, Color(0.40, 0.31, 0.28), "brick")
	# Ahşap çıkma: üst kat baştan başa sıvalı; ağaç yalnız köşe tahtalarında ve sıvanın içinden ince görünen iki hatılda (pencere
	# altı, saçak altı). Açıkta dikmeler ve çapraz payandalar Orta Avrupa çatkı evi gibi duruyordu, İstanbul'da böyle ev yoktu
	if int(p["bicim"]) == 3 and H > gf + 0.1 and lod == 0:
		for sx: float in [-1.0, 1.0]:
			_th.k(Vector3(0.12, H - gf - 0.1, 0.05), Vector3(sx * (L * 0.5 - 0.055), gf + (H - gf) * 0.5, fz + over + 0.012), p["ahsap"])
		for y: float in [gf + 0.46, H - 0.34]:
			_th.k(Vector3(L - 0.2, 0.09, 0.03), Vector3(0, y, fz + over + 0.004), (p["ahsap"] as Color).lightened(0.08))
	# Korniş ve kat kirişi
	if cati == "kiremit" or cati == "harap":
		Props.box(host, Vector3(L + 0.1, 0.07 if lod == 0 else 0.16, 0.14), Vector3(0, H - (0.055 if lod == 0 else 0.1), fz + over), _dk(P_TUGLA, ""))
		if lod == 0:      # testere dişi tuğla sırası (Bizans saçağı)
			Props.box(host, Vector3(L + 0.06, 0.06, 0.08), Vector3(0, H - 0.21, fz + over), P_TUGLA.darkened(0.1))
			var nt := int(L / 0.17)
			for i in nt:
				_tas(host, Vector3(0.1, 0.085, 0.1), Vector3(-L * 0.5 + (i + 0.5) * L / nt, H - 0.135, fz + over + 0.02), P_TUGLA, Vector3(0, 45, 0))
	if H > gf + 0.1:
		if lod == 0:
			_th.k(Vector3(L + 0.1, 0.2, 0.18), Vector3(0, gf + 0.05, fz + over), p["ahsap"])
		else:
			Props.box(host, Vector3(L + 0.1, 0.2, 0.18), Vector3(0, gf + 0.05, fz + over), p["ahsap"])
	# Pencereler
	var harap := tip == "harap"
	var kapi_w := kapi_en(tip)
	var dx := kapi_x(p)
	var floors := maxi(1, int(round((H - gf) / UF)))
	var wn := 1 if L < 5.0 else (2 if L < 7.0 else 3)
	if tip in ["han", "konak"]:
		wn = int(L / 2.6)
	if H > gf + 0.1:
		for fl in floors:
			var wy := pencere_y(gf, H, fl)
			if wy < 0.0:
				continue
			for i in wn:
				var x := -L * 0.5 + (i + 0.5) * L / wn
				_window(host, Vector3(x, wy, fz + over + 0.03), p, rng, lod, tip == "konak" and fl == 0)
	else:
		for x: float in tek_kat_pencere(p):
			_window(host, Vector3(x, tek_kat_y(H), fz + 0.03), p, rng, lod, false)
	_arka_yan(host, p, lod)
	# Kapı
	var kapi_h := 1.9
	match tip:
		"kulube": kapi_h = 1.65
		"han", "ambar": kapi_h = 2.6
		"konak": kapi_h = 2.4
	if tip != "demirci":
		if lod == 0:
			_kapi(host, dx, kapi_w, kapi_h, fz, p, harap, tip in ["han", "ambar", "konak"])
			_tas(host, Vector3(kapi_w + 0.5, 0.14, 0.52), Vector3(dx, 0.07, fz + 0.25), P_TAS[2])
			if harap:
				for i in 3:
					_th.k(Vector3(kapi_w + 0.2, 0.16, 0.04), Vector3(dx, 0.5 + i * 0.55, fz + 0.1), p["ahsap"], Vector3(0, 0, -8.0 + i * 9.0))
		else:
			Props.box(host, Vector3(kapi_w, kapi_h, 0.06), Vector3(dx, kapi_h * 0.5, fz + 0.02), Color("3e3022") if not harap else Color("1e1a18"))
	match tip:
		"dukkan":
			var rs := RandomNumberGenerator.new()      # tentenin rengi katmana göre değişmesin
			rs.seed = tohum * 71 + 3
			_shop(host, L, fz, rs, lod)
		"han": _han(host, p, lod)
		"firin": _firin(host, p, lod)
		"demirci": _demirci(host, p, lod)
		"latin", "ambar": _depo_kapilari(host, p, lod)
	if bool(p["sundurma"]):
		var sy := sundurma_yer(p)
		_sundurma(host, sy.x, SUNDURMA_W, 1.3, fz, lod, sy.y)
	if bool(p["merdiven"]):
		_dis_merdiven(host, p, lod)
	if lod != 0:
		return
	# Çıkmanın altında payandalar, kiriş uçları
	if over > 0.0:
		for i in 4:
			var x := -L * 0.5 + 0.5 + i * (L - 1.0) / 3.0
			_th.k(Vector3(0.12, 0.12, 0.9), Vector3(x, gf - 0.25, fz + 0.35), p["ahsap"], Vector3(-40, 0, 0))
		var nk := int(L / 0.55)
		for i in nk:
			_th.k(Vector3(0.1, 0.11, over + 0.16), Vector3(-L * 0.5 + (i + 0.5) * L / nk, gf - 0.08, fz + over * 0.5 + 0.06), p["ahsap"])
	_th.bitir(host)
	_th = null
	# Duvar kandili (her ikinci ev) ve devşirme mermer
	if tohum % 2 == 0 and not harap and tip != "kulube":
		var lx := dx + kapi_w * 0.5 + 0.35
		Props.box(host, Vector3(0.035, 0.035, 0.48), Vector3(lx, 2.72, fz + 0.24), Color("26221e"))
		Props.ball(host, 0.1, Vector3(lx, 2.36, fz + 0.46), Color("8a6a3a"), Vector3(1, 0.42, 1), 8)
	if rng.randf() < 0.3 and tip in ["sira", "konak", "han", "dukkan"]:
		# Devşirme mermer sütunceler: kaide, incelen gövde, başlık; kemerin ayağı başlığa oturur. (Düz, bembeyaz borulardı;
		# hanın ve konağın yüksek kapısında kemere de değmiyordu.)
		var mer := Color("9a9384") if tohum % 2 == 0 else Color("8f8a80")
		for sd in [-1.0, 1.0]:
			var o := Vector3(dx + sd * (kapi_w * 0.5 + 0.15), 0.0, fz + 0.1)
			Props.box(host, Vector3(0.27, 0.12, 0.25), o + Vector3(0, 0.2, 0), mer.darkened(0.16))
			Props.cyl(host, 0.115, 0.07, o + Vector3(0, 0.295, 0), mer.darkened(0.06), Vector3.ZERO, 12)
			Props.cyl(host, 0.092, kapi_h - 0.62, o + Vector3(0, 0.33 + (kapi_h - 0.62) * 0.5, 0), mer, Vector3.ZERO, 12, 0.079)      # son değer üst yarıçap (metre), oran değil
			Props.cyl(host, 0.085, 0.2, o + Vector3(0, kapi_h - 0.19, 0), mer.darkened(0.08), Vector3.ZERO, 12, 0.128)
			Props.box(host, Vector3(0.3, 0.08, 0.27), o + Vector3(0, kapi_h - 0.05, 0), mer.darkened(0.12))
	# Harap: dökülmüş sıva, ot, moloz
	if harap:
		for i in 4:
			Props.ball(host, rng.randf_range(0.3, 0.55), Vector3(rng.randf_range(-L * 0.45, L * 0.45), 0.15, fz + 0.4), Color("6e7f4e"), Vector3(1, 0.6, 1), 6)
		Props.box(host, Vector3(1.2, 0.8, 0.04), Vector3(-L * 0.25, gf + 0.9, fz + over + 0.04), _dk(P_TUGLA, "").darkened(0.1))


## Çatı: kiremit beşik (mahya x ekseninde), düz dam, teras, kule mazgalı, harap (çökük ve yamalı)
static func _cati(host: Node3D, p: Dictionary, lod: int) -> void:
	var L: float = p["L"]
	var D: float = p["D"]
	var H: float = p["H"]
	var over: float = p["over"]
	var cati := String(p["cati"])
	var tas: Color = p["tas"]
	match cati:
		"mazgal":
			_block(host, Vector3(L, 0.2, D), Vector3(0, H + 0.1, 0), tas, "ashlar", lod)
			for sd in [-1, 1]:
				_block(host, Vector3(L, 1.0, 0.4), Vector3(0, H + 0.7, sd * (D * 0.5 - 0.2)), tas, "ashlar", lod)
				_block(host, Vector3(0.4, 1.0, D - 0.8), Vector3(sd * (L * 0.5 - 0.2), H + 0.7, 0), tas, "ashlar", lod)
			if lod == 0:
				for i in int(L / 1.2):
					for sd in [-1, 1]:
						Props.box(host, Vector3(0.5, 0.45, 0.42), Vector3(-L * 0.5 + 0.6 + i * 1.2, H + 1.42, sd * (D * 0.5 - 0.2)), _dk(tas, ""))
		"duz", "teras":
			var dam: Color = p["dam"]
			# dış merdivenli evde +x yanında saçak yok (merdivende baş çarpmasın)
			var mr := bool(p["merdiven"])
			var dw := L + (0.1 if mr else 0.2)
			var dx := -0.05 if mr else 0.0
			_block(host, Vector3(dw, 0.18, D + over + 0.2), Vector3(dx, H + 0.09, over * 0.5), dam, "", lod)
			if cati == "teras":
				# korkuluk 1,0 m (sokak cephesinde ve yanlarda; merdiven yanında arkada ağız)
				_block(host, Vector3(L - 0.4, 1.0, 0.3), Vector3(-0.2, H + 0.68, D * 0.5 + over - 0.15), p["ust"], "plaster", lod)
				for sd in [-1, 1]:
					_block(host, Vector3(0.3, 1.0, D * 0.6), Vector3(sd * (L * 0.5 - 0.25), H + 0.68, D * 0.2 + over * 0.5), p["ust"], "plaster", lod)
				if lod == 0:
					# asma çardağı
					# ASCI 44: iki direk üstünde tek yeşil tepsi damda mantar gibi duruyordu; dikmeli, çıtalı, tek tek yapraklı asma
					load("res://scripts/level/agac_kume.gd").asma_cardagi(host, Vector3(0, H + 0.18, -D * 0.1), Vector2(L * 0.62, 2.5), 2.1, p["ahsap"], int(p["tohum"]) % 97)
			elif lod == 0 and String(p.get("ek", "")) != "dam":
				# düz damda saman/odun ya da küp
				# (düz sarı kutuydu) kurutulan ot: alçak yığın, üstünde dağınık saplar
				var o := Vector3(-L * 0.2, H + 0.18, -D * 0.15)
				for q: Array in [[Vector3(0, 0, 0), 0.62, 0.62], [Vector3(0.42, 0, 0.16), 0.44, 0.5], [Vector3(-0.4, 0, -0.14), 0.42, 0.44]]:
					Props.ball(host, q[1], o + q[0], Color("7d6e47"), Vector3(1.15, q[2], 0.95), 12)
				for i in 46:
					var a := i * 2.399
					var u := sqrt((i + 0.5) / 46.0)
					_th.k(Vector3(0.022, 0.5, 0.014), o + Vector3(cos(a) * u * 0.95, 0.4 * (1.0 - u * u) + 0.03, sin(a) * u * 0.62), Color("94814f").lightened(0.12 * (i % 3)), Vector3(62.0 + (i % 5) * 9.0, i * 47.0, 0))
		_:
			_roof(host, L + 0.8, D + over + 1.0, Vector3(0, H, over * 0.5), p["kiremit"], lod, String(p["tip"]) == "harap", int(p["tohum"]))
			if bool(p["baca"]):
				var bx := (float(int(p["tohum"]) % 5) / 4.0 - 0.5) * L * 0.6
				var bg := _block(host, Vector3(0.6, RISE + 1.2, 0.6), Vector3(bx, H + (RISE + 1.2) * 0.5, -D * 0.22), tas.lerp(P_TUGLA, 0.45).darkened(0.1), "", maxi(lod, 1) if lod < 2 else 2)
				if lod == 0:
					_gizli(bg)
					_baca(host, Vector3(bx, H, -D * 0.22), RISE + 1.2, tas, int(p["tohum"]))


## Baca (düz bir dikdörtgen kutuydu): sıra sıra taş ve tuğla gövde, taşan bilezik, dört ayak üstünde kiremit kapak
static func _baca(host: Node3D, dip: Vector3, boy: float, tas: Color, tohum: int) -> void:
	var y := boy * 0.3
	var i := 0
	while y < boy - 0.42:
		var tugla := i % 3 == 2
		var h := 0.11 if tugla else 0.2
		var g := 0.5 if tugla else 0.53
		var c := (P_TUGLA.lerp(tas, 0.25) if tugla else tas).darkened(0.12)
		var bol := 0.5 + 0.16 * sin(i * 2.7 + tohum)      # her sırada derz başka yerde
		for sd: float in [-1.0, 1.0]:
			_tas(host, Vector3(g * bol - 0.012, h - 0.014, g * 0.5 - 0.006), dip + Vector3(-g * 0.5 + g * bol * 0.5, y + h * 0.5, sd * g * 0.25), c)
			_tas(host, Vector3(g * (1.0 - bol) - 0.012, h - 0.014, g * 0.5 - 0.006), dip + Vector3(g * 0.5 - g * (1.0 - bol) * 0.5, y + h * 0.5, sd * g * 0.25), c)
		y += h
		i += 1
	Props.box(host, Vector3(0.44, y - boy * 0.3, 0.44), dip + Vector3(0, (y + boy * 0.3) * 0.5, 0), tas.darkened(0.42))      # derzin dibi
	_tas(host, Vector3(0.66, 0.08, 0.66), dip + Vector3(0, y + 0.04, 0), P_TUGLA.lerp(tas, 0.4))
	for sx: float in [-0.22, 0.22]:
		for sz: float in [-0.22, 0.22]:
			_tas(host, Vector3(0.12, 0.24, 0.12), dip + Vector3(sx, y + 0.2, sz), P_TUGLA.lerp(tas, 0.3))
	Props.box(host, Vector3(0.3, 0.2, 0.3), dip + Vector3(0, y + 0.17, 0), Color("1c1613"))      # isli ağız
	for sd: float in [-1.0, 1.0]:
		_tas(host, Vector3(0.7, 0.045, 0.42), dip + Vector3(0, y + 0.4, sd * 0.17), P_TUGLA.darkened(0.08), Vector3(sd * 24.0, 0, 0))


## Kiremit beşik çatı (mahya x ekseninde) ve saçak tahtası. Harap: bir yanı çökük (kirişler görünür), yosun lekeleri.
static func _roof(host: Node3D, w: float, d: float, base: Vector3, col: Color, lod: int, harap := false, tohum := 0) -> void:
	if lod >= 2:
		Props.prism(host, Vector3(d, RISE, w), base + Vector3(0, RISE * 0.5, 0), col, Vector3(0, 90, 0))
		return
	var kendi := lod == 0 and _th == null      # ev() dışından çağrı (çatı kulesi)
	if kendi:
		_th = Tahta.new()
	var roof := MeshInstance3D.new()
	if lod == 0:      # oluklu kiremit sıraları, saçak uçları ve mahya kiremitleriyle
		roof.mesh = Props.cati_ag(Vector3(d, RISE, w), col.lightened(0.06))
		roof.material_override = _kiremit_mat()
	else:
		var pm := PrismMesh.new()
		pm.size = Vector3(d, RISE, w)
		roof.mesh = pm
		roof.material_override = Props.mat(_dk(col, "tiles"), 0.0, false, "tiles")
	roof.position = base + Vector3(0, RISE * 0.5, 0)
	roof.rotation_degrees = Vector3(0, 90, 0)
	host.add_child(roof)
	Props.box(host, Vector3(w + 0.1, 0.12, d + 0.1), base + Vector3(0, 0.02, 0), Color("4a3a2a"))
	if lod == 0:
		var nm := int(w / 0.75)
		for i in nm:      # saçak altında mertek uçları
			for sd: float in [-1.0, 1.0]:
				_th.k(Vector3(0.09, 0.1, 0.42), base + Vector3(-w * 0.5 + (i + 0.5) * w / nm, -0.07, sd * (d * 0.5 - 0.2)), Color("4a3a2a"))
		# yosun/soluk kiremit lekeleri (yüzeyin 3 cm üstünde; çatı tonuna yakın, göze batmaz)
		var ang := atan2(RISE, d * 0.5)
		for i in tohum % 3:
			var t := 0.25 + 0.5 * float((tohum * 7 + i * 13) % 10) / 10.0
			var x := (float((tohum * 11 + i * 17) % 10) / 10.0 - 0.5) * w * 0.6
			var sd := 1.0 if (tohum + i) % 2 == 0 else -1.0
			for q in 3:      # yosun öbekleri (düz levhaydı)
				Props.ball(host, 0.16 - q * 0.03, base + Vector3(x + q * 0.31, RISE * (1.0 - t) + 0.015, sd * (d * 0.5 * t + q * 0.12)), Color("59603c"), Vector3(1.3, 0.28, 1.0), 8)
		if harap:
			# çökük köşe: koyu boşluk + kirişler (kapalı çarpışma altta aynı)
			var hx := -w * 0.22
			Props.box(host, Vector3(w * 0.35, 0.04, d * 0.3), base + Vector3(hx, RISE * 0.55 + 0.04, d * 0.17), Color("1e1a18"), Vector3(-rad_to_deg(ang), 0, 0))
			for i in 4:
				_th.k(Vector3(0.12, 0.12, d * 0.34), base + Vector3(hx - w * 0.15 + i * w * 0.1, RISE * 0.55 + 0.1, d * 0.17), Color("4a3a2a"), Vector3(-rad_to_deg(ang), 0, 0))
	if kendi:
		_th.bitir(host)
		_th = null


# --- cephe düzeni: kapı, sundurma, pencere yerleri TEK yerden (ev, shapes ve climbs aynı sayıları kullanır; kapı yeri
# pencerelerden sonra aynı üreteçten çekiliyordu: görünen sundurma ile çarpışması ayrı yerdeydi, kapı katman değişince zıplıyordu)
const SUNDURMA_W := 2.4

static func kapi_en(tip: String) -> float:
	return float({"kulube": 0.9, "han": 2.4, "ambar": 2.4, "konak": 1.6}.get(tip, 1.1))


## Kapının x'i (yerel, cephe +z)
static func kapi_x(p: Dictionary) -> float:
	var L: float = p["L"]
	var tip := String(p["tip"])
	if tip in ["han", "ambar"]:
		return 0.0
	if tip == "latin" and not bool(p["sundurma"]):
		return 0.0 if L >= 5.4 else -L * 0.5 + 0.95
	if tip == "dukkan":
		return -L * 0.5 + 1.1
	var t := int(p["tohum"])
	if bool(p["sundurma"]) and L < 9.0:
		return (L * 0.5 - kapi_en(tip) * 0.5 - 0.35) * (1.0 if (t / 4) % 2 == 0 else -1.0)      # kapı bir uçta, sundurma öbür yanda
	var rng := RandomNumberGenerator.new()
	rng.seed = t * 131 + 41
	return rng.randf_range(-L * 0.2, L * 0.2)


## Sundurma: (ortasının x'i, sandığın x'i). Kapıya bitişik değil, yanında; sandık kapıdan uzak ucunda (kapının önünü kapatıyordu)
static func sundurma_yer(p: Dictionary) -> Vector2:
	var dx := kapi_x(p)
	var s := -1.0 if dx > 0.0 else 1.0
	var x := dx + s * (kapi_en(String(p["tip"])) * 0.5 + 0.22 + SUNDURMA_W * 0.5)
	return Vector2(x, x + s * (SUNDURMA_W * 0.5 + 0.52))


static func tek_kat_y(H: float) -> float:
	return 1.75 if H > 3.0 else 1.2


## Tek katlı evin sokak penceresi yerleri: kapının, sundurmanın, tezgâhın ve depo kapılarının önüne gelmeyenler
static func tek_kat_pencere(p: Dictionary) -> Array:
	var L: float = p["L"]
	var tip := String(p["tip"])
	if tip in ["demirci", "dukkan", "ambar", "firin"]:
		return []
	var dolu: Array = [[kapi_x(p), kapi_en(tip) * 0.5 + 0.2]]
	if bool(p["sundurma"]):
		var sy := sundurma_yer(p)
		dolu.append([(sy.x + sy.y) * 0.5, (SUNDURMA_W + 1.1) * 0.5])
	for x: float in depo_x(p):
		dolu.append([x, 0.95])
	var out: Array = []
	var n := 2 if L < 7.0 else 3
	for i in n * 2:
		var x := -L * 0.5 + 0.75 + (L - 1.5) * i / (n * 2 - 1.0)
		var bos := true
		for q: Array in dolu:
			if absf(x - float(q[0])) < float(q[1]) + 0.5:
				bos = false
		if bos:
			out.append(x)
			dolu.append([x, 0.9])
			if out.size() >= n - 1:
				break
	return out


## Evin sokak pencereleri (yerel; z = duvar yüzü): gece ışığı bunlardan birine konur. ev() ile aynı düzen, saçak üstünde
## ya da çıkması olmayan evin 0,7 m önünde boşlukta yanan pencere olmaz
static func cephe_pencereleri(v: int, tip: String) -> Array:
	var d := dims(v)
	var p := plan(d.x, d.z, d.y, _tohum(v, tip), tip)
	tip = String(p["tip"])
	var out: Array = []
	var gf: float = p["gf"]
	if d.y > gf + 0.1:
		var wn := 1 if d.x < 5.0 else (2 if d.x < 7.0 else 3)
		if tip in ["han", "konak"]:
			wn = int(d.x / 2.6)
		for fl in maxi(1, int(round((d.y - gf) / UF))):
			var wy := pencere_y(gf, d.y, fl)
			if wy > 0.0:
				for i in wn:
					out.append(Vector3(-d.x * 0.5 + (i + 0.5) * d.x / wn, wy, d.z * 0.5 + float(p["over"])))
	else:
		for x: float in tek_kat_pencere(p):
			out.append(Vector3(x, tek_kat_y(d.y), d.z * 0.5))
	return out


## Latin evi ve ambarın depo kapıları (x): ana kapıya değmeyenler
static func depo_x(p: Dictionary) -> Array:
	var tip := String(p["tip"])
	if not tip in ["latin", "ambar"] or (bool(p["sundurma"])):
		return []
	var L: float = p["L"]
	var dx := kapi_x(p)
	var out: Array = []
	for sd: float in [-1.0, 1.0]:
		var x := dx + sd * maxf(L * 0.3, kapi_en(tip) * 0.5 + 1.1)
		if absf(x) + 0.95 <= L * 0.5:
			out.append(x)
	return out


## Arka ve yan duvarlar (dümdüz boş duvardı): zemin katta avlu kapısı ve ufak parmaklıklı ışıklık, üst katta kepenkli küçük
## pencere. Orta katmanda yalnız koyu boşluklar.
static func _arka_yan(host: Node3D, p: Dictionary, lod: int) -> void:
	var tip := String(p["tip"])
	if tip in ["demirci", "firin"]:
		return
	var L: float = p["L"]
	var D: float = p["D"]
	var H: float = p["H"]
	var gf: float = p["gf"]
	var t := int(p["tohum"])
	var rn := RandomNumberGenerator.new()
	rn.seed = t * 53 + 19
	var yer: Array = []                 # [konum, dışa yön, en, boy, kepenk]
	var ax := (L * 0.5 - 1.0) * (1.0 if t % 2 == 0 else -1.0)
	if tip != "kulube":
		_delik(host, Vector3(ax, 0.92, -D * 0.5), Vector3.FORWARD, 0.86, 1.84, 2, p, lod)
	if L >= 5.0 or tip == "kulube":
		yer.append([Vector3(-ax * 0.7, 1.75 if gf > 2.5 else 1.3, -D * 0.5), Vector3.FORWARD, 0.42, 0.5, 0])
	var katlar := maxi(0, roundi((H - gf) / UF))
	for fl in katlar:
		var wy := pencere_y(gf, H, fl)
		if wy < 0.0:
			continue
		var n := 1 if L < 6.0 else 2
		for i in n:
			yer.append([Vector3(-L * 0.5 + (i + 0.5) * L / n + rn.randf_range(-0.35, 0.35), wy, -D * 0.5), Vector3.FORWARD, 0.6, 0.85, 1])
	for s: float in [-1.0, 1.0]:
		if s > 0.0 and bool(p["merdiven"]):
			continue
		var z := rn.randf_range(-D * 0.28, D * 0.1)
		if tip != "kulube":
			yer.append([Vector3(s * L * 0.5, 2.05 if gf > 2.5 else 1.4, z), Vector3(s, 0, 0), 0.4, 0.42, 0])
		for fl in katlar:
			var wy := pencere_y(gf, H, fl)
			if wy > 0.0:
				yer.append([Vector3(s * L * 0.5, wy, z + (0.9 if fl % 2 == 0 else -0.5)), Vector3(s, 0, 0), 0.55, 0.8, 1])
	for y: Array in yer:
		_delik(host, y[0], y[1], y[2], y[3], y[4], p, lod)


## Duvarda açıklık. tur 0: parmaklıklı ışıklık, 1: kepenkli pencere, 2: kapalı tahta kapı
static func _delik(host: Node3D, o: Vector3, n: Vector3, w: float, h: float, tur: int, p: Dictionary, lod: int) -> void:
	var yan := absf(n.x) > 0.5
	var b := func(en: float, boy: float, der: float) -> Vector3: return Vector3(der, boy, en) if yan else Vector3(en, boy, der)
	var r := Vector3(0, 0, 1) if yan else Vector3(1, 0, 0)
	var ah: Color = p["ahsap"]
	var harap := String(p["tip"]) == "harap"
	Props.box(host, b.call(w, h, 0.05), o + n * 0.005, DARK if tur != 2 or harap else ah.darkened(0.35))
	if lod != 0:
		return
	var tas: Color = P_TAS[2]
	_th.k(b.call(w + 0.3, 0.13, 0.12), o + n * 0.03 + Vector3(0, h * 0.5 + 0.06, 0), ah.darkened(0.12))
	if tur != 2:
		_tas(host, b.call(w + 0.26, 0.08, 0.16), o + n * 0.04 - Vector3(0, h * 0.5 + 0.04, 0), tas)
	for s: float in [-1.0, 1.0]:
		_th.k(b.call(0.09, h + 0.04, 0.1), o + n * 0.03 + r * s * (w * 0.5 + 0.03), ah)
	match tur:
		0:
			for i in 2:
				Props.box(host, b.call(0.02, h, 0.02), o + n * 0.045 + r * (i - 0.5) * w * 0.4, Color("2c2a28"))
			Props.box(host, b.call(w, 0.02, 0.02), o + n * 0.05, Color("2c2a28"))
		1:
			if not harap:
				var sh: Color = p["kepenk"]
				var acik := absi(int(o.z * 31.0 + o.x * 17.0 + o.y * 7.0)) % 3 == 0
				for s: float in [-1.0, 1.0]:
					var kx := s * (w * 0.76 if acik else w * 0.25)
					for i in 2:
						_th.k(b.call(w * 0.24, h, 0.03), o + n * (0.05 + (0.03 if acik else 0.0)) + r * (kx + (i - 0.5) * w * 0.25), sh.darkened(0.1 * i))
					for yy: float in [-0.32, 0.32]:
						_th.k(b.call(w * 0.47, 0.06, 0.025), o + n * (0.075 + (0.03 if acik else 0.0)) + r * kx + Vector3(0, yy * h, 0), sh.darkened(0.25))
		2:
			if not harap:
				for i in 4:
					_th.k(b.call(w * 0.24, h - 0.02, 0.035), o + n * 0.035 + r * (i - 1.5) * w * 0.25, ah.darkened(0.14 + 0.06 * (i % 2)))
				for yy: float in [-0.34, 0.3]:
					_th.k(b.call(w * 0.94, 0.1, 0.03), o + n * 0.06 + Vector3(0, yy * h, 0), ah.darkened(0.3))


## Üst kat penceresinin orta yüksekliği (fl: kat sırası). TUR-6 (v2): üst bant bir kattan alçaksa pencere bandın ortasına
## iner; sığmıyorsa −1 (konmaz). Önceden max(1, …) kat sayısıyla pencere/kepenk/saksı saçağın üstünde havada kalıyordu
## (dip_03, hava_05). Yayındaki bölümde (v2 değil) eski davranış. Denetim: tests/_ist/havada_denetim.tscn.
static func pencere_y(gf: float, H: float, fl: int, v2 := IstSehir.v2) -> float:
	var wy := gf + UF * (fl + 0.5)
	if v2 and wy + 0.75 > H - 0.15:
		wy = gf + (H - gf) * 0.5 if fl == 0 else -1.0
		if wy < 0.0 or wy + 0.75 > H - 0.1 or wy - 0.75 < gf - 0.3:
			return -1.0
	return wy


## Kemerli, kepenkli pencere (cephe +z). bifora: iki kemerli, orta sütunlu (konak)
static func _window(host: Node3D, p: Vector3, plan_: Dictionary, rng: RandomNumberGenerator, lod: int, bifora: bool) -> void:
	var harap := String(plan_["tip"]) == "harap"
	var w := 0.6 if String(plan_["tip"]) != "kulube" else 0.4
	if bifora:
		for sd in [-1, 1]:
			Props.box(host, Vector3(0.5, 1.0, 0.05), p + Vector3(sd * 0.32, 0, 0), DARK)
		if lod == 0:
			Props.cyl(host, 0.075, 0.98, p + Vector3(0, -0.05, 0.06), Color("9a9384"), Vector3.ZERO, 10, 0.064)
			Props.cyl(host, 0.07, 0.12, p + Vector3(0, 0.49, 0.06), Color("8c8576"), Vector3.ZERO, 10, 0.112)
			for sd in [-1, 1]:
				Props.cyl(host, 0.25, 0.05, p + Vector3(sd * 0.32, 0.5, 0), DARK, Vector3(90, 0, 0), 8)
		return
	Props.box(host, Vector3(w, 0.95, 0.05), p, DARK)
	if lod != 0:
		return
	Props.cyl(host, w * 0.5, 0.05, p + Vector3(0, 0.47, 0), DARK, Vector3(90, 0, 0), 16)
	_sove(host, p.x, p.y - 0.475, w * 0.5, 0.95, p.z - 0.03, P_TAS[2], 0.13)
	_tas(host, Vector3(w + 0.42, 0.09, 0.2), p + Vector3(0, -0.525, 0.05), P_TAS[2])
	for i in 2:      # demir parmaklık
		Props.box(host, Vector3(0.018, 1.0 + w * 0.42, 0.018), p + Vector3((i - 0.5) * w * 0.36, 0.1, 0.03), Color("2c2a28"))
	for i in 3:
		Props.box(host, Vector3(w, 0.018, 0.018), p + Vector3(0, -0.28 + i * 0.32, 0.034), Color("2c2a28"))
	var sh: Color = plan_["kepenk"]
	if harap:
		_th.k(Vector3(w + 0.3, 0.15, 0.035), p + Vector3(0, 0.1, 0.1), plan_["ahsap"], Vector3(0, 0, 12))
		_th.k(Vector3(w + 0.26, 0.13, 0.035), p + Vector3(0.02, -0.25, 0.1), plan_["ahsap"], Vector3(0, 0, -7))
		return
	var open := rng.randf() < 0.55
	for sd in [-1, 1]:
		# kanat: üç dikey tahta, arkasında iki kuşak; açıkken menteşeden duvara doğru döner
		var kw := w * 0.5 + 0.02
		var men := p + Vector3(sd * (w * 0.5 + 0.03), 0, 0.09)
		var aci: float = 0.0 if not open else sd * (118.0 + 24.0 * rng.randf())
		var b := Basis(Vector3.UP, deg_to_rad(aci))
		for i in 3:
			_th.k(Vector3(kw / 3.0 * 0.95, 0.98, 0.026), men + b * Vector3(-sd * (i + 0.5) * kw / 3.0, 0, 0), sh, Vector3(0, aci, 0))
		for y: float in [-0.32, 0.32]:
			_th.k(Vector3(kw * 0.94, 0.075, 0.022), men + b * Vector3(-sd * kw * 0.5, y, 0.022), sh.darkened(0.18), Vector3(0, aci, 0))
	if rng.randf() < 0.3:      # denizlikte saksı: toprak kap, dal dal yeşillik
		var o := p + Vector3(-0.15, -0.48, 0.11)
		Props.cyl(host, 0.065, 0.15, o + Vector3(0, 0.075, 0), Color("8a5238"), Vector3.ZERO, 12, 0.095)
		for i in 9:
			var a := i * 2.4
			var u := 0.03 + 0.012 * i
			Props.ball(host, 0.05, o + Vector3(cos(a) * u, 0.21 + 0.05 * (i % 3), sin(a) * u * 0.7), Color("4f6236").lightened(0.1 * (i % 3)), Vector3(1.2, 0.5, 0.8), 6)


## Dükkân ağzı: kemerli açıklık (koyu), tezgâh (1,0 m), bez tente (2,2 m, düz katı üst: tırmanma basamağı)
static func _shop(host: Node3D, L: float, fz: float, rng: RandomNumberGenerator, lod: int) -> void:
	var w := minf(L - 2.6, 3.4)
	if w < 1.6:
		return
	var cx := L * 0.5 - 0.6 - w * 0.5
	Props.box(host, Vector3(w, 2.2, 0.05), Vector3(cx, 1.1, fz + 0.03), Color("2a2220"))
	var awn: Color = [Color("a8553a"), Color("8a7a5a"), Color("b09a6a"), Color("6e6a4e")][rng.randi() % 4]
	var t := Props.solid(host, Vector3(w + 0.4, 0.12, 1.4), Vector3(cx, SHED - 0.06, fz + 0.7), awn)
	t.set_meta("climb_top", true)
	var tz := Props.solid(host, Vector3(w, CRATE, 0.7), Vector3(cx, CRATE * 0.5, fz + 0.35), Color("7a644c"))
	if lod != 0:
		return
	_gizli(t)
	_gizli(tz)
	_tente(host, cx, w + 0.4, fz, awn)
	_sove(host, cx, 0.0, w * 0.5, 0.02, fz - 0.03, P_TAS[2], 0.001)
	for sx in [-1, 1]:
		_th.k(Vector3(0.09, SHED - 0.1, 0.09), Vector3(cx + sx * (w * 0.5 + 0.1), (SHED - 0.1) * 0.5, fz + 1.35), WOOD)
		_th.k(Vector3(0.14, 2.24, 0.12), Vector3(cx + sx * (w * 0.5 + 0.04), 1.12, fz + 0.03), p_ahsap(rng))
	_th.k(Vector3(w + 0.3, 0.17, 0.13), Vector3(cx, 2.26, fz + 0.03), WOOD.darkened(0.15))
	var nt := roundi(w / 0.2)
	for i in nt:      # tezgâhın önü dikey tahta, üstü üç kalas
		_th.k(Vector3(w / nt * 0.97, CRATE - 0.07, 0.035), Vector3(cx - w * 0.5 + (i + 0.5) * w / nt, (CRATE - 0.07) * 0.5, fz + 0.66), WOOD)
	for i in 3:
		_th.k(Vector3(w + 0.08, 0.05, 0.245), Vector3(cx, CRATE - 0.025, fz + 0.12 + i * 0.25), WOOD.lightened(0.1))
	for i in 3:      # öbek öbek mal (yassı renkli toplar yerine)
		var c: Color = [Color("8a3a2c"), Color("a88a42"), Color("5f7040"), Color("94603c")][(i + rng.randi()) % 4]
		var ox := cx - w * 0.32 + i * w * 0.32
		for q in 14:
			var a := q * 2.399
			var u := sqrt((q + 0.3) / 14.0)
			Props.ball(host, 0.055, Vector3(ox + cos(a) * u * 0.22, CRATE + 0.045 + (1.0 - u) * 0.11, fz + 0.38 + sin(a) * u * 0.17), c.lightened(0.09 * (q % 3)), Vector3(1, 0.92, 1), 8)


static func p_ahsap(rng: RandomNumberGenerator) -> Color:
	return P_AHSAP[int(absf(rng.seed)) % P_AHSAP.size()]


## Dükkân tentesi: çizgili, ortası sarkık bez, önde dilimli saçak (kalın kutu levha değil); iki yüzlü. Çarpışması katı kutudan
static func _tente(host: Node3D, cx: float, w: float, fz: float, renk: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sr := maxi(5, roundi(w / 0.36)) | 1
	var ham := Color("b5a888")
	var yy := func(x: float, z: float) -> float:
		var u := z / 1.42
		return SHED + 0.06 - 0.13 * u - 0.09 * sin(PI * u) * (1.0 - pow(absf(x) / (w * 0.5), 3.0) * 0.5)
	var ucgen := func(a: Vector3, b: Vector3, c: Vector3, k: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		if n.y < 0.0 or (absf(n.y) < 0.2 and n.z < 0.0):
			var g := b
			b = c
			c = g
			n = -n
		for yuz in 2:
			st.set_normal(n if yuz == 0 else -n)
			st.set_color(k if yuz == 0 else k.darkened(0.3))
			for q: Vector3 in ([a, b, c] if yuz == 0 else [a, c, b]):
				st.add_vertex(q)
	for i in sr:
		var x0 := -w * 0.5 + w * i / sr
		var x1 := -w * 0.5 + w * (i + 1) / sr
		var k := renk if i % 2 == 0 else ham
		for j in 6:
			var z0 := 1.42 * j / 6.0
			var z1 := 1.42 * (j + 1) / 6.0
			var a := Vector3(cx + x0, yy.call(x0, z0), fz + z0)
			var b := Vector3(cx + x1, yy.call(x1, z0), fz + z0)
			var c := Vector3(cx + x1, yy.call(x1, z1), fz + z1)
			var d := Vector3(cx + x0, yy.call(x0, z1), fz + z1)
			ucgen.call(a, b, c, k)
			ucgen.call(a, c, d, k)
		var y0: float = yy.call(x0, 1.42)
		var y1: float = yy.call(x1, 1.42)
		for q in 6:
			var u0 := q / 6.0
			var u1 := (q + 1) / 6.0
			var s0 := 0.09 + 0.09 * sin(PI * u0)
			var s1 := 0.09 + 0.09 * sin(PI * u1)
			var a := Vector3(cx + lerpf(x0, x1, u0), lerpf(y0, y1, u0), fz + 1.42)
			var b := Vector3(cx + lerpf(x0, x1, u1), lerpf(y0, y1, u1), fz + 1.42)
			ucgen.call(a, b, b - Vector3(0, s1, -0.015), k)
			ucgen.call(a, b - Vector3(0, s1, -0.015), a - Vector3(0, s0, -0.015), k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _bez_mat()
	host.add_child(mi)


static var _bez_m: StandardMaterial3D = null
static func _bez_mat() -> StandardMaterial3D:
	if _bez_m == null:
		_bez_m = StandardMaterial3D.new()
		_bez_m.vertex_color_use_as_albedo = true
	return _bez_m


## Kapı: dikey tahtalar kemere uyar, iki demir kuşak, çivi, halka; taş-tuğla söve. cift: iki kanat
static func _kapi(host: Node3D, x: float, w: float, h: float, z: float, p: Dictionary, harap: bool, cift: bool) -> void:
	var r := w * 0.5
	Props.box(host, Vector3(w, h, 0.03), Vector3(x, h * 0.5, z + 0.005), Color("16120f"))
	Props.cyl(host, r, 0.03, Vector3(x, h, z + 0.005), Color("16120f"), Vector3(90, 0, 0), 20)
	_sove(host, x, 0.0, r, h, z, P_TAS[2] if int(p["bicim"]) != 4 else P_TAS[3])
	if harap:
		return
	var ren: Color = (p["ahsap"] as Color).darkened(0.12)
	var n := maxi(5, roundi(w / 0.19)) | 1
	if cift:
		n += 1
	for i in n:
		var u := (i + 0.5) / n * 2.0 - 1.0
		var kh := h + sqrt(maxf(0.0, r * r - pow(maxf(absf(u) - 0.5 / n, 0.0) * r, 2.0))) * 0.97 - 0.05
		_th.k(Vector3(w / n * 0.95, kh - 0.05, 0.035), Vector3(x + u * r, 0.05 + (kh - 0.05) * 0.5, z + 0.035), ren)
	for y: float in [h * 0.24, h * 0.8]:
		for sd: float in ([-1.0, 1.0] if cift else [-1.0]):
			var bw := r * 0.86 if cift else w * 0.84
			Props.box(host, Vector3(bw, 0.055, 0.016), Vector3(x + sd * (r - bw * 0.5 - 0.02), y, z + 0.06), Color("2c2a28"))
			for i in 4:
				Props.ball(host, 0.017, Vector3(x + sd * (r - 0.1 - i * (bw - 0.14) / 3.0), y, z + 0.069), Color("3a3836"), Vector3(1, 1, 0.6), 6)
	Props.ring(host, 0.045, 0.064, Vector3(x + r * (0.62 if not cift else 0.16), h * 0.52, z + 0.066), Color("3a3836"), Vector3(90, 0, 0))


## Duvarın yakın ayrıntısı: temel taşları, köşe taşları, dökülmüş sıva
static func _duvar_isi(host: Node3D, p: Dictionary) -> void:
	var L: float = p["L"]
	var D: float = p["D"]
	var gf: float = p["gf"]
	var tohum := int(p["tohum"])
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum * 31 + 7
	var tas: Color = P_TAS[(tohum + 1) % P_TAS.size()].darkened(0.14)
	# temel: ön yüzde ve iki yanda boyları ayrı kaba taşlar (merdivenli evde +x yanı merdivenin)
	for yuz in 3:
		if yuz == 2 and bool(p["merdiven"]):
			continue
		var uz := L if yuz == 0 else D
		var u := 0.0
		while u < uz - 0.05:
			var b := minf(rn.randf_range(0.34, 0.72), uz - u)
			var h := rn.randf_range(0.26, 0.42)
			var o := rn.randf_range(0.02, 0.055)
			var q := u + b * 0.5 - uz * 0.5
			if yuz == 0:
				_ktas(host, Vector3(b - 0.015, h, 0.1), Vector3(q, h * 0.5 - 0.02, D * 0.5 + o - 0.05), tas)
				Props.box(host, Vector3(b + 0.004, h + 0.03, 0.05), Vector3(q, h * 0.5 - 0.02, D * 0.5 - 0.02), P_HARC)
			else:
				var s := -1.0 if yuz == 1 else 1.0
				_ktas(host, Vector3(0.1, h, b - 0.015), Vector3(s * (L * 0.5 + o - 0.05), h * 0.5 - 0.02, q), tas)
			u += b
	# köşe taşları: bir uzun bir kısa (sıvalı ve moloz duvarda)
	if int(p["bicim"]) != 0:
		var y := 0.4
		var i := 0
		while y < gf - 0.25:
			var h := rn.randf_range(0.25, 0.34)
			for s: float in [-1.0, 1.0]:
				if s > 0.0 and bool(p["merdiven"]):
					continue
				var uzun := (i + int(s > 0)) % 2 == 0
				var bx := 0.44 if uzun else 0.24
				var bz := 0.24 if uzun else 0.44
				# yüzü duvardan 1,2 cm taşar, çevresi harç: duvara gömülü (2 cm taşan, derzsiz kutuydu)
				_ktas(host, Vector3(bx, h - 0.018, bz), Vector3(s * (L * 0.5 + 0.012 - bx * 0.5), y + h * 0.5, D * 0.5 + 0.012 - bz * 0.5), P_TAS[2])
				Props.box(host, Vector3(bx + 0.02, h + 0.004, bz + 0.02), Vector3(s * (L * 0.5 + 0.005 - (bx + 0.02) * 0.5), y + h * 0.5, D * 0.5 + 0.005 - (bz + 0.02) * 0.5), P_HARC)
			y += h
			i += 1
	# sıvası dökülmüş yerler
	if String(p["ust_desen"]) == "plaster" and float(p["H"]) > gf + 0.1:
		for i in 1 + tohum % 3:
			_dokuk(host, rn.randf_range(-L * 0.4, L * 0.4), gf + rn.randf_range(0.35, 0.8), D * 0.5 + float(p["over"]), rn.randf_range(0.5, 1.1), rn.randf_range(0.35, 0.7), tohum + i * 5, p["ust"])


## Han: zemin katta kemerli revak ağızları (koyu), büyük kemerli kapı
static func _han(host: Node3D, p: Dictionary, lod: int) -> void:
	var L: float = p["L"]
	var fz: float = float(p["D"]) * 0.5
	var n := int(L / 3.0)
	for i in n:
		var x := -L * 0.5 + (i + 0.5) * L / n
		if absf(x) < 1.4:
			continue
		Props.box(host, Vector3(1.6, 1.8, 0.05), Vector3(x, 0.9, fz + 0.03), Color("2a2220"))
		if lod == 0:
			Props.cyl(host, 0.8, 0.05, Vector3(x, 1.8, fz + 0.03), Color("2a2220"), Vector3(90, 0, 0), 24)
			_sove(host, x, 0.0, 0.8, 1.8, fz, P_TAS[2], 0.2)


## Fırın: yan tarafta kubbeli taş fırın (dam üstünde kubbe), baca, odun yığını
static func _firin(host: Node3D, p: Dictionary, lod: int) -> void:
	var L: float = p["L"]
	var H: float = p["H"]
	var D: float = p["D"]
	if lod >= 2:
		return
	Props.ball(host, 1.4, Vector3(L * 0.2, H + 0.2, -D * 0.15), _dk(P_KERPIC[0], ""), Vector3(1, 0.6, 1), 8)
	if lod == 0:
		# kapı önünde istif odun (tahta sandık ve üç silindirdi): iki kazık arasında kütükler
		for sd: float in [-0.82, 0.82]:
			_th.k(Vector3(0.08, 1.25, 0.08), Vector3(-L * 0.5 + 1.0 + sd, 0.6, float(p["D"]) * 0.5 + 0.4), Color("5a4632"))
		for i in 34:
			var sira := i / 7
			Props.cyl(host, 0.095, 0.62, Vector3(-L * 0.5 + 0.34 + (i % 7) * 0.215 + 0.1 * (sira % 2), 0.09 + sira * 0.185, float(p["D"]) * 0.5 + 0.4 + 0.02 * (i % 3)), Color("6e5438").lightened(0.08 * (i % 4)), Vector3(90, 0, 0), 8)


## Demirci: cephesi açık atölye (koyu), içte ocak kızıllığı, örs, sundurma
static func _demirci(host: Node3D, p: Dictionary, lod: int) -> void:
	var L: float = p["L"]
	var fz: float = float(p["D"]) * 0.5
	Props.box(host, Vector3(L - 1.6, 2.4, 0.05), Vector3(0, 1.2, fz + 0.03), Color("1e1a18"))
	if lod == 0:
		# ocak (düz kızıl levhaydı): taş kemerli ağız, içinde is, kor ve kül; yanında asılı aletler
		var kx := -L * 0.2
		_sove(host, kx, 0.5, 0.42, 0.3, fz + 0.05, P_TAS[1].darkened(0.2), 0.15)
		_tas(host, Vector3(1.24, 0.5, 0.3), Vector3(kx, 0.25, fz + 0.12), P_TAS[1].darkened(0.28))
		for i in 15:
			var ku := fposmod(i * 0.618, 1.0)
			Props.ball(host, 0.05 + 0.025 * fposmod(i * 0.37, 1.0), Vector3(kx - 0.34 + 0.68 * ku, 0.53 + 0.05 * sin(ku * PI), fz + 0.1 + 0.03 * (i % 4)), [Color("c2481c"), Color("3a2a24"), Color("e07a2a")][i % 3], Vector3(1.2, 0.8, 1.0), 6)
		_th.k(Vector3(0.9, 0.05, 0.05), Vector3(L * 0.17, 1.9, fz + 0.07), WOOD.darkened(0.2))
		for i in 4:
			var ax := L * 0.17 - 0.33 + i * 0.22
			_th.k(Vector3(0.025, 0.46, 0.02), Vector3(ax, 1.63, fz + 0.09), Color("5a4a36") if i % 2 == 0 else Color("3a3a3e"))
			_th.k(Vector3(0.12, 0.07, 0.06) if i % 2 == 0 else Vector3(0.06, 0.12, 0.02), Vector3(ax, 1.4, fz + 0.09), Color("3e3e42"))
		for sx: float in [-1.0, 1.0]:
			_th.k(Vector3(0.18, 2.46, 0.16), Vector3(sx * (L * 0.5 - 0.72), 1.23, fz + 0.04), WOOD)
		_th.k(Vector3(L - 1.2, 0.22, 0.18), Vector3(0, 2.5, fz + 0.04), WOOD.darkened(0.12))
		# örs: kütük üstünde bel, tabla ve boynuz
		var ox := Vector3(L * 0.15, 0, fz + 0.5)
		Props.cyl(host, 0.22, 0.48, ox + Vector3(0, 0.24, 0), Color("5a4a36"), Vector3.ZERO, 14)
		Props.box(host, Vector3(0.22, 0.1, 0.16), ox + Vector3(0, 0.53, 0), Color("36363a"))
		Props.box(host, Vector3(0.36, 0.09, 0.15), ox + Vector3(-0.02, 0.625, 0), Color("44444a"))
		Props.cyl(host, 0.055, 0.2, ox + Vector3(0.25, 0.63, 0), Color("44444a"), Vector3(0, 0, -90), 10, 0.01)


## Latin evi ve ambar: zeminde kemerli büyük depo kapıları
static func _depo_kapilari(host: Node3D, p: Dictionary, lod: int) -> void:
	var fz: float = float(p["D"]) * 0.5
	for x: float in depo_x(p):
		Props.box(host, Vector3(1.6, 2.3, 0.05), Vector3(x, 1.15, fz + 0.03), Color("4a3a2a"))
		if lod == 0:
			_kapi(host, x, 1.6, 2.3, fz + 0.03, p, false, true)


## Cephede sundurma (2,2 m düz katı üst) ve yanında 1,0 m'lik sıra (sokaktan sundurmaya, sundurmadan saçağa)
static func _sundurma(host: Node3D, x: float, w: float, d: float, fz: float, lod: int, sandik := INF) -> void:
	if is_inf(sandik):
		sandik = x + w * 0.5 + 0.55
	var kendi := lod == 0 and _th == null
	if kendi:
		_th = Tahta.new()
	for sx in [-1, 1]:
		if lod == 0:
			_th.k(Vector3(0.13, SHED - 0.1, 0.13), Vector3(x + sx * (w * 0.5 - 0.1), (SHED - 0.1) * 0.5, fz + d - 0.1), WOOD)
			_th.k(Vector3(0.08, 0.62, 0.08), Vector3(x + sx * (w * 0.5 - 0.3), SHED - 0.36, fz + d - 0.1), WOOD, Vector3(0, 0, sx * -45.0))
		else:
			Props.box(host, Vector3(0.16, SHED, 0.16), Vector3(x + sx * (w * 0.5 - 0.1), SHED * 0.5, fz + d - 0.1), WOOD)
	var roof := _block(host, Vector3(w, 0.16, d), Vector3(x, SHED - 0.08, fz + d * 0.5), Color("7a644c"), "", lod)
	roof.set_meta("climb_top", true)
	var sn := _block(host, Vector3(1.0, CRATE, 0.7), Vector3(sandik, CRATE * 0.5, fz + 0.35), Color("8a6f4f"), "", lod)
	if lod == 0:
		# örtü: kiriş üstünde aralıklı kalaslar; yanında üst üste iki tahta sandık (düz kutulardı)
		_gizli(roof)
		_gizli(sn)
		_th.k(Vector3(w + 0.2, 0.12, 0.12), Vector3(x, SHED - 0.13, fz + d - 0.1), WOOD.darkened(0.1))
		_th.k(Vector3(w + 0.1, 0.12, 0.08), Vector3(x, SHED - 0.1, fz + 0.05), WOOD.darkened(0.1))
		var nk := roundi(w / 0.2)
		for i in nk:
			_th.k(Vector3(w / nk * 0.96, 0.045, d + 0.14 + 0.05 * (i % 3)), Vector3(x - w * 0.5 + (i + 0.5) * w / nk, SHED - 0.022 - 0.004 * (i % 2), fz + d * 0.5 + 0.04), Color("6e5c46"))
		for kt in 2:
			var o := Vector3(sandik, kt * CRATE * 0.5, fz + 0.35)
			for i in 3:
				for sz: float in [-1.0, 1.0]:
					_th.k(Vector3(0.98 - kt * 0.05, 0.15, 0.025), o + Vector3(0, 0.09 + i * 0.158, sz * 0.335), Color("7a6248"))
				for sx: float in [-1.0, 1.0]:
					_th.k(Vector3(0.025, 0.15, 0.66), o + Vector3(sx * (0.485 - kt * 0.025), 0.09 + i * 0.158, 0), Color("7a6248"))
			for i in 4:
				_th.k(Vector3(1.0 - kt * 0.05, 0.028, 0.165), o + Vector3(0, CRATE * 0.5 - 0.014, -0.26 + i * 0.173), Color("866c50"))
			for sx: float in [-0.38, 0.38]:
				for sz: float in [-1.0, 1.0]:
					_th.k(Vector3(0.07, 0.46, 0.02), o + Vector3(sx, 0.24, sz * 0.355), Color("5c4934"))
	if kendi:
		_th.bitir(host)
		_th = null


## Dış taş merdiven (teras ve kule dama): evin bir yan duvarı boyunca, sokak cephesinden arkaya doğru çıkar. Dipte
## sokağa doğru iki ek basamak (üstleri −0,02 / −0,32 m): yamaçta sokak evin tabanından alçaksa ilk basamak ≤ 0,42 m kalır.
static func _dis_merdiven(host: Node3D, p: Dictionary, lod: int) -> void:
	var L: float = p["L"]
	var D: float = p["D"]
	for k in 2:
		var ust := -0.02 - k * 0.3
		_block(host, Vector3(1.0, ust + 1.6, 0.3), Vector3(L * 0.5 + 0.5, (ust - 1.6) * 0.5, D * 0.5 + 0.15 + k * 0.3), P_TAS[1], "ashlar", lod)
	var top: float = float(p["H"]) + (0.18 if String(p["cati"]) == "teras" else 0.2)
	var n := int(ceil(top / 0.30))
	var rise := top / n
	var run := D - 0.6
	var stepd := run / n
	for i in n:
		var hh := (i + 1) * rise
		_block(host, Vector3(1.0, hh, stepd + 0.02), Vector3(L * 0.5 + 0.5, hh * 0.5, D * 0.5 - 0.2 - (i + 0.5) * stepd), P_TAS[1], "ashlar", lod)
		# açık yanda 1,0 m'lik taş korkuluk (merdivenden düşülmesin)
		_block(host, Vector3(0.16, hh + 1.0, stepd + 0.02), Vector3(L * 0.5 + 0.92, (hh + 1.0) * 0.5, D * 0.5 - 0.2 - (i + 0.5) * stepd), P_TAS[0], "ashlar", lod)


## Katı blok: lod 0 ve 1'de çarpışmalı (Props.solid + desen), lod 2'de yalnız görüntü (görünen renk aynı)
static func _block(host: Node3D, size: Vector3, pos: Vector3, col: Color, pattern: String, lod: int) -> Node3D:
	if lod >= 2:
		return Props.box(host, size, pos, col)
	var b := Props.solid(host, size, pos, Color.WHITE if pattern != "" else col)
	if pattern != "":
		Props.set_pattern(b, _dk(col, pattern), pattern)
		if pattern == "plaster":      # dış sıva: çatlak, yağmur izi, dökülme (kaldirim.gd)
			var bm := b.get_child(0) as MeshInstance3D
			bm.material_override = SIVA.sivali(bm.material_override)
	return b


static var _ort := {}

## Dokulu yüzeyin malzeme rengi: görünen renk (palet) / dokunun ortalama rengi (uzak katmanla aynı görünsün)
static func _dk(col: Color, pattern: String) -> Color:
	if pattern == "":
		return col
	if not _ort.has(pattern):
		var a := World1453._avg(Props._pattern_tex(pattern))
		_ort[pattern] = Color(maxf(a.r, 0.2), maxf(a.g, 0.2), maxf(a.b, 0.2))
	var a: Color = _ort[pattern]
	return Color(minf(col.r / a.r, 1.0), minf(col.g / a.g, 1.0), minf(col.b / a.b, 1.0))


# ---------------------------------------------------------------- şehirde toplu kullanım (pişmiş ağ + çarpışma)

static var _mesh_cache := {}        # "v|tip|lod" → Mesh

static func _tohum(v: int, tip: String) -> int:
	return v * 7 + (3 if taban_tip(tip) == "dukkan" else 0)


## Örneğin pişmiş ağı (MultiMesh / birleşik ağ için). lod 0 tam (dokulu), lod 1 sade (dokulu), lod 2 tek yüzey.
static func mesh(v: int, tip: String, lod: int) -> Mesh:
	var key := "%d|%s|%d" % [v, tip, lod]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var t0 := Time.get_ticks_usec()
	var om := _ob_mesh_oku(v, tip, lod)
	LoadingScreen.nabiz("ev_oku")
	if om != null:
		_mesh_cache[key] = om
		ob_say["okundu"] = int(ob_say.get("okundu", 0)) + 1
		ob_say["us"] = int(ob_say.get("us", 0)) + Time.get_ticks_usec() - t0
		return om
	var kur := _mesh_kur(v, tip, lod, false)
	var m := kur.mesh
	kur.free()
	LoadingScreen.nabiz("ev_kur")
	_mesh_cache[key] = m
	_ob_mesh_yaz(v, tip, lod, m)
	LoadingScreen.nabiz("ev_yaz")
	ob_say["kuruldu"] = int(ob_say.get("kuruldu", 0)) + 1
	ob_say["us"] = int(ob_say.get("us", 0)) + Time.get_ticks_usec() - t0
	return m


## Açık dünya P7: istenen ev ağlarının önbellekte olmayanları toplu kurulur (ilk açılış, güncellemeden sonraki açılış): köşe
## birleştirme ve uzaklık ağları iş parçacıklarında yürür. Ağlar mesh()'in tek tek kurduğuyla aynıdır, mesh() sonra bunları verir.
## anahtarlar: "ev|v|tip"; lodlar: istenen katmanlar
static func hazirla(anahtarlar: Array, lodlar: Array) -> void:
	var t0 := Time.get_ticks_usec()
	var bek := {}
	var oku: Array = []        # [anahtar, v, tip, lod, dosya, [imzalar, ağ]]
	for k: String in anahtarlar:
		if not k.begins_with("ev|"):
			continue
		var p := k.split("|")
		for lod: int in lodlar:
			var key := "%s|%s|%d" % [p[1], p[2], lod]
			if _mesh_cache.has(key) or bek.has(key):
				continue
			bek[key] = null
			oku.append([key, int(p[1]), p[2], lod, _ob_yol(int(p[1]), p[2], lod), null])
	# dosyalar iş parçacıklarında okunur, ağları orada hazırlanır (yüzlerce küçük dosya)
	if not oku.is_empty() and not IstSokak._ob_kip() in ["yok", "yaz"]:
		var g := WorkerThreadPool.add_group_task(func(i: int) -> void: oku[i][5] = _ob_dosya(oku[i][4]), oku.size(), -1, true, "ev_oku")
		while not WorkerThreadPool.is_group_task_completed(g):
			LoadingScreen.nabiz("ev_oku")
			Bekle.bosalt()
			OS.delay_usec(200)
		Bekle.obek(g)
	for o: Array in oku:
		LoadingScreen.nabiz("ev_oku")
		var om := _ob_giydir(o[5]) if o[5] != null else null
		if om != null:
			bek.erase(o[0])
			_mesh_cache[o[0]] = om
			ob_say["okundu"] = int(ob_say.get("okundu", 0)) + 1
		else:
			bek[o[0]] = [o[1], o[2], o[3], _mesh_kur(o[1], o[2], o[3], true)]
	World1453.ertele_bitir()
	for key: String in bek:
		LoadingScreen.nabiz("ev_yaz")
		var b: Array = bek[key]
		var m := (b[3] as MeshInstance3D).mesh
		(b[3] as Node).free()
		_mesh_cache[key] = m
		_ob_mesh_yaz(b[0], b[1], b[2], m)
	ob_say["kuruldu"] = int(ob_say.get("kuruldu", 0)) + bek.size()
	ob_say["us"] = int(ob_say.get("us", 0)) + Time.get_ticks_usec() - t0


# ---------------------------------------------------------------- DOKU-4: pişmiş ev ağlarının disk önbelleği
## Ağ (yüzey dizileri + LOD'lar) user://ist_onbellek/ev/ altında .ag ([imzalar, ArrayMesh._surfaces]; arka planda yazılır); malzeme gömülmez: yüzey başına imza
## ("D": Dressing ortak malzemesi; "T|desen|ölçek": desen dokulu üçdüzlemli malzeme) metada; okurken desen
## Props'tan yeniden alınır (oturum içinde imza başına TEK malzeme: çizim çağrısı birleşir). Tanınmayan malzeme varsa
## o ağ yazılmaz. İmza: bu dosyanın, Props'un ve bake'in md5'i.
static var ob_say := {}
static var _ob_imza := ""
static var _ob_mat := {}
static var _ob_temiz := false
static var _ob_dokundu := false


static func _ob_yol(v: int, tip: String, lod: int) -> String:
	if _ob_imza == "":
		_ob_imza = IstSokak.onbellek_imza(["res://scripts/world/ist/evler.gd", "res://scripts/world/ist/cati.gd", "res://scripts/level/props.gd",
			"res://scripts/world/world1453.gd", "res://scripts/world/ist/hizli_pisir.gd", "res://scripts/level/dressing.gd", "res://scripts/level/agac_kume.gd",
			"res://scripts/level/cati_ag.gd", "res://scripts/level/moloz.gd", "res://scripts/level/mekan_doku.gd", "res://scripts/level/kaldirim.gd", "res://scripts/level/mutfak.gd",
			"res://scripts/world/ist/kumas.gd", "res://scripts/level/kurulu_kayit.gd", "res://scripts/world/ist/oge_kayit.gd", Props.outlines] + IstEvModel.imza_parcalari())     # G29 (DÜZELTME 3)
	return IstSokak.ONBELLEK_DIR + "ev/%s%s_%d_%s_%d.ag" % [_ob_imza, "v2" if IstSehir.v2 else "", v, tip, lod]


static func _ob_mesh_oku(v: int, tip: String, lod: int) -> Mesh:
	if IstSokak._ob_kip() in ["yok", "yaz"]:
		return null
	var d: Variant = _ob_dosya(_ob_yol(v, tip, lod))
	return _ob_giydir(d) if d != null else null


## Dosyadaki ağ, malzemesiz (iş parçacığında da çalışır): [yüzey başına malzeme imzası, ağ]; yoksa ya da bozuksa null
static func _ob_dosya(yol: String) -> Variant:
	yol = load("res://scripts/veri/kod_imza.gd").oku_yolu(yol)      # paketle gelen hazırı varsa o
	if not FileAccess.file_exists(yol):
		return null
	var veri: Variant = IstSokak._dosya_oku(yol)
	if not (veri is Array) or (veri as Array).size() != 2:
		return null
	if not load("res://scripts/level/kurulu_kayit.gd").ag_isde:
		return [veri[0], veri[1]]
	var m := ArrayMesh.new()
	m.set("_surfaces", veri[1])
	return [veri[0], m]


static func _ob_giydir(d: Array) -> Mesh:
	var m: ArrayMesh
	if d[1] is Array:
		m = ArrayMesh.new()
		m.set("_surfaces", d[1])
	else:
		m = d[1]
	if not _ob_dokundu:
		_ob_dokundu = true
		IstSokak.onbellek_dokun("ev", _ob_imza)
	var sig: PackedStringArray = d[0]
	if sig.size() != m.get_surface_count():
		return null
	for i in sig.size():
		var mt := _ob_mat_kur(sig[i])
		if mt == null:
			return null
		m.surface_set_material(i, mt)
	return m


static func _ob_mat_kur(s: String) -> Material:
	if _ob_mat.has(s):
		return _ob_mat[s]
	var mt: Material = null
	if s == "D":
		mt = Dressing._material()
	elif s == "DS":
		mt = World1453.srgb_mat(Dressing._material())
	elif s == "W":
		mt = _agac_mat()
	elif s == "C":
		mt = _kiremit_mat()
	elif s == "V":
		mt = Dressing.duvar_mat()
	elif s.begins_with("T|") or s.begins_with("S|") or s.begins_with("Y|"):      # S: dökülen sıva (kaldirim.gd), Y: yontma taş
		var p := s.split("|")
		var sc: Variant = str_to_var(p[2])
		var km: Material = load("res://scripts/level/mekan_doku.gd").yontma_mat() if p[0] == "Y" else Props.mat(Color.WHITE, 0.0, false, p[1])
		var gm := (SIVA.sivali(km) if p[0] == "S" else km).duplicate() as StandardMaterial3D
		gm.albedo_color = Color.WHITE
		gm.vertex_color_use_as_albedo = true
		if sc is Vector3:
			gm.uv1_scale = sc
		mt = gm
	elif s.begins_with("K|"):      # başka düz malzeme (balçık, toprak): değerleri ve dokularının adı
		mt = load("res://scripts/level/kurulu_kayit.gd").malzeme_ver(Marshalls.base64_to_variant(s.substr(2)), {"*": load("res://scripts/world/ist/oge_kayit.gd").ad_al})
	_ob_mat[s] = mt
	return mt


static func _ob_mesh_yaz(v: int, tip: String, lod: int, m: Mesh) -> void:
	if IstSokak._ob_kip() == "yok" or not (m is ArrayMesh):
		return
	var am := m as ArrayMesh
	var sig := PackedStringArray()
	for i in am.get_surface_count():
		var mt := am.surface_get_material(i)
		var ozel: int = [Dressing._material(), World1453.srgb_mat(Dressing._material()), _agac_mat(), _kiremit_mat(), Dressing.duvar_mat()].find(mt)
		if ozel >= 0:
			sig.append(["D", "DS", "W", "C", "V"][ozel])
			continue
		var bm := mt as StandardMaterial3D
		if bm == null:
			_ob_yazilmaz(v, tip, lod, mt)
			return
		var desen := ""
		for k in Props._noise_cache:
			if Props._noise_cache[k] == bm.albedo_texture:
				desen = String(k)
				break
		var s := ""
		if lod > 0:
			s = "T|%s|%s" % [desen, var_to_str(bm.uv1_scale)] if desen != "" and bm.uv1_triplanar else ""
		else:
			# yakın katmanın malzemesi kayıttan birebir çıkmalı; çıkmıyorsa o ağ yazılmaz (görüntü değişmesin)
			for tur: String in ["S", "T", "Y"]:
				var a := "%s|%s|%s" % [tur, desen if tur != "Y" else "", var_to_str(bm.uv1_scale)]
				if (tur == "Y" or desen != "") and load("res://scripts/level/kurulu_kayit.gd")._ayni(bm, _ob_mat_kur(a)):
					s = a
					break
		if s == "":
			var mk: Array = load("res://scripts/level/kurulu_kayit.gd").malzeme_al(bm, {"?": load("res://scripts/world/ist/oge_kayit.gd").ad_bul})
			var a := "K|" + Marshalls.variant_to_base64(mk)
			if mk.is_empty() or not load("res://scripts/level/kurulu_kayit.gd")._ayni(bm, _ob_mat_kur(a)):
				_ob_yazilmaz(v, tip, lod, mt)
				return
			s = a
		sig.append(s)
	var yuz: Array = am.get("_surfaces")
	if not load("res://scripts/level/kurulu_kayit.gd").ag_saglam(yuz, am):
		_ob_yazilmaz(v, tip, lod, null)
		return
	for d: Dictionary in yuz:
		d.erase("material")
	DirAccess.make_dir_recursive_absolute(IstSokak.ONBELLEK_DIR + "ev")
	if not _ob_temiz:
		# eski imzalı ev ağları (kod değişmiş) silinir; oturumda bir kez
		_ob_temiz = true
		# G19: en son kullanılan IstSokak.ONBELLEK_SAKLA imza kalır (sokak.gd onbellek_buda)
		IstSokak.onbellek_dokun("ev", _ob_imza)
		IstSokak.onbellek_buda("ev", _ob_imza, "ev/", func(fn: String) -> String:
			return fn.substr(0, 20) if fn.length() > 21 and (fn.ends_with(".ag") or fn.ends_with(".res")) else "")
	IstSokak.arka_yaz(_ob_yol(v, tip, lod), [sig, yuz])
	# yazılanın da aynı paylaşılan malzemeleri kullanması (çizim çağrısı birleşsin) okunanla aynı görünüş verir
	for i in sig.size():
		var mt2 := _ob_mat_kur(sig[i])
		if mt2 != null:
			am.surface_set_material(i, mt2)


## Kaydedilemeyen ağ her açılışta baştan örülür (326 yakın + 326 uzak ev, ~19 sn: duvar ve taş malzemesi değişince kimse
## görmemişti). İlk seferinde nedeni yazılır; sınama: tests/_cevre/hiz_ev.gd
static func _ob_yazilmaz(v: int, tip: String, lod: int, mt: Material) -> void:
	if not ob_say.has("yazilmaz"):
		print("ISTEVONBELLEK yazilmaz %d %s lod%d malzeme=%s" % [v, tip, lod, mt])
	ob_say["yazilmaz"] = int(ob_say.get("yazilmaz", 0)) + 1


static func _agac_mat() -> StandardMaterial3D:
	var m: StandardMaterial3D = preload("res://scripts/level/mutfak.gd").damar_mat()
	m.set_meta("bake_uv", true)
	return m


static func _kiremit_mat() -> StandardMaterial3D:
	var m := Props.cati_mat()
	m.set_meta("bake_uv", true)
	return m


## Yakın evin tahtaları: hepsi tek ağda, damar her tahtanın boyunca. k(boy, yer, renk, derece)
class Tahta:
	var st := SurfaceTool.new()
	var n := 0

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func k(boy: Vector3, yer: Vector3, renk: Color, der := Vector3.ZERO) -> void:
		var b := Basis.from_euler(der * (PI / 180.0))
		var e := boy.max_axis_index()
		var h := fposmod(sin(yer.x * 12.9 + yer.y * 78.2 + yer.z * 37.7) * 4375.5, 1.0)
		var c := renk.darkened(h * 0.2).lightened((1.0 - h) * 0.07)
		var E := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
		for a in 3:
			var u := (a + 1) % 3
			var v := (a + 2) % 3
			if u == e:
				u = v
				v = e      # v: damar boyunca
			for s: float in [-1.0, 1.0]:
				var f: Vector3 = E[a] * s
				var ps := [f * boy * 0.5]
				ps.clear()
				for q: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
					ps.append([E[a] * s * boy[a] * 0.5 + E[u] * float(q[0]) * boy[u] * 0.5 + E[v] * float(q[1]) * boy[v] * 0.5,
						Vector2(h * 3.0 + q[0] * boy[u] * 0.8, h * 7.0 + q[1] * boy[v] * 0.38)])
				var ters: bool = ((ps[1][0] - ps[0][0]) as Vector3).cross(ps[2][0] - ps[0][0]).dot(f) > 0.0
				for p: Array in ps:
					st.set_color(c)
					st.set_normal(b * f)
					st.set_uv(p[1])
					st.add_vertex(yer + b * (p[0] as Vector3))
				for i: int in ([0, 2, 1, 0, 3, 2] if ters else [0, 1, 2, 0, 2, 3]):
					st.add_index(n + i)
				n += 4

	func bitir(host: Node3D) -> void:
		if n == 0:
			return
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = IstEvler._agac_mat()
		host.add_child(mi)

static var _th: Tahta = null


## host'un çocuk ağlarını tek ağda toplar (başka kurucular da kullanır: byz_city hub evleri)
static func topla(host: Node3D) -> void:
	var tut := Node3D.new()
	World1453.bake(host.find_children("*", "MeshInstance3D", true, false), host, Transform3D.IDENTITY, tut, "Ayrinti", 0.01, 0, false,
		World1453.srgb_mat(Dressing._material()), true)
	for c in host.get_children():
		host.remove_child(c)
		c.free()
	host.add_child(tut)


## Yalnız çarpışma: katı kutunun görüntüsü yok (yakında yerine ayrıntılı ağ kurulur)
static func _gizli(b: Node3D) -> Node3D:
	for c in b.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	return b


static func _tas(host: Node3D, boy: Vector3, yer: Vector3, renk: Color, der := Vector3.ZERO) -> void:
	var h := fposmod(sin(yer.x * 41.3 + yer.y * 17.7 + yer.z * 9.1) * 9631.7, 1.0)
	Props.box(host, boy, yer, renk.darkened(h * 0.16).lightened((1.0 - h) * 0.08), der)


## Yontma taş (köşe, temel, söve): kenarı pahlı, yüzü lekeli. (Düz kutuydu: duvara yapıştırılmış gri levha gibi duruyordu.)
static func _ktas(host: Node3D, boy: Vector3, yer: Vector3, renk: Color, der := Vector3.ZERO) -> void:
	var h := floorf(fposmod(sin(yer.x * 41.3 + yer.y * 17.7 + yer.z * 9.1) * 9631.7, 1.0) * 6.0) / 6.0      # altı ton (malzeme önbelleği şişmesin)
	var m := MeshInstance3D.new()
	m.mesh = load("res://scripts/level/moloz.gd").taslar(true)[int(fposmod(h * 24.0 + yer.y * 3.0, 4.0))]
	m.transform = Transform3D(Basis.from_euler(der * PI / 180.0) * Basis.from_scale(boy * 1.03), yer)
	# duvarın kendi taş dokusu, beş ton (bulutlu gürültüyle duvardan kopuk kutular gibi duruyordu)
	m.material_override = load("res://scripts/level/mekan_doku.gd").yontma_mat(clampf(0.52 + renk.get_luminance() * 0.98, 0.72, 1.06) * (1.0 - 0.17 * h))
	host.add_child(m)


## Taş söve ve tam tuğla kemer: yanlarda bir uzun bir kısa, yıpranmış taş; üstte kesintisiz ışınsal tuğla dizisi, ortada kilit taşı.
## (Kemer bir taş bir tuğla dizisiydi: taşı duvarla aynı renkte kalınca kapının üstünde kopuk üç tuğla parçası görünüyordu.)
## Ağzın ortası x, tabanı y0; yarım genişlik r, düz bölümün boyu h. z: duvar yüzü
static func _sove(host: Node3D, x: float, y0: float, r: float, h: float, z: float, tas: Color, kalin := 0.17) -> void:
	var n := maxi(2, roundi(h / 0.3))
	var kir := Color(tas.r * 0.84, tas.g * 0.80, tas.b * 0.72)      # duvardan koyu ve sıcak: söve duvardan ayrılır
	for sd: float in [-1.0, 1.0]:
		for i in n:
			var o := fposmod(sin(x * 12.9 + i * 78.2 + sd * 3.7 + y0) * 4375.8, 1.0)
			var w := kalin * ((1.5 if (i + int(sd > 0)) % 2 == 0 else 0.95) + (o - 0.5) * 0.3)
			_ktas(host, Vector3(w, h / n - 0.014 - 0.008 * o, 0.12 + 0.02 * o), Vector3(x + sd * (r + w * 0.5), y0 + (i + 0.5) * h / n, z - 0.004),
				tas.lightened(0.1 * o), Vector3(0, 0, (o - 0.5) * 1.0))
			Props.box(host, Vector3(w + 0.014, h / n + 0.002, 0.08), Vector3(x + sd * (r + w * 0.5 + 0.007), y0 + (i + 0.5) * h / n, z + 0.004), P_HARC)
	# tuğla: 7-8 cm'lik ışınsal dizi, arası harç; dışta ince ikinci sıra (yatık tuğla) kemeri çerçeveler
	var boy := kalin * 1.35
	var m := maxi(9, roundi(PI * (r + boy * 0.5) / 0.088)) | 1
	for i in m:
		var a := PI * (i + 0.5) / m
		var kilit := i == m / 2 and r > 0.4
		var o := fposmod(sin(x * 7.3 + i * 41.7 + y0 * 3.1) * 9631.7, 1.0)
		var uz := boy * (1.22 if kilit else 0.94 + 0.1 * o)
		_tas(host, Vector3(uz, PI * (r + boy * 0.5) / m * (1.0 if kilit else 0.84), 0.16 if kilit else 0.12 + 0.015 * o),
			Vector3(x + cos(a) * (r + uz * 0.5), y0 + h + sin(a) * (r + uz * 0.5), z + 0.035),
			kir.lightened(0.12) if kilit else P_TUGLA.lerp(Color("6e3a2a") if o < 0.4 else Color("9c5a40"), 0.55 * absf(o - 0.4)), Vector3(0, 0, rad_to_deg(a)))
	if r > 0.4:
		var d := r + boy * 1.08
		var q := maxi(7, roundi(PI * d / 0.27))
		for i in q:
			var a := PI * (i + 0.5) / q
			_tas(host, Vector3(0.05, PI * d / q - 0.014, 0.15), Vector3(x + cos(a) * d, y0 + h + sin(a) * d, z + 0.035), P_TUGLA.darkened(0.12), Vector3(0, 0, rad_to_deg(a)))


## Dökülmüş sıva: düzensiz kenarlı leke, altından tuğla örgü görünür
static func _dokuk(host: Node3D, x: float, y: float, z: float, en: float, boy: float, tohum: int, ustu: Color) -> void:
	for kat in 2:      # 0: sıvanın kırık kenarı (açık), 1: tuğla
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.BACK)
		var N := 26
		var p := func(i: int) -> Vector3:
			var a := TAU * (i % N) / N
			var o := 0.7 + 0.16 * sin(a * 3.0 + tohum) + 0.1 * sin(a * 5.0 + tohum * 2.3) + 0.12 * (fposmod(sin((i % N) * 12.9898 + tohum * 4.1) * 43758.5, 1.0) - 0.5)
			return Vector3(x + cos(a) * en * 0.5 * o * (1.0 if kat == 1 else 1.1), y + sin(a) * boy * 0.5 * o * (1.0 if kat == 1 else 1.12), z + 0.006 + kat * 0.006)
		for i in N:
			for q: Vector3 in [Vector3(x, y, z + 0.006 + kat * 0.006), p.call(i + 1), p.call(i)]:
				st.add_vertex(q)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = Props.mat(_dk(P_TUGLA.lerp(ustu, 0.45), "brick"), 0.0, false, "brick") if kat == 1 else Props.mat(ustu.lightened(0.12))
		host.add_child(mi)


## Kurulan ağ dönen düğümde (çağıran siler). ertele: uzaklık ağları iş parçacığında (World1453.ertele_bitir'den sonra hazır)
static func _mesh_kur(v: int, tip: String, lod: int, ertele: bool) -> MeshInstance3D:
	var tmp := Node3D.new()
	if tip.begins_with("c_"):
		IstCati.build_parca(tmp, v, tip, lod)          # çatı rotası parçası (kalas, merdiven, bakış kulesi, saman)
	else:
		var d := dims(v)
		ev(tmp, d.x, d.z, d.y, _tohum(v, tip), lod, tip)
	LoadingScreen.nabiz("ev_govde")
	var list: Array = []
	for n in tmp.find_children("*", "MeshInstance3D", true, false):
		list.append(n)
	var holder := Node3D.new()
	# Desensiz parça (ahşap, tuğla kuşağı, söve) sade sıva malzemesinde, sRGB renkle: eskiden kapı ve kirişe de taş sırası
	# dokusu giriyor, renkleri ağarıyor ve tanınmayan malzeme yüzünden ağlar diske yazılmıyordu (her açılışta ~10 sn)
	var mi := World1453.bake(list, tmp, Transform3D.IDENTITY, holder, "Ev", 0.02 if lod == 0 else 0.03, 0, lod >= 2, World1453.srgb_mat(Dressing._material()) if lod < 2 else null,
			false, true, ertele)
	holder.remove_child(mi)
	holder.free()
	tmp.free()
	return mi


## Örneğin çarpışma şekilleri (yerel): [[Shape3D, Transform3D], …] — ev() ile aynı plan
static func shapes(v: int, tip: String) -> Array:
	if tip.begins_with("c_"):
		return IstCati.shapes_parca(v, tip)
	var d := dims(v)
	var p := plan(d.x, d.z, d.y, _tohum(v, tip), tip)
	tip = String(p["tip"])
	var L := d.x
	var D := d.z
	var H := d.y
	var over: float = p["over"]
	var out: Array = []
	var gf: float = p["gf"]
	out.append([_bs(Vector3(L, gf, D)), Transform3D(Basis.IDENTITY, Vector3(0, gf * 0.5, 0))])
	if H > gf + 0.1:
		out.append([_bs(Vector3(L, H - gf, D + over)), Transform3D(Basis.IDENTITY, Vector3(0, gf + (H - gf) * 0.5, over * 0.5))])
	match String(p["cati"]):
		"mazgal":
			out.append([_bs(Vector3(L, 0.2, D)), Transform3D(Basis.IDENTITY, Vector3(0, H + 0.1, 0))])
			for sd in [-1, 1]:
				out.append([_bs(Vector3(L, 1.0, 0.4)), Transform3D(Basis.IDENTITY, Vector3(0, H + 0.7, sd * (D * 0.5 - 0.2)))])
				out.append([_bs(Vector3(0.4, 1.0, D - 0.8)), Transform3D(Basis.IDENTITY, Vector3(sd * (L * 0.5 - 0.2), H + 0.7, 0))])
		"duz", "teras":
			var mr := bool(p["merdiven"])
			out.append([_bs(Vector3(L + (0.1 if mr else 0.2), 0.18, D + over + 0.2)), Transform3D(Basis.IDENTITY, Vector3(-0.05 if mr else 0.0, H + 0.09, over * 0.5))])
			if String(p["cati"]) == "teras":
				out.append([_bs(Vector3(L - 0.4, 1.0, 0.3)), Transform3D(Basis.IDENTITY, Vector3(-0.2, H + 0.68, D * 0.5 + over - 0.15))])
				for sd in [-1, 1]:
					out.append([_bs(Vector3(0.3, 1.0, D * 0.6)), Transform3D(Basis.IDENTITY, Vector3(sd * (L * 0.5 - 0.25), H + 0.68, D * 0.2 + over * 0.5))])
		_:
			var conv := ConvexPolygonShape3D.new()
			var z0 := -D * 0.5
			var z1 := D * 0.5 + over
			var zm := (z0 + z1) * 0.5
			conv.points = PackedVector3Array([Vector3(-L * 0.5, H, z0), Vector3(-L * 0.5, H, z1), Vector3(-L * 0.5, H + RISE - 0.1, zm),
				Vector3(L * 0.5, H, z0), Vector3(L * 0.5, H, z1), Vector3(L * 0.5, H + RISE - 0.1, zm)])
			out.append([conv, Transform3D.IDENTITY])
	if tip == "dukkan" and minf(L - 2.6, 3.4) >= 1.6:
		var w := minf(L - 2.6, 3.4)
		var cx := L * 0.5 - 0.6 - w * 0.5
		out.append([_bs(Vector3(w + 0.4, 0.12, 1.4)), Transform3D(Basis.IDENTITY, Vector3(cx, SHED - 0.06, D * 0.5 + 0.7))])
		out.append([_bs(Vector3(w, CRATE, 0.7)), Transform3D(Basis.IDENTITY, Vector3(cx, CRATE * 0.5, D * 0.5 + 0.35))])
	if bool(p["sundurma"]):
		var sy := sundurma_yer(p)
		out.append([_bs(Vector3(SUNDURMA_W, 0.16, 1.3)), Transform3D(Basis.IDENTITY, Vector3(sy.x, SHED - 0.08, D * 0.5 + 0.65))])
		out.append([_bs(Vector3(1.0, CRATE, 0.7)), Transform3D(Basis.IDENTITY, Vector3(sy.y, CRATE * 0.5, D * 0.5 + 0.35))])
	if bool(p["merdiven"]):
		var top: float = H + (0.18 if String(p["cati"]) == "teras" else 0.2)
		var n := int(ceil(top / 0.30))
		var rise := top / n
		var run := D - 0.6
		var stepd := run / n
		for k in 2:
			var ust := -0.02 - k * 0.3
			out.append([_bs(Vector3(1.0, ust + 1.6, 0.3)), Transform3D(Basis.IDENTITY, Vector3(L * 0.5 + 0.5, (ust - 1.6) * 0.5, D * 0.5 + 0.15 + k * 0.3))])
		for i in n:
			var hh := (i + 1) * rise
			out.append([_bs(Vector3(1.0, hh, stepd + 0.02)), Transform3D(Basis.IDENTITY, Vector3(L * 0.5 + 0.5, hh * 0.5, D * 0.5 - 0.2 - (i + 0.5) * stepd))])
			out.append([_bs(Vector3(0.16, hh + 1.0, stepd + 0.02)), Transform3D(Basis.IDENTITY, Vector3(L * 0.5 + 0.92, (hh + 1.0) * 0.5, D * 0.5 - 0.2 - (i + 0.5) * stepd))])
	return out


static func _bs(s: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = s
	return b


## Ek yer kaplaması (yerel, cephenin önünde): sundurma ve dış merdiven taban dışına taşar (sokak dizicisi hesaba katar)
static func tasma(v: int, tip: String) -> Dictionary:
	var d := dims(v)
	var p := plan(d.x, d.z, d.y, _tohum(v, tip), tip)
	tip = String(p["tip"])
	return {"on": 1.4 if (bool(p["sundurma"]) or tip == "dukkan") else 0.6, "yan": 1.0 if bool(p["merdiven"]) else 0.0}


## Sokaktan çatıya yollar (yerel): dükkânlı evde sandık (1,0) → tente (2,2) → üst kat duvarı (tırmanma kipi);
## sundurmalı evde sıra (1,0) → sundurma (2,2) → saçak; teras ve kule evde dış taş merdiven
static func climbs(v: int, tip: String) -> Array:
	var d := dims(v)
	var p := plan(d.x, d.z, d.y, _tohum(v, tip), tip)
	tip = String(p["tip"])
	var out: Array = []
	if tip == "dukkan":
		var w := minf(d.x - 2.6, 3.4)
		var cx := d.x * 0.5 - 0.6 - w * 0.5
		out.append([Vector3(cx, 0, d.z * 0.5 + 1.2), Vector3(0, d.y + RISE * 0.5, OVER * 0.5), "sandik"])
	if bool(p["sundurma"]):
		var sy := sundurma_yer(p)
		out.append([Vector3(sy.y, 0, d.z * 0.5 + 1.0), Vector3(sy.x, d.y + RISE * 0.5, 0), "sandik"])
	if bool(p["merdiven"]):
		out.append([Vector3(d.x * 0.5 + 0.5, 0, d.z * 0.5 + 0.5), Vector3(d.x * 0.5 - 0.6, d.y + 0.2, -d.z * 0.5 + 0.8), "merdiven"])
	if tip == "kulube":
		out.append([Vector3(0, 0, d.z * 0.5 + 0.8), Vector3(0, d.y + RISE * 0.5, 0), "tutunma"])
	return out


## Uçuş konma noktası (yerel): çatının sırtı
static func perches(v: int) -> Array:
	var d := dims(v)
	return [Vector3(0, d.y + RISE - 0.1, OVER * 0.5 - 0.0)]

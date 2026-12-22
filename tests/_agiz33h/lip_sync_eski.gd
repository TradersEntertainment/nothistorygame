extends RefCounted
## Konuşan karakterin ağzı seslendirmeyle birlikte oynasın.
##
## G33 (vizem çizelgesi): her replik dosyası için çevrimdışı hizalanmış vizem anahtar kareleri (tools/agiz/hizala.py:
## metin + ses → hece çekirdekleri, ünsüzler, sessizlikler) assets/audio/voice/vizem_<dil>.res'te. Ağız, çalan sesin
## GERÇEK oynatma konumundan (Hud.ses_durum) bu çizelgeyi okur (poz()); ses yoksa aynı çizelge satır saatinden.
## Çizelgesi olmayan satır: metinden üretilen, hece sürelerini doğal dağıtan yedek çizelge (metin_cizelge()).
##
## Eski yol (level/mouth: "Voice" veri yolunun tek şiddet değeri) yalnız eski bebek ağızları ve portre stüdyosu için kalır.

static var _inst: AudioEffectSpectrumAnalyzerInstance
static var _frame := -1
static var _level := 0.0
static var _raw := -1.0


static func level(dt := 1.0 / 60.0) -> float:
	var f := Engine.get_process_frames()
	if f == _frame:
		return _raw if _raw < 0.0 else _level
	_frame = f
	var bus := AudioServer.get_bus_index("Voice")
	if bus < 0 or AudioServer.is_bus_mute(bus) or AudioServer.get_bus_volume_db(bus) < -50.0 \
			or AudioServer.get_bus_volume_db(0) < -50.0 or GameState.autotest:
		_raw = -1.0
		return -1.0
	if _inst == null:
		var idx := -1
		for i in AudioServer.get_bus_effect_count(bus):
			if AudioServer.get_bus_effect(bus, i) is AudioEffectSpectrumAnalyzer:
				idx = i
		if idx < 0:
			var fx := AudioEffectSpectrumAnalyzer.new()
			fx.buffer_length = 0.1
			fx.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_512
			AudioServer.add_bus_effect(bus, fx, 0)   # yankıdan önce ölç: satır bitince ağız hemen kapansın
			idx = 0
		_inst = AudioServer.get_bus_effect_instance(bus, idx) as AudioEffectSpectrumAnalyzerInstance
		if _inst == null:
			_raw = -1.0
			return -1.0
	var m := _inst.get_magnitude_for_frequency_range(120.0, 3500.0)
	var db := linear_to_db(maxf((m.x + m.y) * 0.5, 0.00001))
	var target := clampf((db + 58.0) / 40.0, 0.0, 1.0)
	# Hızlı açılır, biraz daha yavaş kapanır: heceler okunur ama titremez
	var k := 1.0 - exp(-clampf(dt, 0.0, 0.1) * (28.0 if target > _level else 14.0))
	_level = lerpf(_level, target, k)
	_raw = 0.0
	return _level


## Ağız açıklığı 0..1 (ölçülemiyorsa t ile ritmik yedek). Yalnız eski bebek ağzı.
static func mouth(t: float, dt: float) -> float:
	var l := level(dt)
	if l < 0.0:
		return absf(sin(t * 14.0))
	return l


# ------------------------------------------------------------------------------------------------ G33 vizem çizelgesi
## Vizem sınıfları (tools/agiz/hizala.py VZ ile aynı sıra)
enum { DINLENME, KAPALI, F, YUV_O, YUV_U, GEN_E, GEN_I, ACIK, ORTA, DIS }
const AD := ["DINLENME", "KAPALI", "F", "YUVARLAK_O", "YUVARLAK_U", "GENIS_E", "GENIS_I", "ACIK", "ORTA", "DIS"]
## Ağız pozu tablosu: vizem → [çene açıklığı, yuvarlaklık (köşe içe + dudak öne), genişlik (köşe yana)], 0..1.
## G33b: çene burada vizemin DOĞRUDAN açıklığıdır (vurgulu, tutulan ünlüde poz() bu değeri verir; eğri yok). Oyunda
## model başına cene_a ile tam çene açısına çevrilir (g_deri_yuz_veri.gd: A pozu yakın karede dudak arası / yüz boyu
## ≈ 0,078 olacak biçimde, tools/agiz/aciklik.py ölçer). Hedef oranlar (insan ağzı): A 0,06–0,09; E/I 0,03–0,05;
## O/U 0,04–0,06; ORTA 0,015–0,03; m/b/p 0. Tablo tools/agiz/statik_poz.json ile aynı tutulur (AGIZBIRIM denetler).
## (G33'te çene en çok konuşma açıklığının %60'ı kuralı vardı: etkin tavan tam çenenin ~0,30'u, ağız görünmüyordu;
## G33b bu YANLIŞ TASARIM KURALINI kaldırdı.)
const POZ := [
	[0.00, 0.00, 0.00],   # DINLENME: dudaklar birleşik, gevşek
	[0.00, 0.00, 0.00],   # KAPALI (m b p): dudaklar birleşik (dinlenme biçimi; çene 0)
	[0.15, 0.00, 0.30],   # F (f v): alt dudak üst dişe, çene az
	[0.76, 0.80, 0.00],   # YUVARLAK_O (o ö): dikey oval, köşe içe, dudak öne (G33d-2: stilize açıklık O ≈ 0,10 yüz boyu)
	[0.62, 0.85, 0.00],   # YUVARLAK_U (u ü): daha dar, daha öne (G33d-2: U ≈ 0,06–0,07; G33f: 0,56 → 0,62, Theodoros/İmparator ilintisi)
	[0.68, 0.00, 0.80],   # GENIS_E (e): köşe yana, dişler (G33d-2: stilize E ≈ 0,075 yüz boyu; G33e: 0,60 → 0,68, I ile ayrışsın)
	[0.50, 0.00, 1.00],   # GENIS_I (i ı): en geniş köşe, az çene (G33d-2: I ≈ 0,065; G33f: 0,52 → 0,58 (E'den açık); G33g: 0,50, kör inceleme iki inceleyici "y/ı karelerinde açıklık hâlâ geniş, E kadar"; 0,46 YUZTASMA vz_I lutfi +1)
	[1.00, 0.00, 0.25],   # ACIK (a)
	[0.22, 0.00, 0.20],   # ORTA (d t n l r k g h): komşu ünlüye yarı yarıya karışır
	[0.17, 0.00, 0.55],   # DIS (s z ş ç c j y): dişler yakın, dudak yana
]
const UNLU := [YUV_O, YUV_U, GEN_E, GEN_I, ACIK]
## Birlikte söyleme: poz ±20 ms'lik beş örneğin ağırlıklı ortalaması (G33d: ±35 ms kısa ünlüyü ve ünsüz kapanışını
## yarıya indiriyordu; ünlü ortancası 70 ms, ünsüz ≈ 50 ms)
const KARIS_ADIM := 0.010
const KARIS_W := [0.12, 0.22, 0.32, 0.22, 0.12]
## Dudak sesten biraz önce biçimlenir (konuşan insanda ağız sesi ≈ 20–40 ms önden götürür)
const ONDEN := 0.015
## m b p: en az bu kadar (sn) tam kapalı (30 kare/sn'de en az bir kare)
const KAPALI_EN_AZ := 0.045
## Ölü bölge: birlikte söyleme kuyruğundaki küçük artıklar sessizlikte ağzı aralık bırakmasın (G33b: eğri yok, doğrusal)
const CENE_OLU := 0.03
## Ünsüz komşu ünlüyle karışınca en çok bu çene (yarı açık salınım: her hecede tam kapanmaz, ünlü kadar da açılmaz)
const UNSUZ_TAVAN := 0.15
## G33d: ORTA ünsüzün komşu ünlüye karışma payı (0,5 ünsüzde ağzı ünlü kadar açık bırakıyordu)
const ORTA_KARIS := 0.20
## G33D_GENLIK: konuşmada ağız GÖRÜNÜR açılsın. G33c'de ünlü karelerinin çene ortancası tam A'nın ≈ 0,43'üydü (oyun
## içi Fatih 0,35–0,46, Theodoros 0,33; G33c raporundaki "Fatih ≤ 0,26" CSV'nin konusma çarpanı uygulanmamış ham ağırlığı:
## etkin tepe ≈ 0,92). Kayıplar (tests/_agiz33d/genlik.py, 300 satır benzetimi; kayıpsız = o anki vizem pozu 0,62): ses
## zarfı 0,2 + z (zarf satır tepesine göre; ünlünün kendisinde bile çeneyi %10–40 kısıyordu), ±35 ms birlikte söyleme +
## 25 ms öndenlik (ünlüler kısa: ortanca 70 ms; ses süresinin son çeyreğinde ağız sonraki ünsüze dönmüş oluyordu), vurgusuz
## hece × 0,78, E/I pozu küçük (0,52 / 0,44). Düzeltme: ünlünün SES süresi boyunca çene en az ünlü pozu × zarf payı
## (TUT_ZARF; kısık ünlü biraz az), birlikte söyleme ±20 ms, öndenlik 15 ms, vurgu indirimi yok, E 0,57 / I 0,50.
## Ünsüz daha çok kapanır (ORTA_KARIS 0,2, UNSUZ_TAVAN 0,15): ardışık iki ünlü arasındaki ünsüzde ağız kapanmaya gider
## (yarı açık donmaz). m/b/p tam kapalı en son uygulanır (aynen).
const VURGU_TABAN := 1.0
const ZARF_TABAN := 0.25
const ZARF_KAZANC := 0.90
const UNLU_TUT := 1.0
## ünlü tutmasının zarf payı: tut × (TUT_ZARF + (1 − TUT_ZARF) · z / 0,8) (yüksek sesli ünlü tam, kısık ünlü biraz az)
const TUT_ZARF := 0.25
## G33g tur 2 ÜNSÜZÜN KENDİ ARALIĞI (kör inceleme: Tolga "D (0.69) ve T (0.82) karelerinde ağız E kadar geniş açık",
## "0.69–0.90 arası dört kare aynı yayvan açıklıkta donuyor"; Theodoros "[C] karesinde (0.90) ağız küçük yuvarlak deliğe
## dönüyor, ü'yü erken öne almış"; Fatih "D karesi (0.46) fazla açık"). Ölçü (tests/_agiz33g/zaman.gd, şerit kareleri):
## iki ünlü arasındaki kısa ünsüzde (20–50 ms) ±20 ms birlikte söyleme + 15 ms öndenlik pencereyi sonraki ünlüyle
## dolduruyor: Tolga [D] 0,605 / [T] 0,484 (E 0,670), Hikmet [Ç] 0,702, Nihat [G] 0,702, Theodoros [Ç] çene 0,441 yuvarlak
## 0,648. Sesin kendi (öndenliksiz) ünsüz aralığında çene ve yuvarlaklık üst sınırlı: ünsüz karesinde ağız ünlüden belirgin
## kapalı (açılıp kapanma okunur), yuvarlama ünlünün kendisinde.
const UNSUZ_KENDI_ORTA := 0.30
const UNSUZ_KENDI_DIS := 0.22
const UNSUZ_KENDI_YUV := 0.25
## G33g tur 2 ÜNLÜ YAYI (Theodoros "I karelerinde (0.37–0.50) üç kare neredeyse aynı açıklıkta kalıyor"): uzun ünlüde
## (≥ UNLU_YAY_SURE) çene düz bir tabla değil, çekirdeğe açılıp sona doğru biraz kapanan yay: × (YAY_TABAN + (1 −
## YAY_TABAN)·min(sin(π·u) / 0,9, 1)), u ünlünün ses aralığındaki yeri (ortası düz: tutulan vurgulu ünlü, statik_poz aynı).
const UNLU_YAY_SURE := 0.12
const YAY_TABAN := 0.75

static var _dil := ""
static var _veri := PackedByteArray()
static var _dizin := {}          # anahtar → PackedInt32Array [kare_ofset, kare_say, zarf_ofset, zarf_say]
static var _d0 := 0
static var _zms := 20
static var _onbellek := {}       # anahtar → çizelge
## Ölçüm: son yüklemenin süresi (ms) ve boyutu (bayt)
static var yukleme_ms := 0.0
static var yukleme_bayt := 0


static func _yukle(dil: String) -> void:
	_dil = dil
	_dizin = {}
	_onbellek = {}
	_veri = PackedByteArray()
	var t0 := Time.get_ticks_usec()
	var yol := "res://assets/audio/voice/vizem_%s.res" % dil
	if not ResourceLoader.exists(yol):
		return
	var r := load(yol) as Resource
	if r == null or not r.has_meta("vizem"):
		return
	_veri = r.get_meta("vizem")
	if _veri.size() < 16 or _veri.slice(0, 4).get_string_from_ascii() != "VZM1":
		_veri = PackedByteArray()
		return
	var n := _veri.decode_u32(4)
	_zms = _veri.decode_u32(8)
	var il := _veri.decode_u32(12)
	var p := 16
	_d0 = 16 + il
	for i in n:
		var al := _veri.decode_u16(p)
		var an := _veri.slice(p + 2, p + 2 + al).get_string_from_utf8()
		p += 2 + al
		_dizin[an] = PackedInt32Array([_veri.decode_u32(p), _veri.decode_u16(p + 4), _veri.decode_u32(p + 6),
			_veri.decode_u16(p + 10)])
		p += 12
	yukleme_ms = (Time.get_ticks_usec() - t0) / 1000.0
	yukleme_bayt = _veri.size()


## Satırın hizalanmış vizem çizelgesi ({} yoksa): {"t": PackedFloat32Array sn, "v": vizem, "g": hece şiddeti 0–255,
## "z": ses zarfı (0–255, "zms" aralıkla)}
static func cizelge(anahtar: String) -> Dictionary:
	var dil := TranslationServer.get_locale().substr(0, 2)
	if dil != _dil:
		_yukle(dil)
	if _onbellek.has(anahtar):
		return _onbellek[anahtar]
	var c := {}
	var e = _dizin.get(anahtar)
	if e != null:
		var ko: int = _d0 + int(e[0])
		var kn: int = e[1]
		var t := PackedFloat32Array()
		t.resize(kn)
		var v := PackedByteArray()
		v.resize(kn)
		var g := PackedByteArray()
		g.resize(kn)
		for i in kn:
			t[i] = _veri.decode_u16(ko + 4 * i) / 500.0
			v[i] = _veri[ko + 4 * i + 2]
			g[i] = _veri[ko + 4 * i + 3]
		var zo: int = _d0 + int(e[2])
		c = {"t": t, "v": v, "g": g, "z": _veri.slice(zo, zo + int(e[3])), "zms": _zms, "kaynak": "ses"}
	if _onbellek.size() > 48:
		_onbellek.clear()
	_onbellek[anahtar] = c
	return c


## Çizelgesi olmayan satır: metnin ses dizisinden yedek çizelge. Hece süreleri eşit değil: ünlü 1, ünsüz 0,6, sözcük
## arası 0,25, virgül 1,6, nokta 2,8 birim; birimler satır süresine ölçeklenir. Zarf yok (ses yok): z boş.
static func metin_cizelge(metin: String, sure: float) -> Dictionary:
	var dizi := _metin_ses(metin)
	var t := PackedFloat32Array()
	var v := PackedByteArray()
	var g := PackedByteArray()
	if dizi.is_empty():
		return {"t": PackedFloat32Array([0.0]), "v": PackedByteArray([DINLENME]), "g": PackedByteArray([0]), "z": PackedByteArray(),
			"zms": 20, "kaynak": "metin"}
	var top := 0.0
	for s: Array in dizi:
		top += float(s[1])
	var olcek := maxf(sure - 0.1, 0.2) / maxf(top, 0.01)
	var an := 0.05
	for s: Array in dizi:
		var vz: int = s[0]
		var d: float = float(s[1]) * olcek
		if vz >= 0:
			t.append(an)
			v.append(vz)
			g.append(200 if vz in UNLU else 0)
		elif d >= 0.12:
			t.append(an)
			v.append(DINLENME)
			g.append(0)
		an += d
	t.append(an)
	v.append(DINLENME)
	g.append(0)
	return {"t": t, "v": v, "g": g, "z": PackedByteArray(), "zms": 20, "kaynak": "metin"}


## Harf → vizem (Türkçe yazıldığı gibi okunur; İngilizcede kaba). → [[vizem (−1 durak), birim süre], ...]
static func _metin_ses(metin: String) -> Array:
	var s := metin
	# sahne notları okunmaz
	var re := RegEx.new()
	re.compile("\\([^)]*\\)|\\[[^\\]]*\\]")
	s = re.sub(s, " ", true)
	s = s.replace("I", "ı").replace("İ", "i").to_lower()
	var out: Array = []
	var onceki_harf := false
	for ch in s:
		var vz := _harf(ch)
		if vz >= 0:
			out.append([vz, 1.0 if vz in UNLU else 0.6])
			onceki_harf = true
		elif ch in ".!?…":
			out.append([-1, 2.8])
			onceki_harf = false
		elif ch in ",;:—–":
			out.append([-1, 1.6])
			onceki_harf = false
		elif onceki_harf and (ch == " " or ch == "-"):
			out.append([-1, 0.25])
			onceki_harf = false
	while not out.is_empty() and int(out[-1][0]) < 0:
		out.pop_back()
	return out


static func _harf(ch: String) -> int:
	match ch:
		"a", "â":
			return ACIK
		"e":
			return GEN_E
		"ı", "i", "î":
			return GEN_I
		"o", "ö":
			return YUV_O
		"u", "ü", "û", "w":
			return YUV_U
		"m", "b", "p":
			return KAPALI
		"f", "v":
			return F
		"s", "z", "ş", "ç", "c", "j", "y":
			return DIS
		"d", "t", "n", "l", "r", "k", "g", "h", "q", "x":
			return ORTA
	return -1


static func _bul(c: Dictionary, t: float) -> int:
	var ts: PackedFloat32Array = c["t"]
	var i := ts.bsearch(t, true) - 1      # t'den küçük ya da eşit son kare
	return clampi(i, -1, ts.size() - 1)


## Tek zaman noktasının hedef pozu (karışımsız)
static func _an(c: Dictionary, t: float) -> Vector3:
	var i := _bul(c, t)
	if i < 0:
		return Vector3.ZERO
	var vs: PackedByteArray = c["v"]
	var vz: int = vs[i]
	var p: Array = POZ[vz]
	var out := Vector3(p[0], p[1], p[2])
	if vz in UNLU:
		# hece şiddeti: vurgusuz hece biraz daha az açılır (G33: 0,55 + 0,45·g ağzı vurgusuz hecede yarıya indiriyordu)
		out.x *= VURGU_TABAN + (1.0 - VURGU_TABAN) * float((c["g"] as PackedByteArray)[i]) / 255.0
	elif vz == ORTA or vz == DIS:
		# ünsüz, komşu ünlülerin biçimini taşır (birlikte söyleme)
		var kom := Vector3.ZERO
		var say := 0
		for j in [i - 1, i + 1]:
			if j >= 0 and j < vs.size() and vs[j] in UNLU:
				var q: Array = POZ[vs[j]]
				kom += Vector3(q[0], q[1], q[2])
				say += 1
		if say > 0:
			kom /= say
			out = out.lerp(kom, ORTA_KARIS if vz == ORTA else 0.3)
			out.x = minf(out.x, UNSUZ_TAVAN)
	return out


## Ses zarfı (0..1) t anında; zarf yoksa −1
static func zarf(c: Dictionary, t: float) -> float:
	var z: PackedByteArray = c.get("z", PackedByteArray())
	if z.is_empty():
		return -1.0
	var x := t * 1000.0 / float(c["zms"])
	var i := clampi(int(x), 0, z.size() - 1)
	var j := clampi(i + 1, 0, z.size() - 1)
	return lerpf(z[i], z[j], clampf(x - i, 0.0, 1.0)) / 255.0


## Konuşma anındaki ağız: Vector3(çene, yuvarlak, geniş) 0..1. t: sesin akış konumu (sn).
static func poz(c: Dictionary, t: float) -> Vector3:
	if c.is_empty():
		return Vector3.ZERO
	var tt := t + ONDEN
	var out := Vector3.ZERO
	for j in 5:
		out += _an(c, tt + (j - 2) * KARIS_ADIM) * float(KARIS_W[j])
	# ses zarfı: sessizlikte ağız kapanır, sesin kısıldığı yerde biraz daha az açılır (yalnız kısar, büyütmez)
	var z := zarf(c, tt)
	var zk := 1.0
	if z >= 0.0:
		zk = clampf(ZARF_TABAN + ZARF_KAZANC * z, 0.0, 1.0)
		out.x *= zk
	# G33D_GENLIK: ünlünün SES süresi (t) boyunca çene ünlü pozunun altına inmez
	var vs0: PackedByteArray = c["v"]
	var iu := _bul(c, t)
	if iu >= 0 and vs0[iu] in UNLU:
		var tz := 1.0 if z < 0.0 else clampf(TUT_ZARF + (1.0 - TUT_ZARF) * z / 0.8, 0.0, 1.0)
		var tut: float = float(POZ[vs0[iu]][0]) * UNLU_TUT * tz \
			* (VURGU_TABAN + (1.0 - VURGU_TABAN) * float((c["g"] as PackedByteArray)[iu]) / 255.0)
		out.x = maxf(out.x, tut)
	out.x = clampf((out.x - CENE_OLU) / (1.0 - CENE_OLU), 0.0, 1.0)
	if iu >= 0:
		var ts0: PackedFloat32Array = c["t"]
		var vz0: int = vs0[iu]
		var son0: float = ts0[iu + 1] if iu + 1 < ts0.size() else ts0[iu] + 0.1
		if vz0 == ORTA or vz0 == DIS:
			# G33g tur 2: ünsüzün kendi aralığı
			out.x = minf(out.x, UNSUZ_KENDI_ORTA if vz0 == ORTA else UNSUZ_KENDI_DIS)
			out.y = minf(out.y, UNSUZ_KENDI_YUV)
		elif vz0 in UNLU and son0 - ts0[iu] >= UNLU_YAY_SURE:
			# G33g tur 2: uzun ünlünün yayı
			var u := clampf((t - ts0[iu]) / (son0 - ts0[iu]), 0.0, 1.0)
			out.x *= YAY_TABAN + (1.0 - YAY_TABAN) * minf(sin(PI * u) / 0.9, 1.0)
	# köşe biçimi çene açıklığıyla birlikte: kapalıya yakın ağızda köşeyi tam germek cebi ve dişi dudak kenarından
	# sızdırıyordu (YUZTASMA); konuşan insanda da yuvarlak/geniş dudak çeneyle birlikte açılır
	out.y *= 0.5 + 0.5 * clampf(out.x / 0.4, 0.0, 1.0)
	out.z *= 0.35 + 0.65 * clampf(out.x / 0.5, 0.0, 1.0)
	# m b p: kapalı vizemin içinde (en az KAPALI_EN_AZ) dudaklar tam birleşir. G33g: kapanış hem öndenlikli (tt) hem
	# sesin kendi (t) aralığında: kapanış ONDEN kadar erken bitip sesin son 15 ms'sinde ağız sonraki ünlüye açılıyordu
	# (kör inceleme Theodoros "cüMan": [M] karesinde ağız açık)
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var i := _bul(c, tt)
	for k in [i, i - 1, i - 2]:
		if k >= 0 and k < vs.size() and vs[k] == KAPALI:
			var bas: float = ts[k]
			var son: float = ts[k + 1] if k + 1 < ts.size() else bas + KAPALI_EN_AZ
			if tt >= bas - 0.008 and t <= maxf(son, bas + KAPALI_EN_AZ):
				out.x = 0.0
				out.z *= 0.3
	return out


## G33c DUDAK HALKASI: Vector2(f, m) 0..1 — f: alt dudak üst dişlere (F/V vizemi), m: dudaklar birleşik ve hafif basık
## (m b p). poz() ile aynı birlikte söyleme penceresi ve ağırlıkları; f ses zarfıyla kısılır (sessizlikte dudak dişte
## kalmasın). g_deri_yuz.gd agiz_f / agiz_m pozlarını (DudakUst / DudakAlt kemikleri) sürer.
static func poz_ek(c: Dictionary, t: float) -> Vector2:
	if c.is_empty():
		return Vector2.ZERO
	var tt := t + ONDEN
	var vs: PackedByteArray = c["v"]
	var out := Vector2.ZERO
	for j in 5:
		var i := _bul(c, tt + (j - 2) * KARIS_ADIM)
		if i >= 0 and i < vs.size():
			if vs[i] == F:
				out.x += float(KARIS_W[j])
			elif vs[i] == KAPALI:
				out.y += float(KARIS_W[j])
	var z := zarf(c, tt)
	if z >= 0.0:
		out.x *= clampf(0.3 + z, 0.0, 1.0)
	return out


## Tutulan, vurgulu tek vizemin pozu (ölçüm ve AGIZBIRIM: tools/agiz/statik_poz.json ile aynı olmalı)
static func statik_poz(vz: int) -> Vector3:
	var c := {"t": PackedFloat32Array([0.0, 0.5, 1.0]), "v": PackedByteArray([DINLENME, vz, DINLENME]),
		"g": PackedByteArray([0, 255, 0]), "z": PackedByteArray(), "zms": 20}
	return poz(c, 0.75 - ONDEN)


## Çizelgenin satır sonu (son sesten sonra dinlenme): poz bu andan sonra sıfır
static func bitis(c: Dictionary) -> float:
	var ts: PackedFloat32Array = c.get("t", PackedFloat32Array())
	return ts[ts.size() - 1] if ts.size() > 0 else 0.0

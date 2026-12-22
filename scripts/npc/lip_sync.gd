class_name LipSync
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
	[0.70, 0.80, 0.00],   # YUVARLAK_O (o ö): yuvarlak, köşe içe, dudak öne (G33d-2: stilize açıklık O ≈ 0,10 yüz boyu; G33h tur 2: 0,76 → 0,70, kör inceleme tur 1 Nihat "O yuvarlak/öne değil, çene düşmüş geniş oval", Giustiniani "Ü/O dar yuvarlak yerine büyük açık oval"; 0,62 denendi: YUZTASMA biz_muhafiz O'da +2; 0,70'te O pozlarının taşması bütün kadroda 0,76 ile model model aynı)
	[0.62, 0.85, 0.00],   # YUVARLAK_U (u ü): daha dar, daha öne (G33d-2: U ≈ 0,06–0,07; G33f: 0,56 → 0,62, Theodoros/İmparator ilintisi; G33h tur 2: 0,48 denendi, YUZTASMA biz_erkek4 / kukuletali U'da +1 → 0,62 kaldı)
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
## G33h KISA ÜNLÜ TEPESİ (G33g r3 §6.1, kör inceleme: İmparator "D ve I'da ağız neredeyse hiç açılmıyor", Hikmet [O]
## karesi A'ya geçmiş). Ölçü (tests/_agiz33h/zaman.gd, 30 kare/sn × 6 evre): D12B_K_COUNT2 + D3_H_22'de 28 kısa ünlüden
## (≤ 90 ms) 24'ünün tepesi en kötü evrede tek kare, 13'ünde tepe karesi yok. İki kök: (1) ünlü tutması (çene ≥ ünlü
## pozu) yalnız ünlünün KENDİ ses aralığında: 30–50 ms'lik ünlü 30 kare/sn'de bir kareye ya da hiç kareye düşmüyor;
## (2) m/b/p kapanışı ONDEN + 8 ms ÖNDEN başlıyor: ardından M gelen 30 ms'lik ünlü yalnız 7 ms açık ("Saymadım" ı).
## Düzeltme: TEPE_EN_AZ'dan kısa ünlünün tutması komşu ünsüze (ORTA/DIS/F) uzar (ünsüze kendi kapanışı için en az
## UNSUZ_EN_AZ kalır; iki kısa ünlü arasındaki ünsüzün payı ikiye bölünür); bu pencerede yuvarlak/geniş de ünlü
## pozunda tutulur, ünsüz tavanı uygulanmaz; ünlünün zarf payı ünlünün ortasından. Kısa ünlüden sonraki m/b/p kapanışı
## en erken ünlü başı + KAPANIS_ONCE_UNLU'da başlar (ses aralığında yine en az KAPALI_EN_AZ tam kapalı).
const TEPE_EN_AZ := 0.067
const UNSUZ_EN_AZ := 0.034
const KAPANIS_ONCE_UNLU := 0.05
## G33h tur 2 (kör inceleme tur 1: İmparator "12 karede yalnız 0.45'te belirgin açılma", b 4/4; ölçü r1 çekimi: "Saymadım"
## a'sı (0,322–0,372, M ile D arasında) 30 kare/sn'de TEK karede tepe (kare 242), 15 kare/sn şerit evresi onu atlıyor):
## kısa ünlünün tutması komşu m/b/p'ye de uzar; m/b/p'ye en az KAPALI_EN_AZ + KAPALI_PAY tam kapanış kalır (kapanış o
## kadar kısalır; AGIZBIRIM ±95 ms penceresi korunur).
const KAPALI_PAY := 0.012
## G33h tur 3 (kör inceleme tur 2: Theodoros "M (0.96) kapanmıyor, küçük bir huni gibi açık", Giustiniani "ikinci M (0.79)
## dişli yarık olarak açık"; ölçü tests/_agiz33h/zaman.gd MBP_ACIK): şerit karesi m/b/p'nin KENDİ ses aralığına düşünce
## [M] etiketli; tur 2'nin m/b/p payı (kısa ünlü m/b/p'nin 23–37 ms'sini alıyordu: "cü[M]an" ü'sü 0,942–0,961, "da[M]ıy" ı'sı
## 0,775–0,812) o karelerde ağzı açık bırakıyordu. m/b/p artık kısa ünlüye PAY VERMEZ (KAPALI_PAY yalnız eski ölçüler için);
## onun yerine komşu SESSİZLİK (DINLENME; cümle başı/sonu) en çok SESSIZ_PAY verir (ünlü sesin bitiminden sonra bir an açık).
const MBP_PAY := false
const SESSIZ_PAY := 0.05
## G33h tur 3 ÜNLÜ TABLASI (kör inceleme tur 2: Fatih "genlik çok küçük", "E karesi yeterince açılmıyor"; ölçü r2 çekimi:
## "ed[E]ep" (0,462–0,532, 70 ms) 30 kare/sn'de çene 0,095 → 0,213 → 0,115: tepe TEK karede, şerit 0,52'de yarım): ünlü
## tutmasının zarf payı ANLIK zarftan (sesin ünlü sonunda kısılması tutmayı yarıya indiriyordu); artık ünlünün ORTASINDAKİ
## zarfla anlıktan büyüğü: ünlü kendi ses aralığı boyunca düz tabla (uzun ünlüde yay aynı).
const TABLA_ORTA := true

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
		var zu := z
		if TABLA_ORTA and z >= 0.0:
			var tsu: PackedFloat32Array = c["t"]
			zu = maxf(z, zarf(c, 0.5 * (tsu[iu] + (tsu[iu + 1] if iu + 1 < tsu.size() else tsu[iu] + 0.1))))
		var tz := 1.0 if z < 0.0 else clampf(TUT_ZARF + (1.0 - TUT_ZARF) * zu / 0.8, 0.0, 1.0)
		var tut: float = float(POZ[vs0[iu]][0]) * UNLU_TUT * tz \
			* (VURGU_TABAN + (1.0 - VURGU_TABAN) * float((c["g"] as PackedByteArray)[iu]) / 255.0)
		out.x = maxf(out.x, tut)
	# G33h: kısa ünlünün uzatılmış tutma penceresi (t ünlünün kendisinde ya da komşu ünsüzün ona ayrılan payında)
	var ku := _kisa_unlu(c, t)
	if ku >= 0:
		var ts1: PackedFloat32Array = c["t"]
		var orta1: float = 0.5 * (ts1[ku] + (ts1[ku + 1] if ku + 1 < ts1.size() else ts1[ku] + 0.1))
		var z1 := zarf(c, orta1)
		var tz1 := 1.0 if z1 < 0.0 else clampf(TUT_ZARF + (1.0 - TUT_ZARF) * z1 / 0.8, 0.0, 1.0)
		var p1: Array = POZ[vs0[ku]]
		out.x = maxf(out.x, float(p1[0]) * UNLU_TUT * tz1 * (VURGU_TABAN + (1.0 - VURGU_TABAN) * float((c["g"] as PackedByteArray)[ku]) / 255.0))
		out.y = maxf(out.y, float(p1[1]))
		out.z = maxf(out.z, float(p1[2]))
	out.x = clampf((out.x - CENE_OLU) / (1.0 - CENE_OLU), 0.0, 1.0)
	if iu >= 0:
		var ts0: PackedFloat32Array = c["t"]
		var vz0: int = vs0[iu]
		var son0: float = ts0[iu + 1] if iu + 1 < ts0.size() else ts0[iu] + 0.1
		if (vz0 == ORTA or vz0 == DIS) and ku < 0:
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
			var ilk := bas - 0.008 - ONDEN
			var bit := maxf(son, bas + KAPALI_EN_AZ)
			# G33h: kısa ünlüden sonra kapanış ünlüyü yemez (en erken ünlü başı + KAPANIS_ONCE_UNLU, en geç m/b/p başı)
			if k > 0 and vs[k - 1] in UNLU and ts[k] - ts[k - 1] < TEPE_EN_AZ + 0.023:
				ilk = maxf(ilk, minf(bas, ts[k - 1] + KAPANIS_ONCE_UNLU))
			# G33h tur 2: komşu kısa ünlünün m/b/p'den aldığı pay (kapanış en az KAPALI_EN_AZ)
			if k > 0 and _kisa_mi(c, k - 1):
				ilk = maxf(ilk, minf(_kisa_pencere(c, k - 1).y, bit - KAPALI_EN_AZ))
			if k + 1 < vs.size() and _kisa_mi(c, k + 1):
				bit = maxf(minf(bit, _kisa_pencere(c, k + 1).x), ilk + KAPALI_EN_AZ)
			if t >= ilk and t <= bit:
				out.x = 0.0
				out.z *= 0.3
	return out


## G33h: t anında tutması süren KISA ünlünün indeksi (−1 yok). Ünlü TEPE_EN_AZ'dan kısaysa eksik süre komşu ünsüzlerden
## (ORTA/DIS/F; ünsüzün UNSUZ_EN_AZ'ı aşan kısmı; tur 2: m/b/p'nin KAPALI_EN_AZ + KAPALI_PAY'ı aşan kısmı) iki yana
## paylaştırılır.
static func _kisa_unlu(c: Dictionary, t: float) -> int:
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var i := _bul(c, t)
	if i < 0:
		return -1
	for k in [i, i - 1, i + 1]:
		if k < 0 or k >= vs.size() or not (vs[k] in UNLU):
			continue
		if not _kisa_mi(c, k):
			if k == i:
				return -1          # uzun ünlü: olağan tutma
			continue
		var pw := _kisa_pencere(c, k)
		if t >= pw.x and t < pw.y:
			return k
	return -1


## G33h tur 2: kısa ünlünün (k) tutma penceresi [baş, son) (sn); kısa değilse kendi ses aralığı
static func _kisa_pencere(c: Dictionary, k: int) -> Vector2:
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var b: float = ts[k]
	var s: float = ts[k + 1] if k + 1 < ts.size() else b + 0.1
	var d := s - b
	if d >= TEPE_EN_AZ:
		return Vector2(b, s)
	var gerek := TEPE_EN_AZ - d
	# komşu ünsüzün kendine en az UNSUZ_EN_AZ (m/b/p: KAPALI_EN_AZ + KAPALI_PAY) kalır; öbür yanında da kısa ünlü varsa payın yarısı
	# G33h tur 3: m/b/p pay vermez (MBP_PAY), sessizlik (DINLENME) en çok SESSIZ_PAY verir
	var veren := [ORTA, DIS, F, KAPALI] if MBP_PAY else [ORTA, DIS, F]
	var sol_oda := 0.0
	if k > 0 and vs[k - 1] in veren:
		var en_az := (KAPALI_EN_AZ + KAPALI_PAY) if vs[k - 1] == KAPALI else UNSUZ_EN_AZ
		sol_oda = maxf(b - ts[k - 1] - en_az, 0.0) * (0.5 if _kisa_mi(c, k - 2) else 1.0)
	elif k > 0 and vs[k - 1] == DINLENME:
		sol_oda = minf(b - ts[k - 1], SESSIZ_PAY)
	var sag_oda := 0.0
	var s2: float = ts[k + 2] if k + 2 < ts.size() else s + 0.1
	if k + 1 < vs.size() and vs[k + 1] in veren:
		var en_az2 := (KAPALI_EN_AZ + KAPALI_PAY) if vs[k + 1] == KAPALI else UNSUZ_EN_AZ
		sag_oda = maxf(s2 - s - en_az2, 0.0) * (0.5 if _kisa_mi(c, k + 2) else 1.0)
	elif k + 1 >= vs.size() or vs[k + 1] == DINLENME:
		sag_oda = minf(s2 - s, SESSIZ_PAY)
	var sol := minf(sol_oda, 0.5 * gerek)
	var sag := minf(sag_oda, 0.5 * gerek)
	var kalan := gerek - sol - sag
	var ek := minf(sol_oda - sol, kalan)
	sol += ek
	kalan -= ek
	sag += minf(sag_oda - sag, kalan)
	return Vector2(b - sol, s + sag)


static func _kisa_mi(c: Dictionary, k: int) -> bool:
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	if k < 0 or k >= vs.size() or not (vs[k] in UNLU):
		return false
	var s: float = ts[k + 1] if k + 1 < ts.size() else ts[k] + 0.1
	return s - ts[k] < TEPE_EN_AZ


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


## G35 ek 1: m/b/p kapanışının tutulması (yalnız yamalı ağız): 0 yok … 1 tam kapalı. poz()'un kapanışı 45–80 ms olabiliyor,
## gözün seçtiği süre ≈ 90 ms. Eksik süre sesin iki yanına (öne 0,45, arkaya 0,55) eklenir; kapanış sesin KENDİ aralığını hep
## kapsar (hiza korunur). Komşu ünlüye en az KAPANIS_UNLU, ünsüze KAPANIS_UNSUZ kalır; bir yan veremezse öbür yan verir.
## Kapanış KAPANIS_IN'de iner, KAPANIS_CIK'ta yumuşak açılır.
const KAPANIS_TUT := 0.090
const KAPANIS_UNLU := 0.045
const KAPANIS_UNSUZ := 0.012
const KAPANIS_IN := 0.052
const KAPANIS_CIK := 0.050

static func kapanis_pencere(c: Dictionary, k: int) -> Vector2:
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var bas: float = ts[k]
	var son: float = ts[k + 1] if k + 1 < ts.size() else bas + KAPALI_EN_AZ
	var eksik := KAPANIS_TUT - (son - bas)
	if eksik <= 0.0:
		return Vector2(bas, son)
	var on := INF
	if k > 0 and vs[k - 1] != KAPALI and vs[k - 1] != DINLENME:
		on = maxf(bas - ts[k - 1] - (KAPANIS_UNLU if vs[k - 1] in UNLU else KAPANIS_UNSUZ), 0.0)
	var ard := INF
	if k + 1 < vs.size() and vs[k + 1] != KAPALI and vs[k + 1] != DINLENME:
		var s2: float = ts[k + 2] if k + 2 < ts.size() else son + 0.1
		ard = maxf(s2 - son - (KAPANIS_UNLU if vs[k + 1] in UNLU else KAPANIS_UNSUZ), 0.0)
	# ünsüz ya da sessizlikten sonra gelip ünlüye açılan b/m/p ("saymadım", "Nihat Bey"): pay önce arkadaki ünsüzden alınır (dudak t/y
	# sürerken kapanabilir), öndeki ünlüden en çok dörtte biri. Yoksa kısa ünlünün ilk iki karesi kapalı geçiyordu.
	if k + 1 < vs.size() and vs[k + 1] in UNLU and (k == 0 or not (vs[k - 1] in UNLU)):
		if k > 0 and vs[k - 1] != KAPALI and vs[k - 1] != DINLENME:
			on = bas - ts[k - 1]
		var a1 := minf(eksik, on)
		var s3: float = ts[k + 2] if k + 2 < ts.size() else son + 0.1
		return Vector2(bas - a1, son + minf(eksik - a1, minf(ard, 0.25 * (s3 - son))))
	# ardı sessizlikse pay oradan alınır ("adam."): ünlü sürerken dudak erken kapanmaz
	var a := minf(eksik * (0.0 if k + 1 >= vs.size() or vs[k + 1] == DINLENME else 0.40), on)
	var b := minf(eksik - a, ard)
	a = maxf(a, minf(eksik - b, on))
	return Vector2(bas - a, son + b)


## Ünsüz sürerken çene payı tavanı (yalnız yamalı ağız): k/y/t karesinde ağız sonraki ünlü kadar açılmaz (kısa ünsüzde ünlünün
## öndenliği bütün ünsüzü kaplıyor, "aç-kapa-aç titreme" okunuyordu). 9: tavan yok.
const UNSUZ_ORTA := 0.28
const UNSUZ_DIS := 0.17
const UNSUZ_ON := 0.030
const UNLU_UZUN := 0.075
const KISA_TAVAN := 0.055
const KISA_ON := 0.018
const KISA_ARD := 0.028

static func unsuz_tavan(c: Dictionary, t: float) -> float:
	var i := _bul(c, t)
	if i < 0:
		return 9.0
	var vs: PackedByteArray = c["v"]
	var v: int = vs[i]
	if v == ORTA or v == DIS:
		var tv := UNSUZ_ORTA if v == ORTA else UNSUZ_DIS
		# kısa ünlü (30–45 ms) iki ünsüzün tavanı arasında boğulmasın: ağız ona ünsüzün son ≈ 24 ms'inde açılmaya başlar
		if i + 1 < c["t"].size() and vs[i + 1] in UNLU and i + 2 < c["t"].size() and c["t"][i + 2] - c["t"][i + 1] < KISA_TAVAN:
			var kal: float = c["t"][i + 1] - t
			var on2 := minf(KISA_ON, 0.5 * (c["t"][i + 1] - c["t"][i]))
			if kal < on2:
				tv = lerpf(tv, 1.0, clampf(1.0 - kal / maxf(on2, 0.001), 0.0, 1.0) * 0.8)
		if i > 0 and vs[i - 1] in UNLU and c["t"][i] - c["t"][i - 1] < KISA_TAVAN:
			var ge: float = t - c["t"][i]
			var ar2 := minf(KISA_ARD, 0.5 * ((c["t"][i + 1] if i + 1 < c["t"].size() else c["t"][i] + 0.1) - c["t"][i]))
			if ge < ar2:
				tv = maxf(tv, lerpf(0.7, tv, clampf(ge / maxf(ar2, 0.001), 0.0, 1.0)))
		return tv
	# uzunca ünlünün son 30 ms'i: ağız ardındaki ünsüze daralmaya başlar (ünsüz bir iki kare; süzgeç yetişsin)
	var ts: PackedFloat32Array = c["t"]
	if v in UNLU and i + 1 < ts.size() and t > ts[i + 1] - UNSUZ_ON and ts[i + 1] - ts[i] > UNLU_UZUN and vs[i + 1] in [ORTA, DIS]:
		return lerpf(1.0, UNSUZ_ORTA if vs[i + 1] == ORTA else UNSUZ_DIS, clampf((t - ts[i + 1] + UNSUZ_ON) / UNSUZ_ON, 0.0, 1.0))
	return 9.0


## Kısa ünlünün (30–45 ms: "arkası"daki ikinci a) biçimi, ardındaki ünsüz yeterince uzunsa ondan en çok 24 ms alır: tepe tek
## kareye sıkışıp ekranda görünmeden geçmesin. Dönen: ağız biçiminin okunacağı an (yalnız yamalı ağız).
const KISA_UZAT := 0.024

static func kisa_uzat(c: Dictionary, t: float) -> float:
	var i := _bul(c, t)
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	if i < 1 or i + 1 >= ts.size() or not (vs[i] == ORTA or vs[i] == DIS) or not (vs[i - 1] in UNLU):
		return t
	if ts[i] - ts[i - 1] >= KISA_TAVAN or ts[i + 1] - ts[i] < 0.050:
		return t
	var g := t - ts[i]
	return ts[i] - 0.004 if g < KISA_UZAT else t


## İki ünlü arasındaki kısa ünsüz ("saymaDım": 50 ms), yalnız yamalı ağız ve yalnız uzak kamera. Uzakta ünlüler büyütülüp ünsüz
## küçültülünce (Yama.UZAK_*) aradaki tek kare kapalı okunuyor, ağız açık → kapalı → açık → kapalı titriyordu. Burada çene payı
## ARA_CENE'nin altına inmez, ünsüz daralması uygulanmaz.
const ARA_KISA := 0.055
const ARA_CENE := 0.40

static func ara_unsuz(c: Dictionary, t: float) -> bool:
	var i := _bul(c, t)
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	return i >= 1 and i + 1 < ts.size() and vs[i] == ORTA and vs[i - 1] in UNLU and vs[i + 1] in UNLU and ts[i + 1] - ts[i] <= ARA_KISA


## m/b/p'den önce geniş ünlü daralmaya başlar (yalnız yamalı ağız): tam açık a'dan kapalıya tek karede geçilmez. 1: pay yok.
const KAPANIS_ON := 0.085

static func kapanis_oncesi(c: Dictionary, t: float) -> float:
	var i := _bul(c, t)
	var vs: PackedByteArray = c["v"]
	if i < 0 or i + 1 >= vs.size() or vs[i + 1] != KAPALI or not (vs[i] in UNLU):
		return 1.0
	return 1.0 - 0.68 * smoothstep(0.0, 1.0, 1.0 - (kapanis_pencere(c, i + 1).x - t) / KAPANIS_ON)


## Uzun ünlüde ağız yayı (yalnız yamalı ağız): tepe ünlünün 0,4'ünde, başta ve sonda azalır; 4–5 kare aynı açıklıkta donmaz
const YAY_SURE := 0.09
const YAY_PAY := 0.34

static func unlu_yayi(c: Dictionary, t: float) -> float:
	var i := _bul(c, t + ONDEN)
	var ts: PackedFloat32Array = c["t"]
	if i < 0 or i + 1 >= ts.size() or not (int(c["v"][i]) in UNLU):
		return 1.0
	var d: float = ts[i + 1] - ts[i]
	var u: float = (t + ONDEN - ts[i]) / maxf(d, 0.001)
	return 1.0 - YAY_PAY * smoothstep(0.0, 1.0, absf(u - 0.4) / 0.6) * clampf((d - YAY_SURE) / 0.06, 0.0, 1.0)


static func kapanis(c: Dictionary, t: float) -> float:
	if c.is_empty():
		return 0.0
	var vs: PackedByteArray = c["v"]
	var i := _bul(c, t)
	var out := 0.0
	for k in [i - 2, i - 1, i, i + 1, i + 2]:
		if k < 0 or k >= vs.size() or vs[k] != KAPALI:
			continue
		var p := kapanis_pencere(c, k)
		if t < p.x:
			out = maxf(out, 1.0 - smoothstep(0.0, KAPANIS_IN, p.x - t))
		elif t > p.y:
			out = maxf(out, 1.0 - smoothstep(0.0, KAPANIS_CIK, t - p.y))
		else:
			return 1.0
	return out


## G35 (kodla modellenmiş ağız, g_deri_yuz_yama.gd): t anındaki SINIF PAYLARI — vizem sırası (DINLENME…DIS), sonra ş/ç/c/j
## payı (10) ve y payı (11): DIS sınıfının içinden, satır metniyle hizalanan harften (harf_ayir). poz() ile aynı öndenlik ve
## birlikte söyleme penceresi; kısa ya da tutulan ünlüde ünlü payı baskın (poz() de çeneyi orada tutar). Genlik poz()'dan gelir.
const PAY_SH := 10
const PAY_Y := 11
const PAY_W := [0.10, 0.24, 0.32, 0.24, 0.10]

static func paylar(c: Dictionary, t: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(12)
	if c.is_empty():
		out[DINLENME] = 1.0
		return out
	var vs: PackedByteArray = c["v"]
	var hr: PackedByteArray = c.get("harf", PackedByteArray())
	for j in 5:
		var i := _bul(c, t + ONDEN + (j - 2) * KARIS_ADIM)
		var k: int = vs[i] if i >= 0 and i < vs.size() else DINLENME
		if k == DIS and i < hr.size() and hr[i] > 0:
			k = PAY_SH if hr[i] == 1 else PAY_Y
		out[k] += float(PAY_W[j])
	# tutulan ünlü (kendi ses aralığı ya da kısa ünlünün uzatılmış penceresi) biçimi belirler
	var u := _kisa_unlu(c, t)
	if u < 0:
		var iu := _bul(c, t)
		if iu >= 0 and vs[iu] in UNLU:
			u = iu
	if u >= 0:
		# ünlünün kendi sesinde baskın; ödünç aldığı komşu payında ünsüzün biçimi de görünür ("aya" y'si a kadar açık kalmasın)
		var ts: PackedFloat32Array = c["t"]
		var s1: float = ts[u + 1] if u + 1 < ts.size() else ts[u] + 0.1
		var bk := 0.65 if t >= ts[u] and t < s1 else 0.35
		if vs[u] == YUV_O or vs[u] == YUV_U:      # yuvarlaklık dudağın yavaş hareketi: kısa ünlüde de bütün pencerede sürer
			bk = 0.90 if t >= ts[u] and t < s1 else 0.72
		for k in out.size():
			out[k] *= 1.0 - bk
		out[vs[u]] += bk
	return out


## G35: Vector2(genlik çarpanı, dudak öne/yuvarlak payı).
## x: uzun ünlü tek düze tabla değil, açılıp doyan ve kapanmaya giden yay (kör inceleme tur 1: "0,43–0,63 arası dört A karesi
## aynı"); kısa ünlünün komşu ünsüzden ödünç aldığı payda genlik söner.
## y: yuvarlak ünlüye giden (ve ondan çıkan) ünsüzde dudak önceden öne gelip daralır ("koyayım" k'si), çene kapalıyken de.
const PAY_YAY := Vector2(0.72, 1.06)

static func bicim(c: Dictionary, t: float) -> Vector2:
	if c.is_empty():
		return Vector2(1.0, 0.0)
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var g := 1.0
	var yv := 0.0
	var k := _kisa_unlu(c, t)
	if k >= 0:
		var s: float = ts[k + 1] if k + 1 < ts.size() else ts[k] + 0.1
		var ya := 0.5 * (s - ts[k])
		var d := absf(t - ts[k] - ya) - 0.5 * ya
		if d > 0.0:
			g = 1.0 - (0.30 if vs[k] == YUV_O or vs[k] == YUV_U else 0.66) * clampf(d / 0.034, 0.0, 1.0)
	var i := _bul(c, t)
	if i < 0:
		return Vector2(g, 0.0)
	var b0: float = ts[i]
	var s0: float = ts[i + 1] if i + 1 < ts.size() else b0 + 0.1
	var u := clampf((t - b0) / maxf(s0 - b0, 0.001), 0.0, 1.0)
	if vs[i] in UNLU and s0 - b0 >= UNLU_YAY_SURE:
		g = lerpf(PAY_YAY.x, PAY_YAY.y, sin(PI * pow(u, 0.85)))
	elif vs[i] == ORTA or vs[i] == DIS:
		var once_y: bool = i > 0 and (vs[i - 1] == YUV_O or vs[i - 1] == YUV_U)
		var ard_y: bool = i + 1 < vs.size() and (vs[i + 1] == YUV_O or vs[i + 1] == YUV_U)
		yv = _yuvar_yakin(c, i, t)
		if once_y and ard_y:             # "üçün", "soru": iki yuvarlak arasında dudak yuvarlak kalır
			yv = maxf(yv, 0.80)
	elif vs[i] == GEN_E or vs[i] == GEN_I or vs[i] == ACIK:
		yv = 0.5 * _yuvar_yakin(c, i, t)  # "gecenin üç": dudak daha i sürerken toplanmaya başlar
	if vs[i] == YUV_O or vs[i] == YUV_U:
		# ünlünün kendisinde de sürer: biçim payı öndenlikle bakıldığından ünlüye girilen karede yuvarlaklık bir an kesiliyordu
		yv = 1.0 if vs[i] == YUV_U else 0.88
	return Vector2(g, yv)


## Komşu yuvarlak ünlünün dudak payı (0–1): ünlüden ≈ 120 ms önce yumuşakça başlar, ardından ≈ 90 ms'de çözülür; arada yalnız
## ünsüz varsa birden çok ses öteden de etkiler (birlikte söyleme). m/b/p arada olabilir, sessizlik ve başka ünlü keser.
const YUV_ON := 0.120
const YUV_ARD := 0.090

static func _yuvar_yakin(c: Dictionary, i: int, t: float) -> float:
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var out := 0.0
	var k := i + 1
	while k < vs.size() and ts[k] - t < YUV_ON:
		if vs[k] == YUV_O or vs[k] == YUV_U:
			out = smoothstep(0.0, 1.0, 1.0 - (ts[k] - t) / YUV_ON) * (0.88 if vs[k] == YUV_O else 1.0)
			break
		if vs[k] == DINLENME or vs[k] in UNLU:
			break
		k += 1
	k = i - 1
	while k >= 0 and t - ts[k + 1] < YUV_ARD:
		if vs[k] == YUV_O or vs[k] == YUV_U:
			out = maxf(out, 0.9 * smoothstep(0.0, 1.0, 1.0 - (t - ts[k + 1]) / YUV_ARD))
			break
		if vs[k] == DINLENME or vs[k] in UNLU:
			break
		k -= 1
	return out


## Çizelgenin DIS kareleri hangi harf: 0 s/z (ya da bilinmiyor), 1 ş/ç/c/j, 2 y. Metnin ses dizisi çizelgenin sınıf dizisiyle
## hizalanır (en uzun ortak alt dizi; metinle ses birebir olmasa da olur). c["harf"]'e bir kez yazılır.
static func harf_ayir(c: Dictionary, metin: String) -> void:
	if c.is_empty() or c.has("harf"):
		return
	var vs: PackedByteArray = c["v"]
	var hr := PackedByteArray()
	hr.resize(vs.size())
	c["harf"] = hr
	var re := RegEx.new()
	re.compile("\\([^)]*\\)|\\[[^\\]]*\\]")
	var s := re.sub(metin, " ", true).replace("I", "ı").replace("İ", "i").to_lower()
	var mv := PackedInt32Array()
	var mh := PackedInt32Array()
	for ch in s:
		var k := _harf(ch)
		if k >= 0:
			mv.append(k)
			mh.append(1 if ch in "şçcj" else (2 if ch == "y" else 0))
	var ci := PackedInt32Array()
	for i in vs.size():
		if vs[i] != DINLENME:
			ci.append(i)
	var n := ci.size()
	var m := mv.size()
	if n == 0 or m == 0 or n * m > 90000:
		return
	var g := m + 1
	var L := PackedInt32Array()
	L.resize((n + 1) * g)
	for i in range(n - 1, -1, -1):
		for j in range(m - 1, -1, -1):
			L[i * g + j] = L[(i + 1) * g + j + 1] + 1 if vs[ci[i]] == mv[j] else maxi(L[(i + 1) * g + j], L[i * g + j + 1])
	var a := 0
	var b := 0
	while a < n and b < m:
		if vs[ci[a]] == mv[b]:
			hr[ci[a]] = mh[b]
			a += 1
			b += 1
		elif L[(a + 1) * g + b] >= L[a * g + b + 1]:
			a += 1
		else:
			b += 1
	c["harf"] = hr


## Tutulan, vurgulu tek vizemin pozu (ölçüm ve AGIZBIRIM: tools/agiz/statik_poz.json ile aynı olmalı)
static func statik_poz(vz: int) -> Vector3:
	var c := {"t": PackedFloat32Array([0.0, 0.5, 1.0]), "v": PackedByteArray([DINLENME, vz, DINLENME]),
		"g": PackedByteArray([0, 255, 0]), "z": PackedByteArray(), "zms": 20}
	return poz(c, 0.75 - ONDEN)


## Çizelgenin satır sonu (son sesten sonra dinlenme): poz bu andan sonra sıfır
static func bitis(c: Dictionary) -> float:
	var ts: PackedFloat32Array = c.get("t", PackedFloat32Array())
	return ts[ts.size() - 1] if ts.size() > 0 else 0.0

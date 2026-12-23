extends RefCounted
## G35 2. tur AĞIZ YOLU (yalnız kodla modellenmiş ağız): sesin vizem çizelgesinden dudak aralığı ve ağız biçimi.
## Çizelge baştan sona bilindiği için yol süzgeçle KOVALANMAZ, önceden hesaplanır: t anının ağzı yalnız çizelgeye bağlıdır
## (durumsuz; kare hızından bağımsız).
##
## Dudak aralığı (1 = tam açık a'nın dudak arası):
##   taban(t) = en çok (sesin düzeyi − hız · sese uzaklık)        ünlü, sesinden önce açılmaya başlar (ünsüzün içinde)
##   tavan(t) = en az (ünsüzün tavanı + hız · ünsüze uzaklık)     k/d/l'de daralır, m/b/p'de ve sessizlikte 0
##   aralık = min(taban, tavan)                                    eğimi hiçbir yerde hızı aşmaz: 0 → 1 en az 80 ms (2–3 kare)
## Ağız biçimi: seslerin zamanda örtüşen yumuşak payları (yuvarlak dudak daha geniş pencereyle: "ko" k'sinde dudak öne gelir).

const L := preload("res://scripts/npc/lip_sync.gd")
const Veri := preload("res://scripts/npc/g_deri_yuz_yama_veri.gd")
## Şekil sıraları: g_deri_yuz_yama.gd ile aynı (Veri.SIRA)
enum { M_, F_, A_, E_, I_, O_, U_, S_, SH_, T_, GUL_, UZ_, DUD_, YK_ }

## Hız tavanı (dudak aralığı / sn): açılma, kapanma, cümle sonunda kapanma
const HIZ_AC := 8.6
const HIZ_KAP := 8.6
const HIZ_SUS := 7.5
## Sessizlikten önceki ünlü sesinin son bu kadarında kapanmaya başlar (sn): söz bitince ağız aralık kalmasın
const SUS_ON := 0.052
## Cümle içindeki kısa sessizlikte (< 0,15 sn) kapanma bu kat hızlı: dudak yarı aralık kalmasın
const SUS_KISA := 1.35
## Uzun ünsüz (s, y, ş) donuk durmaz: ortasında bu kadar aralanıp geri gelir (en çok ,35'e kadar)
const UZUN_ORTA := 0.15
## d t k g l n'de ortadaki aralanma daha az; uzaktan s/ş'ninki biraz daha çok (yoksa donuk okunuyor)
const UZUN_ORTA_D := 0.10
const UZUN_UZAK := 0.15
## ş/ç/c'de ortadaki aralanma bu paya iner: dudak zaten aralık, ağız "ç" sürerken yeniden açılıyor okunuyordu
const UZUN_SH := 0.35
## Patlamadan önceki sessiz tutuş (d/t/k, ses zarfı düşük, 70 ms'den uzun): dudak dinlenmeye yakın durur, yarı açık beklemez
const T_SESSIZ := 0.11
## 30–50 ms'lik ünlü iki ünsüz arasında görünmeden geçmesin: hız en çok bu katına çıkar, hedef düzeyinin KISA_HEDEF'i
const KISA_KAT := 1.2
## Ünsüzün dar penceresi (m/b/p ve f/v dışında): ünlüden sonra en dar ana GIR'de (sn, süre payı; küçüğü) varır, sonraki ünlüye CIK kala
## açılmaya başlar: ünlü kendi sesinin ilk ve son karesinde de açık okunur. Kısa ünlüde (45 ms) iki yandan daha çok pay alınır,
## tepe ünlünün ortasında kalır (yalnız arkadan alınınca "nas"ta a'nın tepesi s'nin ilk karesine sarkıyordu)
const GIR := Vector2(0.028, 0.45)
const GIR_KISA := Vector2(0.042, 0.58)
const CIK := Vector2(0.034, 0.52)
const CIK_KISA := Vector2(0.048, 0.68)
## "ko", "to", "yo": ağız ünsüzde en yuvarlak hâline varıp o'da gevşiyordu: açılma geç başlar, tepe o'nun kendisine düşer
const CIK_O := Vector2(0.50, 0.55)
## m/b/p'den sonra dudak patlayarak açılır: açılma hızı katı
const PATLA := 1.42
## m/b/p'den hemen sonraki kısa ünlü önünden pay alamaz: ardındaki ünsüzün dar anı bu paya dek gecikir
const GIR_PATLA := Vector2(0.050, 0.76)
const HIZ_DUZEY := 0.35
## Yakında a'nın genliği: tam a'da dudak arası 35 mm, konuşurken 20–30 mm olur ("a abartılı, bağırıyor gibi"); uzakta aynı kalır
const A_YAKIN := 0.86
const O_UZUN := 0.90       # uzun ö/o fazla açık ve donuktu
const O_YAKIN := 0.84      # uzun ö/o "bağırır gibi" açılıyordu
## Uzun ünlüyle biten sözde (140 … 260 ms) dudak bu kat yavaş kapanır: "...aa." iki karede çat diye kapanmasın
const SUS_AGIR := 0.60
## Yuvarlak ünlünün yanındaki s/z ("sus", "su"): dudak öne gelir ama dişler görünür (ş biçimi), u'ya dönmez; ş'ye geçen pay
const S_DIS := 0.75
## c/ç/ş iki yayvan ünlü arasında az büzülür ("ace", "aça"): biçimin bu payı dişli, yayvan ünsüze (T) geçer; geniş a'dan küçük
## yuvarlağa tek karede sıçrama okunuyordu
const SH_YAY := 0.38
## Uzun sözcük sonu ünlüsünde (140 ms'den uzun) kapanma sesle birlikte biter, erken başlamaz: SUS_ON bu kata iner
const SUS_GEC := 0.35
## Uzun ı/i/e donuk durmaz: tepesi bu kadar yükselir (süre payı UZUN_KAY gibi 110–200 ms'de dolar)
const UZUN_TEPE := 0.30
const KISA_HEDEF := 0.78
## Dudak sesten biraz önce biçimlenir (sn)
const ONDE := 0.010
const ONDE_BICIM := 0.004
## Ünsüz tavanları: d t n l r k g h / s z / ş ç c j / y / f v
const T_ORTA := 0.17
const T_DIS := 0.17
const T_SH := 0.24
const T_Y := 0.25
const T_F := 0.16
## m/b/p kapanışının en kısası ve bunun için kısalan komşuda kalan süre (sn)
const KAPALI_EN_AZ := 0.052
## 20 ms'lik b/m/p ("cebi", "vardı") bu kadar kapalı kalır (30 kare/sn'de yine en az bir tam kare): iki yanındaki kısa ünlü yutulmasın
const KAPALI_KISA := 0.043
# uzun m/b/p'nin sonu: dudak ünlü duyulmadan ayrılmaya başlar (ünlünün ilk karesi kapalı kalıyordu)
const UZUN_ERKEN := 0.009
## Kapanışın eksiğinden önündeki sese düşen pay: çoğu öndeyken "abu"da a sürerken ağız bir kare erken kapanıyordu
const TUT_ON := 0.50
const KALAN_UNLU := 0.030
const KALAN_UNSUZ := 0.006
## Dar ünlünün (ı, i, u) yanında ünsüz ondan da dar olsun
const T_KOMSU := 0.52
## Çok kısa ünsüz (< 65 ms) açık ünlünün yanında bu tavanda kalır: ağız aç-kapa-aç çırpınmasın (görev sınırı ,35)
const T_KISA := 0.22
## Ünlüler arasındaki çok kısa ünsüzde aralığın iki ünlünün küçüğüne payı
## 110-170 ms'den uzun ünsüzde ("defteR arada") dudak ünlüden ağır iner, ötekine ağır çıkar: beş kare donuk durmaz
const UZUN_AGIR := 0.45
const UZUN_KAY := 0.30
## Kısa ünlünün (< 75 ms) yanındaki ünsüz de onun bu payı kadar aralık kalır ("sIRAne"): ağız tek karede açılıp kapanmaz
const KISA_YAN := 0.36
const KISA_ARA := 0.66
## İki yuvarlak ünlü arasında ("öro"): büzük ağız daralıp yeniden açılınca titreme okunuyordu
const KISA_YUV := 0.92
## Kısa durak (cümle içi, sn): dudak tam kapanmaz
const DURAK := 0.060
const DURAK_TAVAN := 0.06
## Sesin sonundaki sessiz kuyruk en az bu kadar uzunsa (sn) ve ses zarfı bunun altındaysa ayrı sessizlik sayılır
const KUYRUK := 0.060
const KUYRUK_ZARF := 0.12
## Sessizlikten sonra ilk ses: dudak bu kadar önce açılmaya başlar
const ILK_ON := 0.024
## İlk ses ünsüzse daha geç: sessizlikte diş görünmesin
const ILK_ON_UNSUZ := 0.012
## Köşe yumuşatma (sn): üç örnek
const YUM := 0.009
## Uzak kamera: ünlü düzeyi çarpanı; u/ü'nün küçük halkası uzaktan bir pikselde kaybolmasın diye onun payı ayrı
const UZAK := 0.26
## Uzakta açılıp kapanma hızı payı (genlik büyüdü, süre aynı)
const UZAK_HIZ := 0.45
## Uzakta ünsüz bu kadar daha dar: a-k-a, a-s-ı tek uzun gülümseme okunmasın
const UZAK_DAR := 0.35
const UZAK_U := 0.75
const UZAK_O := 0.80
const UZAK_A := 0.32
## Uzaktan kısa a da a okunsun (e/ı ile aynı aralıkta kalıyordu)
const UZAK_A_KISA := 0.52
## Uzaktan 70 ms'den kısa o/ö iki yanda bu kadar uzar (sn)
const KISA_O := 0.022
## o/ö'nün yanındaki ünsüzde dudak yuvarlak ve aralık durur ("ko", "oy"): tavan en az, o'nun düzeyinin bu payı
const T_YUV := 0.50
## u/ü'nün yanında da (yalnız ünsüzün tavanı bundan darsa): "cü", "ku" dudağın küçük halkasıyla söylenir
const T_YUV_U := 0.78
# "uzun su": uzun z/n/s u kadar açık kalmaz, dudak yuvarlak durur ama daralır
const T_YUV_UZUN := 0.46
## Biçim pencereleri (yarı en, sn) ve baskınlık
const P_GENEL := 0.046
const P_YUV := 0.085
const P_F := 0.030
const UZUN_YAY := 0.45
## Büzülme (yuvarlak dudak) aralıktan önce gelir: bu kadar ileriden okunur, penceresi (yarı en, sn)
const BUZ_ON := 0.050
const BUZ_P := 0.095
## Ardından ünsüz geliyorsa büzülme bu kadar sürer (sn): kısa ü, ç ile m arasında düz çizgi okunmasın
const BUZ_SON := 0.030
## Ardından gelen ç/ş/c dudağı zaten büzer ("üç"): büzülme o sesin bu payı kadar sürer
const BUZ_SH := 0.7
## Kısa o/u'nun büzülme tepesi en az bu (30–50 ms'lik o düz dudakla geçmesin)
const BUZ_TEPE := 1.0
## Büzülürken yanındaki ünsüzün (k t n s ç) düz biçiminin yuvarlağa geçen payı
const BUZ_KOMSU := 0.95
## ş/ç/c kendi büzük ve dişli biçiminin çoğunu korur ("üçün"de ç, ü'den ayrılsın)
const BUZ_KOMSU_SH := 0.30
## Yayvan ünlüden (ı, i, e) sonra gelen yuvarlak ünlüde büzülme öncekinin içine taşmaz: öne alma ve pencere (yarı en, sn)
const BUZ_ON_YAY := 0.018
# kısa o/u: büzülme ünsüzde tepe yapıp ünlüde gevşiyordu
const BUZ_ON_KISA := 0.034
const BUZ_ON_UZUN := 0.85
const BUZ_P_YAY := 0.11
## İki yuvarlak ünlü arasında (ü-ç-ü, o-k-u) dudak yayılıp yeniden büzülmez: aradaki süre bundan kısaysa büzülme kesintisiz (sn)
const BUZ_ARA := 0.21
## Yuvarlak ünlünün biçim payı: 30–50 ms'lik o, yanındaki a'nın içinde kaybolmasın
const YUV_AGIR := 1.5
const BUZ := 0.92
const SH_KORU := 1.0
const SH_YUV_UZAK := 0.80
## Uzun ünlü tek düze tabla değil: tepe ünlünün 0,4'ünde, başta ve sonda bu kadar azalır (90 ms'den uzun ünlülerde)
const YAY := 0.28
## i ve e'de (aralık zaten küçük) daha belirgin: uzun i donuk durmasın
const YAY_DAR := 0.46
## 140 ms'den uzun ünlüde yay derinleşir: "aa" altı kare aynı ağız durmasın
const YAY_UZUN := 0.12
## Uzun o/u'da daha az: halka sonuna dek yuvarlak kalır, yassı yarığa dönmez
const YAY_YUV := 0.35
const YAY_O := 0.60

const _SEKIL := {L.F: F_, L.YUV_O: O_, L.YUV_U: U_, L.GEN_E: E_, L.GEN_I: I_, L.ACIK: A_, L.ORTA: T_, L.DIS: S_}


static func _son(ts: PackedFloat32Array, i: int) -> float:
	return ts[i + 1] if i + 1 < ts.size() else ts[i] + 0.1


## m/b/p en az KAPALI_EN_AZ kapalı kalır: eksiğin üçte ikisi öndeki, kalanı arkadaki sesten alınır (ünlüye KALAN_UNLU, ünsüze KALAN_UNSUZ kalır)
static func _en_az(ts: PackedFloat32Array, i: int) -> float:
	return lerpf(KAPALI_KISA, KAPALI_EN_AZ, smoothstep(0.020, 0.050, _son(ts, i) - ts[i]))


static func _tut(ts: PackedFloat32Array, vs: PackedByteArray, i: int, w: Vector2) -> Vector2:
	var ek := _en_az(ts, i) - (w.y - w.x)
	if ek <= 0.0:
		return w
	var on := 0.0
	if i > 0:
		on = maxf(w.x - ts[i - 1] - (KALAN_UNLU if vs[i - 1] in L.UNLU else KALAN_UNSUZ), 0.0)
		# "tb", "nm": önündeki ünsüz çok kısaysa pay ondan önceki ünlünün sonundan gelir; ardından gelen ünlü sesiyle açılsın
		if i > 1 and not (vs[i - 1] in L.UNLU) and vs[i - 1] != L.DINLENME and vs[i - 2] in L.UNLU:
			on = maxf(on, w.x - ts[i - 2] - maxf(KALAN_UNLU, 0.6 * (ts[i - 1] - ts[i - 2])))
	var ard := ek
	if i + 1 < ts.size():
		ard = maxf(_son(ts, i + 1) - w.y - (KALAN_UNLU if vs[i + 1] in L.UNLU else KALAN_UNSUZ), 0.0)
	# ardı sessizlikse tutuş oraya uzar, öndeki ünlü kısalmaz ("tim" + durak: i erken kapanıyordu)
	var a := minf(maxf(0.0 if i + 1 < ts.size() and vs[i + 1] == L.DINLENME else TUT_ON * ek, ek - ard), on)
	return Vector2(w.x - a, w.y + minf(ek - a, ard))


## Söz ünsüzle bitince (n, r, k) küçük aralık da ünlü kadar sürede kapanır: dişler tek karede kaybolmaz
static func _sus_pay(ts: PackedFloat32Array, vs: PackedByteArray, i: int, once: float) -> float:
	if i <= 0 or vs[i - 1] in L.UNLU or vs[i - 1] == L.KAPALI:
		return 1.0
	var uz := smoothstep(0.12, 0.22, _son(ts, i) - ts[i]) if i < ts.size() else 1.0
	return lerpf(1.0, clampf(once / 0.42, 0.34, 1.0), uz)


## Sessizliğe kapanma hızı: kısa duraklamada daha hızlı (i: sessizliğin sırası; çizelge dışında HIZ_SUS)
static func _sus_hiz(ts: PackedFloat32Array, i: int) -> float:
	var on := ts[i] - ts[i - 1] if i > 0 and i <= ts.size() - 1 else (0.1 if i > 0 else 0.0)
	var ag := lerpf(1.0, SUS_AGIR, smoothstep(0.14, 0.26, on))
	if i >= ts.size():
		return HIZ_SUS * ag
	return HIZ_SUS * ag * lerpf(SUS_KISA, 1.0, smoothstep(0.15, 0.35, _son(ts, i) - ts[i]))


## Sessiz tutuş payı (0–1): uzun ve sessiz d/t/k/g/l/n
static func _sessiz(c: Dictionary, b: float, s: float) -> float:
	var uz := smoothstep(0.07, 0.11, s - b)
	if uz <= 0.0 or L.zarf(c, b) < 0.0:
		return 0.0
	var z := []
	for k in 5:
		z.append(L.zarf(c, lerpf(b, s, 0.1 + 0.2 * k)))
	z.sort()          # uçlara komşu ünlünün sesi taşar: en sessiz üçü ölçü
	return uz * (1.0 - smoothstep(0.30, 0.55, (float(z[0]) + float(z[1]) + float(z[2])) / 3.0))


## Uzun sesin sessiz kuyruğu (ses bitti, çizelge aynı sesi sonraki söze dek sürdürüyor: "bey … sıra"da y 210 ms, yarısı sessiz)
## ayrı sessizlik olur: dudak kapanır, dişli aralık beklemez. m/b/p zaten kapalı; d/t/k'nin sessiz tutuşu _sessiz'in işi
static func _kuyruk_ayir(c: Dictionary) -> void:
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var hr: PackedByteArray = c.get("harf", PackedByteArray())
	var i := ts.size() - 1
	while i >= 0:
		var b := ts[i]
		var s := _son(ts, i)
		if vs[i] != L.KAPALI and vs[i] != L.DINLENME and vs[i] != L.ORTA and s - b >= KUYRUK + 0.04 and L.zarf(c, b) >= 0.0:
			var k := s
			while k - 0.01 >= b + 0.04 and L.zarf(c, k - 0.01) < KUYRUK_ZARF:
				k -= 0.01
			if s - k >= KUYRUK:
				if i + 1 < vs.size() and vs[i + 1] == L.DINLENME:
					ts[i + 1] = k          # ardı zaten sessizlik: o öne uzar
				else:
					ts.insert(i + 1, k)
					vs.insert(i + 1, L.DINLENME)
					if i < hr.size():
						hr.insert(i + 1, 0)
		i -= 1
	c["t"] = ts
	c["v"] = vs
	if c.has("harf"):
		c["harf"] = hr


## Çizelgenin olayları (bir kez): "d" sesin düzeyi, "p"/"q" tavan penceresi, "c" tavan (< 0: tavan yok), "k" hız katı
static func hazirla(c: Dictionary, ar: Array) -> Dictionary:
	if c.has("yol3"):
		return c["yol3"]
	_kuyruk_ayir(c)
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var hr: PackedByteArray = c.get("harf", PackedByteArray())
	var n := ts.size()
	var d := PackedFloat32Array()
	var p := PackedFloat32Array()
	var q := PackedFloat32Array()
	var cv := PackedFloat32Array()
	var ka := PackedFloat32Array()
	var kk := PackedFloat32Array()
	d.resize(n)
	p.resize(n)
	q.resize(n)
	cv.resize(n)
	ka.resize(n)
	kk.resize(n)
	var yu := PackedFloat32Array()
	yu.resize(n)
	var se := PackedFloat32Array()
	se.resize(n)
	var uo := PackedFloat32Array()
	uo.resize(n)
	uo.fill(1.0)
	var ud := PackedFloat32Array()          # uzakta daralma payı: y yarı ünlüdür, daralınca uzaktan kapalı okunuyordu
	ud.resize(n)
	ud.fill(1.0)
	for i in n:
		var b := ts[i]
		var s := _son(ts, i)
		cv[i] = -1.0
		ka[i] = 1.0
		kk[i] = 1.0
		p[i] = b
		q[i] = s
		if vs[i] in L.UNLU:
			var z := L.zarf(c, 0.5 * (b + s))
			d[i] = float(ar[_SEKIL[int(vs[i])]]) * (1.0 if z < 0.0 else 0.80 + 0.20 * clampf(z / 0.65, 0.0, 1.0)) * (A_YAKIN if vs[i] == L.ACIK else (O_YAKIN * lerpf(1.0, O_UZUN, smoothstep(0.08, 0.14, s - b)) if vs[i] == L.YUV_O else 1.0))
		elif vs[i] == L.ORTA:
			se[i] = _sessiz(c, b, s)
			d[i] = lerpf(T_ORTA, T_SESSIZ, se[i])
		elif vs[i] == L.DIS:
			var h := hr[i] if i < hr.size() else 0
			d[i] = T_SH if h == 1 else (T_Y if h == 2 else T_DIS)
			if h == 1:
				uo[i] = UZUN_SH
			elif h == 2:
				ud[i] = 0.0
		elif vs[i] == L.F:
			d[i] = T_F
	for i in n:
		var b := ts[i]
		var s := _son(ts, i)
		var v := int(vs[i])
		if v in L.UNLU:
			continue
		if v == L.KAPALI:
			var w := L.kapanis_pencere(c, i)
			# pencere gereğinden uzunsa (lip_sync 90 ms tutar) önden kısalır: önceki ses yutulmasın ("çüm", "sm")
			w.x = maxf(w.x, minf(b, w.y - _en_az(ts, i)))
			w = _tut(ts, vs, i, w)
			# ardındaki ünlü sesiyle birlikte açılsın: tutuş ünlüye taşmaz, en kısa tutuş (KAPALI_*) önden dolar. Pencere bütünüyle
			# öne kayınca öndeki ses iki kare erken kesiliyordu ("ımar"da ı, "cüm"de ü, "sus mu"da s)
			if i + 1 < n and vs[i + 1] in L.UNLU:
				# "tb", "nm": önündeki ünsüz de kapanışa katılır, sonu ünlüye sarkmaz ("...t bey" e'si tek karede açılıyordu)
				var cift := 0.008 if i > 0 and vs[i - 1] != L.DINLENME and not (vs[i - 1] in L.UNLU) and s - b < 0.035 else 0.0
				w.y = minf(w.y, s + 0.006 - maxf(UZUN_ERKEN * smoothstep(0.050, 0.075, s - b), cift))
				w.x = minf(maxf(w.x, w.y - _en_az(ts, i)), b)
			elif i + 1 < n and vs[i + 1] == L.DINLENME:      # ardı sessizlik: tutuş oraya uzar, öndeki ünlü bütün sürer
				w.x = maxf(w.x, b)
				w.y = maxf(w.y, w.x + _en_az(ts, i))
			p[i] = w.x + ONDE          # yol ONDE ileriden okunur: kapanış sesin kendi aralığında kalsın
			q[i] = w.y + ONDE
			cv[i] = 0.0
		elif v == L.DINLENME:
			var once := d[i - 1] if i > 0 else 0.0
			var ard := i + 1 < n
			if ard and i > 0 and s - b < DURAK:
				p[i] = 0.5 * (b + s) - 0.005
				q[i] = p[i] + 0.010
				cv[i] = DURAK_TAVAN
			else:
				# ses bitince kapanmaya başlar (sesten önce değil), sonraki sesten az önce açılır
				p[i] = b + once / (_sus_hiz(ts, i) * _sus_pay(ts, vs, i, once)) if i > 0 else -9.0
				q[i] = s - (ILK_ON if vs[i + 1] in L.UNLU else ILK_ON_UNSUZ) if ard else INF
				if q[i] < p[i]:
					p[i] = b + (q[i] - b) * 0.5 if q[i] > b else 0.5 * (b + s)
					q[i] = maxf(p[i], q[i])
				cv[i] = 0.0
		else:
			var ph := clampf(0.5 * (s - b) - 0.018, 0.004, 0.2)
			if v == L.F:
				ph = maxf(0.5 * (s - b) - 0.008, 0.006)
			p[i] = 0.5 * (b + s) - ph
			q[i] = 0.5 * (b + s) + ph
			if v != L.F and s > b:
				if i > 0 and int(vs[i - 1]) in L.UNLU:
					var g := (GIR_PATLA if i > 1 and vs[i - 2] == L.KAPALI else GIR_KISA).lerp(GIR, smoothstep(0.045, 0.085, b - ts[i - 1]))
					p[i] = b + minf(g.x, g.y * (s - b))
				if i + 1 < n and int(vs[i + 1]) in L.UNLU:
					var g := CIK_KISA.lerp(CIK, smoothstep(0.045, 0.085, _son(ts, i + 1) - s))
					if vs[i + 1] == L.YUV_O:
						g *= CIK_O
					q[i] = s - minf(g.x, g.y * (s - b))
				if p[i] > q[i] - 0.004:
					var o := 0.5 * (p[i] + q[i])
					p[i] = maxf(o - 0.002, b)
					q[i] = minf(o + 0.002, s)
			var kom := 0.0
			for j: int in [i - 1, i + 1]:
				if j >= 0 and j < n and vs[j] in L.UNLU:
					kom = maxf(kom, d[j])
			var lf := _uzun(ts, i)
			if lf > 0.0:
				if i > 0 and vs[i - 1] in L.UNLU:
					p[i] = minf(p[i] + lf * UZUN_KAY * (s - b - 0.11), 0.5 * (b + s))
				if i + 1 < n and vs[i + 1] in L.UNLU:
					q[i] = maxf(q[i] - lf * UZUN_KAY * (s - b - 0.11), 0.5 * (b + s))
				q[i] = maxf(q[i], p[i])
			if v != L.F:
				d[i] = lerpf(maxf(T_KISA, d[i]), d[i], smoothstep(0.035, 0.065, s - b))
			cv[i] = d[i] if kom <= 0.0 else minf(d[i], maxf(T_KOMSU * kom, 0.12))
			if v != L.F:
				for j: int in [i - 1, i + 1]:
					if j >= 0 and j < n and vs[j] == L.YUV_O:
						cv[i] = maxf(cv[i], T_YUV * d[j] * (1.0 - 0.6 * se[i]))
					elif j >= 0 and j < n and vs[j] == L.YUV_U:
						yu[i] = lerpf(T_YUV_U, T_YUV_UZUN, smoothstep(0.035, 0.080, s - b)) * d[j]
			if v != L.F:
				for j: int in [i - 1, i + 1]:
					if j >= 0 and j < n and vs[j] in L.UNLU:
						var kis := (1.0 - smoothstep(0.045, 0.080, _son(ts, j) - ts[j])) * (1.0 - smoothstep(0.070, 0.120, s - b))
						cv[i] = maxf(cv[i], KISA_YAN * d[j] * kis * (1.0 - se[i]))
						ud[i] = minf(ud[i], 1.0 - 0.8 * kis)
			# iki ünlü arasındaki 20-40 ms'lik ünsüz ("ara", "ağa") ünlüyü bölmez: ağız yarıya iner, kapanıp yeniden açılmaz
			if v != L.F and i > 0 and i + 1 < n and vs[i - 1] in L.UNLU and vs[i + 1] in L.UNLU:
				var yuv2: bool = (vs[i - 1] == L.YUV_O or vs[i - 1] == L.YUV_U) and (vs[i + 1] == L.YUV_O or vs[i + 1] == L.YUV_U)
				var ka2 := 1.0 - smoothstep(0.022, 0.050, s - b)
				cv[i] = maxf(cv[i], (KISA_YUV if yuv2 else KISA_ARA) * minf(d[i - 1], d[i + 1]) * ka2)
				ud[i] = lerpf(ud[i], -0.7, 1.0 - smoothstep(0.020, 0.036, s - b))      # uzakta yandaki ünlüler büyür: ünsüzün aralığı da onlarla büyür, arada titreme kalmaz
			d[i] = cv[i]
	# kısa ünlünün hız katı: iki yanındaki tavan pencerelerine uygulanır
	for i in n:
		if not (vs[i] in L.UNLU):
			continue
		var sl := i - 1
		while sl >= 0 and cv[sl] < 0.0:
			sl -= 1
		var sg := i + 1
		while sg < n and cv[sg] < 0.0:
			sg += 1
		var pe := (p[sg] if sg < n else _son(ts, i)) - (q[sl] if sl >= 0 else ts[i])
		var or_ := 0.5 * ((cv[sl] if sl >= 0 else 0.0) + (cv[sg] if sg < n else 0.0))
		# küçük açıklığa da büyük açıklık kadar sürede gidilir: hız düzeyle orantılı (e ve ı tek karede açılmasın)
		var ko := HIZ_DUZEY + (1.0 - HIZ_DUZEY) * minf(d[i], 1.0)
		var hz := HIZ_AC * HIZ_KAP / (HIZ_AC + HIZ_KAP) * ko
		var k := ko * clampf((KISA_HEDEF * d[i] - or_) / maxf(hz * pe, 0.001), 1.0, KISA_KAT)
		if sl >= 0:
			ka[sl] = maxf(k, PATLA * ko) if vs[sl] == L.KAPALI else k
		if sg < n and int(vs[sg]) != L.DINLENME:
			kk[sg] = k
			# araya çok kısa ünsüz giren m/b/p ("alm") aynı hızla kapanır: ünlü, sesi sürerken kapanmasın
			if vs[sg] != L.KAPALI and sg + 1 < n and vs[sg + 1] == L.KAPALI and ts[sg + 1] - ts[sg] < 0.035:
				kk[sg + 1] = maxf(k, PATLA * ko)
		if sl > 0 and vs[sl] != L.KAPALI and vs[sl - 1] == L.KAPALI and ts[sl + 1] - ts[sl] < 0.035:
			ka[sl - 1] = maxf(ka[sl], PATLA * ko)
	var y := {"d": d, "p": p, "q": q, "c": cv, "ka": ka, "kk": kk, "yu": yu, "se": se, "uo": uo, "ud": ud}
	c["yol3"] = y
	return y


## Uzun ünsüz payı (0 … 1)
static func _uzun(ts: PackedFloat32Array, i: int) -> float:
	return smoothstep(0.11, 0.18, _son(ts, i) - ts[i])


## 110 ms'den uzun ünsüzün ortasındaki yumuşak aralanma (başta ve sonda 0)
static func _uzun_orta(b: float, s: float, t: float, v: int, se: float, uz: float) -> float:
	if s - b < 0.11 or t <= b or t >= s:
		return 0.0
	var x := sin(PI * (t - b) / (s - b))
	return (UZUN_ORTA_D * (1.0 - 0.45 * se) if v == L.ORTA else UZUN_ORTA * (1.0 + UZUN_UZAK * uz)) * x * x * smoothstep(0.11, 0.17, s - b)


static func _ham(c: Dictionary, y: Dictionary, t: float, uz: float) -> Vector2:
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var i := L._bul(c, t)
	var tab := 0.0
	var tav := 9.0
	var kap := 9.0
	var n := ts.size()
	for j in range(maxi(i - 4, 0), mini(i + 5, n)):
		var v := int(vs[j])
		if v != L.KAPALI and v != L.DINLENME:
			var b := ts[j]
			var s := _son(ts, j)
			var dz: float = y["d"][j]
			var kt := 1.0
			if v in L.UNLU:
				var u := clampf((t - b) / maxf(s - b, 0.001), 0.0, 1.0)
				dz *= 1.0 - ((YAY_DAR if v == L.GEN_I or v == L.GEN_E else YAY) + YAY_UZUN * smoothstep(0.14, 0.26, s - b)) * smoothstep(0.0, 1.0, absf(u - 0.4) / 0.6) * clampf((s - b - 0.09) / 0.06, 0.0, 1.0) * (YAY_YUV if v == L.YUV_U else (YAY_O if v == L.YUV_O else 1.0))
				if v == L.GEN_I or v == L.GEN_E:
					dz *= 1.0 + UZUN_TEPE * smoothstep(0.11, 0.20, s - b) * (1.0 - smoothstep(0.0, 1.0, absf(u - 0.4) / 0.45))
				kt = 1.0 + UZAK_HIZ * uz
				dz *= 1.0 + UZAK_U * uz if v == L.YUV_U else (1.0 + (UZAK_O if v == L.YUV_O else (lerpf(UZAK_A_KISA, UZAK_A, smoothstep(0.055, 0.110, s - b)) if v == L.ACIK else UZAK)) * uz)
				if v == L.YUV_O and uz > 0.0:
					var ek := KISA_O * uz * (1.0 - smoothstep(0.050, 0.075, s - b))
					s += ek      # yalnız arkaya: tepe önceki k/t'ye değil o'nun kendisine düşsün
					b += 0.65 * ek
			var sus := j + 1 >= n or int(vs[j + 1]) == L.DINLENME      # söz bitince dudak yumuşak kapanır
			if v in L.UNLU:
				if sus:
					s -= minf(SUS_ON * lerpf(1.0, SUS_GEC, smoothstep(0.12, 0.20, s - b)), 0.4 * (s - b)) * smoothstep(0.06, 0.11, s - b)
			else:
				dz = maxf(dz, float(y["yu"][j]) * (1.0 + UZAK_U * uz)) + _uzun_orta(b, s, t, v, float(y["se"][j]), uz) * float(y["uo"][j])
			var hk := HIZ_KAP
			var ha := HIZ_AC
			if v in L.UNLU:
				if not sus and not (vs[j + 1] in L.UNLU) and vs[j + 1] != L.KAPALI:
					hk *= 1.0 - UZUN_AGIR * _uzun(ts, j + 1)
				if j > 0 and not (vs[j - 1] in L.UNLU) and vs[j - 1] != L.KAPALI and vs[j - 1] != L.DINLENME:
					ha *= 1.0 - UZUN_AGIR * _uzun(ts, j - 1)
			var uk := ha * (b - t) if t < b else ((_sus_hiz(ts, j + 1) * _sus_pay(ts, vs, j + 1, float(y["d"][j])) if sus else hk) * (t - s) if t > s else 0.0)
			tab = maxf(tab, dz - uk * kt)
		var cv: float = y["c"][j]
		if cv >= 0.0:
			var p: float = y["p"][j]
			var q: float = y["q"][j]
			var kt2 := 1.0 + UZAK_HIZ * uz * (0.70 if v == L.KAPALI else 1.0)      # m/b/p ardı zaten hızlı (PATLA)
			var x := maxf(cv * (1.0 - UZAK_DAR * uz * float(y["ud"][j])), float(y["yu"][j]) * (1.0 + UZAK_U * uz))
			if t < p:
				x += (_sus_hiz(ts, j) * _sus_pay(ts, vs, j, float(y["d"][j - 1]) if j > 0 else 1.0) if v == L.DINLENME and p > ts[j] else HIZ_KAP * float(y["kk"][j])) * kt2 * (p - t)
			elif t > q:
				x += HIZ_AC * float(y["ka"][j]) * kt2 * (t - q)
			elif v != L.KAPALI and v != L.DINLENME:
				x += _uzun_orta(ts[j], _son(ts, j), t, v, float(y["se"][j]), uz) * float(y["uo"][j])
			tav = minf(tav, x)
			if v == L.KAPALI:
				kap = minf(kap, x)
	return Vector2(minf(tab, tav), kap)


## t anındaki dudak aralığı (0 … ≈ 1,2)
static func aralik(c: Dictionary, y: Dictionary, t: float, uz := 0.0) -> float:
	var a := _ham(c, y, t - YUM, uz)
	var b := _ham(c, y, t, uz)
	var d := _ham(c, y, t + YUM, uz)
	# yumuşatma m/b/p penceresine taşmaz: orada dudak tam kapalı
	return maxf(minf(0.25 * a.x + 0.5 * b.x + 0.25 * d.x, b.y), 0.0)


## m/b/p'de dudakların bastırılması (0 … 1): kapanış penceresinde 1, iki yanda ≈ 40 ms'de söner
static func basik(c: Dictionary, y: Dictionary, t: float) -> float:
	var vs: PackedByteArray = c["v"]
	var i := L._bul(c, t)
	var o := 0.0
	for j in range(maxi(i - 2, 0), mini(i + 3, vs.size())):
		if vs[j] == L.KAPALI:
			var u := maxf(maxf(float(y["p"][j]) - t, t - float(y["q"][j])), 0.0)
			o = maxf(o, 1.0 - smoothstep(0.0, 0.040, u))
	return o


## Yükseltilmiş kosinüs penceresinin birikimi (−1 … 1 → 0 … 1)
static func _bir(x: float) -> float:
	x = clampf(x, -1.0, 1.0)
	return 0.5 * (1.0 + x + sin(PI * x) / PI)


## t anındaki biçim payları (Veri.SIRA; toplam 1, ses yoksa T)
static func bicim(c: Dictionary, t: float, uz := 0.0) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(Veri.SIRA.size())
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var hr: PackedByteArray = c.get("harf", PackedByteArray())
	var top := 0.0
	var i := L._bul(c, t)
	for j in range(maxi(i - 5, 0), mini(i + 6, ts.size())):
		var v := int(vs[j])
		if v == L.DINLENME or v == L.KAPALI:
			continue
		var yuv := v == L.YUV_O or v == L.YUV_U
		var h := P_YUV if yuv else (P_F if v == L.F else P_GENEL)
		var h0 := minf(h, BUZ_P_YAY) if yuv and _yayvan(ts, vs, j) else h
		var h1 := h
		if v in L.UNLU and not yuv:
			h1 += _yay(ts, vs, j + 1)
			h0 += _yay(ts, vs, j - 1)
		var g := _bir((_son(ts, j) - t) / h1) - _bir((ts[j] - t) / h0)
		if g <= 0.0:
			continue
		g *= (YUV_AGIR if yuv else 1.0) if v in L.UNLU else (2.6 if v == L.F else (0.45 if v == L.ORTA else 0.75))
		var k: int = _SEKIL[v]
		if v == L.DIS and j < hr.size() and hr[j] > 0:
			if hr[j] == 1:
				k = SH_
				g *= 2.4
				# uzaktan "cü", "şu": dudak ünsüzün ikinci yarısında ünlünün halkasına geçer (30 ms'lik ü tek başına görünmüyordu)
				if uz > 0.0 and j + 1 < ts.size() and (vs[j + 1] == L.YUV_U or vs[j + 1] == L.YUV_O):
					var pa := SH_YUV_UZAK * uz * smoothstep(0.30, 0.75, (t - ts[j]) / maxf(ts[j + 1] - ts[j], 0.001)) * g
					o[_SEKIL[int(vs[j + 1])]] += pa
					top += pa
					g -= pa
				if not _yuv_yan(vs, j):
					o[T_] += SH_YAY * g
					top += SH_YAY * g
					g *= 1.0 - SH_YAY
			else:
				o[I_] += 0.5 * g
				k = T_
				top += 0.5 * g
				g *= 0.5
		o[k] += g
		top += g
	if top < 1e-4:
		o[T_] = 1.0
		return o
	for k in o.size():
		o[k] /= top
	# büzülme komşu ünsüzün biçimine taşınır ("üç", "co", "ko": dudak ünsüzde de yuvarlak); ünlünün kendi biçimi kalır
	var bz := buzulme(c, t) * BUZ_KOMSU
	if bz > 0.0:
		for k: int in [S_, SH_, T_]:
			var pa := o[k] * bz * (BUZ_KOMSU_SH / BUZ_KOMSU if k == SH_ else 1.0)
			o[k] -= pa
			var ps := pa * S_DIS if k == S_ else 0.0
			o[SH_] += ps
			o[U_] += pa - ps
	return o


## Uzun ünsüzde (90 ms'den uzun) komşu ünlünün biçimi içeri uzanır: dudak önceki ünlüden sonrakine kayar, s boyunca donmaz
static func _yay(ts: PackedFloat32Array, vs: PackedByteArray, k: int) -> float:
	if k < 0 or k >= vs.size() or vs[k] in L.UNLU or vs[k] == L.KAPALI or vs[k] == L.DINLENME:
		return 0.0
	return UZUN_YAY * clampf(_son(ts, k) - ts[k] - 0.09, 0.0, 0.12)


## j'deki ünsüzün yanında (araya tek ünsüz girse de) yuvarlak ünlü var mı
static func _yuv_yan(vs: PackedByteArray, j: int) -> bool:
	for yon: int in [-1, 1]:
		var k := j + yon
		if k >= 0 and k < vs.size() and not (vs[k] in L.UNLU) and vs[k] != L.DINLENME:
			k += yon
		if k >= 0 and k < vs.size() and (vs[k] == L.YUV_O or vs[k] == L.YUV_U):
			return true
	return false


## j'deki yuvarlak ünlüden hemen önce (araya en çok 60 ms'lik ünsüz girerek) yayvan ünlü var mı
static func _yayvan(ts: PackedFloat32Array, vs: PackedByteArray, j: int) -> bool:
	var k := j - 1
	while k >= 0 and ts[j] - _son(ts, k) < 0.060:
		if vs[k] in L.UNLU:
			return vs[k] == L.GEN_I or vs[k] == L.GEN_E or vs[k] == L.ACIK
		if vs[k] == L.DINLENME:
			return false
		k -= 1
	return false


## Dudağın büzülmesi (0 … 1): o/ö/u/ü'nün zaman payı, ağız aralığından bağımsız (ünsüzde ve m/b/p'de de sürer)
static func buzulme(c: Dictionary, t: float) -> float:
	var ts: PackedFloat32Array = c["t"]
	var vs: PackedByteArray = c["v"]
	var i := L._bul(c, t)
	var o := 0.0
	var son := mini(i + 5, ts.size())
	var j := maxi(i - 4, 0)
	while j < son:
		if vs[j] != L.YUV_O and vs[j] != L.YUV_U:
			j += 1
			continue
		# araya yalnız kısa ünsüz giren yuvarlak ünlüler tek büzülme
		var bas := ts[j]
		var yay := _yayvan(ts, vs, j)
		var on: float = BUZ_ON_YAY if yay else BUZ_ON
		var p0 := BUZ_P_YAY if yay else BUZ_P
		on = lerpf(minf(on, BUZ_ON_KISA), on, smoothstep(0.045, 0.080, _son(ts, j) - ts[j]))
		if j > 0 and vs[j - 1] == L.ORTA:          # uzun k/t/d/l'de ("li kuş") dudak u'ya önceden hazırlanır
			on = maxf(on, minf(BUZ_ON_UZUN * (ts[j] - ts[j - 1]), 0.24) * smoothstep(0.10, 0.18, ts[j] - ts[j - 1]))
		var bit := _son(ts, j)
		var m := j + 1
		while m < ts.size() and ts[m] - bit < BUZ_ARA:
			if vs[m] == L.YUV_O or vs[m] == L.YUV_U:
				bit = _son(ts, m)
				j = m
			elif vs[m] in L.UNLU or vs[m] == L.DINLENME:
				break
			m += 1
		if j + 1 < ts.size() and not (vs[j + 1] in L.UNLU) and vs[j + 1] != L.DINLENME:
			bit += BUZ_SON
			var hr: PackedByteArray = c.get("harf", PackedByteArray())
			if j + 1 < hr.size() and hr[j + 1] == 1:
				bit += BUZ_SH * (_son(ts, j + 1) - ts[j + 1])
		var tepe := 2.0 * _bir(0.5 * (bit - bas + BUZ_ON) / BUZ_P) - 1.0
		o += (_bir((bit - t) / BUZ_P) - _bir((bas - t - on) / p0)) * maxf(BUZ_TEPE / maxf(tepe, 0.05), 1.0)
		j += 1
	return clampf(o, 0.0, 1.0)


## Şekil ağırlıkları (Veri.SIRA). ar: modelin şekil başına dudak aralığı (Veri.ARALIK); uz: uzaklık payı 0–1
static func agirlik(c: Dictionary, ar: Array, t: float, uz := 0.0) -> PackedFloat32Array:
	var y := hazirla(c, ar)
	var g := aralik(c, y, t + ONDE, uz)
	var o := bicim(c, t + ONDE_BICIM, uz)
	var x := 0.0
	for k in range(F_, T_ + 1):
		x += o[k] * float(ar[k])
	# uzun ünsüzün orta aralanması şeklin kendi aralığını biraz aşar
	var a := minf(g / maxf(x, 0.02), 1.0 + UZAK * uz + lerpf(0.45, 0.30, uz) * (o[S_] + o[SH_] + o[T_]))
	# yuvarlak dudak ünsüzde de öne gelir: o'nun küçülen payı daha dar olan u biçimine geçer
	var yp := o[O_] * clampf(1.0 - a, 0.0, 1.0) * smoothstep(0.0, 0.10, g)
	for k in range(F_, T_ + 1):
		o[k] *= a
	# uzun s/ş/t'nin orta aralanmasının kalanı çeneyle (e biçimi): şekil kendi ölçüsünün 1,5 katını aşmaz, donuk da durmaz
	if a > 1.4 and g > x * a:
		var kal := minf(g - x * a, 0.25)
		var bp := clampf(o[SH_] / maxf(o[S_] + o[SH_] + o[T_], 0.001), 0.0, 1.0)      # ç/ş'de ağız yana açılmaz (sırıtma), büzük aralanır
		o[E_] += kal * (1.0 - bp) / float(ar[E_])
		o[O_] += kal * bp / float(ar[O_])
	if yp > 0.0:
		o[U_] += yp * 0.8
		x = 0.0
		for k in range(F_, T_ + 1):
			x += o[k] * float(ar[k])
		if x > g:
			# fazlası öbür şekillerden, yetmezse hepsinden
			var u := g / x
			for k in range(F_, T_ + 1):
				o[k] *= u
	x = 0.0
	for k in range(F_, T_ + 1):
		x += o[k] * float(ar[k])
	# ç/ş kendi dişli, büzük biçimini korur: yuvarlatma onu yeniden u/ü'ye çeviriyordu ("üç"te ç okunmuyordu)
	var sp := smoothstep(0.08, 0.40, o[SH_] * float(ar[SH_]) / maxf(x, 0.001)) * SH_KORU
	var bz := buzulme(c, t + ONDE_BICIM) * (1.0 - sp)
	_yuvarla(o, ar, lerpf(x, g, bz), bz)
	o[M_] = basik(c, y, t) * (1.0 - clampf(g / 0.06, 0.0, 1.0))
	# büzülmenin o/u şekillerinin taşımadığı kısmı: yuvarlak kapalı dudak
	o[YK_] = BUZ * maxf(buzulme(c, t) - o[O_] - o[U_] - 1.2 * o[SH_], 0.0)
	return o


## Büzülmüş dudak, aralık küçükken de tam yuvarlaktır: kısa o'da ağız yarı açılınca biçim payı da yarıya iniyor, yassı oval
## okunuyordu. Aralık (g) aynı kalır; öbür şekiller büzülme kadar çekilir, O ile daha dar U arasındaki pay aralıktan çözülür
static func _yuvarla(o: PackedFloat32Array, ar: Array, g: float, bz: float) -> void:
	var ao := float(ar[O_])
	var au := float(ar[U_])
	var yt := maxf(bz * clampf(g / (0.9 * au), 0.0, 1.0), o[O_] + o[U_])
	if bz <= 0.0 or yt <= 0.0:
		return
	var kal := 0.0
	for k: int in [F_, A_, E_, I_, S_, SH_, T_]:
		if k != F_:
			o[k] *= 1.0 - 0.85 * bz
		kal += o[k] * float(ar[k])
	var yer := maxf(g - kal, 0.0)
	o[O_] = clampf((yer - au * yt) / (ao - au), 0.0, yer / ao)
	o[U_] = clampf(yt - o[O_], 0.0, (yer - o[O_] * ao) / au)

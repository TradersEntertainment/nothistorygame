extends RefCounted
## G31 KARAKTER YÜZÜ: kadro modelinin yüz kemikleri (tools/yuz/yuz.py ekler: Head'in çocuğu Jaw, Agiz_R/L, Kas_R/L,
## Kapak_R/L) konuşma, ifade ve göz kırpmayla sürülür. Yöntem kemik (KARARLARIM 1): blend shape yok, ek çizim geçişi yok.
##
## Girdi (yeni kural yazılmaz, DÜZELTME 7):
##   - ağız (G33): satırın sahibi konuşurken çalan sesin GERÇEK oynatma konumundan (Hud.ses_durum) vizem çizelgesi okunur
##     (LipSync.cizelge: tools/agiz/hizala.py'nin sesle hizaladığı hece çekirdekleri, ünsüzler, sessizlikler). Ses yoksa
##     (otomatik test, ses kapalı) aynı çizelge satır saatinden; çizelgesi olmayan satır metinden üretilen yedek
##     çizelgeyle (hece süreleri doğal dağılır). Poz: çene (agiz_ac), yuvarlak (agiz_o: köşe içe, dudak öne), geniş
##     (agiz_e: köşe yana); m/b/p'de dudaklar tam birleşir. G33b: vizem çenesi model başına cene_a ile tam çeneye çevrilir
##     (A pozunda yakın karede dudak arası ≈ yüz boyunun 0,078'i; tools/agiz/aciklik.py). G33'ün "%60" tavanı kalktı.
##     Satırın sahibi olmayan "konuşan" (yedek), dinleyen ve sohbet eden figüran (chatting): seyrek, küçük, yavaş dudak
##     kıpırtısı; asla çırpmaz. Satır bitince ağız 0,15 sn'de kapanır.
##   - ifade: Rig.mood (hud'un mood_of'u: sahne notu, noktalama, sert karakter) → poz ağırlıkları. Elle tablo
##     (YuzDuygu: INLINE.json duygu etiketleri pişmiş + önemli sahneler) satır anahtarıyla üstüne yazar. Satır etiketi
##     yoksa sahne kipi (YuzDuygu.sahne_kipi: savaş, yas, Büro...) varsayılan yüzdür; figüran da sahneye uyar.
##   - göz: Rig'in göz kırpması (rig.eyes ölçeği; 2,2–5,5 sn) kapağa; konuşurken ek kırpma; ölü/uyuyan göz kapalı.
##   - dinleyici: konuşana bakan kişi satır başında 1/3 olasılıkla hafif tepki (kaş kalkar ya da küçük gülümseme).
## Boyalı ifade (dokuda sırıtma, model_iste.md): gulumse 0, uzgun/kas_cat sınırlı.
## Başarım: yalnız ≤ 15 m (kameraya) ve ekranda görünen kişide hesaplanır; ötekinde kemikler bir kez dinlenmeye döner.

const Veri := preload("res://scripts/npc/g_deri_yuz_veri.gd")
const YuzDuygu := preload("res://scripts/npc/yuz_duygu.gd")

## G33c: DudakUst / DudakAlt (üst ve alt dudak ortası; dudak halkası). DudakAlt çeneyle döner (_uygula).
const KEMIKLER := ["Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L", "DudakUst", "DudakAlt"]
const IFADE := ["agiz_ac", "agiz_o", "agiz_e", "gulumse", "uzgun", "kas_kalk", "kas_cat", "goz_kirp", "alay"]
## G33c dudak halkası pozları (IFADE dışında; LipSync.poz_ek sürer): F/V alt dudak üst dişlere, m/b/p dudaklar basık
const EK_IFADE := ["agiz_f", "agiz_m"]
## Pozlar (tools/yuz/sayfa.py POZ ile aynı; G31c: kaşlar büyüdü; ağız köşesi G31b): rz çene/kapak dönmesi (rad, yan eksen), t öteleme (ipd biriminde, model
## uzayı: x ön, y yukarı, z sağ yan; sol kemikte z ters), ic kaşın ön eksen çevresinde dönmesi (iç uç).
## G33: agiz_o / agiz_e yalnız dudak köşesi (çene agiz_ac'tan: vizem çizelgesi çeneyi ayrı sürer; eskiden üçü çeneyi
## topluyordu, "neredeyse yalnız çene açılıyor")
const POZ := {
	# G33d-2: çene ile alt dudak birlikte iner, üst dudak biraz kalkar (stilize açıklık; çene ucu inişi değişmez)
	"agiz_ac": {"Jaw": {"rz": -0.30}, "DudakAlt": {"t": Vector3(0.0, -0.08, 0.0)}, "DudakUst": {"t": Vector3(0.0, 0.06, 0.0)}},
	# G33b: içe öteleme × yuvarlak_k (ağız yarı genişliği). G33c: dudak ortaları öne (O/U yuvarlak, bıyıklıda alt dudak
	# görünür); E/I'de üst dudak kalkar (üst dişler)
	# G33d: O/U daha toplu ve yuvarlak (köşe daha içe, dudak ortaları öne, üst yukarı / alt aşağı)
	"agiz_o": {"Agiz": {"t": Vector3(0.16, 0.0, -0.36)}, "DudakUst": {"t": Vector3(0.17, 0.045, 0.0)}, "DudakAlt": {"t": Vector3(0.17, -0.035, 0.0)}},
	"agiz_e": {"Agiz": {"t": Vector3(-0.03, 0.04, 0.18)}, "DudakUst": {"t": Vector3(-0.01, 0.035, 0.0)}, "DudakAlt": {"t": Vector3(-0.01, -0.01, 0.0)}},
	"gulumse": {"Agiz": {"t": Vector3(-0.03, 0.13, 0.08)}, "Kas": {"t": Vector3(0, 0.03, 0)}},
	"uzgun": {"Agiz": {"t": Vector3(0.0, -0.10, -0.03)}, "Kas": {"t": Vector3(0, 0.05, 0), "ic": 0.70}},
	"kas_kalk": {"Kas": {"t": Vector3(0.01, 0.18, 0)}},
	"kas_cat": {"Kas": {"t": Vector3(0.0, -0.12, -0.07), "ic": -0.40}},
	"goz_kirp": {"Kapak": {"kapa": 1.0}},
	"alay": {"Agiz_R": {"t": Vector3(-0.03, 0.14, 0.08)}, "Kas_L": {"t": Vector3(0, 0.09, 0)}},
	"agiz_f": {"DudakAlt": {"t": Vector3(0.0, 0.04, 0.0)}, "DudakUst": {"t": Vector3(0.01, 0.05, 0.0)}},
	"agiz_m": {"DudakUst": {"t": Vector3(0.0, -0.01, 0.0)}, "DudakAlt": {"t": Vector3(0.0, 0.01, 0.0)}},
}
## Rig.mood → ifade ağırlıkları
const DUYGU := {
	"": {},
	"happy": {"gulumse": 0.75, "kas_kalk": 0.15},
	"angry": {"kas_cat": 0.85, "uzgun": 0.15},
	"surprised": {"kas_kalk": 1.0},
	"sad": {"uzgun": 0.75, "kas_kalk": 0.1},
	"worried": {"kas_kalk": 0.45, "uzgun": 0.3},
	"skeptic": {"alay": 0.7, "kas_cat": 0.15},
}
## G33e: dinlenme köşesi düzeltmesi (ipd; R, L): Tolga2'nin 3B kesiği dokudaki eski gülümsemeyi izliyor (kesik ortası
## köşelerden 0,067 / 0,078 ipd aşağıda: hafif U, köşe farkı A'da %8,5). Köşeler sürekli aşağı (sağ biraz daha çok).
const KOSE_DUZELT := {"tolga2": Vector2(-0.066, -0.057)}
## Uzaklık kapısı (m)
const UZAK := 15.0
## Kapanış süresi (sn): satır bitince ağız bu sürede kapanır
const KAPANIS := 0.15
## G33d: uzak kamerada konuşma açıklığı artırımı (UZAK_BAS m'de 0, UZAK_BAS + UZAK_ARALIK m'de en çok UZAK_ARTI)
const UZAK_BAS := 1.3
const UZAK_ARALIK := 1.7
const UZAK_ARTI := 0.30
## G33d-2: konuşurken ağız köşesi ifadelerinin (alay, gülümseme) payı
const KONUSMA_KOSE_IFADE := 0.35
var _kam_uzak := 0.0
const ACILIS := 0.06
## Sesi olmayan konuşan / dinleyen / sohbet eden figüran: kıpırtı aralığı (sn) ve en büyük çene (çizelge ölçeğinde)
const KIPIRTI_ARALIK := Vector2(4.5, 9.0)
const KIPIRTI_CENE := 0.10

var g          # GDeri
var skel: Skeleton3D
var kisi: Node3D
var rig: Rig
var ad := ""
var var_mi := false
var ipd := 0.03
var kapak := [0.0, 0.0]
var cene := 0.30         # tam açık çene açısı (veri, G31b: min(çene ucu boyun %1,5'i, dudak açıklığı 0,45 × dudak genişliği))
var konusma := 1.0       # G31c: konuşma çarpanı (veri; dar ağızda büyük): ağız ağırlığı × konusma, 1'e kırpılır
var sinirsiz := false    # 0.99.138: AGIZ_SINIR uygulanmaz (yalnız tests/_yuz31/yuz_denetim: verinin tam açıklığı ölçülür)
var boyali_agiz := false   # dokuda boyalı sırıtma/gülümseme (model_iste.md)
var boyali_kas := false    # dokuda boyalı çatık/kalkık kaş
var _ki := {}            # kemik adı → indeks
var _rest := {}          # indeks → Transform3D
var _hinv := Basis()     # Head küresel dinlenme yönelimi⁻¹ (model uzayı → kemik yereli)
var w := {}              # ifade → şimdiki ağırlık
var _sifir := true
var _t := 0.0
var _son_ms := 0
var _kapi_t := 0.0
var _kapi := false
var _ek_kirp := 1.5
var _kirp := 0.0
var _rng := RandomNumberGenerator.new()
var _satir := ""         # dinleyici tepkisinin verildiği satır
var _tepki := {}
var _sahne_t := 0.0
var _sahne := ""
var _son_imza := -1.0
var _vizem := false      # bu karede ağız vizem çizelgesinden sürüldü (karıştırma yok: çizelge zaten yumuşak)
var _kip_t := 0.0        # kıpırtı saati
var _kip_ara := 6.0
## Ölçüm (tests/_agiz33): son karenin ağız kaynağı ("ses", "saat", "metin", "kipirti", "") ve çizelge konumu
var son_kaynak := ""
## G33: model başına vizem köşe çarpanları (g_deri_yuz_veri.gd kose_o yuvarlak / kose_e geniş; köşe oynarken perde
## taşan modelde < 1, tools/agiz/kose_sinir.py)
var kose_o := 1.0
var kose_e := 1.0
## G33b: vizem çenesi (LipSync POZ, A = 1) → tam çene ağırlığı (g_deri_yuz_veri.gd cene_a; A'da açıklık/yüz ≈ 0,078)
var cene_a := 0.8
## G33b: açık ağızda gülümseme köşesi (perde taşan modelde < 1; tools/agiz/kose_sinir.py)
var kose_g := 1.0
## G33b: O/U köşe içe öteleme çarpanı (ağız yarı genişliği / 0,40 ipd; g_deri_yuz_veri.gd yuvarlak_k)
var yuvarlak_k := 1.0
var son_konum := -1.0
## Ölçüm/denetim (YUZ_OLC=1: beş saniyede bir YUZPERF satırı: yüz güncellemesinin kare başına µs'si, kare başına
## güncellenen yüz, kare başına işlem süresi ms)
static var guncellenen := 0
static var _olc := OS.has_environment("YUZ_OLC")
static var _olc_us := 0
static var _olc_kare := 0
static var _olc_son := -1
static var _olc_t := 0
static var _olc_proc := 0.0
static var son_agiz := {}


static var _hud: Hud = null
static var _hud_kare := -1


## Hud karede bir kez aranır (bütün yüzler aynı satırı okur)
static func _hud_bul(n: Node) -> Hud:
	var f := Engine.get_process_frames()
	if f != _hud_kare or (_hud != null and not is_instance_valid(_hud)):
		_hud_kare = f
		_hud = n.get_tree().get_first_node_in_group("hud") as Hud if n.is_inside_tree() else null
	return _hud


static func yuz_kemigi(nm: String) -> bool:
	return nm in KEMIKLER


func kur(gd) -> bool:
	g = gd
	if OS.has_environment("GDERI_YUZ0"):
		return false
	skel = gd.skel
	kisi = gd.kisi
	rig = gd.rig
	ad = gd.ad
	var v: Dictionary = Veri.M.get(ad, {})
	for k in KEMIKLER:
		var i := skel.find_bone(k)
		if i < 0:
			return false
		_ki[k] = i
		_rest[i] = skel.get_bone_rest(i)
	if v.is_empty():
		return false
	ipd = float(v.get("ipd", 0.03)) * float(v.get("genlik", 1.0))
	kapak = v.get("kapak", [0.0, 0.0])
	cene = float(v.get("cene", 0.30))
	konusma = float(v.get("konusma", 1.0))
	kose_o = float(v.get("kose_o", 1.0))
	kose_e = float(v.get("kose_e", 1.0))
	cene_a = float(v.get("cene_a", 0.8))
	kose_g = float(v.get("kose_g", 1.0))
	yuvarlak_k = float(v.get("yuvarlak_k", 1.0))
	var by := str(v.get("boyali", ""))
	boyali_agiz = "sırıtma" in by or "gülümseme" in by
	boyali_kas = "kaş" in by
	var hi := skel.find_bone("Head")
	_hinv = skel.get_bone_global_rest(hi).basis.orthonormalized().inverse()
	for k in IFADE + EK_IFADE:
		w[k] = 0.0
	_rng.seed = hash(kisi.get_instance_id())
	_ek_kirp = _rng.randf_range(1.0, 3.0)
	var_mi = true
	return true


## Kare başına (GDeri._process, seyreltmeden önce). Kapı kapalıysa kemikler bir kez dinlenmeye döner.
func guncelle(dt: float) -> void:
	if var_mi and (not is_instance_valid(skel) or not is_instance_valid(kisi)):
		var_mi = false            # model geri alındı (ya hep ya hiç) ya da kişi silindi
	if not _olc:
		if var_mi:
			_guncelle(dt)
		return
	var t0 := Time.get_ticks_usec()
	if var_mi:
		_guncelle(dt)
	_olc_us += Time.get_ticks_usec() - t0
	_olc_kare_say()


## YUZ_OLC: kare başına bir kez sayaç; beş saniyede bir YUZPERF satırı (GDERI_YUZ0=1 iken yüz yok, yalnız ölçüm: "önce")
static func _olc_kare_say() -> void:
	var f := Engine.get_process_frames()
	if f == _olc_son:
		return
	_olc_son = f
	_olc_kare += 1
	_olc_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	if Time.get_ticks_msec() - _olc_t > 5000:
		_olc_t = Time.get_ticks_msec()
		print("YUZPERF bolum=%s yuz=%s yuz_us_kare=%.1f guncellenen_kare=%.1f islem_ms=%.2f" % [str(GameState.current_chapter),
			"kapali" if OS.has_environment("GDERI_YUZ0") else "acik", float(_olc_us) / maxf(_olc_kare, 1),
			float(guncellenen) / maxf(_olc_kare, 1), _olc_proc / maxf(_olc_kare, 1)])
		_olc_us = 0
		_olc_kare = 0
		guncellenen = 0
		_olc_proc = 0.0


func _guncelle(dt: float) -> void:
	var simdi := Time.get_ticks_msec()
	# Uzun ara (park edilmiş portre ikizi, duraklatma): durum sıfırdan
	if _son_ms > 0 and simdi - _son_ms > 500:
		_sifirla()
	_son_ms = simdi
	_kapi_t -= dt
	if _kapi_t <= 0.0:
		_kapi_t = 0.2
		_kapi = _kapi_acik()
	if not _kapi:
		if not _sifir:
			_sifirla()
		return
	_t += dt
	guncellenen += 1
	_karistir(_hedefler(dt), dt)
	# Ağırlıklar son yazımdan beri değişmediyse kemikler zaten doğru (iskelet kirlenmez, yeniden hesaplanmaz)
	var imza := 0.0
	var k := 1.0
	for x in IFADE + EK_IFADE:
		imza += float(w[x]) * k
		k *= 1.731
	if absf(imza - _son_imza) > 1e-4 or _sifir:
		_son_imza = imza
		_uygula()
	_sifir = false
	if UZAK_KONT:
		_uzak_yaz()


## Ağırlıklar hedefe: ağız hızlı açılır, KAPANIS sürede kapanır; göz anında; ifade yumuşak
func _karistir(hedef: Dictionary, dt: float) -> void:
	for k in IFADE + EK_IFADE:
		var h: float = hedef.get(k, 0.0)
		var c: float = w[k]
		if k in ["agiz_ac", "agiz_o", "agiz_e", "agiz_f", "agiz_m"]:
			# G33: çizelge pozu birlikte söylemeyle zaten yumuşak; m/b/p'nin tam kapanışı bir karede görünsün diye doğrudan
			c = h if _vizem else move_toward(c, h, dt / (ACILIS if h > c else KAPANIS))
		elif k == "goz_kirp":
			c = h
		else:
			c = move_toward(c, h, dt * 3.0)
		w[k] = c


func _kapi_acik() -> bool:
	if not kisi.is_visible_in_tree():
		return false
	var vp := kisi.get_viewport()
	var kam := vp.get_camera_3d() if vp else null
	if kam == null:
		return GameState.autotest     # başsız denetim: kamerasız sahnede de çalışır
	var bas: Vector3 = rig.head.global_position
	_kam_uzak = kam.global_position.distance_to(bas)
	if _kam_uzak > UZAK:
		return false
	return kam.is_position_in_frustum(bas)


func _sifirla() -> void:
	for m: ShaderMaterial in _uzak_malz:
		m.set_shader_parameter("agiz_x", Vector3.ZERO)
	for k in IFADE + EK_IFADE:
		w[k] = 0.0
	for i: int in _rest:
		skel.set_bone_pose_rotation(i, (_rest[i] as Transform3D).basis.get_rotation_quaternion())
		skel.set_bone_pose_position(i, (_rest[i] as Transform3D).origin)
	_sifir = true


## Bu karenin hedef ağırlıkları
func _hedefler(dt: float) -> Dictionary:
	var h := {}
	var konusan: bool = kisi.get("talking") == true
	var hud := _hud_bul(kisi)
	var satir: Dictionary = hud.simdiki if hud else {}
	# Portre kartı ikizi (DÜZELTME 9): konuşanın ikizi satırın sahibidir
	var ikiz := kisi.has_meta("portrait_double")
	var benim: bool = konusan and not satir.is_empty() and hud.line_open and ((is_instance_valid(satir.get("kisi")) \
			and satir["kisi"] == kisi) or (ikiz and str(kisi.get_meta("spk", "")) == str(satir.get("spk", ""))))
	# --- ağız (G33: vizem çizelgesi)
	var ag := Vector3.ZERO
	var ek := Vector2.ZERO
	_vizem = false
	son_kaynak = ""
	son_konum = -1.0
	if konusan:
		var r := _agiz_cizelge(satir, hud, benim)
		if not r.is_empty():
			ag = LipSync.poz(r[0], r[1])
			ek = LipSync.poz_ek(r[0], r[1])
			_vizem = true
			son_kaynak = r[2]
			son_konum = r[1]
		else:
			ag.x = _kipirti(dt)
			son_kaynak = "kipirti"
	elif kisi.get("chatting") == true:
		# G33e: sohbet eden figüran KONUŞUR gibi (görünür hece salınımı, sırayla susar; herkes aynı anda değil)
		var sh := _sohbet(dt)
		ag.x = sh.x
		ag.y = sh.y
		ag.z = sh.z
		son_kaynak = "sohbet"
	elif hud and hud.line_open and kisi.get("look_target") != null:
		ag.x = _kipirti(dt)
		son_kaynak = "kipirti"
	# G33d UZAK KAMERA: oyunun diyalog kamerası uzaklığında (≈ 2–4 m) ağız birkaç piksel: ünlü açıklığı uzaklıkla artar
	# (yakın plan ≤ UZAK_BAS m aynen; A zaten tam açık, cene_a sınırı aşılmaz)
	if _vizem and not sinirsiz:
		ag.x = minf(ag.x * (1.0 + UZAK_ARTI * clampf((_kam_uzak - UZAK_BAS) / UZAK_ARALIK, 0.0, 1.0)), 1.0)
	h["agiz_ac"] = ag.x * (1.0 if sinirsiz else cene_a) / maxf(konusma, 0.01)
	h["agiz_o"] = ag.y * kose_o
	h["agiz_e"] = ag.z * kose_e
	h["agiz_f"] = ek.x
	h["agiz_m"] = ek.y
	# --- ifade: satır tablosu > rig.mood > sahne kipi; en yakın-kişi yedeği konuşanda duygu yok
	var mood := ""
	var yedek: bool = konusan and not benim and not satir.is_empty()
	if not yedek:
		mood = str(rig.mood)
		if ikiz and benim:
			if not satir.has("mood"):
				var trt := TranslationServer.get_translation_object("tr")
				var an := str(satir.get("anahtar", ""))
				var src: String = trt.get_message(an) if trt else ""
				satir["mood"] = Rig.mood_of(str(satir.get("spk", "")), src if src != "" else TranslationServer.translate(an))
			mood = str(satir["mood"])
		if benim:
			var m2 := YuzDuygu.satir(str(satir.get("anahtar", "")))
			if m2 != "":
				mood = m2
	var d: Dictionary = DUYGU.get(mood, {})
	if mood == "" and not konusan:
		_sahne_t -= dt
		if _sahne_t <= 0.0:
			_sahne_t = 1.0
			_sahne = YuzDuygu.sahne_kipi(kisi)
		d = YuzDuygu.KIP.get(_sahne, {})
		# rahat sahnede ara ara gülümseme
		if _sahne == "rahat" and fmod(_t + float(kisi.get_instance_id() % 97), 9.0) < 2.5:
			d = {"gulumse": 0.35}
	for k in d:
		h[k] = maxf(float(h.get(k, 0.0)), float(d[k]))
	# --- dinleyici: konuşana bakan, satır başında 1/3 olasılık
	if not konusan and hud and hud.line_open and not satir.is_empty() and kisi.get("look_target") != null \
			and kisi.get("look_target") == satir.get("kisi"):
		var an := str(satir.get("anahtar", ""))
		if an != _satir:
			_satir = an
			_tepki = {}
			if _rng.randf() < 0.34:
				var dm := YuzDuygu.satir(an)
				if dm == "happy" or _rng.randf() < 0.4:
					_tepki = {"gulumse": 0.3}
				else:
					_tepki = {"kas_kalk": 0.35}
		for k in _tepki:
			h[k] = maxf(float(h.get(k, 0.0)), float(_tepki[k]))
	elif _satir != "" and (hud == null or not hud.line_open):
		_satir = ""
		_tepki = {}
	# --- boyalı ifade sınırı
	if boyali_agiz:
		h["gulumse"] = 0.0
		h["alay"] = minf(float(h.get("alay", 0.0)), 0.3)
		h["uzgun"] = minf(float(h.get("uzgun", 0.0)), 0.4)
		h["kas_cat"] = minf(float(h.get("kas_cat", 0.0)), 0.5)
	if boyali_kas:
		h["kas_cat"] = minf(float(h.get("kas_cat", 0.0)), 0.5)
		h["kas_kalk"] = minf(float(h.get("kas_kalk", 0.0)), 0.6)
	# --- G33d-2: konuşurken (vizem) ağız KÖŞESİ ifadeleri kısılır: skeptic/alay (tek köşe yukarı) ve gülümseme vizem
	# şekillerini bastırıp ağzı tek yana kaydırıyordu (Tolga 10a: "sabit sırıtma, Ü tek yana kayık"). Kaş ifadesi aynen.
	if _vizem:
		h["alay"] = float(h.get("alay", 0.0)) * KONUSMA_KOSE_IFADE
		h["gulumse"] = float(h.get("gulumse", 0.0)) * KONUSMA_KOSE_IFADE
		h["uzgun"] = float(h.get("uzgun", 0.0)) * 0.6
	# --- G33: gülümseme köşeyi zaten genişletir; geniş vizem üstüne binmez (köşe aşırı gerilip perde taşıyordu)
	h["agiz_e"] = float(h["agiz_e"]) * (1.0 - clampf(float(h.get("gulumse", 0.0)), 0.0, 1.0))
	# G33b: çene açıkken gülümseme köşesi model başına (cep köşeden sızmasın; tools/yuz/tasma_denetim.py vz_ACIK+gulumse)
	if h.has("gulumse"):
		h["gulumse"] = float(h["gulumse"]) * (1.0 - (1.0 - kose_g) * clampf(ag.x, 0.0, 1.0))
	# --- göz
	h["goz_kirp"] = _goz(dt, konusan)
	return h


## G33: konuşanın ağzını süren çizelge ve konumu: [çizelge, akış sn'si, kaynak] ya da [] (sürülecek ses yok).
## Satırın sahibi: Hud.simdiki'nin anahtarı; çalan ses o satırınsa GERÇEK oynatma konumu ("ses"), değilse satır saati
## × konuşma hızı ("saat": otomatik test, ses kapalı). Satır kapalıyken ayak üstü söz (bark) çalıyorsa konuşan o sesi
## söyler. Çizelgesi olmayan satırda metinden yedek ("metin").
func _agiz_cizelge(satir: Dictionary, hud, benim: bool) -> Array:
	if hud == null:
		return []
	var sd: Array = hud.ses_durum()
	var an := ""
	var konum := -1.0
	var kaynak := "ses"
	if benim:
		an = str(satir.get("anahtar", ""))
		if str(sd[0]) == an and float(sd[1]) >= 0.0:
			konum = float(sd[1])
		else:
			kaynak = "saat"
			konum = float(hud.satir_konum()) * GameState.voice_speed()
			if konum > float(satir.get("sure", 0.0)) * GameState.voice_speed() + 0.2:
				return []
	elif not hud.line_open and str(sd[0]) != "" and float(sd[1]) >= 0.0:
		an = str(sd[0])
		konum = float(sd[1])
	else:
		return []
	var c: Dictionary
	if benim:
		if not satir.has("vizem"):
			satir["vizem"] = _cizelge_bul(an, float(satir.get("sure", 1.0)) * GameState.voice_speed())
		c = satir["vizem"]
	else:
		c = _cizelge_bul(an, float(sd[2]))
	if c.is_empty():
		return []
	if str(c.get("kaynak", "")) == "metin":
		kaynak = "metin"
	return [c, konum, kaynak]


static func _cizelge_bul(an: String, sure: float) -> Dictionary:
	var c := LipSync.cizelge(an)
	if c.is_empty():
		c = LipSync.metin_cizelge(TranslationServer.translate(an), maxf(sure, 0.4))
	return c


## Sesi olmayan konuşan, dinleyen ve sohbet eden figüran: KIPIRTI_ARALIK'ta bir ≈ 1 sn'lik küçük, yavaş dudak kıpırtısı
func _kipirti(dt: float) -> float:
	_kip_t += dt
	if _kip_t > _kip_ara:
		_kip_t = 0.0
		_kip_ara = _rng.randf_range(KIPIRTI_ARALIK.x, KIPIRTI_ARALIK.y)
	if _kip_t > 1.1:
		return 0.0
	return KIPIRTI_CENE * sin(PI * _kip_t / 1.1) * (0.65 + 0.35 * sin(_kip_t * 6.0))


## G33e SOHBET (figüran): sohbet eden figürlerin çoğunda kıpırtı görünmüyordu (KIPIRTI_CENE 0,10, 4,5–9 sn'de bir).
## Konuşma öbeği (SOHBET_KONUS sn) ↔ dinleme arası (SOHBET_DINLE sn) sırayla; öbek içinde hece salınımı (4–6 hece/sn,
## çene SOHBET_CENE aralığında rastgele, arada ünsüz kapanması), ara sıra yuvarlak/geniş köşe. Başlangıç evresi kişiye
## göre rastgele: aynı gruptaki figüranlar aynı anda konuşmaz.
const SOHBET_KONUS := Vector2(1.6, 3.4)
const SOHBET_DINLE := Vector2(1.2, 3.0)
## G33f: kör inceleme "sürekli çok açık" (0,35–0,75): daha küçük ve değişken; hecelerin çoğu küçük (kare dağılım),
## arada neredeyse kapalı hece (ünsüz öbeği)
const SOHBET_CENE := Vector2(0.10, 0.55)
var _soh_t := -1.0
var _soh_konus := false
var _soh_sure := 0.0
var _hec_t := 0.0
var _hec_sure := 0.2
var _hec_hedef := Vector3.ZERO


func _sohbet(dt: float) -> Vector3:
	if _soh_t < 0.0:
		_soh_konus = _rng.randf() < 0.5
		_soh_sure = _rng.randf_range(0.2, 2.5)
		_soh_t = 0.0
	_soh_t += dt
	if _soh_t > _soh_sure:
		_soh_t = 0.0
		_soh_konus = not _soh_konus
		_soh_sure = _rng.randf_range(SOHBET_KONUS.x, SOHBET_KONUS.y) if _soh_konus else _rng.randf_range(SOHBET_DINLE.x, SOHBET_DINLE.y)
	if not _soh_konus:
		return Vector3.ZERO
	_hec_t += dt
	if _hec_t > _hec_sure:
		_hec_t = 0.0
		_hec_sure = _rng.randf_range(0.16, 0.26)
		var r := _rng.randf()
		var q := _rng.randf()
		var c := lerpf(SOHBET_CENE.x, SOHBET_CENE.y, q * q)
		if _rng.randf() < 0.18:
			c = 0.03
		_hec_hedef = Vector3(c, 0.7 if r < 0.2 else 0.0, 0.7 if r > 0.75 else 0.0)
	# hece: açılır, ortada tepe, sonda ünsüze kapanır (öbeğin başı/sonu yumuşak)
	var x := _hec_t / _hec_sure
	var zarf := sin(PI * clampf(x, 0.0, 1.0))
	var kenar := clampf(_soh_t / 0.25, 0.0, 1.0) * clampf((_soh_sure - _soh_t) / 0.25, 0.0, 1.0)
	return _hec_hedef * Vector3(zarf * kenar, 1.0, 1.0) * Vector3(1.0, zarf, zarf)


## 0.99.138 (Fable denetimi): kapalı kapak çevresinden açık, kirpiksiz düz bir yama; gözler boş/beyaz görünüyordu
## (gece daha kötü). Kapak rengi çevre teninden alınıp kirpik çizgisi gelene dek göz kırpma ve kapalı göz yok.
const KIRPMA := false
## Konuşmada ağız ağırlığının üst sınırı (modele göre). G33b: sınır modelin ölçülmüş cene_a'sıdır (A pozunda dudak arası
## yüz boyunun ≈ 0,078'i: insan ağzı kadar). Eski sabit 0,8 / Tolga–Giustiniani 0,5 (G33: × %60) ağzı görünmez yapıyordu.
static func agiz_sinir(model_ad: String) -> float:
	return float((Veri.M.get(model_ad, {}) as Dictionary).get("cene_a", 0.8))


## Ağız cebi köşeleri temiz olmayan modeller (Giustiniani: köşede sivri diş): diş bandı gizli (GDeri._etek_kur dissiz)
const AGIZ_DAR := ["giustiniani"]


static func agiz_dar(model_ad: String) -> bool:
	if g33c(model_ad):
		return false      # G33c: diş yayı köşeye değmez (köşede sivri diş yok)
	for on in AGIZ_DAR:
		if model_ad.begins_with(on):
			return true
	return false


func _goz(dt: float, konusan: bool) -> float:
	if not KIRPMA:
		return 0.0
	var akt := str(rig.activity)
	if akt in ["sleep", "doze", "dead"] or rig.head.has_node("DeadEyes"):
		return 1.0
	var k := 0.0
	if rig.eyes:
		var sy: float = rig.eyes.scale.y
		k = clampf((0.65 - sy) / 0.5, 0.0, 1.0)
		# kısık göz (mood: mutlu/kızgın göz açıklığı 0,7)
		k = maxf(k, clampf((1.0 - rig._m_eye) * 0.9, 0.0, 0.3))
	else:
		_ek_kirp -= dt
		if _ek_kirp <= 0.0:
			_ek_kirp = _rng.randf_range(2.0, 6.0)
			_kirp = 0.12
	if konusan:
		_ek_kirp -= dt
		if _ek_kirp <= 0.0:
			_ek_kirp = _rng.randf_range(1.6, 3.5)
			_kirp = 0.12
	if _kirp > 0.0:
		_kirp -= dt
		k = 1.0
	return k


## Ağırlıkları kemiklere yazar
func _uygula() -> void:
	var rot := {}
	var tr := {}
	for k in KEMIKLER:
		rot[k] = Quaternion.IDENTITY
		tr[k] = Vector3.ZERO
	# G31b (DÜZELTME 8): poz çene dönmeleri toplanır; toplam tam açık çene açısıyla sınırlı (G33: yalnız agiz_ac çenelidir)
	var jaw := 0.0
	for ifd in IFADE + EK_IFADE:
		var a: float = w[ifd]
		if a <= 0.001:
			continue
		# G31c (DÜZELTME 6): çene ağırlığı model başına konuşma çarpanıyla, toplam çene sınırından önce, 1'e kırpılarak.
		# G33: agiz_o / agiz_e yalnız köşe (çenesiz): ağırlık olduğu gibi
		if ifd == "agiz_ac":
			a = minf(a * konusma, 1.0 if sinirsiz else agiz_sinir(ad))
		var p: Dictionary = POZ[ifd]
		for kn in p:
			var v: Dictionary = p[kn]
			var hedefler: Array = [kn] if kn in KEMIKLER else [kn + "_R", kn + "_L"]
			for h: String in hedefler:
				var sag := h.ends_with("_R")
				if v.has("rz"):
					if h == "Jaw":
						jaw += float(v["rz"]) * cene / 0.30 * a
					else:
						rot[h] = Quaternion(Vector3(0, 0, 1), float(v["rz"]) * a) * rot[h]
				if v.has("t"):
					var t: Vector3 = v["t"] * ipd * a
					if ifd == "agiz_o":
						t.z *= yuvarlak_k
					if not sag:
						t.z = -t.z
					tr[h] += t
				if v.has("ic"):
					rot[h] = Quaternion(Vector3(1, 0, 0), (float(v["ic"]) if sag else -float(v["ic"])) * a) * rot[h]
				if v.has("kapa"):
					var ac: float = float(kapak[0 if sag else 1])
					rot[h] = Quaternion(Vector3(0, 0, 1), -ac * float(v["kapa"]) * a) * rot[h]
	rot["Jaw"] = Quaternion(Vector3(0, 0, 1), maxf(jaw, -cene)) * rot["Jaw"]
	# G33e: modelin dinlenme ağzı dokudaki eski gülümsemeyi izliyorsa köşe sürekli aşağı (U biçimi düzelir)
	var kd: Vector2 = KOSE_DUZELT.get(ad, Vector2.ZERO)
	if kd != Vector2.ZERO:
		tr["Agiz_R"] += Vector3(0.0, kd.x * ipd, 0.0)
		tr["Agiz_L"] += Vector3(0.0, kd.y * ipd, 0.0)
	for k in KEMIKLER:
		var i: int = _ki[k]
		var r0: Transform3D = _rest[i]
		# Model uzayındaki dönme/öteleme → kemik yereli (yüz kemiklerinin yönelimi Head'inkiyle aynı)
		var q: Quaternion = rot[k]
		var ql := Quaternion(_hinv * Basis(q) * _hinv.inverse())
		if k == "DudakAlt":
			# G33c: alt dudak ortası çene menteşesi çevresinde çeneyle döner, sonra kendi ötelemesi
			var qj := Quaternion(_hinv * Basis(rot["Jaw"] as Quaternion) * _hinv.inverse())
			var oj: Vector3 = (_rest[_ki["Jaw"]] as Transform3D).origin
			skel.set_bone_pose_rotation(i, r0.basis.get_rotation_quaternion() * qj)
			skel.set_bone_pose_position(i, oj + qj * (r0.origin - oj) + _hinv * (tr[k] as Vector3))
			continue
		skel.set_bone_pose_rotation(i, r0.basis.get_rotation_quaternion() * ql)
		skel.set_bone_pose_position(i, r0.origin + _hinv * (tr[k] as Vector3))
	if kisi.get("talking") == true:
		son_agiz[ad] = w["agiz_ac"]


## ---------------------------------------------------------------------------------------------------------------------
## G33 AĞIZ İÇİ (sahibi: "bıyığın altında kara bir leke açılıp kapanıyor"). tools/yuz/yuz.py'nin ağız içi cebi (COLOR_0
## alfası 254 kenar, 253 derin) dokunun koyu kırmızı bir noktasını (V 45–70) köşe rengiyle #3a1410'a çekiyordu: toon
## ışığında açıklık simsiyah okunuyordu. Ağ kurulurken (GDeri._etek_kur) cep köşelerinin dokusu en yakın DUDAK derisinin
## doku noktasına çekilir ve köşe rengi o dudak rengini koyu kırmızı-kahveye indirir: kenar (dudağın iç yüzü) koyu,
## derin daha koyu; alt sıra (çeneye bağlı: dil) daha açık ve pembe (dil ipucu). Diş bandı (252) değişmez: dudak
## arkasında durur, yalnız açıklık büyüdükçe görünür. Geometri değişmez (YUZTASMA etkilenmez).
## (2. tur, inceleme: bıyık gölgesinde "simsiyah hilal" — derin ve kenar bir kademe açıldı, hâlâ koyu kırmızı-kahve)
## G33b: cep artık TEK dudak doku noktasından (düz renk; köşe başına dudak noktası çizgi taşıyordu): renkler o noktanın
## çarpanı. Düz kırmızı "plastik" okunmasın diye koyu (derin cep en koyu, dil biraz açık)
const IC_KENAR_UST := Color(0.26, 0.12, 0.11)
const IC_DERIN_UST := Color(0.20, 0.09, 0.08)
const IC_KENAR_DIL := Color(0.40, 0.20, 0.19)
const IC_DERIN_DIL := Color(0.34, 0.16, 0.15)
## G33b DİŞ BANDI (Fatih: "gri düz çubuk"). yuz.py'nin bandı 9 sütun × 3 sıra düz bir şerit; köşe rengi yalnız yana doğru
## kararıyordu. Kirli beyaz; üst sıra dudak gölgesi, orta parlak, ALT sıra ağız içine yumuşak geçer (sert alt kenar yok);
## sütunlar dönüşümlü hafif koyu: dişler arası aralık (köşe rengi doğrusal karışır: yumuşak, ayrık dişler okunur).
## Doku noktası (yuz.py dis_uv: dokunun açık nötr noktası) değişmez; renk köşe rengiyle (doğrusal çarpan).
const DIS_RENK := Color(0.96, 0.93, 0.85)
const DIS_SIRA := [0.70, 1.25, 0.45]       # üst (dudak gölgesi), orta, alt (iç karanlığa yumuşak)
const DIS_ARALIK := 0.62                  # dişler arası sütun çarpanı
## G33b TURUNCU DUDAK KÖKÜ: Tripo yüzlerinin bir kısmında (İmparator, Giustiniani, …) dudaklar dinlenmede aralık ve dudak
## içi yüzeyin köşe normali GERİYE (başın içine) bakıyor. Karakter malzemesi gölge almaz (disable_receive_shadows) ve
## toon ışık: güneş/meşale konuşanın ARKASINDAYKEN (gün batımı 12b, meşale 26) bu yüzey tam ışık alıp yüzün geri kalanı
## gölgedeyken sert kenarlı parlak turuncu bir şerit olarak okunuyordu (doku değil: dokusu koyu dudak rengi; ölçü
## docs/_kanit_agiz33b/test/turuncu.txt). Ağız çevresindeki (cep yarıçapının 2 katı) deri köşelerinde öne bakan bileşen
## negatifse normal ön eksene göre yansıtılır: dudak içi çevresi gibi gölgelenir. Cep (253/254) ve diş (252) dokunulmaz.
const NORMAL_DUZELT := true
## öne çevrilen dudak iç yüzünün köşe rengi çarpanı (ağız boşluğu gibi koyu) ve dudak bandı (cep merkezine dikey uzaklık
## < 0,2 × 2·cep yarıçapı: bıyık altı ve sakal altı dışarıda)
const DUDAK_IC := 0.42
## ağ önbelleği anahtarına girer (renk kuralı değişince eski ağ diskten okunmasın)
const AGIZ_IC_SURUM := 10


## G33c ağız geometrisi (tools/yuz/agiz3.py: dudak rulosu, cep, diş yayı, dil; renk ve normal araçta kesin): oyun içi
## ağız içi boyaması (agiz_ic), dissiz diş gizleme ve normal çevirme yapılmaz
static func g33c(model_ad: String) -> bool:
	return bool((Veri.M.get(model_ad, {}) as Dictionary).get("g33c", false))


## ölçüm: son agiz_ic çağrısında öne çevrilen normal sayısı
static var son_normal_duzelt := 0


static func agiz_ic(arr: Array, bo: PackedInt32Array, we: PackedFloat32Array, bpv: int, jaw_b: int, model_ad := "") -> int:
	if g33c(model_ad):
		return 0
	if not (arr[Mesh.ARRAY_COLOR] is PackedColorArray) or not (arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
		return 0
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	if cl.size() != v.size() or uv.size() != v.size():
		return 0
	var cep := PackedInt32Array()
	var mrk := Vector3.ZERO
	for k in cl.size():
		var a := roundi(cl[k].a * 255.0)
		if a == 253 or a == 254:
			cep.append(k)
			mrk += v[k]
	if cep.is_empty():
		return 0
	mrk /= cep.size()
	var r := 0.0
	for k in cep:
		r = maxf(r, v[k].distance_to(mrk))
	r = maxf(r * 2.0, 0.001)
	# aday: cebin çevresindeki deri köşeleri (etiketsiz: alfa ≤ 200 ya da 255)
	var aday := PackedInt32Array()
	for k in v.size():
		var a := roundi(cl[k].a * 255.0)
		if (a <= 200 or a == 255) and v[k].distance_to(mrk) < r:
			aday.append(k)
	if aday.is_empty():
		return 0
	# dissiz modelde (GDeri._etek_kur) diş bandı derin cebin ORTALAMA doku noktasına çekilmiştir
	var uv_ic0 := Vector2.ZERO
	var n_ic := 0
	for k in cep:
		if roundi(cl[k].a * 255.0) == 253:
			uv_ic0 += uv[k]
			n_ic += 1
	uv_ic0 /= maxf(n_ic, 1)
	# G33b: TEK doku noktası (ağız ortasına en yakın dudak derisi). Köşe başına en yakın dudak noktası dudak dokusunun
	# çizgilerini cebe taşıyordu: büyük açılan ağızda iç "kırmızı çizgili parçalı" görünüyordu; iç düz koyu olmalı.
	var en := INF
	var sec := aday[0]
	for d in aday:
		var u := v[d].distance_squared_to(mrk)
		if u < en:
			en = u
			sec = d
	var uv_dudak := uv[sec]
	for k in cep:
		uv[k] = uv_dudak
		var jw := 0.0
		if jaw_b >= 0 and bpv > 0:
			for j in bpv:
				if bo[k * bpv + j] == jaw_b:
					jw += we[k * bpv + j]
		var kenar := roundi(cl[k].a * 255.0) == 254
		var t: Color
		if jw > 0.5:
			t = IC_KENAR_DIL if kenar else IC_DERIN_DIL
		else:
			t = IC_KENAR_UST if kenar else IC_DERIN_UST
		cl[k] = Color(t.r, t.g, t.b, cl[k].a)
	# --- G33b diş bandı (dissiz modelde bant cep dokusuna çekilmiş: dokunulmaz)
	var dis := PackedInt32Array()
	for k in cl.size():
		if roundi(cl[k].a * 255.0) == 252:
			dis.append(k)
	if not dis.is_empty() and uv[dis[0]].distance_to(uv_ic0) > 1e-5:
		var zs := {}
		var ys := {}
		for k in dis:
			zs[snappedf(v[k].z, 1e-5)] = true
			ys[snappedf(v[k].y, 1e-5)] = true
		var zl: Array = zs.keys()
		zl.sort()
		var zc: float = 0.5 * (float(zl[0]) + float(zl[-1]))
		var zr: float = maxf(0.5 * (float(zl[-1]) - float(zl[0])), 1e-6)
		for k in dis:
			# sıra: sütun içindeki yüksekliğe göre (üst, orta, alt); sütun: yan konum
			var ust := 0
			var alt := 0
			for d in dis:
				if absf(v[d].z - v[k].z) < 1e-5:
					if v[d].y > v[k].y + 1e-6:
						ust += 1
					elif v[d].y < v[k].y - 1e-6:
						alt += 1
			var sira := 0 if ust == 0 else (2 if alt == 0 else 1)
			var si := zl.find(snappedf(v[k].z, 1e-5))
			var u := absf(v[k].z - zc) / zr
			var f: float = float(DIS_SIRA[sira]) * (1.0 - 0.45 * u * u) * (DIS_ARALIK if si % 2 == 1 else 1.0)
			# uçlar (ağız köşesi) ağız içi karanlığına karışır: köşede gri üçgen / kopuk diş parçası okunmasın (tur 1)
			var renk := (DIS_RENK * f).lerp(IC_DERIN_UST, smoothstep(0.5, 0.95, u))
			cl[k] = Color(renk.r, renk.g, renk.b, cl[k].a)
	# --- G33b turuncu dudak kökü: ağız çevresinde geriye bakan deri normali öne yansıtılır
	if NORMAL_DUZELT and arr[Mesh.ARRAY_NORMAL] is PackedVector3Array:
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		if nr.size() == v.size():
			var say := 0
			for d in aday:
				if nr[d].x < 0.0 and v[d].x > mrk.x - r * 0.5 and absf(v[d].y - mrk.y) < r * 0.2:
					nr[d] = Vector3(-nr[d].x, nr[d].y, nr[d].z)
					# dudak İÇ yüzü: öne çevrilince ön ışıkta aydınlanıp dudak dokusunu (çizgili kırmızı) gösteriyordu;
					# ağız boşluğu gibi koyu (cep kenarı tonuna yakın)
					cl[d] = Color(cl[d].r * DUDAK_IC, cl[d].g * DUDAK_IC * 0.85, cl[d].b * DUDAK_IC * 0.85, cl[d].a)
					say += 1
			arr[Mesh.ARRAY_NORMAL] = nr
			son_normal_duzelt = say
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_TEX_UV] = uv
	return cep.size()


## ---------------------------------------------------------------------------------------------------------------------
## G33e UZAK KAMERA KONTRASTI (malzeme): oyunun diyalog kamerasında (yüz 30–40 piksel) ağız açıklığı tam olsa da dudak ve
## ağız içi tenle aynı parlaklıkta kalıp okunmuyordu (kör inceleme 2–3). Yüzlü modelin malzemesi (BaseMaterial3D: toon)
## kendi ürettiği gölgelendirici koduyla ShaderMaterial'a çevrilir ve fragment'a yalnız UZAKLIKLA artan bir terim eklenir:
## ağız içi (COLOR_0 alfa 253/254) koyulaşır, dişler (252) biraz açılır, dudak (ağız çevresi elipsi; kişi başına her kare
## ağız kemiklerinden) koyulaşıp kızıllaşır. Yakın planda (≤ UZAK_KONT_BAS m) terim 0: yakın kare aynen. Kod üretilemezse
## (başsız sürücü) malzeme değişmez.
const UZAK_KONT_BAS := 1.3
const UZAK_KONT_SON := 3.2
const UZAK_IC_K := 0.42         # ağız içi çarpanı (tam uzaklıkta)
const UZAK_DIS_K := 1.25        # diş
const UZAK_DUDAK_K := Vector3(0.62, 0.50, 0.48)   # dudak (tam uzaklıkta, elips ortasında)
const UZAK_KONT := true
## G33f: ağız içi / diş en az aydınlığı (albedo × pay, ışıma): ışık yönünden bağımsız
const IC_ISIK := 0.15
const DIS_ISIK := 0.10
static var _uzak_sh := {}       # taban kodu → Shader

const _UZAK_KOD := """shader_type spatial;
// G33e: GDeri yüzlü model malzemesi (g_deri.gd _malzeme BaseMaterial3D ayarlarının aynısı: toon yayınık/parıltı, köşe
// rengi albedo, çift yüz, gölge almaz, kenar ışığı, gece dolgu ışığı UV2 çarpımı) + uzak kamera ağız kontrastı
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_toon, specular_toon, shadows_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float specular = 0.2;
uniform float metallic = 0.0;
uniform float roughness = 0.9;
uniform float rim = 0.12;
uniform float rim_tint = 0.5;
uniform vec4 emission : source_color = vec4(1.0);
uniform float emission_energy = 0.0;
uniform sampler2D texture_emission : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform bool emission_uv2 = false;
uniform vec3 agiz_m = vec3(0.0);
uniform vec3 agiz_x = vec3(0.0);
uniform vec3 agiz_y = vec3(0.0);
uniform float agiz_uzak_bas = 1.3;
uniform float agiz_uzak_son = 3.2;
uniform float agiz_ic_k = 0.42;
uniform float agiz_dis_k = 1.25;
uniform vec3 agiz_dudak_k = vec3(0.7, 0.52, 0.5);
uniform float agiz_ic_isik = 0.0;
uniform float agiz_dis_isik = 0.0;

void fragment() {
	vec4 albedo_tex = texture(texture_albedo, UV);
	albedo_tex *= COLOR;
	ALBEDO = albedo.rgb * albedo_tex.rgb;
	METALLIC = metallic;
	SPECULAR = specular;
	ROUGHNESS = roughness;
	RIM = rim;
	RIM_TINT = rim_tint;
	if (emission_energy > 0.0) {
		vec3 emission_tex = texture(texture_emission, emission_uv2 ? UV2 : UV).rgb;
		EMISSION = (emission.rgb * emission_tex) * emission_energy;
	}
	// G33f: ağız içi ve dişler ışık yönünden bağımsız en az bir aydınlık alır (toon ışıkta ışık yandan/arkadan gelince iç
	// "düz siyah delik", önden gelince parlak: Theodoros 23 / İmparator 12b poz karesi); albedonun payı kadar ışıma
	float g33f_a = COLOR.a * 255.0;
	float g33f_ic = smoothstep(252.6, 252.9, g33f_a) * (1.0 - smoothstep(254.6, 254.9, g33f_a));
	float g33f_dis = smoothstep(251.6, 251.9, g33f_a) * (1.0 - smoothstep(252.1, 252.4, g33f_a));
	EMISSION += ALBEDO * (agiz_ic_isik * g33f_ic + agiz_dis_isik * g33f_dis);
	float g33e_f = smoothstep(agiz_uzak_bas, agiz_uzak_son, length(VERTEX));
	if (g33e_f > 0.0) {
		float g33e_a = COLOR.a * 255.0;
		float g33e_ic = smoothstep(252.6, 252.9, g33e_a) * (1.0 - smoothstep(254.6, 254.9, g33e_a));
		float g33e_dis = smoothstep(251.6, 251.9, g33e_a) * (1.0 - smoothstep(252.1, 252.4, g33e_a));
		vec3 g33e_p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - agiz_m;
		float g33e_xx = max(dot(agiz_x, agiz_x), 1e-12);
		float g33e_yy = max(dot(agiz_y, agiz_y), 1e-12);
		vec2 g33e_uv = vec2(dot(g33e_p, agiz_x) / g33e_xx, dot(g33e_p, agiz_y) / g33e_yy);
		float g33e_d = (1.0 - smoothstep(0.65, 1.0, length(g33e_uv))) * step(1e-9, dot(agiz_x, agiz_x)) * (1.0 - g33e_ic - g33e_dis);
		ALBEDO *= mix(vec3(1.0), vec3(agiz_ic_k), g33e_f * g33e_ic);
		ALBEDO *= mix(1.0, agiz_dis_k, g33e_f * g33e_dis);
		ALBEDO *= mix(vec3(1.0), agiz_dudak_k, g33e_f * clamp(g33e_d, 0.0, 1.0));
	}
}
"""


## Yüzlü modelin malzemesinin uzak kontrastlı eşi (ShaderMaterial; BaseMaterial3D'nin g_deri.gd'de kurulan ayarları
## aktarılır). Desteklenmeyen ayar (saydamlık, normal doku, UV ölçeği...) varsa kaynak aynen kalır.
static func uzak_malz(mm: Material) -> Material:
	if not UZAK_KONT or not (mm is BaseMaterial3D):
		return mm
	var bm := mm as BaseMaterial3D
	if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.normal_enabled or bm.uv1_scale != Vector3.ONE \
			or bm.uv1_offset != Vector3.ZERO or bm.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS \
			or bm.vertex_color_is_srgb or bm.albedo_texture == null or bm.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL \
			or bm.heightmap_enabled or bm.ao_enabled or bm.detail_enabled or bm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
		return mm
	if bm.emission_enabled and bm.emission_operator != BaseMaterial3D.EMISSION_OP_MULTIPLY:
		return mm
	var sh: Shader = _uzak_sh.get("kod")
	if sh == null:
		sh = Shader.new()
		sh.code = _UZAK_KOD
		_uzak_sh["kod"] = sh
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("albedo", bm.albedo_color)
	sm.set_shader_parameter("texture_albedo", bm.albedo_texture)
	sm.set_shader_parameter("specular", bm.metallic_specular)
	sm.set_shader_parameter("metallic", bm.metallic)
	sm.set_shader_parameter("roughness", bm.roughness)
	sm.set_shader_parameter("rim", bm.rim if bm.rim_enabled else 0.0)
	sm.set_shader_parameter("rim_tint", bm.rim_tint)
	if bm.emission_enabled:
		sm.set_shader_parameter("emission", bm.emission)
		sm.set_shader_parameter("emission_energy", bm.emission_energy_multiplier)
		sm.set_shader_parameter("texture_emission", bm.emission_texture)
		sm.set_shader_parameter("emission_uv2", bm.emission_on_uv2)
	sm.set_shader_parameter("agiz_uzak_bas", UZAK_KONT_BAS)
	sm.set_shader_parameter("agiz_uzak_son", UZAK_KONT_SON)
	sm.set_shader_parameter("agiz_ic_k", UZAK_IC_K)
	sm.set_shader_parameter("agiz_dis_k", UZAK_DIS_K)
	sm.set_shader_parameter("agiz_dudak_k", UZAK_DUDAK_K)
	sm.set_shader_parameter("agiz_ic_isik", IC_ISIK)
	sm.set_shader_parameter("agiz_dis_isik", DIS_ISIK)
	sm.next_pass = bm.next_pass
	sm.render_priority = bm.render_priority
	return sm


var _uzak_malz: Array = []      # bu kişinin uzak kontrastlı malzemeleri (kişiye özel kopya)


## GDeri._malzeme: kişiye özel kopya (agiz_* her kare bu kişinin ağzından)
static func uzak_kisi(m: Material) -> Material:
	if m is ShaderMaterial and (m as ShaderMaterial).shader in _uzak_sh.values():
		return (m as ShaderMaterial).duplicate()
	return m


## ağız elipsini malzemelere yazar (kapı açıkken her kare)
func _uzak_yaz() -> void:
	if _uzak_malz.is_empty():
		if _uzak_ara:
			return
		_uzak_ara = true
		for n in g.model.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(i)
				if m is ShaderMaterial and (m as ShaderMaterial).shader in _uzak_sh.values():
					_uzak_malz.append(m)
		if _uzak_malz.is_empty():
			return
	var gt := skel.global_transform
	var pr: Vector3 = gt * skel.get_bone_global_pose(_ki["Agiz_R"]).origin
	var pl: Vector3 = gt * skel.get_bone_global_pose(_ki["Agiz_L"]).origin
	var pu: Vector3 = gt * skel.get_bone_global_pose(_ki["DudakUst"]).origin
	var pa: Vector3 = gt * skel.get_bone_global_pose(_ki["DudakAlt"]).origin
	var orta := 0.25 * (pr + pl + pu + pa)
	var x := 0.5 * (pr - pl) * 1.15
	var dik := (pu - pa)
	var yuk := gt.basis * (_hinv.inverse() * Vector3.UP)
	var olc := gt.basis.get_scale().x
	var ry := 0.5 * dik.length() + 0.11 * ipd * olc
	var y := yuk.normalized() * ry
	for m: ShaderMaterial in _uzak_malz:
		m.set_shader_parameter("agiz_m", orta)
		m.set_shader_parameter("agiz_x", x)
		m.set_shader_parameter("agiz_y", y)


var _uzak_ara := false

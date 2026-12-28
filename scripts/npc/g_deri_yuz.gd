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

const Evre := preload("res://scripts/veri/evre.gd")
const Isik := preload("res://scripts/npc/kisi_isik.gd")
const Veri := preload("res://scripts/npc/g_deri_yuz_veri.gd")
const YuzDuygu := preload("res://scripts/npc/yuz_duygu.gd")
## G35: kodla modellenmiş ağız (GLB'de "Agiz35" düğümü olan modeller: karışım şekilleri + çene)
const Yama := preload("res://scripts/npc/g_deri_yuz_yama.gd")
const Yol := preload("res://scripts/npc/g_deri_yuz_yol.gd")

## G33c: DudakUst / DudakAlt (üst ve alt dudak ortası; dudak halkası). DudakAlt çeneyle döner (_uygula).
const KEMIKLER := ["Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L", "DudakUst", "DudakAlt"]
const IFADE := ["agiz_ac", "agiz_o", "agiz_e", "gulumse", "uzgun", "kas_kalk", "kas_cat", "goz_kirp", "alay"]
## G33c dudak halkası pozları (IFADE dışında; LipSync.poz_ek sürer): F/V alt dudak üst dişlere, m/b/p dudaklar basık
const EK_IFADE := ["agiz_f", "agiz_m"]
const TUM_IFADE := IFADE + EK_IFADE      # HIZ 44: birleşik liste her karede üç kez kuruluyordu
const AGIZ_IFADE := ["agiz_ac", "agiz_o", "agiz_e", "agiz_f", "agiz_m"]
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
	# G33g tur 3 (kör inceleme: O/U "kırmızı çerçeveli küçük delik", "sola kayık", "anahtar deliği"): köşe içe 0,36 → 0,26.
	# G33h tur 3 (kör inceleme tur 2: Tolga/Giustiniani/Nihat "Ü/O açıklığı sola kayık, tek yana çekilmiş", "D biçimi"; ölçü
	# r3/poz tol_a0 ↔ tol_a25, YUVARLAK_U: önden (0°) açıklık bakışık badem, 14°'de dudak ortası kemikleri köşe ortasından
	# 9 px (köşe yarı genişliğinin %42'si) yana kayık): yüz eğrisinde köşeler dudak ortasının ≈ 0,3 ipd gerisinde; O/U'da köşe
	# içe gelince halka derin bir huni olur (derinlik/yarı genişlik ≈ 1,5), eğik bakışta yakın köşe sivri kuyruk, uzak yan
	# dudak lobu. Köşeyi O/U'da daha çok öne almak (0,16 → 0,20 / 0,24 / 0,28 ipd) denendi: halka biraz düzleşiyor ama
	# O/U YUZTASMA tolga_kaftan 1 → 4 / 8 / 13, fatih 8 → 9 (r3/araclar/tasma_ou.py): geri alındı. Gölgelendiricide köşe
	# kuyruğunu dudak içi rengiyle doldurmak da denendi (r3/poz t2): uzak yanda kırmızı leke, geri alındı. Bu tur O/U'da
	# eğik bakış için iç rengin YAN DERİNLİĞİ (uzak yanağın iç duvarı karanlık) kalır.
	# yuvarlak_k (ağız yarı genişliği / 0,40 ipd) ile 0,36 köşe kemiğini O'da yarı genişliğin %72'si, tam ağırlıkta %90'ı
	# kadar içe çekiyordu (insan O'sunda ağız ≈ %35–45 daralır): ağız ıslık gibi büzülüyor, yanağa uzanan kesik üçgenleri
	# katlanıp 14°'lik yakın kamerada açıklığın bir yanını dümdüz kesiyordu. 0,26: O'da %52, U'da %55.
	# agizR: "Agiz" ötelemesi (0,16 öne, −0,26 içe) artık yalnız VARSAYILAN; model başına g_deri_yuz_veri.gd kose_on / kose_ic
	# (tools/yuz/olcu.json; tests/_agizR/kose_ou.py: O/U YUZTASMA'yı artırmayan en büyük öne ≤ 0,40, içe −0,18…−0,26 içinde
	# O/U ±14° açıklık asimetrisi D en küçük) _uygula'da bunun yerine geçer (tools/yuz/sayfa.py poz_karisim ile aynı).
	"agiz_o": {"Agiz": {"t": Vector3(0.16, 0.0, -0.26)}, "DudakUst": {"t": Vector3(0.17, 0.09, 0.0)}, "DudakAlt": {"t": Vector3(0.17, -0.035, 0.0)}},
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
var _bas_i := -1         # Head kemiği
var _yama: MeshInstance3D = null            # G35: ağız yaması (yoksa null: eski ağız)
var _yama_h := PackedFloat32Array()         # hedef şekil ağırlıkları
static var SAKIN_AGIZ := not OS.has_environment("AGIZ_SAKIN0")
var _kare_ort := 0.0167                    # son karelerin ortalama süresi (ağız penceresi buna göre genişler)
var _yama_ar: Array = []                     # şekil başına dudak aralığı (Yama.Veri.ARALIK)
var _yama_cene: Array = Yama.Veri.CENE       # şekil başına çene payı (Yama.cene_tablo)
var _yama_w := PackedFloat32Array()         # şimdiki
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
## KAŞ VURGUSU ve DİNLEYEN YÜZÜ (YUZ_VURGU0=1: eskisi)
static var VURGU := not OS.has_environment("YUZ_VURGU0")
const VUR_KAS := 0.25
const VUR_INIS := 0.2
var _vur := 0.0
var _tep_t := 0.0
var _tep_sur := 0.0
var _kon_satir := ""      # konuşurken kırpılan son satır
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
## Ağız kesimi panoda bozuk çıkan model (g_deri_yuz_veri.gd kis): düzelene dek konuşma açıklığı bu payla kısılır. YUZ_KIS0=1 kapatır
var agiz_kis := 1.0
static var KIS := not OS.has_environment("YUZ_KIS0")
var v_dudak: Array = []          # kapalı dudağın rengi (doğrusal r, g, b)
## G33b: açık ağızda gülümseme köşesi (perde taşan modelde < 1; tools/agiz/kose_sinir.py)
var kose_g := 1.0
## G33b: O/U köşe içe öteleme çarpanı (ağız yarı genişliği / 0,40 ipd; g_deri_yuz_veri.gd yuvarlak_k)
var yuvarlak_k := 1.0
## agizR: O/U köşe öne / içe ötelemesi (ipd; g_deri_yuz_veri.gd kose_on / kose_ic, yoksa POZ agiz_o "Agiz" değeri)
var kose_on := 0.16
var kose_ic := -0.26
var son_konum := -1.0
## G33h: dudak ortası kemiklerinin dinlenmede kesikten uzaklığı (iskelet birimi) ve ham ipd (genliksiz)
var _kes_ust := 0.0
var _kes_alt := 0.0
var _ipd0 := 0.03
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
	# G35: yamalı modelde tam çene açısı yamanınki (modelsiz başsız denetimde de: oyundaki açıyı ölçsün). Model yenilenip yamasız
	# kaldıysa eski yamanın açısı geçmez: Fatih'in çenesi iki kat düşüyor, ağzın içi gri bir oyuk görünüyordu (28 Aralık)
	var yamasiz: bool = gd.get("model") is Node and Yama.dugum(gd.get("model")) == null
	cene = float(v.get("cene", 0.30)) if yamasiz else float(Yama.Veri.ACI.get(ad, v.get("cene", 0.30)))
	konusma = float(v.get("konusma", 1.0))
	kose_o = float(v.get("kose_o", 1.0))
	kose_e = float(v.get("kose_e", 1.0))
	cene_a = float(v.get("cene_a", 0.8))
	agiz_kis = float(v.get("kis", 1.0)) if KIS else 1.0
	v_dudak = v.get("dudak", [])
	kose_g = float(v.get("kose_g", 1.0))
	yuvarlak_k = float(v.get("yuvarlak_k", 1.0))
	var ko: Vector3 = POZ["agiz_o"]["Agiz"]["t"]
	kose_on = float(v.get("kose_on", ko.x))
	kose_ic = float(v.get("kose_ic", ko.z))
	var by := str(v.get("boyali", ""))
	boyali_agiz = "sırıtma" in by or "gülümseme" in by
	boyali_kas = "kaş" in by
	var hi := skel.find_bone("Head")
	_bas_i = hi
	_hinv = skel.get_bone_global_rest(hi).basis.orthonormalized().inverse()
	# G33h: dinlenmede dudak ortası kemiklerinin kesik çizgisine (köşe kemiklerinin ortası) dikey uzaklığı (iskelet birimi)
	var up0 := _hinv.inverse() * Vector3.UP
	var c0 := 0.5 * (skel.get_bone_global_rest(_ki["Agiz_R"]).origin + skel.get_bone_global_rest(_ki["Agiz_L"]).origin)
	_kes_ust = maxf((skel.get_bone_global_rest(_ki["DudakUst"]).origin - c0).dot(up0), 0.0)
	_kes_alt = maxf((c0 - skel.get_bone_global_rest(_ki["DudakAlt"]).origin).dot(up0), 0.0)
	_ipd0 = float(v.get("ipd", 0.03))
	for k in TUM_IFADE:
		w[k] = 0.0
	var mdl = gd.get("model")          # denetim sahteleri (tests/_yuz31) modelsiz kurar: eski yol
	_yama = Yama.dugum(mdl) if mdl is Node else null
	if _yama:
		# büzülen dudağın kendi gölgesi yanağa lekeli düşüyordu (yeni ışıkta kişiler gölge alır); burnun gölgesi yamaya düşer
		_yama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_yama_w.resize(Yama.Veri.SIRA.size())
		_yama_h.resize(_yama_w.size())
		_yama_ar = Yama.Veri.ARALIK.get(ad, Yama.Veri.ARALIK["hikmet"])
		_yama_cene = Yama.cene_tablo(ad)
		_yama.set_meta("ic_m", Yama.Veri.IC_M.get(ad, {}))
	_rng.seed = hash(Evre.no(kisi))
	_ek_kirp = _rng.randf_range(1.0, 3.0)
	if Kirpma.var_mi(ad) and gd.get("model") is Node:
		kirp = Kirpma.new()
		kirp.kur(self)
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
	# Konuşanda ve yamalı yüzde her kare (_kapi_acik uzaklığı da ölçer): uzaklık payı 0,2 sn'lik basamakla atlamasın, kamera
	# kesince eski kalmasın (susan yamalı yüz de kareye girince dudak payı 0,2 sn sonra atlamasın). Kapanış yine 0,2 sn bekler
	# (kare kenarındaki yüzde ağız açılıp kapanmasın)
	if _kapi_t <= 0.0 or _yama != null or kisi.get("talking") == true:
		var acik := _kapi_acik()
		if acik or _kapi_t <= 0.0:
			_kapi_t = 0.2
			_kapi = acik
	if not _kapi:
		if not _sifir:
			_sifirla()
		return
	_t += dt
	guncellenen += 1
	_karistir(_hedefler(dt), dt)
	if kirp:
		kirp.adim(dt, _kam_uzak)
	# Ağırlıklar son yazımdan beri değişmediyse kemikler zaten doğru (iskelet kirlenmez, yeniden hesaplanmaz)
	var imza := 0.0
	var k := 1.0
	for x in TUM_IFADE:
		imza += float(w[x]) * k
		k *= 1.731
	if _yama:
		imza += _yama_adim(dt)
	if absf(imza - _son_imza) > 1e-4 or _sifir:
		_son_imza = imza
		_uygula()
	_sifir = false
	if UZAK_KONT:
		_uzak_yaz()


## Ağırlıklar hedefe: ağız hızlı açılır, KAPANIS sürede kapanır; göz anında; ifade yumuşak
func _karistir(hedef: Dictionary, dt: float) -> void:
	for k in TUM_IFADE:
		var h: float = hedef.get(k, 0.0)
		var c: float = w[k]
		if k in AGIZ_IFADE:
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
	if _kam_uzak <= UZAK and kam.is_position_in_frustum(bas):
		return true
	if not kartta():
		return false
	_kam_uzak = KART_UZ
	return true


## Konuşma kartının (LivePortrait) ana kameradaki piksel ölçeği eşi (m): 1,32 m, 24°, 224 piksel
const KART_UZ := 1.9


## Konuşma kartı şu an bu kişiyi mi çekiyor: ana kameranın arkasındaki ya da uzağındaki konuşan kartta yakından görünür
func kartta() -> bool:
	if not var_mi:
		return false            # yüzü kurulmamış (GDERI_YUZ0 + YUZ_OLC) ya da silinmiş kişi
	var hud := _hud_bul(kisi)
	return hud != null and hud._live != null and is_instance_valid(hud._live.target) and hud._live.target == kisi


func _sifirla() -> void:
	for m: ShaderMaterial in _uzak_malz:
		m.set_shader_parameter("agiz_x", Vector3.ZERO)
		m.set_shader_parameter("agiz_n", Vector3.ZERO)
	for k in TUM_IFADE:
		w[k] = 0.0
	if _yama and is_instance_valid(_yama):
		_yama_w.fill(0.0)
		_yama_h.fill(0.0)
		Yama.yaz(_yama, _yama_w)
	for i: int in _rest:
		skel.set_bone_pose_rotation(i, (_rest[i] as Transform3D).basis.get_rotation_quaternion())
		skel.set_bone_pose_position(i, (_rest[i] as Transform3D).origin)
	if kirp:
		kirp.sifirla()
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
			var kn := _konum_suz(str(r[3]), float(r[1]), dt)
			ag = LipSync.poz(r[0], kn)
			ek = LipSync.poz_ek(r[0], kn)
			# 25 Aralık (sahibi: "baloncuklarda karakterler çok titriyor"): ağız saniyede 6-7 kez tam açılıp kapanıyordu; 25-30
			# karede bir açılış 2-3 kareye düşüyor, titreme okunuyordu. Poz sesin iki yanındaki anlarla karışır (gecikmesiz);
			# kare hızı düştükçe pencere genişler. m/b/p'de pencere yarıya iner: dudak yine kapanır. AGIZ_SAKIN0=1: eski
			_kare_ort = lerpf(_kare_ort, clampf(dt, 0.004, 0.1), 0.08)
			var pn := 0.0
			if SAKIN_AGIZ and not sinirsiz:
				pn = clampf(0.030 + (_kare_ort - 0.0167) * 1.0, 0.026, 0.060) * (1.0 - 0.5 * clampf(ek.y, 0.0, 1.0))
				ag = ag * 0.5 + (LipSync.poz(r[0], maxf(kn - pn, 0.0)) + LipSync.poz(r[0], kn + pn)) * 0.25
				ek = ek * 0.5 + (LipSync.poz_ek(r[0], maxf(kn - pn, 0.0)) + LipSync.poz_ek(r[0], kn + pn)) * 0.25
			if _yama:
				if not (r[0] as Dictionary).has("harf"):         # ş/s ve y ayrımı için metin bir kez hizalanır
					LipSync.harf_ayir(r[0], TranslationServer.translate(str(r[3])))
				var uz := _yama_uz()
				_yama_h = Yol.agirlik(r[0], _yama_ar, kn, uz)
				if pn > 0.0:
					var y1 := Yol.agirlik(r[0], _yama_ar, maxf(kn - pn, 0.0), uz)
					var y2 := Yol.agirlik(r[0], _yama_ar, kn + pn, uz)
					for i in _yama_h.size():
						_yama_h[i] = _yama_h[i] * 0.5 + (y1[i] + y2[i]) * 0.25
			_vizem = true
			son_kaynak = r[2]
			son_konum = kn
		else:
			_kz_an = ""
			ag = _kipirti(dt)      # yalnız çenesi alınınca üç türden ikisi (büzme, germe) boş geçiyordu
			son_kaynak = "kipirti"
	elif kisi.get("chatting") == true:
		# G33e: sohbet eden figüran KONUŞUR gibi (görünür hece salınımı, sırayla susar; herkes aynı anda değil)
		var sh := _sohbet(dt)
		ag.x = sh.x
		ag.y = sh.y
		ag.z = sh.z
		son_kaynak = "sohbet"
	elif hud and hud.line_open and kisi.get("look_target") != null:
		ag = _kipirti(dt)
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
	if _yama:
		if not _vizem:
			_yama_h = Yama.agirlik_basit(ag)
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
		if _sahne == "rahat" and fmod(_t + float(Evre.no(kisi) % 97), 9.0) < 2.5:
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
			if _rng.randf() < (0.6 if VURGU else 0.34):
				var dm := YuzDuygu.satir(an)
				if dm == "happy" or _rng.randf() < 0.4:
					_tepki = {"gulumse": 0.3}
				else:
					_tepki = {"kas_kalk": 0.35}
			# Dinleyenler aynı anda değil, sözü duyduktan sonra ve kısa süre tepki verir; duyarken gözünü kırpar
			_tep_t = -_rng.randf_range(0.2, 0.7) if VURGU else 0.0
			_tep_sur = _rng.randf_range(1.6, 3.2) if VURGU else 1e9
			if kirp and _rng.randf() < 0.5:
				kirp.iste(_rng.randf_range(0.2, 0.7))
		_tep_t += dt
		if _tep_t >= 0.0 and _tep_t < _tep_sur:
			for k in _tepki:
				h[k] = maxf(float(h.get(k, 0.0)), float(_tepki[k]))
	elif _satir != "" and (hud == null or not hud.line_open):
		_satir = ""
		_tepki = {}
	# --- söz vurgusu (rig.vurgu, konus_govde.gd): vurgulu hecede kaş kalkar, 0,2 sn'de iner; öfkelide çatılır
	if VURGU:
		_vur = 1.0 if konusan and rig.vurgu > 0.5 else move_toward(_vur, 0.0, dt / VUR_INIS)
		if _vur > 0.0:
			var kv := "kas_cat" if float(h.get("kas_cat", 0.0)) > 0.3 else "kas_kalk"
			h[kv] = minf(float(h.get(kv, 0.0)) + VUR_KAS * _vur, 1.0)
	# --- söz başında ve cümle sonunda göz kırpılır
	if kirp:
		var ks := str(satir.get("anahtar", "")) if benim else ""
		if ks != _kon_satir:
			kirp.iste(0.05 if ks != "" else 0.12)
			_kon_satir = ks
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
	return [c, konum, kaynak, an]


## G33g tur 3 OYNATMA SAATİ (kör inceleme, iki inceleyici, birçok şerit: "zaman damgaları sırasız (0.61 → 0.57, 0.81 →
## 0.77)", "O dört kare aynı pozda kalıyor", "0.79 s iki kez", "son dört kare aynı kapalı pozda"). Ölçü (r2 çekim CSV'leri,
## konum − kare saati): Hud.ses_durum'un konumu (oynatma konumu + karıştırıcıdan beri geçen DUVAR saati) kareden kareye
## 0 … +0,24 sn oynuyor (ortanca +0,03, p90 +0,09–0,11): ağız ileri-geri sıçrıyor, ünlü atlanıyor ya da kareler donuyor.
## Gürültü tek yönlü (karıştırıcıdan beri geçen süre ≥ 0): yüz kendi saatini kare süresi × konuşma hızıyla ilerletir, ham
## konumun ALT ZARFINI izler (ham geride: en çok KONUM_GERI payı yavaşlar; ham ileride: farkın KONUM_ILERI_K'sı, en çok
## KONUM_ILERI payı hızlanır); geri gitmez. Satır değişir ya da fark KONUM_SICRA'yı aşarsa (atlama, duraklatma) ham konuma
## oturur. Oyunda (gerçek zaman) gürültü bir karıştırma arabelleği kadar (≈ 10–20 ms); yüz ham konumun ≈ 10 ms gerisinde kalır.
## agizR tur 2 (r1 ölçüsü, araclar/konum_sapma.py: 12b D12B_K_COUNT2 çekiminde ilk 10 karede ham konum +0,2…+0,6 sn ileri,
## süzülmüş konum KONUM_SICRA'yı aşınca ileri oturup sonra GERİ dönüyordu: CSV geri 7–15 kare): ham konum İLERİDE ise
## yalnız KONUM_ILERI_KARE kare üst üste KONUM_SICRA'dan ileride kalırsa ya da KONUM_SICRA_BUYUK'ten ileriyse oturur;
## arada olağan sınırlı yetişme (en çok KONUM_ILERI payı hızlanma). Geride (geri atlama) eskisi gibi hemen oturur.
const KONUM_SICRA := 0.25
const KONUM_SICRA_BUYUK := 1.0
const KONUM_ILERI_KARE := 15
const KONUM_GERI := 0.6
const KONUM_ILERI := 0.3
const KONUM_ILERI_K := 0.1
var _kz_an := ""
var _kz := -1.0
var _kz_ileri := 0


func _konum_suz(an: String, ham: float, dt: float) -> float:
	var hiz := GameState.voice_speed()
	var ileri := ham - _kz > KONUM_SICRA
	_kz_ileri = _kz_ileri + 1 if ileri else 0
	if an != _kz_an or _kz < 0.0 or ham - _kz < -KONUM_SICRA or ham - _kz > KONUM_SICRA_BUYUK \
			or (ileri and _kz_ileri >= KONUM_ILERI_KARE) or dt <= 0.0 or dt > 0.1:
		_kz_an = an
		_kz = ham
		_kz_ileri = 0
		return _kz
	var adim := dt * hiz
	var tahmin := _kz + adim
	var fark := ham - tahmin
	if fark < 0.0:
		tahmin += maxf(fark, -KONUM_GERI * adim)
	else:
		tahmin += minf(fark * KONUM_ILERI_K, KONUM_ILERI * adim)
	_kz = maxf(tahmin, _kz)
	return _kz


static func _cizelge_bul(an: String, sure: float) -> Dictionary:
	var c := LipSync.cizelge(an)
	if c.is_empty():
		c = LipSync.metin_cizelge(TranslationServer.translate(an), maxf(sure, 0.4))
	return c


## Sesi olmayan konuşan, dinleyen ve sohbet eden figüran: KIPIRTI_ARALIK'ta bir ≈ 1 sn'lik küçük, yavaş dudak kıpırtısı
## G33h tur 2 (kör inceleme tur 1, figüran2 b 6/6: "yarı açık donma yok ama dudakta hiç canlılık yok"; ölçü r1 çekimi:
## şerit penceresi ilk kıpırtının içinde, çene en çok 0,032 — görünmüyor): dinleyenin kıpırtısı yalnız aralık değil, KAPALI
## dudakla biçim değişimi de: sırayla dudak aralığı (eski), hafif büzme (dudak öne, köşe içe) ve hafif germe (köşe yana);
## büzme/germe çenesi ≈ 0 (diş çizgisi açılmaz). Döndürür: (çene, yuvarlak, geniş) çizelge ölçeğinde.
const KIPIRTI_BUZ := 0.30
const KIPIRTI_GER := 0.35
var _kip_tur := -1


func _kipirti(dt: float) -> Vector3:
	if _kip_tur < 0:
		_kip_tur = 1 + _rng.randi_range(0, 1)      # ilk kıpırtı kapalı dudakla (büzme ya da germe)
	_kip_t += dt
	if _kip_t > _kip_ara:
		_kip_t = 0.0
		_kip_ara = _rng.randf_range(KIPIRTI_ARALIK.x, KIPIRTI_ARALIK.y)
		_kip_tur = (_kip_tur + 1 + _rng.randi_range(0, 1)) % 3
	if _kip_t > 1.1:
		return Vector3.ZERO
	var z := sin(PI * _kip_t / 1.1)
	match _kip_tur:
		1:
			return Vector3(0.02 * z, KIPIRTI_BUZ * z, 0.0)
		2:
			return Vector3(0.02 * z, 0.0, KIPIRTI_GER * z)
	return Vector3(KIPIRTI_CENE * z * (0.65 + 0.35 * sin(_kip_t * 6.0)), 0.0, 0.0)


## G33e SOHBET (figüran): sohbet eden figürlerin çoğunda kıpırtı görünmüyordu (KIPIRTI_CENE 0,10, 4,5–9 sn'de bir).
## Konuşma öbeği (SOHBET_KONUS sn) ↔ dinleme arası (SOHBET_DINLE sn) sırayla; öbek içinde hece salınımı (4–6 hece/sn,
## çene SOHBET_CENE aralığında rastgele, arada ünsüz kapanması), ara sıra yuvarlak/geniş köşe. Başlangıç evresi kişiye
## göre rastgele: aynı gruptaki figüranlar aynı anda konuşmaz.
## G33g tur 2 (kör inceleme figüran2 b 5/6: "kareler arasında ağızda neredeyse hiç değişim yok, sohbet eden figüran gibi
## okunmuyor"): dinleme araları kısa, konuşma öbekleri uzun (öbek içinde olma payı ≈ %55 → %70), hece çenesi düzgün dağılım
const SOHBET_KONUS := Vector2(2.0, 3.6)
const SOHBET_DINLE := Vector2(0.6, 1.8)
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
		var c := lerpf(SOHBET_CENE.x, SOHBET_CENE.y, q)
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
## 26 Aralık: kapanan kapak artık yüz malzemesinin içinde (goz_kirpma.gd); eski kapak kemikleri hep açık kalır
const KIRPMA := false
const Kirpma := preload("res://scripts/npc/goz_kirpma.gd")
var kirp                  # Kirpma ya da null (ölçülmemiş model, KIRPMA0)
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


## Denetim: göz kapağı sabit (0 açık … 1 kapalı; < 0: olağan kırpma)
func goz_zorla(k: float) -> void:
	if kirp:
		kirp.zorla = k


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


## Uzak kamera payı (0: ≤ 1,2 m … 1: ≥ 2,5 m): dudak kırmızısı 1,35, ünlü genliği 1,25 katına, dudak-ten ton farkı tama çıkar
const YAMA_UZ_BAS := 1.2
const YAMA_UZ_SON := 2.5

func _yama_uz() -> float:
	return clampf((_kam_uzak - YAMA_UZ_BAS) / (YAMA_UZ_SON - YAMA_UZ_BAS), 0.0, 1.0)


## G35: şekil ağırlıklarını hedefe götürür ve yazar; dönüş: değişim imzası. Konuşmada hedef, hızı zaten sınırlı ağız yoludur
## (g_deri_yuz_yol.gd): doğrudan yazılır, süzgeç yok (süzgeç ağzı sesten geciktirir). Yola girerken (satır başı, kıpırtıdan
## konuşmaya) son ağızdan YAMA_GIR sn'de geçilir. Kıpırtı/sohbet ve satır sonu eski ağzın hızlarıyla. İfade: gülümseme ve
## üzgün köşe, ağız açıkken azalır.
const YAMA_GIR := 0.080
var _yama_gir := 0.0

func _yama_adim(dt: float) -> float:
	var im := 0.0
	_yama_gir = minf(_yama_gir + dt / YAMA_GIR, 1.0) if _vizem else 0.0
	var gir := 1.0 if _yama_gir >= 1.0 else clampf(dt / maxf(YAMA_GIR * (1.0 - _yama_gir) + dt, 0.001), 0.0, 1.0)
	# Kapalı dudakla germe (GUL + UZ, Yama.agirlik_basit; konuşmada 0) ifadenin bıraktığı yere sığar: biri 1'e kırpılınca
	# dikey dengeleri bozuluyor, üzgün dinleyenin köşesi germede yukarı kalkıyordu
	var gul := clampf(float(w["gulumse"]) + 0.35 * float(w["alay"]), 0.0, 1.0)
	var uzg := clampf(float(w["uzgun"]), 0.0, 1.0)
	var ger := minf(1.0, minf((1.0 - gul) / maxf(_yama_h[Yama.GUL_], 0.001), (1.0 - uzg) / maxf(_yama_h[Yama.UZ_], 0.001)))
	var k := 1.0
	for i in _yama_w.size():
		var c := _yama_w[i]
		var h := _yama_h[i] if i < _yama_h.size() else 0.0
		if i == Yama.GUL_:
			h = (gul + h * ger) * (1.0 - 0.5 * clampf(_yama_acik * 2.0, 0.0, 1.0))
			c = move_toward(c, h, dt * 4.0)
		elif i == Yama.UZ_:
			h = (uzg + h * ger) * (1.0 - 0.5 * clampf(_yama_acik * 2.0, 0.0, 1.0))
			c = move_toward(c, h, dt * 4.0)
		elif _vizem:
			c = lerpf(c, h, gir)
		else:
			c = move_toward(c, h, dt / (ACILIS if h > c else KAPANIS))
		_yama_w[i] = c
		im += c * k
		k *= 1.613
	_yama_acik = Yama.cene_payi(_yama_w, _yama_cene)
	# uzaklık ve ortam ışığı yalnız yazımı ilgilendirir (kemikler çeneye bağlı); ışık susan kişide de tazelensin
	var ims := im + _yama_uz() * 0.1 + Yama.ortam(_yama) * 0.02
	if absf(ims - _yama_im) > 1e-4 or _sifir:
		_yama_im = ims
		Yama.yaz(_yama, _yama_w, _yama_uz())
	# Yanaktaki kesim halkası: kişinin gölgesi iş parçacığında pişer, susan kişide yazım kapısı kapalıdır, o yüzden ayrı sorulur
	if not _yama_ao:
		_yama_ao = Yama.ao_esle(_yama)
	return im * 0.37


var _yama_ao := false
var _yama_acik := 0.0
var _yama_im := -1.0
const YAMA_KEMIK := ["Jaw", "Agiz", "DudakUst", "DudakAlt"]


## Ağırlıkları kemiklere yazar
func _uygula() -> void:
	var rot := {}
	var tr := {}
	for k in KEMIKLER:
		rot[k] = Quaternion.IDENTITY
		tr[k] = Vector3.ZERO
	# G31b (DÜZELTME 8): poz çene dönmeleri toplanır; toplam tam açık çene açısıyla sınırlı (G33: yalnız agiz_ac çenelidir)
	var jaw := 0.0
	for ifd in TUM_IFADE:
		var a: float = w[ifd]
		if a <= 0.001:
			continue
		# G31c (DÜZELTME 6): çene ağırlığı model başına konuşma çarpanıyla, toplam çene sınırından önce, 1'e kırpılarak.
		# G33: agiz_o / agiz_e yalnız köşe (çenesiz): ağırlık olduğu gibi
		if ifd == "agiz_ac":
			a = minf(a * konusma, 1.0 if sinirsiz else agiz_sinir(ad))
		if agiz_kis < 1.0 and not sinirsiz and ifd in AGIZ_IFADE:
			a *= agiz_kis
		var p: Dictionary = POZ[ifd]
		for kn in p:
			if _yama and (kn as String).trim_suffix("_R").trim_suffix("_L") in YAMA_KEMIK:
				continue          # G35: ağız şekilleri yamadan (karışım şekli), kemiklerden yalnız çene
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
						if kn == "Agiz":
							t = Vector3(kose_on, (v["t"] as Vector3).y, kose_ic) * ipd * a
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
	if _yama:
		rot["Jaw"] = Quaternion(Vector3(0, 0, 1), -_yama_acik * cene)
	# G33e: modelin dinlenme ağzı dokudaki eski gülümsemeyi izliyorsa köşe sürekli aşağı (U biçimi düzelir)
	var kd: Vector2 = Vector2.ZERO if _yama else KOSE_DUZELT.get(ad, Vector2.ZERO)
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
## G33g (kör inceleme, oyun kamerası: "beyaz bıyık altında siyah leke / siyah ruj"; ölçü: hikmet_oyun G33f videosunda
## ağız KAPALIYKEN ağız pikselinin en koyusu L 22–90, açıkken L 1–10, ten 190): dudak elipsi kapalıyken de × (0,62, 0,50,
## 0,48) koyulaşıyordu (sürekli koyu dudak = ruj) ve iç × 0,42 kapkara. Artık dudak yalnız hafif kızıl (kapalı ağız
## doğal), iç koyu kırmızı-kahve (kara değil): açıklık/kapanış zıtlığı iç ↔ ten arasında kalır.
## Ölçü 2 (G33g çekimi, iç × 1,4): açık ağzın en koyu pikseli (37,0,0) → (61,4,0): çarpma doygun koyu kırmızıyı (köşe rengi
## G33e iç rengi) yalnız biraz açar, "siyah/kırmızı ruj" kalır; rulo (alfa 254, dudak ön yüzü dahil, dudak33g) çarpılınca
## dudak da kızarır/kararır. Artık yalnız CEP (alfa 253) uzaklıkla UZAK_IC_RENK'e (doğrusal; ekranda ≈ kırmızı-kahve,
## L ≈ 55–70) KARIŞIR; rulo × UZAK_IC_K (1: dudak yakındaki renginde).
const UZAK_IC_K := 1.0          # rulo (alfa 254) çarpanı (tam uzaklıkta)
## agizR: (0,17, 0,075, 0,06) × 2,0 ışıma, yakın yolun iç ışımasının ÜSTÜNE eklenince oyun kamerasında parlak somon/kızıl
## leke (aşağıda); artık ışıma rengi (albedo × UZAK_IC_AL) ve YERİNE geçer.
## agizR donmuş kare ölçüsü (oyun kamerası 2,2 m, ACIK, iç ortancası sRGB): (0,07, 0,032, 0,03) hikmet (bölüm 3) (76,35,26)
## G/R ,46 ama theodoros (23, sıcak derecelendirme) (63,19,18) G/R ,30; (0,06, 0,035, 0,033) theodoros (52,22,21) ,42.
## Yeşil/mavi payı artırıldı: koyu kahve (kızıl değil) her iki sahnede G/R ≥ 0,4.
## agizR tur 3 (r2 kör inceleme, oyun kamerası: hikmet/tolga14 b 4 "koyu ruj / beyaz bıyık altında kara blok", "Ü/O yüze
## yapıştırılmış kara yuvarlak delik", nihat3 "açık ağız bıyıkla birleşip büyük koyu blok"; sınıf boyaması r3/tani hik1/tol1 s:
## açıklığın çevresindeki koyu halka ve tolga'nın alt %40 koyu bordo bandı RULONUN ARKA YÜZÜ, yani dudağın iç yüzü; uzak yolda
## alt yarıda UZAK_IC_DIL (0,15, 0,065, 0,058), kenarda UZAK_IC_KENAR rengini alıyordu: doygun koyu bordo, tenle sert sınır):
## dil / dudak içi (alt bant ve kenar) açık, az doygun gül kurusu-kahve; orta (gırtlak yönü) biraz daha koyu kalır: açıklık
## dişten → koyu ortaya → dudak içine kademeli okunur, kara/kızıl leke değil. Ölçü (donmuş kare 2,25 m, ACIK en koyu %20):
## hikmet (92,40,29) G/R ,43 → (118,61,41) ,52 (a1), tolga14 (94,38,29) ,41 → (129,65,42) ,50, O (47,20,18) → (67,33,25);
## nihat3 bıyık altında O halkası bıyıktan ayrılıyor (r3/tani nih2 c-ailesi). Yakın yol (≤ UZAK_KONT_BAS) değişmez.
const UZAK_IC_RENK := Vector3(0.09, 0.042, 0.036)   # iç hedef rengi (doğrusal; tam uzaklıkta × UZAK_IC_ISIK ışıma)
## Ölçü 3 (hedef renge karışım, ışımasız): açık ağız en koyusu (61,4,0) → (55,0,0); ışımayla (48,0,0): uzaktan görünen
## en koyu yer CEP değil RULONUN İÇ SIRALARI (alfa 254, koyu doygun kırmızı, ışığa dönük değil). Hedef renk (karışım +
## × UZAK_IC_ISIK ışıma) cep ve rulonun bakana dönük olmayan yüzlerine (görünüm uzayı normal z < 0,3…0,7) verilir;
## rulonun öne bakan dudak yüzü (dudak33g) yakındaki renginde kalır.
## agizR (agizO kör inceleme, oyun kamerası: "ağız içinde parlak somon/kızıl leke", dudak "ruj"; ölçü tests/_agizR/tani.gd
## + tani_olc.py, r1/tani: imparator t0 → t1 (uzak ışıma yok) en kızıl %20 (205,115,75) → (156,75,45), t2 (uzak blok yok)
## (133,60,43): leke uzak ışımanın yakın yolun iç ışımasının (IC_ON) ÜSTÜNE eklenmesi; en koyu pikseller arka yüzler (gırtlak,
## g33h_arka) uzak terimin dışındaydı; oyun kamerası (cek.gd oyun: baştan 2,4 m) ağza 2,2–2,3 m → g33e_f ≈ 0,48 ve yakın
## yolun parlak içinin yarısı kalıyordu). Artık uzakta BÜTÜN iç (cep, rulonun bakana dönük olmayan ön yüzleri, rulonun arka
## yüzleri, ağızdan görünen baş iç yüzleri) AYRI ve kısa rampayla (UZAK_KONT_BAS … UZAK_IC_SON) tek orta koyu kahve-bordoya
## YERİNE geçer: albedo UZAK_IC_RENK × UZAK_IC_AL (sahne ışığı payı), ışıma UZAK_IC_RENK × UZAK_IC_ISIK; parıltı/yansıma yok.
## Hikmet (r1/tani/hik6 i4): açık ağız en koyu %20 (110,44,30) → (76,34,25), G/R 0,45. Yakın (≤ UZAK_KONT_BAS) değişmez.
## agizR tur 2 (r1 kör inceleme: hikmet/nihat3 "bıyık altında düz siyah blok / kara ruj", tolga14 "Ö simsiyah yuvarlak";
## r2/tani hik1–hik4, nih1–nih2, tol3–tol4 donmuş kare): tek düz renk açıklığı dudak bandı olmadan tenle sınırlanan koyu
## bir leke yapıyordu (nihat'ta koyu bıyıkla aynı ton → açıklık seçilmez). Artık iç, bakış ışınının ağız düzlemini kestiği
## yere göre: açıklığın alt/üst kenarında (UZAK_IC_KB) ve köşelerinde dudağın iç yanı (UZAK_IC_KENAR), altta dil
## (UZAK_IC_DIL, dil açıklığıyla; UZAK_IC_DY aralığında), ortada UZAK_IC_RENK; albedo × UZAK_IC_AL sahne ışığıyla (normal
## kameraya: yüzün önü gibi aydınlanır), ışıma × UZAK_IC_ISIK taban. Ölçü (r2/tani c1, 2,25 m): hikmet açık en koyu %20
## (75,38,29) → (90,39,28) G/R 0,43, O (49,22,18); tolga14 açık (91,37,29) 0,41, O (49,22,18) 0,44; kapalı değişmez.
const UZAK_IC_ISIK := 2.0
const UZAK_IC_SON := 2.0
const UZAK_IC_AL := 1.0
const UZAK_IC_DIL := Vector3(0.26, 0.11, 0.095)
const UZAK_IC_KENAR := Vector3(0.20, 0.10, 0.085)
const UZAK_IC_KB := 0.12
const UZAK_IC_DY := Vector2(0.15, 0.55)
const UZAK_DIS_K := 1.25        # diş
## agizR: elips çarpımı (0,96, 0,88, 0,86) dudağı uzakta daha da kızıllaştırıp "ruj" halkası yapıyordu → nötr
const UZAK_DUDAK_K := Vector3(1.0, 1.0, 1.0)   # dudak (tam uzaklıkta, elips ortasında)
## agizR dudak (ölçü r1/tani/hik5: dokuya BOYALI dudak ağız elipsindeki deride, rulonun öne bakan yüzü yalnız açıklığın iç
## kenarı; doğrusal (R−G)/R ten < 0,35, boyalı dudak 0,4–0,6): uzakta yalnız tenden kızıl pikseller (UZAK_DUDAK_KZ
## aralığında 0 → 1) parlaklığı × UZAK_DUDAK_PARLAK korunarak UZAK_DUDAK_TON (düşük doygun ten yönü) tonuna, dokudaki
## rengin UZAK_DUDAK_DOYUM payı kalır: dudak tenden türer, hafif koyu/kızılımsı (r1/tani/hik6 v1).
const UZAK_DUDAK_TON := Vector3(1.0, 0.6, 0.45)
const UZAK_DUDAK_KZ := Vector2(0.36, 0.55)
const UZAK_DUDAK_DOYUM := 0.3
const UZAK_DUDAK_PARLAK := 1.2
const UZAK_KONT := true
## G33f: ağız içi / diş en az aydınlığı (albedo × pay, ışıma): ışık yönünden bağımsız
const IC_ISIK := 0.15
const DIS_ISIK := 0.30
## G33g DİŞ GÖLGESİ (kişi başına, her kare): dar aralıkta (kıpırtı, sohbet, ünsüz) ve yuvarlak dudakta (O/U: dudak öne,
## dişler derinde) dişler ışık almaz. Figüran2 (osm_ulema) "sol köşede ince beyaz çizgi": kapalıya yakın ağızda (çene
## 0,03–0,10) aralığı duvardan duvara diş dolduruyordu (tools/agiz/kose_cizgi33g.py sınıf çizimi); O/U'da "ortada beyaz
## blok". Diş albedosu × DIS_KAPALI (aralık) … 1 (çene vizemi ≥ DIS_ACIK.y) × (1 − DIS_YUV × yuvarlaklık).
## (O/U üst dudak kalkışını 0'a indirmek denendi: blok çekimde sürdü, YUZTASMA vz_O/vz_U biz_erkek4 0 → 7, biz_muhafiz
## 1 → 8: geri alındı; O/U dişi yalnız bu gölgeyle, DIS_YUV 0,45 → 0,6.)
## G33g tur 2 (kör inceleme: figüran2 "dudak arasında birçok karede ince beyaz çizgi, dikiş/parlama gibi"; Fatih sessiz
## karede diş; Tolga/Giustiniani Ü/O'da "delikte tek diş / iki ayrık diş"): dar aralıkta × 0,38 diş hâlâ açık çizgi,
## yuvarlakta × 0,4 orta kesiciler seçiliyor → DIS_KAPALI 0,22, DIS_YUV 0,75; kararan diş nötr gri değil ağız içi gibi
## sıcak koyulaşır (gölgelendirici: × mix((1, 0,72, 0,66), 1, agiz_dis_an)).
const DIS_KAPALI := 0.22
const DIS_ACIK := Vector2(0.10, 0.45)
const DIS_YUV := 0.75
## G33g KÖŞE DİŞİ (yanak gölgesi): figüran2 çekiminde diş gölgesi (× 0,38) çizgiyi yalnız soldurdu; dar aralıkta köşeye
## kadar uzanan diş ucu hâlâ ince açık çizgi. Dar aralıkta (güç = 1 − smoothstep(DIS_ACIK, çene vizemi)) diş, ağız
## ekseninde merkezden uzaklığa göre (köşe kemiğinde u ≈ 0,87; u 0,45 → 0,8) × DIS_KOSE'ye kararır. Geniş açıklıkta (A/E)
## güç 0: diş yayı aynen.
## G33g tur 3: tur 2 çekiminde agiz_m yanlış yerde olduğundan u her dişte > 0,8 idi (etkin: dar aralıkta BÜTÜN diş × 0,25);
## kör inceleme o davranışı gördü (figüran2 çizgisi seyreldi). agiz_m düzeldi; terim artık bilerek bütün dişe.
const DIS_KOSE := 0.25
## G33g tur 3 ağız düzlemi terimleri (gölgelendirici (1)–(3)): ağız içinden görünen arka yüzün rengi (doğrusal albedo; cebin
## derin sırası ≈ sRGB (43, 20, 19) ile aynı ton), rulonun bakana dönük olmayan yüzünün çarpanı, diş parlaklığı ve üst
## dudak altı gölgesi
const ARKA_RENK := Vector3(0.055, 0.011, 0.008)
const RULO_K := 0.7
## ağız içi: sahne ışığı payı, derinlikle ışıma (ön → arka; albedo çarpanı)
const IC_ISIK_K := 0.14
const IC_ON := 0.75
const IC_ARKA := 0.14
const DIS_PARLAK := 0.95
const DIS_UST_K := 0.78
const DIS_ALT_K := 0.5
## açık ağızda dudağın iç duvarının derinlik payı (ipd; isik.gd KOSE IS_AGIZ_GERI): diş yayı köşelere dek görünür
const DIS_ONE := 0.3
## diş yayı ağzın yarı eninin 0,58'ine kadar kuruludur: açık ağızda ortada "iki diş" kalıyordu; ağız açıldıkça bu çarpanla yana açılır
const DIS_EN := 1.42
## G33h dudak kenarı (rulonun ön yüzü): normal yönlendirme payı, ışıma (albedo payı), alt dudak parlaklığı
const DUDAK_N := 0.85
const DUDAK_ISIMA := 0.07
const DUDAK_PARLAK := 0.95
## G33h ağızdan görünen dil sırtı (doğrusal renk, ışıma payı) ve görünme açıklığı (ipd: dudak kenarları arası)
const DIL_RENK := Vector3(0.46, 0.17, 0.15)
const DIL_ISIK := 0.85
## G33h dudağın iç yanı (rulonun düzleme yakın arka yüzü) rengi ve payı; deri üzerinde dudak hacmi ışık/gölgesi payı
const DUDAK_IC_RENK := Vector3(0.24, 0.10, 0.09)
const DUDAK_IC_PAY := 0.6
const DUDAK_HACIM := 1.0
const DIL_ACIK := Vector2(0.06, 0.22)
## G33h tur 2: dudak ön yüzünün doygunluk payı (1 = dokudaki gibi), üst dudak kenarı normalinin aşağı payı (tur 1: 0,5),
## ağız içi derinlik renk yolu (dudak içi → derin; doğrusal albedo) ve payı
const DUDAK_DOYUM := 0.5
const DUDAK_UST_N := 0.25
## Yeni ışıkta (G36) R/G 1,8 gri-mor okunuyordu (sRGB 74, 53, 52); yamalı yüzlerin ağız içiyle aynı koyu kırmızı (106, 43, 35)
const IC_YAKIN := Vector3(0.21, 0.042, 0.032)
const IC_DERIN := Vector3(0.075, 0.015, 0.011)
const IC_BOYA := 0.9
## ışımanın ön → arka geçişinin derinliği (ağız yarı boyu birimi; tur 1: 1 — ölçü r2/poz/tolga_h2: A'da görünen iç yüzlerin
## derinliği 0,6–1,0: hepsi "derin" sayılıp kararıyordu)
const IC_DERINLIK := 1.8
## G33h tur 3 (kör inceleme tur 2: Giustiniani/İmparator "ağız içi aşırı doygun kırmızı, çiğ et gibi", "açıklık sola kayık
## kırmızı delik"; Nihat/Tolga "ağız içi düz koyu"; Fatih/Theodoros "dişler gri-mavi, cansız"). Ölçü (r2 şeritleri,
## r3/poz t0): sıcak sahne ışığında (12b gün batımı, 26 meşale) iç yüzler ışığın %35'ini alıp doygun parlak kırmızı; eğik
## bakışta (14°) açıklıktan görünen en büyük iç yüz UZAK YANAĞIN İÇ DUVARI (ağız düzlemine yakın: en açık iç rengi ve en çok
## ışıma) → kırmızı delik uzak yana kayık okunuyor. Sahne ışığı payı 0,35 → 0,28, doku payı 0,2 → 0,1, iç rengi biraz
## daha az doygun; YAN DERİNLİK: iç yüzün ağız ekseninde merkezden uzaklığı (köşede ≈ 0,87) IC_YAN aralığında derinlik
## gibi sayılır (yanağın içi karanlık, açıklığın ortası dudak içi/dil). Dişler: sıcak ışıma (mavi ortam ışığında gri-mavi
## kalmasın) DIS_ISIK 0,10 → 0,30, albedo ve ışıma × DIS_SICAK; diş parıltısı (toon, gök yansıması) × 0,6. (Deneme t1: payı 0,22
## ve yan katsayıları 0,85 / 0,8 Hikmet'in gün ışığındaki iç rengini kapkara yapıyordu: 0,28 ve 0,6 / 0,5. Deneme t3: derin
## iç doğrusal R/G 4,3 sıcak sahne ışığında sRGB (40–156, 6, 9) saf kızıl (r3/poz *_t3 ACIK, g ≤ 10 piksel imparator 3586):
## IC_YAKIN / IC_DERIN R/G 2,3 / 2,5 de yetmedi. KÖK (r3/poz/*_dbg, *_dbg2: ışıma sıfırken de aynı): sahne renk düzeltmesi
## (look.gd kontrast 1,05–1,1 + gölge tonu eğrisi) koyu kanalları siyah tabana (12b'de sRGB 6, 6, 9) eziyor; koyu kızıl
## içte G/B tabana düşüp yalnız R kalıyor → saf kızıl. İç renk yolu R/G ≈ 1,8 (yakın 0,16/0,088, derin 0,045/0,026), dil,
## dudak içi ve gırtlak R/G 2,1–2,4: G/B ezilme eşiğinin üstünde, koyu kahve-bordo okunur. Hikmet dişleri DIS_SICAK (1, 0,92, 0,80) ile zeytin-kahve: (1, 0,95, 0,86), parıltı × 0,6.)
const IC_YAN := Vector2(0.45, 0.95)
const DIS_SICAK := Vector3(1.0, 0.98, 0.94)
## G33h tur 3: iç yolu sahne ışığı payı 0,28 → 0,14, ışıma ön/arka 0,55/0,06 → 0,75/0,08 (r3/poz *_t6: 12b'nin sıcak
## ışığında iç hâlâ kızıl, ışıma payıyla renk ışıktan bağımsız); dil sırtı ve gırtlak (ışın yolu) albedosu sahne ışığını
## 0,5 payla alıyordu (İmparator A'da açıklığın alt yarısı parlak kızıl dil): 0,25. t7'de Nihat'ın (10a, loş) içi kara-kahve:
## derin ışıma IC_ARKA 0,08 → 0,14, dil ışıması DIL_ISIK 0,7 → 0,85 (ışıktan bağımsız; renk R/G ≈ 1,8–2,3)
const IC_DIL_K := 0.25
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
uniform float agiz_dis_pay = 0.0;
uniform float agiz_dis_en = 1.0;
#define IS_AGIZ_GERI(is_ka, is_dny) agiz_geri(is_ka, is_dny)
#define IS_AGIZ_IC agiz_ic_m
#define IS_AGIZ_DUDAK agiz_srt
varying float agiz_dud;      // dudak şeridi payı, light() için
uniform vec3 agiz_ic_renk = vec3(0.17, 0.056, 0.046);
uniform float agiz_ic_uzak_isik = 0.6;
uniform float agiz_ic_uzak_al = 1.0;
uniform float agiz_ic_uzak_son = 3.2;
uniform vec3 agiz_ic_uzak_dil = vec3(0.16, 0.056, 0.048);
uniform vec3 agiz_ic_uzak_kenar = vec3(0.09, 0.034, 0.029);
uniform float agiz_ic_uzak_kb = 0.12;
uniform vec2 agiz_ic_uzak_dy = vec2(0.15, 0.55);
uniform float agiz_ic_uzak_n = 1.0;
uniform vec3 agiz_dudak_uzak_ton = vec3(1.0, 0.6, 0.45);
uniform vec2 agiz_dudak_uzak_kz = vec2(0.36, 0.55);
uniform float agiz_dudak_uzak_doyum = 1.0;
uniform float agiz_dudak_uzak_parlak = 1.0;
uniform float agiz_dis_k = 1.25;
uniform vec3 agiz_dudak_k = vec3(0.7, 0.52, 0.5);
uniform float agiz_ic_isik = 0.0;
uniform float agiz_dis_isik = 0.0;
uniform float agiz_dis_an = 1.0;
uniform float agiz_dis_kose = 0.0;
uniform float agiz_dis_kose_k = 0.25;
uniform vec3 agiz_n = vec3(0.0);
uniform vec3 agiz_arka_renk = vec3(0.035, 0.012, 0.010);
uniform float agiz_rulo_k = 0.45;
uniform float agiz_ic_isik_k = 0.3;
uniform float agiz_ic_on = 0.45;
uniform float agiz_ic_arka = 0.06;
uniform float agiz_dis_parlak = 0.86;
uniform float agiz_dis_ust_k = 0.62;
uniform float agiz_dis_alt_k = 0.5;
uniform vec2 agiz_kes = vec2(0.0);
uniform float agiz_dil_ac = 0.0;
// kapalı dudağın rengi (doğrusal; g_deri_yuz_veri.gd dudak ← tools/yuz/dudak_renk.py): açık ağızda dudak şeridi bununla boyanır
uniform vec3 agiz_dudak_renk = vec3(0.36, 0.17, 0.13);

// köşenin derinlik payı: dudak şeridi, cep ve ALT dişler geri; üst dişler yerinde (birbirlerine göre sıraları bozulmaz)
float agiz_geri(float ka, vec3 dny) {
	if (agiz_dis_pay <= 0.0 || ka < 251.5 || ka > 254.5) return 0.0;
	if (ka > 252.5) return agiz_dis_pay;
	return dot(dny - agiz_m, agiz_y) < 0.5 * (agiz_kes.x + agiz_kes.y) * dot(agiz_y, agiz_y) ? agiz_dis_pay : 0.0;
}
uniform float agiz_ipd = 0.0;
uniform vec3 agiz_dudak_ic_renk = vec3(0.30, 0.10, 0.09);
uniform float agiz_dudak_ic = 0.0;
uniform float agiz_dudak_hacim = 0.0;
uniform vec3 agiz_dil_renk = vec3(0.30, 0.085, 0.085);
uniform float agiz_dil_isik = 0.55;
uniform float agiz_dudak_n = 0.0;
uniform float agiz_dudak_isima = 0.0;
uniform float agiz_dudak_parlak = 1.0;
uniform float agiz_dudak_doyum = 1.0;
uniform float agiz_dudak_ust_n = 0.5;
uniform vec3 agiz_ic_yakin = vec3(0.20, 0.065, 0.055);
uniform vec3 agiz_ic_derin = vec3(0.05, 0.016, 0.014);
uniform float agiz_ic_boya = 0.0;
uniform float agiz_ic_derinlik = 1.0;
uniform vec2 agiz_ic_yan = vec2(9.0, 10.0);
uniform vec3 agiz_dis_sicak = vec3(1.0);
// G33h tur 3: dil / gırtlak / ağız içinden görünen arka yüzün sahne ışığı albedo payı (tur 2: 0,5)
uniform float agiz_ic_dil_k = 0.5;

// G33h tur 2 ETİKET MASKESİ (kör inceleme: Fatih "çene sakalında küçük koyu çizgi", figüran2 "sakal kenarında noktalı açık
// dikiş", Hikmet/Tolga boynunda noktalı çizgi; sınıf boyaması r2/poz/tolga_h): ağız etiketleri köşe alfasında (252 diş, 253
// cep, 254 rulo); etiketsiz deri 255 ya da <= 200. 255 ile <= 200 arasındaki bir üçgende ara değer 252-254'ten geçer: ince
// bir bant diş/cep/rulo sayılıp parlatılıyor ya da karartılıyordu (geometri çatlağı değil). Köşede etiketli mi (0/1) ara
// değerlenir: etiketsiz köşelerden oluşan üçgende 0 (sınıflama kapalı); etiketli köşeye komşu üçgende sınır olduğu gibi.
varying float g33h_etk;
void vertex() {
	float g33h_va = COLOR.a * 255.0;
	g33h_etk = (g33h_va > 251.5 && g33h_va < 254.5) ? 1.0 : 0.0;
	if (agiz_dis_en > 1.0 && g33h_etk > 0.5 && g33h_va < 252.5 && dot(agiz_x, agiz_x) > 1e-12) {
		vec3 dis_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		dis_w += agiz_x * (clamp(dot(dis_w - agiz_m, agiz_x) / dot(agiz_x, agiz_x), -1.0, 1.0) * (agiz_dis_en - 1.0));
		VERTEX = (inverse(MODEL_MATRIX) * vec4(dis_w, 1.0)).xyz;
	}
}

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
	float g33h_et = smoothstep(0.15, 0.35, g33h_etk);
	float g33f_ic = smoothstep(252.6, 252.9, g33f_a) * (1.0 - smoothstep(254.6, 254.9, g33f_a)) * g33h_et;
	float g33f_dis = smoothstep(251.6, 251.9, g33f_a) * (1.0 - smoothstep(252.1, 252.4, g33f_a)) * g33h_et;
	// G33g: diş gölgesi (dar aralık / yuvarlak dudak; kişi başına her kare)
	ALBEDO *= mix(vec3(1.0), agiz_dis_an * mix(vec3(1.0, 0.72, 0.66), vec3(1.0), agiz_dis_an), g33f_dis);
	// G33g tur 3: dar aralıkta diş bütünüyle (tur 2'de agiz_m çizilen pozdan ≈ 0,2 m yanda kaldığından yan uzaklık u her
	// dişte > 0,8 idi: çekimde etkin davranış zaten buydu; agiz_m düzelince merkez dişleri 4 kat açılmasın)
	ALBEDO *= mix(1.0, agiz_dis_kose_k, agiz_dis_kose * g33f_dis);
	// G33g tur 3 (kör inceleme: "açıklık kırmızı çerçeveli delik / sakala yapıştırılmış çıkartma", "kenarda çizilmiş koyu
	// kontur", "dişler çok beyaz parlak şerit"): ağız düzlemi (agiz_m merkez, agiz_x / agiz_y yarı eksen, agiz_n ön; kişi
	// başına, çizimden hemen önce yazılır)
	float agiz_ic_m = 0.0;    // isik.gd IS_AGIZ_IC
	float agiz_srt = 0.0;     // dudak şeridi payı ve rengi (isik.gd IS_AGIZ_DUDAK: köşe gölgesi ve ten ayrımı bu renge göre)
	vec3 agiz_srt_al = ALBEDO;
	float g33r_arka = 0.0;    // agizR: ağızdan görünen arka yüz payı (aşağıda uzak iç maskesi)
	bool g33h_var = dot(agiz_n, agiz_n) > 0.5 && dot(agiz_x, agiz_x) > 1e-12;
	if (g33h_var) {
		vec3 g33h_w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float g33h_xx = max(dot(agiz_x, agiz_x), 1e-12);
		float g33h_yy = max(dot(agiz_y, agiz_y), 1e-12);
		// (1) ağzın İÇİNDEN görünen arka yüz (cebin yanlarından ensenin/başın iç yüzü, alfa 255 ya da etiketsiz deri: saç
		// dokusu, kara şerit): bakış ışını ağız düzlemini ağız elipsinde kesip bu yüze ondan SONRA varıyorsa derin ağız içi
		float g33h_rulo = smoothstep(253.6, 253.9, g33f_a) * (1.0 - smoothstep(254.6, 254.9, g33f_a)) * g33h_et;
		float g33h_cep = smoothstep(252.6, 252.9, g33f_a) * (1.0 - smoothstep(253.1, 253.4, g33f_a)) * g33h_et;
		float g33h_ic = g33h_cep + (FRONT_FACING ? 0.0 : g33h_rulo);
		bool g33h_arka = !FRONT_FACING && (g33f_a < 251.5 || g33f_a > 254.6 || g33h_et < 0.5);
		bool g33h_ok = false;
		if (g33h_arka || g33h_ic > 0.0) {
			vec3 g33h_c = INV_VIEW_MATRIX[3].xyz;
			vec3 g33h_d = g33h_w - g33h_c;
			float g33h_dn = dot(g33h_d, agiz_n);
			if (g33h_dn < -1e-6) {
				float g33h_t = dot(agiz_m - g33h_c, agiz_n) / g33h_dn;
				if (g33h_t > 0.0 && g33h_t < 1.0) {
					g33h_ok = true;
					vec3 g33h_q = g33h_c + g33h_d * g33h_t - agiz_m;
					vec2 g33h_e = vec2(dot(g33h_q, agiz_x) / g33h_xx, dot(g33h_q, agiz_y) / g33h_yy);
					float g33h_r = length(g33h_e);
					float g33h_k = 1.0 - smoothstep(1.3, 1.6, g33h_r);
					// G33h DİL VE GIRTLAK (kör inceleme: "ağız içi düz koyu"; sınıf boyaması r1/poz/giust_h: A'da açıklığın alt
					// yarısında başın iç arka yüzü ya da cep görünür, dil geometrisi küçük bir nokta). Işının ağız düzlemini
					// kestiği yer alt dudak kenarına (agiz_kes.y; rulo köşelerinden deri ile) yakınsa dil sırtı: açıklığın
					// alt ~%38'i, yanlara doğru alçalan yay; sırtı açık, aşağısı koyu; üstü gırtlak karanlığı (yalnız arka yüz).
					// Cep ve rulonun arka yüzünde dil yalnız ağız düzleminin gerisinde (dudağın iç yanı dudak kalır)
					float g33h_ab = max(agiz_kes.x - agiz_kes.y, 0.05);
					float g33h_dt = agiz_kes.y + 0.38 * g33h_ab * (1.0 - 0.55 * g33h_e.x * g33h_e.x);
					float g33h_dil = (1.0 - smoothstep(g33h_dt - 0.05 * g33h_ab, g33h_dt + 0.05 * g33h_ab, g33h_e.y)) * agiz_dil_ac;
					float g33h_sirt = 1.0 - smoothstep(0.0, 0.3 * g33h_ab, g33h_dt - g33h_e.y);
					vec3 g33h_dr = agiz_dil_renk * agiz_dil_isik * (0.45 + 0.55 * g33h_sirt);
					if (g33h_arka) {
						// G33h tur 2 (sınıf boyaması r2/poz/tolga_h: alt dudak kenarı ve köşelerde ağız düzlemine yakın arka yüz
						// görünüyor; gırtlak karası "çizilmiş siyah kontur / sakala kesik"): düzleme yakın arka yüz dudağın iç
						// yanı rengi, derine doğru gırtlak/dil
						float g33h_ad = max(-dot(g33h_w - agiz_m, agiz_n), 0.0) / sqrt(g33h_yy);
						// açıklığın kenarına yakın (mercek yaklaşımı: köşe |e.x| ≈ 0,87, kenarlar kes.x / kes.y × (1 − u²))
						// ışının gördüğü arka yüz de dudağın iç yanı sayılır: gırtlak karanlığı yalnız açıklığın ortasında
						float g33h_u = clamp(g33h_e.x / 0.87, -1.0, 1.0);
						float g33h_w2 = max(1.0 - g33h_u * g33h_u, 0.05);
						float g33h_vv = (g33h_e.y - agiz_kes.y * g33h_w2) / max((agiz_kes.x - agiz_kes.y) * g33h_w2, 1e-3);
						float g33h_kn = max(1.0 - smoothstep(0.0, 0.22, min(g33h_vv, 1.0 - g33h_vv)), smoothstep(0.7, 0.92, abs(g33h_u)));
						float g33h_gir = smoothstep(0.1, 0.7, g33h_ad) * (1.0 - g33h_kn);
						vec3 g33h_ir = mix(mix(agiz_ic_yakin, agiz_arka_renk, g33h_gir), g33h_dr, g33h_dil);
						ALBEDO = mix(ALBEDO, g33h_ir * agiz_ic_dil_k, g33h_k);
						g33r_arka = g33h_k;
						EMISSION = mix(EMISSION, g33h_ir * 0.8, g33h_k);
						RIM *= 1.0 - g33h_k;
						SPECULAR *= 1.0 - g33h_k;
					} else {
						float g33h_de = max(-dot(g33h_w - agiz_m, agiz_n), 0.0) / sqrt(g33h_yy);
						float g33h_dw = g33h_dil * g33h_k * (0.35 + 0.65 * smoothstep(0.02, 0.15, g33h_de)) * g33h_ic;
						ALBEDO = mix(ALBEDO, g33h_dr * agiz_ic_dil_k, g33h_dw);
						EMISSION = mix(EMISSION, g33h_dr * 0.8, g33h_dw);
						g33h_ic *= 1.0 - g33h_dw;
					}
				}
			}
		}
		// G33h tur 2: ağız düzleminin ÖNÜNDE kalan arka yüz (dudak çevresi derinin iç yüzü; sınıf boyaması r2/poz/tolga_h: alt
		// kenar ve köşelerde açıklığı çevreleyen ince bant, arkadan ışıkta kara "çizilmiş kontur"): ışın düzlemi kesmiyor;
		// noktanın kendi izdüşümü AÇIKLIĞIN içindeyse (mercek yaklaşımı; ağız açıkken) dudağın iç yanı rengi. (Elips yetmiyor:
		// kapalı ağızda bıyık altı kıvrımın arka yüzü de elipste kalıp ince koyu çizgi oluyordu, r2/poz/hik_7 KAPALI.)
		if (g33h_arka && !g33h_ok && agiz_kes.x - agiz_kes.y > 0.05) {
			vec3 g33h_q2 = g33h_w - agiz_m;
			vec2 g33h_e2 = vec2(dot(g33h_q2, agiz_x) / g33h_xx, dot(g33h_q2, agiz_y) / g33h_yy);
			float g33h_u2 = g33h_e2.x / 0.87;
			float g33h_w3 = max(1.0 - g33h_u2 * g33h_u2, 0.0);
			float g33h_v2 = (g33h_e2.y - agiz_kes.y * g33h_w3) / max((agiz_kes.x - agiz_kes.y) * g33h_w3, 1e-3);
			float g33h_k2 = (1.0 - smoothstep(0.95, 1.05, abs(g33h_u2))) * smoothstep(-0.2, -0.05, g33h_v2) * (1.0 - smoothstep(1.05, 1.2, g33h_v2));
			ALBEDO = mix(ALBEDO, agiz_ic_yakin * 0.5, g33h_k2);
			g33r_arka = max(g33r_arka, g33h_k2);
			EMISSION = mix(EMISSION, agiz_ic_yakin * 0.8, g33h_k2);
			RIM *= 1.0 - g33h_k2;
			SPECULAR *= 1.0 - g33h_k2;
		}
		// (2) AĞIZ İÇİ IŞIĞI DERİNLİKLE: ağız içini gören yüzler (cep 253; rulonun 254 ARKA yüzü: dil, damak, dudağın iç yanı)
		// sahne ışığını yalnız agiz_ic_isik_k payıyla alır, yerine ağız düzleminin gerisindeki derinlikle (ağız yarı boyu
		// biriminde) kararan bir ışıma: ön sıra (dudak iç yanı, dilin ucu) açık, derin koyu. Işık arkadan/yandan gelince
		// "düz siyah delik", önden gelince "parlak düz kırmızı / kırmızı çerçeve" olmaz; iç derinlik okunur.
		if (g33h_ic > 0.0) {
			float g33h_dp = max(-dot(g33h_w - agiz_m, agiz_n), 0.0) / sqrt(g33h_yy);
			// G33h tur 3 YAN DERİNLİK: yanağın iç duvarı (ağız ekseninde merkezden uzak) derin sayılır
			float g33h_yan = smoothstep(agiz_ic_yan.x, agiz_ic_yan.y, abs(dot(g33h_w - agiz_m, agiz_x)) / g33h_xx);
			// G33h DUDAĞIN İÇ YANI (kör inceleme: "açıklık sert kesik / koyu kontur"; Giustiniani'de rulonun arka yüzü
			// sakal dokusunun koyu mor noktasından): ağız düzlemine yakın arka rulo yüzü tek bir dudak içi rengine çekilir,
			// derine doğru eski koyu iç rengine döner (kenar içe yuvarlanır)
			float g33h_dyi = (FRONT_FACING ? 0.0 : g33h_rulo) * (1.0 - smoothstep(0.05, 0.45, g33h_dp)) * agiz_dudak_ic;
			ALBEDO = mix(ALBEDO, agiz_dudak_ic_renk, g33h_dyi);
			// G33h tur 2 İÇ DERİNLİK RENGİ (kör inceleme tur 1: "ağız içi düz koyu kırmızı", "dişsiz düz kırmızı-koyu oyuk";
			// ölçü r2/poz/tolga_h: A'da açıklığın çoğu rulonun arka yüzü, sRGB ortalama (58, 8, 5): doygun kara-kızıl,
			// derinlik okunmuyor): dudak içinden (sıcak, orta koyu) derine (koyu kahve-kızıl) tek bir renk yolu; dokunun koyu
			// noktaları ve köşe rengi bu yolun üstüne agiz_ic_boya payıyla
			vec3 g33h_icr = mix(agiz_ic_yakin, agiz_ic_derin, max(smoothstep(0.35, 1.6, g33h_dp), 0.6 * g33h_yan));
			ALBEDO = mix(ALBEDO, g33h_icr, agiz_ic_boya * g33h_ic * (1.0 - g33h_dyi));
			EMISSION += ALBEDO * mix(agiz_ic_on, agiz_ic_arka, max(smoothstep(0.0, 1.0, g33h_dp / agiz_ic_derinlik), 0.5 * g33h_yan)) * g33h_ic;
			ALBEDO *= mix(1.0, agiz_ic_isik_k, g33h_ic);
		}
		// dudak rulosunun ÖN yüzü bakana yan dönükse (O/U'da öne çıkan halkanın yan duvarı): × agiz_rulo_k
		if (g33h_rulo > 0.0 && FRONT_FACING) {
			ALBEDO *= mix(1.0, agiz_rulo_k, (1.0 - smoothstep(0.15, 0.65, NORMAL.z)) * g33h_rulo);
			// G33h DUDAK KENARI (kör inceleme: "dudak çıkıntısı yok", "açıklık sakala oyulmuş delik"; sınıf boyaması: açıklığın
			// dış halkası rulonun ÖN yüzü, saklanan normali (0,9, −0,44) düz aşağı-ileri: üstten gelen ışıkta toon gölge
			// bandında, koyu kahve halka): alt rulonun ön yüzü yukarı-ileri bakar (alt dudağın ıslak üst yüzü ışık alır),
			// üst rulonunki aşağı-ileri (bıyık altında gölgeli); hafif ışıma (hiç kara olmaz), alt dudakta parlaklık
			float g33h_vk = dot(g33h_w - agiz_m, agiz_y) / g33h_yy;
			float g33h_alt = 1.0 - smoothstep(-0.12, 0.12, g33h_vk - 0.5 * (agiz_kes.x + agiz_kes.y));
			vec3 g33h_nv = normalize((VIEW_MATRIX * vec4(agiz_n, 0.0)).xyz);
			vec3 g33h_yv = normalize((VIEW_MATRIX * vec4(agiz_y, 0.0)).xyz);
			vec3 g33h_nd = mix(normalize(g33h_nv * 0.9 - g33h_yv * agiz_dudak_ust_n), normalize(g33h_nv * 0.55 + g33h_yv * 0.85), g33h_alt);
			NORMAL = normalize(mix(NORMAL, g33h_nd, agiz_dudak_n * g33h_rulo));
			ALBEDO *= mix(1.0, agiz_dudak_parlak, g33h_alt * g33h_rulo);
			// G33h tur 2 (kör inceleme tur 1: Hikmet "dudak rengi yaşlı adamda ruj gibi doygun kırmızı", Tolga "kırmızı
			// kontur boyanmış gibi"; ölçü: alt dudak sRGB (211, 74, 38), ten (252, 229, 170)): rulo ön yüzünün doygunluğu
			// agiz_dudak_doyum payına (parlaklık korunur)
			vec3 g33h_lm = vec3(dot(ALBEDO, vec3(0.30, 0.59, 0.11)));
			ALBEDO = mix(ALBEDO, mix(g33h_lm, ALBEDO, agiz_dudak_doyum), g33h_rulo);
			EMISSION += ALBEDO * agiz_dudak_isima * g33h_rulo;
		}
		// G33h DUDAK HACMİ (kör inceleme: "dudak çıkıntısı yok", "ince zayıf alt dudak", "sakala delinmiş koyu boşluk"):
		// açıklığın çevresindeki öne bakan deri (sakal dahil) üzerinde ışık/gölge: alt dudak gövdesi (kenardan ~0,15 ipd,
		// köşelere doğru incelir) üstü hafif aydınlık ve sıcak, altında geniş ve hafif gölge (dar oluk Tolga'da
		// dudaktan ayrı gri çizgi gibi okunuyordu: r1/poz/lv_tolga4); üst dudak bıyık altında ince
		// gölgeli bant. Renk eklenmez, dokunun kendi tonu oynar (çıkartma olmaz); kenarlar her kare rulo köşelerinden
		if (agiz_dudak_hacim > 0.0 && agiz_ipd > 0.0 && FRONT_FACING && g33f_ic + g33f_dis < 0.01) {
			vec3 g33h_p = g33h_w - agiz_m;
			float g33h_u = dot(g33h_p, agiz_x) / g33h_xx;
			float g33h_vs = dot(g33h_p, agiz_y) / g33h_yy;
			float g33h_ly = sqrt(g33h_yy) / agiz_ipd;
			float g33h_dz = abs(dot(g33h_p, agiz_n)) / agiz_ipd;
			float g33h_ya = (1.0 - smoothstep(0.6, 1.05, abs(g33h_u))) * (1.0 - smoothstep(0.35, 0.6, g33h_dz));
			if (g33h_ya > 0.0) {
				float g33h_H = 0.15 * (1.0 - 0.55 * g33h_u * g33h_u);
				float g33h_ha = (agiz_kes.y - g33h_vs) * g33h_ly;   // alt kenarın altında (ipd)
				float g33h_hu = (g33h_vs - agiz_kes.x) * g33h_ly;   // üst kenarın üstünde (ipd)
				float g33h_tx = g33h_ha / g33h_H;
				float g33h_isik = smoothstep(-0.05, 0.25, g33h_tx) * (1.0 - smoothstep(0.35, 0.85, g33h_tx));
				float g33h_olk = smoothstep(0.7, 1.2, g33h_tx) * (1.0 - smoothstep(1.3, 2.1, g33h_tx));
				float g33h_ug = smoothstep(-0.01, 0.02, g33h_hu) * (1.0 - smoothstep(0.05, 0.09, g33h_hu));
				float g33h_f = 1.0 + agiz_dudak_hacim * g33h_ya * (0.16 * g33h_isik - 0.09 * g33h_olk - 0.16 * g33h_ug);
				ALBEDO *= g33h_f;
				ALBEDO *= mix(vec3(1.0), vec3(1.03, 0.97, 0.96), agiz_dudak_hacim * g33h_ya * g33h_isik);
			}
		}
		// (3) diş: üst dudağın altında gölge (üst sıralar koyu, kesici ucu açık) ve biraz daha az parlak
		if (g33f_dis > 0.0) {
			float g33h_v = dot(g33h_w - agiz_m, agiz_y) / g33h_yy;
			// alt diş yayı (ağız ortasının altı) dil ve alt dudağın gölgesinde: ağız içinde ince açık "V" teli gibi okunmasın
			float g33h_dk = mix(1.0, agiz_dis_ust_k, smoothstep(0.1, 0.8, g33h_v)) * mix(1.0, agiz_dis_alt_k, smoothstep(-0.05, -0.45, g33h_v));
			ALBEDO *= mix(1.0, agiz_dis_parlak * g33h_dk, g33f_dis);
		}
	}
	// DUDAK ŞERİDİ: açıklığın kenarı (bakış ışınının ağız düzlemini kestiği yer; mercek yaklaşımı) kapalı dudağın renginde, sahne
	// ışığıyla; içeri doğru yumuşayarak koyu kırmızıya döner. Önceden şerit ağız içi rengindeydi: açılan ağızda kara-mor halka
	if (g33h_var && agiz_ipd > 0.0 && agiz_kes.x - agiz_kes.y > 0.02 && max(g33f_ic, g33r_arka) > 0.0) {
		vec3 srt_w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 srt_c = INV_VIEW_MATRIX[3].xyz;
		vec3 srt_d = srt_w - srt_c;
		float srt_dn = dot(srt_d, agiz_n);
		vec3 srt_q = (srt_dn < -1e-6 ? srt_c + srt_d * (dot(agiz_m - srt_c, agiz_n) / srt_dn) : srt_w) - agiz_m;
		float srt_yy = max(dot(agiz_y, agiz_y), 1e-12);
		float srt_u = dot(srt_q, agiz_x) / max(dot(agiz_x, agiz_x), 1e-12) / 0.87;
		float srt_v = dot(srt_q, agiz_y) / srt_yy;
		float srt_mer = 1.0 - srt_u * srt_u;
		float srt_ly = sqrt(srt_yy) / agiz_ipd;
		float srt_boy = (agiz_kes.x - agiz_kes.y) * srt_ly;
		// agiz_kes içe kıvrılan şeridin tepesidir; deri kenarı ≈ 0,05 ipd dışında. Tam renk deri kenarında, tepenin az içinde biter
		float srt_ga = min(0.045, 0.2 * srt_boy);
		float srt_gu = min(0.02, 0.1 * srt_boy);
		float srt_alt = 1.0 - smoothstep(-0.045, srt_ga, (srt_v - agiz_kes.y * srt_mer) * srt_ly);
		float srt_ust = 1.0 - smoothstep(-0.045, srt_gu, (agiz_kes.x * srt_mer - srt_v) * srt_ly);
		agiz_srt = max(srt_alt, srt_ust) * max(g33f_ic, g33r_arka);
		vec3 srt_n = normalize((VIEW_MATRIX * vec4(agiz_n, 0.0)).xyz);
		vec3 srt_y = normalize((VIEW_MATRIX * vec4(agiz_y, 0.0)).xyz);
		// içeri döndükçe hem kızarır hem koyulaşır (iki rengin düz karışımı gri bir ara ton veriyordu)
		agiz_srt_al = agiz_dudak_renk * albedo.rgb * mix(vec3(0.70, 0.52, 0.50), vec3(0.96, 0.94, 0.94), smoothstep(0.25, 0.95, srt_alt));   // üst dudağın altı hep gölgede
		agiz_srt_al = mix(vec3(dot(agiz_srt_al, vec3(0.2126, 0.7152, 0.0722))), agiz_srt_al, 0.82);
		ALBEDO = mix(ALBEDO, agiz_srt_al, agiz_srt);
		EMISSION *= 1.0 - agiz_srt;
		NORMAL = normalize(mix(NORMAL, normalize(srt_n * 0.85 + srt_y * mix(-0.2, 0.2, srt_alt)), agiz_srt));
	}
	agiz_dud = agiz_srt;
	agiz_ic_m = clamp(max(g33f_ic, g33r_arka) * (1.0 - agiz_srt) + 0.7 * g33f_dis, 0.0, 1.0);
	EMISSION += ALBEDO * (agiz_ic_isik * g33f_ic) + ALBEDO * agiz_dis_sicak * (agiz_dis_isik * g33f_dis);
	SPECULAR *= 1.0 - 0.4 * g33f_dis;
	// diş kemik rengidir: dokunun ve göğün mavisi/yeşili dişe geçmesin
	ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.2126, 0.7152, 0.0722))) * vec3(1.05, 1.0, 0.90), 0.85 * g33f_dis);
	ALBEDO *= mix(vec3(1.0), agiz_dis_sicak, g33f_dis);
	float g33e_f = smoothstep(agiz_uzak_bas, agiz_uzak_son, length(VERTEX));
	if (g33e_f > 0.0) {
		float g33e_a = COLOR.a * 255.0;
		float g33e_ic = smoothstep(252.6, 252.9, g33e_a) * (1.0 - smoothstep(254.6, 254.9, g33e_a)) * g33h_et;
		float g33e_dis = smoothstep(251.6, 251.9, g33e_a) * (1.0 - smoothstep(252.1, 252.4, g33e_a)) * g33h_et;
		vec3 g33e_p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - agiz_m;
		float g33e_xx = max(dot(agiz_x, agiz_x), 1e-12);
		float g33e_yy = max(dot(agiz_y, agiz_y), 1e-12);
		vec2 g33e_uv = vec2(dot(g33e_p, agiz_x) / g33e_xx, dot(g33e_p, agiz_y) / g33e_yy);
		float g33e_d = (1.0 - smoothstep(0.65, 1.0, length(g33e_uv))) * step(1e-9, dot(agiz_x, agiz_x)) * (1.0 - g33e_ic - g33e_dis);
		// G33g: cep (253) ve rulonun bakana dönük OLMAYAN (iç) yüzleri hedef renge karışır ve onunla ışır; rulonun öne
		// bakan yüzü (dudak ön yüzü, dudak33g rengi) dokunulmaz; rulo ayrıca × agiz_ic_k
		float g33g_cep = smoothstep(252.6, 252.9, g33e_a) * (1.0 - smoothstep(253.1, 253.4, g33e_a)) * g33h_et;
		float g33g_ic = g33g_cep + (g33e_ic - g33g_cep) * (1.0 - smoothstep(0.3, 0.7, NORMAL.z));
		// agizR: BÜTÜN iç (cep; rulonun bakana dönük olmayan ön yüzleri; rulonun ve ağızdan görünen başın arka yüzleri) ayrı
		// kısa rampayla tek renge YERİNE geçer (yakın yolun ışıması üstüne eklenmez: kızıl leke); parıltı/yansıma yok
		float g33r_f = smoothstep(agiz_uzak_bas, agiz_ic_uzak_son, length(VERTEX));
		float g33r_ic = clamp(g33g_cep + (g33e_ic - g33g_cep) * (FRONT_FACING ? (1.0 - smoothstep(0.3, 0.7, NORMAL.z)) : 1.0) + g33r_arka, 0.0, 1.0) * (1.0 - agiz_srt);
		// agizR tur 2: iç açıklıktaki yerine göre (bakış ışınının ağız düzlemini kestiği nokta, açıklığın alt/üst kenarı
		// agiz_kes): kenarda dudağın iç yanı, altta dil, ortada koyu; albedo sahne ışığıyla (normal kameraya), ışıma tabanı
		vec3 g33r_c = INV_VIEW_MATRIX[3].xyz;
		vec3 g33r_dd = (g33e_p + agiz_m) - g33r_c;
		float g33r_dn = dot(g33r_dd, agiz_n);
		vec2 g33r_e = g33e_uv;
		if (g33r_dn < -1e-6) {
			vec3 g33r_q = g33r_c + g33r_dd * (dot(agiz_m - g33r_c, agiz_n) / g33r_dn) - agiz_m;
			g33r_e = vec2(dot(g33r_q, agiz_x) / g33e_xx, dot(g33r_q, agiz_y) / g33e_yy);
		}
		float g33r_u = clamp(g33r_e.x / 0.87, -1.0, 1.0);
		float g33r_w = max(1.0 - g33r_u * g33r_u, 0.05);
		float g33r_vv = clamp((g33r_e.y - agiz_kes.y * g33r_w) / max((agiz_kes.x - agiz_kes.y) * g33r_w, 1e-3), 0.0, 1.0);
		float g33r_kn = max(1.0 - smoothstep(0.0, agiz_ic_uzak_kb, min(g33r_vv, 1.0 - g33r_vv)), smoothstep(0.55, 0.9, abs(g33r_u)));
		float g33r_dl = (1.0 - smoothstep(agiz_ic_uzak_dy.x, agiz_ic_uzak_dy.y, g33r_vv)) * agiz_dil_ac;
		vec3 g33r_r = mix(mix(agiz_ic_renk, agiz_ic_uzak_dil, g33r_dl), agiz_ic_uzak_kenar, g33r_kn);
		float g33r_m = g33r_f * g33r_ic;
		ALBEDO = mix(ALBEDO, g33r_r * agiz_ic_uzak_al, g33r_m);
		EMISSION = mix(EMISSION, g33r_r * agiz_ic_uzak_isik, g33r_m);
		NORMAL = normalize(mix(NORMAL, vec3(0.0, 0.0, 1.0), g33r_m * agiz_ic_uzak_n));
		RIM *= 1.0 - g33r_f * g33r_ic;
		SPECULAR *= 1.0 - g33r_f * g33r_ic;
		ALBEDO *= mix(vec3(1.0), vec3(agiz_ic_k), g33e_f * (g33e_ic - g33g_cep) * (1.0 - agiz_srt));
		ALBEDO *= mix(1.0, agiz_dis_k, g33e_f * g33e_dis);
		ALBEDO *= mix(vec3(1.0), agiz_dudak_k, g33e_f * clamp(g33e_d, 0.0, 1.0));
		// agizR: dudak (elipsteki deri: dokuya boyalı dudak; rulonun öne bakan yüzü) uzakta ten türevi tonda: yalnız tenden
		// kızıl pikseller, parlaklık korunur
		float g33r_on = (FRONT_FACING ? 1.0 : 0.0) * (g33e_ic - g33g_cep) * smoothstep(0.3, 0.7, NORMAL.z);
		float g33r_kz = (ALBEDO.r - ALBEDO.g) / max(ALBEDO.r, 1e-4);
		float g33r_dw = g33r_f * max(clamp(g33e_d, 0.0, 1.0), g33r_on) * smoothstep(agiz_dudak_uzak_kz.x, agiz_dudak_uzak_kz.y, g33r_kz);
		vec3 g33r_ton = agiz_dudak_uzak_ton / max(dot(agiz_dudak_uzak_ton, vec3(0.30, 0.59, 0.11)), 1e-4);
		vec3 g33r_da = g33r_ton * (dot(ALBEDO, vec3(0.30, 0.59, 0.11)) * agiz_dudak_uzak_parlak);
		ALBEDO = mix(ALBEDO, mix(g33r_da, ALBEDO, agiz_dudak_uzak_doyum), g33r_dw);
	}
}
"""


## Malzemenin gölgelendirici eşi kurulabilir mi (saydamlık, normal doku, UV ölçeği... yoksa)
static func _es_olur(mm: Material) -> bool:
	if not (mm is BaseMaterial3D):
		return false
	var bm := mm as BaseMaterial3D
	if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.normal_enabled or bm.uv1_scale != Vector3.ONE \
			or bm.uv1_offset != Vector3.ZERO or bm.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS \
			or bm.vertex_color_is_srgb or bm.albedo_texture == null or bm.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL \
			or bm.heightmap_enabled or bm.ao_enabled or bm.detail_enabled or bm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
		return false
	return not bm.emission_enabled or bm.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY


static func _es_malz(bm: BaseMaterial3D, sh: Shader) -> ShaderMaterial:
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
	sm.next_pass = bm.next_pass
	sm.render_priority = bm.render_priority
	return sm


## Ağız yamalı (G35) modelin yüz malzemesi: olağan malzemenin eşi + göz kapağı (goz_kirpma.gd). Kapağı ölçülmemişse olduğu gibi
static var _sade_sh: Shader = null

static func kapak_malz(mm: Material, model_ad: String) -> Material:
	if not Kirpma.var_mi(model_ad) or not _es_olur(mm):
		return mm
	if _sade_sh == null:
		_sade_sh = Shader.new()
		_sade_sh.code = Isik.kod(Kirpma.ekle(Kirpma.SADE))
	return _es_malz(mm as BaseMaterial3D, _sade_sh)


## Yüzlü modelin malzemesinin uzak kontrastlı eşi (ShaderMaterial; BaseMaterial3D'nin g_deri.gd'de kurulan ayarları
## aktarılır). Desteklenmeyen ayar (saydamlık, normal doku, UV ölçeği...) varsa kaynak aynen kalır.
static func uzak_malz(mm: Material) -> Material:
	if not UZAK_KONT or not _es_olur(mm):
		return mm
	var bm := mm as BaseMaterial3D
	var sh: Shader = _uzak_sh.get("kod")
	if sh == null:
		sh = Shader.new()
		sh.code = Isik.kod(Kirpma.ekle(_UZAK_KOD))
		_uzak_sh["kod"] = sh
	var sm := _es_malz(bm, sh)
	sm.set_shader_parameter("agiz_uzak_bas", UZAK_KONT_BAS)
	sm.set_shader_parameter("agiz_uzak_son", UZAK_KONT_SON)
	sm.set_shader_parameter("agiz_ic_k", UZAK_IC_K)
	sm.set_shader_parameter("agiz_ic_renk", UZAK_IC_RENK)
	sm.set_shader_parameter("agiz_ic_uzak_isik", UZAK_IC_ISIK)
	sm.set_shader_parameter("agiz_ic_uzak_al", UZAK_IC_AL)
	sm.set_shader_parameter("agiz_ic_uzak_son", UZAK_IC_SON)
	sm.set_shader_parameter("agiz_ic_uzak_dil", UZAK_IC_DIL)
	sm.set_shader_parameter("agiz_ic_uzak_kenar", UZAK_IC_KENAR)
	sm.set_shader_parameter("agiz_ic_uzak_kb", UZAK_IC_KB)
	sm.set_shader_parameter("agiz_ic_uzak_dy", UZAK_IC_DY)
	sm.set_shader_parameter("agiz_dudak_uzak_ton", UZAK_DUDAK_TON)
	sm.set_shader_parameter("agiz_dudak_uzak_kz", UZAK_DUDAK_KZ)
	sm.set_shader_parameter("agiz_dudak_uzak_doyum", UZAK_DUDAK_DOYUM)
	sm.set_shader_parameter("agiz_dudak_uzak_parlak", UZAK_DUDAK_PARLAK)
	sm.set_shader_parameter("agiz_dis_kose_k", DIS_KOSE)
	sm.set_shader_parameter("agiz_dis_k", UZAK_DIS_K)
	sm.set_shader_parameter("agiz_dudak_k", UZAK_DUDAK_K)
	sm.set_shader_parameter("agiz_ic_isik", IC_ISIK)
	sm.set_shader_parameter("agiz_dis_isik", DIS_ISIK)
	sm.set_shader_parameter("agiz_arka_renk", ARKA_RENK)
	sm.set_shader_parameter("agiz_rulo_k", RULO_K)
	sm.set_shader_parameter("agiz_ic_isik_k", IC_ISIK_K)
	sm.set_shader_parameter("agiz_ic_on", IC_ON)
	sm.set_shader_parameter("agiz_ic_arka", IC_ARKA)
	sm.set_shader_parameter("agiz_dis_parlak", DIS_PARLAK)
	sm.set_shader_parameter("agiz_dis_ust_k", DIS_UST_K)
	sm.set_shader_parameter("agiz_dis_alt_k", DIS_ALT_K)
	sm.set_shader_parameter("agiz_dudak_n", DUDAK_N)
	sm.set_shader_parameter("agiz_dudak_isima", DUDAK_ISIMA)
	sm.set_shader_parameter("agiz_dudak_parlak", DUDAK_PARLAK)
	sm.set_shader_parameter("agiz_dil_renk", DIL_RENK)
	sm.set_shader_parameter("agiz_dil_isik", DIL_ISIK)
	sm.set_shader_parameter("agiz_dudak_ic_renk", DUDAK_IC_RENK)
	sm.set_shader_parameter("agiz_dudak_ic", DUDAK_IC_PAY)
	sm.set_shader_parameter("agiz_dudak_hacim", DUDAK_HACIM)
	sm.set_shader_parameter("agiz_dudak_doyum", DUDAK_DOYUM)
	sm.set_shader_parameter("agiz_dudak_ust_n", DUDAK_UST_N)
	sm.set_shader_parameter("agiz_ic_yakin", IC_YAKIN)
	sm.set_shader_parameter("agiz_ic_derin", IC_DERIN)
	sm.set_shader_parameter("agiz_ic_boya", IC_BOYA)
	sm.set_shader_parameter("agiz_ic_derinlik", IC_DERINLIK)
	sm.set_shader_parameter("agiz_ic_yan", IC_YAN)
	sm.set_shader_parameter("agiz_dis_sicak", DIS_SICAK)
	sm.set_shader_parameter("agiz_ic_dil_k", IC_DIL_K)
	return sm


var _uzak_malz: Array = []      # bu kişinin uzak kontrastlı malzemeleri (kişiye özel kopya)


## GDeri._malzeme: kişiye özel kopya (agiz_* her kare bu kişinin ağzından)
static func uzak_kisi(m: Material) -> Material:
	if m is ShaderMaterial and ((m as ShaderMaterial).shader in _uzak_sh.values() or (m as ShaderMaterial).shader == _sade_sh or Yama.mi_malz(m)):
		return (m as ShaderMaterial).duplicate()
	return m


## ağız elipsini malzemelere yazar (kapı açıkken her kare).
## G33g tur 3: ÇİZİMDEN HEMEN ÖNCE (RenderingServer.frame_pre_draw, GDeri._tum'den SONRA bağlı). Kök (tur 2 ölçüsü):
## _process'te okunan kemik konumu çizilen pozdan ≈ 0,2 m yandaydı (GDeri kemikleri bebekten kare sonunda, frame_pre_draw'da
## aktarır); ağız elipsi (uzak dudak, köşe dişi, ağız düzlemi terimleri) yanlış yerde kalıyordu.
static var _uzak_sira: Array = []
static var _uzak_bagli := false
var _uzak_sirada := false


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
					var dr: Array = v_dudak
					if dr.size() == 3:
						m.set_shader_parameter("agiz_dudak_renk", Vector3(dr[0], dr[1], dr[2]))
		if _uzak_malz.is_empty():
			return
	if DisplayServer.get_name() == "headless":
		_uzak_yaz_simdi()
		return
	if not _uzak_bagli:
		# GDeri._tum ilk GDeri kurulurken bağlanır; yüz güncellemesi ancak kurulumdan sonra çalışır: bu bağ ondan sonra
		_uzak_bagli = true
		RenderingServer.frame_pre_draw.connect(_uzak_tum)
	if not _uzak_sirada:
		_uzak_sirada = true
		_uzak_sira.append(self)


static func _uzak_tum() -> void:
	for y in _uzak_sira:
		y._uzak_sirada = false
		if y.var_mi and not y._sifir and is_instance_valid(y.skel):
			y._uzak_yaz_simdi()
	_uzak_sira.clear()


func _uzak_yaz_simdi() -> void:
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
	var dk := dis_golge()
	var dkk := 1.0 - smoothstep(DIS_ACIK.x, DIS_ACIK.y, _cene_vizem())
	# yüzün önü: ağız düzleminin normali, baş kemiğinden ağza doğru yönlü
	var on := x.cross(y).normalized()
	var bas: Vector3 = gt * skel.get_bone_global_pose(_bas_i).origin
	if on.dot(orta - bas) < 0.0:
		on = -on
	# G33h: üst / alt dudak kenarının ortası elips biriminde ve dil görünürlüğü (kenarlar arası açıklık, ipd). Kenar, rulonun
	# ortadaki ön köşesinin (kesik kenarının kopyası) bu karedeki deri dönüşümüyle (kemik pozu × bağ × köşe); bulunamazsa
	# dudak ortası kemiği − dinlenmedeki kesik uzaklığı. (Ölçü r1/poz/theo_h2: A'da DudakAlt kemiği alt dudak kenarının
	# ≈ 0,3 ipd altında: dudak köşeleri çeneye ve kemiğe paylı bağlı, kemik kadar inmiyor.)
	var yn := yuk.normalized()
	var e_ust := pu - yn * (_kes_ust * olc)
	var e_alt := pa + yn * (_kes_alt * olc)
	if not _kes_ara:
		_kes_kur()
	if _kes_k.size() == 2:
		e_ust = gt * _kes_derile(_kes_k[0])
		e_alt = gt * _kes_derile(_kes_k[1])
	var yy := maxf(y.length_squared(), 1e-12)
	var kes := Vector2((e_ust - orta).dot(y) / yy, (e_alt - orta).dot(y) / yy)
	var dil := smoothstep(DIL_ACIK.x, DIL_ACIK.y, (e_ust - e_alt).dot(yn) / maxf(_ipd0 * olc, 1e-6))
	for m: ShaderMaterial in _uzak_malz:
		m.set_shader_parameter("agiz_m", orta)
		m.set_shader_parameter("agiz_x", x)
		m.set_shader_parameter("agiz_y", y)
		m.set_shader_parameter("agiz_n", on)
		m.set_shader_parameter("agiz_dis_an", dk)
		m.set_shader_parameter("agiz_dis_kose", dkk)
		m.set_shader_parameter("agiz_kes", kes)
		m.set_shader_parameter("agiz_dil_ac", dil)
		m.set_shader_parameter("agiz_dis_pay", dil * DIS_ONE * _ipd0 * olc)
		m.set_shader_parameter("agiz_dis_en", 1.0 + dil * (DIS_EN - 1.0))
		m.set_shader_parameter("agiz_ipd", _ipd0 * olc)


## G33g: o anki ağırlıklardan diş albedo çarpanı (çene vizemi = agiz_ac × konusma / cene_a: A 1, E 0,67, ORTA 0,2,
## kıpırtı ≈ 0,03; yuvarlaklık = agiz_o / kose_o / 0,8)
func dis_golge() -> float:
	var yuv := clampf(float(w["agiz_o"]) / maxf(kose_o, 0.3) / 0.8, 0.0, 1.0)
	return lerpf(DIS_KAPALI, 1.0, smoothstep(DIS_ACIK.x, DIS_ACIK.y, _cene_vizem())) * (1.0 - DIS_YUV * yuv)


## o anki çene vizemi (A = 1): agiz_ac × konusma / cene_a
func _cene_vizem() -> float:
	return clampf(float(w["agiz_ac"]) * konusma / maxf(cene_a, 0.3), 0.0, 1.0)


var _uzak_ara := false
## G33h: üst ve alt dudak kenarının ortadaki köşesi: [dinlenme konumu (ağ uzayı), [[iskelet kemiği, bağ dönüşümü, ağırlık], ...]]
var _kes_k: Array = []
var _kes_ara := false


func _kes_derile(k: Array) -> Vector3:
	var p := Vector3.ZERO
	var v: Vector3 = k[0]
	for b: Array in k[1]:
		p += (skel.get_bone_global_pose(b[0]) * (b[1] as Transform3D) * v) * float(b[2])
	return p


## Yüz ağından (alfa 254 rulo) üst ve alt dudak kenarının ortadaki ön köşesi (bir kez; ağ GDeri'nin kurduğu, önbellekten
## de gelse alfa etiketleri aynı)
func _kes_kur() -> void:
	_kes_ara = true
	# model uzayı = iskelet uzayı (x ön, y yukarı, z yan; POZ ötelemesi _hinv ile kemik yereline çevrilip ana kemik (Head)
	# yönelimiyle geri döner)
	var on := Vector3(1, 0, 0)
	var yan := Vector3(0, 0, 1)
	var pr := skel.get_bone_global_rest(_ki["Agiz_R"]).origin
	var pl := skel.get_bone_global_rest(_ki["Agiz_L"]).origin
	var yar := maxf(absf((pr - pl).dot(yan)) * 0.5, 1e-6)
	var orta_yan := (0.5 * (pr + pl)).dot(yan)
	var jaw := _ki["Jaw"] as int
	var dalt := _ki["DudakAlt"] as int
	for n in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.skin == null or mi.mesh == null:
			continue
		var skin := mi.skin
		var kem := PackedInt32Array()
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(skin.get_bind_name(b))
			kem.append(bi)
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if not (arr[Mesh.ARRAY_COLOR] is PackedColorArray) or not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			if cl.size() != v.size() or v.is_empty():
				continue
			var bpv := bo.size() / v.size()
			var en := [-INF, -INF]
			var sec := [-1, -1]
			var dinlen := [Vector3.ZERO, Vector3.ZERO]
			for k in v.size():
				if roundi(cl[k].a * 255.0) != 254:
					continue
				var p := Vector3.ZERO
				var cw := 0.0
				for j in bpv:
					var w := we[k * bpv + j]
					var b := bo[k * bpv + j]
					if w <= 0.0 or b >= kem.size() or kem[b] < 0:
						continue
					p += (skel.get_bone_global_rest(kem[b]) * skin.get_bind_pose(b) * v[k]) * w
					if kem[b] == jaw or kem[b] == dalt:
						cw += w
				if absf(p.dot(yan) - orta_yan) > 0.15 * yar:
					continue
				# açıklığın görünen kenarı: alt rulonun en üst, üst rulonun en alt köşesi (rulolar içe kıvrılır), eşitte öndeki
				var alt := 1 if cw > 0.5 else 0
				var ileri := (p.y if alt == 1 else -p.y) + 0.05 * p.dot(on)
				if ileri > en[alt]:
					en[alt] = ileri
					sec[alt] = k
					dinlen[alt] = p
			if sec[0] < 0 or sec[1] < 0:
				continue
			for a in 2:
				var k: int = sec[a]
				var bl: Array = []
				for j in bpv:
					var w := we[k * bpv + j]
					var b := bo[k * bpv + j]
					if w > 0.0 and b < kem.size() and kem[b] >= 0:
						bl.append([kem[b], skin.get_bind_pose(b), w])
				_kes_k.append([v[k], bl])
			return

extends RefCounted
## G31 KARAKTER YÜZÜ: kadro modelinin yüz kemikleri (tools/yuz/yuz.py ekler: Head'in çocuğu Jaw, Agiz_R/L, Kas_R/L,
## Kapak_R/L) konuşma, ifade ve göz kırpmayla sürülür. Yöntem kemik (KARARLARIM 1): blend shape yok, ek çizim geçişi yok.
##
## Girdi (yeni kural yazılmaz, DÜZELTME 7):
##   - ağız: kisi.talking; LipSync.level (sesin şiddeti) ya da ses yoksa replik metninin ünlü dizisinden ritim. Ünlü
##     dizisi (a e ı i o ö u ü) satır süresine yayılır: o/ö/u/ü → agiz_o, e/i/ı → agiz_e. Satır: Hud.simdiki (tek ek).
##     Konuşmayan ama sohbet eden (chatting) figüran hafif oynar. Satır bitince ağız 0,15 sn'de kapanır.
##   - ifade: Rig.mood (hud'un mood_of'u: sahne notu, noktalama, sert karakter) → poz ağırlıkları. Elle tablo
##     (YuzDuygu: INLINE.json duygu etiketleri pişmiş + önemli sahneler) satır anahtarıyla üstüne yazar. Satır etiketi
##     yoksa sahne kipi (YuzDuygu.sahne_kipi: savaş, yas, Büro...) varsayılan yüzdür; figüran da sahneye uyar.
##   - göz: Rig'in göz kırpması (rig.eyes ölçeği; 2,2–5,5 sn) kapağa; konuşurken ek kırpma; ölü/uyuyan göz kapalı.
##   - dinleyici: konuşana bakan kişi satır başında 1/3 olasılıkla hafif tepki (kaş kalkar ya da küçük gülümseme).
## Boyalı ifade (dokuda sırıtma, model_iste.md): gulumse 0, uzgun/kas_cat sınırlı.
## Başarım: yalnız ≤ 15 m (kameraya) ve ekranda görünen kişide hesaplanır; ötekinde kemikler bir kez dinlenmeye döner.

const Veri := preload("res://scripts/npc/g_deri_yuz_veri.gd")
const YuzDuygu := preload("res://scripts/npc/yuz_duygu.gd")

const KEMIKLER := ["Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L"]
const IFADE := ["agiz_ac", "agiz_o", "agiz_e", "gulumse", "uzgun", "kas_kalk", "kas_cat", "goz_kirp", "alay"]
## Pozlar (tools/yuz/sayfa.py POZ ile aynı; G31c: kaşlar büyüdü; ağız köşesi G31b): rz çene/kapak dönmesi (rad, yan eksen), t öteleme (ipd biriminde, model
## uzayı: x ön, y yukarı, z sağ yan; sol kemikte z ters), ic kaşın ön eksen çevresinde dönmesi (iç uç).
const POZ := {
	"agiz_ac": {"Jaw": {"rz": -0.30}},
	"agiz_o": {"Jaw": {"rz": -0.14}, "Agiz": {"t": Vector3(0.05, 0.0, -0.18)}},
	"agiz_e": {"Jaw": {"rz": -0.08}, "Agiz": {"t": Vector3(-0.02, 0.03, 0.12)}},
	"gulumse": {"Agiz": {"t": Vector3(-0.03, 0.13, 0.08)}, "Kas": {"t": Vector3(0, 0.03, 0)}},
	"uzgun": {"Agiz": {"t": Vector3(0.0, -0.10, -0.03)}, "Kas": {"t": Vector3(0, 0.05, 0), "ic": 0.70}},
	"kas_kalk": {"Kas": {"t": Vector3(0.01, 0.18, 0)}},
	"kas_cat": {"Kas": {"t": Vector3(0.0, -0.12, -0.07), "ic": -0.40}},
	"goz_kirp": {"Kapak": {"kapa": 1.0}},
	"alay": {"Agiz_R": {"t": Vector3(-0.03, 0.14, 0.08)}, "Kas_L": {"t": Vector3(0, 0.09, 0)}},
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
## Uzaklık kapısı (m)
const UZAK := 15.0
## Kapanış süresi (sn): satır bitince ağız bu sürede kapanır
const KAPANIS := 0.15
const ACILIS := 0.06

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
	var by := str(v.get("boyali", ""))
	boyali_agiz = "sırıtma" in by or "gülümseme" in by
	boyali_kas = "kaş" in by
	var hi := skel.find_bone("Head")
	_hinv = skel.get_bone_global_rest(hi).basis.orthonormalized().inverse()
	for k in IFADE:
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
	for x in IFADE:
		imza += float(w[x]) * k
		k *= 1.731
	if absf(imza - _son_imza) > 1e-4 or _sifir:
		_son_imza = imza
		_uygula()
	_sifir = false


## Ağırlıklar hedefe: ağız hızlı açılır, KAPANIS sürede kapanır; göz anında; ifade yumuşak
func _karistir(hedef: Dictionary, dt: float) -> void:
	for k in IFADE:
		var h: float = hedef.get(k, 0.0)
		var c: float = w[k]
		if k in ["agiz_ac", "agiz_o", "agiz_e"]:
			c = move_toward(c, h, dt / (ACILIS if h > c else KAPANIS))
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
	if kam.global_position.distance_to(bas) > UZAK:
		return false
	return kam.is_position_in_frustum(bas)


func _sifirla() -> void:
	for k in IFADE:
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
	# --- ağız
	if konusan:
		var ac := 0.0
		var lv := LipSync.level(dt)
		var unlu := ""
		var hece := 0.0
		if benim:
			var r := _unlu(satir, hud)
			unlu = r[0]
			hece = r[1]
		if lv >= 0.0:
			# Sesin şiddeti × hece ritmi (metnin ünlü dizisi): şiddet tek başına düzdür, ağız açık kalırdı
			ac = clampf(lv * 1.1, 0.0, 1.0) * (0.35 + 0.65 * hece if benim else 0.55 + 0.45 * absf(sin(_t * 11.0)))
		elif benim:
			ac = hece
		else:
			ac = absf(sin(_t * 11.0)) * (0.55 + 0.35 * absf(sin(_t * 2.3)))
		var o := 0.0
		var e := 0.0
		if unlu in ["o", "ö", "u", "ü"]:
			o = 0.8
		elif unlu in ["e", "i", "ı"]:
			e = 0.8
		h["agiz_ac"] = ac * (0.7 if o > 0.0 else 1.0)
		h["agiz_o"] = o * clampf(ac * 1.6, 0.0, 1.0)
		h["agiz_e"] = e * clampf(ac * 1.6, 0.0, 1.0)
	elif kisi.get("chatting") == true:
		var s := sin(_t * 8.0) * sin(_t * 1.7)
		h["agiz_ac"] = clampf(s, 0.0, 1.0) * 0.3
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
	# --- göz
	h["goz_kirp"] = _goz(dt, konusan)
	return h


## Satırın o anki ünlüsü ve hece açıklığı (ses yoksa ritim): ünlüler satır süresine eşit yayılır
func _unlu(satir: Dictionary, hud) -> Array:
	if not satir.has("unlu"):
		satir["unlu"] = YuzDuygu.unluler(TranslationServer.translate(str(satir.get("anahtar", ""))))
	var dizi: PackedStringArray = satir["unlu"]
	if dizi.is_empty():
		return ["", 0.0]
	var sure: float = maxf(float(satir.get("sure", 1.0)), 0.3)
	var gecen: float = hud.satir_konum()
	var f := clampf(gecen / sure, 0.0, 0.999)
	var x := f * dizi.size()
	var i := int(x)
	var u := dizi[i]
	var acik := sin(PI * (x - i))
	if u == " ":
		return ["", 0.0]
	if gecen >= sure:
		return ["", 0.0]
	return [u, clampf(acik * 0.9, 0.0, 1.0)]


## 0.99.138 (Fable denetimi): kapalı kapak çevresinden açık, kirpiksiz düz bir yama; gözler boş/beyaz görünüyordu
## (gece daha kötü). Kapak rengi çevre teninden alınıp kirpik çizgisi gelene dek göz kırpma ve kapalı göz yok.
const KIRPMA := false
## Konuşmada ağız açıklığının üst sınırı (Fable: tam açık ağız iri; Tolga yüzlülerde köşede lacivert üçgen ve tek tük
## diş görünüyor, %50'de temiz)
const AGIZ_SINIR := 0.8
const AGIZ_SINIR_TOLGA := 0.5
## Ağız cebi köşeleri temiz olmayan modeller (Tolga yüzlüler: lacivert üçgen; Giustiniani: kara üçgen ve köşede sivri
## diş): açıklık AGIZ_SINIR_TOLGA, diş bandı gizli (GDeri._etek_kur dissiz)
const AGIZ_DAR := ["tolga", "giustiniani"]


## Konuşmada ağız ağırlığının üst sınırı (modele göre)
static func agiz_sinir(model_ad: String) -> float:
	return AGIZ_SINIR_TOLGA if agiz_dar(model_ad) else AGIZ_SINIR


static func agiz_dar(model_ad: String) -> bool:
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
	# G31b (DÜZELTME 8): agiz_ac + agiz_o + agiz_e çene dönmeleri toplanır; toplam tam açık çene açısıyla sınırlı
	var jaw := 0.0
	for ifd in IFADE:
		var a: float = w[ifd]
		if a <= 0.001:
			continue
		# G31c (DÜZELTME 6): ağız ağırlığı model başına konuşma çarpanıyla, toplam çene sınırından önce, 1'e kırpılarak
		if ifd == "agiz_ac" or ifd == "agiz_o" or ifd == "agiz_e":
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
					if not sag:
						t.z = -t.z
					tr[h] += t
				if v.has("ic"):
					rot[h] = Quaternion(Vector3(1, 0, 0), (float(v["ic"]) if sag else -float(v["ic"])) * a) * rot[h]
				if v.has("kapa"):
					var ac: float = float(kapak[0 if sag else 1])
					rot[h] = Quaternion(Vector3(0, 0, 1), -ac * float(v["kapa"]) * a) * rot[h]
	rot["Jaw"] = Quaternion(Vector3(0, 0, 1), maxf(jaw, -cene)) * rot["Jaw"]
	for k in KEMIKLER:
		var i: int = _ki[k]
		var r0: Transform3D = _rest[i]
		# Model uzayındaki dönme/öteleme → kemik yereli (yüz kemiklerinin yönelimi Head'inkiyle aynı)
		var q: Quaternion = rot[k]
		var ql := Quaternion(_hinv * Basis(q) * _hinv.inverse())
		skel.set_bone_pose_rotation(i, r0.basis.get_rotation_quaternion() * ql)
		skel.set_bone_pose_position(i, r0.origin + _hinv * (tr[k] as Vector3))
	if kisi.get("talking") == true:
		son_agiz[ad] = w["agiz_ac"]

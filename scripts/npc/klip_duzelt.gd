extends RefCounted
## G34b KLİP DÜZELTMESİ (yeniden üretilen Fatih; inceleme: "çömelik yürüyüş", "baş adımda iniyor", "kaftan açılıyor").
## Bazı kadro modellerinin yürüme/koşu klibi gövdeyi öne eğik taşıyor (Fatih: kalça 5–10°, omurga 6–7°, toplam 15–20°) ve
## kalça adımda belirgin iniyor (baş ~10 cm). Model/animasyon yeniden üretilmez: klip başına ölçülen fark çalışma
## zamanında geri alınır.
##   Eğiklik: klibin Hip→boyun doğrultusunun ileri eğikliği (döngü ortalaması) boşta klibininkinden fazlaysa, fazlası
##     Hip kemiğinde (gövdenin tamamı; bacaklar sonra GAyak IK'sıyla yere) yanal eksen çevresinde geri döndürülür.
##   Baş inişi: kalçanın dikey salınımı (döngü ortalamasına göre) SALINIM_K'ya indirilir.
## Yalnız ölçülen fark eşiği aşan klipte (EGIK_ESIK, INIS_ESIK); öbür modellerde hiçbir şey yapmaz.
## Katman 1'de (yalnız yürüyen/duran) ve katman 2'de bacaklar animasyondan gelirken, _hip_sabitle'den hemen sonra çağrılır.

## Eşik: eğiklik farkı (rad, ≈ 4°) ve kalçanın dikey salınımı (model birimi, tepe–tepe)
const EGIK_ESIK := 0.07
const INIS_ESIK := 0.035
## Kalça salınımının kalan payı (doğal yürüyüşte de kalça biraz iner-kalkar)
const SALINIM_K := 0.35
const KLIPLER := ["walk", "run"]
## G43 BAŞ UFUKTA, KOŞU ÖNE EĞİK: koşu klibi gövdeyi 30-38° öne eğik taşıyor, fazlasının TAMAMI belden geri alınıyordu: koşan
## kişi kazık gibi dik, baş da onunla geri dönüp göğe bakıyordu (klipte baş -11°, düzeltmeden sonra +20°; yürüyüşte +8-12°).
## Koşuda KOSU_EGIK kalır; baş ve boyun, klibin ölçülmüş baş eğimiyle geri alınan gövde eğimi kadar öne döner (ortalama
## BAS_EGIM). Koşuda kalçanın dikey salınımı da KOSU_SALINIM'da kalır (uçuş ve yere iniş; %35'te gövde rayda gidiyordu).
## GDERI_BASUFUK0=1: eskisi
static var _ufuk43 := not OS.has_environment("GDERI_BASUFUK0")
const KOSU_EGIK := 0.15
const KOSU_SALINIM := 0.8
const BAS_EGIM := -0.03
const BAS_EN := 0.6

static var _olcu := {}      # model adı → {klip: [eğiklik (rad), ileri (iskelet uzayı), kalça y ortalaması, salınım]}


## Model başına bir kez (GDeri._olc_anim'in yanında): klip ölçüsü. AnimationPlayer'ın durumu korunur.
static func olc(g) -> Dictionary:
	var ad: String = g.ad
	if _olcu.has(ad):
		return _olcu[ad]
	var sk: Skeleton3D = g.skel
	var ap: AnimationPlayer = g.ap
	var sonuc := {}
	var hip := sk.find_bone("Hip")
	var bas := sk.find_bone("Head")
	var lf := sk.find_bone("L_Foot")
	if hip < 0 or bas < 0 or lf < 0 or not ap.has_animation("idle"):
		_olcu[ad] = sonuc
		return sonuc
	var boyun := sk.get_bone_parent(bas)
	var once_an := ap.current_animation
	var once_t := ap.current_animation_position if once_an != "" else 0.0
	var once_hiz := ap.speed_scale
	# W20 FX-E onarım (3 Hikmet tepsi izi, E/stu/u0-u1: kollar yandayken bütün gövde tek karede 20 cm yana, sonraki karede geri):
	# ölçü modelin ilk katman 1 karesinde, _hip_sabitle'den SONRA yapılıyor ve seek ham klip pozunu bırakıyordu (kalça x'i 11,4
	# birim). Ölçüden önceki kemik pozu geri konur. GDERI_FX3E0=1 / GDERI_FX3EOLCPOZ0=1: eski
	var pozlar: Array = []
	if not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EOLCPOZ0"):
		for i in sk.get_bone_count():
			pozlar.append(sk.get_bone_pose(i))
	ap.speed_scale = 1.0
	var veri := {}
	for an_ad in ["idle"] + KLIPLER:
		if not ap.has_animation(an_ad):
			continue
		var an := ap.get_animation(an_ad)
		ap.play(an_ad)
		var n := 48
		var oms: Array = []
		var hys: Array = []
		var ileri := Vector3.ZERO
		var lp := Vector3.INF
		var h0 := Vector3.INF
		var h1 := Vector3.ZERO
		var lmin := 1e9
		var izl: Array = []
		var bsf := Vector3.ZERO
		var bdi := Quaternion(sk.get_bone_global_rest(bas).basis.orthonormalized()).inverse()
		for s in n + 1:
			ap.seek(s * an.length / n, true)
			var h := sk.get_bone_global_pose(hip).origin
			if h0 == Vector3.INF:
				h0 = h
			h1 = h
			oms.append(sk.get_bone_global_pose(boyun).origin - h)
			hys.append(h.y)
			bsf += (Quaternion(sk.get_bone_global_pose(bas).basis.orthonormalized()) * bdi) * (g._dik_on as Vector3)
			var l := sk.get_bone_global_pose(lf).origin - Vector3(h.x - h0.x, 0.0, h.z - h0.z)
			izl.append(l)
			lmin = minf(lmin, l.y)
		for s in n:
			var a: Vector3 = izl[s]
			var b: Vector3 = izl[s + 1]
			if a.y < lmin + 0.02 and b.y < lmin + 0.02:
				ileri -= Vector3(b.x - a.x, 0.0, b.z - a.z)
		var kok := Vector3(h1.x - h0.x, 0.0, h1.z - h0.z)
		if kok.length() > 0.25:
			ileri = kok
		veri[an_ad] = [oms, hys, ileri, atan2(bsf.y, Vector2(bsf.x, bsf.z).length()) if bsf.length() > 0.001 else 0.0]
	ap.play(once_an if once_an != "" else "idle")
	if once_an != "":
		ap.seek(once_t, true)
	ap.speed_scale = once_hiz
	for i in pozlar.size():
		sk.set_bone_pose(i, pozlar[i])
	if not veri.has("idle"):
		_olcu[ad] = sonuc
		return sonuc
	for an_ad in KLIPLER:
		if not veri.has(an_ad):
			continue
		var f: Vector3 = veri[an_ad][2]
		if f.length() < 0.001:
			continue
		f = f.normalized()
		var egik := _egik(veri[an_ad][0], f) - _egik(veri["idle"][0], f)
		if _ufuk43 and an_ad == "run":
			egik = maxf(egik - KOSU_EGIK, 0.0) if egik > 0.0 else egik
		var hys: Array = veri[an_ad][1]
		var ort := 0.0
		var en := 1e9
		var cok := -1e9
		for y: float in hys:
			ort += y
			en = minf(en, y)
			cok = maxf(cok, y)
		ort /= float(hys.size())
		var eg := egik if absf(egik) > EGIK_ESIK else 0.0
		sonuc[an_ad] = [eg, f, ort, cok - en > INIS_ESIK, clampf(float(veri[an_ad][3]) + eg - BAS_EGIM, -BAS_EN, BAS_EN) if _ufuk43 else 0.0,
				KOSU_SALINIM if _ufuk43 and an_ad == "run" else SALINIM_K]
	if OS.has_environment("KLIPDBG"):
		print("KLIPDUZELT %s %s" % [ad, str(sonuc)])
	_olcu[ad] = sonuc
	return sonuc


## Hip→boyun doğrultusunun f yönünde dikeyden ortalama eğikliği (rad)
static func _egik(oms: Array, f: Vector3) -> float:
	var t := 0.0
	for o: Vector3 in oms:
		t += atan2(o.dot(f), o.y)
	return t / float(maxi(oms.size(), 1))


var g
var _w := 0.0
var _egim := 0.0
var _f := Vector3.ZERO
var _ort := 0.0
var _sal := 0.0
var _bel := -2
var _bas_e := 0.0       # başın öne döneceği açı (rad)
var _sk := SALINIM_K
var _by := [-2, -2]     # boyun, baş


func _init(gd) -> void:
	g = gd


## Kare başına (_hip_sabitle'den sonra): yürüme/koşu klibinin ölçülmüş eğikliği ve kalça inişi geri alınır; klipler
## arası geçişte (KARISIM) yumuşak.
func uygula(dt: float) -> void:
	var o := olc(g)
	if o.is_empty():
		return
	var an: String = g._anim
	var hedef_w := 0.0
	if o.has(an):
		var v: Array = o[an]
		hedef_w = 1.0
		var k := clampf(dt / 0.25, 0.0, 1.0)
		_egim = lerpf(_egim, float(v[0]), k) if _w > 0.0 else float(v[0])
		_f = v[1]
		_ort = lerpf(_ort, float(v[2]), k) if _w > 0.0 else float(v[2])
		_sal = 1.0 if bool(v[3]) else 0.0
		_bas_e = lerpf(_bas_e, float(v[4]), k) if _w > 0.0 else float(v[4])
		_sk = lerpf(_sk, float(v[5]), k) if _w > 0.0 else float(v[5])
	_w = move_toward(_w, hedef_w, dt / 0.25)
	if _w <= 0.0 or (absf(_egim) < 0.0001 and _sal <= 0.0 and absf(_bas_e) < 0.0001):
		return
	var sk: Skeleton3D = g.skel
	var hip: int = g._hip_i
	var par := sk.get_bone_parent(hip)
	var pg := sk.get_bone_global_pose(par) if par >= 0 else Transform3D.IDENTITY
	var hg := sk.get_bone_global_pose(hip)
	if absf(_egim) > 0.0001:
		# Yalnız üst gövde (Waist: omurga, kollar, baş) bel ekleminde geri döner; leğen ve bacaklar animasyonun (ayakların
		# animasyondaki yeri, GAyak'ın adım "ev"i değişmez)
		if _bel < -1:
			_bel = sk.find_bone("Waist")
		var b := _bel if _bel >= 0 else hip
		var bp := sk.get_bone_parent(b)
		var bpg := sk.get_bone_global_pose(bp) if bp >= 0 else Transform3D.IDENTITY
		var bg := sk.get_bone_global_pose(b)
		var yan := Vector3.UP.cross(_f).normalized()
		# Öne eğiklik (ileri +): yan eksen çevresinde geri
		var q := Quaternion(yan, -_egim * _w) * Quaternion(bg.basis.orthonormalized())
		sk.set_bone_pose_rotation(b, Quaternion(bpg.basis.orthonormalized()).inverse() * q)
	if absf(_bas_e) > 0.0001:
		if int(_by[0]) < -1:
			_by = [sk.find_bone("NeckTwist01"), sk.find_bone("Head")]
		var yan := Vector3.UP.cross(_f).normalized()
		for i: int in _by:
			if i < 0:
				continue
			var bp := sk.get_bone_parent(i)
			var pq := Quaternion(sk.get_bone_global_pose(bp).basis.orthonormalized()) if bp >= 0 else Quaternion.IDENTITY
			var q := Quaternion(yan, _bas_e * 0.5 * _w) * Quaternion(sk.get_bone_global_pose(i).basis.orthonormalized())
			sk.set_bone_pose_rotation(i, pq.inverse() * q)
	if _sal > 0.0:
		var p := hg.origin
		p.y = lerpf(p.y, _ort + (p.y - _ort) * _sk, _w)
		sk.set_bone_pose_position(hip, pg.affine_inverse() * p)


## GDeri'den tek satırlık çağrı (kişi başına durum düğümün meta'sında)
static func kare(gd, dt: float) -> void:
	var kd = gd.get_meta("_klip34b") if gd.has_meta("_klip34b") else null
	if kd == null:
		kd = load("res://scripts/npc/klip_duzelt.gd").new(gd)
		gd.set_meta("_klip34b", kd)
	kd.uygula(dt)

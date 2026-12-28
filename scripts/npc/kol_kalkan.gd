extends RefCounted
## KOLDAKİ KALKAN (sahibi, 41. bölüm Hızır: "bu adam niye kalkanı dışından tutuyor"). KÖK: kalkanın yerini Rig görünmeyen bebeğin
## ön koluna göre koyuyor, modelin eli oraya IK ile uzanıyordu; modelin 6-9 cm yarıçaplı yeni ve eli kalkanın ÖN yüzünde kalıyordu
## (çizilen ağdan 333 cm2, 14,7 cm). Kılıç kliplerinde (siper, saldırı) bebeğin sol kolu arkaya gider: ona bakarak düzelmez.
## Şimdi kalkan modelin koluna aittir:
##  - Kolun duruşu hâlden (duruş, siper, saldırı, savrulma, tekme, yürüyüş, koşu) yumrukla kurulur: yumruğun omuza göre yeri,
##    dirsek yönü, kalkanın bakışı (POZ). Hâller arası yay; tek karede sıçramaz.
##  - Yumruk kalkanın KENDİ tutamağını kavrar (KALKAN: modelin ağından ölçülmüş tutamak ekseni, arka yüzün kesiti); ön kol arka
##    yüz boyunca uzanır. Kalkanın ön kola eğimi, modelin ÇİZİLEN yeninin kalınlığından (dinlenme ağı, model başına bir kez)
##    arka yüzle arasında PAY kalacak en küçük açıdır.
##  - Kalkan iskelet son hâlini alınca ön kola katı konur; seyreltilen karede donmuş iskelete yapışık kalır (uzakta da önde değil).
##  - Ön kol deri kayıştan geçer (tek ağ, model + kalkan başına bir kez).
## Kapatma: GDERI_KALKANKOL0=1 (eski yol: Rig._fit_arm_shield + GDeri._kavrama "shield").
const Sira := preload("res://scripts/npc/kisi_sirasi.gd")
const Kavrama := preload("res://scripts/npc/kavrama.gd")
static var ACIK := not OS.has_environment("GDERI_KALKANKOL0")
const PAY := 0.012                 # yen ile kalkanın arka yüzü arası (m)
const EGIM_EN := 0.42              # eğimin bakış uğruna en küçüğün üstüne çıkabileceği (rad)
const DIK := 0.72                  # gövde yatarken kalkanın dike dönme payı
const DONUS := 12.0                # gövde dönüşünün kalkana geçiş hızı (1/sn)
const GOVDE_PAY := 0.07            # göğsün önünde açılabilecek en çok ek mesafe (m)
const GECIS := 0.3                 # kalkansız koldan (ya da başın üstünden) ön kola geçiş (sn)
const KAYIS_YER := 0.15            # kayışın tutamaktan dirseğe uzaklığı (m)
const OLC_ADIM := 0.02

## P: tutamağın modeldeki yeri; "derin": yumruğun sığdığı derinlik (gerçek m; küçük kalkanda da el küçülmez): tutamak "dip"ten
## oraya uzatılır (_tutamak_uzat; "boy": tutamağın yarı boyu, "uz": boyca büyütme)
## Kalkanın kendi çerçevesi K: +X yumruktan öteye (parmak yanı), +Y tutamağın ekseni, +Z levhanın normali (dışa); m, ölçeksiz.
## don: levha uzayından K'ye z çevresinde dönüş (rad). Osmanlı kalkanının kulpu yatay modellenmiş: çeyrek döner (kalkan yuvarlak),
## tokalı kayışı parmak yanına düşer. "arka": tutamağın X'inden dirseğe -OLC_ADIM adımla arka yüzün en çıkık z'si (±7 cm bantta)
const KALKAN := {
	"osm": {"don": -PI * 0.5, "P": Vector3(-0.0155, 0.0, -0.113), "derin": 0.113, "dip": 0.05, "boy": 0.16, "uz": 1.0, "r": 0.02, "x0": -0.08,
		"arka": [-0.007, -0.011, -0.016, -0.021, -0.026, -0.031, -0.036, -0.044, -0.057, -0.067, -0.067]},
	"biz": {"don": 0.0, "P": Vector3(-0.0245, 0.02, -0.069), "derin": 0.116, "dip": 0.024, "boy": 0.075, "uz": 1.22, "r": 0.0145, "x0": -0.06,
		"arka": [-0.027, -0.036, -0.045, -0.055, -0.066, -0.078, -0.089, -0.097, -0.097]},
}

## Anahtar pozlar (kol boyu = 1; omuzdan): P yumruk (dışa, yukarı, ileri), D dirsek yönü, N kalkanın bakışı (dışa, yukarı, ileri),
## Y kalkanın dikinin eğimi (dışa, ileri). Dışa: kolun kendi yanı
static var POZ := {
	"dur": [Vector3(-0.34, -0.43, 0.54), Vector3(0.28, -1.0, -0.1), Vector3(0.34, 0.0, 1.0), Vector3(0.0, -0.04, 0)],
	"siper": [Vector3(-0.40, -0.31, 0.55), Vector3(0.48, -1.0, 0.0), Vector3(0.12, 0.0, 1.0), Vector3(0.0, -0.10, 0)],
	"sal_a": [Vector3(-0.30, -0.40, 0.66), Vector3(0.6, -1.0, -0.1), Vector3(0.35, 0.0, 1.0), Vector3(0.0, -0.05, 0)],
	"sal_b": [Vector3(-0.10, -0.46, 0.56), Vector3(0.6, -1.0, -0.4), Vector3(0.75, 0.0, 1.0), Vector3(0.05, 0.0, 0)],
	"savrul": [Vector3(0.30, -0.42, 0.56), Vector3(0.6, -1.0, -0.6), Vector3(1.0, 0.1, 0.55), Vector3(0.18, 0.0, 0)],
	"darbe": [Vector3(-0.36, -0.40, 0.55), Vector3(0.6, -1.0, 0.0), Vector3(0.45, 0.0, 1.0), Vector3(0.0, -0.10, 0)],
	"tekme": [Vector3(-0.16, -0.40, 0.60), Vector3(0.6, -1.0, -0.2), Vector3(0.6, 0.0, 1.0), Vector3(0.05, -0.05, 0)],
	"yuru": [Vector3(-0.30, -0.44, 0.52), Vector3(0.22, -1.0, -0.2), Vector3(0.48, 0.0, 1.0), Vector3(0.0, -0.02, 0)],
	"kos": [Vector3(-0.27, -0.42, 0.52), Vector3(0.26, -1.0, -0.3), Vector3(0.6, 0.0, 1.0), Vector3(0.03, -0.05, 0)],
	"comel": [Vector3(-0.40, -0.31, 0.57), Vector3(0.5, -1.0, 0.0), Vector3(0.15, 0.0, 1.0), Vector3(0.0, -0.10, 0)],
}
## Hâlin yayı (kritik sönüm, 1/sn)
const HIZ := {"dur": 9.0, "siper": 17.0, "sal_a": 11.0, "sal_b": 16.0, "savrul": 22.0, "darbe": 20.0, "tekme": 13.0, "yuru": 9.0, "kos": 10.0, "comel": 10.0}
const SERBEST := ["Roll", "Death01", "Death02", "ClimbUp_1m", "Swim_Fwd_Loop", "Melee_Hook", "Fixing_Kneeling", "Sitting_Idle_Loop"]

static var _onb := {}              # "model|kalkan|ölçek" -> çözüm (el, eğim, pozlar, kayış)
static var _yen := {}              # model -> çizilen yenin kesiti
static var _ag := {}               # kaynak ağ -> tutamağı uzatılmış ağ (Bizans)

var g                              # GDeri
var z: Dictionary                  # kalkanı taşıyan kolun zinciri
var bag: Node3D                    # Rig.arm_shield (dirsekteki bağlama düğümü)
var kok: Node3D                    # kalkan düğümü (bağın kendisi ya da "esya_kok" çocuğu)
var kayis: MeshInstance3D
var _kk_z := 1.0                   # kayışın gerginliği
var c := {}                        # çözüm (paylaşılan)
var ks: Dictionary
var _sx := 1.0                     # kolun yanı: gövdenin x'inin işareti
var olc := 1.0                     # iskelet birimi -> m
var sc := 1.0                      # kalkanın ölçeği (dünya)
var pt := Vector3.ZERO             # tutamak (K çerçevesi, ölçeksiz; uzatılmış)
var _x: Array[Vector3] = []        # yay: P, D, N, Y (kol boyu biriminde; gövdenin sabitlenmiş çerçevesi)
var _v: Array[Vector3] = []
var _sk := Vector3.ZERO            # yumuşatılmış omuz (kişi uzayı): kalkan ağır, klibin omuz zıplamasını taşımaz
var _skv := Vector3.ZERO
var _rq := Quaternion()            # yumuşatılmış çerçeve (kişi uzayı)
var _fi := 0.0                     # serbest pay (düşen, yuvarlanan, tırmanan: kol klipte, kalkan ön kola katı)
var _gec := 1.0                    # kol geçişi 0→1
var _don_q: Array = []             # geçişin başındaki kol [q0, q1, q2]
var _k0: Array = []                # başın üstünden iniş: kalkanın ilk yeri [iskelet uzayı]
var _son_q: Array = []             # son çizilen kol (yerel dönüşler)
var _rel := Transform3D()          # bağ düğümü, iskelet uzayında (seyreltilen kare)
var _hal := ""
var _la = null                     # kişinin LimbAnim'i (Duelist değilse)
var _la_b := false
var _kl := ""                      # son klip -> hâli
var _kl_h := ""
var _u := Vector3.ZERO             # serbest kolda taşınan dik (iskelet uzayı)
var _f := Vector3.ZERO
var _t := 0.0
var _kare := -1
var _yeni := true
var _oynar := true


## GDeri._son_ic her karede: kalkan ön koldaysa sürücü (yoksa null). Son çizilen kol ve bırakma geçişi burada yaşar.
static func yokla(gd, eski):
	if not ACIK:
		return null
	var r: Rig = gd.rig
	var b: Node3D = r.arm_shield if is_instance_valid(r.arm_shield) else null
	var k := _kok_bul(b) if b != null and b.get_parent() == r.elbow_l else null
	if k == null:
		if eski != null:
			r.kalkan_modelde = false
			if eski.bag != null:
				eski._birak()
			if eski._gec >= 1.0 and not _taze(eski):
				return null
		return eski
	if eski != null and eski.kok == k and eski.bag == b:
		return eski
	if eski == null:
		eski = load("res://scripts/npc/kol_kalkan.gd").new()
		eski.g = gd
	return eski if eski._kur(b, k) else null


static func _taze(k) -> bool:
	return k._kare >= Engine.get_process_frames() - maxi(24, Sira.ara)


static func _kok_bul(b: Node3D) -> Node3D:
	var k: Node3D = b
	if b.has_meta("esya_kok"):
		var e = b.get_meta("esya_kok")
		if not is_instance_valid(e) or (e as Node).get_parent() != b:
			return null
		k = e
	if not k.has_meta("gderi_silah"):
		for ch in b.get_children():
			if ch.has_meta("gderi_silah"):
				k = ch
				break
	return k if k.has_meta("gderi_silah") and is_instance_valid((k.get_meta("gderi_silah") as Array)[0]) else null


## Kalkanın levha düzlemindeki dönüklüğü (rad): GDeri._kalkan_izgara
static func ceyrek(n: Node3D) -> float:
	var k := _kok_bul(n) if ACIK else null
	var t := _tur(k) if k != null else ""
	return float(KALKAN[t]["don"]) if t != "" else 0.0


static func _tur(k: Node3D) -> String:
	var yol := String(((k.get_meta("gderi_silah") as Array)[0] as Node).scene_file_path)
	return "osm" if yol.contains("kalkan_osm") else ("biz" if yol.contains("bizans_kalkan") else "")


func _kur(b: Node3D, k: Node3D) -> bool:
	var tur := _tur(k)
	if tur == "":
		return false
	for y: Dictionary in g._zincir:
		if y["tur"] == "kol" and y["yan"] == "l":
			z = y
	if z.is_empty() or (z.get("kv_b", {}) as Dictionary).is_empty():
		return false
	bag = b
	kok = k
	ks = KALKAN[tur]
	olc = g.skel.global_transform.basis.get_scale().x
	# Kolun yanı (dinlenmede): bele göre ölçülürse vuruşun 90° dönüşünde işaret değiştirip eli 25 cm atlatıyordu
	_sx = 1.0 if (z["s"] as Vector3).dot(Basis(g._qbs as Quaternion).inverse().x) > 0.0 else -1.0
	sc = k.global_basis.get_scale().x
	var iz: Dictionary = g._kalkan_izgara(k)
	var kB: Basis = Basis(Vector3.BACK, float(ks["don"]) - float(iz.get("don", 0.0))) * (iz.get("duz", Basis()) as Basis)      # kalkanın yereli -> K
	var P0: Vector3 = ks["P"]
	pt = Vector3(P0.x, P0.y, -float(ks["derin"]) / minf(sc, 1.0))
	_tutamak_uzat(k, kB)
	if not iz.is_empty():
		iz["z_orta"] = minf(float(iz["z_orta"]), pt.z - float(ks["r"]))      # başın üstünde de uzamış kulpa göre dursun
	var ky := "%s|%s|%.2f|%.2f" % [g.ad, tur, sc, olc]
	if not _onb.has(ky):
		_onb[ky] = _coz(tur)
	c = _onb[ky]
	if c.is_empty():
		return false
	c["B"] = kB
	kayis = k.get_node_or_null("KalkanKayis") as MeshInstance3D
	if kayis == null and c.has("kayis"):
		kayis = MeshInstance3D.new()
		kayis.name = "KalkanKayis"
		kayis.mesh = c["kayis"]
		kayis.set_meta("birlik_yok", true)
		k.add_child(kayis)
	if kayis != null:
		_kk_z = -1.0
		_kayis_yay(1.0)
	g.rig.kalkan_modelde = true
	z["kv_rs"] = -1.0      # parmaklar yeni tutamağa
	# Kol şu an nasıl çizildiyse oradan kayar; başın üstünden iniyorsa kalkan da son yerinden. İlk kuruluşta (kemik daha
	# dinlenmede) doğrudan duruşa
	var kem: Array = z["kem"]
	_yeni = true
	_k0 = []
	if not g._zorla and skel_oynadi(g.skel, kem):
		_don_q = [g.skel.get_bone_pose_rotation(kem[0]), g.skel.get_bone_pose_rotation(kem[1]), g.skel.get_bone_pose_rotation(kem[2])]
		_gec = 0.0
		if g._kolk_ust.size() == 2 and is_same(g._kolk_ust[0], b):
			_k0 = [g._kolk_ust[1]]
	g._kolk_ust = []
	return true


static func skel_oynadi(sk: Skeleton3D, kem: Array) -> bool:
	for i: int in kem:
		if sk.get_bone_pose_rotation(i).angle_to(sk.get_bone_rest(i).basis.get_rotation_quaternion()) > 0.05:
			return true
	return false


## Kalkan elden gitti (düştü, başın üstüne kalktı): kol son yerinden klibine kayar; kayış arka yüze yatar
func _birak() -> void:
	if is_instance_valid(kayis):
		_kayis_yay(0.3)
	bag = null
	kok = null
	kayis = null
	z["kv_rs"] = -1.0
	z.erase("kv_t")
	if _son_q.size() == 3 and g.rig.shield_up <= 0:
		_don_q = _son_q.duplicate()
		_gec = 0.0


## Kol bu sürücünün (klip/IK dalı atlanır)
func surer() -> bool:
	return bag != null and _fi <= 0.0


func acik() -> bool:
	return bag != null


## Bebek pivotları dururken de kol oynuyor (yay, geçiş): katman 2'nin "kıpırdamadı" kısa yolu kapalı
func canli() -> bool:
	if _gec < 1.0:
		return true
	if bag == null:
		return false
	if _hal_sec() != _hal:
		return true
	return _oynar


## Seyreltilen ya da hesapsız karede kalkan donmuş iskelete yapışır (bağ düğümü bebeğin dirseğinin çocuğudur)
func yapis() -> void:
	if bag == null or not is_instance_valid(bag) or not is_instance_valid(kok) or _kare < 0 or bag.get_parent() != g.rig.elbow_l:
		return
	bag.global_transform = g.skel.global_transform * _rel
	g._ciz(bag)


# ---------------------------------------------------------------------------------------------------------------------------- hâl

func _hal_sec() -> String:
	var r: Rig = g.rig
	var kisi: Node3D = g.kisi
	var d = kisi.get_parent()
	var an = d.get("anim") if d != null else null      # Duelist
	if not (an is LimbAnim):
		if not _la_b:
			_la_b = true
			for ch in kisi.get_children():
				if ch is LimbAnim:
					_la = ch
		an = _la
	var egik := r.body.global_basis.y.normalized().dot(kisi.global_basis.y.normalized())
	if egik < 0.35 or kisi.has_meta("yigilma") or kisi.global_basis.y.normalized().y < 0.8:
		return "serbest"
	if an != null and is_instance_valid(an) and an.clip != "":
		var cl: String = an.clip
		if _kl == cl and _kl_h != "":
			if _kl_h == "sal":
				return "sal_a" if an.t < LimbAnim.hit_time(cl) else "sal_b"
			if _kl_h != "serbest" and _savrulur():
				return "savrul"
			return _kl_h
		_kl = cl
		_kl_h = "dur"
		if cl in SERBEST:
			_kl_h = "serbest"
		elif cl.begins_with("Sword_Block") or cl.begins_with("Shield"):
			_kl_h = "siper"
		elif cl.begins_with("Sword_") and cl != "Sword_Idle":
			_kl_h = "sal"
		elif cl.begins_with("Hit_") or cl == "Idle_Shield_Break":
			_kl_h = "darbe"
		elif cl.begins_with("Kick"):
			_kl_h = "tekme"
		elif cl.begins_with("Walk"):
			_kl_h = "yuru"
		elif cl.begins_with("Jog") or cl.begins_with("Sprint"):
			_kl_h = "kos"
		return _hal_sec()
	if egik < 0.6:
		return "serbest"
	if r.activity == "crouch":
		return "comel"
	if r.speed > 2.6:
		return "kos"
	if r.speed > 0.35:
		return "yuru"
	return "dur"


## Duelist._shield_knock: kalkan düğümü bağının içinde döndürülüyor (kalkan savruldu): kol onunla açılır
func _savrulur() -> bool:
	return kok != null and kok != bag and absf(kok.basis.get_rotation_quaternion().w) < 0.9982      # 0,12 rad


# -------------------------------------------------------------------------------------------------------------------------- her kare

## Kolların son yazımından sonra (GDeri._guncelle'nin başı): kol pozlanır, kalkan ön kola konur
func uygula() -> void:
	var skel: Skeleton3D = g.skel
	var kem: Array = z["kem"]
	var kare := Engine.get_process_frames()
	var dt := clampf(float(g._sdt), 0.0, 0.25) if kare != _kare else 0.0      # aynı karede ikinci çağrı: yalnız yeniden yerleşir
	if bag != null and (not is_instance_valid(bag) or not is_instance_valid(kok)):
		bag = null
	if g.rig.shield_up > 0:
		_gec = 1.0      # başın üstünde: _kalkan_el ve _el_hedef_karis yürütür
	if bag == null:
		if _gec < 1.0:
			_gec = minf(1.0, _gec + dt / GECIS)
			var w := smoothstep(0.0, 1.0, _gec)
			for i in 3:
				skel.set_bone_pose_rotation(kem[i], (_don_q[i] as Quaternion).slerp(skel.get_bone_pose_rotation(kem[i]), w))
		_kaydet(kare)
		return
	var gx := skel.global_transform
	var gt := gx.basis.orthonormalized().inverse()
	# Gövdenin çerçevesi, yarı dik: klip gövdeyi 45° öne yatırırken (vuruş, siper) kalkan yere bakmaz, kol dengeler
	var bb: Basis = g.rig.body.global_basis.orthonormalized()
	var uk: Vector3 = (g.kisi as Node3D).global_basis.y.normalized()
	var h := _hal_sec()
	var ser := h == "serbest"
	if not ser and bb.y.dot(uk) > -0.9:
		bb = Basis(Quaternion.IDENTITY.slerp(Quaternion(bb.y, uk), DIK)) * bb
	var kx := (g.kisi as Node3D).global_transform.affine_inverse() * gx      # iskelet -> kişi
	var kq := kx.basis.orthonormalized()
	var rq := Quaternion(kq * gt * bb)
	# Gövdenin ani dönüşü (vuruşun beli) kalkana gecikerek geçer
	_rq = rq if _x.size() != 4 or _yeni or ser or g._zorla else _rq.slerp(rq, 1.0 - exp(-DONUS * dt))
	var R: Basis = kq.inverse() * Basis(_rq)      # kalkanın çerçevesi (dik, gövdenin baktığı yön) -> iskelet
	var par := skel.get_bone_parent(kem[0])
	var gp := skel.get_bone_global_pose(par)
	var S := gp * skel.get_bone_pose_position(kem[0])
	var par_q := Quaternion(gp.basis.orthonormalized())
	_hal = h
	var hed: Array = c["poz"]["dur" if ser else h]
	var sk := kx * S
	if _x.size() != 4 or _yeni or g._zorla:
		_x.assign(hed)
		_v.assign([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
		_sk = sk
		_skv = Vector3.ZERO
		_fi = 1.0 if ser else 0.0
		if g._zorla:
			_gec = 1.0
	elif dt > 0.0:
		var om: float = HIZ.get(h, 10.0)
		var e := exp(-om * dt)
		var oy := 0.0
		for i in 4:
			var y: Vector3 = _x[i] - (hed[i] as Vector3)
			var b := _v[i] + y * om
			_x[i] = (hed[i] as Vector3) + (y + b * dt) * e
			_v[i] = (_v[i] - b * om * dt) * e
			oy = maxf(oy, _v[i].length_squared())
		# Omuz: dikey ağır (10/sn), yatay sıkı (24/sn): kalkan gövdeden kopmaz, gövde de kalkana girmez
		var ex := exp(-24.0 * dt)
		var ey := exp(-10.0 * dt)
		var ys := _sk - sk
		var bx := _skv + ys * Vector3(24.0, 10.0, 24.0)
		_sk = sk + (ys + bx * dt) * Vector3(ex, ey, ex)
		_skv = (_skv - bx * dt * Vector3(24.0, 10.0, 24.0)) * Vector3(ex, ey, ex)
		_oynar = oy > 1.6e-5 or _skv.length_squared() > 1e-5
		_fi = move_toward(_fi, 1.0 if ser else 0.0, dt / 0.16)
	_yeni = false
	_t += dt
	var L := (float(z["a"]) + float(z["b"]))
	var P := _x[0]
	if (g.kisi as Node3D).has_meta("kalkan_kay"):      # sahnelik duruş: yumruk şu kadar kayar (kol boyu; dışa, yukarı, ileri)
		P += (g.kisi as Node3D).get_meta("kalkan_kay") as Vector3
	# Nefes ve adım: kalkanın ağırlığı (yürürken adım başına bir iner)
	P.y += 0.006 * sin(_t * 1.7)
	if h == "yuru" or h == "kos":
		var gn := 0.022 if h == "yuru" else 0.04
		P.y += gn * cos(2.0 * float(g._sl_psi))
		P.x += gn * 0.5 * sin(float(g._sl_psi))
	var Rs := Basis(R.x * _sx, R.y, R.z)
	var ust := (Rs * Vector3(_x[3].x, 1.0, _x[3].y)).normalized()
	var Pw := kx.affine_inverse() * _sk + Rs * P * L
	var bak := (Rs * _x[2]).normalized()
	var kn := _kol(S, Pw, Rs * _x[1], ust, bak)
	var F: Basis = kn[0]
	var g0: Quaternion = kn[1]
	var g1: Quaternion = kn[2]
	var g2: Quaternion = Quaternion(F) * (c["q0"] as Quaternion)
	var eg := clampf(atan2(bak.dot(F.x), bak.dot(F.z)), float(c["egim"]), float(c["egim"]) + EGIM_EN)
	var h_ := {}
	g._burulma_dagit(z, g1.inverse() * g2, h_)
	h_[kem[0]] = par_q.inverse() * g0
	h_[kem[1]] = g0.inverse() * g1
	h_[kem[2]] = g1.inverse() * g2
	if _fi > 0.0:
		# Düşen, yuvarlanan, tırmanan: kol klipte (döngü yazdı); el tutamakta, kalkan ön kola katı
		var w := smoothstep(0.0, 1.0, _fi)
		var a0 := (h_[kem[0]] as Quaternion).slerp(skel.get_bone_pose_rotation(kem[0]), w)
		var a1 := (h_[kem[1]] as Quaternion).slerp(skel.get_bone_pose_rotation(kem[1]), w)
		g0 = par_q * a0
		g1 = g0 * a1
		var f: Vector3 = (g1 * (z["off2"] as Vector3)).normalized()
		var u := F.y
		if _u != Vector3.ZERO and _fi >= 1.0:
			u = Quaternion(_f, f) * _u if _f.dot(f) > -0.99 else _u
		u = (u - f * u.dot(f)).normalized()
		F = Basis(f, u, f.cross(u))
		g2 = Quaternion(F) * (c["q0"] as Quaternion)
		eg = lerpf(eg, float(c["egim"]), w)
		g._burulma_dagit(z, g1.inverse() * g2, h_)
		h_[kem[0]] = a0
		h_[kem[1]] = a1
		h_[kem[2]] = g1.inverse() * g2
	# Başın üstünden iniş: kalkan son çizilen yerinden göğsün önüne yol alır, YUMRUK ONU TUTAMAĞINDAN İNDİRİR. (Eskiden kol
	# kendi yolundan gidiyordu: 0,3 sn boyunca el tutamaktan 4-54 cm uzaktaydı; 26. bölüm KAVRAMAAUDIT esya=kalkan.)
	var inis := _gec < 1.0 and not _k0.is_empty()
	var elde := true
	var nk := Transform3D()
	if inis:
		_gec = minf(1.0, _gec + dt / GECIS)
		var w := smoothstep(0.0, 1.0, _gec)
		nk = (_k0[0] as Transform3D).interpolate_with(_kalkan_yer(F, S + g0 * (z["off1"] as Vector3) + g1 * (z["off2"] as Vector3), F * Basis(Vector3.UP, eg)), w)
		nk.origin += R.z * (0.14 / olc * sin(PI * w))      # başın önünden dolanır
		var tb := (c["B"] as Basis).inverse()
		var Pk := nk * (tb * pt)
		var ay := (nk.basis * (tb * Vector3.UP)).normalized()
		var dy := Rs * _x[1]
		var fx := (Pk - S).normalized()
		var Fk := F
		var a1 := kn
		var Hk := Pk
		for i in 3:      # el tutamağın ekseninde, ön kolun geldiği yöne döner; bilek oradan bellidir
			fx = fx - ay * fx.dot(ay)
			fx = fx.normalized() if fx.length() > 0.05 else F.x - ay * F.x.dot(ay)
			Fk = Basis(fx, ay, fx.cross(ay)).orthonormalized()
			Hk = Pk + Fk * (c["H0"] as Vector3)
			a1 = _kol(S, Hk, dy, ay, Vector3.ZERO, true)
			fx = (a1[0] as Basis).x
		var k0: Quaternion = a1[1]
		var k1: Quaternion = a1[2]
		var son := S + k0 * (z["off1"] as Vector3) + k1 * (z["off2"] as Vector3)
		var kayma := smoothstep(0.0, 0.35, _gec)            # el alt yüzden tutamağa kayar (0,1 sn; kavrama yok, ölçülmez)
		var var_ := smoothstep(0.65, 1.0, _gec)             # hâlin kendi duruşuna oturur
		nk.origin += (son - Hk) * kayma                      # kolun yetmediği yerde kalkan ele gelir
		elde = kayma >= 1.0
		var yr := [par_q.inverse() * k0, k0.inverse() * k1, k1.inverse() * (Quaternion(Fk) * (c["q0"] as Quaternion))]
		for i in 3:
			h_[kem[i]] = (_don_q[i] as Quaternion).slerp((yr[i] as Quaternion).slerp(h_[kem[i]], var_), kayma)
		g._burulma_dagit(z, h_[kem[2]], h_)
	elif _gec < 1.0:
		_gec = minf(1.0, _gec + dt / GECIS)
		var w := smoothstep(0.0, 1.0, _gec)
		for i in 3:
			h_[kem[i]] = (_don_q[i] as Quaternion).slerp(h_[kem[i]], w)
	if inis or _gec < 1.0:
		g0 = par_q * (h_[kem[0]] as Quaternion)
		g1 = g0 * (h_[kem[1]] as Quaternion)
		g2 = g1 * (h_[kem[2]] as Quaternion)
		F = Basis(g2 * (c["q0"] as Quaternion).inverse())
	_u = F.y
	_f = F.x
	if z.get("uzat", 1.0) != 1.0:
		z["uzat"] = 1.0
		g._kol_konum(z, 1.0)
	for i: int in h_:
		skel.set_bone_pose_rotation(i, h_[i])
	# Kalkan: tutamak yumruğun içinde (el kemiğinden), eğim tutamağın ekseni çevresinde
	var E: Vector3 = S + g0 * (z["off1"] as Vector3)
	var H: Vector3 = E + g1 * (z["off2"] as Vector3)
	var n_x := nk
	if elde:
		var K := F * Basis(Vector3.UP, eg)
		if inis:
			K = nk.basis.orthonormalized() * (c["B"] as Basis).orthonormalized().inverse()
			K = Basis(Quaternion(K.y.normalized(), F.y.normalized())) * K      # yoldaki bakışıyla, tutamağı yumrukta
		n_x = _kalkan_yer(F, H, K)
	_rel = n_x if kok == bag else n_x * kok.transform.affine_inverse()
	bag.global_transform = gx * _rel
	g._ciz(bag)
	if is_instance_valid(kayis):
		_kayis_yay(1.0 + (tan(eg) - tan(float(c["egim"]))) * KAYIS_YER / maxf(float(c["kayis_z"]), 0.02))
	# Parmaklar tutamakta; KAVRAMAAUDIT kabzayı kalkanın çizilen yerinden ölçer
	var rs := float(ks["r"]) * sc / olc
	if z.get("kv_poz", "") != "guc" or absf(float(z.get("kv_rs", -1.0)) - rs) > 0.0005:
		Kavrama.parmak_yaz(skel, z["kv_b"], "guc", rs, olc)
		z["kv_poz"] = "guc"
		z["kv_rs"] = rs
	z["kv_tur"] = "kalkan"
	z["hedef_w"] = gx * H
	z["ik_bu"] = true
	z["ik_var"] = true
	z["ik_is"] = 2
	if not elde:
		z.erase("kv_t")
	elif GameState.autotest:
		var kw := kok.global_transform
		z["kv_P"] = kw * ((c["B"] as Basis).inverse() * pt)
		z["kv_A"] = (kw.basis * ((c["B"] as Basis).inverse() * Vector3.UP)).normalized()
		z["kv_r"] = float(ks["r"]) * sc
		z["kv_t"] = kare
		z["kv_gx"] = gx
		z["kv_q"] = g2
		z["kv_H"] = H
	_kaydet(kare)


## Tutamağı yumrukta (el çerçevesi F, bilek H), yönü K olan kalkanın iskelet uzayındaki yeri
func _kalkan_yer(F: Basis, H: Vector3, K: Basis) -> Transform3D:
	var B: Basis = c["B"]
	var t := Transform3D((K * B).scaled(Vector3.ONE * (sc / olc)), Vector3.ZERO)
	t.origin = H - F * (c["H0"] as Vector3) - t.basis * (B.inverse() * pt)
	return t


func _kaydet(kare: int) -> void:
	var kem: Array = z["kem"]
	_son_q = [g.skel.get_bone_pose_rotation(kem[0]), g.skel.get_bone_pose_rotation(kem[1]), g.skel.get_bone_pose_rotation(kem[2])]
	_kare = kare


## Yumruk P'de, bilek düz: dirsek ve el çerçevesi F (x ön kol, y tutamak ekseni, z elin sırtı) + kol kemiklerinin küresel
## dönüşleri. İki kemikli çözüm yumruğa dek uzayan ön kolla; menteşe ekseni kolun düzleminde (omuz ve dirsek burulması anatomik)
## ust: tutamağın dik yönü; bak: kalkanın bakışı (ön kol dike yaklaşınca dönüşü o belirler, yoksa el ters dönerdi)
## bilek: P yumruk değil bileğin kendisi (kalkan elden önce geliyorsa el çerçevesi tutamaktan bellidir)
func _kol(S: Vector3, P: Vector3, dirsek: Vector3, ust: Vector3, bak := Vector3.ZERO, bilek := false) -> Array:
	var a: float = z["a"]
	var v := Vector3(float(z["b"]), 0.0, 0.0) - (Vector3.ZERO if bilek else c["H0"] as Vector3)      # dirsekten yumruğa (el çerçevesinde)
	var b := v.length()
	var to := P - S
	var d := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.985)
	var u := to.normalized()
	var ca := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var kut := dirsek - u * dirsek.dot(u)
	kut = kut.normalized() if kut.length() > 0.001 else Vector3.DOWN
	var E := S + u * ca * a + kut * sqrt(1.0 - ca * ca) * a
	var y := (S + u * d - E).normalized()
	var ug := (ust - y * ust.dot(y) - bak.cross(y) * (0.6 * _sx)).normalized()
	var vb := v / b
	var uv := (Vector3.UP - vb * vb.y).normalized()
	var F := Basis(y, ug, y.cross(ug)) * Basis(vb, uv, vb.cross(uv)).inverse()
	F = F.orthonormalized()
	var e := (E - S).normalized()
	var qb: Quaternion = g._qbs
	var men := e.cross(F.x)
	men = men.normalized() if men.length() > 0.02 else F.x.cross(e)
	# Sarkan kolda (üst kol -Y, menteşe -X; Rig) başvuru; d[]: o duruştaki küresel dönüşler
	var B0 := Basis(-men, -e, (-men).cross(-e))
	var d0: Quaternion = z["d"][0]
	var g0 := (Quaternion(B0.orthonormalized()) * qb * d0).normalized()
	var g1 := g0 * (d0.inverse() * (z["d"][1] as Quaternion))
	return [F, g0, (Quaternion((g1 * (z["off2"] as Vector3)).normalized(), F.x) * g1).normalized(), E]


# ----------------------------------------------------------------------------------------------------------- model başına bir kez

func _coz(tur: String) -> Dictionary:
	var b: Dictionary = z["kv_b"]
	var rs := float(ks["r"]) * sc / olc
	var h := Kavrama.el_hedef(b, Vector3.ZERO, Vector3.UP, Vector3.RIGHT, rs, olc, Vector3.FORWARD)
	var o := {"H0": h[0], "q0": h[1]}
	var ye := _yen_kesit()
	if ye.is_empty():
		return {}
	# En küçük eğim: ön kolun ekseni boyunca yenin kalkana bakan yüksekliği + PAY arka yüzün gerisinde
	var H0: Vector3 = (h[0] as Vector3) * olc
	var bb := float(z["b"]) * olc
	var ar: Array = ks["arka"]
	var P: Vector3 = pt * sc
	var yk: PackedFloat32Array = ye["sirt"]
	var eg := 0.05
	while eg < 0.85:
		var en := INF
		for i in yk.size():
			var t := (i + 0.5) * OLC_ADIM                      # dirsekten (m)
			if t > bb + 0.02:
				break
			# noktanın el çerçevesindeki yeri (tutamağa göre): x = H0.x - (b - t), z = H0.z + yükseklik
			var px := H0.x - (bb - t)
			var pz := H0.z + yk[i]
			var X := (P.x + px * cos(eg) - pz * sin(eg)) / sc      # K çerçevesi (Basis(UP, eg)^-1)
			var Z := P.z + px * sin(eg) + pz * cos(eg)
			if (float(ks["x0"]) - X) / OLC_ADIM > ar.size() - 0.5:
				continue                                         # kalkanın kenarının ötesinde
			en = minf(en, _arka(X) - Z)
		if en >= PAY:
			break
		eg += 0.01
	o["egim"] = eg
	_kayis_kur(o, ye, H0, bb, eg, P)
	o["poz"] = _pozlar(o, ye)
	if OS.has_environment("KALKANDBG"):
		print("KOLKALKAN %s %s sc=%.2f egim=%.1f H0=%s b=%.3f sirt=%s" % [g.ad, tur, sc, rad_to_deg(eg), H0, bb, ye["sirt"]])
	return o


## Kalkanın arka yüzü (m), K'nin X'inde (ölçeksiz)
func _arka(X: float, Y := 0.0) -> float:
	var ar: Array = ks["arka"]
	if ks == KALKAN["osm"]:
		X = -sqrt(X * X + Y * Y)      # yuvarlak çanak
	var k := clampf((float(ks["x0"]) - X) / OLC_ADIM, 0.0, ar.size() - 1.001)
	return lerpf(float(ar[int(k)]), float(ar[int(k) + 1]), k - int(k)) * sc


## Pozlar modelin göğsüne, karnına ve böğrüne göre: ön kol ve yen gövdenin önünde kalacak kadar ileri alınır, yetmezse dirsek
## yana açılır (kalın kaftan). Gövdenin önü: 4 cm'lik hücrelerde en ileri z ("govde")
func _pozlar(o: Dictionary, ye: Dictionary) -> Dictionary:
	var r := {}
	var L := (float(z["a"]) + float(z["b"])) * olc
	var c0 := c
	c = o
	for h: String in POZ:
		var en := INF
		for k in 5:
			var p: Array = (POZ[h] as Array).duplicate()
			p[1] = (p[1] as Vector3) + Vector3(0.16 * k, 0, 0)
			var top := 0.0
			var kal := Vector2.ZERO
			for n in 4:
				kal = _govde_gir(ye, p, L)
				var ek := minf(kal.x, GOVDE_PAY - top)
				if ek <= 0.002:
					break
				top += ek
				p[0] = (p[0] as Vector3) + Vector3(0, 0, ek / L)
			var puan := kal.y + 0.004 * k
			if puan < en - 0.002:
				en = puan
				r[h] = p
				if OS.has_environment("KALKANDBG"):
					print("KOLKALKAN poz %s k=%d ileri=%.1f kalan=%.1f/%.1f cm" % [h, k, top * 100.0, kal.x * 100.0, kal.y * 100.0])
			if kal.y < 0.004:
				break
	c = c0
	return r


## Ön kolun iç yanı gövdeye ne kadar giriyor: [en çok, dilim ortalaması x 4] (m)
func _govde_gir(ye: Dictionary, p: Array, L: float) -> Vector2:
	var on: PackedFloat32Array = ye["govde"]
	var ic: PackedFloat32Array = ye["ic"]
	var al: PackedFloat32Array = ye["alt"]
	var a0: Vector3 = p[0]
	var a1: Vector3 = p[1]
	# gövde uzayı (m): omuz başlangıçta, +x içeri, z ileri
	var kn := _kol(Vector3.ZERO, Vector3(-a0.x, a0.y, a0.z) * L / olc, Vector3(-a1.x, a1.y, a1.z), Vector3.UP)
	var E: Vector3 = (kn[3] as Vector3) * olc
	var F: Basis = kn[0]
	var en := 0.0
	var top := 0.0
	var n := ic.size() - 6
	for i in range(0, n, 2):
		var q := E + F.x * ((i + 0.5) * OLC_ADIM)
		var e := 0.0
		for w: Vector2 in [Vector2(0.85, 0.0), Vector2(0.6, 0.6)]:
			var u := q - F.z * ic[i] * w.x - F.y * al[i] * w.y
			var bi := int(floorf(u.y / 0.04)) + 20
			var xi := int(floorf(u.x / 0.04)) + 3
			if bi >= 0 and bi < 30 and xi >= 0 and xi < 12 and on[bi * 12 + xi] > -0.5:
				e = maxf(e, on[bi * 12 + xi] - u.z)
		e = minf(e, 0.12)
		en = maxf(en, e)
		top += e
	return Vector2(en, top * 8.0 / n)


## Çizilen yenin kesiti (dinlenme ağı): ön kol boyunca 2 cm'lik dilimlerde elin sırtına ("sirt"), avuca ("ic"), başparmak ("ust")
## ve serçe ("alt") yanına yükseklik (m) + gövdenin önü ("govde": 4 x 4 cm'lik hücrelerde omuza göre en ileri z; 30 yükseklik x 12 en)
func _yen_kesit() -> Dictionary:
	var ky := "%s|%.2f" % [g.ad, olc]
	if _yen.has(ky):
		return _yen[ky]
	var t0 := Time.get_ticks_usec()
	var skel: Skeleton3D = g.skel
	var kem: Array = z["kem"]
	var b: Dictionary = z["kv_b"]
	var y := skel.get_bone_name(kem[0]).substr(0, 2)
	var E := skel.get_bone_global_rest(kem[1]).origin
	var H := skel.get_bone_global_rest(kem[2]).origin
	var S := skel.get_bone_global_rest(kem[0]).origin
	var f := (H - E).normalized()
	var m := -(b["n0"] as Vector3)
	m = (m - f * m.dot(f)).normalized()
	var u := (b["k0"] as Vector3)
	u = (u - f * u.dot(f) - m * u.dot(m)).normalized()
	var kat := float(z["b"]) / maxf(E.distance_to(H), 0.001)      # kol uzatması (kemik konumu ölçekli)
	var n := int(ceilf(E.distance_to(H) * olc * kat / OLC_ADIM)) + 6
	var o := {}
	for k in ["sirt", "ic", "ust", "alt"]:
		var a := PackedFloat32Array()
		a.resize(n)
		o[k] = a
	var si: PackedFloat32Array = o["sirt"]
	var ic: PackedFloat32Array = o["ic"]
	var us: PackedFloat32Array = o["ust"]
	var al: PackedFloat32Array = o["alt"]
	var gv := PackedFloat32Array()
	gv.resize(360)
	gv.fill(-1.0)
	var R: Basis = Basis(g._qbs as Quaternion)      # iskelet -> gövde
	var dis := 1.0 if (R * S).x > 0.0 else -1.0
	for ch in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var sin_ := PackedByteArray()
		var bx: Array[Transform3D] = []
		for j in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(j)
			if bi < 0:
				bi = skel.find_bone(mi.skin.get_bind_name(j))
			bx.append(skel.get_bone_global_rest(maxi(bi, 0)) * mi.skin.get_bind_pose(j))
			var nm := skel.get_bone_name(maxi(bi, 0))
			sin_.append(1 if nm.begins_with(y + "Forearm") or nm == y + "Hand" or nm.begins_with(y + "Yen") else (2 if nm.begins_with("Spine") or nm in ["Hip", "Pelvis", "Waist"] else 0))
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			if arr.size() <= Mesh.ARRAY_WEIGHTS or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array) or not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var bpv := bo.size() / maxi(v.size(), 1)
			for i in v.size():
				var bj := bo[i * bpv]
				var cl := sin_[bj]
				if cl == 0:
					continue
				var p := bx[bj] * v[i]
				if cl == 1:
					p -= E
					var t := p.dot(f) * kat
					var k := int(t * olc / OLC_ADIM)
					if t < 0.0 or k >= n:
						continue
					var hm := p.dot(m) * olc
					var hu := p.dot(u) * olc
					if hm > si[k]:
						si[k] = hm
					if -hm > ic[k]:
						ic[k] = -hm
					if hu > us[k]:
						us[k] = hu
					if -hu > al[k]:
						al[k] = -hu
				else:
					var q := R * (p - S) * olc
					var xi := int(floorf(-q.x * dis / 0.04)) + 3
					var k := int(floorf(q.y / 0.04)) + 20
					if k >= 0 and k < 30 and xi >= 0 and xi < 12 and q.z > gv[k * 12 + xi]:
						gv[k * 12 + xi] = q.z
	var var_mi := 0
	for i in n:
		var_mi += 1 if si[i] > 0.0 else 0
	if var_mi < 4:
		return {}
	# Köşesiz dilim (seyrek ağ): komşularından
	for a: PackedFloat32Array in [si, ic, us, al]:
		_doldur(a)
	# Dirsek yarısında deri üst kolun dönüşünü izler: yön belirsiz, en kalın yan sayılır
	for i in n:
		var w := clampf(1.0 - float(i) / (n * 0.55), 0.0, 1.0)
		var r := maxf(maxf(si[i], ic[i]), maxf(us[i], al[i]))
		si[i] = lerpf(si[i], r, w)
		ic[i] = lerpf(ic[i], r, w)
	o["sirt"] = si
	o["ic"] = ic
	o["ust"] = us
	o["alt"] = al
	o["govde"] = gv
	_yen[ky] = o
	if OS.has_environment("KALKANDBG"):
		print("KOLKALKAN kesit %s %.1f ms" % [g.ad, (Time.get_ticks_usec() - t0) / 1000.0])
	return o


static func _doldur(a: PackedFloat32Array) -> void:
	var son := -1
	for i in a.size():
		if a[i] <= 0.0:
			continue
		for j in range(son + 1, i):
			a[j] = a[i] if son < 0 else lerpf(a[son], a[i], float(j - son) / (i - son))
		son = i
	for j in range(son + 1, a.size() if son >= 0 else 0):
		a[j] = a[son]


# ------------------------------------------------------------------------------------------------------------------ kayış ve tutamak

## Ön kolun geçtiği deri kayış: KAYIS_YER'de yenin çevresinden dolanır, iki ucu arka yüze perçinli. Tutamağın çerçevesinde (K
## eksenleri, başlangıcı tutamak), kalkan düğümünün biriminde; ~220 üçgen, tek yüzey
func _kayis_kur(o: Dictionary, ye: Dictionary, H0: Vector3, bb: float, eg: float, P: Vector3) -> void:
	var t := bb - KAYIS_YER - H0.x
	var k := clampi(int(t / OLC_ADIM), 1, (ye["ic"] as PackedFloat32Array).size() - 2)
	var en := func(ad: String) -> float:
		var a: PackedFloat32Array = ye[ad]
		return maxf(a[k - 1], maxf(a[k], a[k + 1]))
	var xc := -KAYIS_YER * cos(eg) - H0.z * sin(eg)
	var zc := -KAYIS_YER * sin(eg) + H0.z * cos(eg)
	var zust: float = zc - float(en.call("ic")) - 0.004
	var yu: float = float(en.call("ust")) + 0.006
	var ya: float = minf(float(en.call("alt")), float(en.call("ust")) * 1.2) + 0.006
	var yc := H0.y + (yu - ya) * 0.5
	var yr := (yu + ya) * 0.5
	var ark := func(y: float) -> float: return _arka((P.x + xc) / sc, (P.y + y) / sc) - P.z - 0.003      # arka yüz (tutamağa göre)
	var zb: float = ark.call(yc)
	var zb2: float = _arka((P.x + xc - 0.018) / sc, (P.y + yc) / sc) - P.z - 0.003
	var egr := (zb - zb2) / 0.018
	var en2 := 0.019                              # yarı genişlik
	var f := Vector3(cos(eg), 0.0, sin(eg))
	var fp := Vector3(1.0, 0.0, egr).normalized()
	# Yol: [nokta, genişlik yönü, dış normal, boy]
	var yol: Array = []
	for i in 3:
		yol.append([Vector3(xc, yc + yr + 0.036 - i * 0.012, float(ark.call(yc + yr + 0.036 - i * 0.012)) - (0.003 if i == 2 else 0.0)), fp, Vector3(0, 0.25 if i == 2 else 0.0, -1.0)])
	var n := 14
	for i in n + 1:
		var a := PI * i / n
		var ca := cos(a)
		var sa := sin(a)
		var y := yc + yr * signf(ca) * pow(absf(ca), 0.72)
		var zz := lerpf(float(ark.call(y)), zust, pow(sa, 0.72))
		var w := smoothstep(0.0, 0.5, sa)
		yol.append([Vector3(xc, y, zz), fp.lerp(f, w).normalized(), Vector3(0.0, ca, -maxf(sa, 0.12))])
	for i in 3:
		yol.append([Vector3(xc, yc - yr - 0.012 - i * 0.012, float(ark.call(yc - yr - 0.012 - i * 0.012)) - (0.003 if i == 0 else 0.0)), fp, Vector3(0, -0.25 if i == 0 else 0.0, -1.0)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boy := 0.0
	var hal: Array = []
	for i in yol.size():
		var p: Vector3 = yol[i][0]
		if i > 0:
			boy += p.distance_to(yol[i - 1][0])
		var w: Vector3 = yol[i][1]
		var N: Vector3 = (yol[i][2] as Vector3).normalized()
		N = (N - w * N.dot(w)).normalized()
		# Kesit: iç yüz, pahlı iki kenar, hafif bombeli dış yüz
		var ks_ := [[-en2, 0.0, 0.0, -0.8], [-en2 * 0.86, 0.0035, 0.1, -0.35], [0.0, 0.0045, 0.5, 0.0], [en2 * 0.86, 0.0035, 0.9, 0.35], [en2, 0.0, 1.0, 0.8]]
		var hl: Array = []
		for e: Array in ks_:
			hl.append([p + w * float(e[0]) + N * float(e[1]), (N * (1.0 - absf(float(e[3]))) + w * float(e[3])).normalized(), Vector2(float(e[2]), boy / 0.08)])
		hal.append(hl)
	var kos := func(v: Array, nn: Vector3) -> void:
		st.set_normal(nn)
		st.set_uv(Vector2((v[2] as Vector2).x * 0.77 + 0.015, (v[2] as Vector2).y))
		st.set_color(Color(0.30, 0.19, 0.12))
		st.add_vertex((v[0] as Vector3) / sc)
	for i in hal.size() - 1:
		for j in 4:
			var a: Array = hal[i][j]
			var b: Array = hal[i][j + 1]
			var c1: Array = hal[i + 1][j + 1]
			var d: Array = hal[i + 1][j]
			for v: Array in [a, b, c1, a, c1, d]:
				kos.call(v, v[1])
		# iç yüz (koyu kenar şeridi)
		var a2: Array = hal[i][0]
		var b2: Array = hal[i][4]
		var c2: Array = hal[i + 1][4]
		var d2: Array = hal[i + 1][0]
		for v: Array in [a2, c2, b2, a2, d2, c2]:
			kos.call([v[0], v[1], Vector2(0.06, (v[2] as Vector2).y)], -(v[1] as Vector3))
	# Perçinler (uçlarda ikişer): dokunun demir şeridi (u > 0,8)
	for s: float in [1.0, -1.0]:
		for q: float in [-0.5, 0.5]:
			var m := Vector3(xc, yc + s * (yr + 0.027), float(ark.call(yc + s * (yr + 0.027))) - 0.0048) + fp * en2 * q
			var r1 := 0.0052
			for i in 6:
				var a0 := TAU * i / 6.0
				var a1 := TAU * (i + 1) / 6.0
				var e0 := fp * cos(a0) + Vector3(0, sin(a0), 0)
				var e1 := fp * cos(a1) + Vector3(0, sin(a1), 0)
				var ha := [[m + e0 * r1 + Vector3(0, 0, 0.002), e0], [m + e1 * r1 + Vector3(0, 0, 0.002), e1], [m + e1 * r1 * 0.55 - Vector3(0, 0, 0.0022), (e1 - Vector3(0, 0, 1.2)).normalized()],
					[m + e0 * r1 * 0.55 - Vector3(0, 0, 0.0022), (e0 - Vector3(0, 0, 1.2)).normalized()], [m - Vector3(0, 0, 0.0032), Vector3(0, 0, -1)]]
				for x: int in [0, 2, 1, 0, 3, 2, 3, 4, 2]:
					st.set_normal(ha[x][1])
					st.set_uv(Vector2(0.9, 0.5))
					st.set_color(Color(0.30, 0.19, 0.12))
					st.add_vertex((ha[x][0] as Vector3) / sc)
	st.index()
	var ag := st.commit()
	ag.surface_set_material(0, _deri())
	o["kayis"] = ag
	o["kayis_z"] = zb - zust
	o["kayis_u"] = zb                             # uçların (arka yüzün) derinliği: gerilirken yerinde kalır


static var _deri_m: Material = null

## Kayışın derisi: iki kenarında dikiş, ortası aşınmış koyu kahve; sağdaki şerit perçin demiri (kodla, bir kez, 40x128)
static func _deri() -> Material:
	if _deri_m != null:
		return _deri_m
	var im := Image.create(40, 128, false, Image.FORMAT_RGB8)
	var gur := FastNoiseLite.new()
	gur.seed = 1453
	gur.frequency = 0.09
	for y in 128:
		for x in 32:
			var u := (x + 0.5) / 32.0
			var n1 := gur.get_noise_2d(x * 1.6, y) * 0.5 + gur.get_noise_2d(x * 5.0 + 90.0, y * 4.0) * 0.35
			var k := 0.92 + n1 * 0.45
			var ken := minf(u, 1.0 - u)
			if ken < 0.09:
				k *= 0.52                      # kesik kenar
			elif ken < 0.2 and ken > 0.13:
				k *= 1.75 if y % 9 < 5 else 0.6      # dikiş
			else:
				k *= 1.0 + 0.22 * smoothstep(0.2, 0.5, ken)
			var r := Color(0.30, 0.185, 0.115) * k
			im.set_pixel(x, y, Color(clampf(r.r, 0, 1), clampf(r.g, 0, 1), clampf(r.b, 0, 1)))
		for x in range(32, 40):
			im.set_pixel(x, y, Color(0.45, 0.45, 0.47))
	im.generate_mipmaps()
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = ImageTexture.create_from_image(im)
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_deri_m = Kavrama._malzeme(sm)
	return _deri_m


## Kolun eğimi değişince (siperde kalkan öne döner) kayış o kadar gevşer/gerilir; boş kayış arka yüze yatar
func _kayis_yay(k: float) -> void:
	if is_instance_valid(kayis) and absf(_kk_z - k) > 0.01:
		_kk_z = k
		var Bi: Basis = (c["B"] as Basis).inverse()
		kayis.transform = Transform3D(Bi, Bi * pt) * Transform3D(Basis.from_scale(Vector3(1, 1, k)), Vector3(0, 0, float(c["kayis_u"]) / sc * (1.0 - k)))


## Tutamak yumruğa göre uzar (aynı ağ, aynı doku; ağ paylaşılır): Bizans kalkanının kulpu arka yüze 2 cm yapışık modellenmişti
## (ne el ne ön kol sığıyor); 0,8 ölçekli asker kalkanında kulp da küçülüyor, eklemler levhaya giriyordu
func _tutamak_uzat(k: Node3D, B: Basis) -> void:
	var P0: Vector3 = ks["P"]
	var dip := float(ks["dip"])
	var kz := (-pt.z - dip) / (-P0.z - dip)
	var boy := float(ks["boy"])
	var uz := float(ks["uz"])
	if absf(kz - 1.0) < 0.02 and uz == 1.0:
		return
	for ch in ((k.get_meta("gderi_silah") as Array)[0] as Node).find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi.mesh == null or mi.mesh.has_meta("kulp"):
			continue
		var key := "%d|%.2f" % [mi.mesh.get_instance_id(), kz]
		if not _ag.has(key):
			var xf := Transform3D(B, Vector3.ZERO) * k.global_transform.affine_inverse() * mi.global_transform
			var ti := xf.affine_inverse()
			var ya := ArrayMesh.new()
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for i in v.size():
					var p := xf * v[i]
					if absf(p.x - P0.x) > 0.038 or absf(p.y - P0.y) > boy or p.z > -dip or p.z < P0.z - 0.03:
						continue
					p.z = lerpf(p.z, -dip + (p.z + dip) * kz, smoothstep(dip, dip + 0.01, -p.z))
					p.y = P0.y + (p.y - P0.y) * uz
					v[i] = ti * p
				arr[Mesh.ARRAY_VERTEX] = v
				ya.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				ya.surface_set_material(si, mi.mesh.surface_get_material(si))
			ya.set_meta("kulp", true)
			_ag[key] = ya
		mi.mesh = _ag[key]

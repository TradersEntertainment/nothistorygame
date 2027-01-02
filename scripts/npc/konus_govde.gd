extends RefCounted
## CANLI GÖVDE (ortak parça): konuşan, bekleyen ve yürüyen kişinin gövdesi, omzu, kalçası ve başı donuk durmaz. Bütün ayarlar aşağıdaki
## tablolarda; Person/Soldier olan herkese GDeri ve Rig üzerinden kendiliğinden uygulanır (bölüm ya da dönem koşulu yazılmaz).
## Kullanım: GDeri kişi başına bir Govde kurar (klibin gövdesi bebek katmanında da görünür). Başka oyunda yalnız tablolar değişir.

## ---- 1) KLİP GÖVDESİ -------------------------------------------------------------------------------------------------
## Bebek katmanında (konuşma, eldeki eşya, silah) bel, omurga ve köprücük dinlenme pozuna çivileniyordu: kollar oynuyor, gövde kütük
## gibi duruyordu. Klibin o karedeki gövdesi artık orada da görünür. Sapma ikiye ayrılır: klibin ORTALAMASI (duruş; iki omza aynı
## payla, sınırsız: tek yanlı pay omzu eğri bırakıyordu) ve SALINIMI (canlılık; paylı ve sınırlı). GDERI_KLIPGOVDE0=1: eskisi
static var KLIP_GOVDE := not OS.has_environment("GDERI_KLIPGOVDE0")
## [omurga, omuz ortalaması, eli boş omzun salınımı, eşyalı omzun salınımı]
## (ilk ikisi eşit: omurga eksik, köprücük tam uygulanınca klibin birbirini götüren iki yatması omzu eğri bırakıyordu)
const PAY_KONUS := [0.85, 0.85, 1.0, 0.3]
const PAY_ESYA := [0.6, 0.6, 0.8, 0.3]
const PAY_OKU := [0.3, 0.3, 0.3, 0.3]
const PAY_KALKAN := [0.35, 0.35, 0.8, 0.3]
## Gövdesi klipten gelebilen etkinlikler; listede olmayan iş, oturma, çömelme, yatma, binicilik ve taşıma hiç almaz
const AKT := ["", "arms_folded", "hands_behind", "hand_in_coat", "goge_bak", "sohbet_el", "sohbet_iki_el", "goge_isaret"]
const YOK_IM := ["climber", "corpse", "no_ground", "airborne", "yigilma", "grip_lean", "shoulder_load", "geri_yuru"]
const SURE := 0.45             # sn, payın açılıp kapanması
const KILIT_TUT := 2.5         # sn, kısa tepkide önceki pay korunur; uzun kilitte söner
const Sira := preload("res://scripts/npc/kisi_sirasi.gd")
const UZAK := 2                # GDeri._seyrek bundan büyükse (yaklaşık 22 m) kapalı
const DON_EN := 0.14           # rad, salınımın dikey dönüşü
const EGIL_EN := 0.30          # rad, salınımın eğilmesi; jestin gövde payıyla toplamı da bunu aşmaz
const ERIM := Vector2(0.95, 1.0)      # eşyayı tutan kol erimine yaklaşınca omurga payı 1'den 0'a iner (kol uzamasın)
const KEM := ["Waist", "Spine01", "Spine02"]
const DUZEY := 0.8             # klibin ortalamasında bir omuz öbüründen alçaksa farkın köprücüklerle giderilen payı (eğri omuz)


## Klip başına ortalama sapma [bel, alt omurga, üst omurga, sol köprücük, sağ köprücük] (köprücük göğse göre). GDeri._olc_anim çağırır:
## iskelette klibin bir örneği var, top biriktirilir
static func ornek(g, top: Array) -> void:
	var o := _oku(g)
	if o.is_empty():
		return
	if top.is_empty():
		for q: Quaternion in o:
			top.append([q, Vector4(q.x, q.y, q.z, q.w)])
		return
	for i in 5:
		var q: Quaternion = o[i]
		if q.dot(top[i][0]) < 0.0:
			q = -q
		top[i][1] += Vector4(q.x, q.y, q.z, q.w)


static func ortala(g, top: Array) -> Array:
	var o: Array = []
	for t: Array in top:
		var v: Vector4 = t[1]
		o.append(Quaternion(v.x, v.y, v.z, v.w).normalized())
	o.append_array([o[3], o[4]])      # 5, 6: düzlenmiş köprücük duruşu; salınım ham ortalamadan (3, 4) ölçülür
	_duzle(g, o)
	return o


## Ortalama duruşta köprücükleri göğse göre düzler (biri iner, öbürü kalkar): klipte göğsün yatışını karşılıyorlardı, o yatışın
## ortalaması bebek katmanında silindiği için (KALCA_YOL) tek başına kalıp omzu eğri bırakıyorlardı
static func _duzle(g, o: Array) -> void:
	var kem := kemik(g)
	if kem.is_empty() or o.size() < 7:
		return
	var yan: Vector3 = (g._qbs.inverse() * Vector3.RIGHT).normalized()
	var yuk: Vector3 = (g._qbs.inverse() * Vector3.UP).normalized()
	var u: Array = []       # [omuz ucunun göğse göre yeri, köprücükten omuza] (göğüs dinlenme yönünde)
	for k in [3, 4]:
		var kr: Vector3 = (g._grest[kem[k]] as Transform3D).origin
		var kol: int = g._b["L_Upperarm" if k == 3 else "R_Upperarm"]
		var v: Vector3 = (o[k] as Quaternion) * ((g._grest[kol] as Transform3D).origin - kr)
		u.append([kr + v, v])
	var fark := ((u[0][0] as Vector3) - (u[1][0] as Vector3)).dot(yuk)
	var en := absf((u[0][1] as Vector3).dot(yan)) + absf((u[1][1] as Vector3).dot(yan))
	if en < 0.0001:
		return
	var a := clampf(fark * DUZEY / en, -0.10, 0.10)
	for k in [3, 4]:
		var eks := yuk.cross((u[k - 3][1] as Vector3).normalized()).normalized()      # +: omuz iner
		o[k + 2] = (Quaternion(eks, a if k == 3 else -a) * (o[k] as Quaternion)).normalized()


## Beş kemiğin sırası (g._kg_i) ve dinlenme dönüşünün tersi (g._kg_dq); iskelet beklenen kurulumda değilse boş
static func kemik(g) -> PackedInt32Array:
	if g._kg_bak:
		return g._kg_i
	g._kg_bak = true
	var sk: Skeleton3D = g.skel
	var l := PackedInt32Array()
	for nm: String in KEM + ["L_Clavicle", "R_Clavicle"]:
		l.append(sk.find_bone(nm))
	if l.has(-1) or sk.get_bone_parent(l[1]) != l[0] or sk.get_bone_parent(l[2]) != l[1] or sk.get_bone_parent(l[3]) != l[2] or sk.get_bone_parent(l[4]) != l[2]:
		return g._kg_i
	for i in l:
		g._kg_dq.append(Quaternion((g._grest[i] as Transform3D).basis.orthonormalized()).inverse())
	g._kg_i = l
	return l


## İskeletin şu anki pozundan beş sapma (iskelet uzayı; dinlenmeden dönüş)
static func _oku(g) -> Array:
	var sk: Skeleton3D = g.skel
	var kem := kemik(g)
	if kem.is_empty():
		return []
	var q := Quaternion.IDENTITY
	var i := sk.get_bone_parent(kem[0])
	while i >= 0:
		q = sk.get_bone_pose_rotation(i) * q
		i = sk.get_bone_parent(i)
	var o: Array = []
	for k in 3:
		q = q * sk.get_bone_pose_rotation(kem[k])
		o.append((q * (g._kg_dq[k] as Quaternion)).normalized())
	var gogus: Quaternion = (o[2] as Quaternion).inverse()
	for k in [3, 4]:
		o.append((gogus * q * sk.get_bone_pose_rotation(kem[k]) * (g._kg_dq[k] as Quaternion)).normalized())
	return o


## Yumuşak sınır: küçük açıda aynen, sınıra yaklaşırken yavaşlar (klip sınıra yapışıp donmaz)
static func _yum(a: float, en: float) -> float:
	return en * tanh(a / en)


## Dönüşü dikey eksen çevresindeki dönme ile eğilmeye ayırıp ikisini de sınırlar
static func sinirla(q: Quaternion, yuk: Vector3) -> Quaternion:
	if q.w < 0.0:
		q = -q
	var p := yuk * Vector3(q.x, q.y, q.z).dot(yuk)
	var tw := Quaternion(p.x, p.y, p.z, q.w)
	tw = tw.normalized() if tw.length() > 0.001 else Quaternion.IDENTITY
	var sw := q * tw.inverse()
	if sw.w < 0.0:
		sw = -sw
	var a := 2.0 * atan2(Vector3(tw.x, tw.y, tw.z).dot(yuk), tw.w)
	var e := sw.get_angle()
	if e > 0.0001:
		sw = Quaternion.IDENTITY.slerp(sw, _yum(e, EGIL_EN) / e)
	return sw * Quaternion(yuk, _yum(a, DON_EN))


var g                                  # GDeri
var pay := Vector4.ZERO                # omurga, omuz ortalaması, "l" omzu, "r" omzu
var _bas := Vector4.ZERO
var _hed := Vector4.ZERO
var _t := 1.0
var _kilit := 0.0
var _erim := 1.0
var _an := "?"
var _ort0: Array = []
var ort: Array = []                    # çalan klibin ortalaması (klip geçişiyle birlikte karışır); ortala()'nın düzeni
var ham: Array = []                    # klibin düzeltilmemiş gövdesi
var _duz: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]      # düzeltmeler (denge, doğal duruş, klip eğimi)
var egim := 0.0                        # üst omurgada uygulanan salınım (rad)
var ilk := true


func _init(gd) -> void:
	g = gd


func canli() -> bool:
	return pay != Vector4.ZERO or _hed != Vector4.ZERO


## Kişinin bu karedeki payı
func _hedef(dt: float) -> Vector4:
	var rig = g.rig
	var kisi = g.kisi
	if g._wa <= 0.0 or g._seyrek > UZAK or (g._dis_t > 0.0 and not g._zorla):
		return Vector4.ZERO
	if not rig.activity in AKT or rig.shield_up > 0 or rig.beam_arm or rig.tuck_l or not rig._durus.is_empty() or g._halat_var():
		return Vector4.ZERO
	for m: String in YOK_IM:
		if kisi.has_meta(m):
			return Vector4.ZERO
	var odak = kisi.get("work_focus")
	if odak != null and int(odak) > 0:
		return Vector4.ZERO
	# Bir şey gösterenin (hold_item) kendi kilidi gövdeyi durdurmaz; elden ele verirken durur
	var gost: bool = is_instance_valid(rig._held) and not rig._held_read and not rig._held.has_meta("devir_q") \
		and not rig._held.has_meta("gd_devir") and kisi.get("_devir_veren") != true
	if rig.lock - rig.emote_govde - int(gost) > 0:
		_kilit += dt
		return _hed if _kilit < KILIT_TUT else Vector4.ZERO
	_kilit = 0.0
	var l: bool = rig._holding[0] or rig.arm_shield != null
	var r: bool = rig._holding[1]
	var p: Array = PAY_KONUS
	if rig._held_read:
		p = PAY_OKU
	elif rig.arm_shield != null:
		p = PAY_KALKAN
	elif l or r or kisi.has_meta("armed"):
		p = PAY_ESYA
	var bos: float = PAY_KONUS[2] if kisi.get("talking") == true or kisi.get("chatting") == true else p[2]
	return Vector4(p[0], p[1], p[3] if l else bos, p[3] if r else bos)


## Saf klip katmanı: gövde bütünüyle klibin, bebek katmanına girerken pay oradan başlar
func klipte() -> void:
	pay = Vector4.ONE
	_hed = Vector4.ONE
	_bas = Vector4.ONE
	_t = 1.0
	_erim = 1.0
	ilk = false


func ilerle(dt: float) -> void:
	var h := _hedef(dt)
	if not h.is_equal_approx(_hed):
		_bas = pay
		_hed = h
		_t = 0.0
	if ilk or g._zorla:
		_t = 1.0
		ilk = false
	_t = minf(_t + dt / SURE, 1.0)
	pay = _bas.lerp(_hed, smoothstep(0.0, 1.0, _t)) if _t < 1.0 else _hed
	var e := 0.0
	for z: Dictionary in g._zincir:
		if z["tur"] == "kol":
			e = maxf(e, float(z.get("kg_e", 0.0)))
	_erim = move_toward(_erim, 1.0 - smoothstep(ERIM.x, ERIM.y, e), dt / 0.8)


## Klip bu karede iskelete yazıldı, düzeltmeler henüz yok
func oku_ham() -> void:
	var o: Array = _oku(g)
	if o.is_empty():
		return
	ham = o
	var an: String = g._anim
	var tab = g._hip_ort.get("@gvd_" + an, [])
	if (tab as Array).size() < 7:
		tab = ham + [ham[3], ham[4]]
	if ort.is_empty():
		ort = (tab as Array).duplicate()
		_ort0 = ort.duplicate()
		_an = an
	if an != _an:
		_ort0 = ort.duplicate()
		_an = an
	var k: float = 1.0 if g._ho_s <= 0.0 else clampf(g._ho_t / g._ho_s, 0.0, 1.0)
	for i in 7:
		ort[i] = (_ort0[i] as Quaternion).slerp(tab[i], k)


## Düzeltmeler de yazıldı: ham gövdeden farkları
func oku_duz() -> void:
	var o: Array = _oku(g)
	if o.is_empty() or ham.is_empty():
		return
	for i in 3:
		_duz[i] = ((o[i] as Quaternion) * (ham[i] as Quaternion).inverse()).normalized()


## k'inci omurga kemiğinin dinlenmeden dönüşü (iskelet uzayı)
func omurga(k: int, yuk: Vector3) -> Quaternion:
	if ham.is_empty():
		return Quaternion.IDENTITY
	var p := pay.x * _erim
	var s := sinirla((ham[k] as Quaternion) * (ort[k] as Quaternion).inverse(), yuk)
	if k == 2:
		egim = s.get_angle() * p
	return Quaternion.IDENTITY.slerp(_duz[k], p) * Quaternion.IDENTITY.slerp(s, p) * Quaternion.IDENTITY.slerp(ort[k], p)


## Köprücüğün göğse göre dönüşü (yan: "l"/"r" bebeğin kolu; k: 3 ya da 4, kemiğin sırası)
func omuz(k: int, yan: String, yuk: Vector3) -> Quaternion:
	if ham.is_empty():
		return Quaternion.IDENTITY
	var s := sinirla((ham[k] as Quaternion) * (ort[k] as Quaternion).inverse(), yuk)
	return Quaternion.IDENTITY.slerp(s, pay.z if yan == "l" else pay.w) * Quaternion.IDENTITY.slerp(ort[k + 2], pay.y)


## ---- 3) AĞIRLIK KLİPTEN ----------------------------------------------------------------------------------------------
## Boşta klibinde kalça yatayda kilitli, üstüne gövdeden habersiz yavaş bir sinüs ekleniyordu: kalça ile gövde ayrı şeyler yapıyordu.
## Kalçanın yan yolu artık çalan klibin kendi yolu (ayak ortasına göre, -1..1'e ölçeklenmiş); ayak evleri, dizler ve kayma genliği
## (GDeri.DOGAL_SAL) aynı. Gövdenin yana yatışından yalnız klibin ORTALAMASI çıkarılır, salınımı kalır. GDERI_KALCAYOL0=1: eskisi
static var KALCA_YOL := not OS.has_environment("GDERI_KALCAYOL0")
const YAN_PAY := 0.5                    # ağırlığın kişinin kendi yanında duran payı
const YOL_PAY := 0.8                    # klip yolunun payı
const YOL_HIZ := 2.0                    # 1/sn, kaymanın en çok hızı (0,046 m x 2 = 9 cm/sn)
const YAT_EN := 0.06                    # rad, omuz çizgisinin yana yatması yumuşak olarak burada durur (klip + ağırlık birlikte)
const YOL_ERI := 1.0                    # sn, klip değişince farkın erimesi
const ROL_PAY := 0.5                    # GDeri.DOGAL_ROL çarpanı (gövdenin yatışı artık klipten de geliyor)


## Klibin bir örneği: kalçanın iki ayağın ortasına göre yan yeri ve omuzların yana yatışı (model birimi, rad)
static func yol_ornek(g, top: Array) -> void:
	var sk: Skeleton3D = g.skel
	var yan: Vector3 = (g._qbs.inverse() * Vector3.RIGHT).normalized()
	var yuk: Vector3 = (g._qbs.inverse() * Vector3.UP).normalized()
	var hip := sk.get_bone_global_pose(g._hip_i).origin
	var a := (sk.get_bone_global_pose(g._b["L_Foot"]).origin + sk.get_bone_global_pose(g._b["R_Foot"]).origin) * 0.5
	var om := (sk.get_bone_global_pose(g._b["L_Upperarm"]).origin + sk.get_bone_global_pose(g._b["R_Upperarm"]).origin) * 0.5 - hip
	top.append(Vector2((hip - a).dot(yan), atan2(om.dot(yan), maxf(om.dot(yuk), 0.01))))


## [yol -1..1, yatışın ortalamadan sapması, yarı genişlik (model birimi)]
static func yol_bitir(top: Array) -> Array:
	var s := PackedFloat32Array()
	var ort := 0.0
	for v: Vector2 in top:
		s.append(v.x)
		ort += v.y / top.size()
	s.sort()
	var p5 := s[int(s.size() * 0.05)]
	var p95 := s[int((s.size() - 1) * 0.95)]
	var yari := maxf((p95 - p5) * 0.5, 0.0001)
	var yol := PackedFloat32Array()
	var yat := PackedFloat32Array()
	for v: Vector2 in top:
		yol.append(clampf((v.x - (p5 + p95) * 0.5) / yari, -1.2, 1.2))
		yat.append(v.y - ort)
	return [yol, yat, yari]


## Tablodan u (0-1) yerindeki değer; örnekler arası eğri (hız kırılmaz)
static func yol_al(t: PackedFloat32Array, u: float, dongu := false) -> float:
	var n := t.size()
	var x := clampf(u, 0.0, 1.0) * n
	var i := mini(int(x), n - 1)
	if dongu:
		return cubic_interpolate(t[i], t[(i + 1) % n], t[(i + n - 1) % n], t[(i + 2) % n], minf(x - i, 1.0))
	return cubic_interpolate(t[i], t[mini(i + 1, n - 1)], t[maxi(i - 1, 0)], t[mini(i + 2, n - 1)], minf(x - i, 1.0))


## ---- 7) YÜRÜYÜŞ VE NEFES ---------------------------------------------------------------------------------------------
## Herkes aynı adımla, aynı kol salınımıyla ve kalçası düz çizgide yürüyordu. Kalça artık basan ayağın üstüne geçer (klibin kendi
## yolu, YURU_SAL'a tamamlanır); adım boyu ve kol salınımı kişiye özgü (kimliğinden, sabit). Nefeste omuzlar da kalkar. Taşıyan, eli
## bağlı, silahlı (saf) ve halat çekende huy yok. GDERI_YURUHUY0=1: eskisi
static var YURU_HUY := not OS.has_environment("GDERI_YURUHUY0")
const YURU_SAL := 0.022                 # m, kalçanın yana gidişi (yarı genlik)
const HUY_ADIM := 0.07
const HUY_KOL := 0.25
const HUY_KOL_ES := 0.10                # iki kol arasındaki fark
const NEFES_OMUZ := 0.05                # rad, nefes alınca köprücük
const NEFES_GOGUS := 0.034              # rad, göğsün açılması (GDeri.CAN_NEFES yerine)
const NEFES_UZAK := 2                   # GDeri._seyrek bundan büyükse yok (yaklaşık 22 m)


## Kişinin sabit yürüyüş huyu: (adım çarpanı, "l" kolu, "r" kolu)
static func huy(g) -> Vector3:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["huy", str(g.kisi.name), g.ad])
	var kol := 1.0 + r.randf_range(-HUY_KOL, HUY_KOL)
	var es := r.randf_range(-HUY_KOL_ES, HUY_KOL_ES) * 0.5
	return Vector3(1.0 + r.randf_range(-HUY_ADIM, HUY_ADIM), kol * (1.0 + es), kol * (1.0 - es))


## ---- 6) OMUZ VE GÖVDE JESTE KATILIR ----------------------------------------------------------------------------------
## Jest yapan yalnız koldu; gövde ona geç ve belli belirsiz katılıyor, omuz hiç kalkmıyordu. Gövde artık koldan önce döner, anlatan omuz
## kalkıp öne gelir, vurguda gövde öne kapanır; el vurgudan önce kalkar ve hecede iner. RIG_OMUZ0=1: eskisi
static var OMUZ := not OS.has_environment("RIG_OMUZ0")
const VURUS_GUC := 0.14                 # rad, dirsekte (tek büyüyen genlik)
const VURUS_ON := Vector2(0.30, 0.12)   # sn, el hecenin bu kadar önünde kalkmaya başlar, tepeye varır; dip hecede
const VURUS_DIP := -0.35                # dipte el çıkış yerinin bu kadar altında (genliğin payı)
const VURUS_SON := 0.25                 # sn, dipten yerine dönüş
const VURUS_ES := Vector2(0.25, 0.11)   # boştaki kolun dirsek ve omuz payı
const JG_ILERI := 0.3                   # sn, gövde jestin bu kadar ilerisine bakar (iki yayın gecikmesi kadar: koldan ~0,1 sn önce)
const JG_W := 7.0                       # 1/sn, yavaş payın yayı
const JG_HIZ := 12.0                    # 1/sn, GDeri'deki gövde yayı
const JG_VUR_ILERI := 0.16              # sn, o yayın vurgudaki gecikmesi
const JG_DON := 0.16                    # rad, anlatan omuza dönme
const JG_KAPAN := 0.55                  # vuruş genliğinin gövdeye öne kapanma payı
const JG_OMUZ := Vector2(0.05, 0.06)    # rad, anlatan omuz yukarı ve öne
const JG_YAT := 0.01                    # rad, anlatan yana yatma
const JG_OMUZ_VUR := 0.04               # rad, vurguda ek kalkış
const JG_OMUZ_ES := -0.02               # rad, öbür omuz


## Vuruşun el yolu (d: heceden bu yana sn): önce kalkar, hecede dibe iner, yerine döner
static func vurus(d: float) -> float:
	if d <= -VURUS_ON.x or d >= VURUS_SON:
		return 0.0
	if d < -VURUS_ON.y:
		return smoothstep(-VURUS_ON.x, -VURUS_ON.y, d)
	if d < 0.0:
		return lerpf(1.0, VURUS_DIP, smoothstep(-VURUS_ON.y, 0.0, d))
	return lerpf(VURUS_DIP, 0.0, smoothstep(0.0, VURUS_SON, d))


## Jestin gövde payı. hr/hl: JG_ILERI sonraki jestte o kolun payı (0-1), vr/vl: vurgu (0-1), nefes: (dönme, yatma) canlılığı
class Jest extends RefCounted:
	var s := Vector2.ZERO               # (r, l) süzülmüş pay
	var _v := Vector2.ZERO
	var _kare := -9

	func adim(rig, dt: float, h: Vector2, vur: Vector2, nefes: Vector2, guc: float, esya: Vector2) -> void:
		var k := Engine.get_process_frames()
		if k - _kare > maxi(2, Sira.ara):
			s = Vector2.ZERO
			_v = Vector2.ZERO
		_kare = k
		var x := s - h
		var c := _v + x * JG_W
		var e := exp(-JG_W * dt)
		s = h + (x + c * dt) * e
		_v = (_v - c * (JG_W * dt)) * e
		var v := Vector2(vur.x * clampf(s.x, 0.0, 1.0), vur.y * clampf(s.y, 0.0, 1.0))
		# Anlatan kol yokken gövde öbeğin kendi yönüne döner; ikisi birden GOVDE_DON_EN'i aşmaz
		var don: float = JG_DON * (s.y - s.x) + nefes.x + (rig._kb.govde * (1.0 - 0.7 * clampf(maxf(s.x, s.y), 0.0, 1.0)) if rig._kb != null else 0.0)
		rig.gk = Vector3(0.01 + 0.035 * maxf(s.x, s.y) + JG_KAPAN * VURUS_GUC * maxf(v.x, v.y), clampf(don, -GOVDE_DON_EN, GOVDE_DON_EN),
				JG_YAT * (s.x - s.y) + nefes.y) * guc
		rig.gk_omuz = Vector4((JG_OMUZ.x * s.y + JG_OMUZ_VUR * v.y + JG_OMUZ_ES * s.x) * esya.y, JG_OMUZ.y * s.y * esya.y,
				(JG_OMUZ.x * s.x + JG_OMUZ_VUR * v.x + JG_OMUZ_ES * s.y) * esya.x, JG_OMUZ.y * s.x * esya.x) * guc
		rig.gk_hiz = JG_HIZ


## ---- 8) JEST SÖZÜN TÜRÜNDEN ------------------------------------------------------------------------------------------
## Her cümlede aynı "iki el bel önünde" pozu tutuluyordu. Jest artık öbeğin türüne bağlı ve çoğu cümlede tek elle: soru (avuç
## karşıdakine açılır, söz bitince bir an cevabı bekler), işaret ("bu", "şurada": el yönü gösterir), ret ("hayır", "değil": avuç aşağı,
## yana süpürür), sayı (parmakla sayar), ben (göğse; Rig 6). Tutulan el donmaz, küçük küçük yer değiştirir. RIG_JESTTUR0=1: eskisi
static var JEST_TUR := not OS.has_environment("RIG_JESTTUR0")
static var JEST_ZORLA := int(OS.get_environment("RIG_JESTZORLA")) if OS.has_environment("RIG_JESTZORLA") else -1      # tanı: hep bu poz
const TUR_RET := ["hayır", "yok", "olmaz", "değil", "asla", "sakın", "istemem", "olmadı", "değilim", "yasak", "no", "not", "never", "nothing",
	"don't", "can't", "won't", "isn't"]
const TUR_ISARET := ["bu", "şu", "burası", "şurası", "orası", "burada", "şurada", "orada", "buraya", "şuraya", "oraya", "buradan", "şuradan",
	"oradan", "işte", "bunu", "şunu", "bunlar", "şunlar", "this", "that", "there", "here", "these", "those"]
const TUR_SAYI := ["iki", "üç", "dört", "beş", "altı", "yedi", "sekiz", "dokuz", "on", "yirmi", "otuz", "kırk", "elli", "yüz", "bin", "birinci",
	"ikinci", "üçüncü", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "twenty", "first", "second", "third"]
const TUR_POZ := {"soru": {"r": 11, "l": 12}, "isaret": {"r": 13, "l": 14}, "ret": {"r": 15, "l": 16}, "sayi": {"r": 5, "l": 7}}
const TUR_BICIM := {"soru": 0, "isaret": 3, "ret": 0, "sayi": 2}
## Rig.JEST_MODEL'e eklenen pozlar (11-16, aynı düzen) ve elleri
const POZ_EK := [
	[-0.22, 0.08, -0.06, 0.04, -1.75, -0.35, -0.4, 0.0, 1.0, 0.1],      # 11 sağ avuç yukarı ve karşıya açık (soru)
	[-0.06, 0.04, 0.0, 0.12, -0.35, -2.1, 0.0, -0.35, 0.1, 1.0],        # 12 sol
	[-0.3, 0.26, -0.06, 0.04, -1.05, -0.35, 0.1, 0.0, 0.4, 0.1],       # 13 sağ el yana ve öne açılıp yönü gösterir
	[-0.06, 0.04, -0.25, 0.25, -0.35, -1.15, 0.0, 0.1, 0.1, 0.4],      # 14 sol
	[-0.05, 0.08, -0.06, 0.04, -1.75, -0.35, -0.45, 0.0, -0.6, 0.1],    # 15 sağ avuç karşıya, yana süpürür (ret)
	[-0.06, 0.04, 0.05, 0.1, -0.35, -2.1, 0.0, -0.45, 0.1, -0.6],       # 16 sol
	[0.0, 0.17, -0.06, 0.04, -1.4, -0.35, -0.4, 0.0, 0.25, 0.1],        # 17 sağ el belin önünde ölçer ("şu kadar", ince iş)
	[-0.06, 0.04, 0.05, 0.19, -0.35, -1.6, 0.0, -0.35, 0.1, 0.25],      # 18 sol
	[-0.02, 0.24, -0.06, 0.04, -1.3, -0.35, 0.15, 0.0, 0.95, 0.1],      # 19 sağ avuç yanda yukarı açılır ("ne yapalım", "işte böyle")
	[-0.06, 0.04, 0.02, 0.26, -0.35, -1.5, 0.0, 0.15, 0.1, 0.95],       # 20 sol
	[-0.16, 0.12, -0.06, 0.04, -1.2, -0.35, -0.3, 0.0, -0.75, 0.1],     # 21 sağ avuç aşağı bastırır ("sakin", "tamam")
	[-0.06, 0.04, -0.1, 0.14, -0.35, -1.45, 0.0, -0.35, 0.1, -0.75],    # 22 sol
	[-0.06, 0.04, -0.3, 0.1, -0.35, -1.7, 0.0, -0.5, 0.1, 0.0],         # 23 boş el öbür eldeki yaprağın satırını gösterir (yeri GDeri'den)
]
const POZ_EK_EL := ["r", "l", "r", "l", "r", "l"]
const GOSTER := [0.10, 0.07, 0.2, -0.5]   # öbür elinde bir şey gösterirken anlatan kol: öne, yana, dirsek, dışa burulma (rad); el eşyanın arkasında kalmasın
const GOSTER_DIRSEK := -1.5
## Jestin yeri: art arda jestler göğsün önünde aynı noktada duruyordu (Firuz 33o: el 10 sn göğüste). Biri içte ve yüksek, sonraki
## alçak ve dışa açık (rad: üst kol öne, yana, dirsek, dışa burulma)
const YER_ALCAK := Vector4(-0.04, 0.12, 0.42, 0.45)
const YER_YUKSEK := Vector4(0.0, 0.0, 0.08, 0.05)
const TUR_PUAN := 4.0                    # yön, sayı, ret, soru sözcüğü olan öbeğin jest seçiminde ek puanı
const EL_DEGIS := 0.7                    # aynı elle iki jestten sonra araya giren jestin öbür ele geçme olasılığı
const ISARET_BAK := Vector2(0.3, 0.45)   # rad: yön gösterirken göz de o yana gider, sonra muhataba döner
const ISARET_BAK_SN := Vector2(0.8, 5.0) # sn: süresi; iki bakış arası en az
static var DINLEN := not OS.has_environment("RIG_DINLEN0")      # 9. bölüm
static var DIN_EN := 1.1 if DINLEN else 1.5      # sn, söz sürerken jestsiz ara (kolun iniş ve kalkışı içinde); aşan yere tek elli kısa jest konur
const BOSLUK_SN := Vector2(1.1, 1.8)     # sn, o jestin süresi
const KAGIT_INIS := 0.55                 # karşıdakine gösterilen yaprak (form, ferman) göğüs hizasından üst kolun bu payı kadar aşağıda
const KAGIT_YATIK := 0.40                # geriye yatması (eğim); eskisi GDeri.GOSTER_YATIK
static var EL_TAVAN := 1.62 if DINLEN else 1.90   # rad, üst kol ile ön kolun aşağıdan toplam kalkışı; üstünde parmaklar çeneye geliyor
const EL_TAVAN_SOL := 0.3                # Rig'in sol dirseği modelde az bükülür
const RET_YOL := 0.4                    # rad, süpürmenin yarı yolu (üst kolun burulması)
const IKI_PAY := 0.35                   # iki elle anlatma olasılığının çarpanı
const ES_GEC := Vector2(0.15, 0.45)     # sn, iki elli jestte öbür el bu kadar geç kalkar ve erken iner
static var TUT_SORU := Vector2(0.5, 0.9) if DINLEN else Vector2(0.9, 1.5)     # sn, sorudan sonra el havada cevabı bekler
const TUT_SON := Vector2(0.25, 0.6)     # sn, öbür sözlerden sonra
const GEZ_SN := Vector2(0.45, 0.9)      # sn, tutulan elin yer değiştirme aralığı
static var GEZ := Vector3(0.07, 0.2, 0.2) if DINLEN else Vector3(0.05, 0.15, 0.14)  # rad, omuz, dirsek, burulma
const VURUS_ILK := 1.0                  # jestteki ilk vuruş; sonrakiler
const VURUS_SONRA := 0.5
## Dinleyenin başı: bakış konuşandayken küçük yana yatış ve kıpırtılar
## Kör izleyici dinleyeni donuk buldu: yatış büyüdü, dinleyen de ağırlığını öbür bacağa geçirir (Bas.tepki). RIG_DINLECAN0=1: eskisi
const DINLE_SN := [Vector2(1.4, 3.2), Vector2(1.2, 2.4)]      # [eskisi, yenisi]
const DINLE := [Vector3(0.045, 0.05, 0.075), Vector3(0.055, 0.06, 0.11)]      # rad: eğilme, dönme, yatma


## ---- 9) TEKRAR YOK, DONMA YOK, GERÇEK DİNLENME YERİ ------------------------------------------------------------------
## Kör izleyicinin beş notu: el bir pozda 1,5-3 sn donuyordu; boş el uyluğun önünde bilekten kırık asılıydı; bütün eklemler aynı anda
## ve çok çabuk oynuyordu; aynı jest iki kez geliyordu; bir şey gösteren kol taş gibiydi. Kişiye göre kural yok, yalnız bu tablolar.
## RIG_DINLEN0=1: eskisi (DINLEN)
## Boş elin yeri: giysi türü -> [yer, pay]. yan: yanda, bilek düz; bel: kalçada; kusak: kemerde; kenar: kaftanın ya da ceketin kenarını
## tutar. Bir eşya gösterenin eli eşyanın arkasına ve altına girmez
const YER_PAY := {
	"ceket": [["yan", 0.5], ["kenar", 0.3], ["bel", 0.2]],
	"kaftan": [["yan", 0.35], ["kusak", 0.3], ["kenar", 0.35]],
	"pelerin": [["yan", 0.55], ["kenar", 0.45]],
	"esya": [["yan", 0.7], ["bel", 0.3]],
	"toga": [["kenar", 0.7], ["kusak", 0.3]],
	"sert": [["yan", 1.0]],
	"kapali": [["yan", 0.6], ["kusak", 0.2], ["bel", 0.2]],
	"kapali_etek": [["yan", 0.5], ["kusak", 0.5]],
}
## Önü açık giysisi (ceket, hırka, yelek, açık kaftan) olanlar: "kenar" yalnız bunlarda. Gömlekli, zırhlı, önlüklü kişide tutulacak kenar yok:
## yumruk göğsün yanında gömleğe gömülü duruyordu (6'da Niko). Listede olmayan yeni kişi kapalı sayılır
const ONU_ACIK := ["hikmet", "hikmet_genc", "nihat", "nihat2", "mudur", "buro_memur", "buro_riza", "buro_sabri", "buro_cemal", "asir", "azap", "hasan", "hamal",
	"halil", "halil2", "vezir", "vezir2", "osm_ulema", "osm_sarikli_sivil", "radu", "aksemseddin", "gurani", "evliya", "nasreddin", "sorucu_aga", "firuz", "mimarsinan",
	"tolga", "tolga2", "tolga_fessiz", "tolga_kaftan", "marcopolo", "notaras", "leonardo", "galileo", "macar_elci", "tuccar", "tesla", "edison", "einstein", "newton",
	"mozart", "napolyon", "cemil", "cayci", "fotrlu_1920", "fesli_efendi", "s1977_damat", "s1977_ferit", "s1977_erkek", "s1977_erkek_b", "s1977_dayi", "s1977_kahveci",
	"s1977_gazeteci", "s2026_erkek", "s2026_erkek_b", "s2026_erkek_c", "s2026_kadin", "s2026_kadin_b"]
## Omuzdan sarkan örtü giyenler: boş el örtünün kıvrımını tutar (toga, himation), kol örtünün yanında düz sarkmaz
const YER_SINIF := {"sezar": "toga", "sokrates": "toga", "diyojen": "toga", "minotto": "toga"}
## SERT DURUŞ (sahibi: "Fatih bileklerini kıvırtıyor, erkeksi durmuyor, sert olmalı"): buyuran kişi avucunu yukarı açmaz, parmak ucuyla
## anlatmaz, giysisinin kenarıyla oynamaz. Jestleri düz bilekli kesme ve avuç aşağı bastırmadır (yön gösterme jesti de avucu yukarı
## çeviriyordu); boş eli yanda, kapalıdır. Yeni bir buyuran kişi yalnız SERT'e eklenir. RIG_SERT0=1: eskisi
static var SERT: Array = [] if OS.has_environment("RIG_SERT0") else ["fatih", "kanuni", "zaganos", "cengiz"]
const SERT_POZ := {0: 5, 1: 21, 2: 7, 3: 5, 4: 22, 8: 21, 9: 21, 10: 22, 11: 21, 12: 22, 13: 5, 14: 7, 15: 21, 16: 22, 17: 5, 18: 7, 19: 5, 20: 7}
const SERT_ES := {5: 21, 21: 5, 7: 22, 22: 7}      # aynı jest art arda gelirse
const SERT_AVUC := {"fatih": {"r": -0.9}}      # rad: kesmede avuç içe baksın (el başına; sert_dene.tscn, RIG_JESTZORLA=5/7 ile bakılır)
const SERT_PARMAK := 1.7                 # yandaki kapalı elin parmak kıvrımı (rahat elin katı)
const YER_PARMAK := {"on": 1.5, "kusak": 1.2, "kenar": 2.5, "kivrim": 2.6}      # parmak kıvrımı (rahat elin katı); öbürlerinde 1
static var KIVRIM := Vector3(0.265, 0.03, 0.55)      # m: örtünün göğüsteki kıvrımını tutan el (yükseklik, yan); avuç payının çarpanı. Örtülüde "kusak"ın yerine
static var KENAR_ORTU := Vector3(0.07, 0.15, 0.6)      # örtülünün öbür eli kumaşı belinin yanında toplar (iki el birden göğüste durmasın)
static var GOG_KOL := 0.25               # m: göğüste kavuşuk kollar (el omzun 9 cm altındaydı, kendine sarılır gibi)
static var KENAR := Vector3(0.2, 0.135, 0.6)      # m: kalçadan yükseklik, orta çizgiden yan (kenarın üstü); avuç payının çarpanı
const YAN_ACI := {"l": 0.6, "r": 0.85}      # rad: yandaki el giysinin tam yanından bu kadar önde (iki yan aynı değil)
const YAN_ERIM := {"l": 0.975, "r": 0.945}   # kolun boyu bu kadar açık (dirsek az bükük)
const YAN_ON := 0.07                     # m: yandaki el omuzdan en çok bu kadar önde (göbekli modelde el karnın ilerisine gelmesin)
const YAN_EN := 0.05                     # m: yandaki el omuzdan en çok bu kadar dışarıda (çok açık kol olmasın)
const KIPIR_SN := Vector2(0.8, 1.5)      # sn: dinlenen el bu aralıkla biraz yer değiştirir
const KIPIR := Vector3(0.025, 0.022, 0.22)      # m yana, m yukarı, rad (bilekten)
const KIPIR_VUR := 0.016                 # m: öbür elin vurgusuna küçük karşılık (yukarı ve öne)
## Uzun süre anlatmayan el başka yere geçer (kuşaktan yana, kenardan kemere): sn, konuşurken, susarken, dinlerken; geçiş sn
const YER_DEGIS := [Vector2(2.0, 3.2), Vector2(4.5, 8.0), Vector2(2.6, 4.6)]
const YER_GEC := 0.95
const PARMAK_KIPIR := Vector2(0.72, 1.12)       # parmak kıvrımının gezindiği aralık
const JEST_CIK := 0.75                    # sn, dinlenen elin jeste geçmesi ve dönmesi
## Kolun bir pozdan öbürüne geçişi: süre x + y * açı (z ile w arası); eklemler sırayla başlar; büyük kalkışta kol önce azıcık geri
## gider, sonunda azıcık aşıp yerine oturur
const GECIS := Vector4(0.36, 0.3, 0.46, 0.95)
const SIRA := [0.0, 0.0, 0.06, 0.11, 0.15, 0.0]      # sn: omuz (öne, yana), dirsek, burulma, avuç, el ağırlığı
const GECIS_ON := 0.05
const GECIS_SON := 0.05
const GECIS_OM := 13.0
const HAZIR := 0.55                      # sn, jest sözden bu kadar önce kalkmaya başlar
## Tutulan jest gevşer: x sn'den sonra y sn'ye dek kol dinlenmeye z payı kadar yaklaşır, avuç kapanmaya başlar
const GEVSE := Vector3(0.7, 2.2, 0.38)
## İki elli jestte eller göğsün önünde üst üste biniyordu: [yana, dışa burulma, dirsek] eki
const IKI_AC := Vector3(0.08, 0.32, 0.18)
const UZUN := 1.35                       # sn, bir jest pozunun en uzun tutuluşu
const BAS_ERKEN := 0.45                  # sn, göz, baş ve gövde öbekten bu kadar önce döner
const ARA_VUR := 0.5                     # sn, jest içindeki küçük vuruşların arası (sesin tepelerinde; yoksa eşit aralıkla)
const ARA_VUR_GUC := Vector2(0.45, 0.8)  # JP_VURUS'un payı
const VUR_BILEK := 0.22                  # rad, vuruşta avucun dönüşü
## Aynı kişi bu kadar sn susmadıkça aynı pozu ikinci kez yapmaz (sözlük biterse en eskisi gelir)
const SOHBET_ARA := 20.0
const GENEL_POZ := {"r": [5, 8, 17, 19, 21], "l": [7, 10, 18, 20, 22], "iki": [9]}
const POZ_ES := {5: 7, 7: 5, 8: 10, 10: 8, 11: 12, 12: 11, 13: 14, 14: 13, 15: 16, 16: 15, 17: 18, 18: 17, 19: 20, 20: 19, 21: 22, 22: 21}
const POZ_EK_BICIM := [2, 2, 0, 0, 0, 0, 3]      # 17-23: elin biçimi
const KALP := 6
const SATIR := 23
const BUYUK := [8, 9, 10, 13, 14, 15, 16, 19, 20]      # ağırlığın o yandaki bacağa geçtiği açık jestler
const AGIR_BUYUK := 1.2                  # GDeri.DOGAL_SAL'ın payı
## El kalpte: avuç göğsün üstünde (m: kalçadan yükseklik, orta çizgiyi geçişi), geçiş sn
static var KALP_YER := Vector2(0.315, -0.005)
const OZEL_SN := 0.7
## Satır gösterme: yaprağın üstünde [baş, son] yeri (yaprağın boyu ve eni payıyla: yukarı, elin geldiği yana), parmak ucunun yüzden uzaklığı (m)
const SATIR_YOL := [Vector2(0.25, 0.34), Vector2(0.15, -0.12)]
const SATIR_PAY := 0.015
## Bir şey gösteren kol: sözün öbeklerinde biraz uzatır, indirir, geri çeker (m yukarı, m öne, rad geriye yatış); susunca iner
const TUT_POZ := [Vector3(0.0, 0.045, 0.0), Vector3(-0.045, 0.0, 0.10), Vector3(0.015, 0.025, -0.06), Vector3(-0.02, 0.06, 0.05), Vector3(0.01, -0.02, 0.12)]
const TUT_SUS := Vector3(-0.045, -0.01, 0.08)
const TUT_KIPIR := Vector3(0.012, 0.012, 0.05)
const TUT_SN := Vector2(1.0, 1.7)
const TUT_W := 4.0
const TUT_VUR := Vector2(-0.012, 0.018)  # m, vurguda yukarı ve öne


## Dirseği yana açan yerler: ikisi birden olunca iki kol kulp gibi duruyordu (1'de Hikmet): biri böyleyken öbür el başka yerde
const ACIK_DIRSEK := ["bel", "kenar"]


## Boş elin yeri: sinif YER_PAY'dan, obur öbür elin yeri (ikisi aynı yerde durmaz), r 0-1
static func yer_sec(sinif: String, obur: String, r: float) -> String:
	var ag: Array = []
	var top := 0.0
	for e: Array in YER_PAY[sinif]:
		var a := float(e[1])
		if e[0] == "yan" and obur == "yan":
			a *= 0.25      # iki kol iki yanda aynalı sarkmaz
		if e[0] != "yan":
			a *= 0.0 if e[0] == obur or (e[0] in ACIK_DIRSEK and obur in ACIK_DIRSEK) else (1.5 if obur in ["", "yan"] else 0.4)
		ag.append(a)
		top += a
	var x := r * top
	for i in ag.size():
		x -= float(ag[i])
		if x <= 0.0:
			return YER_PAY[sinif][i][0]
	return "yan"


## Dinlenen elin küçük yer değiştirmesi (GDeri kol başına bir tane tutar)
class Kipir extends RefCounted:
	var x := Vector3.ZERO               # yana, yukarı (m), bilekten (rad)
	var parmak := 1.0
	var _v := Vector3.ZERO
	var _h := Vector3.ZERO
	var _t := 0.0

	func adim(dt: float, r: RandomNumberGenerator) -> void:
		if dt <= 0.0:
			return
		_t -= dt
		if _t <= 0.0:
			_t = r.randf_range(KIPIR_SN.x, KIPIR_SN.y)
			_h = Vector3(r.randf_range(-1.0, 1.0), r.randf_range(-1.0, 1.0), r.randf_range(-1.0, 1.0)) * KIPIR
			parmak = r.randf_range(PARMAK_KIPIR.x, PARMAK_KIPIR.y)
		var d := x - _h
		var c := _v + d * 4.5
		var e := exp(-4.5 * dt)
		x = _h + (d + c * dt) * e
		_v = (_v - c * (4.5 * dt)) * e


## Karşıdakine bir şey gösteren kolun yaşaması (GDeri._goster_tutus): x (yukarı m, öne m, geriye yatış rad)
class Tutus extends RefCounted:
	var x := TUT_SUS
	var _v := Vector3.ZERO
	var _h := TUT_SUS
	var _t := 0.0
	var _n := -1
	var _kare := -1

	func adim(dt: float, konus: bool, vurgu: float) -> Vector3:
		var k := Engine.get_process_frames()
		if k != _kare:
			_kare = k
			_t -= dt
			if _t <= 0.0:
				_t = randf_range(TUT_SN.x, TUT_SN.y)
				if konus:
					var n := randi() % (TUT_POZ.size() - 1)
					_n = n if n < _n or _n < 0 else n + 1
					_h = TUT_POZ[_n]
				else:
					_h = TUT_SUS + Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * TUT_KIPIR
			var d := x - _h
			var c := _v + d * TUT_W
			var e := exp(-TUT_W * dt)
			x = _h + (d + c * dt) * e
			_v = (_v - c * (TUT_W * dt)) * e
		return x + Vector3(TUT_VUR.x, TUT_VUR.y, 0.0) * vurgu


## OTURANIN ELİNDEKİ HAFİF EŞYA AĞIRLIĞI VARMIŞ GİBİ: dürbünü, tüy kalemi, ruloyu bütün konuşma boyunca aynı açıda havada tutuyordu.
## Eşya çoğu zaman dizde durur; sözün içinde kalkar, bir iki öbek sonra yine iner. x: 0 kalkık, 1 dizde. RIG_ESYADIZ0=1: eskisi
static var ESYA_DIZ := not OS.has_environment("RIG_ESYADIZ0")
static var ESYA_DIZ_ZORLA := -1.0        # deneme sahnesi
const HAFIF_ESYA := ["durbun", "kalem", "rulo", "sise", "ampul", "lamba"]
const DIZ_KALK_SN := Vector2(1.4, 2.6)   # sn: konuşurken kalkık kalış
const DIZ_IN_SN := [Vector2(3.0, 6.0), Vector2(2.4, 4.5)]        # sn: dizde kalış (dinlerken, konuşurken)
const DIZ_KALK := Vector2(0.0, 0.55)     # her kalkış başka yükseklikte (0 en yüksek); dinleyen eşyayı kaldırmaz, dizde azıcık oynatır
const DIZ_DINLE := Vector2(0.8, 1.0)
const DIZ_YAT := Vector2(0.0, 0.7)       # kalkıkken DIZ_EGIM'in payı (her kalkışta başka açı)
const DIZ_KOL := [[-0.45, 0.13, -1.1], [-0.17, 0.17, -0.94]]     # [üst kol öne, yana, dirsek] (rad): kalkık, dizde
## Bebeğin kolu modelinkinden kısa, eşya da dik durunca alt ucu uyluğa dayanıyor, el dizin 15 cm üstünde kalıyordu: dizdeyken eşya
## kişinin önüne ve aşağı kayar (m), uzun olan öne yatar (rad)
const DIZ_ESYA := Vector3(0.0, -0.085, 0.05)
const DIZ_EGIM := {"durbun": 0.6, "rulo": 0.5}
const DIZ_W := 4.2                       # 1/sn, inişin yumuşaklığı (0,6-0,8 sn)

class EsyaDiz extends RefCounted:
	var x := 1.0
	var _v := 0.0
	var _h := 1.0
	var _t := -1.0
	var _k := false
	var yat := 0.0                      # kalkıkken eğilme payı

	func adim(dt: float, konus: bool) -> float:
		_t -= dt
		if konus != _k:
			_k = konus
			_t = minf(_t, randf_range(0.2, 0.9))
		if _t <= 0.0:
			var s: Vector2 = DIZ_IN_SN[1 if konus else 0]
			if not konus:
				_h = randf_range(DIZ_DINLE.x, DIZ_DINLE.y)
			elif _h > 0.6:
				_h = randf_range(DIZ_KALK.x, DIZ_KALK.y)
				yat = randf_range(DIZ_YAT.x, DIZ_YAT.y)
				s = DIZ_KALK_SN
			else:
				_h = randf_range(0.9, 1.0)
			_t = randf_range(s.x, s.y)
		var d := x - _h
		var c := _v + d * DIZ_W
		var e := exp(-DIZ_W * dt)
		x = _h + (d + c * dt) * e
		_v = (_v - c * (DIZ_W * dt)) * e
		return x

	func kol(w: float) -> Vector3:
		var a: Array = DIZ_KOL[0]
		var b: Array = DIZ_KOL[1]
		return Vector3(lerpf(a[0], b[0], w), lerpf(a[1], b[1], w), lerpf(a[2], b[2], w))


## Öbeğin türü ve o sözcüğün son hecesi: ks sözcük -> [hece sayısı, son hece], ad sözcük -> yazısı
static func soz_turu(ks: Dictionary, ad: Dictionary, nk: String, ben: bool) -> Array:
	var isr := -1
	var say := -1
	for w in ks:
		var s := String(ad.get(w, "")).split("'")[0] if not String(ad.get(w, "")) in TUR_RET else String(ad.get(w, ""))
		if s in TUR_RET and nk != "?":
			return ["ret", int(ks[w][1])]
		if isr < 0 and s in TUR_ISARET:
			isr = int(ks[w][1])
		if say < 0 and (s in TUR_SAYI or s.is_valid_int()):
			say = int(ks[w][1])
	if ben:
		return ["", -1]
	if isr >= 0:
		return ["isaret", isr]
	if nk == "?":
		return ["soru", -1]
	if say >= 0:
		return ["sayi", say]
	return ["", -1]


## ---- 2) KONUŞMA BAŞI -------------------------------------------------------------------------------------------------
## Konuşan herkesin başı aynı üç sinüsle sallanıyordu (söz bitince de, vurgudan habersiz). Artık baş sözü izler: sesin vurgulu hecesinde
## kısa bir öne iniş, öbek başında kalkış, sonunda iniş, soruda kalkık kalış, öbekten öbeğe yana yatış; bakışın çoğu dinleyende, öbek
## başında kısa kaçışlar. Söz bitince durur. Sesi olmayan söz (sohbet, seslenme) kişiye özgü yapay öbeklerle oynar. RIG_KONUSBAS0=1: eskisi
static var KONUS_BAS := not OS.has_environment("RIG_KONUSBAS0")
const VURGU := Vector2(0.08, 0.14)      # rad, en zayıf ve en güçlü vurguda öne iniş
const VURGU_ARA := 0.35                 # sn, iki vurgu arası en az
const VURGU_IN := 0.10                  # sn, iniş (dip tam hecede)
const VURGU_DON := 0.25                 # sn, dönüş
const ONAY_IN := 0.16                   # sn, dinleyenin baş sallaması
const ONAY_DON := 0.30
const ONAY_BAYAT := 0.3                 # sn, bu kadar geciken onay oynatılmaz
const OBEK_BAS := -0.05                 # rad, öbek başında kalkış
const OBEK_SON := 0.06                  # rad, öbek sonunda iniş
const OBEK_YAT := Vector2(0.05, 0.10)   # rad, yana yatış
## Konuşanın gövdesi öbekten öbeğe başka yana döner, vurguda o yana biraz daha; ağırlığı öbek başında öbür bacağa geçer; baş öbek
## sonunda muhataba küçük bir onay verir. Elinde bir şey gösteren satırda bir kez ona bakar
const GOVDE_DON := Vector2(0.06, 0.11)  # rad
const GOVDE_VUR := 0.05                 # rad
const GOVDE_DON_W := 3.6                # 1/sn, yay
const GOVDE_DON_EN := 0.17              # rad, jestin dönüşüyle toplamı
const AGIR_SN := Vector2(3.0, 6.0)      # sn, iki geçiş arası en az
const AGIR_PAY := 0.9                   # GDeri.DOGAL_SAL'ın payı
const AGIR_W := 3.0                     # 1/sn, yay
const OBEK_ONAY := 0.65                 # olasılık
const OBEK_ONAY_GUC := Vector2(0.07, 0.12)
const ESYA_BAK := Vector2(0.12, 0.85)   # sn, öbek başından ne kadar sonra, ne kadar sürer
const ESYA_BAK_PAY := Vector2(0.6, 0.75)      # başın payı (eğilme, dönme); kalanı göz
const OBEK_ARA := 0.16                  # sn, sesin bu kadar sustuğu yer yeni öbektir
const KACIS_SN := Vector2(0.6, 1.4)
const KACIS := Vector2(0.25, 0.40)      # rad
const KACIS_ILK := 0.75                 # ilk öbekte kaçış olasılığı
const KACIS_SONRA := 0.45
const BAS_W := 9.0                      # 1/sn, bakışın yayı
const BAS_OKU := 0.3                    # okuyan ya da elindekine bakan
const BAS_OTUR := 0.8
const BAS_UZAK := 22.0                  # m, ötesinde yalnız bakış
const YATAN := ["sleep", "lie", "doze", "swim", "fall"]


class Bas extends RefCounted:
	var _zayif: WeakRef                 # Rig de bunu tutuyor (_kb): sıkı tutulsa kişi silinince ikisi de bellekte kalır
	var rg:                             # Rig
		get: return _zayif.get_ref() if _zayif else null
	var don := Vector3.ZERO             # başın gövdeye göre dönüşü (bakış + öbek); head.rotation buraya oturur
	var ek := Vector3.ZERO              # yalnız öbek payı (kendi bakışını kuran yerler bunu ekler)
	var suruyor := false                # söz bitti ama son iniş kalkış sürüyor
	var kare := -1
	var _v := Vector3.ZERO
	var _son := Vector3.INF             # yaz()'ın son yazdığı
	var _t := 0.0
	var _konus := false
	var _t0 := 0.0                      # planın sıfırı
	var _obek: Array = []               # [baş, son, yana yatış, kaçış (yaw, pitch), kaçışın sonu, soru]
	var _tepe: Array = []               # [an, güç 0-1]
	var _yapay := true                  # plan bitince yenisi kurulur
	var _onay: Array = []               # süren baş sallamalar [başladığı an, güç]
	var _yan := 1.0
	var _uzak := false
	var _uzak_t := 0.0
	var _dinler := not OS.has_environment("RIG_JESTTUR0")
	var _oncu := not OS.has_environment("RIG_DINLEN0")
	var _can := int(not OS.has_environment("RIG_DINLECAN0"))
	var govde := 0.0                    # gövdenin öbek dönüşü (rad; Rig jestin dönüşüne ekler)
	var agir := 0.0                     # ağırlığın durduğu yan (-1..1) ve payı (GDeri._klip_yolu)
	var agir_w := 0.0
	var _gv := 0.0
	var _gh := 0.0
	var _gyon := 1.0
	var _ob := -1e9                     # süren öbeğin başladığı an
	var _av := 0.0
	var _ah := 1.0
	var _at := 0.0
	var _esya_t := -1e9                 # eldeki eşyaya bakışın başı
	var _esya_son := -1e9
	var _esya_bakti := false
	var _isr_t := -1e9                  # gösterdiği yöne bakışın başı ve yönü
	var _isr_y := 0.0
	var _agir_pay := AGIR_PAY
	var _tep_son := -1e9                # dinleyenin ağırlık geçişi bu ana dek sürer
	var _din := Vector3.ZERO            # dinleyenin baş kıpırtısı, hızı, hedefi
	var _din_v := Vector3.ZERO
	var _din_h := Vector3.ZERO
	var _din_t := 0.0
	var _r := RandomNumberGenerator.new()

	func _init(r) -> void:
		_zayif = weakref(r)
		var o = r.owner
		_r.seed = hash([str(o.name), Vector3i((o.position * 10.0).round())]) if o != null else 1
		_yan = 1.0 if _r.randf() < 0.5 else -1.0
		_gyon = 1.0 if _r.randf() < 0.5 else -1.0
		_ah = 1.0 if _r.randf() < 0.5 else -1.0

	## Rig satırın sesini çözdü: bas/son/duraklar/tepeler satır saatinde (sn). ses boşsa öbekler süreye yayılır
	## (gec: satır açılalı geçen süre; ses çözümü birkaç kare gecikebilir)
	func satir(metin: String, bas: float, son: float, ses: Array, gec := 0.0) -> void:
		_t0 = _t - gec
		_yapay = false
		_obek.clear()
		_tepe.clear()
		var soru := metin.strip_edges().ends_with("?")
		if ses.is_empty():
			_uydur(bas, son)
		else:
			var a := bas
			for d: Array in ses[2]:
				if float(d[1]) - float(d[0]) >= OBEK_ARA and float(d[0]) - a >= 0.35 and float(d[1]) < son:
					_ekle(a, float(d[0]))
					a = float(d[1])
			_ekle(a, son)
			var en := -1e9
			var az := 1e9
			for p: Array in ses[3]:
				en = maxf(en, float(p[1]))
				az = minf(az, float(p[1]))
			for p: Array in ses[3]:
				var g := (float(p[1]) - az) / maxf(en - az, 3.0) if ses[3].size() > 1 else 0.7
				if not _tepe.is_empty() and float(p[0]) - float(_tepe[-1][0]) < VURGU_ARA:
					if g > float(_tepe[-1][1]):
						_tepe[-1] = [float(p[0]), g]
				else:
					_tepe.append([float(p[0]), g])
		if soru and not _obek.is_empty():
			_obek[-1][5] = true
		_esya_bakti = false

	func _ekle(a: float, b: float) -> void:
		var ilk := _obek.is_empty()
		_yan = -_yan if _r.randf() < 0.75 else _yan
		var kac := Vector2.ZERO
		if _r.randf() < (KACIS_ILK if ilk else KACIS_SONRA):
			kac = Vector2(_r.randf_range(KACIS.x, KACIS.y) * (1.0 if _r.randf() < 0.5 else -1.0), _r.randf_range(-0.08, 0.10))
		_obek.append([a, b, _yan * _r.randf_range(OBEK_YAT.x, OBEK_YAT.y), kac, a + _r.randf_range(KACIS_SN.x, KACIS_SN.y), false])

	func _uydur(bas: float, son: float) -> void:
		var a := bas
		while a < son - 0.3:
			var b := minf(a + _r.randf_range(1.2, 2.4), son)
			if son - b < 0.6:
				b = son
			_ekle(a, b)
			var p := a + _r.randf_range(0.2, 0.5)
			while p < b - 0.15:
				_tepe.append([p, _r.randf()])
				p += _r.randf_range(0.5, 1.1)
			a = b + _r.randf_range(0.2, 0.5)

	## Konuşanın baktığı yer: sahnenin verdiği nokta (bak_yer), yoksa look_target, yoksa yakındaki oyuncu; yoksa önü
	func _bakis() -> Vector3:
		var o = rg.owner
		var h: Node3D = rg.head
		if o == null or not o.is_inside_tree():
			return Vector3.ZERO
		var yer := Vector3.INF
		var en := 2.0
		if rg.stare_t > 0.0 and rg.bak_yer != Vector3.INF:
			yer = rg.bak_yer
		else:
			var lt = o.get("look_target")
			if lt is Node3D and is_instance_valid(lt) and lt.is_inside_tree():
				yer = _goz(lt)
			else:
				var pl = rg._player_ref
				if pl != null and is_instance_valid(pl) and pl.is_inside_tree() and pl.global_position.distance_to(o.global_position) < 5.0:
					yer = _goz(pl)
					en = 0.7      # başkasına dönük konuşan, yandaki oyuncuya bakmaz
		if yer == Vector3.INF:
			return Vector3.ZERO
		var d: Vector3 = o.global_transform.basis.inverse() * (yer - h.global_position)
		var f := Vector2(d.x, d.z).length()
		var y := atan2(d.x, d.z)
		if f < 0.2 or absf(y) > en:
			return Vector3.ZERO
		return Vector3(clampf(-atan2(d.y, f), -0.35, 0.3), clampf(y, -0.9, 0.9), 0.0)

	## Öbek başı: gövde başka yana döner, sırası geldiyse ağırlık öbür bacağa geçer; öbek sonuna küçük onay
	func _yeni_obek(b: Array) -> void:
		_ob = _t0 + float(b[0])
		if _r.randf() < 0.75:
			_gyon = -_gyon
		_gh = _gyon * _r.randf_range(GOVDE_DON.x, GOVDE_DON.y)
		if _t >= _at:
			_ah = -_ah
			_agir_pay = AGIR_PAY
			_at = _t + _r.randf_range(AGIR_SN.x, AGIR_SN.y)
		if not b[5] and float(b[1]) - float(b[0]) > 0.8 and _r.randf() < OBEK_ONAY:
			_onay.append([_t0 + float(b[1]), _r.randf_range(OBEK_ONAY_GUC.x, OBEK_ONAY_GUC.y)])

	## Açık, büyük jest başladı (yan: -1 anatomik sağ, 1 sol): ağırlık o yandaki bacağa geçer
	func agirlik(yan: float) -> void:
		_ah = yan
		_agir_pay = AGIR_BUYUK
		_at = _t + _r.randf_range(AGIR_SN.x, AGIR_SN.y) * 0.6

	## Dinleyen kıpırdar: ağırlığı yan'daki bacağa geçer (-1 anatomik sağ, 1 sol, 0 öbür bacak), gövdesi don (rad) döner; sn sürer
	func tepki(yan: float, don: float, sn: float) -> void:
		if _can == 0:
			return
		_ah = yan if yan != 0.0 else -_ah
		_agir_pay = AGIR_BUYUK
		_gh = don
		_tep_son = _t + sn

	## Boş eliyle elindeki yaprağı gösteriyor: gözü de orada
	func esyaya_bak(sure: float) -> void:
		_esya_bakti = true
		_esya_t = _t
		_esya_son = _t + sure

	## Eliyle bir yanı gösteriyor (yan: -1 anatomik sağ, 1 sol): göz ve gövde kısa süre o yana gider
	func goster(yan: float) -> void:
		if _t < _isr_t + ISARET_BAK_SN.y:
			return
		_isr_t = _t
		_isr_y = yan * _r.randf_range(ISARET_BAK.x, ISARET_BAK.y)
		_gyon = yan
		_gh = yan * GOVDE_DON.y

	## Elindeki eşyaya bakan başın dönüşü
	func _esyaya() -> Vector3:
		var o = rg.owner
		if o == null or not is_instance_valid(rg._held) or not rg._held.is_inside_tree():
			return Vector3.INF
		var d: Vector3 = o.global_transform.basis.inverse() * (rg._held.global_position - rg.head.global_position)
		var f := Vector2(d.x, d.z).length()
		if f < 0.05:
			return Vector3.INF
		return Vector3(clampf(-atan2(d.y, f) * ESYA_BAK_PAY.x, 0.0, 0.5), clampf(atan2(d.x, d.z) * ESYA_BAK_PAY.y, -0.6, 0.6), 0.0)

	## Kritik sönümlü yay (tam çözüm): (yer, hız)
	static func _yay(x0: float, v0: float, h: float, w: float, dt: float) -> Vector2:
		var x := x0 - h
		var c := v0 + x * w
		var e := exp(-w * dt)
		return Vector2(h + (x + c * dt) * e, (v0 - c * (w * dt)) * e)

	static func _goz(n: Node3D) -> Vector3:
		var k = n.get("camera")
		if k is Node3D:
			return (k as Node3D).global_position
		var r = n.get("rig")
		if r != null and r.get("head") is Node3D:
			return (r.head as Node3D).global_position
		return n.global_position + (Vector3(0, 1.6, 0) if n is CharacterBody3D else Vector3.ZERO)

	static func _darbe(u: float, gir: float, cik: float) -> float:
		if u <= -gir or u >= cik:
			return 0.0
		return smoothstep(-gir, 0.0, u) if u < 0.0 else 1.0 - smoothstep(0.0, cik, u)

	## Başa yazılacak dönüş. Araya başkası (tepki, sahne betiği) yazdıysa yay onun bıraktığı yerden sürer
	func yaz(simdi: Vector3) -> Vector3:
		if _son != Vector3.INF and simdi.distance_to(_son) > 0.03:
			don = simdi
			_v = Vector3.ZERO
		_son = don
		return don

	func adim(dt: float, konus: bool) -> void:
		kare = Engine.get_process_frames()
		_t += dt
		var h: Node3D = rg.head
		var o = rg.owner
		_uzak_t -= dt
		if _uzak_t <= 0.0 and o != null and o.is_inside_tree():
			_uzak_t = 0.5
			var kam: Camera3D = o.get_viewport().get_camera_3d()
			_uzak = kam != null and kam.global_position.distance_to(o.global_position) > BAS_UZAK
		var ag := 1.0
		var yatik: bool = rg.activity in YATAN or (o != null and (absf(o.rotation.x) > 0.6 or absf(o.rotation.z) > 0.6))
		if yatik or _uzak:
			ag = 0.0
		elif rg._held_read:
			ag = BAS_OKU
		elif rg.activity in rg.SEATED:
			ag = BAS_OTUR
		# Onaylar: gecikmesi dolan başlar; bayatlayan, yatan, uzaktaki ve kilitli kişide oynatılmadan silinir
		for i in range(rg._onaylar.size() - 1, -1, -1):
			var on: Array = rg._onaylar[i]
			on[0] = float(on[0]) - dt
			if float(on[0]) <= 0.0:
				if ag > 0.0 and rg.lock - rg.emote_govde <= 0 and float(on[0]) > -ONAY_BAYAT:
					_onay.append([_t + ONAY_IN, float(on[1])])
				rg._onaylar.remove_at(i)
		var v := 0.0
		var bas_x := 0.0
		if konus:
			if not _konus:
				don = h.rotation
				_v = Vector3.ZERO
				_son = Vector3.INF
				if _yapay or _obek.is_empty() or _t - _t0 > float(_obek[-1][1]) + 0.5:
					_yapay = true
					_t0 = _t
					_obek.clear()
					_tepe.clear()
			if _yapay and (_obek.is_empty() or _t - _t0 > float(_obek[-1][1]) + 0.3):
				_t0 = _t
				_obek.clear()
				_tepe.clear()
				_uydur(0.1, _r.randf_range(3.0, 6.0))
			var lt := _t - _t0
			var hed := Vector3.ZERO
			var kac := Vector2.ZERO
			var esya := Vector3.INF
			for i in _obek.size():
				var b: Array = _obek[i]
				# Göz ve baş sözden ve koldan önce döner (önceki öbek bitmek üzereyken)
				var erken := maxf(float(b[0]) - BAS_ERKEN, float(_obek[i - 1][1]) - 0.15 if i > 0 else -1e9) if _oncu else float(b[0]) - 0.12
				if _oncu and i + 1 < _obek.size() and lt >= maxf(float(_obek[i + 1][0]) - BAS_ERKEN, float(b[1]) - 0.15):
					continue
				if lt >= erken and lt < float(b[1]) + 0.1:
					var u := clampf((lt - float(b[0])) / maxf(float(b[1]) - float(b[0]), 0.1), 0.0, 1.0)
					hed = Vector3(lerpf(OBEK_BAS, OBEK_BAS if b[5] else OBEK_SON, u), 0.0, float(b[2]))
					if lt < float(b[4]):
						kac = b[3]
					if absf(_t0 + float(b[0]) - _ob) > 0.01:
						_yeni_obek(b)
						if not _esya_bakti and (i > 0 or _obek.size() == 1) and is_instance_valid(rg._held) and not rg._held_read \
								and not rg._held.has_meta("devir_q"):
							_esya_bakti = true
							_esya_t = _t + ESYA_BAK.x + (BAS_ERKEN if _oncu else 0.0)
							_esya_son = _esya_t + ESYA_BAK.y
					break
			if _t < _isr_t + ISARET_BAK_SN.x:
				kac = Vector2(_isr_y, 0.0)
			if _t >= _esya_t and _t < _esya_son:
				esya = _esyaya()
			for p: Array in _tepe:
				var d := _darbe(lt - float(p[0]), VURGU_IN, VURGU_DON)
				if d > v:
					v = d
					bas_x = d * lerpf(VURGU.x, VURGU.y, float(p[1]))
			ek = Vector3(hed.x + kac.y, kac.x, hed.z) * ag
			var bak := _bakis() if not yatik else Vector3.ZERO
			if rg._held_read:
				bak = Vector3(0.2, bak.y * 0.3, 0.0)
			var tam := bak + ek
			if esya != Vector3.INF:
				tam = Vector3(esya.x, esya.y, hed.z)
			tam.y = clampf(tam.y, -1.0, 1.0)
			# Kritik sönümlü yay (tam çözüm)
			var x := don - tam
			var c := _v + x * BAS_W
			var e := exp(-BAS_W * dt)
			don = tam + (x + c * dt) * e
			_v = (_v - c * (BAS_W * dt)) * e
		else:
			ek = Vector3.ZERO
			if _konus:
				_yapay = true
				_obek.clear()
				_tepe.clear()
		_konus = konus
		# Gövdenin öbek dönüşü ve ağırlık (yaylar; susunca yerine döner)
		var gy := _yay(govde, _gv, _gh * ag + (_gyon * GOVDE_VUR * v * ag if konus else 0.0), GOVDE_DON_W, dt)
		govde = gy.x
		_gv = gy.y
		var ay := _yay(agir, _av, _ah * _agir_pay, AGIR_W, dt)
		agir = ay.x
		_av = ay.y
		var canli := konus or _t < _tep_son
		agir_w = move_toward(agir_w, ag if canli else 0.0, dt / (1.0 if canli else 1.8))
		if not canli:
			_gh = 0.0
		_din_t -= dt
		if konus or rg.stare_t <= 0.0 or not _dinler:
			_din_h = Vector3.ZERO
			_din_t = 0.0
		elif _din_t <= 0.0:
			_din_t = _r.randf_range(DINLE_SN[_can].x, DINLE_SN[_can].y)
			var dl: Vector3 = DINLE[_can]
			_din_h = Vector3(_r.randf_range(-0.6, 1.0) * dl.x, _r.randf_range(-1.0, 1.0) * dl.y, _r.randf_range(0.3, 1.0) * dl.z * (1.0 if _r.randf() < 0.5 else -1.0))
		var dx := _din - _din_h
		var dc := _din_v + dx * 5.0
		var de := exp(-5.0 * dt)
		_din = _din_h + (dx + dc * dt) * de
		_din_v = (_din_v - dc * (5.0 * dt)) * de
		var onx := 0.0
		for i in range(_onay.size() - 1, -1, -1):
			var u := _t - float(_onay[i][0])
			if u >= ONAY_DON:
				_onay.remove_at(i)
			else:
				onx += _darbe(u, ONAY_IN, ONAY_DON) * float(_onay[i][1])
		rg.vurgu = v * minf(ag * 4.0, 1.0)
		rg.bas_ek = Vector3((bas_x + onx) * ag, 0.0, 0.0) + _din * ag
		suruyor = konus or agir_w > 0.0 or absf(govde) > 0.002 or not _onay.is_empty() or not rg._onaylar.is_empty() or _din.length() > 0.002

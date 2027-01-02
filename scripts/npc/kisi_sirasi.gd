extends RefCounted
## KİŞİ SIRASI (28 Aralık, kasma): her karede hangi kişinin baştan hesaplanacağına (Rig adımı + GDeri pozu) tek yer karar verir.
## Eskiden 12 m içindeki herkes her karede, uzaktakiler "N karede bir" hesaplanıyordu: 26'da karede ~50-66 tam hesap (kare 135+ ms), kare
## uzadıkça uzaktakiler daha da seyrek kıpırdıyordu. Şimdi ölçü EKRANDAKİ HATA: kişinin son hesabından beri uçlarının (el, ayak, baş) ve
## kökünün ekranda gideceği yol (piksel). Yarım pikseli geçen ya da süresi dolan sıraya girer; en çok görünen önce; karenin süre bütçesi
## (BUTCE_AZ..BUTCE_COK ms) dolunca kalanlar sonraki kareye yaşlanarak kalır. Nefes alan nöbetçi saniyede 8-10, koşan her karede.
## Rig adımı ve model AYNI karede, birikmiş süreyle ilerler (uzak_adim.gd): alet ile el ayrılmaz.
## Bütçe dışı (her karede): konuşma kartındaki, elden ele veren/alan, stüdyo görüntüsündeki kişi (K.zor).
## KISI_SIRA0=1: eski kural (GDeri._seyrek).

static var acik := not OS.has_environment("KISI_SIRA0")
const AraPoz := preload("res://scripts/npc/ara_poz.gd")
const ESIK := 0.6                # piksel (1080 satırlık görüntüde): bundan azı görünmez
const ESIK_ARA := 1.0            # piksel: ara poz çizilirken uçların düz geçişten sapması (iv t^2 / 8)
const ESIK_KOK := 4.0            # piksel: kökün son hesaptaki gidişinden sapması (yürümeye başladı, durdu, döndü)
const YAKIN := 14.0
const SURE := Vector3(0.11, 0.16, 0.26)      # sn: hiç kıpırdamasa da en geç: yakın, orta (30 m'ye dek), uzak
static var SURE_ARA := Vector3(0.16, 0.25, 0.3 if OS.has_environment("KISI_UZAK0") else 0.6)   # ara poz çizilirken
const SURE_KOS := Vector3(0.05, 0.1, 0.15)   # ara poz çizilirken yürüyen, vuran, çalışan
const SURE_DIS := 0.6            # kadraj dışı
const SURE_GIZLI := 0.3          # görünmeyen: yalnız betiğin adımı
const YAS_EN := 1.2              # sn: kadrajda ve yakındayken bu kadar beklemişlerin en eski YAS_KAC'ı öne geçer (bütçe aynı, yalnız sıra): yavaş
const YAS_KAC := 2               # karede duranlar koşanların ardında donup kalıyordu (0: okçular). Hepsi geçseydi bu kez dövüşenler beklerdi
const DIS_PAY := 0.1             # kadraj dışında hatanın ağırlığı (gölgesi görülebilir)
static var BUTCE_PAY := 0.3      # karenin en çok bu kadarı
static var BUTCE_AZ := 5.0       # ms
static var BUTCE_COK := 12.0
## Yerel (C++) yol açıkken kişi başına süre 1,0 -> 0,43 ms: bütçenin yarısında yine daha çok kişi hesaplanır, artan süre kareye kalır
const BUTCE_YEREL := Vector3(0.16, 2.8, 6.0)
static var _butce_ok := false
const EN_AZ := 3                 # bütçe ne olursa olsun karede bu kadar kişi
const PAY := 1.25                # ölçülen (GDeri) süreye Rig adımının payı
const DON_KOL := 0.45            # m: dönen gövdede ucun eksene uzaklığı

static var ara := 0              # iki tam hesap arası en çok bu kadar kare olabilir (kare damgalı yerlerin tazelik sınırı)
static var kare_ms := 16.0
static var say := PackedInt64Array([0, 0, 0, 0])      # ölçüm: kare, sıraya giren, hesaplanan, zorunlu
static var isin0 := OS.has_environment("KISI_ISIN0")
static var isin_sinir := 27.0    # m: ayağının altına zemin ışını atılan en uzak kişi (en yakın 14; GAyak.isin_izin)
static var _isin_t := 0.0
static var _ara_us := 0
static var _l: Array[K] = []
static var _kare := -1


class K extends RefCounted:
	var gd: Node
	var kisi: Node3D
	var sira := -1               # bu numaralı karede hesaplanır
	var t := INF                 # son hesaptan beri (sn); INF: hemen
	var v := 0.6                 # uçların kişiye göre hızı (m/sn)
	var us := 900.0              # bir hesabın süresi
	var yer := Vector3.INF       # son hesapta kök
	var yon := Vector3.ZERO
	var icinde := true           # kadrajda
	var gizli := false
	var zor := false             # her karede
	var aletli := false
	var kes := true              # görünür oldu / kadraja girdi: geçişsiz çizilir
	var ik_kare := -9            # eli hesaptan sonra bir yere bağlayan betik (el_ik.gd) son bu karede yazdı: her karede
	var d := 10.0                # kameraya uzaklık (m)
	var px := 80.0               # orada 1 m kaç piksel
	var iv := 8.0                # uçların ivmesi (m/sn2)
	var hiz := 0.0               # kökün hızı ve dönüşü (son iki hesap arası)
	var don := 0.0
	var kv := Vector3.ZERO
	var yv := Vector3.ZERO
	var rig: Rig
	var act := ""
	var kon := false
	var uh := PackedVector3Array()
	var uc := PackedVector3Array()
	var kem := PackedInt32Array()

	## Tam hesaptan sonra: uçlar kişiye göre ne hızla gitti (hızlanma hemen, yavaşlama iki üç hesapta)
	func olc(skel: Skeleton3D, dt: float) -> void:
		var g := kisi.global_transform
		var m := g.affine_inverse() * skel.global_transform
		var ilk := uc.size() != kem.size()
		if ilk:
			uc.resize(kem.size())
			uh.resize(kem.size())
		var en := 0.0
		var eni := 0.0
		for j in kem.size():
			var p := m * skel.get_bone_global_pose(kem[j]).origin
			if not ilk and dt > 0.0:
				var h := (p - uc[j]) / dt
				en = maxf(en, h.length_squared())
				eni = maxf(eni, h.distance_squared_to(uh[j]))
				uh[j] = h
			uc[j] = p
		if not ilk and dt > 0.0:
			var al := 1.8 if aletli else 1.0
			var h := minf(sqrt(en) * al, 12.0)
			v = h if h > v else lerpf(v, h, 0.5)
			h = minf(sqrt(eni) / maxf(dt, 0.03) * al, 120.0)      # çok kısa aralıkta ölçülen ivme titremedir
			iv = h if h > iv else lerpf(iv, h, 0.35)
			if yer != Vector3.INF and g.origin.distance_to(yer) < 3.0:
				kv = (g.origin - yer) / dt
				yv = (g.basis.z - yon) / dt
			else:
				kv = Vector3.ZERO
				yv = Vector3.ZERO
			hiz = kv.length()
			don = yv.length()
		yer = g.origin
		yon = g.basis.z


static func ekle(gd: Node, kisi: Node3D, kem: PackedInt32Array) -> K:
	for k in _l:
		if k.gd == gd:
			k.t = INF
			return k
	var y := K.new()
	y.gd = gd
	y.kisi = kisi
	y.kem = kem
	y.rig = gd.rig
	_l.append(y)
	return y


static func cikar(k: K) -> void:
	_l.erase(k)


## Bu kişi sıradaki karede hesaplanır (olay: konuşma kartı açıldı, vuruldu, eşya aldı)
static func hemen(kisi: Node) -> void:
	var gd := kisi.get_node_or_null("GDeri") if kisi != null else null
	if gd != null and gd.get("_sr") != null:
		gd._sr.t = INF


## Karede bir kez (ilk soran kişi): bu karede hesaplanacakları seçer
static func plan(dt: float) -> void:
	var f := Engine.get_process_frames()
	if f == _kare:
		return
	var once := _kare
	_kare = f
	kare_ms = lerpf(kare_ms, clampf(dt * 1000.0, 1.0, 250.0), 0.15)
	ara = maxi(2, ceili(maxf(SURE_ARA.z, SURE_DIS) * 1000.0 / maxf(kare_ms, 1.0)) + 1)
	var tree := Engine.get_main_loop() as SceneTree
	var kam := tree.root.get_camera_3d()
	var ters := Transform3D.IDENTITY
	var od := 0.0
	var ex := 0.0
	var ey := 0.0
	if kam != null and kam.projection == Camera3D.PROJECTION_PERSPECTIVE:
		var bo := tree.root.get_visible_rect().size
		var en := bo.x / maxf(bo.y, 1.0)
		var td := tan(deg_to_rad(kam.fov) * 0.5)
		ey = td if kam.keep_aspect == Camera3D.KEEP_HEIGHT else td / en
		ex = ey * en
		od = 540.0 / ey
		ters = kam.global_transform.affine_inverse()
	if not _butce_ok:
		_butce_ok = true
		if load("res://scripts/npc/hiz.gd").al() != null and not OS.has_environment("KISI_BUTCE0"):
			BUTCE_PAY = BUTCE_YEREL.x
			BUTCE_AZ = BUTCE_YEREL.y
			BUTCE_COK = BUTCE_YEREL.z
	var ara_acik: bool = AraPoz.acik
	var aday := PackedFloat64Array()
	var yasli := PackedFloat64Array()
	var butce := clampf(kare_ms * BUTCE_PAY, BUTCE_AZ, BUTCE_COK) * 1000.0
	butce -= float(AraPoz.say[2] - _ara_us) * 0.5      # geçen karede ara pozların süresi
	_ara_us = AraPoz.say[2]
	var silinen := false
	for i in _l.size():
		var k := _l[i]
		if not is_instance_valid(k.kisi) or not is_instance_valid(k.gd):
			silinen = true
			continue
		var bos := k.sira == once and k.t > 0.0      # sıra verildi, işlemedi (durdurulmuş, kapatılmış): bütçeden yemesin
		k.t += dt
		if bos:
			k.sira = f
			continue
		if od > 0.0:      # her karede hesaplananın da uzaklığı güncel kalsın (zor ve ik_kare ona bakar)
			k.d = maxf((ters * (k.kisi.global_position + Vector3(0.0, 0.9, 0.0))).length(), 0.6)
			k.px = od / k.d
		if k.zor or od == 0.0 or k.ik_kare >= f - 1:
			k.sira = f
			butce -= k.us * PAY
			say[3] += 1
			continue
		if not k.kisi.is_visible_in_tree():
			k.gizli = true
			if k.t >= SURE_GIZLI:
				k.sira = f
			continue
		var g := k.kisi.global_transform
		var p := ters * (g.origin + Vector3(0.0, 0.9, 0.0))
		var d2 := p.length_squared()
		var z := maxf(-p.z, 0.0)
		var ic := d2 < 16.0 or (-p.z > -3.0 and absf(p.x) < z * ex + 3.0 * (1.0 + ex) and absf(p.y) < z * ey + 3.0 * (1.0 + ey))
		if k.gizli or (ic and not k.icinde):      # görünür oldu / kadraja girdi: hemen
			k.t = INF
			k.kes = true
		k.gizli = false
		k.icinde = ic
		var o: float
		var d := maxf(sqrt(d2), 0.6)
		k.d = d
		k.px = od / d
		if d < 30.0:      # işi değişti, konuşmaya başladı / bitirdi: hemen
			var ko: bool = k.kisi.get("talking") == true
			if ko != k.kon or k.rig.activity != k.act:
				k.kon = ko
				k.act = k.rig.activity
				k.t = INF
		if k.t == INF:
			o = 1e6 - d
		elif ara_acik and ic:
			var h := minf(k.v * k.t / ESIK, k.iv * k.t * k.t * 0.125 / ESIK_ARA)      # sıçrama ya da düz geçişten sapma: küçüğü
			# Ölçüsü hiç yazılmamış kişinin (yer INF) sapması sonsuz çıkıyor, her karede sıranın başını tutuyordu: geri kalanlar donup kalıyordu
			var sap := 0.0 if k.yer == Vector3.INF else (g.origin - k.yer - k.kv * k.t).length() + DON_KOL * (g.basis.z - k.yon - k.yv * k.t).length()
			h = maxf(h, sap * (1.0 if d < YAKIN else 0.25) / ESIK_KOK)
			if k.aletli and d < 25.0 and k.gd._alet_oynadi():      # aleti dışarıdan (tween) oynadı: el arkada kalmasın
				h += 0.06 / ESIK
			var s := SURE_KOS if k.v > 1.0 or k.kon else SURE_ARA
			o = maxf(h * k.px, k.t / (s.x if d < YAKIN else (s.y if d < 30.0 else s.z)))
		else:
			var yol := k.v * k.t
			if g.origin != k.yer:
				yol += minf(g.origin.distance_to(k.yer), 3.0)
			if g.basis.z != k.yon:
				yol += DON_KOL * g.basis.z.distance_to(k.yon)
			if k.aletli and ic and d < 25.0 and k.gd._alet_oynadi():      # aleti dışarıdan (tween) oynadı: el arkada kalmasın
				yol += 0.06
			if ic:
				o = maxf(yol * od / (d * ESIK), k.t / (SURE.x if d < YAKIN else (SURE.y if d < 30.0 else SURE.z)))
			else:
				o = maxf(yol * od * DIS_PAY / (d * ESIK), k.t / SURE_DIS)
		if ic and k.t > YAS_EN and k.t != INF and d < 30.0:
			yasli.append(floorf(minf(k.t, 1e5) * 1000.0) * 4096.0 + i)
		if o >= 1.0:
			aday.append(floorf(minf(o, 1e6) * 1000.0) * 4096.0 + i)
	say[0] += 1
	say[1] += aday.size()
	yasli.sort()
	for j in range(yasli.size() - 1, maxi(yasli.size() - 1 - YAS_KAC, -1), -1):
		aday.append(floorf(1e5 * 1000.0) * 4096.0 + fmod(yasli[j], 4096.0))
	aday.sort()
	var n := 0
	for j in range(aday.size() - 1, -1, -1):
		var k := _l[int(fmod(aday[j], 4096.0))]
		if k.sira == f:      # en eskiler arasında zaten sıra aldı
			continue
		if n >= EN_AZ and butce < k.us * PAY * 0.5:
			break
		k.sira = f
		butce -= k.us * PAY
		n += 1
	say[2] += n
	_isin_t -= dt
	if _isin_t <= 0.0:
		_isin_t = 0.3
		var u := PackedFloat32Array()
		for k in _l:
			if is_instance_valid(k.kisi) and not k.gizli and k.d < 27.0:
				u.append(k.d)
		u.sort()
		var y := u[13] + 0.5 if u.size() > 14 else 27.0
		if absf(y - isin_sinir) > 0.7:      # sınırda gidip gelmesin
			isin_sinir = y
	if silinen:
		_l = _l.filter(func(k: K) -> bool: return is_instance_valid(k.kisi) and is_instance_valid(k.gd))

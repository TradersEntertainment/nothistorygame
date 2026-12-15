extends RefCounted
## G34 YERE BASMA (GDeri modelinin ayakları; sahibi: "genel olarak tüm karakterlerde … yere basma fiziği bozuk,
## karakterler yere basmıyor kayıyor"). Bacakların hedefini kurar; IK'yı GDeri uygular (iki kemikli _ik).
##
## Bacaklar modelin kendi animasyonundan gelir (katman 1, ve katman 2'de ayakta/yürürken: konuşan, jest yapan, eşya
## taşıyan da). Bu modül animasyonun ayağını DÜNYAYA bağlar:
##   kip 2 (yürü/koş: walk/run animasyonu): animasyonun ayağı en alçak noktasına inince o yer ebeveyn uzayında (taşıyıcı:
##     gemi, kayık) kilitlenir; kilitliyken bilek orada kalır, ayak kalkınca kilit farkı havada söner. Adım boyu ve
##     doğrultusu hızla eşlenir (GDeri: yavaşta kısa adım, yan/geri yürüyüşte adım hız doğrultusunda).
##   kip 1 (dur ve 0,35 m/sn altı yavaş hareket: boşta animasyonu): iki ayak dünyaya kilitli. Gövde dönünce ya da kişi
##     kayınca ayak yerinde kalır; ayağın animasyondaki yeri ("ev") ADIM_D'den uzaklaşınca ya da ayak ADIM_ACI'dan çok
##     dönünce ayak kalkar, kavisle yeni yerine basar (yordamsal adım; aynı anda tek ayak, sırayla). Yavaş yürüyüşte
##     adımlar kendiliğinden ardışık gelir (iniş yeri hızla öngörülür): kısa adımlı yürüme.
## Zemin: ayak başına ışın (Unclip.floor_hit: görünen/basılabilir zemin), taban ortası, topuk ve burun. Bilek tabanın
## zemin yüksekliğine; taban zemin eğimine döner (EGIM_EN'e dek); basamak kenarında ayak üst basamağa alınır (burun
## basamağın içinde, topuk havada kalmaz). Leğen (model) alçak ayağın zeminine iner, bacak yetişmiyorsa yetişecek kadar
## (diz kırılır). Işın yalnız yakın (ISIN_LOD) ve görünen kişide; ötekinde zemin modelin taban düzlemi sayılır.

const Unclip_ := preload("res://scripts/npc/unclip.gd")

## Kilit: animasyonun ayağı en alçak noktasının bu kadar üstüne (model birimi; kadro modellerinde bacak 0,44–0,52 birim,
## dünyada ≈ ×2: 2,3 cm / 4,8 cm) inince basar, BIRAK'ı aşınca kalkar.
## Kilitliyken bilek animasyonun topuk kalkışı kadar yükselir (yatayda yerinde): topuk kalkarken bilek ileri gidiyor,
## taban yerde kayıyordu; kalkış bilek ≈ 5 cm yükselince (taban yerden ayrılmış)
const TEMAS := 0.012
const BIRAK := 0.025
## Yordamsal adım (dünya m × ölçek): evden uzaklık, dönüş açısı (rad, ≈26°), süre (sn), tepe yüksekliği, iki adım arası
const ADIM_D := 0.11
const ADIM_ACI := 0.45
const ADIM_T := 0.28
const ADIM_H := 0.08
const ADIM_ARA := 0.03
## Yavaş yürüyüşte (kişi ilerliyor) adım: evden bu kadar uzaklaşınca, iniş yeri hızın bu kadar saniyesi önde (kısa
## sürtünme adımı değil, belirgin adım); yerinde dönüşte iniş açısı dönüş hızının bu kadar saniyesi ileride
const ADIM_D_YURU := 0.15
const ONDE_T := 0.7
const DONUS_T := 0.35
## Yürüyüşte kilit bu kadar (× ölçek) ayrılırsa bırakılır (dönüşte ani doğrultu değişimi); kalan fark havada söner
const KOP := 0.32
const SALIM := 0.14
## Işın: kameraya uzaklık sınırı; kökün üstünden/altından aranan zemin
const ISIN_LOD := 25.0
const ISIN_UST := 0.5
const ISIN_ALT := 0.9
## Leğenin inişi/çıkışı sınırı (m)
const PEL_ALT := -0.45
const PEL_UST := 0.3
## Taban en çok bu kadar eğilir (rad, ≈24°)
const EGIM_EN := 0.42
## Topuk ve burun ışını (bilekten, kişinin önü doğrultusunda; m × ölçek); bu kadar farkta basamak kenarı sayılır
const TOPUK := 0.05
const BURUN := 0.14
const BASAMAK := 0.035

var g                         # GDeri
var kip := 0                  # 0 yok, 1 dur, 2 yürü
var bas := [false, false]     # ayak kilitli (ebeveyn uzayında)
var p_bas := [Vector3.ZERO, Vector3.ZERO]
var q_bas := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var n_bas := [Vector3.UP, Vector3.UP]
var adim := [-1.0, -1.0]      # yordamsal adımın ilerlemesi (0..1; < 0 yok)
var a_bas := [Vector3.ZERO, Vector3.ZERO]
var a_son := [Vector3.ZERO, Vector3.ZERO]
var a_qa := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var a_qb := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var a_h := [ADIM_H, ADIM_H]
var ek := [Vector3.ZERO, Vector3.ZERO]          # salınımda sönen kilit farkı (ebeveyn uzayı)
var ek0 := [Vector3.ZERO, Vector3.ZERO]         # bırakıldığı andaki fark
var ek_u := [1.0, 1.0]                          # farkın sönüşü (0..1): ayak kavisle animasyonun yerine gider
var zs := [NAN, NAN]                            # salınan ayağın altındaki zemin (yumuşatılmış, ebeveyn uzayı)
var zg := [0.0, 0.0]                            # bu karede ayağın zemini (ebeveyn uzayı y)
var hedef := [Vector3.ZERO, Vector3.ZERO]       # bilek hedefi (ebeveyn uzayı)
var hedef_q := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var son := [Vector3.INF, Vector3.INF]           # bir önceki karenin hedefi
var son_q := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var dbg_lw := [0.0, 0.0]
## Bir önceki karede IK'nın bilek hedefine yetişemediği kadar (m; GDeri yazar): duran ayak hedefine erişemiyorsa adım atar
var ik_hata := [0.0, 0.0]
var dbg_pel := [0.0, 0.0, 0.0, 0.0]
var pel := 0.0
var vel := Vector3.ZERO
var yaw_hiz := 0.0      # gövdenin dikey eksende dönüş hızı (rad/sn): yerinde dönüşte adım ileriye
## Önde basamak (yürüyüş yönünde 35 cm önün zemini kökünkinden BASAMAK'tan çok farklı): 0..1, yumuşak. GDeri bununla
## merdivende adımı kısaltır (tam adımda salınan ayak iki basamak yukarıya uzanıp bacak yatay kalıyordu)
var merdiven := 0.0
var _mr_t := 0.0
var _mr_h := 0.0
var _yaw := INF
var isin := true
## Kilit başlarken (kip 0 → 1/2) ayakların dünyadaki yeri (modelin son karesi): ayak oradan kilitlenir, evine adımla gider
var baslangic: Array = []
## Yürüyüşte animasyonun zamanından basma (GDeri: döngü maskesi; null: yükseklik eşiği)
var basma: Array = [null, null]
var _ara := 0.0
var _son_adim := -1
var _lp := Vector3.INF
var _pt := Transform3D.IDENTITY
var _pi := Transform3D.IDENTITY
var _pq := Quaternion.IDENTITY
var _fwd := Vector3.BACK
var _root := Vector3.ZERO
var _tb := 0.07
var _sc := 1.0       # modelin dünya ölçeği (model birimi → m)
var _ks := 1.0       # kişinin ölçeği (çocukta < 1): metre cinsinden eşikler bununla
## Zemin önbelleği (ayak başına): son sorgunun xz'si, sonucu, yaşı
var _zc_p := [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
var _zc := [[], [], [], []]
var _zc_t := [0.0, 0.0, 0.0, 0.0]
## Ölçüm (başarım): bu karedeki ışın sayısı (statik toplam)
static var isin_say := 0


func _init(gd) -> void:
	g = gd


func sifirla() -> void:
	kip = 0
	bas = [false, false]
	adim = [-1.0, -1.0]
	ek = [Vector3.ZERO, Vector3.ZERO]
	ek_u = [1.0, 1.0]
	zs = [NAN, NAN]
	son = [Vector3.INF, Vector3.INF]
	_zc_p = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
	_lp = Vector3.INF
	vel = Vector3.ZERO


## Ebeveyn uzayında p'nin altındaki zemin [y, normal] (ebeveyn uzayı). Işın kapalıysa ya da zemin yoksa taban düzlemi.
func _isin(p: Vector3, duz_y: float) -> Array:
	if not isin:
		return [duz_y, Vector3.UP, false]
	var w := _pt * Vector3(p.x, _root.y, p.z)
	isin_say += 1
	var h := Unclip_.floor_hit(g.kisi, w, ISIN_UST, ISIN_ALT)
	if h.is_empty():
		return [duz_y, Vector3.UP, false]
	var y := (_pi * Vector3(w.x, float(h[0]), w.z)).y
	if y < _root.y - 0.35 * _ks:
		# Kökün 35 cm'den çok altı: kişi görünen ama çarpışmasız bir döşemede (sur yolu, iskele ağı) ya da kenarda; ayak
		# aşağıdaki çarpışmaya inmez (Ayak'ın kuralı: 26'da döşeme ağındakiler 50 cm gömülüyordu)
		return [duz_y, Vector3.UP, false]
	var n := (_pi.basis * (h[1] as Vector3)).normalized()
	if n.y < 0.55:
		n = Vector3.UP
	return [y, n, true]


## Taban için zemin: orta (bilek altı), topuk ve burun. Burun ya da topuk daha yüksek bir basamağın içine düşüyorsa
## (basamak kenarı) kenar üç ışınla bulunur ve ayak kenardan en az kayacak yöne, tümüyle tek basamağa alınır (topuk
## havada, burun basamağın içinde kalmaz). Dönüş [taban xz'si (kaymış olabilir), y, normal].
func _taban_zemin(p: Vector3, duz_y: float) -> Array:
	var m := _isin(p, duz_y)
	if isin and not m[2]:
		# Ayağın altı boşluk ya da kökün çok altı (kişi bir kenarda, sur yolunun ucunda): ayak kalçanın altına doğru, kökün
		# zeminine çekilir (havada asılı kalmaz; Ayak'ın kenar kuralı)
		for k in [0.5, 1.0]:
			var q := p.lerp(Vector3(_root.x, p.y, _root.z), k)
			var mq := _isin(q, duz_y)
			if mq[2]:
				return [q, mq[0], mq[1]]
	if not isin or not m[2]:
		return [p, m[0], m[1]]
	var f := _fwd * _ks
	var my: float = m[0]
	var t := _isin(p + f * BURUN, duz_y)
	var h := _isin(p - f * TOPUK, duz_y)
	var on: bool = t[2] and float(t[0]) - my > BASAMAK
	var arka: bool = h[2] and float(h[0]) - my > BASAMAK
	if not on and not arka:
		var n: Vector3 = m[1]
		if (t[2] and absf(float(t[0]) - my) > BASAMAK) or (h[2] and absf(float(h[0]) - my) > BASAMAK):
			n = Vector3.UP      # kenarın üstünde (aşağı basamak önde/arkada): taban düz, ortası basar
		return [p, my, n]
	# Kenar: önde (burun yüksek basamakta) ya da arkada (topuk yüksek basamakta)
	var yon := 1.0 if on else -1.0
	var lo := 0.0
	var hi := BURUN if on else TOPUK
	for k in 3:
		var md := (lo + hi) * 0.5
		var r := _isin(p + f * (md * yon), duz_y)
		if r[2] and float(r[0]) - my > BASAMAK:
			hi = md
		else:
			lo = md
	var kenar := (lo + hi) * 0.5
	# Seçenek 1: kenarı aşıp yüksek basamağa (topuk kenarın 1 cm ötesinde); 2: geri çekilip alçak basamakta kalmak
	var ileri := kenar + (TOPUK if on else BURUN) + 0.01
	var geri := (BURUN if on else TOPUK) - kenar + 0.01
	var q := p + f * (yon * ileri) if ileri <= geri else p - f * (yon * geri)
	var r2 := _isin(q, duz_y)
	if r2[2]:
		return [q, r2[0], Vector3.UP]
	return [p, maxf(my, float(t[0]) if on else float(h[0])), Vector3.UP]


## Önbellekli tek ışın (salınım, dururken tazeleme)
func _zemin_tek(s: int, p: Vector3, duz_y: float, dt: float, esik: float, yas: float) -> Array:
	_zc_t[s] -= dt
	var cp: Vector3 = _zc_p[s]
	if cp.x != INF and _zc_t[s] > 0.0 and Vector2(cp.x - p.x, cp.z - p.z).length() < esik and not (_zc[s] as Array).is_empty():
		return _zc[s]
	_zc_p[s] = p
	_zc_t[s] = yas
	_zc[s] = _isin(p, duz_y)
	return _zc[s]


static func _egim(n: Vector3) -> Quaternion:
	if n.y > 0.9999:
		return Quaternion.IDENTITY
	var q := Quaternion(Vector3.UP, n.normalized())
	var a := q.get_angle()
	if a > EGIM_EN:
		q = Quaternion.IDENTITY.slerp(q, EGIM_EN / a)
	return q


static func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Kare başı: animasyonun bacak verisinden bu karenin bilek hedeflerini ve leğenin inişini kurar.
##   ev: animasyonun bilek noktası (dünya; adım boyu/doğrultusu eşlenmiş), ev_q: ayak kemiğinin dünya dönüşü,
##   kalk: ayağın animasyonda en alçak noktasından yüksekliği (model birimi), duz_w: modelin taban düzlemi (dünya y),
##   kalca: uyluk başları (dünya), erim: bacak boyu (dünya m). Dönüş: leğenin inişi (dünya m; model bu kadar kaydırılır).
func hazirla(dt: float, yuru: bool, ev: Array, ev_q: Array, kalk: Array, duz_w: float, kalca: Array, erim: float,
		isin_acik: bool) -> float:
	var kisi: Node3D = g.kisi
	dt = minf(dt, 0.25)     # takılma karesinde (yükleme, 0,3–0,4 sn) adım bir karede bitip yeniden başlamasın
	var par := kisi.get_parent() as Node3D
	_pt = par.global_transform if par else Transform3D.IDENTITY
	_pi = _pt.affine_inverse()
	_pq = Quaternion(_pt.basis.orthonormalized())
	_sc = g._dunya_olcek()
	_ks = _sc / maxf(float(g.olcek), 0.01)
	_tb = float(g._ayak_taban) * _sc
	_root = kisi.position
	isin = isin_acik
	var bb: Basis = g.rig.body.global_basis
	_fwd = _pi.basis * bb.z
	_fwd.y = 0.0
	_fwd = _fwd.normalized() if _fwd.length() > 0.001 else Vector3.BACK
	if _lp.x == INF or _root.distance_to(_lp) > 1.0:
		sifirla()
	elif dt > 0.0:
		var v := (_root - _lp) / dt
		v.y = 0.0
		vel = vel.lerp(v, clampf(dt * 10.0, 0.0, 1.0))
	_lp = _root
	var yaw := atan2(_fwd.x, _fwd.z)
	if _yaw != INF and dt > 0.0:
		yaw_hiz = lerpf(yaw_hiz, wrapf(yaw - _yaw, -PI, PI) / dt, clampf(dt * 10.0, 0.0, 1.0))
	_yaw = yaw
	var duz_y := (_pi * Vector3(0.0, duz_w, 0.0)).y if _pt.basis.y.normalized().y > 0.99 else _root.y
	var H: Array = [_pi * (ev[0] as Vector3), _pi * (ev[1] as Vector3)]
	var HQ: Array = [_pq.inverse() * (ev_q[0] as Quaternion), _pq.inverse() * (ev_q[1] as Quaternion)]
	# Önde basamak var mı (yarım saniyede bir, ışın açıkken)
	_mr_t -= dt
	if _mr_t <= 0.0:
		_mr_t = 0.25
		var mr_h := 0.0
		if isin and vel.length() > 0.2 * _ks:
			var vd := vel.normalized()
			var a0 := _isin(_root, _root.y)
			var a1 := _isin(_root + vd * 0.35 * _ks, _root.y)
			if a0[2] and a1[2] and absf(float(a1[0]) - float(a0[0])) > BASAMAK:
				mr_h = 1.0
		_mr_h = mr_h
	merdiven = move_toward(merdiven, _mr_h, dt * 4.0)
	var yeni := 2 if yuru else 1
	if kip == 0 and baslangic.size() == 2:
		for s in 2:
			var b := _pi * (baslangic[s] as Vector3)
			if _xz(b, H[s]) < 0.6 * _ks:
				var tz := _taban_zemin(b, duz_y)
				p_bas[s] = Vector3(b.x, float(tz[1]) + _tb, b.z)
				n_bas[s] = tz[2]
				q_bas[s] = _egim(tz[2]) * (HQ[s] as Quaternion)
				bas[s] = true
				son[s] = p_bas[s]
				son_q[s] = q_bas[s]
		baslangic = []
	if yeni != kip:
		_gecis(yeni, H, HQ, duz_y)
	if kip == 2:
		_yuru(dt, H, HQ, kalk, duz_y)
	else:
		_dur(dt, H, HQ, duz_y, kalca, erim)
	# Leğen: alçak ayağın zeminine (ama ayak hedefi bacağın erimini aşmasın)
	var gmin: float = minf(zg[0], zg[1])
	var hedef_pel := (_pt * Vector3(_root.x, gmin, _root.z)).y - duz_w
	for s in 2:
		var T := _pt * (hedef[s] as Vector3)
		var K: Vector3 = kalca[s]
		var hd := _xz(T, K)
		if hd < erim:
			hedef_pel = minf(hedef_pel, T.y + sqrt(erim * erim - hd * hd) - K.y)
	dbg_pel = [(_pt * Vector3(_root.x, gmin, _root.z)).y - duz_w, hedef_pel, duz_w, _pt.origin.y + _root.y]
	hedef_pel = clampf(hedef_pel, PEL_ALT, PEL_UST)
	pel = lerpf(pel, hedef_pel, clampf(dt * (25.0 if hedef_pel < pel else 8.0), 0.0, 1.0))
	return pel


func _gecis(yeni: int, H: Array, HQ: Array, duz_y: float) -> void:
	for s in 2:
		if yeni == 2:
			if adim[s] >= 0.0:
				# Yordamsal adımın ortasında yürüyüş başladı: ayak salınımda, kalan fark havada söner
				adim[s] = -1.0
				bas[s] = false
				_birak(s, (son[s] as Vector3) - (H[s] as Vector3) if son[s] != Vector3.INF else Vector3.ZERO)
				zs[s] = (son[s] as Vector3).y - _tb if son[s] != Vector3.INF else NAN
		else:
			if bas[s]:
				q_bas[s] = son_q[s] if son[s] != Vector3.INF else HQ[s]
			elif son[s] != Vector3.INF:
				# Salınımdaki ayak (yürüyüş bitti): yeni yerine adımla iner
				_adim_baslat(s, son[s], son_q[s], H[s], HQ[s], duz_y, Vector3.ZERO)
	kip = yeni


## Kilit bırakıldı: kalan fark (ayağın animasyondaki yerine uzaklığı) EK_T'de kavisle söner (yerde sürünmez)
const EK_T := 0.26

func _birak(s: int, e: Vector3) -> void:
	if e.length() > 0.9 * _ks:
		e = Vector3.ZERO      # bacak boyundan uzak fark (ışınlanma, sahne kesmesi): ayak yerine geçer
	ek[s] = e
	ek0[s] = e
	ek_u[s] = 0.0 if e.length() > 0.01 * _ks else 1.0


func _yuru(dt: float, H: Array, HQ: Array, kalk: Array, duz_y: float) -> void:
	for s in 2:
		var h: Vector3 = H[s]
		var lw: float = maxf(0.0, float(kalk[s])) * float(g.olcek)
		dbg_lw[s] = lw
		var temas := float(kalk[s]) < (BIRAK if bas[s] else TEMAS)
		if basma[s] != null:
			# Döngünün basma dilimi (kare hızından bağımsız); topuk kalkışı (BIRAK) kilitliyken sürer
			temas = bool(basma[s]) or (bas[s] and float(kalk[s]) < BIRAK)
		var simdi := false
		if temas and not bas[s] and float(ek_u[s]) < 1.0:
			if bas[1 - s]:
				temas = false      # bırakılan fark sönmeden yeniden basmaz (ayak yerine otursun)
			else:
				simdi = true       # öbür ayak da havada: bu ayak olduğu yere hemen basar (iki ayak birden havada kalmaz)
		if temas:
			if not bas[s]:
				var bp: Vector3 = (son[s] as Vector3) if simdi and son[s] != Vector3.INF and _xz(son[s], h) < KOP * _ks else h
				var tz := _taban_zemin(Vector3(bp.x, h.y, bp.z), duz_y)
				var tp: Vector3 = tz[0]
				p_bas[s] = Vector3(tp.x, float(tz[1]) + _tb, tp.z)
				n_bas[s] = tz[2]
				bas[s] = true
				_birak(s, Vector3.ZERO)
			if _xz(p_bas[s], h) > KOP * _ks:
				bas[s] = false
				_birak(s, (p_bas[s] as Vector3) - Vector3(h.x, (p_bas[s] as Vector3).y, h.z))
				zs[s] = (p_bas[s] as Vector3).y - _tb
			else:
				hedef[s] = (p_bas[s] as Vector3) + Vector3(0, lw, 0)
				hedef_q[s] = _egim(n_bas[s]) * (HQ[s] as Quaternion)
				zg[s] = (p_bas[s] as Vector3).y - _tb
				continue
		if bas[s]:
			bas[s] = false
			_birak(s, (p_bas[s] as Vector3) - Vector3(h.x, (p_bas[s] as Vector3).y, h.z))
			zs[s] = (p_bas[s] as Vector3).y - _tb
		# Salınan ayağın zemini: altı ve 25 cm önü (basamak kenarına gelmeden yükselir); yükselişte anında, inişte yumuşak
		var z := _zemin_tek(s, h, duz_y, dt, 0.05 * _ks, 0.4)
		var zy: float = z[0]
		var onde_mi := (h - Vector3(_root.x, h.y, _root.z)).dot(_fwd) > -0.05 * _ks
		if isin and lw > 0.03 * _ks and onde_mi:
			# Yüksekteyken ve kalçanın önüne geçmişken önü (en çok 25 cm): basamak kenarına gelmeden kalkar. Arkadaki ayak
			# önündeki basamağa göre kaldırılınca geriye fırlatılmış gibi duruyordu (inceleme: "rear leg flung back")
			var on := clampf(lw / (0.1 * _ks), 0.0, 1.0) * 0.25 * _ks
			var za := _zemin_tek(s + 2, h + _fwd * on, duz_y, dt, 0.05 * _ks, 0.4)
			zy = maxf(zy, float(za[0]))
		if is_nan(zs[s]) or zy > float(zs[s]):
			zs[s] = zy
		else:
			zs[s] = lerpf(zs[s], zy, clampf(dt * 10.0, 0.0, 1.0))
		# Fark ayak yerden kalkınca söner (yerdeyken sönerse taban yerde kayar)
		var kav := 0.0
		if float(ek_u[s]) < 1.0:
			var e0: Vector3 = ek0[s]
			ek_u[s] = minf(1.0, float(ek_u[s]) + dt / EK_T)
			var u: float = ek_u[s]
			ek[s] = e0 * (1.0 - u) * (1.0 - u)      # önce hızlı söner: ayak geride asılı kalıp geriye fırlamış görünmesin
			# Kavis: animasyonun kendi kalkışı yetmiyorsa ayak en az bu kadar kalkar (uzun fark yüksek)
			var kh := clampf(Vector2(e0.x, e0.z).length() * 0.3, 0.03 * _ks, 0.06 * _ks)
			kav = maxf(0.0, kh * sin(PI * u) - lw)      # yalnız animasyonun kalkışı yetmeyen kadar (diz abartılı kalkmasın)
		else:
			ek[s] = Vector3.ZERO
		hedef[s] = Vector3(h.x, float(zs[s]) + _tb + lw + kav, h.z) + (ek[s] as Vector3)
		if basma[s] != null and not bool(basma[s]):
			# Döngü salınımda diyorsa ayak yere değmez (en az 3 cm): salınımın ortasında yere sürtüp yeniden kalkıyordu
			var hy: Vector3 = hedef[s]
			hy.y = maxf(hy.y, float(zs[s]) + _tb + 0.03 * _ks)
			hedef[s] = hy
		hedef_q[s] = HQ[s]
		zg[s] = zs[s]


func _dur(dt: float, H: Array, HQ: Array, duz_y: float, kalca: Array, erim: float) -> void:
	for s in 2:
		if not bas[s] and adim[s] < 0.0:
			# İlk kare (ya da kilitsiz kalan ayak): evine basar
			var tz := _taban_zemin(H[s], duz_y)
			var tp: Vector3 = tz[0]
			p_bas[s] = Vector3(tp.x, float(tz[1]) + _tb, tp.z)
			n_bas[s] = tz[2]
			q_bas[s] = _egim(tz[2]) * (HQ[s] as Quaternion)
			bas[s] = true
	for s in 2:
		if adim[s] >= 0.0:
			adim[s] = float(adim[s]) + dt / ADIM_T
			if adim[s] >= 1.0:
				adim[s] = -1.0
				bas[s] = true
				p_bas[s] = a_son[s]
				q_bas[s] = a_qb[s]
				_ara = ADIM_ARA
				_son_adim = s
				ik_hata[s] = 0.0      # adım sırasındaki ölçüm bayat
			else:
				var u: float = adim[s]
				var e := smoothstep(0.0, 1.0, u)
				var p: Vector3 = (a_bas[s] as Vector3).lerp(a_son[s], e)
				# Dolgun kavis (kalkış ve inişte hızlı yükselir): ayak yatayda giderken yerde sürünmez
				p.y += float(a_h[s]) * sqrt(maxf(sin(PI * u), 0.0))
				hedef[s] = p
				hedef_q[s] = (a_qa[s] as Quaternion).slerp(a_qb[s], e)
				zg[s] = lerpf((a_bas[s] as Vector3).y, (a_son[s] as Vector3).y, e) - _tb
				continue
		# Basan ayağın eğimi (yürüyüşten kalan burun aşağı ya da topuk kalkık duruş) yavaşça evin düzlüğüne iner; ayağın
		# yerdeki doğrultusu (dikey eksende dönüşü) değişmez (yerinde dönmez)
		var hq: Quaternion = _egim(n_bas[s]) * (HQ[s] as Quaternion)
		var fark: Quaternion = hq * (q_bas[s] as Quaternion).inverse()
		var tw := Quaternion(0.0, fark.y, 0.0, fark.w)
		if tw.length() > 0.0001:
			var duz: Quaternion = tw.normalized().inverse() * hq
			q_bas[s] = (q_bas[s] as Quaternion).slerp(duz, clampf(dt * 6.0, 0.0, 1.0))
		hedef[s] = p_bas[s]
		hedef_q[s] = q_bas[s]
		zg[s] = (p_bas[s] as Vector3).y - _tb
	# Zemin tazelemesi (kalas kalktı, fıçı kondu): duran ayak 1–1,3 sn'de bir; değiştiyse ayak yeni zemine
	for s in 2:
		if bas[s] and isin:
			var z := _zemin_tek(s, p_bas[s], duz_y, dt, 0.02 * _ks, 1.0 + randf() * 0.3)
			var zy: float = z[0]
			if absf(zy + _tb - (p_bas[s] as Vector3).y) > 0.015 and absf(zy + _tb - (p_bas[s] as Vector3).y) < 0.3:
				var pb: Vector3 = p_bas[s]
				pb.y = move_toward(pb.y, zy + _tb, dt * 0.5)
				p_bas[s] = pb
	# Adım gereği: duran ayak evinden ADIM_D'den uzak, ADIM_ACI'dan çok dönük ya da bacak erimini aşıyor
	_ara -= dt
	if adim[0] >= 0.0 or adim[1] >= 0.0 or _ara > 0.0:
		return
	var en := 0.0
	var en_s := -1
	var ilerliyor := vel.length() > 0.08 * _ks
	for s in 2:
		var h: Vector3 = H[s]
		var hata := _xz(p_bas[s], h) / ((ADIM_D_YURU if ilerliyor else ADIM_D) * _ks)
		var aci := ((HQ[s] as Quaternion) * (q_bas[s] as Quaternion).inverse()).get_angle()
		if aci > PI:
			aci = TAU - aci
		hata = maxf(hata, aci / ADIM_ACI)
		var T := _pt * (p_bas[s] as Vector3)
		if (T - (kalca[s] as Vector3)).length() > erim * 0.995 or float(ik_hata[s]) > 0.012 * _ks:
			hata = maxf(hata, 2.0)
		# Eşitte (ikisi de adım istiyor) en son adım atmayan ayak: ayaklar sırayla (biri geride sürünmez)
		if hata > en or (hata >= 1.0 and en >= 1.0 and s != _son_adim and en_s == _son_adim):
			en = hata
			en_s = s
	if en >= 1.0 and en_s >= 0:
		# İniş yeri ve açısı hızla öngörülür: yavaş yürüyüşte ayak önde iner (belirgin adım), dönüşte dönüşün ilerisine
		var hq: Quaternion = HQ[en_s]
		if absf(yaw_hiz) > 0.3:
			hq = Quaternion(Vector3.UP, clampf(yaw_hiz * DONUS_T, -0.6, 0.6)) * hq
		_adim_baslat(en_s, p_bas[en_s], q_bas[en_s], H[en_s], hq, duz_y, vel * ONDE_T)


func _adim_baslat(s: int, p0: Vector3, q0: Quaternion, h: Vector3, hq: Quaternion, duz_y: float, onde: Vector3) -> void:
	var tz := _taban_zemin(h + onde, duz_y)
	var tp: Vector3 = tz[0]
	var p1 := Vector3(tp.x, float(tz[1]) + _tb, tp.z)
	if kip == 1 and p0.distance_to(p1) < 0.03 * _ks and q0.angle_to(_egim(tz[2]) * hq) < ADIM_ACI * 0.5:
		# Gidilecek yer bastığı yer (ev boşlukta, ayak kenara çekildi): adım yok, bir süre bekler
		bas[s] = true
		p_bas[s] = p0
		_ara = 1.0
		return
	a_bas[s] = p0
	a_son[s] = p1
	a_qa[s] = q0
	a_qb[s] = _egim(tz[2]) * hq
	n_bas[s] = tz[2]
	# Kısa adım alçak, uzun adım ve basamak yüksek kalkar
	var d := _xz(p0, p1)
	var don := q0.angle_to(a_qb[s] as Quaternion)
	a_h[s] = clampf(d * 0.45 + don * 0.06, 0.06 * _ks, ADIM_H * _ks) + maxf(0.0, p1.y - p0.y) * 0.5
	adim[s] = 0.0
	bas[s] = false
	zg[s] = p0.y - _tb


## IK sonrası: bu karenin hedefi bir sonraki kareye (kip geçişi, adımın başlangıcı)
func bitir() -> void:
	for s in 2:
		son[s] = hedef[s]
		son_q[s] = hedef_q[s]


## Dünya hedefleri (GDeri IK'sı için)
func hedef_w(s: int) -> Vector3:
	return _pt * (hedef[s] as Vector3)


func hedef_qw(s: int) -> Quaternion:
	return _pq * (hedef_q[s] as Quaternion)

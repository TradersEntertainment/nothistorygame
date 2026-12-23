class_name SarEl
extends Node3D
## G38: oyuncunun taşıdığı eşyayı saran el (birinci şahıs). Eskiden boş el (Player.free_hand) eşyanın yanındaki bir noktaya
## sıkılı yumrukla gidiyordu: sap yumruğun önünde ya da yanında kalıyor, iki elle tutulan yükte sağ el hiç görünmüyordu.
## Bu el eşyanın düğümüne bağlıdır: tutuş noktası ve sapın ekseni eşya uzayında verilir, ön kol her karede kamera uzayında
## omza bakar, parmaklar sapın yarıçapına göre kapanır (sar_tablo.gd: kol modelinin gerçek derisi silindire değene dek kapatılmış). Eşya silinince
## el de gider; görünürken Player kendi boş elini gizler. Kapatmak: GDERI_SAREL0=1 (GMODEL=0'da da yoktur).
##   SarEl.tak(player, esya, {"p": Vector3, "e": Vector3, "r": 0.016})
## p: sapın ekseni üstünde tutuş noktası (eşya uzayı) · e: başparmak yanının baktığı uç (eşya uzayı, eksen boyunca) ·
## r: sapın yarıçapı (m, gerçek; kalın yükte gövdenin yarıçapı: el üstüne yatar) · sag: sağ el · don: elin sap çevresinde
## fazladan dönüşü (derece; e içe bakarken artı: bilek yükselir) · omuz: dirseğin geldiği yer (kamera uzayı) ·
## yuz: sap değil yüzey: el açık, avuç p'ye dayanır; e yine başparmağın yönü · bilek: p bileğin yeri (pranga), el gevşek ·
## kart: ince yaprak çimdikle tutulur: p başparmağın altındaki nokta (yaprağın üstünde), e kenardan yaprağın içine, n ön yüzün
## yönü (eşya uzayı) · olc: false ise sapın kesiti eşyanın ağından ölçülmez (geniş kalasın kenarı)
static var acik := not OS.has_environment("GDERI_SAREL0")
const OMUZ := Vector3(0.2, -0.5, 0.14)            # sağ omuz (kamera uzayı); sol el aynası
const TABLO := preload("res://scripts/player/sar_tablo.gd")

var oyuncu: Player
var el: HandRig
var sag := false
var p := Vector3.ZERO
var e := Vector3.UP
var r := 0.016
var don := 0.0
var yuz := false
var bilek := false
var kart := false
var n := Vector3.BACK
var olc := true
var omuz := Vector3.INF


static func tak(pl: Player, n: Node3D, o: Dictionary) -> SarEl:
	if not acik or pl == null or n == null or pl.camera == null or pl._kol_adi() == "":
		return null
	var s := SarEl.new()
	s.name = "SarElSag" if o.get("sag", false) else "SarElSol"
	s.oyuncu = pl
	s.sag = o.get("sag", false)
	s.p = o.get("p", Vector3.ZERO)
	s.e = (o.get("e", Vector3.UP) as Vector3).normalized()
	s.r = o.get("r", 0.016)
	s.don = o.get("don", 0.0)
	s.yuz = o.get("yuz", false)
	s.bilek = o.get("bilek", false)
	s.kart = o.get("kart", false)
	s.n = (o.get("n", Vector3.BACK) as Vector3).normalized()
	s.olc = o.get("olc", true)
	s.omuz = o.get("omuz", Vector3.INF)
	s.process_priority = 90                       # taşıma salınımından sonra, kemik geçişinden (HandRig 100) önce
	n.add_child(s)
	return s


## Kucakta iki kolla taşınan yük (kütük, hasır, demet, fıçı, sepet). eks: yükün ekseni (eşya uzayı; ZERO: dik duran yük),
## ara: ellerin ortadan uzaklığı, r: gövdenin yarıçapı (m), y: dik yükte ellerin yüksekliği. Yatık yükte eller üstten
## sarar, dik yükte iki yandan
static func kucak(pl: Player, n: Node3D, eks: Vector3, ara: float, yari: float, y := 0.0) -> void:
	for sx: float in [-1.0, 1.0]:
		if eks == Vector3.ZERO:
			tak(pl, n, {"p": Vector3(0, y, 0), "e": Vector3.UP, "r": yari, "sag": sx > 0.0})
		else:
			tak(pl, n, {"p": eks * sx * ara, "e": eks * -sx, "r": yari, "sag": sx > 0.0, "don": 20.0, "omuz": Vector3(0.44 * sx, -0.55, -0.04)})


## Eşya kameradan ayrılınca (yere bırakıldı, birine verildi) el eşyayla gitmez
func _enter_tree() -> void:
	if el != null and is_instance_valid(oyuncu) and not oyuncu.camera.is_ancestor_of(self):
		visible = false
		queue_free()


func _ready() -> void:
	el = HandRig.new()
	el.kol = oyuncu._kol_adi()
	if not sag:
		el.scale = Vector3(-1, 1, 1)
	add_child(el)
	if not el.model_mi():
		queue_free()
		return
	el.pose("kart" if kart else "open")
	el.position = Vector3.ZERO
	if olc and not yuz and not bilek and not kart and r < 0.06:
		_sap_olc()
	_parmak()
	for g in el.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if sag:
		oyuncu.sar_sag = self
	else:
		oyuncu.sar_sol = self
	_yerles()


func _process(_d: float) -> void:
	if is_visible_in_tree():
		_yerles()


func _yerles() -> void:
	if not is_instance_valid(oyuncu) or not is_inside_tree() or el == null:
		return
	var esya := get_parent() as Node3D
	var cb := oyuncu.camera.global_transform.basis.orthonormalized()
	var nokta: Vector3 = esya.global_transform * p
	# Düğüm kamera eksenlerinde, ölçeksiz: eşyanın ölçeği ele geçmez
	global_transform = Transform3D(cb, nokta)
	var ek := (cb.inverse() * (esya.global_transform.basis * e)).normalized()
	var om := omuz if omuz != Vector3.INF else (OMUZ if sag else Vector3(-OMUZ.x, OMUZ.y, OMUZ.z))
	var kol := (om - oyuncu.camera.to_local(nokta)).normalized()
	if kart:
		var kx := -(cb.inverse() * (esya.global_transform.basis * n)).normalized()
		var kz := -ek
		el.yerlestir(Basis(kx, kz.cross(kx) if sag else kx.cross(kz), kz), kol, Vector3.ZERO)
		return
	# Avuç çerçevesi: x serçe yanı, z bilekten dirseğe (sapa dik bileşeni), y el sırtı (sol elde aynalı)
	var x := -ek
	var z := kol - x * x.dot(kol)
	if z.length() < 0.15:
		z = Vector3(0, -0.6, 0.8) - x * x.dot(Vector3(0, -0.6, 0.8))
	z = z.normalized().rotated(ek, deg_to_rad(don if sag else -don))
	var y := z.cross(x) if sag else x.cross(z)
	el.yerlestir(Basis(x, y, z), kol, Vector3.ZERO)


## Sapın gerçek kesiti: tutuş noktasının ±2,5 cm çevresindeki köşelerden (eşyanın kendi ağları). Modelin sapı verilen
## yarıçaptan kalın ya da ekseni kayık olabilir (çekicin sapı 1,65 yerine 2,3 cm: başparmak içine giriyordu). Köşe azsa verilen değer kalır
func _sap_olc() -> void:
	var esya := get_parent() as Node3D
	var olc := esya.global_transform.basis.get_scale()
	var u := (e * olc).normalized()
	var v1 := u.cross(Vector3.RIGHT if absf(u.x) < 0.8 else Vector3.UP).normalized()
	var v2 := u.cross(v1)
	var m := p * olc
	var lo := Vector2(INF, INF)
	var hi := -lo
	var say := 0
	for c in esya.find_children("*", "MeshInstance3D", true, false):
		if is_ancestor_of(c) or (c as Node).get_parent() is SarEl or not (c as MeshInstance3D).visible or (c as MeshInstance3D).mesh == null:
			continue
		var ust: Node = c
		while ust != esya and not ust is SarEl:
			ust = ust.get_parent()
		if ust is SarEl:
			continue
		var t := esya.global_transform.affine_inverse() * (c as MeshInstance3D).global_transform
		var ag := (c as MeshInstance3D).mesh
		if not ag is ArrayMesh:
			continue
		var kb := t * ag.get_aabb()
		if not kb.grow(0.03).has_point(p):
			continue
		for si in ag.get_surface_count():
			for v: Vector3 in ag.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var d := (t * v) * olc - m
				if absf(d.dot(u)) > 0.025:
					continue
				var q := Vector2(d.dot(v1), d.dot(v2))
				if q.length() < r * 2.6 + 0.004:
					lo = lo.min(q)
					hi = hi.max(q)
					say += 1
	if say < 10:
		return
	var yb := (hi - lo) * 0.25
	r = clampf(yb.x + yb.y, r * 0.6, r * 2.2)
	var o := (lo + hi) * 0.5
	p = (m + v1 * o.x + v2 * o.y) / olc


# ---------------------------------------------------------------- parmakların kapanması

## Sapın ekseni avucun enine (x) yatar. Parmak açıları ve sapın avuçtaki yeri tablodan (gerçek deriyle uydurulmuş), yarıçapa
## göre ara değer
func _parmak() -> void:
	if kart:
		el._senkron()
		el.socket.position = el.bas_uc() + Vector3(HandRig.KART_BAS, 0, 0)
		return
	if bilek:
		el.socket.position = Vector3(0, 0, 0.012)
		el.curl(-38.0)
		return
	var t: Array = TABLO.T.get(el.kol, TABLO.T["kol_tolga"])
	if yuz:
		# Parmaklar dümdüz: kıvrılınca uçları tepsinin bakırından yukarı çıkıyordu
		el.socket.position = Vector3(0, float(HandRig.KOL_OLCU.get(el.kol, {}).get("ic", -0.028)) - 0.006, float(t[4][2]) + 0.012)
		el.curl(0.0)
		for f in 4:
			(el.fingers[f][1] as Node3D).rotation_degrees = Vector3.ZERO
		(el.thumb[0] as Node3D).rotation_degrees = Vector3(-20, 10, -30)
		return
	var i := 0
	while i < t.size() - 2 and r > float(t[i + 1][0]):
		i += 1
	var a: Array = t[i]
	var b: Array = t[i + 1]
	var k := clampf((r - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	# Sapın ortası: avucun yüzeyi ile sap arasındaki boşluk aynı kalsın diye yarıçap payı kesin, kalanı ara değer
	var dy := lerpf(float(a[1]) + float(a[0]), float(b[1]) + float(b[0]), k)
	el.socket.position = Vector3(0, dy - r, lerpf(a[2], b[2], k))
	for f in 4:
		(el.fingers[f][0] as Node3D).rotation_degrees = Vector3(lerpf(a[3][f][0], b[3][f][0], k), 0, 0)
		(el.fingers[f][1] as Node3D).rotation_degrees = Vector3(lerpf(a[3][f][1], b[3][f][1], k), 0, 0)
	var y: Array = a if k < 0.5 else b              # başparmak çözümleri ayrık: yakın olan
	(el.thumb[0] as Node3D).rotation_degrees = y[4]
	(el.thumb[1] as Node3D).rotation_degrees = Vector3(y[5], 0, 0)
	(el.thumb[2] as Node3D).rotation_degrees = Vector3(y[6], 0, 0)

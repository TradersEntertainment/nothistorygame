class_name Horse
extends Node3D
## Binek atı: canli_kit gövdesi (kesit halkalı gövde, boyun, uzun yüz, yele, kuyruk, diz eklemli dört bacak), eyer ve süslü örtü.
## +Z'ye bakar (Person gibi). speed > 0 iken yürüyüş adımı (çapraz bacaklar birlikte), baş ve kuyruk sallanır.
## mount(person): biniciyi eyere oturtur ("ride" hareketi).
## G30: HayvanModel açıkken gövde gerçek modeldir (at_sipahi; Sultan'ın atı at_sultan, yük atı at_yuk): eyer yüksekliği
## modelden ölçülür (eyer), binici eyer kemiğine bağlı (adımın inip kalkması biniciye geçer). Arayüz aynı.

const SADDLE_Y := 1.42

var coat := Color("f2efe8")
## Model türü: "at" (sipahi atı), "at_sultan" (Sultan'ın atı; boyasız), "at_yuk" (yük/araba atı)
var tur := "at"
## Binicinin oturduğu eyer yüksekliği (host yereli; prosedürelde SADDLE_Y)
var eyer := SADDLE_Y
var eyer_z := -0.05
var _hm: HayvanModel
var mane := Color("d8d2c4")
var cloth := Color("b3262d")
var speed := 0.0
var rider: Person
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
const CK = preload("res://scripts/world/ist/canli_kit.gd")

var _ears: Array = []
var _neck: Node3D
var _tail: Node3D
var _t := 0.0
var _phase := 0.0
const AyakHayvan := preload("res://scripts/npc/ayak_hayvan.gd")
var _ah    # AyakHayvan: gövdenin zemine uyumu (eğim, yükseklik)


func _init(p_coat := Color("f2efe8"), p_cloth := Color("b3262d"), p_tur := "at") -> void:
	coat = p_coat
	cloth = p_cloth
	tur = p_tur


## Etkin cidago (m): eyer, binici ve çağıranların ölçüleri buna göre (DÜZELTME 2)
const H := 1.66


func _ready() -> void:
	if HayvanModel.var_mi(tur):
		_model_kur()
		return
	# CANLI (kalite notu 32): kesit halkalarından gövde, boyun, uzun yüz, yele, kıl kuyruk, diz/bilek eklemli bacaklar
	# (canli_kit); kutu parça yok. Arayüz aynı: _legs (kalça/omuz), _knees, _neck, _tail. Eyer yüksekliği SADDLE_Y'ye göre.
	var kit: Dictionary = CK.dugum("at", {"renk": coat, "H": 1.66, "lod": 0, "takim": ["cul", "eyer", "yular"], "cul_renk": cloth})
	add_child(kit["root"])
	var p: Dictionary = kit["p"]
	_neck = p["boyun"]
	_tail = p["kuyruk"]
	for i in 4:
		_legs.append(p["b%d" % i])
		_knees.append(p["d%d" % i])
	_ears = [p["kulak_l"], p["kulak_r"]]
	# Eyer kaşı ve örtü kenarı (altın şerit): yuvarlak kesitli ince tüpler; üzengi
	for sx: float in [-1.0, 1.0]:
		Props.cyl(self, 0.012, 0.5, Vector3(sx * 0.4, 1.38, 0.08), Color("3a2a1c"), Vector3.ZERO, 4)
		Props.cyl(self, 0.05, 0.025, Vector3(sx * 0.4, 1.12, 0.08), Color("8a8480"), Vector3(0, 0, 90), 8, 0.05)
	# Göğüslük: göğsü saran altın kayış (kesit halkalı yay) ve püskül
	var band: Array = []
	for k in 9:
		var a := lerpf(-1.25, 1.25, k / 8.0)
		band.append([Vector3(sin(a) * 0.36, 1.3 - 0.06 * cos(a * 2.0), 0.62 + cos(a) * 0.36), 0.018, 0.018, 0.018, Color("d8b040")])
	var acc = CK.Acc.new()
	CK._tube(acc, band, 5, true, true, 0.4)
	var bm := MeshInstance3D.new()
	bm.mesh = acc.mesh()
	bm.material_override = CK.mat()
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bm)
	Props.ball(self, 0.06, Vector3(0, 1.2, 1.0), cloth, Vector3(1, 1.4, 1), 6)
	_ah = AyakHayvan.kur(self, get_children(), (to_local(_legs[0].global_position).z + to_local(_legs[1].global_position).z) * 0.5,
		(to_local(_legs[2].global_position).z + to_local(_legs[3].global_position).z) * 0.5)


## G30: gerçek model (HayvanModel) ve zemine uyum
func _model_kur() -> void:
	_hm = HayvanModel.yeni(tur, H, {"renk": coat, "ortu": cloth})
	add_child(_hm)
	eyer = _hm.eyer_y()
	eyer_z = _hm.eyer_z()
	var az := _hm.ayak_z()
	_ah = AyakHayvan.kur(self, [_hm], az.x, az.y)


## Sultan'ın atı (KARAR 3): binici Fatih ise model at_sultan (boyasız, kendi süslü takımı)
func _sultan_mi(p: Person) -> bool:
	return p.face_id == "fatih"


## W17B: eyer kaşı (at yereli, dinlenme pozu; sırt profilinin ön tepesi: GDeri yumruğu bunun önüne koyar). Model yoksa
## ya da eyersizse Vector3.INF
func eyer_kasi() -> Vector3:
	return _hm.on_kas() if _hm != null else Vector3.INF


## Biniciyi eyere oturtur.
func mount(p: Person) -> void:
	rider = p
	if _hm and _sultan_mi(p) and tur == "at":
		tur = "at_sultan"
		var par := _hm.get_parent()
		_hm.queue_free()
		par.remove_child(_hm)
		_hm = HayvanModel.yeni(tur, H, {"renk": coat, "ortu": cloth})
		par.add_child(_hm)
		eyer = _hm.eyer_y()
		eyer_z = _hm.eyer_z()
	if p.get_parent():
		p.get_parent().remove_child(p)
	add_child(p)
	p.position = Vector3(0, eyer - RIDE_DY, eyer_z - (RIDE_DZ if _hm else 0.0))
	p.rotation = Vector3.ZERO
	p.set_activity("ride")


## Binicinin kökü eyerin bu kadar altında ("ride" pozunda kalça eyere oturur)
const RIDE_DY := 0.38
## G30 (model): "ride" pozunda uyluk eklemleri kökün bu kadar önünde: kök eyerin oturma noktasının bu kadar gerisinde
## (ölçüm: tests/_hayvan30/studyo.gd mod=binici, BINICI satırı)
const RIDE_DZ := 0.2


func _process(delta: float) -> void:
	_t += delta
	if _hm:
		_model_process(delta)
		return
	var eg := 0.0
	if _ah:
		_ah.guncelle(delta)
		eg = _ah.egim
		# Binici kökün çocuğu (eğime girmez): gövde inip çıkınca eyerde kalsın
		if rider and is_instance_valid(rider) and rider.get_parent() == self:
			rider.position.y = SADDLE_Y - 0.38 + _ah.dy
	var moving := speed > 0.2
	if moving:
		_phase += delta * (2.6 + speed * 1.4)
	var sw := sin(_phase) if moving else 0.0
	var amp := clampf(speed / 2.0, 0.3, 1.0) * 0.45
	# Çapraz eşli yürüyüş: sol ön + sağ arka birlikte
	for i in _legs.size():
		var sgn := 1.0 if i == 0 or i == 3 else -1.0
		var s := sw * sgn
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, s * amp + eg, clampf(delta * 10.0, 0.0, 1.0))
		var bend := maxf(0.0, -s) * 0.9 * amp * 2.0 if moving else 0.0
		# Ön bacakta bilek (karpus) alt bacağı geriye, arka bacakta diz (hock) öne katlar (CANLI: anatomiye göre)
		_knees[i].rotation.x = lerpf(_knees[i].rotation.x, bend * (-1.0 if i >= 2 else 1.0), clampf(delta * 10.0, 0.0, 1.0))
	if _neck:
		_neck.rotation.x = (sin(_phase * 2.0) * 0.06 if moving else sin(_t * 0.6) * 0.03)
	for e in _ears.size():
		(_ears[e] as Node3D).rotation.x = 0.3 * maxf(0.0, sin(_t * 0.7 + e * 2.4) - 0.8) * 5.0
	if _tail:
		_tail.rotation.z = sin(_t * 1.3) * 0.18
		_tail.rotation.x = 0.1 + (sin(_phase * 2.0) * 0.1 if moving else 0.0)


func _model_process(delta: float) -> void:
	var dy := 0.0
	var eg := 0.0
	if _ah:
		_ah.guncelle(delta)
		dy = _ah.dy
		eg = _ah.egim
	_hm.hiz = speed
	# Binici kökün çocuğu (eğime girmez): eyer kemiği inip kalktıkça (adım) ve gövde eğildikçe eyerde kalır
	if rider and is_instance_valid(rider) and rider.get_parent() == self:
		# eyer kemiğinin katı hareketi (adım, sırt eğimi) × modelin AyakEgim'deki yeri (zemin eğimi, iniş) × oturuş yeri
		_oturus_olc()
		var a := global_transform.affine_inverse() * _hm.global_transform
		rider.transform = a * _hm.eyer_delta() * Transform3D(Basis.IDENTITY, Vector3(0, eyer - _ride_dy, eyer_z - _ride_dz))
	_dizgin_guncelle()


## Oturuş (G30): binicinin modeli (GDeri) giyilip "ride" pozu oturunca bir kez: uyluk eklemlerinin kökün yerelindeki
## yeri ölçülür; kök, eklemler eyerin oturma noktasının UYLUK_YARI üstünde (oturma kemiği eyere değer) olacak yere konur.
## Model yoksa sabit RIDE_DY / RIDE_DZ.
const UYLUK_YARI := 0.09
var _ride_dy := RIDE_DY
var _ride_dz := RIDE_DZ
var _oturus_t := 0.0
var _oturus_ok := false

func _oturus_olc() -> void:
	if _oturus_ok:
		return
	_oturus_t += get_process_delta_time()
	var gd = rider.get_node_or_null("GDeri")
	if gd == null or not gd.giyili() or _oturus_t < 0.6:
		return
	var sk: Skeleton3D = gd.skel
	var top := Vector3.ZERO
	var n := 0
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i).to_lower()
		if bn.ends_with("thigh") or bn.ends_with("upleg"):
			top += rider.to_local(sk.global_transform * sk.get_bone_global_pose(i).origin)
			n += 1
	_oturus_ok = true
	if n == 0:
		return
	top /= n
	_ride_dy = clampf(top.y - UYLUK_YARI, 0.2, 0.7)
	_ride_dz = clampf(top.z, -0.1, 0.4)


## Dizgin (G30): gemden binicinin avuçlarına iki ince deri kayış (hafif sarkık). Modelde dizgin yok; kutu değil, yuvarlak
## kesitli tüp, deri malzeme, dış hatsız (ince kayışta dış hat kalın görünür). Kamera 40 m'den uzaksa güncellenmez.
var _dizgin: MeshInstance3D
var _dz_mat: StandardMaterial3D

func _dizgin_guncelle() -> void:
	if rider == null or not is_instance_valid(rider) or rider.get_parent() != self or not is_visible_in_tree():
		if _dizgin:
			_dizgin.visible = false
		return
	var gd = rider.get_node_or_null("GDeri")
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	if gd == null or not gd.giyili() or (cam and cam.global_position.distance_to(global_position) > 40.0):
		if _dizgin:
			_dizgin.visible = false
		return
	if _dizgin == null:
		_dizgin = MeshInstance3D.new()
		_dizgin.name = "Dizgin"
		_dizgin.top_level = true
		_dizgin.mesh = ImmediateMesh.new()
		_dizgin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dizgin.set_meta("birlik_yok", true)
		_dz_mat = StandardMaterial3D.new()
		_dz_mat.albedo_color = Color("3a2618")
		_dz_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		_dz_mat.roughness = 0.75
		preload("res://scripts/npc/kisi_isik.gd").uygula(_dz_mat)
		_dz_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		add_child(_dizgin)
	_dizgin.visible = true
	_dizgin.global_transform = Transform3D.IDENTITY
	var im := _dizgin.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _dz_mat)
	# W17B: eşya tutan elden (36b mızraklı atlı: mızrak bebeğin r elinde) dizgin geçmez; iki dizgin de boş ele gider
	var dolu: Array = rider.rig._holding if rider.rig != null else [false, false]
	for yan: String in ["l", "r"]:
		var el_yan := yan
		if dolu[0 if yan == "l" else 1]:
			el_yan = "r" if yan == "l" else "l"
			if dolu[0 if el_yan == "l" else 1]:
				continue
		var av: Array = gd.avuc(el_yan)
		if (av[0] as Vector3) == Vector3.INF:
			continue
		var el: Vector3 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
		var gem := _hm.gem_konumu(-1.0 if yan == "l" else 1.0)
		if OS.has_environment("GDERI_DIZGIN_YOL0"):
			_tup(im, gem, el, 0.009, 0.06)
		else:
			# dizgin yumruğa serçenin altından girer, içinde boğum hattı boyunca sürer (GDeri.dizgin_ucu); el ekseninin
			# noktasında bitince yakın elin sırtında duruyordu
			var uc: Array = gd.dizgin_ucu(el_yan)
			var yol := _dizgin_yol(gem, el if uc.is_empty() else uc[0], -1.0 if yan == "l" else 1.0)
			if not uc.is_empty():
				yol.insert(0, uc[1])
			_tup_yol(im, yol, DIZGIN_R)
	im.surface_end()


## W17B DİZGİN YOLU (28o 1on34 "uzak yumrukta dizgin yok"): dizgin gemden yumruğa düz sarkık tüptü, boynun İÇİNDEN geçiyordu
## (taban: sol %28-31'i, 4,6 cm derin; eller kaşın önünde yaklaşınca %56, 12 cm). Sarkık çizginin noktaları atın ağının
## içindeyse o yanın dış yüzünün DIZGIN_PAY dışına itilir (HayvanModel.dizgin_it: model başına bir kez kurulan kesit tablosu,
## dilimin derisinin kemik karışımıyla; W16B'nin kemik başına sözlük taraması at başına kare başına 2,36 ms tutuyordu), sonra
## yalnız dışa doğru yumuşatılır (itilen noktalar arasında kırık kalmasın). Sonra: duruşta ve yürüyüşte en çok %5 / 1,1 cm.
## Maliyet (aynı süreçte, yüklü makine): _dizgin_guncelle 0,36 ms (düz tüp) → 0,56 ms; yüksüz ~0,30 ms (taban 0,19)
## Dizgin tüpünün yarıçapı (m; eski _tup 0,009)
const DIZGIN_R := 0.009
## Dizginin ekseni atın yüzeyinden en az bu kadar dışarıda (m): tüpün yüzü 0,6 cm dışarıda
const DIZGIN_PAY := 0.015
## Gemden yumruğa nokta sayısı (eski düz tüp 8 parça; boynun eğrisini izlemek için 12, yumruğun içinde 1 parça daha)
const DIZGIN_N := 12
## Sarkma (m; eski _tup)
const DIZGIN_SARK := 0.06

func _dizgin_yol(gem: Vector3, el: Vector3, sg: float) -> Array[Vector3]:
	var hx := _hm.global_transform
	var inv := hx.affine_inverse()
	var g := inv * gem
	var f := inv * el
	var pts: Array[Vector3] = []
	for i in DIZGIN_N + 1:
		var t := float(i) / DIZGIN_N
		pts.append(f.lerp(g, t) + Vector3(0.0, -DIZGIN_SARK * 4.0 * t * (1.0 - t), 0.0))
	_hm.dizgin_it(pts, sg, DIZGIN_PAY)
	# yumuşat: uçlar (yumruk, halka) yerinde, nokta komşularının ortası daha dışarıdaysa oraya
	for it in 2:
		var yeni := pts.duplicate()
		for i in range(1, DIZGIN_N):
			var o: Vector3 = (pts[i - 1] + pts[i + 1]) * 0.5
			if (o.x - pts[i].x) * sg > 0.0:
				yeni[i] = o
		pts = yeni
	for i in pts.size():
		pts[i] = hx * pts[i]
	return pts


## Noktalardan geçen yuvarlak tüp (5 kenar; halkalar noktalarda paylaşılır, eklemde açıklık yok)
static func _tup_yol(im: ImmediateMesh, pts: Array[Vector3], r: float) -> void:
	var K := 5
	var halka: Array = []
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var s := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
		var u := s.cross(d).normalized()
		var h: Array[Vector3] = []
		for k in K:
			var a := TAU * k / K
			h.append(s * cos(a) + u * sin(a))
		halka.append(h)
	for i in pts.size() - 1:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var h0: Array[Vector3] = halka[i]
		var h1: Array[Vector3] = halka[i + 1]
		for k in K:
			var k1 := (k + 1) % K
			var a := h0[k]
			var b := h1[k]
			var c := h1[k1]
			var d := h0[k1]
			im.surface_set_normal(a)
			im.surface_add_vertex(p0 + a * r)
			im.surface_set_normal(b)
			im.surface_add_vertex(p1 + b * r)
			im.surface_set_normal(c)
			im.surface_add_vertex(p1 + c * r)
			im.surface_set_normal(a)
			im.surface_add_vertex(p0 + a * r)
			im.surface_set_normal(c)
			im.surface_add_vertex(p1 + c * r)
			im.surface_set_normal(d)
			im.surface_add_vertex(p0 + d * r)


## a'dan b'ye sarkık yuvarlak tüp (8 parça, 5 kenar)
static func _tup(im: ImmediateMesh, a: Vector3, b: Vector3, r: float, sark: float) -> void:
	var N := 8
	var pts: Array[Vector3] = []
	for i in N + 1:
		var t := float(i) / N
		pts.append(a.lerp(b, t) + Vector3(0, -sark * 4.0 * t * (1.0 - t), 0))
	var K := 5
	for i in N:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var d := (p1 - p0).normalized()
		var s := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
		var u := s.cross(d).normalized()
		for k in K:
			var a0 := TAU * k / K
			var a1 := TAU * (k + 1) / K
			var n0 := s * cos(a0) + u * sin(a0)
			var n1 := s * cos(a1) + u * sin(a1)
			for q: Array in [[p0, n0], [p1, n0], [p1, n1], [p0, n0], [p1, n1], [p0, n1]]:
				im.surface_set_normal(q[1])
				im.surface_add_vertex((q[0] as Vector3) + (q[1] as Vector3) * r)

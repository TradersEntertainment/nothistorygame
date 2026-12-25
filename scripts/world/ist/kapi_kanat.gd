extends RefCounted
## Deniz surlarının ahşap kapı kanatları (Haliç kapıları, Marmara ve Galata geçitleri).
## Kapalı: iki kanat ortada birleşir, arkasında sürgü kirişi; sağ kanadın içindeki küçük kapı aralık durur (kuşatmada
## büyük kapı açılmaz, girip çıkan bu dar kapıdan geçer: 1,1 × 2,1 m, oyuncu sığar). Açık: kanatlar geçidin duvarlarına yaslı.
## Yerel eksen: x geçidin eni, dış yüz −z. Kanat ağı surların ortak kanadı (IstSurlarKapi.kanat_ag).

const KULE := preload("res://scripts/world/ist/sur_kule.gd")
const KUCUK := Vector2(1.1, 2.1)
const KAL := 0.18


## o: geçidin ortası, zeminde, kanat düzleminde. yaw: dış yüz −z'den döndürme. kucuk: küçük kapı aralık mı
static func kur(p: Node3D, o: Vector3, yaw: float, w: float, h: float, kapali: bool, lod: int, tohum := 1.0, kucuk := true) -> Node3D:
	var kok := Node3D.new()
	kok.name = "KapiKanat"
	kok.position = o
	kok.rotation.y = yaw
	p.add_child(kok)
	var hk := h - 0.06
	if lod >= 1:
		if kapali:
			Props.set_pattern(Props.box(kok, Vector3(w, hk, KAL), Vector3(0, hk * 0.5, 0), Color("5f4c38")), Color("5f4c38"), "wood")
		return kok
	if not kapali:
		var en := minf(w * 0.5, 1.5)
		for s: float in [-1.0, 1.0]:
			_kanat(kok, Vector3(s * (w * 0.5 - KAL * 0.5 - 0.02), 0, en * 0.5 - 0.1), s * PI * 0.5, -en * 0.5, en * 0.5, hk, tohum + s * 3.0)
		return kok
	_kanat(kok, Vector3.ZERO, 0.0, -w * 0.5 + 0.01, -0.006, hk, tohum)
	_kati(kok, Vector3(w * 0.5, hk, KAL), Vector3(-w * 0.25, hk * 0.5, 0))
	if not kucuk:
		_kanat(kok, Vector3.ZERO, 0.0, 0.006, w * 0.5 - 0.01, hk, tohum + 7.0)
		_kati(kok, Vector3(w * 0.5, hk, KAL), Vector3(w * 0.25, hk * 0.5, 0))
	else:
		var a := 0.26
		var b := a + KUCUK.x
		_kanat(kok, Vector3.ZERO, 0.0, 0.006, a, hk, tohum + 7.0, false)
		_kanat(kok, Vector3.ZERO, 0.0, b, w * 0.5 - 0.01, hk, tohum + 9.0, false)
		_kanat(kok, Vector3(0, KUCUK.y, 0), 0.0, a, b, hk - KUCUK.y, tohum + 11.0, false)
		_kati(kok, Vector3(a, hk, KAL), Vector3(a * 0.5, hk * 0.5, 0))
		_kati(kok, Vector3(w * 0.5 - b, hk, KAL), Vector3((w * 0.5 + b) * 0.5, hk * 0.5, 0))
		_kati(kok, Vector3(KUCUK.x, hk - KUCUK.y, KAL), Vector3((a + b) * 0.5, (hk + KUCUK.y) * 0.5, 0))
		# küçük kapının kanadı: menteşesi duvar yanında, içeri doğru açık
		_kanat(kok, Vector3(b - 0.02, 0.03, KAL * 0.5), deg_to_rad(98.0), -KUCUK.x + 0.03, 0.0, KUCUK.y - 0.06, tohum + 13.0)
	# sürgü kirişi (arkada, küçük kapının üstünde) ve duvardaki yuvaları
	var ky := KUCUK.y + 0.22
	Props.set_pattern(Props.box(kok, Vector3(w - 0.04, 0.2, 0.17), Vector3(0, ky, KAL * 0.5 + 0.1), Color("6a5340")), Color("6a5340"), "wood")
	for s: float in [-1.0, 1.0]:
		Props.box(kok, Vector3(0.12, 0.34, 0.26), Vector3(s * (w * 0.5 - 0.3), ky - 0.02, KAL * 0.5 + 0.12), Color("3a3835"))
	return kok


static func _kanat(kok: Node3D, yer: Vector3, don: float, x0: float, x1: float, h: float, tohum: float, kusak := true) -> void:
	var n := Node3D.new()
	n.position = yer
	n.rotation.y = don
	kok.add_child(n)
	var tahta = KULE.Ag.new()
	var demir = KULE.Ag.new()
	IstSurlarKapi.kanat_ag(tahta, demir, x0, x1, h, -KAL * 0.5, KAL, tohum, kusak)
	tahta.mesh_ekle(n, IstSurlarKapi.kanat_mat(), "Ahsap_KanatTahta")
	demir.mesh_ekle(n, Props.mat(Color("2a2622"), 0.0, false, ""), "Demir_KanatKusak", false)


static func _kati(kok: Node3D, boy: Vector3, yer: Vector3) -> void:
	var b := StaticBody3D.new()
	b.name = "KanatKati"
	b.position = yer
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = boy
	cs.shape = bs
	b.add_child(cs)
	kok.add_child(b)

extends RefCounted
## Mese'nin kuzey kolu (Philadelphion – Havariyun – Kharisios Kapısı): geniş, boş tören yolu; ortası taş, kenarı toprak ve tekerlek izi. Bir yanda harap revak
## (ayakta kalan sütunlar, kapatılmış aralıklar), devrik sütunlar; gülle ve ekmek arabası; tek tük servi. Evlerin yeri ve çarpışması aynı kalır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Mese kuzey kolu"
const PARCA := ["yol_mese25_a", "yol_mese25_kr1", "carsi_revak30_a", "carsi_revak30_kr", "carsi_revak_sutun_a", "carsi_revak_sutun_b", "carsi_revak_dolgu30", "carsi_revak_uc", "servi_a", "esya_araba_a"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 73)
	d.sokaklar(-1030.0, -605.0, 95.0, "ara", {"seyrek": 0.06})
	# harap revak: batı sıranın önünde (cepheden 0,2 m) iki parça; aralarda yalnız sütun dipleri
	_revak(d, Vector2(-1036.6, -605.4), Vector2(-1011.6, -574.4), [1, 1, 2, 0, 1, 1, 1, 3, 0, 2, 1, 1])
	_revak(d, Vector2(-1049.6, -644.6) + Vector2(1.0, 0.0), Vector2(-1027.4, -619.4), [], 1)
	# devrik sütun ve kaideler
	for v: Array in [[-1046.6, -613.6, 40.0, "a"], [-1055.4, -618.4, 130.0, "a"], [-1007.6, -598.6, 60.0, "a"], [-1012.6, -572.2, 10.0, "a"]]:
		d.koy("carsi_revak_sutun_" + String(v[3]), v[0], v[1], v[2], {"carp": "ekle", "yatik": 90.0})
	d.koy("esya_araba_a", -1022.4, -611.8, 142.0, {"carp": "ekle"})
	d.hayvan("okuz", -1021.0, -610.0, 142.0, "dur", 0)
	d.koy("esya_araba_a", -1012.0, -596.0, 320.0, {"carp": "ekle"})
	for v: Vector2 in [Vector2(-1052.5, -626.0), Vector2(-1000.5, -602.5), Vector2(-1008.0, -567.0), Vector2(-1062.0, -617.0)]:
		d.bitki("servi", v.x, v.y)
	d.serp(["ot_kuru", "ot_a", "ot_c"], -1040.0, -618.0, 12.0, 40, 0.9)
	d.serp(["ot_kuru", "ot_a", "ot_c"], -1004.0, -590.0, 12.0, 40, 0.9)
	d.serp(["esya_tas_a", "esya_tas_d", "esya_tas_e", "esya_tas_f", "esya_cakil_a"], -1024.0, -606.0, 18.0, 36, 0.9)
	d.bitir(ebeveyn)


## Sütun ve örme göz kutuları sokak hücresinin (2 m) ortasına gelmesin: dizi, cephe boyunca ve öne en çok 0,9 m kayar
static func _kaydir(a: Vector2, u: Vector2, n: Vector2, plan: Array) -> Vector2:
	var sk: IstSokak = IstSehir.sokak
	if sk == null:
		return a
	var en := a
	var enaz := 1 << 20
	for i in 13:
		for j in 6:
			var p := a + u * (i - 6) * 0.15 + n * j * 0.12
			var s := 0
			for q in plan.size() + 1:
				var c := p + u * 3.0 * q + n * 2.6
				for kx in 5:
					for kz in 5:
						var w := c + Vector2((kx - 2) * 0.19, (kz - 2) * 0.19)
						var m := Vector2(floorf((w.x - sk.x0) / IstSokak.G) + 0.5, floorf((w.y - sk.z0) / IstSokak.G) + 0.5) * IstSokak.G + Vector2(sk.x0, sk.z0)
						if absf(m.x - c.x) < 0.42 and absf(m.y - c.y) < 0.42 and sk.cell(m.x, m.y) == 1:
							s += 1
			if s < enaz:
				enaz = s
				en = p
	return en


## a → b cephe çizgisi; yol çizginin solunda (yan −1) ya da sağında. plan: 0 boş, 1 sağlam göz, 2 kırık göz, 3 örülmüş göz
static func _revak(d: Diz, a: Vector2, b: Vector2, plan: Array, yan := -1) -> void:
	var u := (b - a).normalized()
	var n := Vector2(u.y, -u.x) * -float(yan)
	if plan.is_empty():
		plan = [0, 1, 1, 2, 0, 0, 1, 3, 1, 2]
	var don := rad_to_deg(atan2(n.x, n.y))
	var bx := Basis(Vector3.UP, deg_to_rad(don)).x
	var ters := Vector2(bx.x, bx.z).dot(u) < 0.0
	a = _kaydir(a, u, n, plan)
	var dikili: Array[Vector2] = []
	for i in plan.size():
		var p := a + u * (3.0 * (i + (1 if ters else 0)))
		var sut := func(q: Vector2, boy: String) -> void:
			var w := q + n * 2.6
			if boy == "b" and d.sokakta(w, 1.1):
				return
			if not dikili.any(func(e: Vector2) -> bool: return e.distance_to(w) < 0.5):      # komşu gözler tek sütunu paylaşır
				dikili.append(w)
				d.koy("carsi_revak_sutun_" + boy, w.x, w.y, don, {"carp": "ekle"})
		if plan[i] == 0:
			if i % 2 == 0:
				sut.call(p, "b")
			continue
		sut.call(p, "a")
		if i + 1 >= plan.size() or plan[i + 1] == 0 or ters:
			sut.call(a + u * (3.0 * (i + (0 if ters else 1))), "a")
		d.koy("carsi_revak30_kr" if plan[i] == 2 else "carsi_revak30_a", p.x, p.y, don)
		if plan[i] == 3 and not d.sokakta(p + u * 1.5 * (-1.0 if ters else 1.0) + n * 2.6, 1.5):
			d.koy("carsi_revak_dolgu30", p.x, p.y, don, {"carp": "ekle"})

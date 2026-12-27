extends RefCounted
## W20 FX-F onarım: oyundaki AYAKKAYMA'nın (scripts/npc/ayak_denet.gd G34d) taban kayma ölçüsü, test sahneleri için.
## Her karede iki ayağın taban noktaları (GAyak.taban_dunya: modelin çizilecek pozu, topuktan buruna); iki ölçümde de
## zemine (KY_TEMAS 2,5 cm) değen noktaların yatay yer değiştirmesinin EN KÜÇÜĞÜ o karenin kayışıdır (yuvarlanan ya da
## dayanağı çevresinde dönen ayakta yerdeki nokta yerinde: kayma değil; tabanın bütünü kayıyorsa hepsi gider).
## kayis_en: temas sürdükçe toplanan kayışın en büyüğü (m); sure_en: kayış hızının 4 cm/sn'yi aralıksız aştığı en uzun süre
## (oyunda > 0,15 sn = ayak_kayma satırı).
const TEMAS := 0.025
const HIZ := 0.04
var _pp: Array = [[], []]
var kayis := [0.0, 0.0]
var kayis_en := [0.0, 0.0]
var sure := [0.0, 0.0]
var sure_en := 0.0
var son := [-1.0, -1.0]      # bu karenin kayışı (m; -1: temas yok)


func kare(kisi: Node3D, ga, dt: float, say := true) -> void:
	for s in 2:
		son[s] = -1.0
		var tn: Array = ga.taban_dunya(s) if ga != null else []
		if tn.size() < 3:
			_pp[s] = []
			kayis[s] = 0.0
			sure[s] = 0.0
			continue
		var en_y := INF
		for q: Vector3 in tn:
			en_y = minf(en_y, q.y)
		var orta: Vector3 = ((tn[0] as Vector3) + (tn[tn.size() - 1] as Vector3)) * 0.5
		var zy := Unclip.floor_y(kisi, Vector3(orta.x, en_y, orta.z), 0.6, 1.2)
		var pp: Array = _pp[s]
		var yeni: Array = []
		var hv := INF
		for i in tn.size():
			var q: Vector3 = tn[i]
			var dg: bool = not is_nan(zy) and q.y - zy <= TEMAS
			yeni.append([q, dg])
			if dg and pp.size() == tn.size() and bool((pp[i] as Array)[1]):
				var o2: Vector3 = (pp[i] as Array)[0]
				hv = minf(hv, Vector2(q.x - o2.x, q.z - o2.z).length())
		_pp[s] = yeni
		if hv == INF:
			kayis[s] = 0.0
			sure[s] = 0.0
			continue
		son[s] = hv
		if not say:
			continue
		kayis[s] = float(kayis[s]) + hv
		sure[s] = float(sure[s]) + dt if hv / dt > HIZ else 0.0
		kayis_en[s] = maxf(float(kayis_en[s]), float(kayis[s]))
		sure_en = maxf(sure_en, float(sure[s]))

extends Node3D
## KALABALIK DÜZENİ DENEMESİ (ekransız): bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kalabalik_duzen_dene.tscn
## Dört sancaklı bölük kurar (kuşatma ovasındaki gibi, 1,6 m aralık); iş dağılımını, konuşan çiftin gövde ve bakış açısını, sıranın
## karşılıklı olduğunu ve komşu mızrak uçlarının arasını yazar. Günlükte DUZEN …
const Duzen := preload("res://scripts/npc/kalabalik_duzen.gd")


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 28
	var l: Array = []
	for b in 4:
		for i in 8:
			for j in 5:
				var o := Vector3(b * 16.0 + (i - 3.5) * 1.6 + rng.randf_range(-0.42, 0.42) + sin(j * 1.9 + b) * 0.35, 0, (j - 2) * 1.6 + rng.randf_range(-0.42, 0.42) + sin(i * 0.9 + b) * 0.5)
				var n := l.size()
				l.append([Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.38, 0.38)), o),
					{"side": "O", "coat": [Color("b3262d"), Color("3a6b3a")][b % 2], "hat": "bork" if n % 3 != 2 else "turban", "arm": ["spear", "", "spear", "bow"][n % 4]}])
	var t0 := Time.get_ticks_usec()
	var d := Duzen.dagit(l)
	var us := Time.get_ticks_usec() - t0
	var say := [0, 0, 0, 0, 0]
	var es := {}
	for i in d.size():
		say[d[i][2]] += 1
		if d[i][3] != 0:
			(es.get_or_add(d[i][3], []) as Array).append(i)
	print("DUZEN kisi=%d dur=%d konusan=%d ufuk=%d yaslanan=%d · %d us" % [l.size(), say[0], say[1] + say[2], say[3], say[4], us])
	var gov: Array[float] = []
	var sap: Array[float] = []
	var ara: Array[float] = []
	for k in es:
		var c: Array = es[k]
		if c.size() != 2 or d[c[0]][2] == d[c[1]][2]:
			print("DUZEN HATA cift %s" % [c])
			continue
		ara.append((d[c[0]][0] as Transform3D).origin.distance_to((d[c[1]][0] as Transform3D).origin))
		for y in 2:
			var ben: Transform3D = d[c[y]][0]
			var isi: int = d[c[y]][2]
			var yan := -1.0 if isi == Duzen.KONUS_R else 1.0
			gov.append(rad_to_deg(absf(angle_difference(atan2((l[c[y]][0] as Transform3D).basis.z.x, (l[c[y]][0] as Transform3D).basis.z.z), atan2(ben.basis.z.x, ben.basis.z.z))) + 0.2))
			sap.append(rad_to_deg(absf(Duzen._aci(ben, (d[c[1 - y]][0] as Transform3D).origin) - yan * 1.15)))
	gov.sort()
	sap.sort()
	ara.sort()
	print("DUZEN cift=%d ara %.2f..%.2f m · govde donusu %.0f..%.0f derece · bakis sapmasi orta %.0f en cok %.0f derece" % [es.size(), ara[0], ara[-1], gov[0], gov[-1], sap[sap.size() / 2], sap[-1]])
	var ayni := 0
	for q in Duzen.dagit(l, "saf").size():
		ayni += int(Duzen.dagit(l.slice(q, q + 1), "saf")[0][0] == l[q][0])
	print("DUZEN saf: yeri ve yonu degismeyen %d/%d" % [ayni, l.size()])
	# Canlı katmanın evre dağıtımı (ekransız çizicide kopya dönüşümü geri okunamaz: katman kurulmaz, kayıtlar elle verilir)
	var k: Node = preload("res://scripts/npc/kalabalik_canli.gd").new()
	var c := {}
	k._yakin.append({"canli": c})
	var ilk: Array = []
	t0 = Time.get_ticks_usec()
	for i in 60:
		var g: Transform3D = d[i][0]
		var e := {"yer": g.origin, "yon": atan2(g.basis.z.x, g.basis.z.z), "is": d[i][2], "mizrak": str(d[i][1]["arm"]).begins_with("spear"), "faz": float(absi(hash(g.origin)) % 997) / 997.0, "hiz": 1.0}
		ilk.append(e["faz"])
		k._evre_ver(e, d[i][3])
		c[i] = e
	us = Time.get_ticks_usec() - t0
	var iki := 0
	var tam := 0
	for z in es:
		if es[z].size() == 2 and c.has(es[z][0]) and c.has(es[z][1]):
			iki += 1
			tam += int(absf(fposmod(c[es[z][0]]["faz"] - c[es[z][1]]["faz"], 1.0) - 0.5) < 0.001 and c[es[z][0]]["hiz"] == c[es[z][1]]["hiz"])
	print("DUZEN cift=%d, sirasi karsilikli=%d · 60 kopya %d us" % [iki, tam, us])
	# Oyuncunun gözünden (sekiz yandan, 9 m öteden) üst üste düşen mızrak: dibi de ucu da 1,2 dereceden yakın
	for ayri: bool in [false, true]:
		var yakin := 0
		var uzak := 0
		for goz in 8:
			var ka := Vector2(5, 0) + Vector2.from_angle(goz * TAU / 8.0) * 9.0
			for t in 12:
				var g: Array = []
				for x in 60:
					if c[x]["mizrak"]:
						var dip := Vector2(c[x]["yer"].x, c[x]["yer"].z) + Vector2(cos(c[x]["yon"]), -sin(c[x]["yon"])) * 0.35
						if dip.distance_to(ka) < 13.0:
							g.append([dip, (dip - ka).angle(), (dip + k._yatis(c[x], (c[x]["faz"] if ayri else ilk[x]) + t / 12.0) - ka).angle()])
				for x in g.size():
					for y in x:
						if absf(angle_difference(g[x][1], g[y][1])) < deg_to_rad(1.2) and absf(angle_difference(g[x][2], g[y][2])) < deg_to_rad(1.2):
							if (g[x][0] as Vector2).distance_to(g[y][0]) < 2.5:
								yakin += 1
							else:
								uzak += 1
		print("DUZEN mizrak %s: karede ust uste dusen, yakin %.2f uzak %.2f" % ["ayrilmis" if ayri else "rastgele", yakin / 96.0, uzak / 96.0])
	var iki_m := 0
	for z in es:
		iki_m += int(es[z].all(func(i: int) -> bool: return str(d[i][1]["arm"]).begins_with("spear")))
	print("DUZEN iki kisisi de mizrakli cift=%d/%d" % [iki_m, es.size()])
	k.free()
	print("DUZEN BITTI")
	get_tree().quit()

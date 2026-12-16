extends Node
## G33b: konuşma sırasında vizem başına ULAŞILAN açıklık (LipSync.poz çene, 30 kare/sn). Statik (tutulan, vurgulu) poz
## hedef orana göre ayarlı; akan konuşmada birlikte söyleme, hece şiddeti ve ses zarfı tepeyi düşürür. Bu ölçü vizem
## sınıfı başına çekirdek içindeki en büyük çenenin ortancası ve p90'ı; statik poza oranı (ulaşma).
## godot --headless --path . res://tests/_agiz33b/dinamik.tscn [-- --sinir=800]
## Satır: AGIZDINAMIK sinif=<A|E|...> n=<n> ortanca=<x> p90=<x> statik=<x> ulasma=<oran>


const Once := preload("res://tests/_agiz33b/lip_once.gd")


func _ready() -> void:
	var sinir := 800
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sinir="):
			sinir = int(a.substr(8))
	TranslationServer.set_locale("tr")
	LipSync.cizelge("__yok__")
	# önce (G33 taban): çene ağırlığı = poz × AGIZ_EN 0,6 × AGIZ_SINIR 0,8; sonra: poz × model cene_a (ayrı çarpılır)
	_olc(Once, "once", 0.48, sinir)
	_olc(LipSync, "sonra", 1.0, sinir)
	get_tree().quit()


func _olc(L, kip: String, carpan: float, sinir: int) -> void:
	var ad := {LipSync.ACIK: "A", LipSync.GEN_E: "E", LipSync.GEN_I: "I", LipSync.YUV_O: "O", LipSync.YUV_U: "U",
		LipSync.ORTA: "ORTA", LipSync.DIS: "DIS", LipSync.F: "F"}
	var tepe := {}
	for k in ad:
		tepe[k] = []
	var acik_kare: Array = []
	var say := 0
	for an: String in LipSync._dizin:
		say += 1
		if say > sinir:
			break
		var c: Dictionary = L.cizelge(an)
		var ts: PackedFloat32Array = c["t"]
		var vs: PackedByteArray = c["v"]
		for i in ts.size() - 1:
			var vz: int = vs[i]
			if not ad.has(vz):
				continue
			var en := 0.0
			var t := ts[i] - LipSync.ONDEN
			while t < ts[i + 1] - LipSync.ONDEN:
				en = maxf(en, L.poz(c, t).x * carpan)
				t += 1.0 / 30.0
			(tepe[vz] as Array).append(en)
		var t2 := 0.0
		while t2 < ts[ts.size() - 1]:
			var z: float = L.zarf(c, t2 + LipSync.ONDEN)
			if z > 0.25:
				acik_kare.append(L.poz(c, t2).x * carpan)
			t2 += 1.0 / 30.0
	for k in ad:
		var a: Array = tepe[k]
		if a.is_empty():
			continue
		a.sort()
		var st := LipSync.statik_poz(k).x if kip == "sonra" else _once_statik(k)
		var med: float = a[a.size() / 2]
		print("AGIZDINAMIK kip=" + kip + " sinif=%s n=%d ortanca=%.3f p90=%.3f statik=%.3f ulasma=%.2f" % [ad[k], a.size(), med,
			a[int(a.size() * 0.9)], st, med / maxf(st, 1e-3)])
	acik_kare.sort()
	print("AGIZDINAMIK kip=" + kip + " sesli_kare n=%d ortanca=%.3f p90=%.3f kapali_oran=%.2f" % [acik_kare.size(), acik_kare[acik_kare.size() / 2],
		acik_kare[int(acik_kare.size() * 0.9)], float(acik_kare.filter(func(x): return x < 0.02).size()) / acik_kare.size()])


## G33 tabanının tutulan vurgulu vizemi (önce): pow((x − 0,03)/0,97, 0,5) × 0,48 (zarf yok)
func _once_statik(vz: int) -> float:
	var x: float = float(Once.POZ[vz][0])
	return pow(clampf((x - 0.03) / 0.97, 0.0, 1.0), 0.5) * 0.48

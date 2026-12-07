extends Node3D
## G30c yatış denemesi (başsız; ölçü CPU derilemesiyle): yatan öküz (ve koşumlu çift) YATIS2 satırı + bacak zincirlerinin
## kemik uçları (yerel z, y; cm). YAT_DENE ortam değişkeniyle açı denemesi (hayvan_model._yat_poz).
##   godot --headless --path . res://tests/_hayvan30c/yat_dene.tscn -- [tur=okuz]

const O30C := preload("res://tests/_hayvan30c/olcu30c.gd")


func _ready() -> void:
	var tur := "okuz"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tur="):
			tur = a.substr(4)
	var hm := HayvanModel.yeni(tur, 1.48 if tur == "okuz" else 0.7, {"poz": "yat"})
	add_child(hm)
	hm.yat = true
	hm.poz_hemen("yat")
	var y0: Dictionary = O30C.yatis2(hm, 0.0)
	print("YATIS2_ANINDA karin_cm=%.1f toynak_cm=%.1f sagri_oran=%.2f alt_n=%d" % [y0["karin_cm"], y0["toynak_cm"], y0["sagri_oran"], y0["alt_n"]])
	for i in 240:
		await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ara="):
			_ara(hm, int(a.substr(4)))
	var y: Dictionary = O30C.yatis2(hm, 0.0)
	print("YATIS2 tur=%s karin_cm=%.1f toynak_cm=%.1f [%s] sagri_oran=%.2f sagri_cm=%.1f kuyruk_cm=%.1f alt_n=%d ters=%d yoz=%d" % [tur, y["karin_cm"],
		y["toynak_cm"], y["toynaklar"], y["sagri_oran"], y["sagri_cm"], y["kuyruk_cm"], y["alt_n"], y["ters"], y["yoz"]])
	print("ALT %s" % y["alt_g"])
	var sk := hm.skel
	for z: String in hm.O["bacak"]:
		var s := ""
		for b: int in hm.O["bacak"][z]:
			var p := hm.to_local(sk.global_transform * HayvanModel.kemik_kuresel(sk, b).origin)
			s += " (%.0f,%.0f,%.0f)" % [p.x * 100, p.y * 100, p.z * 100]
		print("KEMIK %s:%s" % [z, s])
	var kz: Array = hm.O.get("kuyruk", [])
	if kz.is_empty():
		kz = hm.O.get("kuyruk_adsiz", [])
	var s2 := ""
	for b: int in kz:
		var p := hm.to_local(sk.global_transform * HayvanModel.kemik_kuresel(sk, b).origin)
		s2 += " %s(%.0f,%.0f,%.0f)" % [sk.get_bone_name(b), p.x * 100, p.y * 100, p.z * 100]
	print("KUYRUK:%s" % s2)
	for b in sk.get_bone_count():
		var p := hm.to_local(sk.global_transform * HayvanModel.kemik_kuresel(sk, b).origin)
		if p.z < -0.7:
			print("ARKAKEMIK %s parent=%s (%.0f,%.0f,%.0f)" % [sk.get_bone_name(b), sk.get_bone_name(sk.get_bone_parent(b)) if sk.get_bone_parent(b) >= 0 else "-", p.x * 100, p.y * 100, p.z * 100])
	get_tree().quit()


## Rastgele arama (G30c ayar aracı): YAT_DENE açıları; amaç DÜZELTME 2 ölçütleri + diz/topuk yere yakın
func _ara(hm: HayvanModel, n: int) -> void:
	var t: Dictionary = (HayvanModel.YAT[hm.tur] as Dictionary).duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30
	var en_iyi := INF
	var en: Dictionary = t
	var cur: Dictionary = t
	for i in n:
		var c: Dictionary = cur.duplicate(true)
		var adim := 0.35 if i < n / 2 else 0.12
		for k in ["on", "arka", "on_r", "arka_r"]:
			if not c.has(k):
				c[k] = (c[k.trim_suffix("_r")] as Array).duplicate()
			var a: Array = c[k]
			for j in a.size():
				if rng.randf() < 0.5:
					a[j] = float(a[j]) + rng.randf_range(-adim, adim)
		for k in ["kuyruk", "pay", "acik", "kuyruk_yan"]:
			if rng.randf() < 0.4:
				c[k] = float(c.get(k, 0.0)) + rng.randf_range(-adim, adim) * (0.2 if k == "pay" else 1.0)
		var sk := _skor(hm, c)
		if sk < en_iyi:
			en_iyi = sk
			en = c
			cur = c
			print("ARA i=%d skor=%.2f %s" % [i, sk, _dene_str(c)])
	print("ARA_SON skor=%.2f YAT_DENE=\"%s\"" % [en_iyi, _dene_str(en)])
	OS.set_environment("YAT_DENE", _dene_str(en))
	hm.poz_hemen("yat")


func _dene_str(c: Dictionary) -> String:
	var f := func(a: Array) -> String:
		var o: Array = []
		for x in a:
			o.append("%.3f" % float(x))
		return ",".join(o)
	return "on:%s;arka:%s;on_r:%s;arka_r:%s;acik:%.3f;pay:%.3f;kuyruk:%.3f;kuyruk_yan:%.3f" % [f.call(c["on"]), f.call(c["arka"]),
		f.call(c.get("on_r", c["on"])), f.call(c.get("arka_r", c["arka"])), float(c["acik"]), float(c["pay"]), float(c.get("kuyruk", 0.5)), float(c.get("kuyruk_yan", 0.0))]


func _skor(hm: HayvanModel, c: Dictionary) -> float:
	OS.set_environment("YAT_DENE", _dene_str(c))
	hm.poz_hemen("yat")
	var y: Dictionary = O30C.yatis2(hm, 0.0)
	var sk := 0.0
	sk += float(y["alt_n"]) * 0.5 + (1.0 if int(y["alt_n"]) > 0 else 0.0) + float(y["ters"]) * 0.15
	var kc: float = y["karin_cm"]
	sk += maxf(0.0, -kc) * 3.0 + maxf(0.0, kc - 3.0) * 2.0
	sk += maxf(0.0, float(y["toynak_cm"]) - 5.0) * 2.0
	sk += maxf(0.0, float(y["sagri_oran"]) - 0.58) * 100.0
	sk += maxf(0.0, float(y["kuyruk_cm"]) - 8.0) * 1.0
	# dizler (ön: zincir 2, arka topuk: zincir 2) yere yakın, ayak ucu gövdenin dışına taşmaz
	var sk2 := hm.skel
	for z: String in hm.O["bacak"]:
		var ch: Array = hm.O["bacak"][z]
		if ch.size() < 4:
			continue
		var p2 := hm.to_local(sk2.global_transform * HayvanModel.kemik_kuresel(sk2, ch[2]).origin)
		sk += maxf(0.0, p2.y * 100.0 - 14.0) * 1.0
		var p4 := hm.to_local(sk2.global_transform * HayvanModel.kemik_kuresel(sk2, ch[-1]).origin)
		sk += maxf(0.0, absf(p4.x) * 100.0 - 45.0) * 0.5
	return sk

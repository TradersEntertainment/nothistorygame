extends Node
## Önce/sonra yürüyüş çekimi: üç kişi sokakta yürür, köşe döner, durur, geri döner. Yol: her kişiye [nokta, durma sn, durunca bakılacak nokta] dizisi
## yuruyen.gd'yi sahneye ekle; hazir() kişileri kurar (birkaç saniye beklenir), basla() yürütür. Yalnız çekim aracı
const HIZ := 1.25
const IVME := 2.6
const KISI := [
	{"m": "biz_kadin", "yer": Vector3(1.3, 0, 1.6), "bekle": 1.8, "yol": [[Vector3(1.3, 0, 7.8), 9.0, Vector3(-0.4, 0, 6.8)]]},
	{"m": "asker_yeniceri", "esya": "spear", "yer": Vector3(-1.5, 0, 8.7), "bekle": 0.0, "yol": [[Vector3(3.2, 0, 8.7), 0.0], [Vector3(3.5, 0, 3.6), 9.0, Vector3(1.3, 0, 7.8)]]},
	{"m": "azap", "yer": Vector3(-0.3, 0, 6.2), "bekle": 0.8, "yol": [[Vector3(-0.6, 0, 3.0), 0.9, Vector3(-0.4, 0, 9.0)], [Vector3(-0.4, 0, 6.8), 9.0, Vector3(1.3, 0, 7.8)]]},
]
var ks: Array = []
var kok: Node3D
var yuru := false
var _t := 0.0


func kur(kok_: Node3D) -> void:
	kok = kok_
	# Pazarın kaçan keçisi kameranın önünden geçip dönüşü örtüyordu: yalnız bu çekimde görünmez
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		var s: Script = n.get_script()
		if s != null and s.resource_path.ends_with("npc/goat.gd"):
			n.visible = false
	for i in KISI.size():
		var d: Dictionary = KISI[i]
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": i * 7 + 3})
		p.set_meta("gderi_model", d["m"])
		p.set_meta("no_chat", true)
		kok.add_child(p)
		p.position = _zemin(p, d["yer"])
		var ilk: Vector3 = d["yol"][0][0] - d["yer"]
		p.rotation.y = atan2(ilk.x, ilk.z)
		if d.has("esya"):
			p.equip(d["esya"])
		ks.append({"p": p, "i": 0, "v": 0.0, "dur": float(d["bekle"]), "yol": d["yol"]})


func _zemin(p: Node3D, y: Vector3) -> Vector3:
	var fy := Unclip.floor_y(p, kok.to_global(y), 1.2, 3.0)
	return Vector3(y.x, y.y if is_nan(fy) else kok.to_local(Vector3(0, fy, 0)).y, y.z)


func hazir() -> bool:
	return _t > 5.0


func _process(delta: float) -> void:
	_t += delta
	if not yuru:
		return
	for k: Dictionary in ks:
		var p: Person = k["p"]
		if k["dur"] > 0.0:
			k["dur"] -= delta
			continue
		if k["i"] >= k["yol"].size():
			continue
		var h: Array = k["yol"][k["i"]]
		var fark: Vector3 = h[0] - p.position
		fark.y = 0.0
		var kal := fark.length()
		var dur: bool = float(h[1]) > 0.0
		if kal < 0.05 or (not dur and kal < 0.45):
			k["i"] += 1
			if dur:
				k["dur"] = float(h[1])
				k["v"] = 0.0
				if h.size() > 2:
					var b: Vector3 = h[2] - p.position
					preload("res://scripts/npc/donus.gd").cevir(p, atan2(b.x, b.z))
			continue
		var en: float = minf(HIZ, sqrt(2.0 * IVME * 0.5 * maxf(kal - 0.03, 0.0)) + 0.08) if dur else HIZ
		k["v"] = move_toward(float(k["v"]), en, IVME * delta)
		var aci := atan2(fark.x, fark.z)
		p.rotation.y = rotate_toward(p.rotation.y, aci, 3.2 * delta)
		p.position = _zemin(p, p.position + fark.normalized() * minf(float(k["v"]) * delta, kal))

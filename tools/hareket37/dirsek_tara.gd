extends Node
## G38 dirsek taraması (GOZ_K43_KOL2 son satır: "iki dirseği de omuz hizasına kalkan herkes"): deneme projesine autoload olarak
## takılır, ÜRÜNE GİRMEZ. 12 karede bir çizilen modellerin üst kol açısını ölçer (0 sarkık, 90 yatay); iki kolu da ESIK'ten
## çok kalkan kişileri eşyası ve duruşuyla yazar:
##   DIRSEKTARA <kişi> model=.. act=.. poz=.. esya=.. aci=<az kalkan> / <çok kalkan> kare=N
const ESIK := 52.0
var _n := 0
var _kayit := {}
var _olcum := 0
var _en := 0.0

func _process(_dt: float) -> void:
	_n += 1
	if _n % 12 != 0:
		return
	for gd: Node in get_tree().root.find_children("GDeri", "", true, false):
		var sk = gd.get("skel")
		if sk == null or not is_instance_valid(sk) or not (sk as Skeleton3D).is_visible_in_tree():
			continue
		var a: Array[float] = []
		var yukseklik: Array[float] = []
		var gx := (sk as Skeleton3D).global_transform
		var govde := Vector3.UP
		var bel: int = sk.find_bone("Spine01")
		var boyun: int = sk.find_bone("NeckTwist01")
		if bel >= 0 and boyun >= 0:
			govde = (gx * sk.get_bone_global_pose(boyun).origin - gx * sk.get_bone_global_pose(bel).origin).normalized()
		for z: Dictionary in gd.get("_zincir"):
			if z["tur"] != "kol":
				continue
			var u: Vector3 = gx * sk.get_bone_global_pose(z["kem"][0]).origin
			var f: Vector3 = gx * sk.get_bone_global_pose(z["kem"][1]).origin
			a.append(rad_to_deg((f - u).angle_to(-govde)))
			yukseklik.append(f.y - u.y)
		if a.size() == 2:
			_olcum += 1
			_en = maxf(_en, a.min())
		if a.size() < 2 or a.min() < ESIK:
			continue
		var rig = gd.get("rig")
		var kisi = gd.get("kisi")
		var esya := ""
		if rig != null:
			for i in 2:
				var h = rig.get("_holding")
				if h is Array and i < h.size() and h[i]:
					esya += "el%d " % i
			for ad in ["held", "prop", "_prop", "_held"]:
				var o = rig.get(ad)
				if typeof(o) == TYPE_OBJECT and is_instance_valid(o) and o is Node:
					esya += str(o.name) + " "
		var yk = kisi.get("_carried") if kisi != null else null
		if typeof(yk) == TYPE_OBJECT and is_instance_valid(yk) and yk is Node:
			esya += "yuk:" + str((yk as Node).get_meta("yuk_tur", "?"))
		var ad := str(kisi.name).rstrip("0123456789@") if kisi != null else "?"
		var k := "%s model=%s act=%s poz=%s emote=%s esya=%s" % [ad, gd.get("ad"), rig.get("activity") if rig else "?", kisi.get("pose") if kisi else "?",
			str(rig.get("_emote_ad")) if rig else "?", esya]
		var o: Array = _kayit.get(k, [0.0, 0.0, 0, ""])
		if a.min() > o[0]:
			o[0] = a.min()
			o[1] = a.max()
		o[2] += 1
		_kayit[k] = o
		if o[2] in [3, 20, 100]:
			var ek := ""
			if rig != null and rig.get("arm_l") != null and rig.get("arm_r") != null:
				ek = "sol=%s sag=%s dirsek=%.1f/%.1f kalkan=%s kilit=%s tepki=%s" % [(rig.arm_l.rotation as Vector3).snapped(Vector3.ONE * 0.1),
					(rig.arm_r.rotation as Vector3).snapped(Vector3.ONE * 0.1), rig.elbow_l.rotation.x if rig.elbow_l else 0.0, rig.elbow_r.rotation.x if rig.elbow_r else 0.0,
					rig.arm_shield != null, str(rig.lock), str(rig.emote_tur)]
			print("DIRSEKTARA %s aci=%.0f/%.0f kare=%d %s yol=%s" % [k, o[0], o[1], o[2], ek, str(kisi.get_path()) if kisi else "?"])


func _exit_tree() -> void:
	print("DIRSEKSAY olcum=%d en_cok=%.0f" % [_olcum, _en])
	for k: String in _kayit:
		var o: Array = _kayit[k]
		print("DIRSEKOZET %s aci=%.0f/%.0f kare=%d" % [k, o[0], o[1], o[2]])

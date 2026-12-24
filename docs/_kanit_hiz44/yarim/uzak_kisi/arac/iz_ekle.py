# gecici olcum: g_deri.gd'ye ELIZ=1 izi ekler (kayda girmez)
import sys
p="/home/user/hiz_a/scripts/npc/g_deri.gd"
s=open(p,encoding="utf-8").read()
a="	son_us = Time.get_ticks_usec() - t0\n	_son_top += son_us\n	_son_say += 1\n"
assert s.count(a)==1
s=s.replace(a,"\tif _eliz:\n\t\t_eliz_olc()\n"+a)
b="## G25b: kurucunun kişinin KÖKÜNE taktığı elde tutulan eşya"
assert s.count(b)==1
kod='''## IZGECICI
static var _eliz := OS.has_environment("ELIZ")
static var _eliz_s := [0, 0, 0, 0, 0, 0, 0, 0]
static var _eliz_n := 0
static var _izk := OS.get_environment("IZK")
static var _eliz2 := OS.get_environment("ELIZ2")
var _eliz_o := {}
var _eliz_a := 0

static func _eliz_olc() -> void:
	var kam := (Engine.get_main_loop() as SceneTree).root.get_camera_3d()
	if kam == null:
		return
	var f := Engine.get_process_frames()
	_eliz_n += 1
	for g in _hepsi:
		if not is_instance_valid(g) or not g._hazir or g.skel == null or not is_instance_valid(g.kisi) or not g.kisi.is_inside_tree() or not is_instance_valid(g.rig.body):
			continue
		var aktar: bool = g._son_kare == f
		for z: Dictionary in g._zincir:
			if z["tur"] != "kol" or not z.get("ik_bu", false) or not g.rig._holding[0 if z["yan"] == "l" else 1] or not z.has("hedef_w"):
				g._eliz_o.erase(z["yan"])
				continue
			var gx: Transform3D = g.skel.global_transform
			var el: Vector3 = gx * g.skel.get_bone_global_pose(z["kem"][2]).origin
			var d := el.distance_to(z["hedef_w"])
			var gor: bool = g.kisi.is_visible_in_tree() and kam.is_position_in_frustum(el)
			var sp: Node3D = g.rig._held if is_instance_valid(g.rig._held) else null
			if sp == null:
				sp = g.kisi.find_child("Spear", true, false) as Node3D
			# aktarimdan sonra el esyaya gore ne kadar kaydi
			var kay := 0.0
			if sp != null and sp.is_inside_tree():
				var yer: Vector3 = sp.global_transform.affine_inverse() * el
				if aktar or not z.has("eliz_rel") or z["eliz_sp"] != sp:
					z["eliz_rel"] = yer
					z["eliz_sp"] = sp
				else:
					kay = (sp.global_transform * (z["eliz_rel"] as Vector3)).distance_to(el)
			if aktar and _eliz2 != "" and String(g.kisi.name) == _eliz2:
				print("IZ f=%d %s d=%.3f uzat=%.3f sey=%d ek=%.2f kalk=%s kt=%.2f is=%s sdt=%.2f byo=%.3f my=%.3f hip=%s bas=%s" % [f, z["yan"], d, float(z.get("uzat", 1.0)), g._seyrek, float(g.kisi.get("_el_karis")), str(g.rig.shield_node != null and g.rig.shield_node.has_meta("kalkan_kalk")), float(g.rig.shield_node.get_meta("kalkan_t", -1.0)) if g.rig.shield_node != null else -2.0, g.rig.activity, g._sdt, g.rig.body.position.y, g.model.position.y, str(g.skel.get_bone_pose_position(g._hip_i).snapped(Vector3.ONE * 0.001)), str(g.skel.get_bone_global_pose(g._bas_i).origin.snapped(Vector3.ONE * 0.001))])
			var i := 0 if gor else 4
			_eliz_s[i] += 1
			if aktar:
				_eliz_s[i + 1] += 1
				if d > 0.06:
					_eliz_s[i + 2] += 1
			if kay > 0.06:
				_eliz_s[i + 3] += 1
			for olay: Array in [["ayr", d if aktar else -1.0], ["kay", kay]]:
				var k: String = str(olay[0]) + str(z["yan"])
				var v: float = olay[1]
				if v < 0.0:
					continue
				if v > 0.06 and not g._eliz_o.has(k):
					g._eliz_o[k] = [f, v, f]
					print("ELIZ bas=%s f=%d t=%.2f kisi=%s@%s yan=%s d=%.3f gor=%s uz=%.1f yer=%s dis=%s atla=%s tam=%s sey=%d kendi=%s uzat=%.2f w2=%.2f w2k=%.2f wa=%.2f is=%s kv=%s poz=%s hiz=%.2f yuru=%s kay_w=%.2f bk=%d sdt=%.3f esya=%s kon=%s" % [olay[0], f, GameState.play_time, g.ad, str(g.kisi.get_path()).get_file(), z["yan"], v, str(gor), kam.global_position.distance_to(el), str(g.kisi.global_position.snapped(Vector3.ONE * 0.1)), str(g._dis44), str(g._atla44), str(g._tam44), g._seyrek, str(g._isik44), float(z.get("uzat", 1.0)), g._w2, g._w2k, g._wa, g.rig.activity, str(z.get("kv_tur", "")), str(z.get("kv_poz", "")), g.rig.speed, str(g.rig.yuruyor), g._kay_w, g._bk.size(), g._sdt, str(sp.name) if sp != null else "-", str(g.kisi.get("talking"))])
				elif g._eliz_o.has(k):
					var o: Array = g._eliz_o[k]
					o[1] = maxf(o[1], v)
					if v <= 0.06:
						print("ELIZ bit=%s f=%d kisi=%s@%s yan=%s en=%.3f sure=%d" % [olay[0], f, g.ad, str(g.kisi.get_path()).get_file(), z["yan"], o[1], f - o[0]])
						g._eliz_o.erase(k)
	if _eliz_n % 600 == 0:
		print("ELIZSAY f=%d gor: kare=%d aktar=%d ayr6=%d kay6=%d | gormez: kare=%d aktar=%d ayr6=%d kay6=%d" % ([f] + _eliz_s))


'''
s=s.replace(b,kod+b)
c="			var d := el.distance_to(z[\"hedef_w\"])\n			if d > 0.06:\n				_aday(\"el\", ad_k, d)\n"
assert s.count(c)==1
s=s.replace(c,"			var d := el.distance_to(z[\"hedef_w\"])\n			if _eliz:\n				_eliz_a += 1\n				if d > 0.06:\n					print(\"ELIZ denet f=%d kisi=%s d=%.3f ilk=%s\" % [Engine.get_process_frames(), ad_k, d, str(not _denetim_bildi.has(\"el\" + ad_k))])\n			if d > 0.06:\n				_aday(\"el\", ad_k, d)\n")
open(p,"w",encoding="utf-8").write(s)

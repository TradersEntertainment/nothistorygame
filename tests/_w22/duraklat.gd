extends Node
## W22 ölçüm: bölüm oynarken ağaç 10 sn duraklatılır; kişinin kalçasının köke yatay uzaklığı ne kadar oynuyor?
## godot --headless --path . --fixed-fps 30 res://tests/_w22/duraklat.tscn -- --chapter=13 --autotest=city
const BASLA := 14.0
const DUR := 10.0
var _t := 0.0
var _evre := 0
var _once := {}
var _hiz := {}
var _yer := {}
var _en := {}
var _sonra := 0
var _tasma := 0.0


func _ready() -> void:
	if get_parent() == get_tree().root and name == "Duraklat" and get_tree().current_scene == self:
		var y := Node.new()
		y.set_script(get_script())
		y.name = "DuraklatIzle"
		get_tree().root.add_child.call_deferred(y)
		get_tree().change_scene_to_file.call_deferred(str(ProjectSettings.get_setting("application/run/main_scene")))
		return
	process_mode = Node.PROCESS_MODE_ALWAYS


func _kalca(g) -> Vector2:
	var sk: Skeleton3D = g.skel
	var i := sk.find_bone("Pelvis")
	if i < 0:
		i = sk.find_bone("Hip")
	if i < 0:
		return Vector2.INF
	var h := sk.global_transform * sk.get_bone_global_pose(i).origin
	var k: Vector3 = (g.kisi as Node3D).global_position
	return Vector2(h.x - k.x, h.z - k.z)


func _hepsi() -> Array:
	var r := []
	for g in load("res://scripts/npc/g_deri.gd")._hepsi:
		if is_instance_valid(g) and g.model != null and is_instance_valid(g.kisi) and is_instance_valid(g.skel) \
				and (g.kisi as Node3D).is_visible_in_tree():
			r.append(g)
	return r


func _process(dt: float) -> void:
	if name != "DuraklatIzle":
		return
	_t += dt
	match _evre:
		0:
			var yuruyen := 0
			for g in _hepsi():
				var p: Vector3 = g.kisi.global_position
				if _yer.has(g) and dt > 0.0:
					_hiz[g] = (p - _yer[g]).length() / dt
				_yer[g] = p
				if float(_hiz.get(g, 0.0)) > 0.5 and float(_hiz[g]) < 6.0 and g._guncel:
					yuruyen += 1
			if _t > BASLA and yuruyen >= 1 or _t > 120.0:
				for g in _hepsi():
					_once[g] = [_kalca(g), float(_hiz.get(g, 0.0))]
				print("DURAKLAT basladi t=%.1f kisi=%d yuruyen=%d" % [_t, _once.size(), yuruyen])
				get_tree().paused = true
				_t = 0.0
				_evre = 1
		1:
			for g in _once:
				if is_instance_valid(g) and is_instance_valid(g.kisi):
					var o: Vector2 = _once[g][0]
					_en[g] = maxf(float(_en.get(g, 0.0)), (_kalca(g) - o).length())
			if _t > DUR:
				var enb := 0.0
				for g in _en:
					enb = maxf(enb, _en[g])
					if float(_once[g][1]) > 0.5 or float(_en[g]) > 0.03:
						print("DURAKLAT kisi=%s hiz=%.2f kalca_kayma_cm=%.1f" % [str(g.kisi.get_meta("spk", g.kisi.name)), _once[g][1], _en[g] * 100.0])
				print("DURAKLAT en_buyuk_cm=%.1f" % (enb * 100.0))
				_yer.clear()
				for g in _once:
					if is_instance_valid(g) and is_instance_valid(g.kisi):
						_yer[g] = _kalca(g)
				get_tree().paused = false
				_evre = 2
		2:
			_sonra += 1
			for g in _yer:
				if is_instance_valid(g) and is_instance_valid(g.kisi) and g.model != null:
					var k := _kalca(g)
					_tasma = maxf(_tasma, (k - (_yer[g] as Vector2)).length())
					_yer[g] = k
			if _sonra >= 30:
				print("DURAKLAT devam: ilk 30 karede en buyuk kalca adimi cm=%.1f" % (_tasma * 100.0))
				get_tree().quit()

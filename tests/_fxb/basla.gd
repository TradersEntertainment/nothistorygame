extends Node3D
## W19 FX-B: duruştan yürüyüşe ANİ geçiş ölçüsü (3 Hikmet "yürüyüşe geçişte derin hamle #0-#1": chapter3 _walk_hikmet konumu
## doğrusal tween'le taşır, hız 0'dan tek karede ~0,9 m/sn olur). Kişi dur sn durur (konus=1: konuşarak), sonra hız tek
## karede v olur (rampa=r sn verilirse 0'dan v'ye doğrusal). Kare başına CSV: kalçanın kişiye göre yüksekliği (boy birimi),
## GAyak leğeni (pel), kipi, basılı ayaklar, uyluklar arası açı, diz açıları.
## godot --headless --fixed-fps 60 --path . res://tests/_fxb/basla.tscn -- model=hikmet cikti=<dizin> [etiket=x] [v=0.87]
##   [dur=2] [yuru=1.5] [konus=1] [rampa=0]   model=HIKMET: oyundaki Hikmet sınıfı (kendi bebeği, scripts/npc/hikmet.gd)

var _cikti := "user://basla"
var _etiket := "x"
var _v := 0.87
var _dur := 2.0
var _yuru := 1.5
var _konus := true
var _rampa := 0.0
## Önce bu kadar sn konuşarak yürür (oyunda Hikmet konuşarak yürüyüp durmuş: alt beden katman 1'de, w2=0), sonra dur, sonra yürü
var _on := 0.0
## Yürüyüş başında kişi tek karede bu kadar derece döner (oyunda face_toward global_rotation'ı anında yazar), yürüyüş yeni yönde
var _don := 0.0
## Kare hızı (--fixed-fps ile aynı verilir): oyun içi şerit aracı oyunu kare başı 4-8 fizik adımıyla (8-15 kare/sn) sürer
var _fps := 60.0


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var modeller: Array = ["hikmet"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("model="):
			modeller = Array(a.substr(6).split(","))
		elif a.begins_with("cikti="):
			_cikti = a.substr(6)
		elif a.begins_with("etiket="):
			_etiket = a.substr(7)
		elif a.begins_with("v="):
			_v = float(a.substr(2))
		elif a.begins_with("dur="):
			_dur = float(a.substr(4))
		elif a.begins_with("yuru="):
			_yuru = float(a.substr(5))
		elif a.begins_with("konus="):
			_konus = a.substr(6) == "1"
		elif a.begins_with("rampa="):
			_rampa = float(a.substr(6))
		elif a.begins_with("on="):
			_on = float(a.substr(3))
		elif a.begins_with("don="):
			_don = float(a.substr(4))
		elif a.begins_with("fps="):
			_fps = float(a.substr(4))
	DirAccess.make_dir_recursive_absolute(_cikti)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	var sira := 0
	for m in modeller:
		var p: Node3D
		if m == "HIKMET":
			p = Hikmet.new()
		else:
			p = Person.new({"coat": Color("6a4a2a")})
			p.set_meta("gderi_model", m)
			p.set_meta("no_chat", true)
		add_child(p)
		p.position = Vector3(-20.0, 0, -30.0 + sira * 4.0)
		p.rotation.y = PI / 2.0
		sira += 1
		await _olc(p, str(m), kam)
		p.queue_free()
		await get_tree().process_frame
	print("BASLA BITTI")
	get_tree().quit(0)


func _b(sk: Skeleton3D, n: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(n)).origin


func _olc(p: Node3D, ad: String, kam: Camera3D) -> void:
	for i in int(40 * _fps / 60.0):
		await get_tree().process_frame
	var g = p.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("BASLA %s model yok" % ad)
		return
	var sk: Skeleton3D = g.skel
	var boy := sk.get_bone_global_rest(sk.find_bone("Head")).origin.y
	var f := FileAccess.open("%s/%s_%s.csv" % [_cikti, _etiket, ad], FileAccess.WRITE)
	f.store_line("t,faz,v,anim,w2,wa,hip_y,pel,kip,basL,basR,uyluk_ara,dizL,dizR,jl,jr,ayak_ara,kok_y")
	var dt := 1.0 / _fps
	var t := 0.0
	p.set("talking", _konus)
	var rig = p.get("rig")
	var dondu := false
	while t < _on + _dur + _yuru:
		var yuru := t >= _on + _dur or t < _on
		var v := 0.0
		if t < _on:
			v = _v
		elif yuru:
			v = _v if _rampa <= 0.0 else _v * clampf((t - _on - _dur) / _rampa, 0.0, 1.0)
		if t >= _on + _dur and not dondu:
			dondu = true
			p.rotation.y += deg_to_rad(_don)
		p.position += p.global_transform.basis.z.normalized() * v * dt
		kam.global_position = p.global_position + Vector3(0, 1.5, 4.0)
		kam.look_at(p.global_position + Vector3(0, 1.0, 0))
		await get_tree().process_frame
		t += dt
		var olc := boy * sk.global_transform.basis.get_scale().y
		var hw: Vector3 = (sk.global_transform * _b(sk, "Hip")) - p.global_position
		var tl := (_b(sk, "L_Calf") - _b(sk, "L_Thigh")).normalized()
		var tr := (_b(sk, "R_Calf") - _b(sk, "R_Thigh")).normalized()
		var dz := []
		for y in ["L", "R"]:
			var a := (_b(sk, y + "_Calf") - _b(sk, y + "_Thigh")).normalized()
			var c := (_b(sk, y + "_Foot") - _b(sk, y + "_Calf")).normalized()
			dz.append(rad_to_deg(acos(clampf(a.dot(c), -1.0, 1.0))))
		var ga = g._ga
		var pel := 0.0
		var kip := -1
		var bl := 0
		var br := 0
		if ga != null:
			pel = float(ga.pel)
			kip = int(ga.kip)
			bl = 1 if ga.bas[0] else 0
			br = 1 if ga.bas[1] else 0
		f.store_line("%.3f,%s,%.3f,%s,%.2f,%.2f,%.4f,%.4f,%d,%d,%d,%.1f,%.1f,%.1f,%.2f,%.2f,%.3f,%.3f" % [t, ("on" if t < _on else "yuru") if yuru else "dur", rig.speed, g._anim,
			g._w2, g._wa, hw.y / olc, pel, kip, bl, br, rad_to_deg(acos(clampf(tl.dot(tr), -1.0, 1.0))), dz[0], dz[1],
			rig.jest_agirlik("l"), rig.jest_agirlik("r"), _b(sk, "L_Foot").distance_to(_b(sk, "R_Foot")) / boy,
			(sk.global_transform * sk.get_bone_global_pose(0).origin).y - p.global_position.y])
	f.close()
	print("BASLA %s yazildi" % ad)

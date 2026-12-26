extends Node3D
## CANLI GÖVDE ÖLÇÜSÜ (ekransız): kişiler boşta, konuşurken, eli doluyken, otururken ve çalışırken; kemiklerin yeri kare kare CSV'ye.
## Godot --headless --fixed-fps 30 res://tests/_cevre/hareket_olc.tscn -- --out=<dosya.csv> [--sn=48]; okuyan: C:/oyun/ses/teshis/hareket_oku.py
## Önce/sonra aynı betikle: GDERI_KLIPGOVDE0=1 gibi kapatma değişkenleri ortamdan verilir
const KISI := [
	{"ad": "konus_nihat", "m": "nihat2", "konus": true},
	{"ad": "konus_fatih", "m": "fatih", "konus": true},
	{"ad": "konus_hikmet", "m": "hikmet", "konus": true},
	{"ad": "mizrak", "m": "asker_yeniceri", "esya": "spear"},
	{"ad": "kilic", "m": "biz_mizrakci", "esya": "spear_shield"},
	{"ad": "mizrak_konus", "m": "asker_yeniceri", "esya": "spear", "konus": true},
	{"ad": "bos_kadin", "m": "biz_kadin"},
	{"ad": "bos_nihat", "m": "nihat2"},
	{"ad": "bos_yeniceri", "m": "asker_yeniceri"},
	{"ad": "bos_erkek", "m": "biz_erkek"},
	{"ad": "oturan", "m": "nihat2", "is": "sit", "konus": true},
	{"ad": "cekic", "m": "biz_erkek", "is": "hammer"},
	{"ad": "konus_firuz", "m": "firuz", "konus": true},
	{"ad": "konus_form", "m": "nihat2", "form": true, "konus": true},
]
const KEM := ["Hip", "Waist", "Spine02", "Head", "L_Upperarm", "R_Upperarm", "L_Hand", "R_Hand", "L_Foot", "R_Foot"]
var out := ""
var sn := 48.0
var t := 0.0
var f: FileAccess
var ks: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--sn="): sn = a.substr(5).to_float()
	process_priority = -1000      # kişilerden önce: iskelette bir önceki karenin SON pozu var
	print("HAREKETOLC acildi %.0f sn" % (Time.get_ticks_msec() / 1000.0))      # sabit 30 kare/sn: --fixed-fps 30 ile koşulur
	Props.solid(self, Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color("a89c88"))
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 9), Vector3(0, 1, 0))
	cam.current = true
	for i in KISI.size():
		var d: Dictionary = KISI[i]
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": i * 7 + 3})
		p.set_meta("gderi_model", d["m"])
		p.set_meta("no_chat", true)
		p.name = d["ad"]
		p.position = Vector3((i % 6 - 2.5) * 1.6, 0, -float(i / 6) * 2.0)
		add_child(p)
		if d.has("esya"):
			p.equip(d["esya"])
		if d.has("form"):
			p.hold_item(preload("res://scripts/level/handover.gd").form_model(), false, false)
		if d.has("is"):
			p.set_activity(d["is"])
		ks.append(p)
	f = FileAccess.open(out, FileAccess.WRITE)
	f.store_line("t,ad,konus," + ",".join(KEM.map(func(k): return "%s_x,%s_y,%s_z" % [k, k, k])) + ",gy,gr,gp,uzat,esya_x,esya_y,esya_z,el_x,el_y,el_z,w2k,an")


func _process(delta: float) -> void:
	t += delta
	# 6 sn boş, 10 sn söz, tekrar
	var soz := fmod(t, 16.0) >= 6.0
	for i in ks.size():
		var p: Node3D = ks[i]
		if KISI[i].get("konus", false):
			p.talking = soz
		var g = p.get_node_or_null("GDeri")
		if g == null or g.skel == null:
			continue
		var sk: Skeleton3D = g.skel
		var gx := p.global_transform.affine_inverse() * sk.global_transform
		var s := "%.4f,%s,%d" % [t, KISI[i]["ad"], int(p.get("talking") == true)]
		for k: String in KEM:
			var v := gx * sk.get_bone_global_pose(sk.find_bone(k)).origin
			s += ",%.5f,%.5f,%.5f" % [v.x, v.y, v.z]
		var bi := sk.find_bone("Spine02")
		var q := (gx.basis.orthonormalized() * (sk.get_bone_global_pose(bi).basis.orthonormalized() * sk.get_bone_global_rest(bi).basis.orthonormalized().inverse()) * gx.basis.orthonormalized().inverse())
		var e := q.get_euler()
		var uz := 1.0
		for z: Dictionary in g._zincir:
			uz = maxf(uz, float(z.get("uzat", 1.0)))
		var hv := Vector3.ZERO
		var ev := Vector3.ZERO
		var ho = g.rig._held if g.rig._held != null else null
		for c: Node in ([g.rig.elbow_r] if g.rig.elbow_r != null else []):
			for n in c.get_children():
				if n is Node3D and n.has_meta("gderi_silah"):
					ho = n
			if ho == null and c is Node3D and c != g.rig._wrists[1] and String(c.name) != "Baked" and c.visible and not c.has_meta("not_held") and c.find_children("*", "MeshInstance3D", true, false).size() > 0:
				ho = c      # mızrak, kılıç
		if ho != null and is_instance_valid(ho):
			hv = p.global_transform.affine_inverse() * (ho as Node3D).global_position
			var hb := sk.find_bone("R_Hand" if (gx * sk.get_bone_global_pose(sk.find_bone("R_Hand")).origin).distance_to(hv) < (gx * sk.get_bone_global_pose(sk.find_bone("L_Hand")).origin).distance_to(hv) else "L_Hand")
			ev = (ho as Node3D).global_transform.orthonormalized().affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(hb).origin)      # elin eşyaya göre yeri
		s += ",%.5f,%.5f,%.5f,%.4f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.3f,%s" % [e.y, e.z, e.x, uz, hv.x, hv.y, hv.z, ev.x, ev.y, ev.z, g._w2k, g._anim]
		f.store_line(s)
	if Engine.get_process_frames() % 150 == 0:
		f.flush()
		print("t=%.0f %.0f sn" % [t, Time.get_ticks_msec() / 1000.0])
	if t >= sn:
		f.close()
		print("HAREKETOLC BITTI t=%.1f kare=%d fps=%.1f" % [t, Engine.get_process_frames(), Engine.get_frames_per_second()])
		OS.kill(OS.get_process_id())

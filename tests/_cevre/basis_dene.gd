extends Node3D
## Sıfır boylu taban denetimi (ekransız): beş kişi gerçek satırlarını söyler; tabandan dönüş üreten her çağrı sınanır, sıfır taban veren satır yazılır.
##   godot --headless --fixed-fps 30 res://tests/_cevre/basis_dene.tscn -- [--sar=0] [--tur=2]
## "BASIS BITTI kotu=0" ve günlükte "Basis [" satırı 0 olmalı
const SAR := ["res://scripts/npc/g_deri.gd", "res://scripts/npc/rig.gd", "res://scripts/npc/g_ayak.gd", "res://scripts/npc/konus_govde.gd", "res://scripts/npc/g_deri_yuz.gd"]
const KISI := [["tesla", "SPK_TESLA", "tes"], ["edison", "SPK_EDISON", "edi"], ["sokrates", "SPK_SOCRATES", "sok"], ["nihat2", "SPK_NIHAT", ""], ["hikmet", "SPK_HIKMET", ""]]
const SOZ := [["SPK_TESLA", "BUR_AMB_G13_1_1"], ["SPK_EDISON", "BUR_AMB_G13_1_2"], ["SPK_TESLA", "BUR_AMB_G13_1_3"], ["SPK_SOCRATES", "BUR_AMB_G14_1_1"],
	["SPK_NIHAT", "D12_N_03"], ["SPK_HIKMET", "D13_H_01"], ["SPK_SOCRATES", "BUR_AMB_G14_1_3"], ["SPK_EDISON", "BUR_AMB_G13_7_4"]]
const KEM := ["Hip", "Waist", "Spine02", "Head", "L_Upperarm", "R_Upperarm", "L_Hand", "R_Hand", "L_Foot", "R_Foot"]      # hareket_olc ile aynı sütunlar
static var kotu := {}
var tur := 2
var f: FileAccess
var ps := {}
var kare := 0


## --out=<csv>: her kare kemik yerleri (hareket_olc biçimi; oku.sh ve oncelik.py okur)
func _process(_d: float) -> void:
	if f == null:
		return
	kare += 1
	for k: String in ps:
		var g = (ps[k] as Node).get_node_or_null("GDeri")
		if g == null:
			continue
		var s := "%.4f,konus_%s,%d" % [kare / 30.0, k.trim_prefix("SPK_").to_lower(), int(ps[k].get("talking") == true)]
		for n: String in KEM:
			var v: Vector3 = (ps[k] as Node3D).to_local(g.skel.global_transform * g.skel.get_bone_global_pose(g.skel.find_bone(n)).origin)
			s += ",%.5f,%.5f,%.5f" % [v.x, v.y, v.z]
		f.store_line(s + ",%.4f,0,0,1,0,0,0,0,0,0,%.3f,-" % [g.rig.gk.y, g._w2k])


## Sarılan betiklerde `Quaternion(tek değer)` buradan geçer
static func q(v: Variant, yer: String) -> Quaternion:
	if v is Basis:
		var d := absf((v as Basis).determinant())
		if not (d > 0.9 and d < 1.1):
			kotu[yer] = int(kotu.get(yer, 0)) + 1
			if kotu[yer] <= 3:
				print("BASIS KOTU %s %s" % [yer, v])
			return Quaternion.IDENTITY
	return Quaternion(v)


static func rq(b: Basis, yer: String) -> Quaternion:
	return q(b.orthonormalized() if absf(b.determinant()) > 1e-20 else Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), yer)


static func nq(n: Node3D, yer: String) -> Quaternion:
	return rq(n.basis, yer + " " + str(n.get_path() if n.is_inside_tree() else n.name)) if n != null else Quaternion.IDENTITY


static func iw2(yer: String, a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	rq(a.basis, yer + " a")
	rq(b.basis, yer + " b")
	return a.interpolate_with(b, k)


static func _sar(yol: String) -> void:
	var s: GDScript = load(yol)
	var src := s.source_code
	var rx := RegEx.create_from_string("(?<![\\)\\]\\.\\w])([A-Za-z_][A-Za-z0-9_\\.]*(?:\\[[^\\[\\]]*\\])?)\\.get_rotation_quaternion\\(\\)")
	var ro := RegEx.create_from_string("(?<![\\)\\]\\.\\w])([A-Za-z_][A-Za-z0-9_\\.]*(?:\\([^()]*\\))?(?:\\.\\w+)*)\\.orthonormalized\\(\\)\\.get_rotation_quaternion\\(\\)")
	var rn := RegEx.create_from_string("(?<![\\)\\]\\.\\w])((?:[A-Za-z_][A-Za-z0-9_\\.]*|\\([^()]* as Node3D\\)))\\.quaternion\\b(?!\\s*[\\*]?=[^=])")
	var ri := RegEx.create_from_string("(?<![\\)\\]\\.\\w])([A-Za-z_][A-Za-z0-9_\\.]*)\\.interpolate_with\\(([A-Za-z_][A-Za-z0-9_\\.]*), ")
	var ad := yol.get_file()
	var o := PackedStringArray()
	var no := 0
	var say := 0
	for l in src.split("\n"):
		no += 1
		var i := 0
		if not l.strip_edges().begins_with("#"):
			l = rn.sub(l, "_BD.nq($1, \"%s:%d\")" % [ad, no], true)
			l = ro.sub(l, "_BD.rq($1, \"%s:%d\")" % [ad, no], true)
			l = rx.sub(l, "_BD.rq($1, \"%s:%d\")" % [ad, no], true)
			l = ri.sub(l, "_BD.iw2(\"%s:%d\", $1, $2, " % [ad, no], true)
		while not l.strip_edges().begins_with("#"):
			i = l.find("Quaternion(", i)
			if i < 0:
				break
			var a := i + 11
			var der := 1
			var virgul := false
			var j := a
			while j < l.length() and der > 0:
				var c := l[j]
				if c in "([{":
					der += 1
				elif c in ")]}":
					der -= 1
				elif c == "," and der == 1:
					virgul = true
				j += 1
			if der == 0 and not virgul and j > a + 1 and not l.strip_edges().begins_with("static var") and not l.strip_edges().begins_with("const"):
				var yeni := "_BD.q(" + l.substr(a, j - 1 - a) + ", \"%s:%d\")" % [ad, no]
				l = l.substr(0, i) + yeni + l.substr(j)
				say += 1
				i += 6
			else:
				i = a
		o.append(l)
	s.source_code = "\n".join(o) + "\nconst _BD := preload(\"res://tests/_cevre/basis_dene.gd\")\n"
	print("BASIS sar %s %d yer, sonuc %d" % [ad, say, s.reload()])


func _ready() -> void:
	var sar := true
	for a in OS.get_cmdline_user_args():
		if a == "--sar=0": sar = false
		elif a.begins_with("--tur="): tur = int(a.substr(6))
		elif a.begins_with("--out="):
			f = FileAccess.open(a.substr(6), FileAccess.WRITE)
			f.store_line("t,ad,konus," + ",".join(KEM.map(func(k): return "%s_x,%s_y,%s_z" % [k, k, k])) + ",gy,gr,gp,uzat,esya_x,esya_y,esya_z,el_x,el_y,el_z,w2k,an")
	if sar:
		for y: String in SAR:
			_sar(y)
	_basla.call_deferred()


func _basla() -> void:
	TranslationServer.set_locale("tr")
	GameState.autotest = false
	var z := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	z.add_child(cs)
	add_child(z)
	var player: Node3D = load("res://scripts/player/player.gd").new()
	add_child(player)
	player.position = Vector3(0, 0, 3.6)
	player.set("frozen", true)
	var hud: Node = load("res://scripts/ui/hud.gd").new()
	add_child(hud)
	var fc: GDScript = load("res://scripts/level/fig_costume.gd")
	for i in KISI.size():
		var p: Node3D = load("res://scripts/npc/person.gd").new({"coat": Color("1e1e24"), "hat": "none", "seed": i * 7 + 3})
		p.set_meta("gderi_model", KISI[i][0])
		p.set_meta("spk", KISI[i][1])
		p.set_meta("no_chat", true)
		p.position = Vector3((i - 2) * 1.2, 0, 0)
		p.rotation.y = 0.5 - i * 0.25
		add_child(p)
		if KISI[i][2] != "":
			fc.call("_el_esyasi", KISI[i][2], p)
		ps[KISI[i][1]] = p
	hud.call("set_fade", 0.0)
	await get_tree().create_timer(2.0).timeout
	for t in tur:
		for s: Array in SOZ:
			print("BASIS soz %s %s kotu=%s" % [s[0], s[1], kotu])
			await hud.call("say", s[0], s[1])
		await get_tree().create_timer(6.0).timeout
	var n := 0
	for k: String in kotu:
		n += int(kotu[k])
	print("BASIS BITTI kotu=%d %s" % [n, kotu])
	if f != null:
		f.close()
	OS.kill(OS.get_process_id())

extends Node3D
## Boğazkesen'in (Bogaz) bütün çarpışması tek dosyaya: iki koşunun (bayrak kapalı/açık) dökümü birebir aynı olmalı.
##   godot --headless --path . res://docs/_kanit_semt/s3/arac/bogazkesen/carpisma.tscn -- dok=DOSYA [vekil=DOSYA] [--semt=rumeli_hisari]
## Satır: sahip gövde türü, şekil türü, dünya dönüşümü, ölçü (ağ şekilde yüz sayısı ve md5), katman, maske, meta; sonunda adlı düğümler ve sıradaki rastgele sayı.
const OZEL := "res://scripts/world/ist/semt/ozel_bogazkesen.gd"


func _ready() -> void:
	var ay := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			ay[kv[0]] = kv[1]
	if ay.has("vekil"):
		load(OZEL).set("vekil", load(ay["vekil"]))
	seed(33)
	var b := Bogaz.new()
	b.set_meta("hemen", true)
	add_child(b)
	b.make_november()
	var sira := randi()
	var L: Array[String] = []
	var n := 0
	for c: Node in b.find_children("*", "", true, false):
		if c is CollisionShape3D:
			n += 1
			var s: Shape3D = c.shape
			var o := ""
			if s is BoxShape3D:
				o = str(s.size)
			elif s is CylinderShape3D or s is CapsuleShape3D:
				o = "%s %s" % [s.radius, s.height]
			elif s is SphereShape3D:
				o = str(s.radius)
			elif s is ConcavePolygonShape3D:
				o = "%d %s" % [s.get_faces().size() / 3, var_to_bytes(s.get_faces()).hex_encode().md5_text()]
			elif s is ConvexPolygonShape3D:
				o = "%d %s" % [s.points.size(), var_to_bytes(s.points).hex_encode().md5_text()]
			else:
				o = var_to_str(s).md5_text()
			var g := c.get_parent() as CollisionObject3D
			L.append("%s %s %s | %s | %s | %d %d %s" % [g.get_class(), s.get_class(), c.disabled, c.global_transform, o, g.collision_layer, g.collision_mask, [g.has_meta("no_climb"), g.has_meta("no_walk")]])
	var y := b.get_node_or_null("BogazkesenYeni")
	var yeni_carp := 0 if y == null else y.find_children("*", "CollisionObject3D", true, false).size()
	for ad: String in ["planks", "ladder1", "ladder2", "arm", "small_gun", "big_gun", "rival_stones", "shouter"]:
		var v: Variant = b.get(ad)
		for q: Variant in (v if v is Array else [v]):
			var d: Node3D = q[0] if q is Array else q
			L.append("dugum %s %s cocuk_carpisma=%d" % [ad, d.global_transform, d.find_children("*", "CollisionObject3D", true, false).size()])
	for ad: String in ["Drum"]:
		L.append("dugum %s %s" % [ad, (b.get_node(ad) as Node3D).global_transform])
	L.append("merdiven2 cocuk=%d" % b.ladder2.get_child_count())
	L.append("rastgele %d" % sira)
	var f := FileAccess.open(ay["dok"], FileAccess.WRITE)
	f.store_string("\n".join(L) + "\n")
	f.close()
	print("CARPISMA sekil=%d satir=%d md5=%s yeni_gorunus=%s yeni_dugumde_carpisma=%d" % [n, L.size(), "\n".join(L).md5_text(), y != null and y.oldu, yeni_carp])
	get_tree().quit(0)

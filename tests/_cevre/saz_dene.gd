extends Node
## SAZ DENE: Haliç'in ucundaki sazlık, bölge bölge (bölüm açılmaz): yerlerin imzası, hangi bölgede baştan kurulduğu, süreler.
## --eski=<klasör>: orada duran eski horn_world.gd ve mutfak.gd de yüklenir; yerler ve örgü (köşe, yön, renk, doku, dizin) birebir aynı mı
## bassiz.sh res://tests/_cevre/saz_dene.tscn [--bolge=camp,eyup] [--orgu=camp] [--eski=D:/oyun_gecici/x]

const Mutfak := preload("res://scripts/level/mutfak.gd")
const YakinKur := preload("res://scripts/level/yakin_kur.gd")


## Yalnız yerleri hesaplar, örmez
class Yer extends HornWorld:
	var liste: Array = []
	func _saz_koy(sl: Array) -> void:
		liste = sl


const BOLGE := {
	"camp": [Rect2(-60, -140, 120, 280)], "landwalls": [Rect2(-60, -48, 120, 160)], "blachernae": [Rect2(-60, -60, 120, 160)],
	"horn_bridge": [Rect2(-150, -150, 300, 215)], "eyup": [Rect2(-150, -150, 300, 290)], "springs": [Rect2(-168, -188, 340, 194)],
	"slipway": [Rect2(-112, -340, 224, 442)], "horn_wall_o": [Rect2(-150, -12, 300, 76)], "horn_chain": [Rect2(-60, -8, 140, 50)],
	"petrion": [Rect2(-60, -60, 120, 80)], "galata": [Rect2(-46, -72, 92, 73.2)], "byz_walls": [Rect2(-46, -48, 84, 70)]}


func _ready() -> void:
	var bolge: Array = BOLGE.keys()
	var orgu: Array = ["camp"]
	var eski := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bolge="):
			bolge = a.trim_prefix("--bolge=").split(",")
		elif a.begins_with("--orgu="):
			orgu = a.trim_prefix("--orgu=").split(",")
		elif a.begins_with("--eski="):
			eski = a.trim_prefix("--eski=")
	var em := _eski(eski + "/mutfak.gd", {"mi.mesh = st.commit()\n\tmi.material_override = damar_mat()\n\tmi.set_meta(\"no_bake\", true)\n\tparent.add_child(mi)\n\treturn mi\n\n\n## Gemi direği":
		"mi.set_meta(\"d\", st.commit_to_arrays())\n\tparent.add_child(mi)\n\treturn mi\n\n\n## Gemi direği"}) if eski else null
	var eh := _eski(eski + "/horn_world.gd", {"sm = DON.Mutfak.direkler(self, sl, Color(\"9a9458\"), 5603)": "sm = MeshInstance3D.new()"}) if eski else null
	var tamam := true
	SiegeField.world_on = true      # tek harita: ova Haliç'e iner (kapalıyken sazlık tepede çıkar)
	for b: String in bolge:
		var xf := World1453.region(b)
		var keep: Array = []
		for r: Rect2 in BOLGE[b]:
			keep.append(World1453.world_rect(xf, r))
		SiegeField.flat_rects = keep.duplicate()
		SiegeField.flat_y = World1453.FLAT_Y.get(b, xf.origin.y - 0.8 if xf.origin.y < -0.1 else -0.03)
		SiegeField.flat_blend = World1453.BLEND.get(b, 0.0)
		var h := Yer.new()
		h.region_name = b
		h.keep = keep
		var t := Time.get_ticks_msec()
		h._halic_ucu()
		var ms := Time.get_ticks_msec() - t
		var sl := h.liste
		var kutu := AABB(sl[0][0], Vector3.ZERO)
		for s: Array in sl:
			kutu = kutu.expand(s[0]).expand(s[1])
		var eski_imza: Variant = "-"
		if eh:
			var e: Node3D = eh.new()
			e.set("region_name", b)
			e.set("keep", keep)
			e.call("_halic_ucu")
			eski_imza = (eh.get("_saz") as Array)[0]
			tamam = tamam and eski_imza == hash(sl)
			e.free()
		print("SAZ %-12s sap=%d yer_ms=%d imza=%s eski=%s bastan=%s kutu=%s" % [b, sl.size(), ms, hash(sl), eski_imza, YakinKur.yakin(kutu, HornWorld.SAZ_MENZIL, keep), kutu])
		if b in orgu:
			tamam = _orgu(b, sl, em) and tamam
		h.free()
	print("SAZ ", "GECTI" if tamam else "KALDI")
	get_tree().quit()


func _eski(yol: String, degis: Dictionary) -> GDScript:
	var k := FileAccess.get_file_as_string(yol).replace("\r", "")
	for a: String in degis:
		if k.count(a) != 1:
			print("SAZ eski kaynakta yer yok: ", a.left(50))
		k = k.replace(a, degis[a])
	var g := GDScript.new()
	g.source_code = k.replace("class_name ", "#class_name ")
	print("SAZ eski ", yol.get_file(), " yukleme=", g.reload())
	return g


func _orgu(b: String, sl: Array, em: GDScript) -> bool:
	var n := HornWorld.SAZ_PARCA
	var rn := RandomNumberGenerator.new()
	rn.seed = 5603
	var y: Array = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	var en := 0
	var t := Time.get_ticks_msec()
	var kose := 0
	for i in n:
		var tp := Time.get_ticks_msec()
		var d := Mutfak.direk_dizileri(sl, sl.size() * i / n, sl.size() * (i + 1) / n, Color("9a9458"), rn)
		en = maxi(en, Time.get_ticks_msec() - tp)
		for k in 4:
			y[k].append_array(d[[Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV][k]])
		var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX]
		for q in ix.size():
			ix[q] += kose
		y[4].append_array(ix)
		kose = y[0].size()
	print("SAZ ORGU %s kose=%d dizin=%d parca=%d ms=%d en_uzun_parca_ms=%d" % [b, kose, y[4].size(), n, Time.get_ticks_msec() - t, en])
	if em == null:
		return true
	t = Time.get_ticks_msec()
	var kok := Node3D.new()
	var mi: MeshInstance3D = em.call("direkler", kok, sl, Color("9a9458"), 5603)
	var ed: Array = mi.get_meta("d")
	print("SAZ ESKI ORGU ms=%d" % (Time.get_ticks_msec() - t))
	var ayni := true
	for k in 5:
		var e: bool = ed[[Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX][k]] == y[k]
		print("SAZ AYNI ", ["kose", "yon", "renk", "doku", "dizin"][k], " ", e)
		ayni = ayni and e
	kok.free()
	return ayni

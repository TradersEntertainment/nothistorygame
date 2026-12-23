extends Node3D
## Sokak eksenleri, meydan ve avlu kayıtları → JSON (diz.py yolu boş bırakır). Şehri başsız kurar (~80 sn).
##   godot --headless --path . res://docs/_kanit_semt/s3/arac/plan/yol.tscn -- out=/x.json
func _ready() -> void:
	var out := ""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.substr(4)
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	IstDunya.build(self, false, Vector3(-1000, 60, 150))
	var so: Object = IstSehir.active.sokak
	var y: Array = []
	for s: Dictionary in so.streets:
		var p: Array = []
		for q: Vector2 in s["pts"]:
			p.append([snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
		y.append([p, s["w"], s["tur"], s.get("ad", "")])
	var m: Array = []
	for d: Dictionary in so.meydan:
		m.append([d["c"].x, d["c"].y, d["yaw"]])
	var a: Array = []
	for d: Dictionary in so.avlu:
		a.append([d["c"].x, d["c"].y, d["u"].x, d["u"].y, d["hx"], d["hz"]])
	# tests/_ist/semt_arsa.gd ile aynı ölçü: yol hücresi (sokak.cell == 1) ve konma noktaları
	var g := IstSokak.G
	var x0: float = so.x0 + floorf((-2000.0 - so.x0) / g) * g + g * 0.5
	var z0: float = so.z0 + floorf((-260.0 - so.z0) / g) * g + g * 0.5
	var satir: Array = []
	for j in int(960.0 / g):
		var t := ""
		for i in int(1950.0 / g):
			t += "1" if so.cell(x0 + i * g, z0 + j * g) == 1 else "0"
		satir.append(t)
	var konma: Array = []
	for q: Array in IstSehir.active.perch_marks():
		konma.append([snappedf(q[1].x, 0.01), snappedf(q[1].z, 0.01)])
	for q: String in IstSehir.active.quest2:
		var qp: Vector3 = IstSehir.active.quest2[q]["p"]
		konma.append([snappedf(qp.x, 0.01), snappedf(qp.z, 0.01)])
	FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify({"yol": y, "meydan": m, "avlu": a, "hucre": {"g": g, "x0": x0, "z0": z0, "satir": satir}, "konma": konma}))
	print("YOL sokak=%d meydan=%d avlu=%d" % [y.size(), m.size(), a.size()])
	get_tree().quit()

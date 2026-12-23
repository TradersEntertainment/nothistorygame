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
	FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify({"yol": y, "meydan": m, "avlu": a}))
	print("YOL sokak=%d meydan=%d avlu=%d" % [y.size(), m.size(), a.size()])
	get_tree().quit()

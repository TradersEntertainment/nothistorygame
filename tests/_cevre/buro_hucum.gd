extends Node3D
## Hücum ordusunun yerleşim denemesi (assault.gd): topta ve setteki asker, iç içe asker, askerin içinden geçen koşan ve
## merdiven takımı, hendekte doğan koşan, bloktaki siper, zafer sonrası kalan ışık. Görüntüsüz: bassiz.sh ile
const AYAR := {
	"0": [Rect2(-40, -10, 80, 46.6), 30.0, 1.0, false], "26": [Rect2(-40, -10, 80, 46.6), 30.0, 1.5, false],
	"26o": [Rect2(-32, 47.0, 64, 41.6), 0.0, 1.4, false], "32o": [Rect2(-40, 47.0, 80, 72.6), 0.0, 1.0, true]}


func _ready() -> void:
	for b: String in AYAR:
		var ay: Array = AYAR[b]
		var sur := SurSet.sec("0")
		var a := Assault.new()
		a.sur = sur
		a.keep = ay[0]
		a.live_span = ay[1]
		a.intensity = ay[2]
		add_child(a)
		if ay[3]:
			a.build_calm()
		else:
			await a.build()
		var oz: float = a._oz()
		var pts: Array = a._army_pts
		var top := 0
		for p: Vector3 in pts:
			if a._topta(p):
				top += 1
		var ic := 0
		for i in pts.size():
			for j in range(i + 1, pts.size()):
				if Vector2(pts[i].x - pts[j].x, pts[i].z - pts[j].z).length() < 0.75:
					ic += 1
		var hen := 0
		var kes := 0
		var yak := 9.0
		for r: Array in a._run:
			if (r[0] as Vector3).z < sur.hendek_z1():
				hen += 1
			var en := 9.0
			for k in 160:
				var q: Vector3 = a._run_pos(r, k / 159.0)
				if q.z - oz > 36.0:
					for p: Vector3 in pts:
						en = minf(en, Vector2(p.x - q.x, p.z + oz - q.z).length())
			yak = minf(yak, en)
			if en < 0.4:
				kes += 1
		var tk := 9.0
		for tm: Dictionary in a._teams:
			for k in 60:
				var q: Vector3 = (tm["from"] as Vector3).lerp(tm["to"], k / 59.0)
				for p: Vector3 in pts:
					tk = minf(tk, Vector2(p.x - q.x, p.z - q.z).length())
		var sip := 0
		var sips := 0
		var ko := 0
		for n in a._ova.get_children():
			if String(n.name).begins_with("Ahsap_Pavez"):
				var mm := (n as MultiMeshInstance3D).multimesh
				for i in mm.instance_count:
					var o := mm.get_instance_transform(i).origin
					sips += 1
					for p: Vector3 in pts:
						if Vector2(p.x - o.x, p.z - o.z).length() < 0.75:
							sip += 1
							break
		if a._kati_b:
			ko = a._kati_b.get_child_count()
		print("HUCUM %s asker=%d blok=%d topta=%d icice=%d | kosan=%d hendekte=%d kesen=%d enyakin=%.2f | takim=%d enyakin=%.2f | siper=%d icinde=%d kutu=%d sancak=%d" % [
			b, pts.size(), a._bloklar.size(), top, ic, a._run.size(), hen, kes, yak, a._teams.size(), tk, sips, sip, ko, a._sancak_yer.size()])
		for k in 30:
			a._process(0.4)
		a.victory()
		var acik := 0
		for n in a._gece_ordu + a._gece_kosan:
			if n.visible:
				acik += 1
		print("   zafer: acik isik=%d/%d ucan=%d ucusan=%d" % [acik, a._gece_ordu.size() + a._gece_kosan.size(), a._ucan.size(), a._flying.size()])
		for n in a.find_children("YanikYigin*", "", true, false):
			var g: Vector3 = (n as Node3D).global_position
			print("   yigin %s zemin=%.2f" % [g.snapped(Vector3.ONE * 0.1), sur.zemin_y(g.x, g.z)])
		a.queue_free()
		await get_tree().process_frame
	get_tree().quit()

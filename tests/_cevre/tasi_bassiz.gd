extends "res://tests/_cevre/k15_akis.gd"
## iki_kisi_tasi.gd ekransız sınama: taşıyanların ayağı yerde mi, yakın elleri sırıkta mı, indirince eski yerlerine dönüyorlar mı
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/tasi_bassiz.tscn
const Tasi := preload("res://scripts/level/iki_kisi_tasi.gd")
const Ik := preload("res://scripts/level/el_ik.gd")
const Canli := preload("res://scripts/kum/varlik_canli.gd")

var tk: Node3D
var kis: Array = []


func _kos() -> void:
	ch = _bos_sahne()
	pl = ch.player
	await get_tree().create_timer(1.0).timeout
	pl.frozen = true
	var yuk := Node3D.new()
	ch.add_child(yuk)
	yuk.position = Vector3(0, 0, -4.0)
	var ust := Canli.kisi_yap(yuk, "napolyon", 1769)
	ust.position = Vector3(0, 0.45, 0.02)
	for i in 2:
		var p := Canli.kisi_yap(ch, ["fr_topcu", "fr_topcu2"][i], 300 + i * 17)
		p.position = Vector3(3.0 - 7.0 * i, 0, -3.0 - 2.5 * i)
		p.rotation.y = 0.8
		kis.append(p)
	await get_tree().create_timer(2.0).timeout
	pl.face(yuk.global_position + Vector3(0, 0.8, 0))
	tk = Tasi.kur(yuk, kis)
	await tk.kaldir()
	await get_tree().create_timer(0.5).timeout
	_yaz("kalkis", yuk)
	var t := 0.0
	var sonraki := 0.4
	while t < 3.0:
		var d := get_process_delta_time()
		t += d
		yuk.position = Vector3(0, 0.26, -4.0 - t * 1.15)
		yuk.rotation.y = lerp_angle(yuk.rotation.y, PI, d * 3.0)
		tk.bas(0.26)
		await get_tree().process_frame
		if t > sonraki:
			sonraki += 0.8
			_yaz("%.1f" % t, yuk)
	for i in 2:
		_bak("ayak yerde", absf(kis[i].global_position.y) < 0.03, "%.2f" % kis[i].global_position.y)
		_bak("el sirikta", _el(i) < 0.12, "%.0f mm" % (_el(i) * 1000.0))
	yuk.position.y = 0.0
	tk.indir()
	await get_tree().create_timer(0.8).timeout
	_bak("indirince birakir", kis[0].get_parent() == ch and kis[0]._uzan_w == 0.0)
	_son()


## Yakın elin bileği ile sırık arasındaki uzaklık (m; avuç payı 9 cm düşülür)
func _el(i: int) -> float:
	var k := Ik.kol(kis[i].get_node_or_null("GDeri"), "l" if kis[i]._uzan_sol else "r")
	if k.is_empty():
		return 9.0
	var s: Skeleton3D = k["skel"]
	var el: Vector3 = tk._s.global_transform.affine_inverse() * (s.global_transform * s.get_bone_global_pose(k["kem"][2]).origin)
	return maxf(Vector2(el.y, el.z).length() - 0.09, 0.0)


func _yaz(ad: String, yuk: Node3D) -> void:
	for i in 2:
		var gd: Node = kis[i].get_node_or_null("GDeri")
		print("K15 TASI %s %d y=%.2f yerel=%s w=%.2f sol=%s el=%.0f mm sirik=%.2f bilek=%s etkinlik=%s seyrek=%s" % [ad, i, kis[i].global_position.y, kis[i].position.snappedf(0.01), kis[i]._uzan_w, kis[i]._uzan_sol,
			_el(i) * 1000.0, tk._s.global_position.y, _bilek(i).snappedf(0.01), kis[i].rig.activity, gd.get("_seyrek") if gd else "yok"])


func _bilek(i: int) -> Vector3:
	var k := Ik.kol(kis[i].get_node_or_null("GDeri"), "l" if kis[i]._uzan_sol else "r")
	return Vector3.INF if k.is_empty() else kis[i].to_local((k["skel"] as Skeleton3D).global_transform * (k["skel"] as Skeleton3D).get_bone_global_pose(k["kem"][2]).origin)

extends Node
## SUR İÇİ KARGAŞASINA (level/siege_chaos.gd) oyuncunun gözünden bakar ve sayar: kaç kişi koşuyor, kaçı 3 sn'den uzun kıpırdamıyor.
##   ET=surici_26 bash C:/oyun/arac/kapak.sh 26 --adet=0 --bekle=2 --kodbekle=200 '--kod=load("res://tests/_cevre/sur_ici_bak.gd").new().basla(ch, pl, {"yer": [[14, 8, 90]], "onek": "sc26"})'
## yer: [[x, z, bakış (derece, 90 = doğu)], ...]; her yerde `kare` kare, `ara` sn arayla
var _o := {}


func basla(ch: Node, pl: Node3D, o := {}) -> void:
	_o = o
	process_mode = Node.PROCESS_MODE_ALWAYS
	ch.get_tree().root.add_child(self)
	var c: SiegeChaos = null
	for i in 600:
		var l := ch.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is SiegeChaos and n.built)
		if not l.is_empty():
			c = l[0]
			break
		await get_tree().create_timer(0.1).timeout
	if c == null or c.agi == null:
		print("SURICI yok")
		get_tree().quit()
		return
	c.set_active(true)
	print("SURICI durak=%d yol=%d kosan=%d" % [c._durak.size(), c._segs.size(), c._run.size()])
	_say(c, float(o.get("sn", 45.0)))
	await get_tree().create_timer(float(o.get("bekle", 8.0))).timeout
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/savas30/surici")
	for yi in (o.get("yer", []) as Array).size():
		var y: Array = o["yer"][yi]
		pl.global_position = Vector3(y[0], 0.2, y[1])
		if pl.has_method("face"):
			pl.face(Vector3(y[0], 0, y[1]) + Vector3(sin(deg_to_rad(y[2])), 0, cos(deg_to_rad(y[2]))) * 12.0 + Vector3(0, 1.3, 0))
		await get_tree().create_timer(1.0).timeout
		for k in int(o.get("kare", 4)):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/savas30/surici/%s_%d_%d.jpg" % [o.get("onek", "sc"), yi, k], 0.9)
			await get_tree().create_timer(float(o.get("ara", 0.5))).timeout


func _say(c: SiegeChaos, sn: float) -> void:
	var son: Array = []
	var dur: Array[float] = []
	for i in c._run.size():
		son.append(c.agi.yer(i))
		dur.append(0.0)
	var t := 0.0
	var kos := 0.0
	var bak := 0
	var kilit := 0
	var dagil := {}
	while t < sn:
		await get_tree().create_timer(0.5, false).timeout
		t += 0.5
		bak += 1
		for i in c._run.size():
			var r = c._run[i]
			var p: Vector3 = c.agi.yer(i)
			if not r.gorunur or r.gitti or r.yat or r.bekle > 0.0:      # soluklanan beklesin: sayılmaz
				dur[i] = 0.0
				son[i] = p
				continue
			if p.distance_to(son[i]) > 0.35:
				kos += 1.0
				dur[i] = 0.0
				son[i] = p
			else:
				dur[i] += 0.5
				if is_equal_approx(dur[i], 3.0):
					kilit += 1
					_neden(c, i, p)
			if bak % 10 == 0:
				var k := floori(p.x / 10.0) * 10
				dagil[k] = int(dagil.get(k, 0)) + 1
	print("SURICI neden %s" % [_ned])
	print("SURICI %.0f sn: ayni anda kosan %.1f / %d, 3 sn kilitlenen %d, x dagilimi %s" % [sn, kos / maxi(bak, 1), c._run.size(), kilit, dagil])
	get_tree().quit()


var _ned := {}

## Kilitlenenin önünde ne var: hedefi (istenen yer) girilmez mi, 1 m içinde kaç koşan, kaç duran insan
func _neden(c: SiegeChaos, i: int, p: Vector3) -> void:
	var r = c._run[i]
	var a = c.agi
	var h: Vector3 = r.yer
	var u := Vector2(h.x - p.x, h.z - p.z).length()
	var kosan := 0
	var insan := 0
	for j in a._px.size():
		if j == i or absf(a._px[j] - p.x) > 1.0 or absf(a._pz[j] - p.z) > 1.0:
			continue
		if j < a._n:
			kosan += 1
		else:
			insan += 1
	var orta := 0      # hedefe giden doğruda girilmez kare
	for k in 9:
		var q := p.lerp(h, k / 8.0)
		if c._yasak(q.x, q.z):
			orta += 1
	var ad := ("uzak" if u > 3.4 else "orta" if u > 1.4 else "yakin") + (" duvar" if orta > 0 else "") + (" kosan" if kosan > 0 else "") + (" insan" if insan > 0 else "")
	_ned[ad] = int(_ned.get(ad, 0)) + 1
	if _ned[ad] <= 4:
		print("SURICI kilit no %d %s hedef %.1f m serbest %.2f kosan %d insan %d duvar %d tikali %.1f hiz %.1f v %.1f hal %d basamak %d seg_t %.2f" % [i, p, u, a.serbest(i), kosan, insan, orta, r.tikali, r.hiz,
			a._kisi[i].v, a._kisi[i].hal, a._kisi[i].basamak, r.t])

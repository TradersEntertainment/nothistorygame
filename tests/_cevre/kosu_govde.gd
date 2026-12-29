extends Node3D
## KOŞAN GÖVDE sınaması (npc/kosu_agi.gd, görüntüsüz): karşılıklı akın, ayakta duran kişiler, yolda duran oyuncu, geri dönüş; hepsi sayıyla.
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kosu_govde.tscn [--n=200]      satırlar GOVDE …; sonuç GOVDE PASS/FAIL
const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
const TARIF := [
	{"side": "O", "hat": "bork", "coat": Color("8a3a2e"), "arm": "sword_shield"}, {"side": "O", "hat": "turban", "coat": Color("6a5a48"), "arm": "spear"},
	{"side": "O", "hat": "helmet", "coat": Color("3e4c68"), "arm": "spear"}]
var _hata := 0


func _ready() -> void:
	await get_tree().process_frame
	var c := Camera3D.new()
	add_child(c)
	c.position = Vector3(3.0, 1.6, 2.0)      # oyuncunun gözü: yakındakiler 0,1 sn, uzaktakiler 0,2 sn adımla
	var n := 200
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = int(a.substr(4))
	await _akin("karsilikli", n, true)
	await _akin("ayni yon", n, false)
	await _akin("duz gecenler", 60, true, 8)
	await _akin("duran kalabalikta duz gecen", 60, true, 8, 0.0)
	print("GOVDE ", "PASS" if _hata == 0 else "FAIL %d" % _hata)
	get_tree().quit()


## gecen: 4,5 m/sn ile düz gidip gelen, dibindeki koşanı bekleyen bu kadar kişi (BattleExtras gibi); koşanlar onların yolundan çekilmeli
func _akin(ad: String, n: int, karsi: bool, gecen := 0, hiz := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var agi = KosuAgi.new()
	add_child(agi)
	var duran: Array[Node3D] = []
	for i in 12:
		var d := Node3D.new()
		d.add_to_group("persons")
		add_child(d)
		d.global_position = Vector3(rng.randf_range(-18, 18), 0, rng.randf_range(-20, 20))
		duran.append(d)
	var gz: Array[Node3D] = []
	for i in gecen:
		var d := Node3D.new()
		d.add_to_group("persons")
		add_child(d)
		d.global_position = Vector3(rng.randf_range(-18, 18), 0, -21.0 + 6.0 * i)
		d.set_meta("yon", 1.0 if i % 2 == 0 else -1.0)
		gz.append(d)
	var gec_ic := {}
	var gec_say := {}
	var oy := Node3D.new()
	oy.add_to_group("player")
	add_child(oy)
	oy.global_position = Vector3(3.0, 0, 2.0)
	var yol: Array = []
	for i in n:
		agi.ekle(TARIF[i % TARIF.size()])
		var x := rng.randf_range(-20.0, 20.0)
		var ters := karsi and i % 2 == 0
		yol.append([x, -40.0 if not ters else 40.0, rng.randf_range(3.0, 4.9) * hiz, rng.randf_range(0.0, 80.0), ters, 1.0])
	agi.kur()
	agi.adimla = func(no: int, dt: float) -> void:
		var y: Array = yol[no]
		y[3] = float(y[3]) + dt * float(y[2]) * float(y[5]) * agi.serbest(no)
		if y[3] > 80.0:
			y[5] = -1.0
		elif y[3] < 0.0:
			y[5] = 1.0
		var s := (-1.0 if y[4] else 1.0)
		agi.koy(no, Vector3(y[0], 0, float(y[1]) + s * float(y[3])), 0.0 if s * float(y[5]) > 0.0 else PI, "kos" if float(y[5]) > 0.0 else "kac")
	agi.set_process(false)
	var dt := 1.0 / 30.0
	var ic := {}
	var gor := {}          # çiftin biri gözün önünde
	var yakin := {}
	var ters_ := 0
	var ornek := 0
	var oyn := INF
	var oyn_say := {}
	var kis := {}
	var kisg := 0          # gözün önünde
	var onceki := PackedVector3Array()
	onceki.resize(n)
	var ger := 0.0
	var us := 0
	for f in 30 * 24:
		for d in gz:
			var ad_ := Vector3(float(d.get_meta("yon")) * 4.5 * dt, 0, 0)
			if KosuAgi.itis(get_tree(), d.position + ad_, 0.55).dot(ad_) >= 0.0:      # BattleExtras gibi: koşanın dibine doğru adım atmaz
				d.position += ad_
			if absf(d.position.x) > 22.0:
				d.set_meta("yon", -signf(d.position.x))
		var t0 := Time.get_ticks_usec()
		agi._process(dt)
		us += Time.get_ticks_usec() - t0
		if f % 3 == 0:
			var ys := PackedVector3Array()
			for i in n:
				ys.append(agi.yer(i))
			if f > 90:
				for i in n:
					var k = agi._kisi[i]
					ger += k.ger
					ornek += 1
					var g := ys[i] - onceki[i]
					if Vector2(g.x, g.z).length() > 0.12:
						var yon: float = lerpf(k.d0, k.d1, 0.5)
						if k.get("kapali") != true and absf(wrapf(atan2(g.x, g.z) - yon, -PI, PI)) > 1.0:
							ters_ += 1
					for j in range(i + 1, n):
						var u := Vector2(ys[i].x - ys[j].x, ys[i].z - ys[j].z).length()
						if u < 0.4:
							if k.get("kapali") != true or agi._kisi[j].get("kapali") != true:
								gor["%d-%d" % [i, j]] = true
							ic["%d-%d" % [i, j]] = minf(u, ic.get("%d-%d" % [i, j], 9.0))
						if u < 0.55:
							yakin["%d-%d" % [i, j]] = true
					for d in duran.size():
						if Vector2(ys[i].x - duran[d].position.x, ys[i].z - duran[d].position.z).length() < 0.4:
							kis["%d-%d" % [i, d]] = true
							kisg += int(k.get("kapali") != true)
					for d in gz.size():
						var ug := Vector2(ys[i].x - gz[d].position.x, ys[i].z - gz[d].position.z).length()
						if ug < 1.2:
							gec_say["%d-%d-%d" % [i, d, f / 60]] = true
						if ug < 0.4:
							gec_ic["%d-%d-%d" % [i, d, f / 60]] = true
					var uo := Vector2(ys[i].x - oy.position.x, ys[i].z - oy.position.z).length()
					oyn = minf(oyn, uo)
					if uo < 0.6:
						oyn_say[i] = true
			onceki = ys
		if f % 60 == 0:
			await get_tree().process_frame
	print("GOVDE %s n=%d: 0,4 m'den yakın çift %d (gözün önünde %d), 0,55'ten yakın %d, kişinin içinden %d, oyuncuya en yakın %.2f (0,6'dan yakın %d), gözün önünde gidişine ters %d/%d, ortalama geride kalma %.2f m, işlemci %.3f ms/kare" % [
		ad, n, ic.size(), gor.size(), yakin.size(), kis.size(), oyn, oyn_say.size(), ters_, ornek, ger / ornek, us / 1000.0 / (30 * 24)])
	if gecen > 0:
		print("GOVDE düz koşanın yakınından geçen %d, içinden geçen %d" % [gec_say.size(), gec_ic.size()])
		if gec_ic.size() * 25 > gec_say.size():
			_hata += 1
		for d in gz:
			d.free()
	if gor.size() > 6 or ic.size() > 45 or kisg > 0 or kis.size() > 3 or oyn < 0.5:
		_hata += 1
	agi.queue_free()
	oy.free()
	for d in duran:
		d.free()

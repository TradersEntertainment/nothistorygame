extends RefCounted
## OMUZDAKİ UZUN YÜK (kalas, merdiven, sırık): oyuncunun iki eli yükün kendine yakın kenarında durur. Yer yükün o karedeki gerçek
## yerinden okunur: omza kalkarken de, geriden dönerken de eller yükten ayrılmaz; yük uzaktayken (daha yerde) eller uzanmaz.
## Kurulum: her karede  OmuzYuku.tut(player, yuk, dt)  (yükün boyu kendi z ekseninde); bitince OmuzYuku.birak(player)
## Ayarlar (dördüncü değer, hepsi isteğe bağlı): on ([sol, sağ] elin gözden öne uzaklığı), kenar (yarı en), alt, uzan (kol yetişir), aci, ara (iki el arası),
##   kutu (ellerin gidebildiği yer, gözden; Player elleri buraya sıkıştırır)

const AYAR := {"on": [0.95, 0.62], "ara": 0.27, "kenar": 0.17, "alt": 0.06, "uzan": 0.62, "aci": 0.9,
	"kutu": AABB(Vector3(-0.49, -0.46, -0.79), Vector3(0.98, 0.55, 0.53))}
const EL_HIZ := 14.0           # Player._hold_both_tick'in el yumuşatması


static func tut(p: Player, yuk: Node3D, dt: float, degis := {}) -> bool:
	var a := AYAR.merged(degis, true)
	var c := p.camera
	var d := yuk.global_basis.z.normalized()
	var bak := -c.global_basis.z
	if bak.dot(d) < 0.0:
		d = -d
	var kok := yuk.global_position + d * (c.global_position - yuk.global_position).dot(d)      # yükün gözün hizasındaki yeri
	var sag := d.cross(Vector3.UP).normalized()
	var yan := 1.0 if (kok - c.global_position).dot(sag) >= 0.0 else -1.0
	var ic := kok - sag * yan * float(a["kenar"]) - Vector3(0, float(a["alt"]), 0)
	if Vector3(bak.x, 0, bak.z).normalized().dot(d) < float(a["aci"]) or (ic - c.global_position).length() > float(a["uzan"]):
		birak(p)
		return false
	var sl := _yetis(c, ic, d, float(a["on"][0]), a["kutu"])
	var sr := _yetis(c, ic + sag * yan * 0.05, d, minf(float(a["on"][1]), sl - float(a["ara"])), a["kutu"])
	if sl == INF or sr == INF:
		birak(p)
		return false
	var l := c.to_local(ic + d * sl)
	var r := c.to_local(ic + d * sr + sag * yan * 0.05)
	# El yumuşatması geriden gelir: hedef, yükün kameraya göre hızı kadar öne alınır (dönerken eller boşta kalıyordu)
	var once: Vector3 = p.get_meta("omuz_yuku", Vector3.INF)
	var ek := ((l - once) / (dt * EL_HIZ)).limit_length(0.18) if once != Vector3.INF and dt > 0.0 else Vector3.ZERO
	p.set_meta("omuz_yuku", l)
	var e := c.global_basis.inverse() * d
	p.iki_tut(l + ek, e, r + ek, e)
	return true


## Elin yük boyunca tutabileceği en uzak yer: yana bakınca el yük üstünde geri kayar. (Eller kutuya sıkışıyor, oyuncu
## dönünce eller yükten ayrılıp ekranın ortasında boş duruyordu.) INF: yük elin erişemeyeceği yanda
static func _yetis(c: Camera3D, ic: Vector3, d: Vector3, s: float, kutu: AABB) -> float:
	var ilk := s
	while s > 0.2:
		var q := c.to_local(ic + d * s)
		if q.x > kutu.position.x and q.x < kutu.end.x and q.z < kutu.end.z:
			return s
		s -= 0.04
	return ilk if ilk <= 0.2 else INF


static func birak(p: Player) -> void:
	if p.has_meta("omuz_yuku"):
		p.remove_meta("omuz_yuku")
		p.release_both()

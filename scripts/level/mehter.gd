extends RefCounted
## Ordugâhta çalan mehter takımı (Bölüm 30/30o'nun gece ovası): göğsünde kayışla asılı davuluyla dört davulcu (DrumBeat: tokmak
## ve çubuk deriye iner), ortada iki zurnacı, çevrelerinde onları dinleyen erler. Eskiden dört davul yerden 35 cm yukarıda
## kendi kendine duruyordu, çalan yoktu.

const KAFTAN := [Color("8a2b22"), Color("2f3f6a"), Color("3a5a3a"), Color("a07a48"), Color("7a2a24"), Color("2e4a7a")]


## orta: halkanın ortası; zemin: Callable(x, z) → y (ebeveynin yereli)
static func halka(parent: Node3D, orta: Vector3, zemin: Callable) -> Node3D:
	var k := Node3D.new()
	k.name = "Mehter"
	parent.add_child(k)
	for i in 6:
		var davul := i < 4
		var a := (TAU * i / 4.0 + 0.4) if davul else (TAU * (i - 4) / 2.0 + 1.25)
		var p := orta + (Vector3(cos(a) * 2.2, 0, sin(a) * 1.7) if davul else Vector3(cos(a) * 0.75, 0, sin(a) * 0.7))
		p.y = zemin.call(p.x, p.z)
		var c := Person.new({"coat": KAFTAN[i], "pants": Color("3a2a22"), "hat": "turban", "mustache": true, "beard": i % 2 == 0, "n": 760 + i})
		c.set_meta("no_talk", true)
		c.set_meta("gderi_tip", "osm_sarikli_er")
		c.position = p
		k.add_child(c)
		var bak := orta - p if davul else p - orta      # davulcular içe, zurnacılar sırt sırta dışa bakar
		c.rotation.y = atan2(bak.x, bak.z)
		if davul:
			DrumBeat.attach(c, Color("8a5a2a"))
		else:
			zurna(c)
		c.add_child(SeaBattle.EkranUykusu.new())
	# Çevrede dinleyen erler
	var items: Array = []
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var p := orta + Vector3(cos(a) * 4.4, 0, sin(a) * 3.6)
		p.y = zemin.call(p.x, p.z)
		items.append([Transform3D(Basis(Vector3.UP, atan2(-cos(a), -sin(a))), p), {"side": "O", "coat": KAFTAN[(i * 5) % 6], "hat": ["bork", "turban", "bork"][i % 3],
			"arm": "spear" if i % 3 != 1 else "", "pose": "" if i % 3 != 1 else "sohbet_dinle"}])
	Crowd.place(k, items, true, true, null, "saf")      # herkes çalana bakar
	return k


## Zurna: kamış dudakta, boru öne aşağı, iki el üstünde (Rig "nefesli"). chapter13'teki düğün zurnasının aynısı.
static func zurna(c: Person) -> void:
	c.set_activity("nefesli")
	c.set_meta("el_hedef", [Vector3(0.03, 1.455, 0.25), Vector3(-0.03, 1.4, 0.35)])
	var n := Node3D.new()
	n.name = "Nefesli"
	c.add_child(n)
	n.position = Vector3(0, 1.545, 0.135)
	n.rotation_degrees = Vector3(118, 0, 0)      # yerel +Y borunun ucuna doğru
	Props.cyl(n, 0.004, 0.05, Vector3(0, 0.025, 0), Color("d8c69a"), Vector3.ZERO, 8, 0.007)
	Props.cyl(n, 0.016, 0.006, Vector3(0, 0.052, 0), Color("c9a24a"), Vector3.ZERO, 14)
	Props.cyl(n, 0.011, 0.3, Vector3(0, 0.2, 0), Color("6a3a1a"), Vector3.ZERO, 14, 0.015)
	Props.cyl(n, 0.015, 0.11, Vector3(0, 0.4, 0), Color("6a3a1a"), Vector3.ZERO, 16, 0.05)
	Props.cyl(n, 0.051, 0.008, Vector3(0, 0.456, 0), Color("c9a24a"), Vector3.ZERO, 16)
	for i in 6:
		Props.cyl(n, 0.004, 0.003, Vector3(0, 0.1 + i * 0.034, -0.0135), Color("1a0f08"), Vector3(90, 0, 0), 8)
	Props.strip_outlines(n)

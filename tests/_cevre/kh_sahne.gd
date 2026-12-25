extends Node3D
## Kişiler ve hayvanlar: bölümün kendi ışığında ve zemininde kare için küçük sahne (kapak_aday --kod ile kurulur).
## load("res://tests/_cevre/kh_sahne.gd").kur(ch, yer, "at,olta,siluet")
const Govde := preload("res://scripts/world/ist/hayat_yakin_govde.gd")
var atlar: Array = []
var zem: Callable
var r := 9.0
var _t := 0.0


static func kur(ch: Node, yer: Vector3, ne: String, zemin := Callable()) -> Node3D:
	var n = load("res://tests/_cevre/kh_sahne.gd").new()
	n.name = "KH"
	n.zem = zemin
	ch.add_child(n)
	n.global_position = yer
	n._yap(ne)
	return n


func _y(p: Vector3) -> Vector3:
	return zem.call(p) if zem.is_valid() else p


func _yap(ne: String) -> void:
	if "at" in ne.split(","):
		for k in 3:
			var h := Horse.new(Color("6a4a3a") if k != 1 else Color("f2efe8"), Color("2a4a6a"), "at_sultan" if k == 1 else "at")
			add_child(h)
			var p := Person.new({"coat": Color("2a4a6a"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("c89070")})
			p.set_meta("no_talk", true)
			h.mount(p)
			atlar.append([h, [3.9, 5.8, 8.6][k], k * TAU / 3.0])
	if "olta" in ne.split(","):
		for k in 2:
			var pr: Person = Govde.body("fisher", k, false)
			add_child(pr)
			Govde.dress(pr, "fisher", k, false)
			pr.global_position = _y(global_position + Vector3(-1.0 + k * 3.0, 0, 4.5 if "durus" in ne.split(",") else 0.0))
			pr.set_activity("bagdas_olta")
	if "durus" in ne.split(","):
		var L := ["bagdas", "bagdas_ye", "diz_ustu", "comel", "tek_diz", "sirt_dayali", "otur_kutuk", "otur_sandik", "otur_eyer", "tas_kir", "ates_ufle", "yan_uzan"]
		for k in L.size():
			var pr: Person = Govde.body(["man", "worker", "beggar"][k % 3], k, false)
			add_child(pr)
			pr.global_position = _y(global_position + Vector3((k % 6) * 1.7 - 4.25, 0, (k / 6) * 3.0 - 1.5))
			pr.set_activity(L[k])
	if "fes" in ne.split(","):      # solda fesli Hüseyin, sağda fesi çıkarmış hâli
		for k in 2:
			var q := Soldier.new(Color("2f5fa8"), "stand", "fez")
			q.set_meta("spk", "SPK_HUSEYIN")
			add_child(q)
			q.global_position = _y(global_position + Vector3(k * 0.9, 0, -5.5))
			if k == 1:
				q.take_off_hat()
	if "siluet" in ne.split(","):
		var it: Array = []
		for k in 6:
			it.append([Transform3D(Basis.IDENTITY, to_local(_y(global_position + Vector3(k * 1.3 - 3.0, 0, -4.0)))), {"side": "O", "arm": ["spear", "", "", "", "spear", ""][k],
				"hat": "bork" if k < 3 else "turban", "pose": ["", "", "sit_ground", "", "", ""][k], "coat": Color("8a6a4a")}])
		Crowd.place(self, it, true, false)


## Bölüm 6: yakalanan keçi yürütülür, tavuk ile kedi oyuncunun (kameranın) peşinden gelir
static func kume6(ch: Node, pl: Node3D) -> void:
	var g: Goat = ch.day.goat
	g.caught = true
	g.goturulen = true
	var n = kur(ch, g.global_position, "")
	var tw := g.create_tween()
	g.rotation.y = PI * 0.5
	tw.tween_property(g, "position:x", g.position.x + 26.0, 20.0)
	g.name = "KECI"
	for k in 2:
		var h: Node3D = Chicken.new() if k == 0 else Cat.new()
		ch.add_child(h)
		h.global_position = pl.global_position + Vector3(k * 1.0 - 0.5, 0, 2.0)
		if k == 0:
			(h as Chicken).follow = pl
		else:
			h.set("_state", "following")
	n.name = "KH"


func _process(delta: float) -> void:
	_t += delta
	for e: Array in atlar:
		var h: Horse = e[0]
		e[2] += float(e[1]) * delta / r
		var a: float = e[2]
		h.speed = e[1]
		h.global_position = _y(global_position + Vector3(cos(a), 0, sin(a)) * r)
		h.global_rotation.y = -a

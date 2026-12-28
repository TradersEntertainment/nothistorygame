extends Node3D
## Koşan kalabalığın (npc/kosu_agi.gd) kendi bedeli: n kişi düz koşar, kare başına işlemci süresi yazılır.
##   --n=300 --kare=900 --parca=res://scripts/npc/kosu_agi.gd (başka bir kopyayla kıyas için)
const TARIF := [
	{"side": "O", "hat": "bork", "coat": Color("8a3a2e"), "arm": "sword_shield"}, {"side": "O", "hat": "turban", "coat": Color("6a5a48"), "arm": "spear"},
	{"side": "O", "hat": "azap", "coat": Color("3e4c68"), "arm": "spear"}, {"side": "O", "hat": "turban", "coat": Color("8a6a4a"), "arm": "torch"},
	{"side": "O", "hat": "bork", "coat": Color("8a3a2e"), "arm": "spear"}, {"side": "O", "hat": "helmet", "coat": Color("3e4c68"), "arm": "spear_shield"}]


func _ready() -> void:
	var ar := {}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			ar[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var n := int(ar.get("n", "300"))
	var kare := int(ar.get("kare", "900"))
	var c := Camera3D.new()
	add_child(c)
	c.position = Vector3(0, 6, 0)
	var l: Array = []      # parça başına [ad, agi, sayaç, dilim ortalamaları (ms/kare)]
	for y: String in String(ar.get("parca", "res://scripts/npc/kosu_agi.gd")).split(","):
		l.append(_kur(y, n))
	# Makine doluyken sayı oynar: parçalar 60 karelik dilimlerle dönüşümlü koşar, en iyi ve ortanca dilim yazılır
	for d in kare / 60:
		for x: Array in l:
			var t := Time.get_ticks_usec()
			for i in 60:
				x[1]._process(1.0 / 30.0)
			x[3].append((Time.get_ticks_usec() - t) / 60000.0)
			await get_tree().process_frame
	for x: Array in l:
		x[3].sort()
		print("KOSUHIZ %s n=%d: en iyi dilim %.3f ms/kare, ortanca %.3f; saniyede %.0f kisi-adimi" % [x[0], n, x[3][0], x[3][x[3].size() / 2], x[2][0] / (kare / 30.0)])
	get_tree().quit()


func _kur(y: String, n: int) -> Array:
	var agi = load(y).new()
	agi.alev = 1.5
	add_child(agi)
	for i in n:
		agi.ekle(TARIF[i % TARIF.size()])
	agi.kur()
	agi.set_process(false)
	var yer := PackedVector3Array()
	for i in n:
		yer.append(Vector3(fposmod(i * 7.31, 80.0) - 40.0, 0.0, 8.0 + fposmod(i * 3.77, 90.0)))
	var say := [0]
	agi.adimla = func(no: int, dt: float) -> void:
		var p := yer[no]
		p.z += 4.0 * dt if no % 3 else -4.2 * dt
		if absf(p.z - 50.0) > 48.0:
			p.z = 50.0 - signf(p.z - 50.0) * 47.0
			agi.isinla(no, p, 0.0)
		yer[no] = p
		agi.koy(no, p, 0.0 if no % 3 else PI, "kos" if no % 3 else "kac")
		say[0] += 1
	return [y.get_file(), agi, say, []]

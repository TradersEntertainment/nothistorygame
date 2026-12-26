extends Node
## KOVALAYANLAR: bir takım oyuncunun peşinden koşar; biri ardından gelir, ötekiler önünü keser. Yaklaşan atılır: yana kaçan kurtulur,
## atılıp kaçıran soluklanır. Yakalayınca `yakaladi(kisi)` yayar ve durur. Kendini her karede sürer, bölümden değişken istemez.
##   var k: Node = (load("res://scripts/npc/kovalayan.gd") as GDScript).call("kur", self, [er1, er2], {"kes": havuz_yeri})
##   k.yakinlik (0..1: çubuk için) · k.dur() · ayarlar AYAR tablosunda

signal yakaladi(kisi: Node3D)

const AYAR := {
	"kes": Vector3.INF,        # oyuncunun kaçtığı yer: önünü kesen onunla burası arasına koşar (boş: hepsi arkadan)
	"hiz": 3.9, "kesen_hiz": 4.2,      # m/sn (oyuncu yürürken 3,2, koşarken 5,2)
	"atil": 1.9, "atil_hiz": 6.0, "atil_sn": 0.3, "soluk": 0.9,
	"tut": 0.85,               # bu kadar yaklaşan yakalar
	"gor": 8.0,                # yakinlik bu uzaklıkta sıfırdır
	"basla": 0.0,              # ilki bu kadar sonra fırlar (oyuncu nereye kaçacağını görsün)
	"arali": 0.5,              # her biri öncekinden bu kadar sonra fırlar
	"zemin": Callable(),       # (x, z) -> y; boş: yüksekliği değişmez
}

var ayar := {}
var yakinlik := 0.0
var _k: Array = []             # [{kisi, atil, soluk, yon}]
var _p: Player


static func kur(host: Node, kisiler: Array, p_ayar := {}) -> Node:
	var n: Node = (load("res://scripts/npc/kovalayan.gd") as GDScript).new()
	n.set("ayar", (AYAR as Dictionary).merged(p_ayar, true))
	for i in kisiler.size():
		(n.get("_k") as Array).append({"kisi": kisiler[i], "atil": 0.0, "soluk": float(n.get("ayar")["basla"]) + float(n.get("ayar")["arali"]) * i, "yon": Vector3.ZERO})
	n.name = "Kovalayan"
	host.add_child(n)
	return n


func dur() -> void:
	set_process(false)
	queue_free()


func _process(dt: float) -> void:
	if not is_instance_valid(_p):
		_p = get_tree().get_first_node_in_group("player") as Player
		return
	var o := _p.global_position
	var en := INF
	var tutan: Node3D = null
	for i in _k.size():
		var e: Dictionary = _k[i]
		if not is_instance_valid(e["kisi"]):
			continue
		var g: Node3D = e["kisi"]
		var v := (o - g.global_position) * Vector3(1, 0, 1)
		var uz := v.length()
		if uz < en:
			en = uz
			tutan = g
		if e["atil"] > 0.0:
			e["atil"] -= dt
			_git(g, (e["yon"] as Vector3) * float(ayar["atil_hiz"]) * dt)
			if e["atil"] <= 0.0:
				e["soluk"] = ayar["soluk"]
		elif e["soluk"] > 0.0:
			e["soluk"] -= dt
		elif uz < float(ayar["atil"]):
			e["atil"] = ayar["atil_sn"]
			e["yon"] = v.normalized()
			Audio.sfx_at("cloth", g, -4.0, 0.8)
		else:
			var kes: Vector3 = ayar["kes"]
			var hedef := v
			if i > 0 and kes != Vector3.INF:
				hedef += ((kes - o) * Vector3(1, 0, 1)).normalized() * minf(3.0, uz * 0.6)
			_git(g, hedef.normalized() * minf(hedef.length(), float(ayar["hiz"] if i == 0 else ayar["kesen_hiz"]) * dt))
			if g.has_method("face_toward"):
				g.call("face_toward", g.global_position + hedef)
		for j in i:      # iç içe koşmazlar
			var b: Variant = _k[j]["kisi"]
			if is_instance_valid(b):
				var ara := (g.global_position - (b as Node3D).global_position) * Vector3(1, 0, 1)
				if ara.length() < 0.9 and ara.length() > 0.01:
					_git(g, ara.normalized() * minf(0.9 - ara.length(), 2.0 * dt))
	yakinlik = clampf(1.0 - en / float(ayar["gor"]), 0.0, 1.0)
	if en < float(ayar["tut"]):
		set_process(false)
		yakaladi.emit(tutan)


func _git(g: Node3D, adim: Vector3) -> void:
	var q := g.global_position + adim
	var z: Callable = ayar["zemin"]
	if z.is_valid():
		q.y = z.call(q.x, q.z)
	g.global_position = q

extends Node
## G35 ek 1: yamalı ağızda m/b/p kapanışının GERÇEK süresi. GDeriYuz'daki zincirin aynısı (poz + kapanis + agirlik + şekil süzgeci)
## 120 kare/sn yürütülür; çene payı < 0,02 olan kesintisiz süre sayılır. Başsız koşar.
##   KAPANIS35 mbp=<n> en_kisa=<ms> ortanca=<ms> alti90=<n> alti70=<n> onceki_ortanca=<ms> acik=<m/b/p aralığının içinde açık kare>
## Kullanım: godot --headless --path . res://tests/_agiz35/kapanis.tscn -- <satır anahtarı…>
const Yama := preload("res://scripts/npc/g_deri_yuz_yama.gd")
const L := preload("res://scripts/npc/lip_sync.gd")
const DT := 1.0 / 120.0


func _ready() -> void:
	TranslationServer.set_locale("tr")
	var sure: Array = []
	var once: Array = []
	var acik := 0
	for an in OS.get_cmdline_user_args():
		var c: Dictionary = L.cizelge(an)
		if c.is_empty():
			print("KAPANIS35 cizelge yok ", an)
			continue
		var ts: PackedFloat32Array = c["t"]
		var vs: PackedByteArray = c["v"]
		var son: float = L.bitis(c)
		var iz: Array = [PackedFloat32Array(), PackedFloat32Array()]
		for kip in 2:
			var w := PackedFloat32Array()
			w.resize(Yama.Veri.SIRA.size())
			var t := 0.0
			while t < son + 0.1:
				var t1: float = L.kisa_uzat(c, t)
				var ag: Vector3 = L.poz(c, t1)
				var ek: Vector2 = L.poz_ek(c, t)
				var t2 := t1 + (0.016 if t1 == t else 0.0)
				var ag2: Vector3 = L.poz(c, t2)
				var ek2: Vector2 = L.poz_ek(c, t2)
				if ag.x < 0.001 or ag2.x < ag.x:
					ag2.x = ag.x
					ek2 = ek
					t2 = t1
				var kp: float = L.kapanis(c, t) if kip == 0 else 0.0
				var bc: Vector2 = L.bicim(c, t2)
				bc.x = maxf(bc.x, L.bicim(c, t1).x)
				var h: PackedFloat32Array = Yama.agirlik(L.paylar(c, t2), ag2.x * L.unlu_yayi(c, t2) * L.kapanis_oncesi(c, t) * (1.0 - kp), Vector2(ek2.x * (1.0 - kp), maxf(ek2.y, kp)), bc, 0.0)
				Yama.tavanla(h, L.unsuz_tavan(c, t1), bc.y)
				var kapan := Yama.cene_payi(h) < 0.001 and h[Yama.M_] > 0.5
				for i in w.size():
					w[i] = h[i] if kapan else lerpf(w[i], h[i], 1.0 - exp(-DT / (0.014 if h[i] > w[i] else 0.028)))
				iz[kip].append(Yama.cene_payi(w))
				t += DT
		for k in vs.size():
			if vs[k] != L.KAPALI:
				continue
			var a: float = ts[k]
			var b: float = ts[k + 1] if k + 1 < ts.size() else a + 0.045
			for kip in 2:
				var z: PackedFloat32Array = iz[kip]
				var o := clampi(int(0.5 * (a + b) / DT), 0, z.size() - 1)
				var x := o
				var y := o
				while x > 0 and z[x - 1] < 0.02:
					x -= 1
				while y < z.size() - 1 and z[y + 1] < 0.02:
					y += 1
				var ms := 0.0 if z[o] >= 0.02 else (y - x + 1) * DT * 1000.0
				(sure if kip == 0 else once).append(ms)
				if kip == 0 and ms < 88.0:
					var kom := []
					for q in range(maxi(k - 1, 0), mini(k + 2, vs.size())):
						kom.append("%s:%d" % [L.AD[vs[q]], int(((ts[q + 1] if q + 1 < ts.size() else ts[q] + 0.045) - ts[q]) * 1000.0)])
					print("KAPANIS35 kisa %s t=%.2f ms=%.0f %s" % [an, a, ms, " ".join(kom)])
				if kip == 0:
					for q in range(int(ceil(a / DT)), mini(int(b / DT), z.size() - 1) + 1):
						acik += int(z[q] >= 0.02)
	sure.sort()
	once.sort()
	var n := sure.size()
	if n > 0:
		print("KAPANIS35 mbp=%d en_kisa=%.0f ortanca=%.0f alti90=%d alti70=%d onceki_en_kisa=%.0f onceki_ortanca=%.0f onceki_alti90=%d acik=%d" % [n, sure[0], sure[n / 2],
				sure.filter(func(q): return q < 88.0).size(), sure.filter(func(q): return q < 68.0).size(), once[0], once[n / 2],
				once.filter(func(q): return q < 88.0).size(), acik])
	get_tree().quit()

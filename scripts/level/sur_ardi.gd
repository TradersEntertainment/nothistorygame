extends Node3D
## SUR ARDI: savunulan surun iç dibindeki yaşam. Surdan içeri inen (ya da şehirden sura yaklaşan) boş bir avlu yerine kuşatma gecesinin
## ardını görür: bez gölgelik altında yatan yaralılar ve onlara bakanlar, ateş başı, taş yığını ile onu merdivene taşıyanlar, sırasını
## bekleyen yedek bölük ve başındaki komutan.
##
##   const SurArdi := preload("res://scripts/level/sur_ardi.gd")
##   var a := SurArdi.kur(host, {"yarali": Vector3(-32, 0, -3), "ates": Vector3(-26, 0, -9), "tas": Vector3(-22.8, 0, -5.4), "yuz": 0.0})
##   liste.append_array(SurArdi.gorevli({"tas": …, "yedek": Vector3(23.5, 0, -7.8), "yuz": 0.0}))      # npc/sur_gorevi.gd kişileri
##
## Yer verilmeyen öbek kurulmaz. yuz: sura bakış (rad; 0 = +z). gorunur: () -> bool verilirse sahne yalnız o doğruyken çizilir ve işler
## (surun dışındaki oyuncu ardını göremez: kare süresine binmesin); saniyede dört kez sorulur.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const SavasAlani := preload("res://scripts/level/savas_alani.gd")

var _gor := Callable()
var _t := 0.0


static func kur(host: Node3D, ayar: Dictionary) -> Node3D:
	var k: Node3D = load("res://scripts/level/sur_ardi.gd").new()
	k.name = "SurArdi"
	k.set_meta("no_bake", true)
	host.add_child(k)
	k._gor = ayar.get("gorunur", Callable())
	var yuz := float(ayar.get("yuz", 0.0))
	var tohum := int(ayar.get("tohum", 7))
	for ad: String in ["yarali", "ates", "tas"]:
		if ayar.has(ad):
			var o := Node3D.new()
			o.name = ad.capitalize()
			k.add_child(o)
			o.position = ayar[ad]
			o.rotation.y = yuz
			k.call("_" + ad, o, tohum)
	k.set_process(k._gor.is_valid())
	return k


## Sura yakın işlerin kişileri (npc/sur_gorevi.gd tanımı): yedek mızraklılar iki sıra, komutanları önde; taşı yığından alıp istifleyenler
static func gorevli(ayar: Dictionary) -> Array:
	var renk: Array = load("res://scripts/level/garrison.gd").COATS
	var yuz := float(ayar.get("yuz", 0.0))
	var b := Basis(Vector3.UP, yuz)
	var l: Array = []
	if ayar.has("yedek"):
		var o: Vector3 = ayar["yedek"]
		var n := int(ayar.get("sira", 5))
		for i in n * 2:
			var x := (float(i % n) - (n - 1) * 0.5) * 1.45 + (0.35 if i >= n else 0.0) + 0.16 * sin(i * 4.7)
			l.append({"yer": o + b * Vector3(x, 0, -1.6 * float(i >= n) + 0.14 * sin(i * 2.9)), "yon": yuz + 0.12 * sin(i * 3.1), "is": "yedek", "taraf": "B", "coat": renk[i % renk.size()]})
		l.append({"yer": o + b * Vector3(0.4, 0, 2.6), "yon": yuz + PI - 0.25, "is": "komutan", "taraf": "B", "coat": renk[3]})
	if ayar.has("tas"):
		var o: Vector3 = ayar["tas"]
		for i in 3:
			var a := yuz + [0.3, 2.3, 4.4][i] as float
			l.append({"yer": o + Vector3(sin(a), 0, cos(a)) * 1.55, "yon": a + PI, "is": "istif", "taraf": "B", "coat": renk[(i * 2 + 1) % renk.size()]})
	return l


func _process(d: float) -> void:
	_t -= d
	if _t > 0.0:
		return
	_t = 0.25
	var a: bool = _gor.call()
	if a != visible:
		visible = a
		for c in get_children():
			c.process_mode = Node.PROCESS_MODE_INHERIT if a else Node.PROCESS_MODE_DISABLED


## Gölgeliğin altında üç yatan yaralı, direğe yaslanan, başlarındaki iki kişi; su testisi, bez, kan izi. Yerel +z sura bakar
func _yarali(o: Node3D, tohum: int) -> void:
	Mutfak.golgelik(o, Vector3.ZERO, Vector2(6.6, 3.4), Color("b9ab8c"), -1.0, tohum)
	var renk: Array = Crowd.BYZ_COATS
	var l: Array = []
	for i in 3:
		var x := -2.2 + i * 2.05
		GModel.koy(o, "ordugah_kilim_yatak", Vector3(x, 0.012, 0.15), 90.0 + [4.0, -6.0, 3.0][i], {"ayak": Vector2(2.05, 0.95), "kat": "kumas"})
		l.append([Transform3D(Basis(Vector3.UP, [0.07, PI - 0.1, 0.05][i]), Vector3(x, 0.05, 0.15)), {"side": "B", "coat": renk[(tohum + i * 2) % renk.size()], "arm": "", "pose": "sirt_uzan"}])
	for m: Array in [[Vector3(-1.2, 0, -0.35), -PI * 0.5 + 0.2, "tek_diz"], [Vector3(2.85, 0, 0.7), -PI * 0.5 - 0.3, "comel"], [Vector3(-3.7, 0, 1.0), PI * 0.8, "sit_ground"],
			[Vector3(0.9, 0, -2.3), 0.25, "sohbet_iki_el"], [Vector3(-0.35, 0, -2.5), 0.9, "goge_bak"]]:
		l.append([Transform3D(Basis(Vector3.UP, float(m[1])), m[0]), {"side": "B", "coat": renk[(tohum + l.size() * 3) % renk.size()], "arm": "", "pose": m[2]}])
	Crowd.idle_vary(Crowd.place(o, l, false, false), {"max_mm": 2, "turn": 0.15})
	Crowd.yumusak(o, l)
	Mutfak.esya(o, "esya/el/esya_testi", Vector3(1.05, 0, -0.95), Vector3(0.26, 0.44, 0.26), 40.0)
	Mutfak.esya(o, "esya/el/esya_testi", Vector3(1.36, 0, -1.2), Vector3(0.22, 0.38, 0.22), 200.0)
	Mutfak.kova(o, Vector3(-0.55, 0, -1.05), 0.17, 0.28, Color("4a2a26"))
	Mutfak.kalkan(o, Vector3(3.55, 0, 1.35), Vector3(0, 0, -1), 0.35)
	SavasAlani.lekeler(o, [[Vector3(-2.0, 0, -1.3), 0.42], [Vector3(0.2, 0, -1.5), 0.3], [Vector3(2.3, 0, -1.2), 0.36], [Vector3(0.6, 0, -3.4), 0.26]], Color(0.17, 0.07, 0.05, 0.7), tohum)


## Yer ocağı ve çevresinde ısınanlar. Mutfak.ates_basi'nin kişileri Osmanlı ordugâhınındır (saray avlusunda börklü yeniçeri oturuyordu):
## oradan yalnız eşya gelir, oturanlar savunanlardır
func _ates(o: Node3D, tohum: int) -> void:
	Mutfak.yer_ocagi(o, 0.5, tohum)
	Mutfak.ates_kume(o, 0.12, 0.3, 0.62, 1.3)
	Mutfak.ates_basi(o, Vector3.ZERO, PI * 0.5, tohum, 0)
	var renk: Array = Crowd.BYZ_COATS
	var l: Array = []
	for m: Array in [[-0.42, 1.7, 0.4, "sit_ground"], [0.46, 1.7, -0.4, "sit_ground"], [-2.05, 2.05, 0.2, "goge_bak"]]:      # kilimdeki ikisi, ayaktaki
		var a := PI * 1.5 + float(m[0])
		var q := Vector3(cos(a), 0, sin(a)) * float(m[1])
		l.append([Transform3D(Basis(Vector3.UP, atan2(-q.x, -q.z) + float(m[2])), q), {"side": "B", "coat": renk[(tohum + l.size() * 2) % renk.size()], "arm": "", "pose": m[3]}])
	Crowd.idle_vary(Crowd.place(o, l, false, false), {"max_mm": 2, "turn": 0.25})
	Crowd.yumusak(o, l)


## Sura çıkacak taşın yığını: katı, tepesi basık
func _tas(o: Node3D, tohum: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum * 91
	var ts: Array = []
	for i in 74:
		var r := 1.05 * sqrt(rng.randf())
		var a := rng.randf() * TAU
		ts.append([Vector3(cos(a) * r, 0.62 * maxf(0.0, 1.0 - r / 0.95) * rng.randf_range(0.5, 1.0), sin(a) * r), rng.randf_range(0.14, 0.27), false])
	Moloz.serp(o, ts, rng, "Tas_Sura", Color(0.62, 0.54, 0.45))
	Mutfak.kati(o, Vector3(1.5, 0.6, 1.5), Vector3(0, 0.3, 0))
